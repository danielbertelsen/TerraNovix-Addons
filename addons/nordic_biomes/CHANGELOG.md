# Nordic Biomes: endringer

## 0.4.0
- **Ny Vidde** (`vidda`): kald, åpen slette med lav, lyng, fjellsmelle, små tjern og lave fjellbjørker. Tar over grunnspillets tundra (valget «Vidde (i stedet for tundra)», på som standard).
- **Furumo i stedet for ørken** (valg, på som standard): ingen ørken i nordisk verden; furumoen tar over landet.
- **Justerte andeler** (snitt av seks verdener): bjørkeli fra 1,2 til ca. 3,7 % av landet, eikelund fra 1,0 til 3,6 %, slåtteeng fra 0,4 til 2,0 %, setervoll fra 0,3 til 1,6 %, furumo fra 2,4 til ca. 12 % (med ørkenvalget). Myra tar nå også grunnspillets myr nær fjellfoten.
- **Fjellplatå** er ikke lenger en kopi av høyfjellet: snaufjell med gress, lavmatter, ur, lyng og spredte fjellbjørker.
- Høyfjellet har overheng under klippekantene, og bjørkelia litt.
- **Fem huletyper** (hver sitt valg i «Opprett verden», alle på):
  - Bergsaler: store haller inne i fjellet (høyfjell, fjellplatå, fjelltopper), y 135-300.
  - Isgrotter: ganger med isvegger høyt oppe i høyfjellet, y 200-420.
  - Marmorgrotter: ganger med marmorvegger under skogene, y 60-135.
  - Kildegrotter: små vannfylte grotter med leirvegger under myra, y 96-126.
  - Jotunsaler: sjeldne, svært store haller dypt under addonens biomer, y 50-118.
- **Hulepynt** mens verden lages: istapper under istak, dryppstein i marmorgrottene, hengende røtter fra taket nær overflaten og hulemose på gulvet under skog, myr og eng, småstein dypere nede.
- Nye blokker (plassholdertekstur): marmor, hulemose, hengende røtter, istapp, dryppstein. Ny struktur: fjellbjørk.
- Rettet tekster: «Lavt enggress», beskrivelsen av addonen.
- Krever spill med API 1.45 (`requires: worldgen_caves`).
- Testet med den ekte generatoren (`tests/generator_test.cpp`), ikke spilltestet.
