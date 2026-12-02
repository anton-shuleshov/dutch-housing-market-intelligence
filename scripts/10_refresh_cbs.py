"""Fetch current CBS observations into a separate, reviewable candidate snapshot.

The published analytical baseline is never overwritten. Run from repository root.
Source: https://www.cbs.nl/nl-nl/onze-diensten/open-data/statline-als-open-data/snelstartgids-odata-v4
"""
import argparse
import hashlib
import json
import math
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode, urljoin, urlsplit
from urllib.request import urlopen, Request
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
BASE = "https://datasets.cbs.nl/odata/v1/CBS/"
SOURCE = ROOT / "data/source_extracts"
KEYS = ["RegioS", "year"]
GROUPS = ["1050010","1050015","1017780","1016090","1050190","1050220",
          "A025340","A025343","A025351","A025359","1014800","1014850","1014900"]
MEASURES = ["1050010_1","M000220","M000222","M000933","M000934"]

def any_of(field, values):
    return "(" + " or ".join(f"{field} eq '{v}'" for v in values) + ")"

def pages(url):
    seen = set()
    while url:
        if urlsplit(url).hostname != "datasets.cbs.nl" or url in seen:
            raise ValueError("Invalid or repeated CBS pagination URL")
        seen.add(url)
        for attempt in range(3):
            try:
                with urlopen(Request(url, headers={"Accept": "application/json",
                             "User-Agent": "HousingMarketResearch/1.0"}), timeout=90) as response:
                    payload = json.load(response)
                break
            except (OSError, ValueError):
                if attempt == 2:
                    raise
                time.sleep(2 ** attempt)
        yield from payload["value"]
        nxt = payload.get("@odata.nextLink")
        url = urljoin(url, nxt) if nxt else None

def fetch(table, filters, codes, periods):
    rows = []
    for i in range(0, len(codes), 12):
        for j in range(0, len(periods), 12):
            clause = " and ".join(filters + [any_of("RegioS", codes[i:i+12]),
                      any_of("Perioden", periods[j:j+12])])
            url = BASE + table + "/Observations?" + urlencode({"$filter": clause})
            rows.extend(pages(url))
    if not rows:
        raise ValueError(f"No observations for {table}")
    df = pd.DataFrame(rows)
    df["year"] = df.Perioden.str[:4].astype(int)
    if not df.RegioS.isin(codes).all() or not df.Perioden.isin(periods).all():
        raise ValueError(f"Unexpected region or period in {table}")
    df["value"] = pd.to_numeric(df.Value, errors="raise")
    if not df.value.dropna().map(lambda x: math.isfinite(x) and x >= 0).all():
        raise ValueError(f"Invalid numerical observations in {table}")
    return df

def audit(df, filename, keys):
    old = pd.read_csv(SOURCE / filename, dtype={k: str for k in keys})
    new = df.copy()
    for k in keys:
        new[k] = new[k].astype(str)
    if new.duplicated(keys).any() or old.duplicated(keys).any():
        raise ValueError(f"Duplicate observation key: {filename}")
    a = old.set_index(keys)
    b = new.set_index(keys)
    missing = a.index.difference(b.index)
    if len(missing):
        raise ValueError(f"{filename}: {len(missing)} historical keys missing; review geography/schema")
    current = b.reindex(a.index)
    # CSV readers interpret the literal None as null; the OData API may return
    # the literal string. Compare canonical status codes, not transport formats.
    def canonical_status(series):
        return series.fillna("").astype(str).str.strip().replace(
            {"None": "", "none": "", "NaN": "", "nan": "", "NULL": "", "null": ""})
    equal = pd.Series([
        (pd.isna(x) and pd.isna(y)) or
        (pd.notna(x) and pd.notna(y) and math.isclose(x, y, rel_tol=1e-10, abs_tol=1e-9))
        for x, y in zip(a.value, current.value)
    ], index=a.index)
    status_equal = canonical_status(a.ValueAttribute).eq(canonical_status(current.ValueAttribute))
    changed = (~equal | ~status_equal)
    revisions = a.loc[changed, ["value", "ValueAttribute"]].join(
        current.loc[changed, ["value", "ValueAttribute"]], lsuffix="_baseline",
        rsuffix="_candidate").reset_index()
    return {"file": filename, "rows": len(new), "new_keys": len(b.index.difference(a.index)),
            "revised_keys": int(changed.sum()), "numeric_revisions": int((~equal).sum()),
            "status_revisions": int((~status_equal).sum()), "missing_values": int(new.value.isna().sum()),
            "latest_year": int(df.year.max())}, revisions

def build_panel(price, income, permits, ref):
    p = price.set_index(KEYS).value.rename("sale_price_eur")
    i = income[(income.Measure == "M000933") &
               (income.KenmerkenVanHuishoudens == "1050010")]
    i = (i.set_index(KEYS).value * 1000).rename("median_disposable_income_eur")
    hh = income[(income.Measure == "1050010_1") &
                (income.KenmerkenVanHuishoudens == "1050010")]
    hh = (hh.set_index(KEYS).value * 1000).rename("households")
    q = permits[permits.Eigendom == "T001258"]
    g = q.groupby(KEYS).value.agg(["sum", "count"])
    complete = g["sum"].where(g["count"] == 4).rename("annual_permits")
    panel = pd.concat([p, i, hh, complete], axis=1).reset_index()
    panel = panel.merge(ref[["RegioS","Gemeente"]], on="RegioS", validate="many_to_one")
    panel["price_income_ratio"] = panel.sale_price_eur / panel.median_disposable_income_eur.where(
        panel.median_disposable_income_eur > 0)
    panel["permits_per_1000_households"] = 1000 * panel.annual_permits / panel.households.where(
        panel.households > 0)
    return panel.sort_values(KEYS)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=ROOT / "refresh_candidate")
    args = parser.parse_args()
    out = args.out.resolve()
    # Restrict output to a new directory, outside tracked baseline inputs.
    if out.exists() or out == ROOT or ROOT / "data" in out.parents:
        raise ValueError("Choose a new candidate output directory outside data/")
    now = datetime.now(timezone.utc)
    ref = pd.read_csv(SOURCE / "region_reference.csv", dtype=str)
    codes = sorted(ref.RegioS.unique())
    annual = [f"{y}JJ00" for y in range(2015, now.year + 1)]
    quarters = [f"{y}KW0{q}" for y in range(2015, now.year + 1) for q in range(1,5)]
    price = fetch("83625NED", [any_of("Measure", ["M001534"])], codes, annual)
    income = fetch("86380NED", [any_of("Populatie", ["1050010"]),
                   any_of("KenmerkenVanHuishoudens", GROUPS),
                   any_of("Measure", MEASURES)], codes, annual)
    permits = fetch("83671NED", [any_of("Measure", ["A007233"]),
                    any_of("Opdrachtgever", ["T001209"])], codes, quarters)
    permits["quarter"] = permits.Perioden.str[-1].astype(int)
    tables = [
        (price, "cbs_83625_prices.csv", KEYS + ["Measure"]),
        (income, "cbs_86380_income.csv", KEYS + ["Populatie","KenmerkenVanHuishoudens","Measure"]),
        (permits, "cbs_83671_permits.csv", KEYS + ["quarter","Measure","Opdrachtgever","Eigendom"])
    ]
    checks = [(df, name, *audit(df, name, keys)) for df, name, keys in tables]
    panel = build_panel(price, income, permits, ref)
    out.mkdir(parents=True)
    for df, name, result, revisions in checks:
        df.to_csv(out / name, index=False)
        revisions.to_csv(out / ("revisions_" + name), index=False)
    panel.to_csv(out / "candidate_municipal_panel.csv", index=False)
    manifest = {"retrieved_utc": now.isoformat(), "source": BASE, "license": "CBS CC BY 4.0",
                "status": "candidate_requires_review", "checks": [c[2] for c in checks],
                "sha256": {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                           for p in sorted(out.glob("*.csv"))}}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(json.dumps(manifest, indent=2))

if __name__ == "__main__":
    main()
