# Test av Nordic Biomes

`generator_test.cpp` lager verdener med den ekte generatoren og mod-motoren fra spillrepoet (uten Godot) og sjekker:
- at addonen lastes uten advarsler, og at alle seks hulene er med;
- andelen av landet per biom (tre frø): ingen av biomene er nesten borte, ingen tar for mye, og grunnspillets tundra, ørken, skog og fjelltopper er erstattet;
- at vidda finnes også med årstider på (da lager generatoren ingen tundra);
- at valgene virker (vidde av gir tundra tilbake, ørkenvalget av gir ørken);
- at hver hule lager noe (marmor, is, røtter, grus, hulemose) og ingenting når valget er av;
- at pynten står riktig (istapp og røtter under fast tak, dryppstein inntil fast stein, hulemose med luft eller pynt over);
- at trollskatten (kiste) og bjørnehiet finnes i hulene;
- (0.7.0) at alle nye blokker, trær, flora, bergarter og vannplanter finnes i riktige biomer, og at valget «Vannplanter» av gir ingen;
- (0.17.0) at fjord, skjærgård, rauker og tafjell finnes, at steinbuene står der med åpning, og at svaberg og kalksteinskyst dekker sine steder;
- (0.18.0) at isbre, vulkansk land, urskog og canyon finnes (to frø) med biomene sine, at isveggen er is, at det er lava i kratrene, og at store trær og veltede stammer står i urskogen;
- at samme verden blir lik uansett rekkefølgen chunkene lages i, og hvor mye hulene koster.

Kjør fra repo-roten (bare g++, ca. 2 minutter første gang, så under ett minutt):
```
bash tools/verdenskart/bygg.sh /sti/til/terranovix /tmp/nb_test addons/nordic_biomes/tests/generator_test.cpp
/tmp/nb_test /sti/til/terranovix addons/nordic_biomes/src
```


Krever core med rettelsen av bug 203 (TerraNovix PR 368, i main fra 2026-12-12). Eldre core gir nesten ingen huler med `biomes` og ulik verden etter chunk-rekkefølgen.


## Godot-test (0.7.0)
`nb_godot_test.gd` kjører motoren med Godot: basens furu og bjørk er slått av (`disable.json`), alt lastes uten feil sammen med Nordic Building Blocks og Nordic Power, trapp/halvblokk finnes for plankene og bergartene, og eføyen er en stige.
```
cp addons/nordic_biomes/tests/nb_godot_test.gd /sti/til/terranovix/game/tools/
godot --headless --path /sti/til/terranovix/game --import
godot --headless --path /sti/til/terranovix/game --script res://tools/nb_godot_test.gd -- <mappe med addon-mapper (id som navn)> nordic_building_blocks nordic_power
```
(`bash tools/godot_oppsett.sh` i spillrepoet ordner Godot og bygget i skyen. Mappa må ha addon-mappene `nordic_biomes`, `nordic_building_blocks` og `nordic_power`, lagd av `src/` til hver.)


## Trekanter og tid for land (0.7.3, `trekant_test.cpp`)
Måler trekanter per chunk i eikeskog, granskog og basens skog (nivå 0, 1 og 2) og ms per chunk for å lage land, uten Godot. Bruker de avrundede kantene fra `edges` i `blocks.json`.
```
bash tools/verdenskart/bygg.sh /sti/til/terranovix /tmp/nb_trekant addons/nordic_biomes/tests/trekant_test.cpp
/tmp/nb_trekant /sti/til/terranovix addons/nordic_biomes/src            # trekanter
GENTID=1 /tmp/nb_trekant /sti/til/terranovix addons/nordic_biomes/src   # bare tid for land (uten argument for addon: basen alene)
TRAADER=1 /tmp/nb_trekant /sti/til/terranovix addons/nordic_biomes/src  # land med 1 og 4 tråder
STRIP=leaves|logs|trees|plants  # tar bort slike blokker før meshingen (for å se hva de koster)
```
