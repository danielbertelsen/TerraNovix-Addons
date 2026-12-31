# Nordic Nuclear: endringer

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
