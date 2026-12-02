"""Build the browser explorer dataset from the versioned municipal panel."""
from pathlib import Path
import csv
import json
import math
ROOT = Path(__file__).resolve().parents[1]
source = ROOT / "data/processed/v8_embedded_municipal_panel.csv"
fields = {"price":"Koopsom (€)", "income":"Mediaan besteedbaar (k€)",
          "ratio":"Prijs/inkomen", "permits":"Vergund totaal",
          "permit_rate":"Vergund per 1000 huishoudens"}
def numeric(s):
    try:
        v = float(s)
        return v if math.isfinite(v) else None
    except (ValueError, TypeError):
        return None
with source.open(encoding="utf-8-sig", newline="") as f:
    rows = [{"code":r["RegioS"], "name":r["Gemeente"],
             "year":int(r["year"]), **{k:numeric(r[v]) for k,v in fields.items()}}
            for r in csv.DictReader(f)]
assert len(rows) == len({(r["code"],r["year"]) for r in rows})
assets = ROOT / "assets"
assets.mkdir(exist_ok=True)
(assets / "explorer-data.js").write_text("window.HOUSING_DATA = " +
    json.dumps(rows, ensure_ascii=False, allow_nan=False) + ";\n", encoding="utf-8")
print(f"Explorer: {len(rows)} region-year records")
