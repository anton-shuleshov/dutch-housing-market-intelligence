# Power BI | Housing Intelligence

A version-controlled starter model for Power BI Desktop, using the validated 2015–2025 baseline. The browser atlas and explorer remain independent of Power BI licensing.

## Open the editable project starter

The automated quality workflow generates a native PBIP project starter with a three-table model, ten measures and three report pages. Download the housing-data-quality artifact from [Actions](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/data-quality.yml), extract it, and open `powerbi/Housing/Housing.pbip` in Power BI Desktop for Windows. Alternatively run `python3 scripts/12_build_powerbi.py` from the repository root. The generated import queries use the public CSV files. Select one region and one year for cards, one region for trends, and one year plus Municipality for the regional comparison. Confirm all visuals and refresh in Desktop before publication.

## Load the data manually

Import the three committed CSV files in `powerbi/data/` (UTF-8, comma delimiter, decimal point). To regenerate the files, run `python3 scripts/11_powerbi_export.py` from the repository root. Alternatively use the Power Query source definitions in `queries.pq` to connect directly to the public baseline. Name the tables FactHousing, DimRegion and DimYear.

Relationships (one-to-many, single direction):

- DimRegion[RegionCode] → FactHousing[RegionCode]
- DimYear[Year] → FactHousing[Year]

Set Year to whole number; RegionCode and RegionName to text; other numeric fields to decimal. Set numeric indicators to Do not summarize. National, provincial and municipal totals coexist: do not sum across geographic levels.

## Measures and report design

Create the measures in `measures.dax` individually. The measures deliberately return blank when multiple regions or years would create a misleading aggregation.

The generated starter includes these pages (select slicers explicitly after opening):

- **Market overview:** region and year slicers; six cards for sale price, income, price/income, permits per 1,000 households, mortgage burden and rate sensitivity.
- **Historical trends:** region slicer; price and income trends and the regional/national price-to-income comparison.
- **Regional comparison:** year and region-type slicers; price-to-income and permits-per-1,000-households charts by region. Choose Municipality for municipal comparisons.

The generator creates a structural report definition, not an already rendered Power BI report. The optional theme and any additional formatting should be applied and saved in Desktop after confirming the visuals.

Use the supplied `theme.json` through View → Themes → Browse for themes.

## Validation and release

At PV27 / 2025, sale price should be EUR 570,463 and price/income approximately 11.6; NL01 ratio approximately 9.7. Check blank values and filter behavior before publishing. Save the finished report as PBIX or PBIP on Windows. The repository contains model inputs, DAX, design, theme and a generator for the native editable PBIP starter. It has not yet been rendered or validated in Power BI Desktop. No Power BI Service dashboard or embedding credentials are provided.

Documentation: [Power BI Desktop projects](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-overview).
