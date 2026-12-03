# Dutch Housing Market Intelligence

**Housing affordability, rental access and supply in Noord-Holland**  
Anton Shuleshov · Data & Business Analytics · Research snapshot: **2 December 2026**

[**Explore the website**](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/) · [**Power BI report (.pbix)**](powerbi/Housing_Market_Intelligence_2026.pbix) · [Municipal map](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/map.html) · [Interactive atlas](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/atlas.html) · [Municipality & financing lab](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/explorer.html) · [Analytical report (NL)](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/product.html) · [Research notebook](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/onderzoek.html)

![Average transaction prices in Noord-Holland and the Netherlands, 2015–2025](assets/housing-trend.svg)

## Executive summary

How accessible are owner-occupied homes, private rentals and social housing in Noord-Holland, and how do affordability indicators vary by municipality and household type?

| Indicator | Result | Observation period |
| --- | ---: | --- |
| Average transaction price, Noord-Holland | €570,463 | 2025 |
| Nominal price growth since 2015 | +108.3% | 2015–2025 |
| Price / median disposable household income | 11.6× (NL: 9.7×) | 2025 |
| Private rental market indicator | €25.44/m² | Q3 2026 |
| Woonservice regional success rate | 5.8% (2021: 8.4%) | 2025 |

Average purchase prices rose faster than median disposable household income. Access to housing varies substantially by location and household type. Regional social housing indicators and private rental prices provide additional context, while building permits indicate potential supply rather than completed homes.

## Key findings

- **Purchase affordability:** the provincial transaction-price-to-income ratio exceeds the national benchmark (11.6× versus 9.7× in 2025).
- **Regional comparison:** municipal indicators reveal differences hidden by provincial averages; the explorer allows like-for-like comparison by indicator and year.
- **Rental access:** private-market listing prices and regional social-housing success rates measure different dimensions of access and should not be combined into a single probability.
- **Supply:** residential permits are a leading indicator of potential additions, not evidence of completed dwellings.

## Interactive research

| Explore online | What you can do |
| --- | --- |
| [Housing atlas](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/atlas.html) | Explore 36 figures, 20 tables, regional rankings, scenarios and multilingual content |
| [Municipality & financing lab](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/explorer.html) | Compare two regions, inspect historical trends and test financing assumptions |
| [Interactive municipal map](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/map.html) | Explore 44 municipalities across five indicators and eleven years |
| [Analytical report](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/product.html) | Read the Dutch business analysis with eight focused charts, two tables and expandable R code |
| [Research notebook](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/onderzoek.html) | Inspect the methodology, data preparation, SQL checks, limitations and exploratory analysis |

## Data and analytical approach

- **Coverage:** 44 municipalities (2025 reference geography), the province and national benchmark; 506 region-year records for 2015–2025. Separate market updates cover 2026; scenarios and external forecasts extend to 2050.
- **Workflow:** source snapshots → schema and key validation → R/dplyr transformations → SQLite cross-checks → R Markdown reports → browser-based visualisation and scenario analysis.
- **Tools:** R, dplyr, tidyr, ggplot2, SQL/SQLite, Python, HTML, CSS, JavaScript, Power BI, Power Query and DAX.
- **Outputs:** reproducible analytical reports, an interactive atlas, municipal map, financing simulator, seven-page Power BI report and downloadable datasets.

| Source | Application |
| --- | --- |
| [CBS StatLine 83625NED](https://www.cbs.nl/nl-nl/cijfers/detail/83625NED) | Housing transaction prices |
| [CBS StatLine 86380NED](https://www.cbs.nl/nl-nl/cijfers/detail/86380NED) | Household incomes |
| [CBS StatLine 83671NED](https://www.cbs.nl/nl-nl/cijfers/detail/83671NED) | Residential building permits |
| [Woonservice, SVNK and related sources](docs/bronnen.csv) | Regional social housing allocation |
| [Pararius](https://www.pararius.nl/nieuws) | Private rental market |
| [ECB](https://data.ecb.europa.eu/) | Mortgage rate reference |
| [Complete source registry](data/sources/source_register.csv) · [Extended registry](data/sources/extended_source_register.csv) | Source dates, definitions and additional inputs |

[Download the municipal panel (CSV)](data/processed/v8_embedded_municipal_panel.csv) · [Data provenance and rights](docs/DATA_PROVENANCE.md) · [Methodology](docs/methodiek.md)

## Repository structure

| Location | Purpose |
| --- | --- |
| [data/raw/](data/raw/) | Redistributable original CBS snapshots and supporting inputs |
| [data/processed/](data/processed/) | Analysis-ready datasets |
| [data/source_extracts/](data/source_extracts/) | Frozen source selections and aggregate transcriptions |
| [product.Rmd](product.Rmd) · [atlas.Rmd](atlas.Rmd) · [onderzoek.Rmd](onderzoek.Rmd) | Report source files |
| [scripts/](scripts/) · [sql/](sql/) | Analytical code, validation and database model |
| [docs/](docs/) | Methodology, source registry and historical audit evidence |
| [assets/](assets/) · [index.html](index.html) | Website, styles and interactive explorer |
| [powerbi/](powerbi/) | Desktop-saved PBIX, reproducible model tables, DAX, Power Query and report build instructions |

## Reproduce the analysis

Open `Noord-Holland.Rproj` in RStudio from the repository root, install the required packages and render the reports:

```r
source("scripts/00_install_packages.R")
source("scripts/02_build_reports.R")
```

The analytical baseline was successfully built using R 4.6.1 and Pandoc on 2 December 2026. See the [original build record](docs/build_result.txt). The public website uses the same analytical data; presentation-only edits are documented separately. A separate [clean Linux R build](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/runs/46980200318) also succeeded.

Independent numerical checks and explorer regeneration:

```bash
python3 -m pip install -r requirements.txt
python3 scripts/03_validate.py
python3 scripts/07_verify_raw_cbs.py
python3 scripts/09_build_explorer.py
python3 scripts/13_validate_site.py
python3 scripts/11_powerbi_export.py
python3 scripts/12_build_powerbi.py
python3 scripts/15_validate_pbix.py
```

## Spatial analytics

[Interactive municipal map](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/map.html) — 44 CBS municipal geometries, five indicators, 2015–2025 year selection, municipality rankings and national/provincial benchmarks. All historical values use 2025 geography; missing observations are distinguished from zero. Regenerate geometry with `python scripts/14_build_map_geometry.py` after updating the included boundary file.

## Data operations and Power BI

[![R report reproducibility](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/r-report-build.yml/badge.svg)](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/r-report-build.yml)

[![Data quality](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/data-quality.yml/badge.svg)](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/data-quality.yml)
[![CBS source refresh](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/cbs-refresh.yml/badge.svg)](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/cbs-refresh.yml)

- **Continuous validation:** baseline calculations, raw CBS reconciliation, website file checks, browser data consistency, ingestion tests, BI exports and saved PBIX structure run automatically after changes. A separate clean Linux R build generates reviewable report artifacts without replacing the published HTML.
- **Scheduled ingestion:** the three core municipal CBS sources are queried weekly and on demand. New observations and revisions are published as a review candidate in Actions artifacts, not silently merged into historical reports. The [verified 2 December 2026 refresh](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/runs/46971359093) retrieved 38,235 observations with no new keys or numeric/status revisions after normalization.
- **Power BI:** [star schema, prepared CSV files, Power Query, DAX measures and dashboard layout](powerbi/README.md). The [Desktop-saved PBIX](powerbi/Housing_Market_Intelligence_2026.pbix) contains seven report pages and two native municipal Shape Maps. All seven pages and both maps rendered in the owner's Windows Power BI Desktop on 3 December 2026. The quality workflow also generates the corresponding editable PBIP source and successfully checks the uploaded PBIX archive, page order, visual types, field bindings and map coordinates against it. Explicit refresh, map interaction and reopening the saved PBIX remain separate acceptance checks.
- [Data operations and release procedure](docs/DATA_OPERATIONS.md) · [Successful BI build artifact](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/runs/47123193498).

## Interpretation and limitations

Prices are nominal transaction averages, not a constant-quality price index. The price-to-income ratio combines an average sale price with median disposable household income; it is not a mortgage approval test. Some 2025 income figures are provisional. Historical municipal boundaries are not harmonised. Social housing coverage differs by allocation system and changed for Woonservice in 2023. Permits are not completions, and scenarios are not observations or validated forecasts.

Original third-party reports and a workbook are not redistributed without confirmed permission. Their source links, available aggregate extracts and historical file hashes are retained. CBS open-data attribution and other source terms are documented in [data provenance](docs/DATA_PROVENANCE.md). Not every manually transcribed table has been independently verified.

## Maintenance

This is an interactive website backed by a dated research snapshot, **not a live data feed**. Scheduled CBS candidate ingestion is separate from publication. See the [update guide](docs/UPDATE_GUIDE.md) and [change history](CHANGELOG.md) for controlled updates, validation and publication.
