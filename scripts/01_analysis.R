library(dplyr)
library(tidyr)
library(ggplot2)
read_data <- function(name) {
  read.csv(file.path("data", "processed", name), check.names = FALSE,
           fileEncoding = "UTF-8", na.strings = c("", "NA"))
}
read_extract <- function(name) {
  read.csv(file.path("data", "source_extracts", name), check.names = FALSE,
           fileEncoding = "UTF-8", na.strings = c("", "NA"))
}
check_equal <- function(a, b) {
  stopifnot(isTRUE(all.equal(as.numeric(a), as.numeric(b),
                            tolerance = 1e-8, check.attributes = FALSE)))
}
source("scripts/04_reconstruct_panel.R", local = TRUE, encoding = "UTF-8")
panel <- reconstruct_panel()
context <- read_data("v9_municipal_context.csv")
parents <- read_data("v9_parent_income.csv")
transactions <- read_data("v9_transaction_growth.csv")
scenarios <- read_data("v9_household_scenarios.csv")
ws <- read_data("woonservice_pressure_2021_2025.csv")
ws_alloc <- read_data("woonservice_allocations_2025.csv")
svnk <- read_data("svnk_lottery_2023_2024.csv")
pararius <- read_data("pararius_q3_2026.csv")
stopifnot(nrow(panel) == 506, !anyDuplicated(select(panel, RegioS, year)),
          nrow(context) == 44, !anyDuplicated(context$RegioS),
          sum(is.na(panel[["Koopsom (€)"]])) == 8,
          sum(ws_alloc$total_allocations) == 2666,
          nrow(parents) == 21)
nh <- filter(panel, RegioS == "PV27", year == 2025)
local <- filter(panel, grepl("^GM", RegioS), year == 2025)
stopifnot(nrow(local) == 44, nrow(nh) == 1)
price <- panel[["Koopsom (€)"]]
annual_income <- 1000 * panel[["Mediaan besteedbaar (k€)"]]
check_equal(price / annual_income, panel[["Prijs/inkomen"]])
# Reconstruct the join from published source extracts, not from derived ratios.
prices <- read_extract("cbs_83625_prices.csv") |>
  select(RegioS, year, price = value)
incomes <- read_extract("cbs_86380_income.csv") |>
  filter(KenmerkenVanHuishoudens == "1050010", Measure == "M000933") |>
  select(RegioS, year, income_k = value)
stopifnot(!anyDuplicated(select(prices, RegioS, year)),
          !anyDuplicated(select(incomes, RegioS, year)))
joined <- panel |> select(RegioS, year) |>
  left_join(prices, by = c("RegioS", "year")) |>
  left_join(incomes, by = c("RegioS", "year")) |>
  mutate(ratio = price / (1000 * income_k))
check_equal(joined$price, price)
check_equal(joined$income_k * 1000, annual_income)
check_equal(joined$ratio, panel[["Prijs/inkomen"]])
# SQLite is a second calculation path; always close the connection.
query_price_income <- function(prices, incomes, panel) {
  connection <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(connection), add = TRUE)
  DBI::dbWriteTable(connection, "prices", prices)
  DBI::dbWriteTable(connection, "incomes", incomes)
  DBI::dbWriteTable(connection, "panel_keys", select(panel, RegioS, year))
  sql <- paste(readLines("sql/01_price_income.sql"), collapse = "\n")
  DBI::dbGetQuery(connection, sql)
}
sql_ratio <- query_price_income(prices, incomes, panel)
check_equal(sql_ratio$ratio, arrange(joined, RegioS, year)$ratio)
# Annuïteit: vaste nominale modelrente, geen hypotheekacceptatietoets.
annuity <- function(principal, annual_rate = 0.0341, years = 30) {
  r <- annual_rate / 12
  if (r == 0) return(principal / (12 * years))
  principal * r / (1 - (1 + r)^(-12 * years))
}
monthly <- annuity(nh[["Koopsom (€)"]])
scenario_r <- scenarios |> mutate(
  mortgage = 100 * monthly / (median_disposable_income_eur / 12),
  rent = 100 * 70 * 25.44 / (median_disposable_income_eur / 12)
)
check_equal(scenario_r$mortgage, scenarios$mortgage_income_pct)
check_equal(scenario_r$rent, scenarios$rent_income_pct)
coverage <- data.frame(indicator = names(panel),
                       beschikbaar = colSums(!is.na(panel)),
                       ontbrekend = colSums(is.na(panel)), row.names = NULL)
# Gemeentelijke context is geen individuele koppeling of causaliteitsbewijs.
context_join <- local |> select(RegioS, Gemeente, `Prijs/inkomen`) |>
  left_join(select(context, RegioS, same_sex_married_per_1000_2026),
            by = "RegioS")
stopifnot(nrow(context_join) == 44)
colors <- c("#236D8C", "#187D89", "#D5A24E")
theme_set(theme_minimal(base_size = 12))
plot_prices <- function() {
  local |> arrange(`Prijs/inkomen`) |>
    ggplot(aes(x = reorder(Gemeente, `Prijs/inkomen`), y = `Prijs/inkomen`)) +
    geom_col(fill = colors[1]) + coord_flip() +
    labs(x = NULL, y = "Koopsom / mediaan jaarinkomen",
         title = "Betaalbaarheid 2025")
}
plot_trend <- function() {
  panel |> filter(RegioS %in% c("PV27", "NL01")) |>
    ggplot(aes(year, `Prijs/inkomen`, colour = Gemeente)) +
    geom_line(linewidth = 1.1) + geom_point() +
    scale_colour_manual(values = colors[1:2]) +
    labs(x = NULL, y = "Koopsom / mediaan jaarinkomen", colour = NULL,
         title = "Ontwikkeling betaalbaarheid")
}
plot_parents <- function() {
  parents |> pivot_longer(c("Vader-moeder", "Twee vaders", "Twee moeders"),
                          names_to = "oudertype", values_to = "aandeel") |>
    ggplot(aes(year, aandeel, colour = oudertype)) + geom_line(linewidth = 1) +
    scale_colour_manual(values = colors) +
    labs(x = NULL, y = "Hoogste inkomenskwintiel (%)", colour = NULL,
         title = "Inkomen ouderkoppels, Nederland")
}
plot_scenarios <- function() {
  scenario_r |> select(household_type, Hypotheek = mortgage, Huur = rent) |>
    pivot_longer(-household_type, names_to = "vorm", values_to = "quote") |>
    ggplot(aes(household_type, quote, fill = vorm)) +
    geom_col(position = "dodge") + coord_flip() +
    scale_fill_manual(values = colors[1:2]) +
    labs(x = NULL, y = "% besteedbaar inkomen", fill = NULL,
         title = "Indicatieve woonlasten per huishoudtype")
}
plot_social <- function() {
  ggplot(ws, aes(year, success_pct)) +
    geom_line(colour = colors[1], linewidth = 1) +
    geom_point(colour = colors[1], size = 2) +
    labs(x = NULL, y = "Gepubliceerde slaagkans (%)", title = "Woonservice")
}
plot_lottery <- function() {
  ggplot(svnk, aes(factor(year), published_success_pct, fill = model)) +
    geom_col(position = "dodge") + scale_fill_manual(values = colors[1:2]) +
    labs(x = NULL, y = "Gepubliceerde slaagkans (%)", fill = NULL,
         title = "SVNK: inschrijftijd en loting")
}
