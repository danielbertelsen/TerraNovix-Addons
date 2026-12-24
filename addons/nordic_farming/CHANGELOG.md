# Nordic Farming: endringer

## 0.1.3
Ingen endring i innholdet. 0.1.2 ble pakket med Windows-linjeskift, så pakken stemte ikke med kilden. Denne er bygget på nytt.

## 0.1.2 (krever API 1.168, evnen raycast)
- Retting: ingen vekster vokste. `weather.get().precipitation` er en tekst (`"rain"`, `"snow"` eller tom), ikke et tall, så vekstfunksjonen stoppet med en feil hver gang.
- Retting: fiskestanga kunne ikke kaste. Spillerens sikte går gjennom vann, så stanga skyter nå en egen stråle (8 blokker) som også treffer vann.

## 0.1.1
- Retting: feilmelding i loggen hver gang en spiller forlot verdenen (`player_left` gir `id`, ikke `player`), så fisketilstanden ble heller ikke ryddet.

## 0.1.0 (krever API 1.168)
Første utgave: åker, kjøkken, fiske og fargestoff. Alt er vanlig addon-data og Lua, ingenting i core eller base er endret.
- **13 vekster** som vokser i tre trinn (spire, grønn, moden) på åker (`base:farmland`): potet, gulrot, nepe, løk (settes av selve roten), kål, erter, bygg, rug, havre, lin (frø) og fargeplantene vaid, krapp og reseda. Veksten er `register_update` + `block_update` (motoren holder tiden over fravær og søvn), står stille om vinteren og går litt raskere i regn. Uten åker under vokser ikke planten.
- **Ville frø:** å slå ned høyt gress eller bregne gir av og til et frø eller en rot (6 %).
- **Hakke** i alle verktøymaterialer (verktøytypen `hoe`, også basens og Smithings): høyreklikk på gress eller jord med fri luft over lager åker. Hakken slites ikke av pløying ennå.
- **Stasjoner:** håndkvern (mel), kjøkkenkjel (grøt, supper, gryter) og røykeovn (røkt fisk og kjøtt), egne `register_station`-stasjoner med oppskrifter på arbeidsbenken.
- **Mat:** mel av bygg, rug, havre og hvete; rugbrød, byggbrød, hvetebrød, lefse, bakt potet, havregrøt, grønnsaksgryte, fiskesuppe, kålsuppe, ertesuppe (trebolle blir igjen) og røkt kjøtt.
- **Fiske:** fiskestang (3 kvister + 2 lintråd). Høyreklikk mot vann kaster, etter 5 til 14 sekunder napper det, og du har 3 sekunder på deg til å høyreklikke igjen. Seks fisk (sild, torsk, laks, ørret, gjedde, abbor), hver rå, stekt (ovn) og røkt (røykeovn).
- **16 fargestoff** (`#nordic_farming:dyes`): rød, gul og blå av krapp, reseda og vaid, svart av kull og hvit av mel; resten blandes. Brukes av Nordic Building Blocks senere (punkt 399).
- Plassholderteksturer tegnet i kode (`tools/lag_data.py` lager data og teksturer; kjør den på nytt etter endringer).
- Test: `bash tests/kjor_tester.sh <TerraNovix>` (ekte mod-motor): data laster uten advarsler, vekst trinn for trinn bare på åker, hakke, fiske (kast, napp, fangst, rømt fisk). Ikke spilltestet visuelt.
