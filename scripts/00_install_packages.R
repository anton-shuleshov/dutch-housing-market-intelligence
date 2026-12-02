packages <- c(
  "rmarkdown", "knitr", "dplyr", "tidyr", "ggplot2", "DBI",
  "RSQLite", "readr", "scales", "sf", "base64enc", "jsonlite",
  "htmltools", "xml2"
)
installed <- vapply(packages, requireNamespace, logical(1), quietly = TRUE)
missing <- packages[!installed]
if (length(missing) > 0L) {
  repo <- Sys.getenv("RSPM", unset = "https://cloud.r-project.org")
  if (!nzchar(repo)) repo <- "https://cloud.r-project.org"
  install.packages(missing, repos = repo,
                   Ncpus = as.integer(Sys.getenv("R_INSTALL_NCPUS", "1")))
}
stopifnot(all(vapply(packages, requireNamespace, logical(1), quietly = TRUE)))
