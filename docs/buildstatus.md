# Analytical build and publication status

## Verified analytical baseline

On 2 December 2026 at 20:58:07 CET, all three R Markdown documents were successfully rendered with R 4.6.1 on macOS:

- Analytical report: eight figures, two tables and expandable R code.
- Research notebook: data preparation, exploratory analysis and validation.
- Interactive atlas: 36 figures and 20 tables.

The original build record and checksum manifests are preserved in this directory. They refer to [the analytical baseline](https://github.com/anton-shuleshov/dutch-housing-market-intelligence/commit/21e0a4253b918482bbbb859656ae36706a92426c), not to subsequent editorial changes. Earlier build records remain available for historical traceability.

## Public website

The public site includes the three reports, an executive overview and a municipality comparison and financing lab. Editorial changes to the atlas and research notebook were made after the verified R build; a new R build has not yet been recorded for those changes.

Independent Python checks cover the frozen data and numerical indicators. They do not replace execution of the R code or independent verification of every manually transcribed table.

Some original third-party documents are omitted from public distribution pending permission; see [data provenance](DATA_PROVENANCE.md).

## Current build

For a fresh build, follow the [update guide](UPDATE_GUIDE.md). Record the resulting checksums and environment rather than treating historical manifests as proof of the current website build.
