# Nordic Villages: endringer

## 0.3.0 (krever API 1.191, core 0.79.0)
- **Hovedveier mellom landsbyene** i `base:regions`-verdener (punkt 513): `country_road` er nå en hovedvei (`"network": true`) som core legger i verdenskartet mellom torgene. Grus, 5 bred med skulder og grøft, stein under, eikedekke over vann og dype senkninger, høyst 9 % stigning. Core velger ruta, skjærer og fyller i lia og bestiller bruer og tunneler (docs/Veier.md i core).
- **Torget får en flate** (punkt 512): `site` med størrelse M, høyst 10 graving og 8 fylling, 3 over flomhøyden og 600 blokker mellom landsbyene. Husene settes rundt som før.
- I andre verdenstyper enn `base:regions` blir det ingen landevei lenger (hovedveier finnes bare der). Stiene mellom husene er som før.
- Testet i skyen (2 seeds med Nordic Biomes og Building Blocks): 63–68 landsbyer, 2–6 av dem uten vei i bratt land, 0 hull i veien over vann, 0 lekkasjer ved 15 bruer. `tests/kjor_tester.sh` OK. Ikke spilltestet med denne addonen (veiene er PC-testet med en testaddon med de samme veitallene).

## 0.2.0 (krever API 1.159, core 0.20.0)
- **Nytt hus: `nordic_villages:timber_house`**, bygd og eksportert av Daniel med strukturverktøyet (punkt 304): tømmerhus av eik med dør, to senger, kiste, vinduer og flisetak. Det står som barn av torget (1–2 stk, radius 22–38) og blir med i landsbyene i nye chunker.
- Huset har `turn_blocks` (dører, senger og takfliser følger dreiningen), `requires: ["nordic_building_blocks"]`, en `entrance`-markør og en `path`-markør. Uten Nordic Building Blocks hopper generatoren over huset (advarsel i loggen), og resten av landsbyen bygges som før. Derfor er Building Blocks bare `optional_depends`.
- Kista har fortsatt innholdet fra testeksporten (64 eikedører, 64 sand, 63 granplankeheller). Bytt det mot landsbyloot før utgivelse.
- Ny test `tests/kjor_tester.sh`: den ekte `worldgen.json` i den ekte generatoren, med og uten Building Blocks.
- Ikke spilltestet.
