# Nordic Smithing: endringer

## 0.24.0 (punkt 803)
- **Tech-treet (punkt 803):** smelteverket ligger i steinalderen, bronse og messing i kobberalderen, stål og benkene i jernalderen, og kobolt, titan og wolfram i diamantalderen.
- Støping følger alderen til metallet. Er den ikke åpen, sier kranen fra og metallet blir i smelteverket.
- Trenger core med tech-treet (`tech_tree`).

## 0.23.0 (punkt 775)
- **Elektrisk smelteverk** med Nordic Power på: legg en kabel (230 V til 1 kV) inntil styringen. Uten brensel smelter det med strøm (10 kW). Brensel går foran så lenge det ligger noe i det.

## 0.22.2 (punkt 797)
- Ekte teksturer i stedet for plassholderne.

## 0.22.1 (punkt 898)
- Nye teksturer.

## 0.22.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Presseambolt: 5 jern.

## 0.21.0 (punkt 864, krever core med `pollution_kinds`)
- Smelteverket slipper ut røyk og sur gass, mest når det smelter kobber-, sink- og blymalm. Samme mengder som før; tallene står nå i oppskriftene her og ikke i Nordic Environment.

## 0.20.2
- Hakkene (jord) av bronse, stål, kobolt, titan, wolfram og draugjern kan lages igjen: av barrer og pinner på verktøybenken.

## 0.20.1
- Rustningsbenken og oppskriftene viser «Stålbarrer» i stedet for «Steel Ingots» (punkt 836).

## 0.20.0 (punkt 780)
- **Lyd:** hammerverket hamrer mens det arbeider, smelteverket durer, støpingen freser og reparasjonsbenken klinger.
- Lydene er CC0-opptak fra Freesound (`Inspirasjon.md`).

## 0.19.0 (krever API 1.271, punkt 842)
- **Alle stokker er brensel** i smelteverket og hammerverket, også trær fra andre addons (Nordic Biomes og så videre). Før virket bare basens fire.

## 0.18.0 (krever API 1.182)
Punkt 794, steg 4: presse, flere nivåer og støpte verktøyhoder.
- **Hammerverk** (bare når Nordic Machines er på): en port av tømmer og jern, 3 bred og 3 høy, med ambolten nederst i midten. Den hamrer 2 barrer til 3 plater, 6 stenger, 12 tråder eller 24 bolter, altså halvannen gang så mye som for hånd. Klikk på det du vil lage i vinduet. Den går på kull, koks eller stokker, eller på en aksling opp i ambolten (Nordic Power). Rør og bånd mater ambolten på siden med ildåpningen og tømmer den på siden med renna, så ferdige deler ikke går tilbake i materøret.
- **Tre nivåer på smelteverket:** sett en **blåsebelg** (50 % raskere) eller en **stålvifte** (dobbel fart) i en vegg. Bare den beste teller.
- **Støpte hoder blir verktøy:** et hode og to kvister på verktøybenken gir hakke, øks eller spade, og et sverdblad og én kvist gir sverd. Før kunne hodene ikke brukes til noe.
- **Et hode koster det samme som verktøyet på benken:** hakke og øks 3 barrer, sverdblad 2 og spade 1 (før 3 for alle).
- **Nye nivåer over stål** (med Nordic Ores): verktøy av **kobolt** (raskest), **titan** og **wolfram** (varer lengst). De må støpes. Titan og wolfram gir også rustning (18 og 20, mot 14 for stål).
- **Fjernet:** hoder og sverdblad av metaller det ikke finnes verktøy av (tinn, sink, bly og så videre). Kranen sier fra hvis metallet ikke passer i formen.
- **Reparasjonsbenken** tar også de nye verktøyene og rustningene.

## 0.17.0
- **Utstyr av det fiendene slipper** (punkt 777, bare når Nordic Enemies er på): verktøy og sverd av draugjern (litt bedre enn stål, sverdet slår hardere) og rustning av trollskinn og stålbarrer (18 rustning mot 14 for stål). Lages på verktøybenken og rustningsbenken, og repareres på reparasjonsbenken med samme råvare.

## 0.16.6
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.16.5
- **Rettet:** væskelukene regnet 1 m³ metall som 1 barre, mens bøtta regner 9. Metall sendt ut i rør kunne bli nidoblet. Nå er 1 m³ = 9 barrer begge veier.

## 0.16.4
- Smelteverket: navn og mengde for hvert metall står på samme linje, så «Flytende aluminium» ikke går over tallet.

## 0.16.3
- **Nye teksturer:** rustningen i bronse og stål har fått egne ikoner (før bare en farge).

## 0.16.2
- **Sider i guideboka** (tast P): smelteverket, støping, legeringer, verktøy og rustning, på norsk og engelsk.

## 0.16.1
- Smelteverket: tallene i tanken ligger ikke lenger oppå «full fart» når det er flere metaller.
- Smelteverket: «Kranen heller» viser metallets navn («Flytende jern») i stedet for «iron».

## 0.16.0
- Smelting, legeringer og støping av verktøyhoder vises i Nordic Recipes (R og U over gjenstanden), når den addonen er på.
- «Blokker»-knappen i smelteverksvinduet er fjernet. Gjenstandslista i Nordic Recipes gjør jobben.

## 0.15.1 (krever API 1.170)
- Ambolt, esse og slipebenk er erstattet av **verktøybenk, rustningsbenk og reparasjonsbenk** med egne modeller (gamle blokker blir til de nye).
- **Støpeformer for verktøyhoder og sverdblad**, egne modeller for støping.
- **Stillbare luker** for væske og ting (retning, innhold og filter), og smelteverksvindu som blokk.
- Smelteverksvinduet: byggehjelpen vises ved å klikke på krysset, og knappen «Støp alt» er borte (metallet tappes med kran).
- Beholdt fra 0.11: en bøtte er 9 barrer, og byggestein fra alle bergarter kan brukes i oppskriftene.

## 0.11.1
- Smelteverksteinen og slipesteinen kan lages av all byggestein (`#base:building_stone`), siden berget nå har flere bergarter (punkt 459).

## 0.11.0 (krever API 1.168, core 0.30.2)
- **En bøtte flytende metall er 9 barrer** (som en barreblokk). Hell en bøtte smeltet metall i varelukka eller luka for flytende brensel (+9 i tanken), eller høyreklikk kranen med en tom bøtte for å fylle den (−9 av valgt metall).
- **Rettet:** en bøtte mot lukene eller kranen heller ikke lenger innholdet ut i verden ved siden av (`interact: "mod"`).

## 0.10.0 (krever API 1.168, core 0.30.2)
Steg 3: ambolt, esse, utstyr og slipebenk.
- **Ambolt og esse** er moduler til arbeidsbenken (innenfor 4 blokker, som smie-eksempelet): ambolten gir `smithing`, essen gir `forge`. Ambolt = 4 jernbarrer, esse = 4 smelteverkstein + 2 jernbarrer, begge på arbeidsbenken.
- **Verktøy:** nye verktøymaterialer bronse (tier 2, krever ambolt) og stål (tier 3, krever ambolt og esse) gir hakke, øks, spade og sverd (og hoder/montering) av seg selv. Stål tas fra merkelappen `nordic_smithing:steel_ingots` (egen stålbarre og Machines' stålbarre).
- **Rustning:** hjelm, brynje, bukser og støvler i bronse (1/3/2/1 poeng) og stål (3/5/4/2), på arbeidsbenken med ambolt (stål også esse).
- **Slipebenk:** høyreklikk med et slitt verktøy (kobber, jern, gull, bronse, stål) og ha en barre av samme metall i sekken: en fjerdedel av levetiden slipes tilbake per barre. Rustning slites ikke ennå.
- Stålbarre er nå en egen gjenstand som alltid finnes. Plassholdertekstur: ambolt bruker basens, esse og slipebenk lånte basetekstur.

## 0.9.0 (krever API 1.168, core 0.30.2)
Steg 2: legeringer og valg av metall.
- **Legeringer blandes av seg selv** i tanken (ingen knapper): har tanken delene til en legering, blir de legeringen, som en oppskrift. Bronse = 3 kobber + 1 tinn, messing = 3 kobber + 1 sink (begge trenger Nordic Ores) og stål = 4 jern + 1 koks. Koks lages av 2 kull på arbeidsbenken og legges i inngangen; uten koks blir jern værende jern. Resultatet er flytende metall i tanken (`metal:bronze`, `metal:brass`, `metal:steel`) som kan støpes som annet metall, og barrene smelter tilbake 1:1.
- **Barrer:** egne bronse- og messingbarrer. Stål bruker Nordic Machines' `nordic_machines:steel_ingot` når den er lastet (ny valgfri avhengighet), ellers en egen stålbarre.
- **Valg av metall:** klikk på et lag i tanken for å velge hva kranen heller (ellers metallet det er mest av). Vinduet viser valget. Klikket støper ingenting.
- Plassholderbarrene har bare farge (ingen tekstur ennå).

## 0.8.2 (krever API 1.168, core 0.30.2)
- **Rettet:** i kreativ brukes bøtta ikke lenger opp når den helles i luka for flytende brensel, og kull/malm i hånda blir værende når de legges inn gjennom luka (verdensregelen `mode` avgjør; en spillers egen `gamemode` er ikke synlig for Lua ennå).
- **Fjernet:** klikk på et metall i tanken støper ikke lenger en barre (støp med kranen og støpebenken, eller knappen «Støp alt til barrer»).

## 0.8.1 (krever API 1.168, core 0.30.2)
- **Rettet (bug 343):** smievinduet åpnes ikke lenger med feil («shapes[7].id must be 1-32 lower case letters, digits and _») når brenseltanken har lava. Formen til et lag i brenseltanken heter nå `f_tnx_lava` (kolonet i væskens id er byttet med `_`).

## 0.8.0 (krever API 1.168, core 0.30.0)
Daniels ønske 17-12: rør inn i luka for flytende brensel.
- **Brenseltanken er en maskinbuffer** (`#tnx:fuel`, væsketanker i core, punkt 339) i stedet for data i addonen. Luka for flytende brensel tar derfor **rør og varenett** i tillegg til bøtter, og tanken vises som vanlig i `machines.info`. Rommer 2 m³ per celle inni smelteverket.
- **Hvilke væsker som er brensel:** alle med merkelappen `tnx:fuel`. Lava får den av Smithing selv; en annen addon skriver `tags = { "tnx:fuel" }` og `properties = { fuel = <sekunder per m³> }` i `register_fluid` (se docs/Utvide-smelteverket.md).
- Mating, enheter og bøttehelling som i 0.7.0. Brytes kontrolleren, gis væsken som fylte bøtter, og den skjulte brenselgjenstanden gis aldri.
- Brenseldata fra 0.7.0 i verdensdata (`fueltanks`) leses ikke lenger (0.7.0 var ikke spilltestet).
- Tester: motortesten setter lava rett i tanken og ser at den mates inn i brenseldriften; vindustesten dekker bøtter, full tank og tegning.

## 0.7.0 (krever API 1.167, core 0.28.0)
Daniels ønske 17-12: luker og flytende brensel.
- **Tre luker** som kan stå i veggen i stedet for en murstein (de teller som vegg, ikke i hjørner): **varelukke** (`item_hatch`), **brenselluke** (`fuel_hatch`) og **luke for flytende brensel** (`liquid_fuel_hatch`). Hver koster 2 smelteverksmurstein og en jernbarre, kull eller en bøtte.
- Varelukka og brenselluka er `hatches` i core (326): trakter, varenett og rør som rører dem legger inn i smelteverket, bare i inngangen (malm og barrer) og brenselet, og bare innover. Høyreklikk med malm eller brensel i hånda legger stabelen inn (så mye det er plass til).
- **Flytende brensel:** høyreklikk luka med en bøtte lava, eller en bøtte med en væske fra en annen addon som har `properties.fuel` (sekunder per m³), så helles den i en egen brenseltank (2 m³ per celle inni, lagres i verdensdata). Tanken mater ovnen selv: hver enhet er 10 sekunder, lava 60 s per m³ (en bøtte = 6 enheter). Rør inn i luka for flytende brensel virker ikke ennå; den tar bare bøtter. Brytes kontrolleren, får du væsken tilbake som fylte bøtter.
- **Ekstra tank i vinduet** til venstre for metalltanken: lag per væske med hover («lava: 0,8 m³ av 16 m³») og en tekst under.
- Tester: motortesten (luker i veggen, kull og malm inn gjennom lukene, stein nektes) og vindustesten (bøtter, brenseltank, mating, tegning). Ikke spilltestet.

## 0.6.1 (krever API 1.166, core 0.27.0)
- **«Blokker»-knapp i smievinduet** (`block_menu`, API 1.166): åpner blokkmenyen til høyre. I kreativ legger et klikk en stabel i inventaret, og den kan dras rett inn i inngang og brensel. I overlevelse kommer oppskrifter der senere (core).

## 0.6.0 (krever API 1.164, core 0.25.0)
- **Hover over tanken** i smievinduet viser hva og hvor mye som er der: «Flytende jern: 23 barrer (5 % av tanken)» over hvert lag, og «Ledig plass: 409 av 432 barrer» over den tomme delen (`tip` på former i tegneflaten, API 1.164). Viktig når metaller blandes.
- **E lukker smievinduet** som Esc (core 0.25.0, ingen endring i addonen).

## 0.5.1 (krever API 1.163, core 0.23.0)
- **Metallet i smelteverket har vegger:** det vises som en kloss av flytende metall som fyller innsiden opp til der metallet står, ikke bare en flate, så det ser riktig ut gjennom glass i veggene. Modellene heter nå `metal_body_<x>x<z>` (én blokk høye, stables).

## 0.5.0 (krever API 1.163, core 0.23.0)
Daniels ønsker 17-12.
- **Tappeåpning i stedet for tappekran:** blokka i sideveggen (`nordic_smithing:smelter_tap`, samme id og oppskrift som før) heter nå «Tappeåpning» og gir bare tilgang til tanken. Den tapper ingenting selv.
- **Kran** (`nordic_smithing:faucet`, 2 jernbarrer + 1 smelteverksmurstein): en modellblokk som settes rett utenfor tappeåpningen (den snur seg mot deg). Høyreklikk på kranen heller én barre av metallet det er mest av ned i formen i støpebenken rett under. Mens den heller, vises en stråle av flytende metall og et svakt lys.
- **Støpebenken er en modell med fordypning på toppen.** Barreformen vises oppå når du legger den i, metallet stiger gradvis i formen mens det helles (3 s), kjøles (3 s) og vises så som en barre i formen. Høyreklikk med tom hånd for å ta barren. Benken heller ikke av seg selv lenger: bruk kranen for hver barre.
- **Smelteverket har ikke tak** (`open_top` i core, API 1.163): du ser ned i det, og det flytende metallet vises som en flate som stiger med tanken (i fargen til metallet det er mest av). Byggetegningen viser ikke lenger noe tak. Et smelteverk med tak virker fortsatt.
- **Egen fane «Nordic Smithing»** i blokkmenyen (kategorien `nordic_smithing:smithing`) med alle blokker og gjenstander, også de flytende metallene når denne addonen lager dem. Rennende metall vises ikke lenger i menyen (rettet i core 0.23.0, gjelder også vann og lava).
- Plassholdermodeller og -teksturer lages av `tools/lag_modeller.py` (GPT kan bytte dem, se GPT-NOTAT.md).
- Tester: motortesten bygger tappeåpning, kran og benk ved et 3×3×3, sjekker at kranen bare heller når den brukes, at form, stråle, stigende metall, barre og metallflaten i smelteverket vises (effektene), og at en kran uten tappeåpning ikke heller. Ikke spilltestet.

## 0.4.0 (krever API 1.162, core 0.22.0)
Daniels ønsker 16-12.
- **Større smelteverk, større inngang:** 16 i et lite (og før det er bygget), 32 fra 2×2×2 (8 celler inni) og 64 i et 3×3×3. Bruker kapasitet per maskin i core (`machines.configure{ capacity }`, API 1.162).
- **Tappekran** (`nordic_smithing:smelter_tap`, 2 smelteverksmurstein + 1 jernbarre): settes i en sidevegg i stedet for en murstein (teller som vegg). Den tapper flytende metall fra tanken, det metallet det er mest av, ned i en støpebenk. Høyreklikk stenger og åpner den.
- **Støpebenk** (`nordic_smithing:casting_basin`, 5 smelteverksmurstein): står rett utenfor kranen, i samme høyde eller én blokk lavere. Høyreklikk med en **barreform** (`nordic_smithing:ingot_mould`, 3 leire) for å legge den i. Metallet helles i 2 s og kjøles i 3 s, så ligger det en barre i benken: høyreklikk med tom hånd for å ta den. Formen blir liggende, så neste barre helles av seg selv. Tom hånd på en tom benk gir formen tilbake. Brytes benken, får du formen og en ferdig barre.
- Plassholderteksturer for kran, benk og form (GPT lager de ekte).
- Tester: motortesten setter en kran i veggen på et 3×3×3, en benk under, legger i formen og får jernbarrer, også at en stengt kran ikke tapper. Ikke spilltestet.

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
