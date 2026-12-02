# Maak pas een inlever-ZIP nadat alle nieuwe rapporten zijn gebouwd.
prepare_submission <- function() {
  root <- normalizePath(".", mustWork = TRUE)
  verify_hashes <- function(path) {
    saved <- read.csv(path, stringsAsFactors = FALSE)
    actual <- unname(tools::md5sum(saved$file))
    stopifnot(!anyNA(actual), identical(actual, saved$md5))
  }
  stopifnot(file.exists("docs/build_result.txt"))
  log <- readLines("docs/build_result.txt", warn = FALSE)
  stopifnot(startsWith(log[1], "BUILD OK V9.3:"))
  verify_hashes("docs/build_inputs.csv")
  verify_hashes("docs/build_outputs.csv")
  include <- c(
    "data", "onderzoek.Rmd", "product.Rmd", "product.html",
    "onderzoek.html", "atlas.Rmd", "atlas.html", "Noord-Holland.Rproj",
    "README.md", "scripts", "docs", "sql", "report", "archive",
    "requirements.txt", ".gitignore"
  )
  stopifnot(all(file.exists(include)), nzchar(Sys.which("zip")))
  # Archive only project files; no .Rhistory, .Rproj.user or OS metadata.
  files <- unlist(lapply(include, function(path) {
    if (dir.exists(path)) {
      list.files(path, recursive = TRUE, full.names = TRUE)
    } else path
  }), use.names = FALSE)
  files <- files[!grepl("(^|/)([.]DS_Store|__MACOSX|__pycache__)(/|$)", files)]
  files <- sort(unique(files))
  stopifnot(all(file.exists(files)))
  final <- file.path(dirname(root),
                     "Noord-Holland-Housing-Intelligence-Exam-V9.3-FINAL.zip")
  candidate <- tempfile("exam-", tmpdir = dirname(root), fileext = ".zip")
  on.exit(unlink(candidate), add = TRUE)
  status <- utils::zip(candidate, files, flags = "-9 -q -X")
  stopifnot(status == 0L, file.exists(candidate))
  size <- file.info(candidate)$size
  if (size > 100 * 1000^2) {
    stop("ZIP overschrijdt de Moodle-limiet van 100 MB. Niet inleveren.")
  }
  listing <- utils::unzip(candidate, list = TRUE)$Name
  stopifnot(all(c("product.html", "product.Rmd", "onderzoek.Rmd") %in% listing),
            any(startsWith(listing, "data/")))
  if (file.exists(final)) unlink(final)
  stopifnot(file.rename(candidate, final))
  message("INLEVER-ZIP OK: ", final)
  message("Bestandsgrootte: ", round(size / 1000^2, 2), " MB")
  invisible(final)
}
prepare_submission()
