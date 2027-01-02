# Nordic Ores: endringer

## 0.16.0 (punkt 803)
- **Tech-treet (punkt 803):** tinn, sink, bly og nikkel ligger i kobberalderen, knuseren, vaskeren og første bor i jernalderen, sølv og platina i gullalderen, kobolt, titan og wolfram i diamantalderen, lysbueovnen og de større borene i techalderen, og uranbarren i fremtiden.
- Råuran er en av nøklene til fremtiden.
- Støping i lysbueovnen følger alderen til metallet.
- Trenger core med tech-treet (`tech_tree`).

## 0.15.1 (punkt 797)
- Ekte teksturer i stedet for plassholderne.

## 0.15.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Borhode nivå 1 lages nå av jernboret (som før ikke ble brukt til noe) og 2 jern. Borestyring nivå 2 og 3: 3 av hver del i stedet for 4.

## 0.14.0 (punkt 877)
- **Styringsluker i veggen:** PLS-luka og signalluka fra Nordic Circuits kan stå i stedet for en ramme i knuseren, vaskeren, boretårnene og lysbueovnen.
- Boretårnene melder dybde, om de er framme og hvorfor de venter. Lysbueovnen melder hvor full smeltetanken er, og programmet kan velges fra en PLS.

## 0.13.2
- Aluminium- og litiummalm krever nå jernhakke (før holdt det med steinhakke).
- Tappekranen på lysbueovnen støper stål til samme barre som smelteverket (Nordic Machines sin når den er på).

## 0.13.1 (punkt 780)
- Lyd: knuseren, vaskeren, boretårnet og lysbueovnen.

## 0.13.0 (punkt 772)
- **Metallene går i maskindelene:** aluminium, titan, wolfram, platina, litium og kvarts fyller merkelappene i Nordic Machines.
- **Store maskiner av maskindeler:** med Nordic Machines trenger lysbueovnen og boretårn tier 2 og 3 (kontroller og borehoder) deler fra trinn II til V. Uten Nordic Machines er oppskriftene som før.

## 0.12.3
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.12.2

- Ferdige teksturer i stedet for plassholderne.

## 0.12.1
- Retter en feil i loggen fra kobberoksidasjonen. Regn og sludd gjør nå at kobberblokker oksiderer raskere, slik det var ment.

## 0.12.0
- **Malmfelt under grunnfjellet:** ni slags felt med 1 000 til 10 000 malm, hver med hovedmalm, bimalm og sjelden malm. Gull- og wolframfelt (med diamant, titan, uran og platina) ligger bare under fjell. Feltene blir tomme. Den geologiske skanneren viser felt innen 256 blokker.
- **Boretårn i tre tiers** på aksling: borer 1 × 1, 2 × 2 eller 3 × 3 ned til grunnfjellet, setter borerør i hullet og henter så malm fra feltet. Tier 1 gir 1 malm per 4 s, tier 2 per 2 s og tier 3 per sekund.
- **Tre valg i Opprett verden:** hvor ofte det er vanlige malmårer, hvor store de er, og størrelsen på malmfeltene. «Normal» gir samme malm som før.
- **Luke for stein og mineraler:** settes i boretårnet ved siden av utgangsluka. Da går bare metallmalm i utgangsluka, og et bånd derfra til knuseren stopper ikke på stein eller kull.
- **Søkeverktøyene viser hele svaret i et vindu.** Før kom hver linje som egen melding, og bare den siste ble synlig.
- **Byggehologrammet blir stående** når vinduet lukkes, til maskinen er bygd eller spilleren skjuler det. Gjelder alle maskinene.
- Maskiner på aksling sier fra når akselen går for sakte, og hvor fort den må gå.
- Inn- og utgangslukene bruker den felles vareressursen `tnx:items`, så bånd og rør fra Nordic Logistics kan kobles rett til. Før måtte det stå en kiste imellom.
- Krever grunnfjell i core (punkt 714) for å stoppe på grunnfjellet; uten det stopper boret nederst i verdenen.

## 0.11.0
- **Lysbueovn:** ny 5×4×5 multiblokk på 200 kW / 22 kV (strøm fra Nordic Power). 9 knuste eller rensede + 1 grafitt gir 1 m³ flytende metall. Bronse, messing, stål og rustfritt stål.
- Ovnen har bare flytende metall. **Tappekran og barrestøpeform:** kranen mot uttaksventilen, formen under, én barre om gangen.
- Inntaks- og uttaksventil kobler til rør og tanker, også fra Nordic Smithing.
- Ny barre: rustfritt stål.

## 0.10.0
- **Vaskeri:** ny 3×3×3 multiblokk på aksling. 2 knuste + 0,25 m³ vann gir 3 rensede, så 1 metallmalm blir 3 barrer. Vanninntaket henter fra vann inntil det (bruker det ikke opp) eller får det fra rør.
- Akselinntaket heter nå bare «Akselinntak» og brukes av begge maskinene.

## 0.9.1
- **Sider i guideboka** (tast P): å finne malm, dybdene, knuseren og lagringsblokkene, på norsk og engelsk.
- **Rettet (punkt 585):** addonen slo av kobberet som stikker opp nær startstedet, så den første kobberhakka krevde graving.

## 0.9.0 (krever API 1.186)
- **Knuseren er bygget om:** akselinntaket (nytt, erstatter knuserpanelet) står rett under kontrollen, og vinduet åpnes på kontrollen. Drives bare av aksel (kreativ motor eller sveiv via `tnx:shaft`); en strømkabel kan ikke lenger kobles rett til.
- Nytt knuservindu med turtall, moment, fremdrift, inn- og utgangsplass og rotering av byggehologrammet.
- Nye teksturer på metall-, mineral- og kobberblokkene.
- Rettet ved innlegging: akselinntaket på kontrollen hadde en port motoren avviser, så addonen ikke lastet.

## 0.8.0
- **Malm etter bergart (punkt 459):** hva en forekomst inneholder, avhenger av berget den ligger i. Granitt og gneis har mer gull, tinn, wolfram, uran, litium og kvarts; basalt og gabbro mer jern, kobber, nikkel, kobolt, krom, platina, titan og diamant; skifer mer kull, grafitt, svovel, sølv, bly og sink; tuff mer svovel, kobber, gull og sølv; kalkstein mer kalk, bly, sink, salt og fosfat. Tallene står i `rich_in` i `main.lua`. Mengden malm er omtrent som før.
- Malmen legges også i gneis, gabbro, tuff og kalkstein fra Nordic Biomes (med utseendet til granitt, basalt, dypstein og stein).
- Maskinrammen kan lages av all byggestein (`#base:building_stone`). Gjelder bare nytt terreng. Ingen core-endring; Nordic Biomes er valgfri.

## 0.7.0 (krever API 1.181)
- Maskinene bruker den felles strømressursen `tnx:power` (punkt 435) i stedet for en egen: en kabel fra Nordic Power kan nå mate knuseren. Forbrukeren tar imot 80–120 % av oppgitt spenning (`accepts`). Aksel (sveiv og kreativ motor) er som før.

## 0.6.0 (krever API 1.101)
- Nye oppbevaringsblokker (punkt 401), 46 stk: ingotblokker for alle 17 metaller (jern, kobber og gull bruker base-ingots), råmalmblokker for de samme 17, mineralblokker (kull, svovel, salt, kvarts, grafitt, kalkstein, fosfat, kalium, fluoritt, diamant) og kvartsmurstein. Oppskrift 9 → 1 og tilbake på arbeidsbenken (kvartsmurstein: 4 kvartsblokker gir 4). Kullblokka er brensel (800 s i ovnen). Ny fane «Metall- og mineralblokker» og merkelappene `#nordic_ores:storage_blocks` og `#nordic_ores:metal_blocks`.
- Kobberblokka oksiderer i fire trinn (ny, preget, værslitt, oksidert) når minst én side har luft; snitt 40 minutter per trinn, raskere i regn, og tiden regnes av `dt` (også etter søvn). Øks skraper ett trinn tilbake. Bare dekor. Voksing venter til Farming har bivoks.
- Alt genereres av `tools/lag_blokker.py` (rediger der, ikke JSON for hånd). Teksturene er plassholdere (tint per blokk); behovene står i `tools/teksturbehov.json`.
- Tester: `tests/kjor_tester.sh <TerraNovix>` (motoren uten Godot).
- Ikke spilltestet.

## 0.5.0 (krever API 1.101)
- Knuseren tar malm fra andre addoner: bufferne er nå merkelappene `#nordic_ores:crushable` (inn) og `#nordic_ores:crushed_materials` (ut). En annen addon legger malmen og den knuste varen i merkelappene og registrerer en oppskrift på knuseren. Se `docs/Utvide-knuseren.md`.
- Inngang har nå felles plass 32 for alle malmer, utgang 64 (før 16 og 32 per vare).
- Maskinvinduet: plassene for inngang og utgang er bundet til maskinen (API 1.100). Motoren flytter tingene selv, så vinduet og luka kan ikke lenger ta det samme samtidig. Inventarplassene viser bare det maskinen bruker.
- Formet knuser viser én modell i stedet for 27 blokker når du står nær (API 1.101). Modellen er en enkel plassholder (`src/models/crusher.glb`, lages av `tools/lag_knuser_modell.py`) med valser og svinghjul som snurrer når den jobber. Lukene syns ikke når konstruksjonen er formet, men virker som før.
- Ikke spilltestet.

## 0.4.0
- Ny felles maskinbase (`src/machine_base.lua`) som alle multiblokkmaskiner skal bruke: registrering, drift (aksel + strøm), luker, trygg demontering og standardvindu. Knuseren er nå bare en beskrivelse (`src/crusher.lua`).
- Nytt maskinvindu: tilstand, kraftsone (rotasjon: RPM, Nm, W; strøm: V, A, W), fremdrift, inngangsplasser, utgangsplasser og ditt inventar. Dra malm fra inventaret inn, og knust malm ut. Knappene «Legg inn», «Ta tilbake» og «Ta ut» er borte.
- Inngangsluke og utgangsluke (`item_input_hatch`, `item_output_hatch`): kan stå på de fem flatesentrene som ikke er panelet. Inngangsluka trekker fra en kiste inntil og mater maskinen; utgangsluka tar ferdige varer og legger dem i en kiste inntil. Filter settes automatisk (taggene `nordic_ores:crushable` og `nordic_ores:crushed_materials`).
- Håndsveiv og kreativ motor virker nå mot alle maskiner som bruker basen, og mot hvilken som helst blokk i konstruksjonen.
- Ikke spilltestet.

## 0.3.1
- Prospektering sier nå hvor nærmeste funn er i forhold til der du ser: «Retning (blokker): 16 fremover, 2 til venstre, 3 ned».
- Velg malm: hold et prospekteringsverktøy og trykk O (kan endres under Kontroller). Et vindu viser «All malm» og de 26 malmene; valget gjelder til du bytter eller går ut av verdenen.

## 0.3.0
- Håndsveiv (`nordic_ores:hand_crank`, lages på arbeidsbenk) erstatter vindusknappen: sett den inntil knuserens 3×3×3-konstruksjon og høyreklikk. Hvert klikk gir 3 s full fart, maks 12 s lagret.
- Kreativ motor (`nordic_ores:creative_motor`, bare kreativ): gir hele tiden full fart til en knuser den står inntil.
- Prospekteringsverktøy som leser de ekte malmblokkene (lastede chunker): prospektørhammer (16 blokker, nærmeste malm), malmdetektor (32, alle typer med mengde og avstand) og geologisk skanner (64, også forskyvning og Y-spenn). Høyreklikk i lufta med verktøyet. Skanningen går i små bokser, noen få per tikk.
- Ny tagg `nordic_ores:ore_blocks` (alle malmblokker, vanlige og rike).
- Plassholdertekstur og foreløpige oppskrifter (ikke balansert). Ikke spilltestet.

## 0.2.4
- Knuseren har nå to drifter: mekanisk aksel (nominelt 60 rpm, 100 Nm, ca. 630 W, minst 20 rpm) og elektrisk nett som reserve (ressursen `nordic_ores:power`, kontrollkjernen er forbruker på 630 W).
- Håndsveiv: knappen «Drei sveiven» gir akselen full fart i 12 sekunder (spilleren må stå ved panelet). Sveiven slippes ved stopp og ved oppstart av verden.
- Vinduet viser aktiv drift og effekt. Uten drift står maskinen som «Mangler kraft» (kraften pauser og bevarer fremdrift).
- Av/Auto-bryteren (`manual`) hadde forrang fra før og er uendret.
- Ikke spilltestet.

## 0.2.3
- Knuseren tar nå alle 16 metaller (ikke bare kobber): 1 malm gir 2 knust, og knust metall smeltes 1:1 til barre (totalt 2×).
- Nye gjenstander `nordic_ores:crushed_<metall>` (15 nye) med plassholdertekstur (gjenfarget kobbertekstur, skal tegnes på nytt) og tagg `nordic_ores:crushed_materials`.
- Knusevinduet viser én rad per metall som ligger i maskinen; «legg inn», «ta tilbake» og «ta ut» virker på alle.
- Grense: motoren tillater 32 buffere per maskin, og 16 inn + 16 ut fyller dem. Malm fra andre addoner kan derfor ikke legges til ennå (API-hull, se oppgavelisten).
- `docs/` har spesifikasjon og implementeringsplan.
