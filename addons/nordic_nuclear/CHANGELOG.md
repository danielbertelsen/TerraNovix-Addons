# Nordic Nuclear: endringer

## 0.8.0 (punkt 803)
- **Tech-treet (punkt 803):** alt ligger i fremtiden, som åpnes av råuran eller kretskort nivå 3.

## 0.7.1 (punkt 898)
- Nye teksturer.

## 0.7.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Blybeholder: 7 bly og 2 bolter. Avfallsbeholder: blyblokk, 3 bly, 3 stålplater og 2 bygningsstein.

## 0.6.1 (punkt 877)
- Styringslukene fra Nordic Circuits kan også stå i veggen på dampgeneratoren.

## 0.6.0 (punkt 864, krever core med `pollution_kinds`)
- Gassen fra en nedsmelting driver ut i landskapet som radioaktivt støv, også uten Nordic Environment (som er borte).
- **Vernehetten** verner også lungene mot skitten luft, like godt som støvmaska. Den er bare merket med `air` i `tnx:clothing`, så enhver addon kan gjøre det samme med sine hjelmer.

## 0.5.0 (punkt 877)
- **Styringsluker i veggen:** PLS-luka og signalluka fra Nordic Circuits kan stå hvor som helst i skallet på begge reaktorene, i stedet for en veggblokk.

## 0.4.1 (punkt 780)
- Lyd: sentrifugen, dampgeneratoren, summing fra en reaktor i drift, alarm ved nødstopp, lekkasje og nedsmelting, og hvesing når ventilen slipper damp.

## 0.4.0 (punkt 856)
- **Vannreaktor:** en tryggere reaktor uten grafitt, med eget styringspanel. Blir den for varm eller mangler vann, avtar reaksjonen av seg selv. Ettervarmen må fortsatt kjøles bort, og nødstoppen er fortsatt din. En kjerne på 5 × 3 × 5 gir rundt 3 MW, nok til dampturbinen på 1 MW.
- **Dampgenerator** i valgfri størrelse med rørbunter inni (125 kW hver). Vannet fra kjernen går i en lukket krets og blandes aldri med dampen. Ett varmtvannsrør holder til den største reaktoren.
- **Sentrifuge:** 4 uranbarrer blir 1 anriket uran på ett minutt (230 V, 3 kW). To av dem blir en anriket brenselsstav på 6 GJ, tre ganger så mye som en vanlig.
- Side i guideboka. Åtte nye teksturer er plassholdere.
- Tester: del 10 (sentrifuge) og del 11 (vannreaktor med dampgenerator og ekte rør, turbin som stopper, pumper uten strøm, tom for vann).

## 0.3.0 (punkt 752)
- **Kjølebasseng:** brukte staver kjøles i **brenselsstativer** med minst to blokker vann over. Bassenget graver spilleren selv. Fem minutter per stav, plass til 16 i hvert stativ, og stavene lyser blått gjennom vannet mens det kjøler. Hver blokk vann stopper 60 % av strålingen, og et tørt stativ kjøler ingenting.
- **Avfallsbeholder** for 64 avkjølte staver. Der stråler de ikke.
- **Staver i en vanlig kiste stråler.** Kasser i Nordic Logistics gjør det ikke ennå.
- **Bånd og rør** kan ta brukte staver ut av brenselsluka og fylle og tømme stativene.
- **Store reaktorer får flere dampluker** i byggehjelpen, én per MW, for et gassrør tar ikke mer. De passer til dampturbinen på 1 MW i Nordic Power 0.10.0.
- Side i guideboka. Tre nye teksturer er plassholdere.

## 0.2.0 (punkt 752)
- **Reaktor** i valgfri størrelse (inni 3 × 2 × 3 til 7 × 6 × 7). Kjernen legger du selv av brensel, grafitt, styrestaver og vannkanaler. Vinduet har byggehjelp, og kan ta med en ferdig kjerne.
- **Damp** til turbinene i Nordic Power og vann tilbake. Kjølepumpene trenger 230 V.
- **Ingen automatisk stopp.** Nødstopp i vinduet og i veggen, avblåsingsventil, og et skall som gløder rødt når den blir for varm. Målinger ut og styring inn som signal og til en PLS, så spilleren kan bygge sikkerheten selv.
- **Nedsmelting** med verdensvalg: ingen, bare reaktoren, eller med eksplosjon. En tett hall holder gassen inne.
- **Stråling:** dose med følger, geigerteller, vernedrakt, blykasse og jodtabletter. Uranmalm stråler litt, bly og betong skjermer.
- Trenger core med punkt 752 (egenskapen `block_radiation`).
- Teksturene er plassholdere, laget av `tools/lag_data.py`.
- Tester: `tests/nuclear_test.cpp` (ekte server) og `tests/nuclear_spill_test.gd` (det ekte spillet).
