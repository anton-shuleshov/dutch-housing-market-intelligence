# Data provenance and redistribution

Research snapshot: 2 December 2026. Data coverage is source-specific (2015–2025 municipal panel, separate 2026 updates, external forecasts/scenarios to 2050). Forecasts are not observations.

- CBS: [open data](https://www.cbs.nl/en-gb/our-services/open-data), [copyright / CC BY 4.0](https://www.cbs.nl/nl-nl/over-ons/website/copyright). Table codes, periods and original ZIP checksums are in `../data/sources/`.
- ECB: [MIR series](https://data.ecb.europa.eu/data/datasets/MIR/MIR.M.NL.B.A2C.A.R.A.2250.EUR.N), [reuse policy](https://www.ecb.europa.eu/stats/ecb_statistics/governance_and_quality_framework/html/usage_policy.en.html). Source: ECB, nominal rate series; no endorsement implied.
- Geography: [cartomap/nl](https://github.com/cartomap/nl), CBS-derived municipal boundaries. See the snapshot manifest for exact input.
- Woonservice: [Trendmonitor 2025](https://constaterendedat.nl/heemskerk/document/trendmonitor-woonruimteverdeling-ijmond-zuid-kennemerland-2025-93d1f8c3-c2a1-5417-b5ca-b4cd960d6ccb).
- SVNK: [2023](https://www.svnk.nl/fileadmin/user_upload/Bestanden_website/01_-_2024_Rapportage_woonruimteverdeling_SVNK_2023_versie_23_april_2024.pdf), [2024](https://heiloo.bestuurlijkeinformatie.nl/Document/View/40db7f03-935a-4cd9-b6f5-355d0ac2f41a); [Kennemer Wonen 2025](https://www.kennemerwonen.nl/media/zsbjs3vr/jaarverslag-kennemer-wonen-2025.pdf).
- Pararius: [publisher news](https://www.pararius.nl/nieuws). The Q3 2026 PDF snapshot is dated 7 October 2026; the supplied source register does not contain its exact download URL. Do not invent one. The available aggregate transcription records PDF page numbers.
- dVi 2024: Autoriteit woningcorporaties, workbook H1–H5; original workbook retained privately. The supplied source register does not contain its exact download URL.

Original third-party PDFs and workbook are omitted from public distribution pending licence confirmation. See `publication_manifest.csv` for omitted filenames and SHA-256 hashes. Aggregate factual values used in the analysis and their citations remain available. Historical checksum/source manifests and build logs refer to the complete analytical snapshot. They are retained as evidence, not rewritten to imply that the public copy contains omitted originals. The public report text was subsequently edited without a new R build; see CHANGELOG.md and docs/buildstatus.md for the baseline commit. Not every manual PDF transcription has been independently verified.
