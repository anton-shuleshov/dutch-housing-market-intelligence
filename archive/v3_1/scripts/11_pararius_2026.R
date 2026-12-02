# Q3 2026 update. Frozen, manually transcribed published aggregates, with PDF page per row.
# Source after scripts/03_analysis.R. Do not mix with the Q4 2025 benchmark.
par26 <- readr::read_csv('data/processed/pararius_q3_2026.csv',show_col_types=FALSE,
  col_types=readr::cols(metric=readr::col_character(),category=readr::col_character(),period=readr::col_character(),value=readr::col_double(),unit=readr::col_character(),pdf_page=readr::col_integer(),note=readr::col_character()))
par_value <- function(m,c='Nederland',t='2026Q3') {
  v <- par26$value[par26$metric==m & par26$category==c & par26$period==t]
  stopifnot(length(v)==1,is.finite(v));v
}
stopifnot(!anyDuplicated(par26[c('metric','category','period')]),all(is.finite(par26$value)),all(par26$pdf_page %in% 4:18),
  sum(par26$value[par26$metric=='lettings_segment'])==par_value('lettings'),
  abs(sum(par26$value[par26$metric=='supply_share'])-100)<.11,
  abs(sum(par26$value[par26$metric=='response_share'])-100)<.11,
  abs(sum(par26$value[par26$metric=='finish_share'])-100)<.11)
par_kpi <- function() {
  m <- c('monthly_rent','new_listings','responses','area','days_online','tightness')
  names <- c('Maandhuur (€)','Nieuw aanbod','Reacties per woning','Woonoppervlak (m²)','Dagen online','Krapte-indicator')
  tibble::tibble(Indicator=names,`Q3 2025`=vapply(m,par_value,numeric(1),t='2025Q3'),`Q3 2026`=vapply(m,par_value,numeric(1))) |>
    mutate(`Verandering (%)`=round(100*(`Q3 2026`/`Q3 2025`-1),1))
}
par_segments <- par26 |> filter(metric %in% c('supply_share','response_share')) |>
  select(category,metric,value) |> tidyr::pivot_wider(names_from=metric,values_from=value) |>
  mutate(demand_supply=response_share/supply_share)
plot_par_segments <- function() par_segments |> select(category,supply_share,response_share) |>
  tidyr::pivot_longer(-category,names_to='indicator',values_to='pct') |>
  mutate(category=factor(category,levels=c('Tot € 1.500','€ 1.500–2.000','Boven € 2.000')),
    indicator=recode(indicator,supply_share='Aandeel aanbod',response_share='Aandeel reacties')) |>
  ggplot(aes(category,pct,fill=indicator))+geom_col(position=position_dodge(.8),width=.7)+
  geom_text(aes(label=fmt_pct(pct)),position=position_dodge(.8),vjust=-.4,size=3.6)+
  scale_fill_manual(values=c('Aandeel aanbod'=blue,'Aandeel reacties'=gold))+scale_y_continuous(expand=expansion(mult=c(0,.18)))+
  labs(title='De vraag concentreert zich in het betaalbare segment',subtitle='Vrije sector, Q3 2026: aanbod versus reacties',x=NULL,y='Aandeel (%)',fill=NULL,caption='Bron: Pararius Q3 2026, PDF p.7. Afgeronde aandelen; geen individuele kans.')+report_theme()
plot_par_rings <- function() {
  z <- par26 |> filter(metric=='finish_share') |> arrange(desc(value)) |> mutate(category=factor(category,levels=category),label=fmt_pct(value))
  ggplot(z,aes(x=2,y=value,fill=category))+geom_col(width=.8,color='white',linewidth=.7)+
    geom_text(aes(label=label),position=position_stack(vjust=.5),size=4,color='white',fontface='bold')+
    coord_polar(theta='y')+xlim(.2,2.5)+scale_fill_manual(values=c('Gestoffeerd'=blue,'Gemeubileerd'=teal,'Kaal'=gold))+
    labs(title='Bijna de helft wordt gestoffeerd verhuurd',subtitle='Oplevervormen bij bekende oplevervorm, Q3 2026',fill=NULL,caption='Bron: Pararius Q3 2026, PDF p.16. Som 99,9% door afronding.')+
    report_theme()+theme(axis.text=element_blank(),axis.title=element_blank(),panel.grid=element_blank(),axis.ticks=element_blank())
}
plot_par_rent <- function() par26 |> filter(metric=='rent_area',category %in% c('Nederland','Noord-Holland','Amsterdam','Haarlem','Amstelveen','Rotterdam','Den Haag','Utrecht (stad)','Eindhoven','Zwolle')) |>
  mutate(category=reorder(category,value),reference=if_else(category=='Nederland','Landelijke referentie','Stad / provincie')) |>
  ggplot(aes(category,value,fill=reference))+geom_col(width=.68)+geom_text(aes(label=sprintf('€ %.2f',value)),hjust=-.12,size=3.5)+coord_flip(clip='off')+
  expand_limits(y=34)+scale_fill_manual(values=c('Landelijke referentie'=gold,'Stad / provincie'=blue))+
  labs(title='Haarlem en Amsterdam blijven duur',subtitle='Vrije-sectorhuur per m² per maand, Q3 2026',x=NULL,y='€ / m² / maand',fill=NULL,caption='Bron: Pararius Q3 2026, PDF pp.15, 17–18. Selectie; geen gemiddelde van alle huurcontracten.')+report_theme()
plot_par_selloff <- function() par26 |> filter(metric=='selloff_segment_share') |>
  ggplot(aes(period,value,color=category,group=category))+geom_line(linewidth=1.2)+geom_point(size=3)+geom_text(aes(label=fmt_pct(value)),vjust=-.8,size=3.8)+
  scale_color_manual(values=c('Middenhuur'=blue,'Boven € 2.000'=gold))+scale_y_continuous(limits=c(0,40))+
  labs(title='De samenstelling van uitponding verschuift',subtitle='Aandeel van twee geselecteerde huursegmenten binnen uitponding',x=NULL,y='Aandeel (%)',color=NULL,caption='Bron: Pararius Q3 2026, PDF p.13. Geen absolute aantallen of volledige verdeling.')+report_theme()
plot_par_growth <- function() par26 |> filter(metric %in% c('annual_growth','growth_since_2021')) |>
  mutate(metric=recode(metric,annual_growth='T.o.v. Q3 2025',growth_since_2021='Sinds 2021')) |>
  ggplot(aes(category,value,fill=category))+geom_col(width=.65)+geom_text(aes(label=fmt_pct(value)),vjust=-.35,size=3.7)+
  facet_wrap(~metric,scales='free_y')+scale_fill_manual(values=c('Huurprijs per m²'=teal,'Koopprijzen'=blue,'Inflatie'=gold),guide='none')+
  scale_y_continuous(expand=expansion(mult=c(0,.2)))+labs(title='Huurprijs per m² stijgt sneller dan inflatie',subtitle='Gepubliceerde groeipercentages; eigen schaal per paneel',x=NULL,y='Groei (%)',caption='Bron: Pararius Q3 2026, PDF p.11. Koopprijzen en inflatie Q3 2026: juli en augustus.')+report_theme()+theme(axis.text.x=element_text(size=9))
