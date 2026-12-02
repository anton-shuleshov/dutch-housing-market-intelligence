# Maintenance and release procedure

1. Record each new source URL, publication date, observation period, download date, licence and checksum in the source registers. Keep the 2026-12-02 baseline in Git history (commit 21e0a4253b918482bbbb859656ae36706a92426c).
2. Compare schemas, geography, units and missing values before replacing a frozen extract. Do not mix forecasts and observations or revisions across incompatible periods.
3. Reconcile source extracts and derived values; run `python3 scripts/03_validate.py` and `python3 scripts/07_verify_raw_cbs.py` when checking the original baseline. The existing tests enforce the frozen baseline; revise reference tests explicitly for new periods and record why.
4. Rebuild the RMarkdown reports; inspect charts, code folding, navigation and source links. Run `python3 scripts/09_build_explorer.py` after updating the panel.
5. Update README findings, coverage dates, source manifests, website summary and CHANGELOG. Commit and push after reviewing `git status` and `git diff`.

GitHub Pages is a static website. Interactive filters work in the browser, but the upstream datasets are not updated automatically. A scheduled CBS ingestion job now produces review candidates without overwriting published reports. See [data operations](DATA_OPERATIONS.md). Do not publish private materials or third-party documents without permission. Original build manifests are historical; regenerate them after a verified new build rather than editing old hashes.
