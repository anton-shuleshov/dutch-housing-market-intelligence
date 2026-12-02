"""Herleid de drie belangrijkste CBS-extracten tot de originele ZIP's.
Vergelijkt sleutels, waarden én ontbrekende waarden; wijzigt bronbestanden niet.
Alleen voor Exam Full, waarin data/raw/cbs aanwezig is.
"""
from pathlib import Path
import zipfile
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
raw = ROOT / 'data/raw/cbs'
extract = ROOT / 'data/source_extracts'
codes = set(pd.read_csv(extract / 'region_reference.csv').RegioS)

def chunks(table, usecols=None):
    paths = list(raw.glob(table + '-*.zip'))
    if len(paths) != 1:
        raise FileNotFoundError(f'Exact één bronarchief verwacht: {table}')
    with zipfile.ZipFile(paths[0]) as z:
        with z.open('Observations.csv') as f:
            yield from pd.read_csv(f, sep=';', dtype=str, usecols=usecols,
                                   chunksize=400_000)

def normalize(x):
    x = x.copy()
    x['year'] = x.Perioden.str[:4].astype(int)
    x['value'] = pd.to_numeric(x.Value.str.replace(',', '.', regex=False), errors='coerce')
    return x

def compare(actual, file, keys):
    expected = pd.read_csv(extract / file, dtype={k: str for k in keys})
    actual = actual.copy()
    for key in keys:
        actual[key] = actual[key].astype(str)
    assert not actual.duplicated(keys).any(), file
    assert not expected.duplicated(keys).any(), file
    a, e = actual.set_index(keys).sort_index(), expected.set_index(keys).sort_index()
    assert a.index.equals(e.index), file + ': sleutelverschil'
    assert np.isclose(a.value, e.value, rtol=1e-8, atol=1e-8, equal_nan=True).all(), file
    assert a.ValueAttribute.fillna('').astype(str).equals(e.ValueAttribute.fillna('').astype(str)), file + ': statusverschil'
    print(f'{file}: {len(e):,} records, 0 afwijkingen')

annual = r'20(1[5-9]|2[0-5])JJ00'
prices = []
for x in chunks('83625NED'):
    prices.append(x[x.RegioS.isin(codes) & x.Measure.eq('M001534') & x.Perioden.str.match(annual, na=False)])
compare(normalize(pd.concat(prices)), 'cbs_83625_prices.csv', ['RegioS', 'year', 'Measure'])

# Extract selection mirrors the frozen original selection, including attributes.
inc = []
for x in chunks('86380NED', ['Measure','Populatie','KenmerkenVanHuishoudens','RegioS','Perioden','Value','ValueAttribute']):
    inc.append(x[x.RegioS.isin(codes) & x.Populatie.eq('1050010') &
                 x.KenmerkenVanHuishoudens.isin(['1050010','1050015','1017780','1016090','1050190','1050220','A025340','A025343','A025351','A025359','1014800','1014850','1014900']) &
                 x.Measure.isin(['1050010_1','M000220','M000222','M000933','M000934']) & x.Perioden.str.match(annual, na=False)])
compare(normalize(pd.concat(inc)), 'cbs_86380_income.csv', ['RegioS','year','Populatie','KenmerkenVanHuishoudens','Measure'])

perm = []
for x in chunks('83671NED'):
    perm.append(x[x.RegioS.isin(codes) & x.Measure.eq('A007233') & x.Opdrachtgever.eq('T001209') & x.Perioden.str.match(r'20(1[5-9]|2[0-6])KW0[1-4]', na=False)])
perm = normalize(pd.concat(perm)); perm['quarter'] = perm.Perioden.str[-1].astype(int)
compare(perm, 'cbs_83671_permits.csv', ['RegioS','year','quarter','Measure','Opdrachtgever','Eigendom'])
