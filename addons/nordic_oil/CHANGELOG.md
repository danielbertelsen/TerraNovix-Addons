# Nordic Oil: endringer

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
