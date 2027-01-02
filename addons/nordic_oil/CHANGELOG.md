# Nordic Oil: endringer

## 0.8.0 (punkt 803)
- **Tech-treet (punkt 803):** olje ligger i techalderen.

## 0.7.2 (punkt 797)
- Ekte teksturer i stedet for plassholderne.
- Boretårnrammen er gjennomsiktig i åpningene.

## 0.7.1 (punkt 898)
- Nye teksturer.

## 0.7.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Stor rigg og dieselmotor koster litt mindre, så de får plass i ni ruter.

## 0.6.0 (punkt 877)
- **Styringsluker i veggen** på pumpejakken, riggene, raffineriet, kjemianlegget og dieselmotoren, og inntil bensinmotoren.
- Brønnene melder dybde, om de er framme og hvorfor de venter. Motorene kan startes og stoppes, og melder effekt og turtall.

## 0.5.0 (punkt 864, krever core med `pollution_kinds`)
- Raffineriet, kjemiverket og motorene slipper ut røyk og sur gass. Samme mengder som før; tallene står nå her og ikke i Nordic Environment. Motorene følger drivstoffet de brenner.

## 0.4.0 (punkt 780)
- **Lyd:** pumpejakken, borerigger, bensin- og dieselmotorer, raffineriet og kjemiverket høres når de går.
- Lydene er CC0-opptak fra Freesound (`Inspirasjon.md`).

## 0.3.1 (punkt 846)
- **Ingenting gror på oljedammene** lenger (blomster, gress, kvister). Gjelder land som ikke er laget ennå.

## 0.3.0 (punkt 769)
- **Oljeskanneren** rekker 1024 blokker (før 256).
- **Flere og større oljedammer:** omtrent tre til fire ganger så mange på flatt land, og 7 til 13 blokker brede (før 5 til 9). Nye dammer kommer bare i land som ikke er laget ennå.

## 0.2.1
- **Asfalt er vei** for kjøretøy som følger vei (merkelappen `tnx:road`, punkt 824).

## 0.2.0 (punkt 772 og 774)
- **Kjemianlegg** (3 × 3 × 3, 10 kW): bensin og kull blir gummi, bensin alene blir plast, tungolje og grus blir asfalt. Luker for væske og varer, og plasser i vinduet.
- **Gummi og plast** går inn i delene i Nordic Machines i stedet for lær og glass.
- **Asfalt** til veier.
- **Store maskiner av maskindeler:** med Nordic Ores trenger den store boreriggen, dieselmotoren og kjemianlegget deler fra trinn III og IV. Uten Nordic Ores er oppskriftene enklere.
- Teksturene til kjemianlegget, lukene, asfalten, gummien og plasten er plassholdere.

## 0.1.1
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.1.0 (punkt 750)
- **Olje i verden:** dammer på flatt land og lommer i berget, av ekte oljeblokker. Store felt under grunnfjellet, flest og størst under havet, med verdensvalg for størrelsen.
- **Oljeskanner:** felt innen 256 blokker, med retning, avstand og mengde.
- **Nikkepumpe, liten og stor borerigg:** multiblokker på aksling (60 o/min). Riggene borer til grunnfjellet, også gjennom vann.
- **Raffineri:** 10 m³ råolje blir 4 diesel, 3 bensin og 2 tungolje. Går på strøm eller sin egen tungolje.
- **Bensinmotor (25 kW) og dieselmotor (250 kW):** aksling ut, drivstoff etter last.
- **Jerrykanne** på 1 m³, også som brensel i Nordic Boats og Nordic Trains.
- **Ståldekk, fagverksbein og rekkverk** til plattformer.
- Teksturene er plassholdere, laget av `tools/lag_data.py`.
- Tester: `tests/oil_test.cpp` (ekte server og generator) og `tests/oil_spill_test.gd` (det ekte spillet).
