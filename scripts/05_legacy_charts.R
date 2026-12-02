# Historische R-grafieken, herleid tot de 32 originele figuren van V3.1.
read_data <- function(name) {
  path <- file.path('data', 'processed', name)
  if (!file.exists(path)) stop('Ontbrekend databestand: ', path,
                                '. Start vanuit de projectmap; zie README.md.')
  read_csv(path, show_col_types = FALSE)
}
prices <- read_data('cbs_municipal_sale_prices.csv')
income <- read_data('cbs_municipal_income.csv')
aff <- read_data('cbs_price_to_income_ratio.csv')
index <- read_data('cbs_national_house_price_index_monthly.csv')
housing <- read_data('cbs_national_housing_stock_mutations.csv')
rent <- read_data('cbs_national_rent_increase.csv')
alloc <- read_data('woonservice_allocations_2025.csv')
alloc_year <- read_data('woonservice_allocation_yearly_2021_2025.csv')
permits <- read_data('cbs_municipal_permits.csv')
pressure <- read_data('woonservice_pressure_2021_2025.csv')
ownership <- read_data('cbs_ownership_national_2021_2025.csv')
details <- read_data('woonservice_allocation_details_2025.csv')
dvi <- read_data('dvi2024_reported_sales.csv')

focus <- c('Amsterdam', 'Haarlem', 'Alkmaar', 'Uitgeest', 'Heemstede',
           'Beverwijk', 'Heemskerk', 'Velsen', 'Zandvoort', 'Bloemendaal')
accent <- '#1c6d88'
fmt_euro <- function(x) paste0('€ ', format(round(x), big.mark = '.',
  decimal.mark = ',', trim = TRUE))
latest_prices <- prices |> filter(year == 2025, municipality %in% focus)
latest_aff <- aff |> filter(year == 2025, municipality %in% focus)
lowest_ratio <- latest_aff |> slice_min(price_to_income_ratio, n = 1,
  with_ties = FALSE)
highest_ratio <- latest_aff |> slice_max(price_to_income_ratio, n = 1,
  with_ties = FALSE)
selected_2025 <- latest_prices |> filter(municipality %in% c('Amsterdam',
  'Haarlem', 'Alkmaar', 'Uitgeest')) |>
  arrange(desc(average_sale_price_eur))
stopifnot(sum(alloc$total_allocations) == 2666,
          sum(alloc$offer_model) == 2033,
          sum(alloc$direct_mediation) == 633,
          sum(alloc$urgency_total) == 546,
          all(!is.na(aff$price_to_income_ratio)))

plot_01 <- function() {
  alloc |>
    select(municipality, offer_model, direct_mediation) |>
    pivot_longer(-municipality, names_to = 'route', values_to = 'n') |>
    mutate(route = recode(route, offer_model = 'Aanbodmodel', direct_mediation =
      'Bemiddeling'),
           municipality = factor(municipality, levels = alloc$municipality)) |>
    ggplot(aes(municipality, n, fill = route)) +
    geom_col(width = .75) +
    scale_fill_manual(values = c('Aanbodmodel' = '#236d8c', 'Bemiddeling' =
      '#e4a553')) +
    labs(title = 'Hoe worden sociale huurwoningen toegewezen?',
         subtitle = 'Aantal verhuringen per gemeente, 2025',
         x = NULL, y = 'Aantal verhuringen', fill = NULL,
         caption = 'Bron: Woonservice Trendmonitor 2025, tabel 4-2, p. 24. Uitgeest valt buiten deze regio.') +
    theme_minimal(base_size = 13) +
    theme(axis.text.x = element_text(angle = 30, hjust = 1)) +
    theme(plot.title = element_text(face = 'bold', size = 17, color =
      '#102a49'),
          plot.subtitle = element_text(color = '#5e748c', size = 11),
          plot.caption = element_text(color = '#6c7f8f', size = 9),
          panel.grid.minor = element_blank(), legend.position = 'bottom',
          plot.margin = margin(12, 16, 16, 12))
}

plot_02 <- function() {
  plot_rings()
}

plot_03 <- function() {
  alloc |>
    mutate(urgency_share = 100*urgency_total/total_allocations,
           municipality = reorder(municipality, urgency_share)) |>
    ggplot(aes(municipality, urgency_share)) +
    geom_col(fill = '#c18d45', width = .68) +
    geom_text(aes(label = paste0(round(urgency_share), '%')), hjust = -.2,
      fontface = 'bold', size = 3.7) +
    coord_flip(clip = 'off') +
    expand_limits(y = 45) +
    labs(title = 'Aandeel verhuringen aan urgente woningzoekenden',
         subtitle = 'Urgentie via aanbodmodel én bemiddeling, 2025',
         x = NULL, y = 'Percentage van alle verhuringen',
         caption = 'Bron: Woonservice Trendmonitor 2025, tabel 4-3, p. 24.') +
    theme_minimal(base_size = 13) +
    theme(plot.title = element_text(face = 'bold', size = 17, color =
      '#102a49'),
          plot.subtitle = element_text(color = '#5e748c', size = 11),
          plot.caption = element_text(color = '#6c7f8f', size = 9),
          panel.grid.minor = element_blank(), legend.position = 'bottom',
          plot.margin = margin(12, 16, 16, 12))
}

plot_04 <- function() {
  pressure |> select(year, registered, active) |>
    pivot_longer(-year, names_to = 'type', values_to = 'n') |>
    mutate(type = recode(type, registered = 'Ingeschreven', active =
      'Actief')) |>
    ggplot(aes(year, n, color = type)) + geom_line(linewidth = 1.1) +
      geom_point(size = 2) +
    scale_x_continuous(breaks = 2021:2025) +
    scale_y_continuous(labels = label_number(big.mark = '.', decimal.mark =
      ',')) +
    scale_color_manual(values = c(Ingeschreven = '#29577c', Actief =
      '#47948f')) +
    labs(title = 'Meer woningzoekenden in het regionale systeem', x = NULL, y =
      'Woningzoekenden', color = NULL, caption =
      'Bron: Woonservice 2025, tabel 1-1, p. 7. Woonopmaat aangesloten in 2023.') +
    theme_minimal(base_size = 12) + theme(legend.position = 'bottom')
}

plot_05 <- function() {
  plot_pressure()
}

plot_06 <- function() {
  details |> group_by(category) |> summarise(n = sum(allocations), .groups =
    'drop') |>
    filter(n>0) |> slice_max(n, n = 10, with_ties = FALSE) |>
    ggplot(aes(reorder(category, n), n)) + geom_col(fill = '#236d8c') +
    geom_text(aes(label = n), hjust = -.12, size = 3) + coord_flip(clip =
      'off') +
    expand_limits(y = 1900) + labs(title =
      'Tien meest voorkomende toewijzingscategorieën', x = NULL, y =
      'Verhuringen', caption =
      'Bron: Woonservice, tabel 4-2, p. 24. Niet alle categorieën zijn afgebeeld.') + theme_minimal(base_size = 11)
}

plot_07 <- function() {
  plot_ws_household()
}

plot_08 <- function() {
  with_children_types <- c('Eenoudergezin', 'Gezin 1 kind',
    'Gezin meerdere kinderen', 'Meerpersoons met kinderen')
  z <- tibble(group = c('Alleenstaand', '2-persoons', 'Met kinderen'), value =
    c(sum(ws_hh$lettings[ws_hh$household == 'Alleenstaand']),
    sum(ws_hh$lettings[ws_hh$household == '2-persoons']),
    sum(ws_hh$lettings[ws_hh$household %in% with_children_types])), total =
    sum(ws_hh$lettings))
  ring_plot(z, 'Drie huishoudtypen in de sociale verhuur',
    'Elk paneel heeft dezelfde noemer; overig en onbekend niet als aparte ring',
    'Bron: Woonservice 2025, figuur 2-3 p.15. Met kinderen = vier gepubliceerde categorieën samen.')
}

plot_09 <- function() {
  plot_ws_age()
}

plot_10 <- function() {
  plot_uitgeest()
}

plot_11 <- function() {
  svnk_let |> filter(municipality %in% c('Uitgeest', 'Heiloo', 'Castricum',
    'Bergen')) |> ggplot(aes(year, lettings, color = municipality)) +
    geom_line(linewidth = 1) + geom_point(size = 2) +
    scale_x_continuous(breaks = 2020:2024) + labs(title =
    'Verhuringen in vier SVNK-gemeenten', x = NULL, y = 'Verhuringen', color =
    NULL, caption = 'Bron: SVNK jaarrapportages 2023/2024, tabel 4b.') +
    report_theme()
}

plot_12 <- function() {
  plot_svnk_lottery()
}

plot_13 <- function() {
  plot_svnk_age()
}

plot_14 <- function() {
  plot_svnk_hh()
}

plot_15 <- function() {
  svnk_status |> ggplot(aes(municipality, lettings, fill = factor(year))) +
    geom_col(position = 'dodge') + coord_flip() + scale_fill_manual(values =
    c('2023' = blue, '2024' = teal)) + labs(title =
    'Verhuringen aan vergunninghouders', subtitle =
    'Woningen, niet aantal personen; SVNK 2023–2024', x = NULL, y =
    'Verhuringen', fill = 'Jaar', caption =
    'Bron: SVNK, tabel 5b in beide jaarrapportages. Dit is een bemiddelingsdoelgroep.') + report_theme()
}

plot_16 <- function() {
  load_local('svnk_mediation_2023.csv') |> mutate(reason = reorder(reason,
    lettings)) |> ggplot(aes(reason, lettings)) + geom_col(fill = blue) +
    geom_text(aes(label = lettings), hjust = -.2) + coord_flip(clip = 'off') +
    expand_limits(y = 240) + labs(title =
    'Waarom woningen rechtstreeks worden bemiddeld', subtitle =
    '468 bemiddelingen; SVNK 2023', x = NULL, y = 'Verhuringen', caption =
    'Bron: SVNK 2023, tabel 5a. WMO/Miva betreft aangepaste woningen, geen aantal personen met een beperking.') + report_theme()
}

plot_17 <- function() {
  svnk_recent |> select(year, active_seekers, lettings, mean_responses,
    registration_years, success_pct) |> pivot_longer(-year, names_to =
    'indicator', values_to = 'value') |> mutate(indicator = recode(indicator,
    active_seekers = 'Actieve zoekers', lettings = 'Verhuringen',
    mean_responses = 'Reacties / advertentie', registration_years =
    'Inschrijftijd (jaar)', success_pct = 'Slaagkans (%)')) |>
    ggplot(aes(factor(year), value, group = 1)) + geom_line(color = blue,
    linewidth = 1) + geom_point(color = teal, size = 3) + geom_text(aes(label =
    value), vjust = -.8, size = 3.3) + facet_wrap(~indicator, scales = 'free_y',
    ncol = 3) + scale_y_continuous(expand = expansion(mult = c(.15, .2))) +
    labs(title = 'Meer aanbod én meer concurrentie in SVNK', subtitle =
    '2024–2025 volgens Kennemer Wonen; eigen schaal per paneel', x = NULL, y =
    NULL, caption =
    'Bron: Kennemer Wonen jaarverslag 2025 p.26. Bron noemt 1.918 in 2024, SVNK-rapport zelf 1.919.') + report_theme()
}

plot_21 <- function() {
  plot_par_segments()
}

plot_22 <- function() {
  plot_par_rent()
}

plot_23 <- function() {
  plot_par_rings()
}

plot_24 <- function() {
  plot_par_selloff()
}

plot_25 <- function() {
  plot_par_growth()
}

plot_26 <- function() {
  housing |> filter(metric %in% c('new_construction', 'demolition'),
    year >= 2015) |>
    mutate(metric = recode(metric, new_construction = 'Nieuwbouw', demolition =
      'Sloop')) |>
    ggplot(aes(year, value, color = metric)) +
    geom_line(linewidth = 1.2) + geom_point(size = 1.6) +
    scale_y_continuous(labels = label_number(big.mark = '.', decimal.mark =
      ',')) +
    scale_color_manual(values = c('Nieuwbouw' = '#266f85', 'Sloop' =
      '#d09b53')) +
    labs(title = 'Nieuwbouw en sloop van woningen in Nederland',
         subtitle = 'Aantal woningen per jaar • nationale reeks', x = NULL, y =
           'Aantal woningen', color = NULL,
         caption = 'Bron: CBS 82235NED. Bouwvergunningen zijn iets anders dan gereedgekomen woningen.') +
    theme_minimal(base_size = 13) +
    theme(plot.title = element_text(face = 'bold', size = 17, color =
      '#102a49'),
          plot.subtitle = element_text(color = '#5e748c', size = 11),
          plot.caption = element_text(color = '#6c7f8f', size = 9),
          panel.grid.minor = element_blank(), legend.position = 'bottom',
          plot.margin = margin(12, 16, 16, 12))
}

plot_27 <- function() {
  plot_permits()
}

plot_28 <- function() {
  plot_gender()
}

plot_29 <- function() {
  plot_household_mix()
}

plot_30 <- function() {
  plot_population_age()
}

plot_31 <- function() {
  plot_stock()
}

plot_32 <- function() {
  plot_woz()
}

plot_33 <- function() {
  plot_map('price_to_income_ratio', 'Relatieve betaalbaarheid in Noord-Holland',
    'Gemiddelde verkoopprijs / mediaan besteedbaar huishoudinkomen, 2025',
    'Prijs/inkomen')
}

plot_34 <- function() {
  plot_map('corporation_pct', 'Corporatiebezit in de geselecteerde gemeenten',
    'Aandeel van de woningvoorraad, CBS 2025', 'Aandeel (%)')
}

plot_35 <- function() {
  plot_build_intensity()
}
