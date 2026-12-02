# Controleverslag — V9.3 exameneditie

De onafhankelijke Python-controle `scripts/03_validate.py` vergelijkt 98
controlegroepen met 45.775 waarden (inclusief ontbrekende waarden) en geeft
0 afwijkingen. Het bijgewerkte `controle_resultaten.csv` bevat de exacte
controleomvang. Dit is geen bewijs dat iedere bron of interpretatie juist is.
De controle reconstrueert onder andere prijs-inkomensratio's, de 5-jaars
vergunningindicator, huishoudscenario's en de ingesloten atlasgegevens.

De aanvullende controle `scripts/07_verify_raw_cbs.py` is opnieuw uitgevoerd:
506 koopprijsrecords, 31.642 inkomensrecords en 6.087 vergunningrecords
(in totaal 38.235) komen overeen met de originele CBS-ZIP-selecties, inclusief
statusvelden. Geen afwijkingen in deze vergelijking.

`docs/build_result_v9_2.txt` documenteert de geslaagde oorspronkelijke
R-build. De nieuwe R-code is nog niet uitgevoerd; de actuele R-build moet
alle reconstructie- en SQL-controles opnieuw doorlopen.

## Gerichte vergelijking met lokale brondocumenten
- Woonservice Trendmonitor 2025, tabel 1-1, pagina 7: 37.594 actieve
  woningzoekenden, 2.666 verhuringen, 5,8% gepubliceerde slaagkans in 2025;
  8,4% in 2021. Waarden komen overeen met het bevroren CSV-extract.
- SVNK 2024, tabel 4d: 1.479 verhuringen, 19.967 actieven, 7,4% voor
  inschrijftijd; 89 verhuringen, 5.431 actieven, 1,6% voor loting.
- Pararius Huurmonitor Q3 2026, PDF-pagina's 10, 15, 18: € 1.914 landelijke
  maandhuur, € 20,92 per m² landelijk en € 25,44 per m² Noord-Holland.
  Dit is nieuwe vrije-sectorhuur binnen de monitor, niet alle huurwoningen.

Van de 506 prijs-inkomensratio's zijn 498 numeriek beschikbaar; acht
ontbreken. De 2026-actualisatie voor vergunningen gebruikt Q1–Q3 in beide
jaren en 44 gemeenten. Geen imputatie of harmonisatie van historische
herindelingen. Geen volledige verificatie van alle handmatig overgenomen
PDF-tabellen, bronlicenties of online actualiteit.
