# Data operations and controlled refresh

The public site is a verified historical research snapshot (2 December 2026). New upstream observations are downloaded separately so the published findings remain reproducible.

## Automated checks

[Data quality](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/data-quality.yml) runs after pushes and pull requests and can be launched manually. It checks the original data, derived metrics, atlas consistency, offline ingestion tests and Power BI exports.

[CBS source refresh](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/actions/workflows/cbs-refresh.yml) runs Mondays at 06:35 UTC or on demand. It queries CBS OData v4 for the three core municipal tables (83625NED, 86380NED, 83671NED), retaining the original regional reference and source dimensions. It follows pagination, retries transient failures and rejects missing historical keys, duplicate keys and negative/invalid numeric observations. It saves fresh extracts, revised values, a candidate municipal panel, retrieval timestamp and SHA-256 hashes in a downloadable run artifact.

The schedule does not rewrite the frozen baseline. A failed request or schema/geography change requires review. It does not update non-CBS sources or automatically publish revised conclusions. Partial-year permits remain missing until four numeric quarters are present. Check CBS metadata and geographic definitions before interpreting differences.

## Running locally

Install requirements, then:
```bash
python3 scripts/03_validate.py
python3 scripts/07_verify_raw_cbs.py
python3 -m unittest discover -s tests -v
python3 scripts/10_refresh_cbs.py --out refresh_candidate
python3 scripts/11_powerbi_export.py
python3 scripts/12_build_powerbi.py
python3 scripts/15_validate_pbix.py
```

Open the run in Actions, inspect its summary and download the cbs-candidate artifact. Compare revisions and source definitions; update source manifests, analytical scripts, reports and the website only after review. Do not mix updated periods with older data without labelling.

## BI model

See [Power BI](../powerbi/README.md) for the normalized star schema, Power Query, DAX measures, theme, generated PBIP source, Desktop-saved PBIX and validation instructions. The seven pages and two maps rendered in Windows; the saved PBIX still requires independent reopening and refresh acceptance. Automated checks compare the saved report structure and bindings with the generated source. The browser explorer is interactive but uses the frozen baseline.
