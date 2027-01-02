# Nordic Farming: endringer

## 0.12.1 (punkt 942)
- Redskapet «Hakke» heter nå grev (bronsegrev), så det ikke forveksles med hakka.
- Vekstlampa virker fire ganger så sterkt som før.

## 0.12.0 (punkt 803)
- **Tech-treet (punkt 803):** enkle redskaper og kjøkken ligger i steinalderen, jernredskap og maskiner i jernalderen.

## 0.11.0 (punkt 775)
- Med Nordic Power på går **vanningsanlegget** på strøm (230 V, 100 W): legg en kabel inntil, og ha vann inntil det som før.
- **Vekstlampe** med Nordic Power på (230 V, 200 W): gir plantene rundt ekstra vekst, også om vinteren, og lyser. Lages av 3 glass, 2 jernbarrer og 1 kobberbarre.
- Gamle vanningsanlegg i en verden med Nordic Power står stille til de får kabel.

## 0.10.0 (punkt 928)
- Røykeovnens vindu oppdateres igjen mens fisk røykes.
- **Tørkestativ:** det som ligger til tørk henger synlig på stativet, og stativet kan stå i fire retninger.

## 0.9.1 (punkt 797)
- Ekte teksturer i stedet for plassholderne.

## 0.9.0 (punkt 809)
- **Fisket er flyttet til Nordic Boats.** Med begge på kan fisken fortsatt røykes, tørkes og kokes til suppe, og lintråd virker som snøre. Uten Nordic Boats vises ikke fiskeoppskriftene.

## 0.8.0 (punkt 806)
- **Tørkestativ:** tørker fisk, kjøtt og epler til niste (tørrfisk, spekekjøtt, tørket eple). Står mens det regner på det.
- **Mjødtønne:** 2 honning og en trebolle blir mjød.
- **Måltider som varer:** grøt, gryte, supper og mjød gir en virkning i noen minutter. Ett måltid om gangen, mjøden i tillegg. Ny tillatelse: `players.affect`.

## 0.7.1 (punkt 898)
- Nye teksturer.

## 0.7.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Jordhakkene kan lages i rutenettet: mønsteret hadde en tom kolonne som rutenettet ikke godtar.
- Oppskriftene for hånd virker igjen: de sto bare i lista, som ikke finnes i inventaret.

## 0.6.0 (punkt 877)
- Innhøsteren kan stoppes av en styringsluke eller PLS fra Nordic Circuits.

## 0.5.2 (punkt 780)
- Lyd: kverna, kjelen, røykeovnen, veven og bikuben.

## 0.5.1
- Støvet fra kverna og kompostbingen har riktig størrelse etter at core tegner partikler så store som addonen ber om (punkt 847).

## 0.5.0
- **Pollinering:** høster du (eller innhøsteren) en moden plante inntil 6 blokker fra en bikube med sverm, gir halvparten av plantene én ekstra.
- **Kompostbinge:** 4 frø, avlinger, epler, bær eller løv blir 1 kompost. Høyreklikk på en umoden plante gir ett trinn med en gang.
- **Vevstol:** 3 lintråd blir 1 linduk (brukes i innhøsteren og vanningsanlegget).
- **Kaker:** eplekake, bærkake og gulrotkake (mat 9).
- **Innhøster:** høster modne vekster (også hvete) inntil 4 blokker unna, sår på nytt og lagrer avlingen. Rør kan hente den ut.
- **Vanningsanlegg:** med vann inntil seg får plantene inntil 4 blokker unna omtrent halvannen gang så rask vekst. Står om vinteren.

## 0.4.1
- **Veksten går i motoren (punkt 815 i core):** de 13 vekstene er data (`crops.json`), og Lua kjører ikke lenger for hver plante. Samme tider, jord, regn og vinter som før. Etter lang tid borte kan en plante ha vokst flere trinn, og regn teller bare for tiden mens stedet er lastet. Krever core med `crops`.

## 0.4.0
- **Ville planter i Nordic Biomes (punkt 783):** små klynger med villøk, villnepe, villkål, villerter, villbygg, villhavre, villin, vaid, krapp og vau i naturen. Plukk dem for å få avlingen og frø. Gjelder land som lages etter oppdateringen. Uten Biomes er alt som før.

## 0.3.0
- **Mat og vekster til kolonien (punkt 773):** har du også Nordic Colonies (0.10.0), spiser innbyggerne all maten herfra, og bonden dyrker de 13 vekstene. Virker som før uten Colonies.
- To registre andre addons kan lese: `nordic_farming:food` (`item`, `food`, `leftover`) og `nordic_farming:crop` (`seed`, `plant`, `ripe`).

## 0.2.7
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om blokker en spiller endrer.

## 0.2.6
- **Nye teksturer:** plassholderne for fargestoff, frø, fisk, mat, avlinger og de 13 vekstene i tre trinn er byttet med ferdige teksturer i 64×64.

## 0.2.5
- Sider i guideboka (punkt 624).

## 0.2.4
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.2.3
- «Blokker»-knappen i stasjonsvinduene er fjernet. Gjenstandslista i Nordic Recipes gjør jobben.

## 0.2.2
- **Regnet gjelder stedet (punkt 641 i core):** vekstene vokser raskere og biene jobber saktere bare der det faktisk regner eller sludder. Under tak, i en ørken og i snø gjør nedbøren ingen forskjell. Krever core med det nye været (`climate_precipitation`).

## 0.2.1
- Deig, lintråd, farger og bivokslys har oppskrift i rutenettet (punkt 643 i core): legg ingrediensene i rutene i hvilken som helst rekkefølge. Samme ingredienser og antall som før. Oppskriftene ved stasjonene er uendret.

## 0.2.0 (krever API 1.168)
Bier, honning og bivoks, og egne vinduer til stasjonene.
- **Bikube** (arbeidsbenk: 6 planker og 2 lintråd). Sett inn en **bisverm** fra vinduet, så lager biene **vokskaker** av blomstene innenfor 5 blokker: 12 blomster gir full fart (en vokskake på 4 minutter), færre går saktere, regn halverer farten, og om vinteren sover de. Kuba rommer 16. Den jobber videre mens du er borte, og rør og bånd kan tømme den.
- **Bisvermer** finnes av og til (3 %) når du slår ned blomster, blomstrende vekster eller løv (ikke bartrær), ikke om vinteren. Blomstene i Nordic Biomes teller når den er lastet. Andre addoner legger til sine i `nordic_farming:bee_flowers`.
- **Honning og bivoks:** en vokskake i kjøkkenkjelen gir én av hver. Honning blir **honningkake** (deig for hånd, stekes i ovnen), bivoks og lintråd blir to **bivokslys** som lyser. Merkelappen `nordic_farming:beeswax` er klar for andre addoner.
- **Egne vinduer** til håndkverna, kjøkkenkjelen, røykeovnen og bikuba: oppskriftsliste med bilder, en tegning som beveger seg mens den jobber, hva oppskriften trenger, plasser for råvarer og ferdige ting, og sekken under.
- **Stasjonene er maskiner nå:** legg i råvarer, så jobber de videre når vinduet er lukket. Velg en oppskrift i lista, eller la den velge selv. Alt inni faller ut når blokka rives. Kjelen damper, røykeovnen ryker.
- Teksturene på det nye er plassholdere.
- Tester: `tests/farming_test.cpp` og `tests/kjor_godot_test.sh` (vinduene i det ekte spillet, bilder med en mappe som andre argument). Ikke PC-testet.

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
