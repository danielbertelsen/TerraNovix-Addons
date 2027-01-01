# Nordic Building Blocks: endringer

## 0.8.1 (punkt 797)
- Ekte teksturer i stedet for plassholderne.

## 0.8.0 (punkt 808)
- **Skilt og veggskilt** i alle treslag: høyreklikk, skriv teksten og velg farge.
- **Maleri og stort maleri:** høyreklikk bytter mellom seks motiver (bildene er plassholdere).
- **Gjenstandsramme:** høyreklikk med en ting henger den opp, med ikonet sitt. Høyreklikk med tom hånd tar den ned.
- **Erstatter basens skilt, maleri og gjenstandsramme** når addonen er på (disable.json).
- Alt virker med flere spillere og vender etter hvor du står. Trenger core med punkt 808 for å vise ting i rammen.

## 0.7.2 (punkt 900)
- **Grinda ser ut som en grind:** midt i cella, med stolper og bord, og den åpner i to halvdeler. Gjerder og murer kobler seg til den på begge sider, også gjerdene i landsbyene. Trenger core med punkt 900; på eldre core ser den ut som før.

## 0.7.1 (punkt 898)
- Nye teksturer.

## 0.7.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Spinning: 1 ull eller 1 sene gir 1 tråd. Uten Nordic Animals lages talglys av en pinne og rått kjøtt.
- `cut_bricks` er fjernet (den var lik `cut_stone_bricks`). Låvedør: 9 granplanker.

## 0.6.1 (punkt 780)
- Lyd: låveporten knirker når den åpnes og lukkes.

## 0.6.0 (punkt 857)
- **Lysblokker uten strøm eller signal**, i den nye kategorien «Nordiske lys» (lys 14):
  - **Lysende glass** i 16 farger, med lys i samme farge (tette blokker; svart blir fiolett «svartlys»). 4 fargede glassblokker og en fakkel.
  - **Lyspanel**, varmt og hvitt: tynn plate på vegg, gulv eller i tak. 3 glass, 2 jernbarrer og en fakkel (gir 4); varmt og hvitt gjøres om 1 til 1.
  - **Papirlampe** i hvert treslag: 6 planker, 2 ull og en fakkel (gir 2).
- Krever API 1.243 (lysfarge).

## 0.5.0 (punkt 792)
- **Senger i 16 farger:** to-delt seng med retning, som basens. Lages av 3 ullblokker i fargen og 3 planker. Du sover i dem og starter der, som i basens seng.
- **Bannere i 16 farger:** stående på stang (6 ullblokker og en kvist) og veggbanner som henger flatt mot veggen (lages 1 til 1 av det stående, og tilbake). Uten bilde eller tekst: det trenger core.
- **Lykt og hengende lykt** (lys 14): lykta av to jernbarrer og en fakkel (gir to), den hengende av en kjetting og en lykt.
- Ingen nye teksturer: ullen, treet, jernet og voksen fra før.

## 0.4.5
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.4.4
- Side i guideboka (punkt 624).

## 0.4.3
- Takene (tretak og teglstein) er tette mot luft (`seal`), så rom under dem holder på varmen.

## 0.4.2
- Vindusrutene (klar, røykfarget og fargede) og karmvinduene er tette mot luft (`seal`), så rom med vinduer holder på varmen.

## 0.4.1
- Karmvinduene (vanlig, med sprosser, med vannbrett og med begge) får retning etter hvor du står når du setter dem (`rotates`). Retningen beholdes når du legger på sprosser (kvist) eller vannbrett (halvblokk). Krever API 1.196.

## 0.4.0 (punkt 405)
Møbler og yrkesblokker. Alt er vanlig addon-data og Lua, ingenting i core eller base er endret.
- **Møbler:** bord, benk og hylle i hvert treslag (`#base:planks`, boksformer), bokhylle, høyballe (9 hvete, kan lages tilbake til hvete), lesepult (pynt) og stearinlys (lys 10).
- **Bygg:** stillas (kan klatres gjennom, `climb`; du kan ikke stå oppå det ennå), jernrist (kobler seg til naboer som glassruter) og kjetting.
- **Arbeidsbenken får to moduler** (`stations.json`): **stenhoggerbenk** (`stonecutting`) lar deg lage polert stein, granitt- og basaltmurstein, skiferfliser, kuttet sandstein, teglblokker og steinmurstein 1 til 1 i stedet for 4 til 4. **Rokk** (`spinning`) gir mer snor av ull og sener enn håndarbeid.
- **Nordic Animals (valgfri):** stearinlys lages av snor og talg, og rokka bruker snor og sener. Oppskriftene ligger i `crafts.lua` og registreres bare når `nordic_animals` er lastet (som fargene med Farming). Uten Animals finnes blokkene (kreativ/juks), men oppskriftene for stearin og spinning mangler.
- Plassholdertekstur: fem nye grå mønstre (bokhylle, høy, jern, voks, arbeidstre) med `tint`. Ønsket til de ekte teksturene står i `tools/teksturbehov.json` og i artifacten «Missing textures».
- Ikke med: skilt, maleri og gjenstandsramme (trenger tekst/bilde på blokk i kjernen), vevstol, lykt i hengende utgave.
- Tester: `tests/kjor_tester.sh` (ekte modmotor, laster også sammen med Animals og Farming) og `tests/bb_godot_test.gd` (møblene per treslag, stillas, oppskrifter, stenhoggerkrav).

## 0.3.0 (punkt 398 og 399)
Stein, tredeler og farger. Alt er vanlig addon-data og Lua, ingenting i core eller base er endret.
- **Stein (punkt 398):** 16 nye byggesteiner, hver med halvblokk, trapp og mur: kampestein, mosegrodd kampestein, polert stein, granitt, skifer og basalt, teglstein, mosegrodde, sprukne og meislede steinmurstein, granitt- og basaltmurstein, glatt, kuttet og meislet sandstein og skiferfliser. Én mur per bergart (stein, granitt, skifer, basalt, sandstein) lages av en mal. Teglstein (gjenstand) smeltes av leire; sprukne murstein og glatt sandstein smeltes i ovn; resten lages ved arbeidsbenken. Basen mangler halvblokk og trapp for basalt, så de finnes bare for byggestein-variantene her.
- **Tre (punkt 398):** falluke og grind (med den ferdige døra som grunnlag, høyde 1) og avbarket stokk og barkblokk, alle i hvert treslag (også treslag fra andre addons i `#base:planks` og `#base:logs`). Høyreklikk på en stokk med øks avbarker den (`strip.lua`).
- **Farger (punkt 399):** 16 farger av ull, teppe, farget glass, glassrute, terrakotta og betong (96 blokker). Fargene følger fargestoffene i `#nordic_farming:dyes` fra Nordic Farming. Uten Farming (valgfri avhengighet, `optional_depends`) finnes blokkene likevel, men oppskriftene for å farge dem registreres ikke (`colors.lua`). Hvit er utgangspunktet: ull av ullgjenstanden, glass av `base:glass`, terrakotta smeltes av leire, betong av sand og grus.
- Plassholdertekstur: 12 grå mønstre tegnet i kode (`tools/lag_data.py`), farget med `tint` per blokk. De ekte teksturene samles i artifacten «Missing textures» (liste i `tools/teksturbehov.json`).
- Ikke med (og hvorfor): knapp og trykkplate er signalinnganger og hører til Nordic Machines; skilt trenger tekst på blokk i kjernen. Begge er nevnt i oppgavelista.
- Valgfri avhengighet av `nordic_farming`, versjon 0.3.0.
- Tester: `bash tests/kjor_tester.sh <TerraNovix>` (ekte modmotor: laster uten advarsler, øks avbarker stokk) og `tests/bb_godot_test.gd` (Godot: materialvarianter, former, tint, farger og oppskrifter med og uten Farming).
