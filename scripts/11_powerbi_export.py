"""Generate stable Power BI model tables from the verified municipal panel."""
from pathlib import Path
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
p = pd.read_csv(ROOT / "data/processed/v8_embedded_municipal_panel.csv")
mapping = {
    "RegioS": "RegionCode", "year": "Year",
    "Koopsom (€)": "SalePriceEUR", "Mediaan besteedbaar (k€)": "IncomeEUR",
    "Huishoudens (x 1000)": "Households", "Vergund totaal": "AnnualPermits",
    "Vergund huur": "RentalPermits", "Vergund koop": "OwnerPermits",
    "Prijs/inkomen": "PriceIncomeRatio",
    "Vergund per 1000 huishoudens": "PermitsPer1000Households",
    "Model hypotheek (%)": "MortgageBurdenPct",
    "Rentegevoeligheid 3,41–5% (pp)": "RateSensitivityPP"
}
fact = p[list(mapping)].rename(columns=mapping)
fact["IncomeEUR"] *= 1000
fact["Households"] *= 1000
regions = p[["RegioS","Gemeente"]].drop_duplicates().rename(
    columns={"RegioS":"RegionCode","Gemeente":"RegionName"})
regions["RegionType"] = regions.RegionCode.map(
    lambda s: "Municipality" if s.startswith("GM") else
    ("Province" if s.startswith("PV") else "Country"))
years = pd.DataFrame({"Year": sorted(fact.Year.unique())})
assert len(fact) == 506 and not fact.duplicated(["RegionCode","Year"]).any()
assert len(regions) == 46 and regions.RegionCode.is_unique
assert len(years) == 11 and set(fact.RegionCode) == set(regions.RegionCode)
out = ROOT / "powerbi/data"
out.mkdir(parents=True, exist_ok=True)
for name, frame in [("FactHousing", fact), ("DimRegion", regions), ("DimYear", years)]:
    frame.to_csv(out / (name + ".csv"), index=False, float_format="%.12g")
print("Power BI export: 506 fact rows, 46 regions, 11 years")
