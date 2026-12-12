# Test av Nordic Biomes

`generator_test.cpp` lager verdener med den ekte generatoren og mod-motoren fra spillrepoet (uten Godot) og sjekker:
- at addonen lastes uten advarsler, og at alle seks hulene er med;
- andelen av landet per biom (tre frø): ingen av biomene er nesten borte, ingen tar for mye, og grunnspillets tundra, ørken, skog og fjelltopper er erstattet;
- at valgene virker (vidde av gir tundra tilbake, ørkenvalget av gir ørken);
- at hver hule lager noe (marmor, is, vann, mer hulrom) og ingenting når valget er av;
- at pynten står riktig (istapp og røtter under fast tak, dryppstein inntil fast stein, hulemose med luft eller pynt over);
- at trollskatten (kiste) og bjørnehiet finnes i hulene;
- at samme verden blir lik uansett rekkefølgen chunkene lages i, og hvor mye hulene koster.

Kjør fra repo-roten (bare g++, ca. 2 minutter første gang, så under ett minutt):
```
bash tools/verdenskart/bygg.sh /sti/til/terranovix /tmp/nb_test addons/nordic_biomes/tests/generator_test.cpp
/tmp/nb_test /sti/til/terranovix addons/nordic_biomes/src
```

**Merk (2026-12-12):** core main med API 1.108 har bug 203 (punkt 203 i core-oppgavelisten): huler med `biomes` blir nesten borte, og verden blir ulik etter chunk-rekkefølgen. Til rettelsen er i main, feiler hule- og rekkefølgedelene av testen mot main. Rettelsen er én linje i `native/src/core/terrain_caves.cpp` (`ModCaveNoise::begin`), beskrevet i punkt 203.
