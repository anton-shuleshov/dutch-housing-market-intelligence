packages <- c(
  "rmarkdown", "knitr", "dplyr", "tidyr", "ggplot2", "DBI",
  "RSQLite", "readr", "scales", "sf", "base64enc", "jsonlite",
  "htmltools", "xml2"
)
installed <- vapply(packages, requireNamespace, logical(1), quietly = TRUE)
missing <- packages[!installed]
if (length(missing) > 0L) {
  install.packages(missing, repos = "https://cloud.r-project.org")
}
stopifnot(all(vapply(packages, requireNamespace, logical(1), quietly = TRUE)))
