# Nordic Depths: endringer

## 0.1.2
- Side i guideboka (punkt 624).

## 0.1.1
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.1.0 (krever API 1.202, core 0.91.0)
- **Første steder under jorden** (punkt 459, steg 5), satt sammen av deler på nytt hver gang (`placement.where = "place"`, docs/Underjordiske-steder.md i core):
  - **Gravkammer**: 17 slags rom og ganger, 4 storkammer (konge, skip, trone, brønn), 3 innganger. Teglstein, røys, skifer, granitt, svart stein, is, og marmor med Nordic Biomes.
  - **Forlatt gruve**: 16 slags rom og ganger, 3 storrom (malmåre, kontor, dagbrudd), 3 innganger. Kull, jern, kobber, gull og diamant.
  - **Trollhall**: 10 slags rom og ganger, 3 skattkamre, 4 haller. Mose, stein, frost og glo.
- 52 slags steder av 475 deler med Nordic Biomes og Nordic Building Blocks (49 av 443 uten). Hvert sted har nøyaktig én stor skattkiste, innerst.
- 20 egne blokker (knokler, urner, steinkister, runestein, ildfat, bål, skinner, gammel vogn, gitter, gryte med mer) og seks byttetabeller.
- Hvor ofte stedene kommer styres av `caves.places` i generatorprofilen.
- Delene tegnes av `tools/draw/*.lua` og skrives til `src/drawn_*.lua` av `tools/lag_data.py`. Endre tegningene, ikke `drawn_*.lua`.
- Teksturene for bein, gull, rust, pels, runer, glør og spindelvev er plassholdere.
- Addonen står alene, så den kan flyttes inn i Nordic Villages eller Nordic Biomes senere.
