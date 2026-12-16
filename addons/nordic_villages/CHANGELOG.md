# Nordic Villages: endringer

## 0.2.0 (krever API 1.159, core 0.20.0)
- **Nytt hus: `nordic_villages:timber_house`**, bygd og eksportert av Daniel med strukturverktøyet (punkt 304): tømmerhus av eik med dør, to senger, kiste, vinduer og flisetak. Det står som barn av torget (1–2 stk, radius 22–38) og blir med i landsbyene i nye chunker.
- Huset har `turn_blocks` (dører, senger og takfliser følger dreiningen), `requires: ["nordic_building_blocks"]`, en `entrance`-markør og en `path`-markør. Uten Nordic Building Blocks hopper generatoren over huset (advarsel i loggen), og resten av landsbyen bygges som før. Derfor er Building Blocks bare `optional_depends`.
- Kista har fortsatt innholdet fra testeksporten (64 eikedører, 64 sand, 63 granplankeheller). Bytt det mot landsbyloot før utgivelse.
- Ny test `tests/kjor_tester.sh`: den ekte `worldgen.json` i den ekte generatoren, med og uten Building Blocks.
- Ikke spilltestet.
