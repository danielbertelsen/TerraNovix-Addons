# Nordic Power: endringer

## 0.15.0 (punkt 803)
- **Tech-treet (punkt 803):** vindmølle, vannhjul og dampmaskin ligger i jernalderen, alt elektrisk i techalderen.

## 0.14.1 (punkt 898)
- Nye teksturer.

## 0.14.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Store generatorer, turbiner og motorer bygges av den mindre utgaven i stedet for fra bunnen. Mastefot og luftlinje for 132 og 420 kV bygges av de mindre.

## 0.13.0 (punkt 877, krever core med `io_converters`)
- **Styringsluker:** kjelen, turbinene, generatorene, trafoene, girkassa, de store motorene, vanninntaket, vindmølla og vindturbinen tar PLS-luka og signalluka fra Nordic Circuits i veggen. På vannhjul, batteribank, dynamo og liten motor står luka inntil.
- En luke kobler maskinen ut og inn, og melder effekt, spenning, turtall eller lagret strøm. Vinduet sier fra når en luke har stoppet den.

## 0.12.0 (punkt 864, krever core med `pollution_kinds`)
- Kjelen slipper ut røyk, og sur gass når den går på kull eller olje. Samme mengder som før; tallene står nå i oppskriftene her og ikke i Nordic Environment.

## 0.11.0 (punkt 780)
- **Lyd:** vannhjul, vindmølle, stor vindturbin, vannturbin, dampmaskin, dampturbiner og kjel høres når de går. Motorer, generatorer, transformatorer og gir summer når det går strøm eller kraft gjennom dem.
- Lydene er CC0-opptak fra Freesound (`Inspirasjon.md`).

## 0.10.0 (punkt 752)
- **Dampturbin 1 MW** (7×4×3, 3000 o/min) med fire dampkoblinger, for reaktoren i Nordic Nuclear eller flere store kjeler. Den trenger 3 MW varme.
- **Generator 132 kV, 1 MW** (7×3×3) rett på turbinen. 132 kV fordi en luftlinje tar 20 A: på 22 kV er det bare 440 kW.
- Oppskrifter og guidebok. Modellene er plassholdere, laget av `tools/lag_maskiner.py`.

## 0.9.1 (punkt 766)
- **Store eksplosjoner graves mye fortere:** addonen hører ikke lenger om hver blokk et krater tar. Mister en kabel eller aksling veggen sin i en eksplosjon, retter den seg innen ca. 20 sekunder. Når en spiller tar veggen, skjer det med en gang som før.

## 0.9.0 (punkt 795)
- **Stor vindturbin:** opptil 25 kW (4000 N·m, 60 o/min), alt en aksling tåler i sakte fart. Tårn på bakken med tre blader, 23 blokker høy. Bygges fra turbinfoten, og akslingen kobles rett på den. Den følger vinden, høyden og fri plass foran bladene, som vindmølla.
- **Elmotor 22 kV, 250 kW:** multiblokk 5×3×3 med klemme på taket til en luftlinje og rask akseluke (600 o/min). Over 20 % for høy spenning stopper den, som de andre motorene.
- Oppskrifter og tekst i guideboka. Modellene og to teksturer er plassholdere.

## 0.8.1 (punkt 844)
- **Bygg setter hele den store kjelen med ett trykk** (før høyst 64 blokker per trykk).

## 0.8.0 (punkt 751, krever API 1.267)
Dampkraft: kjel, damp i rør, turbin og vannet tilbake. Rørene er fra Nordic Logistics (gassrør og væskerør).
- **Dampkjel** i fri størrelse, fra 1×2×1 til 4×5×4 inni. 25 kW varme per blokk inni, altså 50 til 2000 kW. Velg størrelsen i vinduet, så bygges boksen med brenselluke, vannkobling og dampkobling. Brenner kull, stokker og flytende brensel (`#tnx:fuel`, som diesel fra Nordic Oil). Fylles for hånd, med bånd eller med rør. Bruker et minutt på å bli varm, og brenner bare det dampen koster.
- **Dampmaskin** (12 kW, 60 o/min), **dampturbin** (100 kW, 600 o/min) og **stor dampturbin** (250 kW, 600 o/min). De gir bare mekanisk kraft, og bruker damp etter lasten på akselen. Med for lite damp går de jevnt med mindre kraft.
- **Vannet** kommer ut av turbinen og går i rør tilbake til kjelen. Ingenting forsvinner. Uten rør tilbake stopper turbinen når den er full.
- **For andre addons:** dampen er `tnx:steam` i et vanlig `tnx:gas`-nett, så en reaktor kan mate de samme turbinene. 1 m³ damp er 500 kJ varme, og 100 m³ damp er 1 m³ vann.
- Oppskrifter og side i guideboka. Modeller og sju teksturer er plassholdere.
- Tester: `tests/power_test.cpp` (forbruk etter last, vannet i ring, for liten kjel, damp fra en annen addon) og et dampkraftverk i `tests/np_spill_test.gd`.

## 0.7.0 (punkt 772)
- **Store maskiner av maskindeler:** med Nordic Ores trenger 22 kV-generatoren, 1 kV-motoren, battericellene og trafostasjonene 22/132 og 132/420 kV deler fra trinn III til V. Uten Nordic Ores er oppskriftene som før.

## 0.6.2
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker, og akslene leter ikke etter naboer der det ikke finnes aksler eller kabler.

## 0.6.1

- Ferdige teksturer i stedet for plassholderne.

## 0.6.0 (punkt 710)
- **Elmotorer:** strøm inn, aksling ut i 60 o/min, for maskiner som går på aksling (knuseren og vaskeriet i Nordic Ores). **230 V, 3 kW** er én blokk, **1 kV, 20 kW** er en multiblokk (3×2×2). Turtallet følger spenningen; over 20 % for høy spenning stopper motoren, og vinduet sier fra (også ved overlast). Akselanimasjonen tåler turtall over 600. Oppskrifter og side i guideboka. Modeller og kontrollerteksturen er plassholdere.
- **Rettet:** vinduene til generatorene, dynamoen og girkassa viste «0 omdr/min» på akslingen selv om den gikk.
- Tester: `tests/power_test.cpp` (begge motorene, turtall ved feil spenning, tallene i vinduene).

## 0.5.2
- **Nye teksturer:** maskinarket, vannhjul, vindmølle, batterier, inntak, rør, turbin og generator har fått ferdige teksturer.

## 0.5.1
- **Sider i guideboka** (tast P): din første strøm, vannhjul og vindmølle, aksling og girkasse, vannkraftverk, kabler og luftlinjer, trafoer og batteribank, på norsk og engelsk.

## 0.5.0
Vannkraftverk og to større generatorer. Alt på 600 o/min, uten girkasse.
- **Vanninntak** (multiblokk 3×3×2): rista settes mot et vann eller en elv. Vannføringen følger hvor mye vann som står foran den (minst 60 blokker, full ved 300: 0,64 m³/s). Vannet brukes ikke opp.
- **Trykkrør** fra koblingen under inntaket til koblingen bak på turbinen, høyst 400 blokker. Røret kan ikke gå høyere enn inntaket.
- **Vannturbin** (multiblokk, 42 blokker): vannføring × fallhøyde × 9,81 × 80 %, høyst 250 kW på akselen. Turbiner på samme inntak deler vannet, og flere inntak på samme rør legges sammen.
- **Generator 1 kV, 20 kW** (multiblokk 3×2×2) med klemme rett til en kabel.
- **Generator 22 kV, 250 kW** (multiblokk 5×3×3) med klemme på taket rett til en luftlinje.
- Oppskrifter på alt. Modeller og teksturer er plassholdere.
- Tester: `tests/power_test.cpp` (kraft, deling av vann, for lite vann, brutt rør, rør over en rygg, generatorene) og et kraftverk i `tests/np_spill_test.gd`. Ikke PC-testet.

## 0.4.0 (krever Nordic Machines)
Vann og vind gir kraft, og alt i addonen kan lages og settes ut i overlevelse. Vannhjul og vindmølle gir bare **mekanisk** kraft på akselen; dynamoen gjør den til strøm.
- **Vannhjul** (multiblokk, 60 o/min): lite 3×3 med 100 N·m og stort 5×5 med 300 N·m. Rennende vann rundt hjulet bestemmer momentet, stille vann gir ingenting. Vannet brukes ikke opp.
- **Vindmølle** (multiblokk, 85 blokker, 60 o/min, opptil 400 N·m): vind, høyde og fri plass foran vingene bestemmer momentet.
- **Dynamo**: 60 o/min inn, 230 V og opptil 3 kW ut, 92 %.
- **Girkasse** (multiblokk 3×3×2): 60 ↔ 600 o/min, 250 kW, 97 %.
- **Batteribank** (multiblokk 3×2×2): 5 kWh, 3 kW inn og ut.
- Høyreklikk på navet, foten, girkassa eller banken åpner et vindu som viser plassen, bygger den og viser hva maskinen gir.
- **Akselen** tåler 4000 N·m (før 100). Teststykkene heter nå «Aksling».
- **Oppskrifter** på arbeidsbenken for alt utenom de fire kreative enhetene, med deler fra Nordic Machines. Kabler, trafoer, klemmer og master kan settes ut i overlevelse. En mastefot setter hele masta, og du får den tilbake når en del rives.
- Modellene og teksturene på de nye maskinene er plassholdere (`tools/lag_maskiner.py`).
- Tester: `tests/power_test.cpp` (kilder, girkasse, batteri, oppskrifter, lik blokkliste ved hver oppstart) og `tests/kjor_godot_test.sh` (bygging fra vinduet i det ekte spillet, bilder med en mappe som andre argument). Ikke PC-testet.

## 0.3.3 (punkt 454)
Rettet krasj fra 0.3.2: med en stigende kabel feilet `fx.set` (tabell som peker på seg selv) i hver timer, og ingen kabler skiftet form etterpå.

## 0.3.2 (punkt 454)
Kabelskriptet er lett: en kabel som har funnet sin form (og ikke venter på noe) sjekkes ikke igjen før en blokk innen to steg endres, i stedet for seks oppslag per kabel hvert halvsekund (85 % av addonens tid med 340 nett). En skanning av cellen hver 20. sekund beholder det den vet. Samme utseende og samme blokker. Ikke PC-målt.

## 0.3.1 (punkt 449)
Hakket fra akslene borte: `grid.info` bygger hele nettrapporten, så turtallet leses nå for fire aksler per halvsekund og beholdes på akselen (hver leses på nytt etter ca. 3 s) i stedet for for opptil 20 hvert halvsekund. Ny aksel får turtall i løpet av få oppdateringer.

## 0.3.0 (krever API 1.182)
Over på den nye strøm- og akselmodellen (punkt 433/434/435): spenning, strøm og turtall er verdier som flyter i nettet, ikke en blokk per verdi. **1663 → 208 blokker i taggene (kabler 132, aksler 76) pluss 4 kreative enheter, master og trafoer.** Gamle verdener med de gamle blokk-id-ene virker ikke (ingen bakoverkompatibilitet).
- **Én kabel** (`nordic_power:test_cable`, én nodetype: 20 A, 1000 V, 0,005 ohm per blokk, spenningsfall regnes). Kabelen skifter form etter naboene som før, men ikke lenger etter spenning. 1 kV-kabelen er borte (samme kabel).
- **Fire kreative enheter** (generator og forbruker, elektrisk og mekanisk) i stedet for 1240. Vinduet setter verdiene per blokk med `grid.set` (spenning 12/24/48/230 V og strøm; turtall 60–600 og moment) og av/på med tilstanden `enabled`. En generator med en annen spenning enn nettets sterkeste kilde gir ingenting (`status = "conflict"`).
- **Aksler** er én nodetype (`tnx:shaft`, 100 N·m). Animasjonen leser turtallet fra nettet (`grid.info(...).rpm`, med fortegn) i stedet for å lete etter generatorer selv.
- **Transformatorer** er omformere (`role = "converter"`, `ratio` = høy/lav spenning): liten 230 V/1 kV (blokk) og tre multiblokker 1/22, 22/132 og 132/420 kV. Statusvinduet bruker `grid.converter`.
- Luftlinjene sjekker bare at endene er riktig type terminal; luftspennet får `max_voltage` 10 % over linjespenningen (melding `grid_overvoltage` ved brudd).
- Test: `tests/power_test.cpp` har ny `test_grid` (generator-kabel-forbruker, spenning 24 → 48 V med `grid.set`, avvist verdi, aksel med turtall og moment, omformer).
- Ikke spilltestet; PC-målingen (mål ≤1 ms per nettsteg) tas med Daniel.

## 0.2.6 (krever API 1.176)
- **Mindre addon** (punkt 412): modellene (`src/models`, 327 .glb-filer) er sveiset: like hjørnepunkter (posisjon, normal, UV) deles og trekantene ligger i en indeksliste. Mappa går fra 12,0 til 8,7 MB (zip-en blir 1,32 → 1,47 MB, siden de like punktene var lette å pakke). Utseendet er likt: for alle 280 filer som endret seg er trekantene (posisjon, normal, UV), materialer og noder sjekket mot de gamle filene.
- Ingen endring i Lua, blokk-id-er eller oppførsel.

## 0.2.5 (krever API 1.176)
- **Mindre hakking** (punkt 409): akselanimasjonen skannet 33×33×33 blokker rundt hver spiller to ganger i sekundet for å finne aksler og kabler (ca. 5 ms, opptil 43 ms med 340 kraftlinjer). Nå husker den hvor de står, per celle på 16×16×16: en celle skannes når en spiller kommer nær, holdes oppdatert fra `block_changed`, og skannes på nytt hver 20. sekund (tidligere hvis noe ikke var lastet). En aksel regner ut koblingsvarianten sin på nytt bare når en nabo har endret seg. Målt med 340 aksler i kjerne-motoren: 6,5 → 1,9 ms per oppdatering (1,2 ms av det er nettsteget som uansett går). Kabler gjør samme arbeid som før per oppdatering.
- Ny test: `tests/power_test.cpp` (`bash tests/kjor_tester.sh <terranovix>`, `bench` som andre argument måler tiden).

## 0.2.4 (krever API 1.176)
Første versjon i repoet: elektrisk og mekanisk kraft (kabler, aksler, generatorer og forbrukere, transformatorer, master og mastetopper, gjennomføringer og terminaler).
