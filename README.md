# Dutch Housing Market Intelligence | Noord-Holland

**Anton Shuleshov · Data & Business Analytics** · Research snapshot: **2 December 2026** · V9.3 analytical baseline

[**Open the project website**](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/) · [Interactive atlas](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/atlas.html) · [Analytical report (NL)](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/product.html) · [Research notebook](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/onderzoek.html) · [Municipality & financing lab](https://anton-shuleshov.github.io/dutch-housing-market-intelligence/explorer.html)

## Business question
How accessible are owner-occupied homes, private rentals and social housing in Noord-Holland across municipalities and household types? How does housing supply relate to changes in prices and incomes?

| Coverage | Scope |
|---|---|
| Municipal panel | 44 municipalities, province and national benchmark; 506 region-year records, 2015–2025 |
| Market update | Separate 2026 indicators; private rental Q3 2026 |
| Analytical outputs | 8 charts and 2 tables in the main report; 36 charts and 20 tables in the multilingual atlas |
| Technology | R, R Markdown, dplyr, ggplot2, SQL/SQLite, Python, HTML/CSS/JavaScript |

## Findings at a glance
- Average transaction price in Noord-Holland: €570,463 in 2025, compared with €273,911 in 2015.
- Price-to-median-disposable-household-income ratio: approximately 11.6 in Noord-Holland versus 9.7 nationally in 2025.
- Private rental asking-market indicator: €25.44/m² in Noord-Holland, Q3 2026 (Pararius).
- Woonservice published success rate: 5.8% in 2025 versus 8.4% in 2021; coverage changed in 2023.

These are descriptive indicators, not causal findings or mortgage approval estimates. Historical municipal boundaries are not harmonized; provisional income figures may be revised. Separate market segments are not directly interchangeable.

## Explore the project
| Component | Purpose |
|---|---|
| [`index.html`](index.html) | Website landing page and navigation |
| [`explorer.html`](explorer.html) | Compare municipal trends and model financing sensitivity with interactive controls |
| [`product.Rmd`](product.Rmd) / [`product.html`](product.html) | Dutch analytical report, with inspectable R code |
| [`atlas.Rmd`](atlas.Rmd) / [`atlas.html`](atlas.html) | Extended interactive atlas with multilingual presentation |
| [`onderzoek.Rmd`](onderzoek.Rmd) / [`onderzoek.html`](onderzoek.html) | Research methodology, validation and exploratory analysis |
| [`data/processed/`](data/processed/) | Analysis-ready datasets |
| [`data/source_extracts/`](data/source_extracts/) | Frozen source selections and aggregate transcriptions |
| [`data/raw/`](data/raw/) | Redistributable original CBS snapshots and supporting statistical/geographic inputs |
| [`scripts/`](scripts/) · [`sql/`](sql/) | Reproducible calculations, tests and SQL model |
| [`docs/`](docs/) | Source registry, methodology and audit records |
| [`archive/v3_1/`](archive/v3_1/) | Historical R code used by the atlas |

## Reproduce the analysis
Open `Noord-Holland.Rproj` in RStudio from the repository root, then run:

```r
source("scripts/00_install_packages.R")
source("scripts/02_build_reports.R")
```

The three reports were built successfully on 2 December 2026 using R 4.6.1; see [`docs/build_result.txt`](docs/build_result.txt) for the original build evidence. Public packaging does not change those HTML reports. New builds require the R packages and Pandoc listed by the installation script. The reports use local analysis inputs, not live API calls. The original academic ZIP is separate and unchanged.

Optional independent data tests:

```bash
python3 -m pip install -r requirements.txt
python3 scripts/03_validate.py
python3 scripts/07_verify_raw_cbs.py
```

To regenerate the standalone explorer data after a deliberate update to the frozen panel:

```bash
python3 scripts/09_build_explorer.py
```

## Data provenance and reuse
Start with [`docs/bronnen.csv`](docs/bronnen.csv), [`data/sources/source_register.csv`](data/sources/source_register.csv), [`data/sources/extended_source_register.csv`](data/sources/extended_source_register.csv) and [`docs/DATA_PROVENANCE.md`](docs/DATA_PROVENANCE.md). Original third-party PDF reports and the dVi workbook are not redistributed without confirmed permission. Their source links, available aggregate extracts and historical file hashes are retained. Historical exam manifests refer to the private full snapshot. CBS open-data attribution: Statistics Netherlands (CBS), CC BY 4.0 unless otherwise stated. ECB and other sources retain their respective terms. No blanket licence is asserted for third-party content.

## Project maintenance
The data are a dated research snapshot, not an automatically refreshed live feed. GitHub Pages serves interactive HTML; a new commit can update the website. Future releases should preserve the current baseline, document source dates and definitions, rerun validation and rebuild reports before publishing. See [`CHANGELOG.md`](CHANGELOG.md) and [`docs/UPDATE_GUIDE.md`](docs/UPDATE_GUIDE.md).
