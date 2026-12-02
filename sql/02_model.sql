-- Logisch relationeel model voor de analytische extracten.
-- Regio en jaar zijn samengestelde sleutels; indicatoren hebben eigen korrel.
CREATE TABLE dim_region (region_code TEXT PRIMARY KEY, region_name TEXT NOT NULL);
CREATE TABLE dim_year (year INTEGER PRIMARY KEY);
CREATE TABLE fact_price (region_code TEXT NOT NULL REFERENCES dim_region,
  year INTEGER NOT NULL REFERENCES dim_year, price_eur REAL,
  PRIMARY KEY (region_code, year));
CREATE TABLE fact_income (region_code TEXT NOT NULL REFERENCES dim_region,
  year INTEGER NOT NULL REFERENCES dim_year, household_code TEXT NOT NULL,
  measure_code TEXT NOT NULL, value REAL,
  PRIMARY KEY (region_code, year, household_code, measure_code));
-- Regionale verhuurdata worden niet op huishoudniveau gekoppeld.
