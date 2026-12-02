# Bouw vanuit de projectmap. Publiceer pas na geslaagde controles.
build_reports <- function() {
  inputs <- c(
    "product.Rmd", "onderzoek.Rmd", "atlas.Rmd",
    list.files("scripts", pattern = "[.]R$", full.names = TRUE),
    list.files("data", recursive = TRUE, full.names = TRUE),
    list.files("archive", recursive = TRUE, full.names = TRUE),
    list.files("sql", full.names = TRUE),
    "report/exam.css", "report/product_template.html",
    "docs/bronnen.csv", "docs/figurenregister.csv",
    "docs/controle_resultaten.csv"
  )
  inputs <- sort(unique(inputs))
  stopifnot(all(file.exists(inputs)))
  hashes <- tools::md5sum(inputs)
  stopifnot(!anyNA(hashes))
  documents <- c("onderzoek", "product", "atlas")
  candidates <- paste0(documents, "_candidate.html")
  outputs <- paste0(documents, ".html")
  on.exit(unlink(candidates), add = TRUE)
  # The old log must not be mistaken for a successful new build.
  unlink(c("docs/build_result.txt", "docs/build_inputs.csv",
           "docs/build_outputs.csv"))
  for (i in seq_along(documents)) {
    rmarkdown::render(
      paste0(documents[i], ".Rmd"),
      output_file = candidates[i],
      envir = new.env(parent = globalenv()),
      clean = TRUE
    )
  }
  report <- xml2::read_html(candidates[2])
  report_figures <- xml2::xml_find_all(report, "//img")
  report_tables <- xml2::xml_find_all(report, "//table")
  report_code <- xml2::xml_text(xml2::xml_find_all(report, "//pre"))
  stopifnot(
    length(report_figures) == 8L,
    all(startsWith(xml2::xml_attr(report_figures, "src"), "data:image/")),
    length(report_tables) == 2L,
    all(vapply(report_tables, function(tbl) {
      length(xml2::xml_find_all(tbl, ".//tr")) <= 10L
    }, logical(1))),
    any(grepl("price_income", report_code, fixed = TRUE))
  )
  atlas <- xml2::read_html(candidates[3])
  figs <- xml2::xml_find_all(atlas, "//img[@data-figure-id]")
  stopifnot(
    length(figs) == 36L,
    identical(xml2::xml_attr(figs, "data-figure-id"), sprintf("%02d", 1:36)),
    all(startsWith(xml2::xml_attr(figs, "src"), "data:image/png;base64,")),
    length(xml2::xml_find_all(atlas, "//main//table")) == 20L
  )
  anchor_query <- "//main//a[starts-with(@href, '#')]"
  anchors <- xml2::xml_attr(xml2::xml_find_all(atlas, anchor_query), "href")
  ids <- xml2::xml_attr(xml2::xml_find_all(atlas, "//*[@id]"), "id")
  stopifnot(all(substring(anchors, 2) %in% ids))
  stopifnot(identical(hashes, tools::md5sum(inputs)))
  stopifnot(all(file.copy(candidates, outputs, overwrite = TRUE)))
  output_hashes <- tools::md5sum(outputs)
  save_hashes <- function(values, file) {
    write.csv(
      data.frame(file = names(values), md5 = unname(values)),
      file, row.names = FALSE
    )
  }
  save_hashes(hashes, "docs/build_inputs.csv")
  save_hashes(output_hashes, "docs/build_outputs.csv")
  lines <- c(
    paste0("BUILD OK V9.3: product (8 figuren, 2 tabellen); onderzoek; ",
           "atlas (36 figuren, 20 tabellen)."),
    paste("Tijdstip:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
    paste(names(output_hashes), "MD5:", unname(output_hashes)),
    capture.output(sessionInfo())
  )
  writeLines(lines, "docs/build_result.txt", useBytes = TRUE)
  status_path <- "docs/buildstatus.md"
  status <- readLines(status_path, warn = FALSE, encoding = "UTF-8")
  marker <- match("## Lokale V9.3-build", status)
  if (!is.na(marker)) status <- status[seq_len(marker - 1L)]
  writeLines(c(status, "", "## Lokale V9.3-build", lines[1:2],
               "Zie build_result.txt voor checksums en R-versies."),
             status_path, useBytes = TRUE)
  message(lines[1])
}
build_reports()
