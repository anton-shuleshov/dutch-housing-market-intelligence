# Interactieve reeksen en tabellen worden uit de bevroren data opgebouwd.
# De presentatiesjabloon bevat de volledige tekst, stijlen, navigatie en JavaScript,
# maar geen ingesloten historische PNG's of numerieke interactieve arrays.
build_product_fragment <- function(analysis, figure_paths) {
  stopifnot(length(figure_paths) == 36L, all(file.exists(figure_paths)))
  p <- analysis$panel
  local <- analysis$local
  nh <- analysis$nh
  read_extract <- analysis$read_extract
  check_equal <- analysis$check_equal
  regions <- read_extract("housing_regions.csv")
  q <- read_extract("cbs_83671_permits.csv") |>
    dplyr::filter(year %in% c(2025, 2026), quarter %in% 1:3,
      Eigendom == "T001258") |>
    dplyr::group_by(RegioS, year) |>
    dplyr::summarise(value =
      if (sum(!is.na(value)) == 3L) sum(value) else NA_real_,
                     .groups = "drop") |>
    tidyr::pivot_wider(names_from = year, values_from = value)
  qref <- read_extract("cbs_83671_q1_q3.csv")
  q <- q |> dplyr::slice(match(qref$RegioS, q$RegioS))
  for (n in c("2025", "2026")) check_equal(q[[n]], qref[[n]])
  z <- local |>
    dplyr::left_join(regions, by = "Gemeente") |>
    dplyr::left_join(q, by = "RegioS")
  stopifnot(nrow(z) == 44L, !anyNA(z$Woningmarktregio))
  annuity <- analysis$annuity
  price <- z[["Koopsom (€)"]]
  income <- 1000 * z[["Mediaan besteedbaar (k€)"]]
  h <- z[["Huishoudens (x 1000)"]]
  f <- data.frame(Gemeente = z$Gemeente, Woningmarktregio = z$Woningmarktregio,
                  check.names = FALSE)
  f[["Koopsomverschil NH (€)"]] <- price - nh[["Koopsom (€)"]]
  f[["Inkomensverschil NH (%)"]] <-
    100 * (income / (1000 * nh[["Mediaan besteedbaar (k€)"]]) - 1)
  f[["Prijs/inkomen verschil NH"]] <-
    z[["Prijs/inkomen"]] - nh[["Prijs/inkomen"]]
  f[["Vergunningen Q1–Q3 2026 per 1000 huishoudens 2025"]] <- z[["2026"]] / h
  f[["Vergunningen verschil Q1–Q3"]] <- z[["2026"]] - z[["2025"]]
  f[["Model maandlast 3,41% (€)"]] <- annuity(price, .0341)
  f[["Model maandlast 5% (€)"]] <- annuity(price, .05)
  f[["Extra maandlast (€)"]] <-
    f[["Model maandlast 5% (€)"]] - f[["Model maandlast 3,41% (€)"]]
  f[["Koopsom bij 30% modelquote (€)"]] <- .30 * income / 12 / annuity(1, .0341)
  f[["Model financieringskloof (€)"]] <-
    price - f[["Koopsom bij 30% modelquote (€)"]]
  fr <- read_extract("finance_reference.csv")
  f <- f |> dplyr::slice(match(fr$Gemeente, f$Gemeente))
  for (n in names(f)[3:ncol(f)]) check_equal(f[[n]], fr[[n]])
  ar <- read_extract("atlas_reference.csv")
  all25 <- p |> dplyr::filter(year == 2025)
  a <- all25 |>
    dplyr::slice(match(ar$Gemeente, all25$Gemeente)) |>
    dplyr::select(dplyr::all_of(names(ar)))
  stopifnot(identical(as.character(a$Gemeente), as.character(ar$Gemeente)))
  for (n in names(a)[-1]) check_equal(a[[n]], ar[[n]])
  atlas <- setNames(lapply(seq_len(nrow(a)), function(i) as.list(a[i, -1])),
    a$Gemeente)
  points <- read_extract("atlas_points.csv")
  pts <- lapply(seq_len(nrow(points)), function(i) unname(as.list(points[i, ])))
  sf <- read_extract("forecast_reference.csv")
  j <- match(sf$Gemeente, all25$Gemeente)
  years <- sf$Jaar - 2025
  g_price <- c("Lage prijsdruk" = .01, Midden = .03, "Hoge prijsdruk" =
    .05)[sf$Scenario]
  g_income <- c("Lage prijsdruk" = .03, Midden = .03, "Hoge prijsdruk" =
    .02)[sf$Scenario]
  sf_r <- sf
  sf_r$Koopsom <- all25[["Koopsom (€)"]][j] * (1 + g_price)^years
  sf_r$Inkomen <- 1000 * all25[["Mediaan besteedbaar (k€)"]][j] * (1 +
    g_income)^years
  sf_r$Ratio <- sf_r$Koopsom / sf_r$Inkomen
  for (n in c("Koopsom", "Inkomen", "Ratio")) check_equal(sf_r[[n]], sf[[n]])
  # The same regional 2025 extract is available as a browser CSV download.
  download <- z |> dplyr::slice(match(f$Gemeente, z$Gemeente))
  names(download)[names(download) == "2025"] <- "Vergund_2025"
  names(download)[names(download) == "2026"] <- "Vergund_2026"
  download <- cbind(download, f[names(f)[3:ncol(f)]])
  dl <- tempfile(fileext = ".csv")
  on.exit(unlink(dl), add = TRUE)
  write.csv(download, dl, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  json <- function(x) as.character(jsonlite::toJSON(x, auto_unbox = TRUE,
    digits = NA,
                                                    na = "null", null = "null"))
  fragment <- paste(readLines("report/product_template.html", encoding =
    "UTF-8", warn = FALSE), collapse = "\n")
  replace <- function(marker, value) {
    stopifnot(grepl(marker, fragment, fixed = TRUE))
    # Use literal substring replacement: JSON contains backslashes, and gsub
    # replacement-string escapes would otherwise corrupt JavaScript.
    loc <- regexpr(marker, fragment, fixed = TRUE)[1]
    fragment <<- paste0(substr(fragment, 1, loc - 1), value,
                       substring(fragment, loc + nchar(marker)))
    stopifnot(!grepl(marker, fragment, fixed = TRUE))
  }
  replace("@@JSON_DATA@@", json(p))
  replace("@@JSON_ROWS@@", json(f))
  replace("@@JSON_AV@@", json(atlas))
  replace("@@JSON_PTS@@", json(pts))
  replace("@@JSON_SF@@", json(sf_r))
  replace("@@DOWNLOAD_CSV@@", json(paste(readLines(dl, encoding = "UTF-8",
    warn = FALSE), collapse = "\n")))
  for (i in seq_along(figure_paths)) {
    replace(sprintf("@@FIGURE_%02d@@", i), base64enc::dataURI(file =
      figure_paths[i], mime = "image/png"))
  }
  # Direct source transcriptions and the original published display tables
  # are kept as CSV inputs, not HTML copies. Calculated key tables use R results.
  tables <- list()
  fmt <- function(v, digits = 1) ifelse(is.na(v), "—", formatC(v, digits =
    digits, format = "f", big.mark = ".", decimal.mark = ","))
  ws <- analysis$ws
  tables[["01"]] <- ws |>
    dplyr::select(year, active, responses, success_pct,
                  registration_years, search_years)
  tables[["02"]] <- analysis$svnk |>
    dplyr::select(year, model, lettings, active_seekers,
                  published_success_pct, mean_responses_per_ad)
  tables[["03"]] <- analysis$read_data("svnk_statusholders_2023_2024.csv") |>
    dplyr::filter(municipality == "Uitgeest") |>
    dplyr::select(year, persons, lettings)
  t4 <- read_extract("report_tables/tabel_04.csv")
  for (i in seq_len(nrow(t4))) {
    metric <- t4[[1]][i]
    stopifnot(metric %in% names(nh))
    t4[[2]][i] <- fmt(nh[[metric]], 2)
    t4[[3]][i] <- paste0(sum(!is.na(local[[metric]])), "/44")
  }
  tables[["04"]] <- t4
  sc <- analysis$scenario_r
  tables[["05"]] <- data.frame(sc$household_type,
    fmt(sc$median_disposable_income_eur, 0), fmt(sc$mortgage), fmt(sc$rent))
  par <- analysis$pararius
  t6 <- read_extract("report_tables/tabel_06.csv")
  met <- c("monthly_rent", "new_listings", "responses", "area", "days_online",
    "tightness")
  value <- function(k, target_period) {
    par |>
      dplyr::filter(metric == k, category == "Nederland",
                    period == target_period) |>
      dplyr::pull(value)
  }
  y25 <- vapply(met, value, numeric(1), target_period = "2025Q3")
  y26 <- vapply(met, value, numeric(1), target_period = "2026Q3")
  tables[["06"]] <- data.frame(t6[[1]], fmt(y25, 2), fmt(y26, 2),
    fmt(100 * (y26 / y25 - 1)))
  # Source table 07: directly transcribed stock and derived share/net mutation.
  stock <- read_extract("report_tables/tabel_07.csv")
  stock[[5]] <- fmt(100 * stock[[3]] / stock[[2]])
  stock[[6]] <- c("—", fmt(diff(stock[[2]]), 0))
  tables[["07"]] <- stock
  r <- z |>
    dplyr::group_by(Woningmarktregio) |>
    dplyr::summarise(Gemeenten = dplyr::n(), dekking25 = sum(!is.na(`2025`)),
                     dekking26 = sum(!is.na(`2026`)), vergund25 = sum(`2025`,
                       na.rm = TRUE),
                     vergund26 = sum(`2026`, na.rm = TRUE), .groups = "drop")
  r$Verschil <- r$vergund26 - r$vergund25
  r$groei <- 100 * r$Verschil / r$vergund25
  tables[["08"]] <- r
  t9 <- z |> dplyr::select(RegioS, Gemeente, `2025`, `2026`)
  t9$Verschil <- t9[["2026"]] - t9[["2025"]]
  t9$Groei <- ifelse(t9[["2025"]] > 0, fmt(100 * t9$Verschil / t9[["2025"]]),
    "—")
  t9$Woningmarktregio <- z$Woningmarktregio
  tables[["09"]] <- t9
  dvi <- analysis$read_data("dvi2024_reported_sales.csv")
  tables[["12"]] <- dvi |>
    dplyr::select(municipality, sales_future_residents_reported,
                  sales_other_reported, source_rows)
  demo <- analysis$read_data("cbs_demography_2025.csv")
  demo <- demo |> dplyr::arrange(municipality)
  tables[["13"]] <- demo |>
    dplyr::select(municipality, population, men, women, households,
                  single, without_children, with_children)
  ctx <- analysis$context
  tables[["14"]] <- ctx |>
    dplyr::select(Gemeente, same_sex_married_per_1000_2026,
                  `Koopsom (€)`, `Prijs/inkomen`, `Huurwoning (%)`)
  r2 <- z |>
    dplyr::group_by(Woningmarktregio) |>
    dplyr::summarise(Gemeenten = dplyr::n(), Huishoudens_2025 =
      sum(`Huishoudens (x 1000)`),
                     Vergund_2025 = sum(`2025`, na.rm = TRUE), Vergund_2026 =
                       sum(`2026`, na.rm = TRUE),
                     Mediaan = median(`Prijs/inkomen`, na.rm = TRUE),
                     Minimum = min(`Prijs/inkomen`, na.rm = TRUE), Maximum =
                       max(`Prijs/inkomen`, na.rm = TRUE),
                     .groups = "drop")
  r2$Intensiteit <- r2$Vergund_2026 / r2$Huishoudens_2025
  r2$Spreiding <- r2$Maximum - r2$Minimum
  tables[["17"]] <- r2
  f_ordered <- f |>
    dplyr::arrange(dplyr::desc(`Model financieringskloof (€)`)) |>
    dplyr::select(-Woningmarktregio)
  tables[["18"]] <- f_ordered
  cv <- analysis$coverage |>
    dplyr::slice(4:dplyr::n())
  cv[["Dekking (%)"]] <- fmt(100 * cv$beschikbaar / nrow(p))
  tables[["20"]] <- cv
  # Table bodies are regenerated without changing the existing column headers.
  for (i in setdiff(1:20, 15)) {
    k <- sprintf("%02d", i)
    t <- tables[[k]]
    if (is.null(t)) t <- read_extract(paste0("report_tables/tabel_", k, ".csv"))
    rows <- vapply(seq_len(nrow(t)), function(j) {
      cells <- vapply(t[j, , drop = FALSE], function(v) {
        if (is.na(v)) v <- "—"
        else if (is.numeric(v) && !is.integer(v)) {
          v <- if (abs(v - round(v)) < 1e-8) fmt(v, 0) else fmt(v, 1)
        }
        paste0("<td>", htmltools::htmlEscape(as.character(v)), "</td>")
      }, character(1))
      paste0("<tr>", paste0(cells, collapse = ""), "</tr>")
    }, character(1))
    replace(paste0("@@TABLE_", k, "@@"), paste(rows, collapse = "\n"))
  }
  stopifnot(!grepl("@@(FIGURE|JSON|TABLE|DOWNLOAD)_", fragment))
  fragment
}
