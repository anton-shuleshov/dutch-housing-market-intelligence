# Shared calculations and graphics. All inputs are local frozen CSV files.
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(scales)
load_local <- function(name) read_csv(file.path('data','processed',name), show_col_types=FALSE)
focus <- c('Amsterdam','Haarlem','Alkmaar','Uitgeest','Heemstede','Beverwijk','Heemskerk','Velsen','Zandvoort','Bloemendaal')
# Join from independent source tables, not from a precomputed ratio.
price_raw <- load_local('cbs_municipal_sale_prices.csv')
income_raw <- load_local('cbs_municipal_income.csv')
ratio_data <- price_raw |> select(year, municipality, region_code, average_sale_price_eur) |>
  inner_join(income_raw |> filter(income_measure=='median_disposable') |>
    select(year, region_code, median_disposable_income_eur=household_income_eur, income_status=status),
    by=c('year','region_code')) |>
  mutate(price_to_income_ratio=average_sale_price_eur/median_disposable_income_eur)
stopifnot(nrow(ratio_data)==nrow(price_raw), !anyDuplicated(ratio_data[c('year','region_code')]))
nl15 <- ratio_data |> filter(municipality=='Nederland',year==2015)
nl25 <- ratio_data |> filter(municipality=='Nederland',year==2025)
alloc_data <- load_local('woonservice_allocations_2025.csv')
pressure_data <- load_local('woonservice_pressure_2021_2025.csv')
permit_data <- load_local('cbs_municipal_permits.csv')
owner26 <- load_local('cbs_ownership_national_2026.csv')
allocation_n <- sum(alloc_data$total_allocations)
fmt_n <- function(x) format(round(x),big.mark='.',decimal.mark=',',trim=TRUE)
fmt_pct <- function(x) paste0(format(round(x,1),nsmall=1,decimal.mark=',',trim=TRUE),'%')
blue <- '#236D8C'; ink <- '#102A49'; gold <- '#D5A24E'; teal <- '#278C83'; pale <- '#E4EBF0'; muted <- '#536B7D'
report_theme <- function() theme_minimal(base_size=12) + theme(
  plot.title=element_text(face='bold',size=17,color=ink),
  plot.subtitle=element_text(color=muted,size=11),
  plot.caption=element_text(color=muted,size=9,hjust=0),
  panel.grid.minor=element_blank(),legend.position='bottom',
  plot.margin=margin(12,20,15,12),axis.title=element_text(color=ink))
kpi_cards <- function() {
  values <- c(paste0('€ ',fmt_n(nl25$average_sale_price_eur)),paste0(format(round(nl25$price_to_income_ratio,1),decimal.mark=','),'×'),fmt_n(allocation_n),fmt_pct(tail(pressure_data$success_pct,1)))
  labels <- c('Gemiddelde verkoopprijs NL · 2025','Prijs / mediaan besteedbaar inkomen NL · 2025*','Verhuringen IJmond/Zuid-Kennemerland · 2025','Slaagkans Woonservice · 2025')
  cat('<div class="kpi-grid">',paste0('<div class="kpi"><strong>',values,'</strong><small>',labels,'</small></div>',collapse=''),'</div>\n\n*Inkomen 2025 voorlopig. Regionale cijfers omvatten zeven gemeenten.\n\n',sep='')
}
plot_growth <- function() {
  z <- ratio_data |> filter(municipality %in% c('Nederland','Amsterdam','Haarlem','Uitgeest')) |>
    select(municipality,year,Verkoopprijs=average_sale_price_eur,Inkomen=median_disposable_income_eur) |>
    pivot_longer(c(Verkoopprijs,Inkomen),names_to='metric',values_to='amount') |>
    group_by(municipality,metric) |> mutate(idx=100*amount/amount[year==2015]) |> ungroup()
  ggplot(z,aes(year,idx,color=metric)) + geom_hline(yintercept=100,color=pale) +
    geom_line(linewidth=1.2) + geom_point(size=1.4) + facet_wrap(~municipality,ncol=2) +
    scale_color_manual(values=c(Verkoopprijs=blue,Inkomen=gold)) +
    scale_x_continuous(breaks=c(2015,2020,2025)) +
    labs(title='Verkoopprijzen groeien sneller dan inkomens',subtitle='Nominale ontwikkeling; 2015 = 100; 2025 inkomen voorlopig',x=NULL,y='Index',color=NULL,caption='Bron: CBS 83625NED / 86380NED. Gemiddelde verkoopprijs, geen constante-kwaliteit index.') + report_theme()
}
plot_heatmap <- function() {
  order <- ratio_data |> filter(year==2025,municipality %in% c(focus,'Nederland')) |> arrange(price_to_income_ratio) |> pull(municipality)
  z <- ratio_data |> filter(municipality %in% order) |> mutate(municipality=factor(municipality,levels=order), label=sprintf('%.1f',price_to_income_ratio))
  ggplot(z,aes(factor(year),municipality,fill=price_to_income_ratio)) + geom_tile(color='white',linewidth=.7) +
    geom_text(aes(label=label,color=price_to_income_ratio>=11),size=3) + scale_color_manual(values=c('TRUE'='white','FALSE'=ink),guide='none') +
    scale_fill_gradient(low='#E8F3F4',high='#164B72',name='Verhouding') +
    labs(title='Relatieve prijsdruk verschilt sterk per gemeente',subtitle='Gemiddelde verkoopprijs / mediaan besteedbaar jaarinkomen',x=NULL,y=NULL,caption='Bron: CBS 83625NED / 86380NED. 2025 voorlopig.') + report_theme() + theme(panel.grid=element_blank())
}
plot_benchmark <- function() {
  z <- ratio_data |> filter(year==2025,municipality %in% c(focus,'Nederland')) |> mutate(municipality=reorder(municipality,price_to_income_ratio),referentie=if_else(municipality=='Nederland','Landelijk','Gemeente'))
  ggplot(z,aes(municipality,price_to_income_ratio,fill=referentie)) + geom_col(width=.68) +
    geom_hline(yintercept=nl25$price_to_income_ratio,linetype=2,color=gold,linewidth=.8) +
    geom_text(aes(label=sprintf('%.1f×',price_to_income_ratio)),hjust=-.15,size=3.5) +
    coord_flip(clip='off') + expand_limits(y=max(z$price_to_income_ratio)*1.16) +
    scale_fill_manual(values=c(Landelijk=gold,Gemeente=blue)) +
    labs(title='Landelijke referentie: 9,7 keer het jaarinkomen',subtitle='Tien geselecteerde gemeenten en Nederland; 2025',x=NULL,y='Prijs / inkomen',fill=NULL,caption='Bron: CBS 83625NED / 86380NED. Geen hypotheeknorm; inkomen voorlopig.') + report_theme()
}
# A reusable ring with a correct denominator. Separate panels avoid overlap.
ring_plot <- function(z, main_title, sub_title, source_note) {
  z <- z |> mutate(group=factor(group,levels=unique(group)),fraction=value/total)
  # Explicit annular polygons: the angular extent is proportional to the value.
  # Cartesian coordinates + fixed aspect ratio avoid distorted rings in HTML.
  arc <- function(start,end,group,part) {
    a <- seq(start,end,length.out=181)
    tibble(group=group,part=part,x=c(sin(a),.68*sin(rev(a))),
           y=c(cos(a),.68*cos(rev(a))))
  }
  segments <- bind_rows(lapply(seq_len(nrow(z)),function(i) {
    angle <- 2*pi*z$fraction[i]
    bind_rows(arc(0,angle,z$group[i],'Aandeel'),arc(angle,2*pi,z$group[i],'Overig'))
  }))
  centers <- z |> mutate(label=paste0(fmt_pct(100*fraction),'\n',fmt_n(value),' / ',fmt_n(total)))
  ggplot(segments,aes(x,y,fill=part,group=part)) + geom_polygon(color='white',linewidth=.5) +
    geom_text(data=centers,aes(x=0,y=0,label=label),inherit.aes=FALSE,color=ink,fontface='bold',size=4.1,lineheight=.95) +
    coord_fixed(xlim=c(-1.08,1.08),ylim=c(-1.08,1.08)) + facet_wrap(~group,nrow=1) +
    scale_fill_manual(values=c(Aandeel=teal,Overig=pale)) +
    labs(title=main_title,subtitle=sub_title,caption=source_note) + theme_void(base_size=12) +
    theme(strip.text=element_text(face='bold',size=12,color=ink),legend.position='none',
      plot.title=element_text(face='bold',size=17,color=ink),plot.subtitle=element_text(color=muted,size=11),
      plot.caption=element_text(color=muted,size=9,hjust=0),plot.margin=margin(14,15,14,15))
}
plot_rings <- function() {
  z <- tibble(group=c('Aanbodmodel','Urgentie','Statushouders'),value=c(sum(alloc_data$offer_model),sum(alloc_data$urgency_total),sum(alloc_data$statusholders_via_mediation)),total=allocation_n)
  ring_plot(z,'Drie perspectieven op dezelfde 2.666 verhuringen','Gekleurd = aandeel; licht = overige verhuringen binnen hetzelfde totaal','Bron: Woonservice 2025, tabel 4-2/4-3, p.24. De kenmerken overlappen.')
}
plot_ownership <- function() {
  z <- tibble(group=c('Koopwoningen','Corporatiebezit','Overige huur'),value=c(owner26$owner_occupied,owner26$corporations,owner26$rental_total-owner26$corporations),total=owner26$total_stock)
  ring_plot(z,'De woningvoorraad op 1 januari 2026','Aandelen in de totale landelijke voorraad; onbekend blijft onderdeel van de noemer','Bron: CBS 86286NED, landelijke export. Corporatiebezit is niet hetzelfde als sociale huur.')
}
plot_pressure <- function() {
  z <- pressure_data |> transmute(year, `Slaagkans (%)`=success_pct,`Reacties per advertentie`=responses/advertisements,`Inschrijftijd (jaar)`=registration_years,`Zoektijd (jaar)`=search_years) |>
    pivot_longer(-year,names_to='indicator',values_to='value')
  ggplot(z,aes(year,value)) + geom_vline(xintercept=2023,linetype=2,color=gold) +
    geom_line(color=blue,linewidth=1.2) + geom_point(color=blue,size=2.5) +
    geom_text(aes(label=round(value,1)),vjust=-.8,size=3.1,color=ink) + facet_wrap(~indicator,scales='free_y',ncol=2) +
    scale_x_continuous(breaks=2021:2025) + scale_y_continuous(expand=expansion(mult=c(.1,.23))) +
    labs(title='De regionale concurrentie wordt sterker',subtitle='Eigen schaal per indicator; stippellijn = uitbreiding systeem in 2023',x=NULL,y=NULL,caption='Bron: Woonservice 2025, tabel 1-1, p.7. Zoek- en inschrijftijd: aanbodmodel excl. urgenten.') + report_theme()
}
plot_permits <- function() {
  z <- permit_data |> filter(municipality %in% focus) |> select(year,municipality,permitted_dwellings) |>
    complete(municipality,year=2015:2025)
  ggplot(z,aes(year,permitted_dwellings)) + geom_col(fill=blue,width=.75,na.rm=TRUE) +
    geom_point(data=filter(z,is.na(permitted_dwellings)),aes(y=0),shape=4,color='#B54D32',size=2) +
    facet_wrap(~municipality,scales='free_y',ncol=3) + scale_x_continuous(breaks=c(2015,2020,2025)) +
    labs(title='Bouwvergunningen: sterk wisselende jaarvolumes',subtitle='Eigen schaal per gemeente; rood kruis = onvolledig jaar (geen nul)',x=NULL,y='Vergunde woningen',caption='Bron: CBS 83671NED. Alleen vier volledige kwartalen; 2025 deels voorlopig.') + report_theme()
}
# Use a fresh in-memory SQLite database; independent of the active RStudio session.
sql_ratio_check <- function() {
  con <- DBI::dbConnect(RSQLite::SQLite(),':memory:')
  on.exit(DBI::dbDisconnect(con),add=TRUE)
  DBI::dbWriteTable(con,'prices',price_raw)
  DBI::dbWriteTable(con,'income',income_raw)
  sql <- paste('SELECT p.year, p.region_code, p.municipality,',
    '1.0*p.average_sale_price_eur/i.household_income_eur AS ratio',
    'FROM prices p INNER JOIN income i ON p.year=i.year AND p.region_code=i.region_code',
    "WHERE i.income_measure='median_disposable' AND i.household_income_eur>0",'ORDER BY p.region_code,p.year')
  out <- DBI::dbGetQuery(con,sql)
  r <- ratio_data |> arrange(region_code,year)
  stopifnot(nrow(out)==nrow(r),identical(as.character(out$region_code),as.character(r$region_code)),all(out$year==r$year),all(abs(out$ratio-r$price_to_income_ratio)<1e-9))
  out
}
