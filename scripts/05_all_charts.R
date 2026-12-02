# Alle 36 figuren opnieuw genereren. De oorspronkelijke 32 R-expressies staan
# in 05_legacy_charts.R; hun herkomst staat in docs/figurenregister.csv.
build_all_charts <- function(analysis, output_dir) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  legacy <- new.env(parent = globalenv())
  for (f in c("03_analysis.R", "08_extended_analysis.R",
    "11_pararius_2026.R")) {
    source(file.path("archive", "v3_1", "scripts", f), local = legacy,
           encoding = "UTF-8")
  }
  source("scripts/05_legacy_charts.R", local = legacy, encoding = "UTF-8")
  meta <- read.csv("docs/figurenregister.csv", check.names = FALSE,
                   fileEncoding = "UTF-8")
  stopifnot(nrow(meta) == 36L, identical(meta$nummer, 1:36))
  new_env <- new.env(parent = analysis)
  new_env$report_theme <- legacy$report_theme
  new <- list()
  new[["18"]] <- with(new_env, {
    z <- scenario_r |>
      dplyr::select(household_type, Hypotheekscenario = mortgage,
                    `Vrije huur 70 m²` = rent) |>
      tidyr::pivot_longer(-household_type, names_to = "vorm", values_to =
        "quote")
    z$household_type <- factor(z$household_type, levels =
      rev(scenarios$household_type))
    ggplot2::ggplot(z, ggplot2::aes(household_type, quote, fill = vorm)) +
      ggplot2::geom_col(position = "dodge", width = .7) +
      ggplot2::geom_hline(yintercept = 30, colour = "#D5A24E", linetype = 2) +
      ggplot2::coord_flip() +
      ggplot2::scale_fill_manual(values = c(Hypotheekscenario = "#236D8C",
        `Vrije huur 70 m²` = "#187D89")) +
      ggplot2::labs(title =
        "Indicatieve woonlasten per huishoudtype | Noord-Holland",
                    x = NULL, y = "% van mediaan besteedbaar huishoudinkomen",
                      fill = NULL,
                    caption = "CBS 86380NED; Pararius Q3 2026. Scenario, geen hypotheektoets.") + report_theme()
  })
  new[["19"]] <- with(new_env, {
    z <- parents |>
      tidyr::pivot_longer(c("Vader-moeder", "Twee vaders", "Twee moeders"),
                         names_to = "oudertype", values_to = "aandeel")
    ggplot2::ggplot(z, ggplot2::aes(year, aandeel, colour = oudertype)) +
      ggplot2::geom_line(linewidth = 1.2) +
      ggplot2::scale_colour_manual(values = c(`Vader-moeder` = "#236D8C",
        `Twee vaders` = "#187D89", `Twee moeders` = "#D5A24E")) +
      ggplot2::labs(title =
        "Ouderkoppels in het hoogste huishoudensinkomenskwintiel",
                    x = NULL, y = "Aandeel (%)", colour = NULL,
                    caption = "CBS, tabel 3.3.3, Nederland, 2003–2023.") +
                      report_theme()
  })
  new[["20"]] <- with(new_env, {
    z <- transactions |>
      dplyr::select(region, Prijsindex = price_index_yoy_pct,
                    `Aantal transacties` = transactions_yoy_pct) |>
      tidyr::pivot_longer(-region, names_to = "indicator", values_to = "pct")
    z$region <- factor(z$region, levels = transactions$region)
    ggplot2::ggplot(z, ggplot2::aes(region, pct, fill = indicator)) +
      ggplot2::geom_col(position = "dodge", width = .7) +
      ggplot2::scale_fill_manual(values = c(Prijsindex = "#236D8C",
        `Aantal transacties` = "#187D89")) +
      ggplot2::labs(title = "Koopmarkt 2025: prijzen versus transactievolume",
                    x = NULL, y = "Jaarmutatie (%)", fill = NULL,
                    caption = "CBS/Kadaster, 22 januari 2026. Geen individuele koopfrequentie.") + report_theme()
  })
  new[["36"]] <- with(new_env, {
    z <- context_join
    label <- z |>
      dplyr::filter(Gemeente %in% c(
        "Amsterdam", "Haarlem", "Uitgeest", "Blaricum", "Den Helder", "Alkmaar"
      ))
    ggplot2::ggplot(z, ggplot2::aes(same_sex_married_per_1000_2026,
      `Prijs/inkomen`)) +
      ggplot2::geom_point(colour = "#236D8C", size = 2.7, alpha = .8) +
      ggplot2::geom_text(data = label, ggplot2::aes(label = Gemeente),
                         hjust = -.1, vjust = -.5, size = 3, check_overlap =
                           TRUE) +
      ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(.05,
        .2))) +
      ggplot2::labs(title =
        "Gemeentelijke context: bevolkingssamenstelling en betaalbaarheid",
                    x = "Gehuwden met partner van gelijk geslacht per 1.000 gehuwden (2026)",
                    y = "Koopsom / mediaan inkomen (2025)",
                    caption = "CBS 2025–2026. Geaggregeerde context; geen individuele relatie.") + report_theme()
  })
  paths <- file.path(output_dir, sprintf("figuur_%02d.png", 1:36))
  for (i in seq_len(nrow(meta))) {
    p <- if (as.character(i) %in% names(new)) new[[as.character(i)]] else
      get(sprintf("plot_%02d", i), envir = legacy, inherits = FALSE)()
    stopifnot(inherits(p, "ggplot"))
    ggplot2::ggsave(paths[i], plot = p, width = meta$breedte[i],
                   height = meta$hoogte[i], units = "in", dpi = 130,
                   device = "png", bg = "white", limitsize = TRUE)
  }
  stopifnot(length(paths) == 36L, all(file.exists(paths)),
    all(file.info(paths)$size > 1000))
  paths
}
