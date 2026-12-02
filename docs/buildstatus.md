# Buildstatus — V9.3 exameneditie

## V9.2: bevestigde basis
De auteur bouwde V9.2 op 2 december 2026, 20:19:42 CET, met R 4.6.1 op
macOS. Het originele product is als `atlas.html` bewaard. De oorspronkelijke
buildregistratie staat in `build_result_v9_2.txt` (de toenmalige naam was
product.html). Het oorspronkelijke ZIP-bestand is niet gewijzigd.

## V9.3: inhoudelijke en technische aanpassing
De hoofdrapportage is opnieuw opgezet als regulier RMarkdown-document met
acht relevante figuren, twee korte tabellen en inklapbare R-code. Het
uitgebreide interactieve resultaat staat in `atlas.Rmd` / `atlas.html`.
De kerngegevens, bronextracten, modellen en historische broncode blijven
beschikbaar. De wijzigingen betreffen rapportage, controleerbaarheid,
codeleesbaarheid en enkele equivalente dplyr-transformaties.

De onafhankelijke Python-controle betreft de bevroren data, numerieke
indicatoren en het bestaande atlasresultaat. Zij is geen uitvoering van de
gewijzigde R-code en geen volledige controle van alle PDF-transcripties.

## Lokale V9.3-build
BUILD OK V9.3: product (8 figuren, 2 tabellen); onderzoek; atlas (36 figuren, 20 tabellen).
Tijdstip: 2026-12-02 20:58:07 CET
Zie build_result.txt voor checksums en R-versies.

## Publicatie
De drie HTML-documenten zijn ongewijzigd overgenomen uit de bevestigde V9.3-build. De historische buildchecksums betreffen de volledige examenmap; de publieke selectie laat enkele externe originele documenten weg. Zie DATA_PROVENANCE.md.

## Redactionele webpublicatie — 2 december 2026

De publieke atlas en het onderzoeksnotitieboek zijn na de bevestigde R-build
redactioneel aangepast: tussentijdse versienamen en verouderde buildtekst zijn
verwijderd. Ook de bijbehorende RMarkdown-bronnen en het atlassjabloon zijn
aangepast. Er is geen nieuwe R-build uitgevoerd voor deze tekstwijzigingen.
De oorspronkelijke buildchecksums in build_result.txt, build_inputs.csv en
build_outputs.csv horen bij commit 21e0a4253b918482bbbb859656ae36706a92426c
en zijn historische bewijzen, geen checksums van de huidige webpublicatie.
