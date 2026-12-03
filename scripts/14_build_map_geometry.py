"""Extract the map geometry for the municipal panel; no network required."""
from pathlib import Path
import csv
import json

root = Path(__file__).resolve().parents[1]
with (root / "data/processed/v8_embedded_municipal_panel.csv").open(
        encoding="utf-8-sig", newline="") as f:
    codes = {r["RegioS"] for r in csv.DictReader(f)
             if r["RegioS"].startswith("GM")}
source = json.loads((root / "data/raw/external/gemeenten_2025.geojson").read_text())
features = [
    {"type": "Feature", "properties": {"code": f["properties"]["statcode"],
     "name": f["properties"]["statnaam"]}, "geometry": f["geometry"]}
    for f in source["features"] if f["properties"]["statcode"] in codes
]
assert len(features) == len(codes) == 44
assert {f["properties"]["code"] for f in features} == codes
(root / "assets/map-geometry.js").write_text(
    "window.HOUSING_GEOMETRY = " + json.dumps(features, ensure_ascii=False,
    separators=(",", ":")) + ";\n", encoding="utf-8")
print("Map: 44 municipal geometries matched by CBS code.")
