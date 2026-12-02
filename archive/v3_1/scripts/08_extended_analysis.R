# V3: all figures are computed from frozen data, with explicit denominators.
# Source after scripts/03_analysis.R.
market_rent <- load_local('pararius_rent_q4_2025.csv')
svnk_models <- load_local('svnk_models_2022_2024.csv')
svnk_let <- load_local('svnk_municipality_2020_2024.csv')
svnk_lot <- load_local('svnk_lottery_2023_2024.csv')
svnk_recent <- load_local('svnk_pressure_2024_2025.csv')
svnk_age <- load_local('svnk_age_2024.csv')
svnk_hh <- load_local('svnk_household_size_2024.csv')
svnk_status <- load_local('svnk_statusholders_2023_2024.csv')
ws_hh <- load_local('woonservice_household_2025.csv')
ws_age <- load_local('woonservice_age_2025.csv')
nl_population <- load_local('cbs_population_national_2025.csv')
demography <- load_local('cbs_demography_2025.csv')
mortgage <- load_local('ecb_mortgage_monthly.csv') |> mutate(date=as.Date(paste0(month,'-01')),year=as.integer(substr(month,1,4)))
municipal_map <- sf::st_read('data/processed/municipal_boundaries_2025.gpkg',quiet=TRUE)
regional <- ratio_data |> filter(year==2025,municipality %in% focus) |>
  inner_join(demography |> select(-municipality),by=c('region_code','year'))
stopifnot(nrow(regional)==10,!anyDuplicated(regional$region_code))
# Gross mortgage cash flow; scenario, not a bank's underwriting calculation.
annuity <- function(principal,rate_pct,years=30) {
  r <- rate_pct/1200
  ifelse(r==0,principal/(years*12),principal*r/(1-(1+r)^(-years*12)))
}
annual_rates <- mortgage |> group_by(year) |> summarise(rate_pct=mean(rate_pct),months=n(),.groups='drop')
stopifnot(all(annual_rates$months==12))
mortgage_scenario <- ratio_data |> inner_join(annual_rates,by='year') |>
  mutate(monthly_payment=annuity(average_sale_price_eur,rate_pct), payment_to_income_pct=1200*monthly_payment/median_disposable_income_eur)
plot_rates <- function() ggplot(mortgage,aes(date,rate_pct)) + geom_area(fill=blue,alpha=.10)+geom_line(color=blue,linewidth=1)+
  labs(title='De financieringsrente beweegt mee met de markt',subtitle='Nieuwe leningen voor woningaankoop, Nederland, maandcijfers',x=NULL,y='Rente (%)',caption='Bron: ECB MIR, nieuwe contracten; nominale rente, geen APRC.')+report_theme()
plot_mortgage <- function() mortgage_scenario |> filter(municipality %in% c('Nederland','Amsterdam','Haarlem','Uitgeest')) |>
  ggplot(aes(year,monthly_payment,color=municipality))+geom_line(linewidth=1.05)+geom_point(size=1.3)+scale_y_continuous(labels=label_currency(prefix='€ ',big.mark='.',decimal.mark=','))+
  labs(title='Prijs én rente bepalen de modelmatige hypotheeklast',subtitle='30 jaar annuïtair, 100% van gemiddelde verkoopprijs; gemiddelde jaarrente',x=NULL,y='Bruto maandbedrag',color=NULL,caption='Bron: CBS verkoopprijzen, ECB MIR. Geen offerte; exclusief belastingen, kosten en onderhoud.')+report_theme()
plot_rent_level <- function() market_rent |> mutate(area=reorder(area,eur_per_m2_month),reference=if_else(area %in% c('Nederland','Noord-Holland'),'Referentie','Stad')) |>
  ggplot(aes(area,eur_per_m2_month,fill=reference))+geom_col(width=.66)+geom_text(aes(label=sprintf('€ %.2f',eur_per_m2_month)),hjust=-.12,size=3.5)+coord_flip(clip='off')+expand_limits(y=max(market_rent$eur_per_m2_month)*1.22)+scale_fill_manual(values=c(Referentie=gold,Stad=blue))+
  labs(title='Vrije-sectorhuur: Noord-Holland is duur',subtitle='Gemiddelde huurprijs per m² per maand, 2025 Q4',x=NULL,y='€ / m² / maand',fill=NULL,caption='Bron: Pararius Huurmonitor Q4 2025; afgemelde aangeboden woningen, geen voorraadgemiddelde.')+report_theme()
plot_map <- function(metric,title,subtitle,legend) {
  z <- municipal_map |> inner_join(regional,by='region_code')
  stopifnot(nrow(z)==10)
  # Include neighbouring polygons when available; no-data background is neutral.
  bb <- sf::st_bbox(z); bg <- suppressWarnings(sf::st_crop(municipal_map,bb))
  lab <- suppressWarnings(sf::st_point_on_surface(z))
  ggplot()+geom_sf(data=bg,fill='#E8EDF0',color='white',linewidth=.3)+geom_sf(data=z,aes(fill=.data[[metric]]),color='white',linewidth=.45)+
    geom_sf_text(data=lab,aes(label=municipality),size=2.6,check_overlap=TRUE,color='#102A49')+
    scale_fill_gradient(low='#F2E1A8',high='#177E89',name=legend,na.value='grey90')+coord_sf(datum=NA,expand=FALSE)+
    labs(title=title,subtitle=subtitle,caption='Bron: CBS; gemeentegrenzen 2025 (Cartomap/PDOK). Grijs = buiten selectie.')+report_theme()+theme(axis.title=element_blank(),axis.text=element_blank(),panel.grid=element_blank())
}
plot_household_mix <- function() demography |> mutate(municipality=reorder(municipality,single/households)) |>
  select(municipality,single,without_children,with_children) |> pivot_longer(-municipality,names_to='type',values_to='n') |>
  mutate(type=recode(type,single='Eenpersoonshuishouden',without_children='Meerpersoons zonder kinderen',with_children='Meerpersoons met kinderen')) |>
  ggplot(aes(municipality,n,fill=type))+geom_col(position='fill',width=.75)+coord_flip()+scale_y_continuous(labels=label_percent())+scale_fill_manual(values=c('Eenpersoonshuishouden'=blue,'Meerpersoons zonder kinderen'=teal,'Meerpersoons met kinderen'=gold))+
  labs(title='De huishoudensmix verschilt per gemeente',subtitle='Particuliere huishoudens, 2025; aandelen uit afgeronde aantallen',x=NULL,y='Aandeel',fill=NULL,caption='Bron: CBS 86165NED. Meerpersoons zonder kinderen omvat ook overige huishoudens.')+report_theme()
plot_population_age <- function() demography |> select(municipality,starts_with('age_')) |> pivot_longer(-municipality,names_to='age',values_to='n') |>
  mutate(age=factor(age,levels=c('age_0_14','age_15_24','age_25_44','age_45_64','age_65_plus'),labels=c('0–14','15–24','25–44','45–64','65+'))) |>
  ggplot(aes(municipality,n,fill=age))+geom_col(position='fill')+coord_flip()+scale_y_continuous(labels=label_percent())+scale_fill_manual(values=c('#B9D9D9','#6EB5B7',teal,blue,ink))+
  labs(title='Leeftijdsopbouw en toekomstige woonbehoefte',subtitle='Inwoners naar leeftijd, 2025',x=NULL,y='Aandeel',fill='Leeftijd',caption='Bron: CBS 86165NED; afgeronde aantallen. Geen prognose of causale verklaring.')+report_theme()
plot_gender <- function() demography |> transmute(municipality,Mannen=men,Vrouwen=women) |> pivot_longer(-municipality,names_to='sex',values_to='n') |>
  ggplot(aes(municipality,n,fill=sex))+geom_col(position='fill')+coord_flip()+scale_y_continuous(labels=label_percent())+scale_fill_manual(values=c(Mannen=blue,Vrouwen=teal))+
  labs(title='Geslacht van de geregistreerde bevolking',subtitle='CBS mannen / vrouwen, 2025; geen geslacht van woningzoekenden',x=NULL,y='Aandeel',fill=NULL,caption='Bron: CBS 86165NED.')+report_theme()
plot_stock <- function() demography |> select(municipality,owner_pct,corporation_pct,other_rent_pct) |> pivot_longer(-municipality,names_to='type',values_to='pct') |>
  mutate(type=recode(type,owner_pct='Koop',corporation_pct='Corporatiebezit',other_rent_pct='Overige verhuurders')) |>
  ggplot(aes(municipality,pct,fill=type))+geom_col()+coord_flip()+scale_y_continuous(labels=function(x)paste0(x,'%'))+scale_fill_manual(values=c(Koop=blue,Corporatiebezit=teal,'Overige verhuurders'=gold))+
  labs(title='De lokale woningvoorraad naar eigendom',subtitle='Aandelen van de totale voorraad; afronding en onbekend kunnen een verschil geven',x=NULL,y='Aandeel',fill=NULL,caption='Bron: CBS 86165NED. Corporatiebezit is geen exacte sociale-huurvoorraad.')+report_theme()
plot_woz <- function() regional |> mutate(municipality=reorder(municipality,woz_thousand)) |>
 ggplot(aes(woz_thousand,municipality))+geom_segment(aes(x=0,xend=woz_thousand,yend=municipality),color=pale,linewidth=2)+geom_point(color=blue,size=3)+
 labs(title='WOZ-waarde verschilt per gemeente',subtitle='Gemiddelde WOZ-waarde, waardepeildatum 1 januari 2024',x='€ × 1.000',y=NULL,caption='Bron: CBS 86165NED. WOZ-waarde is geen verkoopprijs.')+report_theme()
plot_svnk_lottery <- function() svnk_lot |> ggplot(aes(factor(year),published_success_pct,fill=model))+geom_col(position=position_dodge(.78),width=.67)+geom_text(aes(label=paste0(published_success_pct,'%')),position=position_dodge(.78),vjust=-.45,size=3.8)+scale_fill_manual(values=c(Inschrijftijd=blue,Loting=gold))+scale_y_continuous(expand=expansion(mult=c(0,.15)))+
 labs(title='Loting: veel concurrentie, weinig verhuringen',subtitle='Gepubliceerde slaagkans per model; regio SVNK',x=NULL,y='Slaagkans (%)',fill=NULL,caption='Bron: SVNK jaarrapportages 2023 en 2024, tabel 4d. Geen individuele kans per lot.')+report_theme()
plot_uitgeest <- function() svnk_models |> filter(municipality=='Uitgeest') |> select(year,registration,lottery,priority_ad,mediation) |> pivot_longer(-year,names_to='route',values_to='lettings') |>
  mutate(route=recode(route,registration='Inschrijftijd',lottery='Loting',priority_ad='Voorrang advertentie',mediation='Bemiddeling')) |>
  ggplot(aes(factor(year),lettings,fill=route))+geom_col(width=.6)+geom_text(aes(label=ifelse(lettings>0,lettings,'')),position=position_stack(vjust=.5),size=3.5,color='white',fontface='bold')+scale_fill_manual(values=c(Inschrijftijd=blue,Loting='#BF8435','Voorrang advertentie'=teal,Bemiddeling=ink))+
  labs(title='Uitgeest: een ander beeld per jaar',subtitle='Verhuringen per toewijzingsmodel, SVNK 2022–2024',x=NULL,y='Verhuringen',fill=NULL,caption='Bron: SVNK tabellen 4e. 2024 omvat 74 nieuwbouwverhuringen volgens SVNK.')+report_theme()
plot_ws_household <- function() ws_hh |> mutate(household=reorder(household,lettings),share=lettings/sum(lettings)) |>
  ggplot(aes(household,lettings))+geom_col(fill=blue,width=.7)+geom_text(aes(label=paste0(fmt_n(lettings),' · ',fmt_pct(100*share))),hjust=-.1,size=3.4)+coord_flip(clip='off')+expand_limits(y=max(ws_hh$lettings)*1.32)+
  labs(title='Alleenstaanden vormen de grootste groep nieuwe huurders',subtitle='Woonservice, IJmond/Zuid-Kennemerland, 2025',x=NULL,y='Verhuringen',caption='Bron: Woonservice figuur 2-3, p.15. Onbekend inbegrepen; totaal 2.666.')+report_theme()
plot_ws_age <- function() ws_age |> mutate(age_group=factor(age_group,levels=age_group)) |> ggplot(aes(age_group,lettings))+geom_col(fill=teal)+geom_text(aes(label=lettings),vjust=-.4,size=3.4)+scale_y_continuous(expand=expansion(mult=c(0,.15)))+
 labs(title='Wie ontvangt een sociale huurwoning?',subtitle='Leeftijdsgroepen Woonservice 2025; totaal in deze figuur 2.639',x=NULL,y='Verhuringen',caption='Bron: Woonservice figuur 2-2 p.15. Verschil van 27 t.o.v. 2.666 niet verklaard; niet aangevuld.')+report_theme()
plot_svnk_age <- function() svnk_age |> mutate(age_group=factor(age_group,levels=age_group)) |> ggplot(aes(age_group,success_pct))+geom_col(fill=blue)+geom_text(aes(label=paste0(success_pct,'%')),vjust=-.4)+scale_y_continuous(expand=expansion(mult=c(0,.16)))+
 labs(title='Slaagkans is niet gelijk voor alle leeftijden',subtitle='SVNK 2024, gepubliceerde groepspercentages',x='Leeftijd',y='Slaagkans (%)',caption='Bron: SVNK 2024, tabel 3e. Leeftijd, inschrijfduur en voorrangsregels kunnen samenhangen.')+report_theme()
plot_svnk_hh <- function() svnk_hh |> pivot_longer(c(published_share_pct,success_pct),names_to='indicator',values_to='pct') |> mutate(indicator=recode(indicator,published_share_pct='Aandeel verhuringen (%)',success_pct='Slaagkans (%)')) |>
 ggplot(aes(household_size,pct))+geom_col(fill=teal)+geom_text(aes(label=paste0(pct,'%')),vjust=-.4,size=3.3)+facet_wrap(~indicator,scales='free_y')+scale_y_continuous(expand=expansion(mult=c(0,.18)))+
 labs(title='Huishoudgrootte: aandeel en slaagkans zijn verschillend',subtitle='SVNK 2024; gepubliceerde percentages, eigen schaal per paneel',x='Personen per huishouden',y=NULL,caption='Bron: SVNK 2024, figuur huishoudgrootte en tabel 3f. Geen aantallen afgeleid uit afgeronde aandelen.')+report_theme()
plot_build_intensity <- function() permit_data |> filter(year==2025) |> inner_join(demography |> select(region_code,stock),by='region_code') |> mutate(intensity=1000*permitted_dwellings/stock,municipality=reorder(municipality,intensity)) |>
 ggplot(aes(municipality,intensity))+geom_col(fill=blue)+coord_flip()+labs(title='Bouwvergunningen in verhouding tot de woningvoorraad',subtitle='2025: vergunningen per 1.000 bestaande woningen',x=NULL,y='Vergunningen / 1.000 woningen',caption='Bron: CBS 83671NED en 86165NED. Vergunning ≠ oplevering; 2025 deels voorlopig.')+report_theme()
