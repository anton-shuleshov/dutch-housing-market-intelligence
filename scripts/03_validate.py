"""Controleer bronextracten, afleidingen, scenario's en HTML zonder netwerk."""
from pathlib import Path
import pandas as pd, numpy as np, json
from bs4 import BeautifulSoup
ROOT=Path(__file__).resolve().parents[1]
panel=pd.read_csv(ROOT/'data/processed/v8_embedded_municipal_panel.csv');keys=['RegioS','year']; idx=pd.MultiIndex.from_frame(panel[keys]); codes=panel.RegioS.unique(); assert len(panel)==506 and not panel.duplicated(keys).any()
source=ROOT/'data/source_extracts'; aud=[]
def check(name,a,b):
    a=np.asarray(a,dtype=float);b=np.asarray(b,dtype=float);good=np.isclose(a,b,rtol=1e-8,atol=1e-7,equal_nan=True);aud.append([name,len(a),int(np.isfinite(a).sum()),int(good.sum()),int((~good).sum())]);return bool(good.all())
prices=pd.read_csv(source/'cbs_83625_prices.csv').set_index(keys).value.reindex(idx);assert check('CBS koopsom',prices,panel['Koopsom (€)'])
feature_codes={'Alleenstaand':'1050015','Paar zonder kinderen':'1017780','Paar met kinderen':'1016090','Eenoudergezin':'1050190','Overig meerpersoons':'1050220','Tot 25':'A025340','25–44':'A025343','45–64':'A025351','65+':'A025359','Eigen woning':'1014800','Huurwoning':'1014850','Met huurtoeslag':'1014900'}
a=pd.read_csv(source/'cbs_86380_income.csv',dtype={'KenmerkenVanHuishoudens':str,'Measure':str});w=a.pivot(index=keys,columns=['KenmerkenVanHuishoudens','Measure'],values='value').reindex(idx);hh=w[('1050010','1050010_1')]
for k,c in [('1050010_1','Huishoudens (x 1000)'),('M000220','Gemiddeld besteedbaar (k€)'),('M000222','Gemiddeld gestandaardiseerd (k€)'),('M000933','Mediaan besteedbaar (k€)'),('M000934','Mediaan gestandaardiseerd (k€)')]:assert check(c,w[('1050010',k)],panel[c])
for c,k in feature_codes.items():
    assert check(c+' (%)',100*w[(k,'1050010_1')]/hh,panel[c+' (%)'])
    if c+' inkomen (k€)' in panel:assert check(c+' inkomen (k€)',w[(k,'M000933')],panel[c+' inkomen (k€)'])
a=pd.read_csv(source/'cbs_83671_permits.csv');g=a.groupby(keys+['Eigendom']).value.agg(['sum','count']).reset_index();g['val']=g['sum'].where(g['count']==4);wide=g.pivot(index=keys,columns='Eigendom',values='val').reindex(idx)
for k,c in [('T001258','Vergund totaal'),('A028867','Vergund huur'),('A028868','Vergund koop')]:assert check(c,wide[k],panel[c])
# Recalculate every derived panel field without importing historical generated code.
p=panel.copy();rate=.0341/12;factor=rate/(1-(1+rate)**-360);r5=.05/12;factor5=r5/(1-(1+r5)**-360);price=p['Koopsom (€)'];income=p['Mediaan besteedbaar (k€)']*1000;hh=p['Huishoudens (x 1000)'];ratio=price/income
assert check('Prijs/inkomen',ratio,p['Prijs/inkomen']);assert check('Vergund per 1000 huishoudens',p['Vergund totaal']/hh,p['Vergund per 1000 huishoudens']);assert check('Huurdeel vergunningen (%)',100*p['Vergund huur']/p['Vergund totaal'].replace(0,np.nan),p['Huurdeel vergunningen (%)']);assert check('Model hypotheek (%)',100*price*factor/(income/12),p['Model hypotheek (%)']);
for c in list(feature_codes)[:5]:assert check(c+' prijs/inkomen',price/(1000*p[c+' inkomen (k€)']),p[c+' prijs/inkomen'])
base=p[p.year.eq(2015)].set_index('RegioS');growprice=100*(price/p.RegioS.map(base['Koopsom (€)'])-1);growincome=100*(income/(1000*p.RegioS.map(base['Mediaan besteedbaar (k€)']))-1);assert check('Koopsomgroei sinds 2015 (%)',growprice,p['Koopsomgroei sinds 2015 (%)']);assert check('Inkomensgroei sinds 2015 (%)',growincome,p['Inkomensgroei sinds 2015 (%)']);assert check('Prijs-inkomensdivergentie (pp)',growprice-growincome,p['Prijs-inkomensdivergentie (pp)']);nl=p[p.RegioS.eq('NL01')].set_index('year');assert check('Koopsompremie t.o.v. NL (%)',100*(price/p.year.map(nl['Koopsom (€)'])-1),p['Koopsompremie t.o.v. NL (%)']);assert check('Betaalbaarheidsverschil t.o.v. NL (×)',ratio-p.year.map(nl['Prijs/inkomen']),p['Betaalbaarheidsverschil t.o.v. NL (×)']);assert check('Alleenstaand nadeel t.o.v. paar (×)',p['Alleenstaand prijs/inkomen']/p['Paar zonder kinderen prijs/inkomen'],p['Alleenstaand nadeel t.o.v. paar (×)']);assert check('Eenouder nadeel t.o.v. gezin (×)',p['Eenoudergezin prijs/inkomen']/p['Paar met kinderen prijs/inkomen'],p['Eenouder nadeel t.o.v. gezin (×)']);assert check('Huishoudensgroei sinds 2015 (%)',100*(hh/p.RegioS.map(base['Huishoudens (x 1000)'])-1),p['Huishoudensgroei sinds 2015 (%)']);assert check('Rentegevoeligheid 3,41–5% (pp)',100*price*(factor5-factor)/(income/12),p['Rentegevoeligheid 3,41–5% (pp)']);
# Five-year stock pressure: last 5 full annual totals divided by positive household growth.
ps=p.sort_values(keys).copy();roll=ps.groupby('RegioS')['Vergund totaal'].transform(lambda x:x.rolling(5,min_periods=5).sum());diff=ps.groupby('RegioS')['Huishoudens (x 1000)'].diff(5)*1000;assert check('Vergunningen per 100 extra huishoudens (5 jaar)',100*roll/diff.where(diff>0),ps['Vergunningen per 100 extra huishoudens (5 jaar)'])
# V9 joins and scenarios.
context=pd.read_csv(ROOT/'data/processed/v9_municipal_context.csv'); local=p[(p.year==2025)&p.RegioS.str.startswith('GM')]; assert len(local)==44 and len(context)==44;join=local.merge(context,on='RegioS',validate='one_to_one',suffixes=('_panel','_context'))
for c in ['Koopsom (€)','Prijs/inkomen','Alleenstaand (%)','Paar met kinderen (%)','Huurwoning (%)']:assert check('V9 koppeling '+c,join[c+'_panel'],join[c+'_context'])
sc=pd.read_csv(ROOT/'data/processed/v9_household_scenarios.csv');nh=p[(p.RegioS=='PV27')&(p.year==2025)].iloc[0]; assert check('V9 inkomen huishoudtypen',[nh[x+' inkomen (k€)']*1000 for x in sc.household_type],sc.median_disposable_income_eur);assert check('V9 hypotheeklasten',nh['Koopsom (€)']*factor/(sc.median_disposable_income_eur/12)*100,sc.mortgage_income_pct);assert check('V9 huurlasten',70*25.44/(sc.median_disposable_income_eur/12)*100,sc.rent_income_pct)
# Verify HTML embedded panel and Q1-Q3 table, and carry structured additional tables.
html=ROOT/'atlas.html'; soup=BeautifulSoup(html.read_text(encoding='utf-8'),'html.parser'); ds=next(t.get_text() for t in soup.find_all('script') if t.get_text().startswith('const data=')); obj=json.JSONDecoder().raw_decode(ds[len('const data='):])[0]; embedded=pd.DataFrame(obj); assert len(embedded)==len(p); e=embedded.set_index(keys).reindex(idx); 
for c in p.columns[3:]: assert check('HTML '+c,e[c],p[c])

assert len(soup.find_all('img')) == 36
assert all(soup.find(id=a['href'][1:]) for a in soup.select('a[href^="#"]') if len(a['href'])>1)
pd.DataFrame(aud, columns=['controle','rijen','numeriek_beschikbaar','gelijk_inclusief_ontbrekend','afwijkingen']).to_csv(ROOT/'docs/controle_resultaten.csv', index=False)
print(f'{len(aud)} controles; {sum(x[1] for x in aud)} waarden inclusief missings; {sum(x[4] for x in aud)} afwijkingen')
