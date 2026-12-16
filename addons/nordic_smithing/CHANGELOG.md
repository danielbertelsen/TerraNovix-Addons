# Nordic Smithing: endringer

## 0.3.0 (krever API 1.158, core 0.18.0)
Etter Daniels spilltest 16-12.
- **Høyreklikk på kontrollen åpner smievinduet med en gang** (`screen = false`, API 1.158), ikke spillets lange blokkskjerm først.
- **Hele hotbaren og sekken vises** i vinduet som i inventaret (`inventory = "all"`): alt du bærer, plass for plass. Du kan sortere der og dra rett inn i inngang og brensel. En stabel du klikker på, løftes av plassen.
- **Kull og jernmalm går inn:** en full stabel ble avvist fordi brenselet tar 16 og inngangen 32. Det var en feil i core (rettet i core 0.18.0): nå går så mye inn som det er plass til, og resten blir igjen hos deg.
- Tester: motortesten drar en full stabel kull (64) og malm (40) inn og får 16 og 32 i maskinen. Ikke spilltestet.

## 0.2.1 (krever API 1.135)
- Rettet: spøkelsesblokkene ble stående når kontrolleren ble revet. Nå forsvinner de med en gang kontrolleren brytes, og en sjekk to ganger i sekundet fjerner tegninger der kontrolleren er borte på annen måte.

## 0.2.0 (krever API 1.135)
Etter Daniels første spilltest: han så ikke om smelteverket var bygget, visste ikke hvordan det skulle bygges, og vinduet var rotete.
- **Byggehjelp med spøkelsesblokker** (API 1.57): høyreklikk på en kontroll som ikke er bygget, så vises boksen for 1×1×1 som gjennomsiktige murstein bak kontrollen (sett fra deg). Knapper for 1×1×1, 2×2×2 og 3×3×3, «Skjul» og «Bygg med murstein fra sekken». Røde blokker står i veien. Tegningen forsvinner når boksen er ferdig.
- **Tydelig om det er bygget:** øverst i vinduet står «✔ Ferdig bygget» med størrelse, fart og hvor mye tanken tar, eller «✘ Ikke ferdig bygget» med forklaring og hvor mange murstein som mangler.
- **Tank med flytende metall:** alt smelter nå til tanken: rå malm 2 → 3, knust malm 1 → 1, og **barrer tas imot** (1 → 1). Tanken tegnes i vinduet som lag i metallets farge, med en termometerstolpe ved siden av. Klikk på et lag for å støpe én barre, eller «Støp alt til barrer». Størrelsen gir kapasiteten: 16 barrer per celle inni (16 til 432). Full tank stopper smelteverket til du støper.
- **Ryddigere vindu:** én inngangsplass, én brenselplass, og bare det du bærer som passer. Ingen utgangsplasser (barrene støpes fra tanken).
- Tanken lagres med verdenen (`tnx.data`, tillatelsen `data.store`). Ødelegges kontrollen, får du tanken som barrer.
- Andre addoners metaller: registeret `nordic_smithing:melts` sier hva oppskriften deres gir i tanken (`docs/Utvide-smelteverket.md`).
- Tester: motortesten åpner vinduet med en spiller, viser og bytter byggetegning, bygger boksen, smelter og støper ved klikk i tanken. `build.place` kan ikke prøves der (testverdenen nekter å sette blokker), bare i spillet. Ikke spilltestet.

## 0.1.0 (krever API 1.128)
- Første versjon, steg 0 og 1 i planen (`docs/Plan.md`).
- **Smelteverk** som du bygger selv: en lukket boks av smelteverksmurstein (glass går i veggene) rundt 1×1×1 til 3×3×3 luft, med kontrollen i en av veggene (API 1.124, `frame`). Større boks gir høyere fart: ×1 ved 1 celle inni, ×3 ved 27.
- **Brensel og temperatur** (API 1.125): kull brenner 40 s, stokker 8 s. Smelteverket varmes mot 1300 °C, smelter fra 700 °C og går for fullt fra 1100 °C. Kjøles ned når det ikke har noe å gjøre.
- **Utbytte:** rå malm gir 1,5× (2 inn, 3 barrer ut). Knust malm fra Nordic Ores har allerede fått bonusen i knuseren og smelter 1:1. Ingen bonus på barrer.
- **Med Nordic Ores** (valgfri avhengighet) smelter det også Ores' 13 andre metaller og alt knust metall.
- **Delte metallvæsker** (API 1.122): `metal:iron`, `metal:copper`, `metal:gold` og Ores-metallene registreres som delte væsker, så andre addoner (Nordic Ores) kan bruke samme flytende metall. Brukes ikke av smelteverket ennå (steg 2: støping).
- Vindu ved høyreklikk på kontrollen: tilstand, størrelse og fart, temperatur, fremdrift, brensel-, malm- og barreplasser bundet til maskinen og ditt inventar, Auto/Av. Ødelegges kontrollen, får du innholdet.
- Oppskrifter (arbeidsbenk): 2 leire + 2 stein gir 4 smelteverksmurstein; ovn + 4 murstein gir kontrollen.
- Tester i skyen: `tests/kjor_tester.sh` (ekte mod-motor med og uten Nordic Ores, og vinduet i Lua). Ikke spilltestet.
