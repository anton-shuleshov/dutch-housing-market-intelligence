# Reconstructie uit bevroren CBS-bronextracten; geen netwerk of HTML nodig.
reconstruct_panel <- function() {
  ref <- read_extract("region_reference.csv")
  p <- ref |>
    tidyr::uncount(11L, .id = "year_index") |>
    dplyr::mutate(year = 2014L + year_index) |>
    dplyr::select(-year_index)
  # Vector matching preserves the fixed panel order and explicit NA values.
  key <- function(x) paste(x$RegioS, x$year, sep = ":")
  lookup <- function(x) {
    stopifnot(!anyDuplicated(key(x)))
    x$value[match(key(p), key(x))]
  }
  income_source <- read_extract("cbs_86380_income.csv")
  income_value <- function(code, measure) {
    selection <- income_source |>
      dplyr::filter(KenmerkenVanHuishoudens == code, Measure == measure)
    lookup(selection)
  }
  measures <- c("Huishoudens (x 1000)" = "1050010_1",
                "Gemiddeld besteedbaar (k€)" = "M000220",
                "Gemiddeld gestandaardiseerd (k€)" = "M000222",
                "Mediaan besteedbaar (k€)" = "M000933",
                "Mediaan gestandaardiseerd (k€)" = "M000934")
  for (n in names(measures)) {
    p[[n]] <- income_value("1050010", measures[[n]])
  }
  p[["Koopsom (€)"]] <- lookup(read_extract("cbs_83625_prices.csv"))
  permits <- read_extract("cbs_83671_permits.csv")
  annual <- permits |>
    dplyr::group_by(RegioS, year, Eigendom) |>
    dplyr::summarise(
      value = if (sum(!is.na(value)) == 4L) sum(value) else NA_real_,
      .groups = "drop"
    )
  for (n in c("huur", "koop", "totaal")) {
    code <- c(huur = "A028867", koop = "A028868", totaal = "T001258")[[n]]
    p[[paste("Vergund", n)]] <- lookup(dplyr::filter(annual, Eigendom == code))
  }
  hh <- p[["Huishoudens (x 1000)"]]
  price <- p[["Koopsom (€)"]]
  inc <- 1000 * p[["Mediaan besteedbaar (k€)"]]
  # Vector arithmetic: undefined ratios remain missing.
  div <- function(a, b) {
    result <- a / b
    result[!is.finite(result)] <- NA_real_
    result
  }
  annuity_factor <- function(rate) {
    (rate / 12) / (1 - (1 + rate / 12)^(-360))
  }
  p[["Prijs/inkomen"]] <- div(price, inc)
  p[["Vergund per 1000 huishoudens"]] <- div(p[["Vergund totaal"]], hh)
  p[["Huurdeel vergunningen (%)"]] <-
    100 * div(p[["Vergund huur"]], p[["Vergund totaal"]])
  p[["Model hypotheek (%)"]] <-
    100 * div(price * annuity_factor(.0341), inc / 12)
  groups <- c("Alleenstaand" = "1050015", "Paar zonder kinderen" = "1017780",
              "Paar met kinderen" = "1016090", "Eenoudergezin" = "1050190",
              "Overig meerpersoons" = "1050220", "Tot 25" = "A025340",
              "25–44" = "A025343", "45–64" = "A025351", "65+" = "A025359",
              "Eigen woning" = "1014800", "Huurwoning" = "1014850",
              "Met huurtoeslag" = "1014900")
  for (n in names(groups)) {
    p[[paste0(n, " (%)")]] <-
      100 * div(income_value(groups[[n]], "1050010_1"), hh)
    if (n %in% names(groups)[1:5]) {
      p[[paste0(n, " inkomen (k€)")]] <- income_value(groups[[n]], "M000933")
      p[[paste0(n, " prijs/inkomen")]] <-
        div(price, 1000 * p[[paste0(n, " inkomen (k€)")]])
    }
  }
  baseline <- p |> dplyr::filter(year == 2015)
  first <- match(p$RegioS, baseline$RegioS)
  baseline_price <- baseline[["Koopsom (€)"]][first]
  baseline_income <- 1000 * baseline[["Mediaan besteedbaar (k€)"]][first]
  baseline_hh <- baseline[["Huishoudens (x 1000)"]][first]
  p[["Koopsomgroei sinds 2015 (%)"]] <- 100 * (div(price, baseline_price) - 1)
  p[["Inkomensgroei sinds 2015 (%)"]] <- 100 * (div(inc, baseline_income) - 1)
  p[["Prijs-inkomensdivergentie (pp)"]] <-
    p[["Koopsomgroei sinds 2015 (%)"]] - p[["Inkomensgroei sinds 2015 (%)"]]
  national <- p |> dplyr::filter(RegioS == "NL01")
  nl <- match(p$year, national$year)
  p[["Koopsompremie t.o.v. NL (%)"]] <-
    100 * (div(price, national[["Koopsom (€)"]][nl]) - 1)
  p[["Betaalbaarheidsverschil t.o.v. NL (×)"]] <-
    p[["Prijs/inkomen"]] - national[["Prijs/inkomen"]][nl]
  p[["Alleenstaand nadeel t.o.v. paar (×)"]] <-
    div(p[["Alleenstaand prijs/inkomen"]],
        p[["Paar zonder kinderen prijs/inkomen"]])
  p[["Eenouder nadeel t.o.v. gezin (×)"]] <-
    div(p[["Eenoudergezin prijs/inkomen"]],
        p[["Paar met kinderen prijs/inkomen"]])
  p[["Huishoudensgroei sinds 2015 (%)"]] <- 100 * (div(hh, baseline_hh) - 1)
  # Five-year moving window: use positional vector indices within each region.
  pressure <- rep(NA_real_, nrow(p))
  for (region in unique(p$RegioS)) {
    ix <- which(p$RegioS == region)
    for (j in 6:length(ix)) {
      growth <- (hh[ix[j]] - hh[ix[j - 5L]]) * 1000
      if (!is.na(growth) && growth > 0) {
        last_five <- ix[(j - 4L):j]
        pressure[ix[j]] <- 100 * sum(p[["Vergund totaal"]][last_five]) / growth
      }
    }
  }
  p[["Vergunningen per 100 extra huishoudens (5 jaar)"]] <- pressure
  p[["Rentegevoeligheid 3,41–5% (pp)"]] <-
    100 * div(price * (annuity_factor(.05) - annuity_factor(.0341)), inc / 12)
  # The packaged snapshot is a reference test, not the input to the calculation.
  reference <- read_data("v8_embedded_municipal_panel.csv")
  reference <- reference |>
    dplyr::slice(match(key(p), key(reference)))
  stopifnot(nrow(p) == 506L, ncol(p) == 48L,
            setequal(names(p), names(reference)))
  p <- p |> dplyr::select(dplyr::all_of(names(reference)))
  for (n in names(p)[4:ncol(p)]) {
    check_equal(p[[n]], reference[[n]])
  }
  message(
    "506 regio-jaarrecords en 45 numerieke indicatoren gecontroleerd."
  )
  p
}
