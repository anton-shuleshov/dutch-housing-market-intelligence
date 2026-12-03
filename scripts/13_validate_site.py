"""Check the published static entry points and local navigation targets."""
from pathlib import Path
from urllib.parse import urlsplit, unquote
from bs4 import BeautifulSoup
import json
import re
import csv
import math

ROOT = Path(__file__).resolve().parents[1]
for name in ["index.html","explorer.html","atlas.html","product.html","onderzoek.html","map.html"]:
    file = ROOT / name
    soup = BeautifulSoup(file.read_text(encoding="utf-8"), "html.parser")
    assert soup.find("title"), f"{name}: no title"
    for tag in soup.select("a[href], img[src], script[src], link[href]"):
        ref = tag.get("href") or tag.get("src")
        if not ref:
            continue
        url = urlsplit(ref)
        if url.scheme or url.netloc or not url.path:
            continue
        dest = (file.parent / unquote(url.path)).resolve()
        assert dest.is_relative_to(ROOT), f"{name}: path outside site"
        assert dest.exists(), f"{name}: missing local target {url.path}"
    print(f"{name}: local links and assets checked")

# The browser data must match the verified panel, including nulls.
data = (ROOT / "assets/explorer-data.js").read_text(encoding="utf-8")
rows = json.loads(data.strip().removeprefix("window.HOUSING_DATA = ").removesuffix(";"))
with (ROOT / "data/processed/v8_embedded_municipal_panel.csv").open(
    encoding="utf-8-sig", newline=""
) as f:
    source = {(r["RegioS"],int(r["year"])):r for r in csv.DictReader(f)}
assert len(rows) == len(source) == 506
assert len({(r["code"],r["year"]) for r in rows}) == len(rows)
fields = {"price":"Koopsom (€)","income":"Mediaan besteedbaar (k€)",
          "ratio":"Prijs/inkomen","permits":"Vergund totaal",
          "permit_rate":"Vergund per 1000 huishoudens"}
for row in rows:
    raw = source[(row["code"],row["year"])]
    assert row["name"] == raw["Gemeente"]
    for field, column in fields.items():
        v = raw[column]
        if v in ("","NA","NaN"):
            assert row[field] is None
        else:
            assert math.isclose(row[field],float(v),rel_tol=1e-10,abs_tol=1e-10)
print("Explorer: 506 records and 2,530 indicator values match the frozen panel.")

geometry = json.loads((ROOT / "assets/map-geometry.js").read_text().strip().removeprefix("window.HOUSING_GEOMETRY = ").removesuffix(";"))
original = json.loads((ROOT / "data/raw/external/gemeenten_2025.geojson").read_text())
original_by_code = {f["properties"]["statcode"]: f["geometry"] for f in original["features"]}
municipal_codes = {r["code"] for r in rows if r["code"].startswith("GM")}
assert len(geometry) == len(municipal_codes) == 44
assert {f["properties"]["code"] for f in geometry} == municipal_codes
assert all(f["geometry"] == original_by_code[f["properties"]["code"]] for f in geometry)
print("Map: 44 geometries reconciled with source and CBS data.")
