# Benchmark (punkt 620 og 621)

Faste testverdener som bygges av skript og måles likt hver gang. Målet er tydelige angrepspunkter for optimalisering.

```
python tools/benchmark/bench.py bygg by     --core C:\TerraNovix    # en gang (verdenen lagres i tools/benchmark/ut/)
python tools/benchmark/bench.py kjor by     --core C:\TerraNovix    # så mange ganger du vil
python tools/benchmark/bench.py bygg levendeby --core C:\TerraNovix    # byen som lever, i en generert verden
python tools/benchmark/bench.py bygg spill  --core C:\TerraNovix    # vanlig spill: liten base
python tools/benchmark/bench.py bygg server --core C:\TerraNovix
python tools/benchmark/bench.py kjor server --core C:\TerraNovix --landsbyer 6
python tools/benchmark/bench.py bygg sp     --core C:\TerraNovix    # fast benchmark, enspiller
python tools/benchmark/bench.py bygg mp     --core C:\TerraNovix    # fast benchmark, flerspiller
```

Krever Godot 4.5, bygd og importert spill (`start.bat bygg` i TerraNovix) og Python 3. Alt går i en egen brukermappe, og addons i Dokumenter holdes utenfor (krever core med `TNX_ADDON_DOCS`).
Bygg verdenen på nytt når core eller addonene har endret seg mye; skal to core-versjoner sammenlignes, bruk samme zip.

| Scene | Hva | Valg |
|---|---|---|
| `by` | En koloni med 100 innbyggere på flat mark: 10 arbeidsbygg, boliger rundt, vakter, bønder, bud, gruvearbeidere | `--innbyggere` (bygg) |
| `levendeby` | Samme by i en generert verden (seed 5, slette med trær): innbyggerne spredt i gatene, fire hus bygges samtidig (ferdige etter ca. to minutter, så slutten av målingen er uten bygging), noen er sultne og går til kistene, og nye blir sultne hele veien | `--innbyggere` (bygg) |
| `alt` | Alle addons samtidig med mye last (punkt 771): `levendeby` med `--innbyggere 200`, og rundt den 4 tog, 4 båter, strømnett med 360 forbrukere, 4 vannhjul, 8 PLS-er og 40 dyr. Måles med `deler.py` | `--innbyggere` (bygg) |
| `spill` | Vanlig spill i samme verden: tre hus, vannhjul, et lite strømnett, 2 PLS-er, ett tog, én motorbåt og 30–35 dyr | |
| `server` | Naturlig verden (seed 3), dedikert server, en spiller i hver av landsbyene (én tegner og måler, resten er uten tegning) | `--landsbyer` (kjør) |
| `sp` | Byen med 60 innbyggere, 3 tog mellom stasjoner, strømnett med 160 forbrukere, 2 vannhjul, 4 PLS-er | |
| `mp` | Seed 3 med dedikert server: et industriområde over spawn (8 tog, 4 båter, nett med 900 forbrukere, 4 vannhjul, 12 PLS-er) der målingen står, og en bot i hver av landsbyene | `--landsbyer` |

Hver kjøring venter til lasting er ferdig (60 s til), snur seg i ett minutt og flyr en sirkel i ett minutt. `ut/<scene>-<tid>.json` har:
FPS, 1 % lav, p99, verste bilde, core/GDScript/Lua per bilde (klient og server), hakkloggen, `/simstats` fra serveren og
feil fra loggene. `--headless` måler uten tegning (skyen), `--sek 15` er en rask prøve.

## Hva bildetiden går til (`deler.py`)

`bench.py` sier hvor rask scenen er, `deler.py` sier hvorfor. Den kjører `alt` i deler (navnene: `--vis`), hver til sin mappe med `resultat.json`, bilder og logger:

- **A** hver effekt av for seg fra faste kameraer, også det som ikke har en innstilling (A1 byen og skog, A2 innsjø, A3 land og synsvidde, A4 nivået Lav på det svake skjermkortet). Runde to tar bare det som skilte seg mer enn 2 % fra grunnoppsettet
- **B** tid per tegnepass på skjermkortet og i tegningen på CPU-en (`pass_gpu_ms`, `pass_cpu_ms`)
- **C** stå i byen og fly ut av den: én linje per bilde i en CSV (hovedtråden delt i core, GDScript og Lua, tegning, nye skjermkortprogrammer). `_skript` har tid per skript og er litt tregere. C4 er flyturen der punkt 758 hakket
- **D** hver figur vist for første og andre gang, og store eksplosjoner. D3 er det samme med tid per skript, og pakker fra serveren som tok over 3 ms, står i loggen (`PAKKE`)
- **E** resten av grafikkmenyen, ett valg av gangen, for å se hvilke innstillinger som er verdt en plass der (E1 og E2 på RTX i 4K, E3 nivået Lav på det svake skjermkortet)
- **F** hva blokkshaderen og dybdepasset koster, bit for bit (F1 på RTX i 4K, F2 nivået Lav på det svake skjermkortet)
- **G** hvorfor skogen er dyrest: løv uten hull, og halv oppløsning (G1 på RTX i 4K, G2 nivået Lav på det svake skjermkortet)
- **H** oppskalering (`upscaling`): enkel, FSR 1 og FSR 2 ved lavere oppløsning i 3D, med et bilde midt i en bevegelse (`_bevegelse.png`) per variant (H1 byen og skog i 4K, H2 innsjø i 4K, H3 1080p, H4 det svake skjermkortet)
- **I** små forsøk på RTX i 4K, fem runder om hverandre med tid per tegnepass: enklere glødfilter og hele blokker før løv (I1 byen og skog, I2 innsjø, I3 gløden om natta), høyere terskel for kantutjevning (I4, to ganger hver, for terskelen leses ved start)

```
python tools/benchmark/bench.py bygg alt --innbyggere 200 --core C:\TerraNovix
python tools/benchmark/deler.py --core C:\TerraNovix --ut C:\maalt --bare A1 B1
```

`by` er den gamle scenen på flat mark og er uendret, så tallene under kan sammenlignes. `levendeby` har sine egne tall og kan
ikke sammenlignes med `by`: terrenget er et annet, folk er spredt og det bygges. Colonies samler alle ved rådhuset, så
benchmarken endrer to linjer i **kopien** av addonen den kjører (`edits` i `scener.py`), og stopper hvis linjene er borte.

Strømkilden i nettene er `bench_hook:source` (uten brensel), så det er nettet som måles. Vannhjulene produserer strøm på
ordentlig. `kjøretøy: N, M flyttet seg` viser at togene og båtene går under målingen; står de, er tallene ikke gyldige.

Alle på samme maskin: i `server` og `mp` deler botene CPU-en med serveren, så sammenlign bare kjøringer med samme `--landsbyer`.
Landsbyfolk er begrenset til 56 figurer i verden, så flere enn tre fulle landsbyer gir ikke flere figurer.

## PC-tall (26-12-2026)
Ryzen 5 7600, RTX 5060. by100: core `d94231d` (PR 711), benchmark `e0ece5f`. Resten: core `38db4a0c`, benchmark `1be82c5`.
FPS er snu / sirkel. Server og simulering er fra `/simstats` (D6 = ms per serverbilde, snitt og verste; mål 2,5).

| Scene | FPS | 1 % lav | Verste bilde ms | Server D6 ms (verst) | Sim ms/s | Mest i sim |
|---|---|---|---|---|---|---|
| by, 100 innb. | 470 / 501 | 261 / 252 | 9 / 8 | 1,33 (8,0) | 2,31 | entities 2,00 |
| by, 200 innb. | 359 / 384 | 160 / 150 | 11 / 14 | 2,10 (14,1) | 4,03 | entities 3,72 |
| by, 200 (2. kjøring) | 355 / 382 | 150 / 150 | 14 / 12 | 2,13 (15,4) | 4,01 | entities 3,68 |
| server, 3 spillere | 501 / 494 | 341 / 321 | 8 / 7 | 1,20 (14,0) | 0,70 | entities 0,35 |
| server, 6 spillere | 481 / 452 | 324 / 279 | 8 / 9 | 1,93 (19,3) | 0,87 | entities 0,49 |
| sp | 517 / 588 | 307 / 340 | 7 / 35 | 1,37 (8,2) | 7,37 | plc 4,11 |
| mp, 4 spillere | 442 / 411 | 293 / 253 | 19 / 21 | 3,18 (22,7) | 33,61 | tick 15,6, plc 11,3, grid 5,5 |

Kjøretøyene flyttet seg (sp 9 av 9, mp 28 av 28). Ingen feil i loggene. nordic_boats gikk over 5 ms per tick én gang mens serveren lastet mp-verdenen, ikke under målingen.

PC-tallene for «by» er med Nordic Colonies 0.7.0. Fra 0.8.0 er husene rom med varme, så «by» må bygges på nytt og måles på nytt før den sammenlignes.
I skyen (uten skjerm, core `d94231d`, Colonies 0.8.0, 100 innbyggere, 20 sek): bygger og går uten feil, 17 rom, D6 2,31 ms (verste 11,4), sim 2,73 ms/s.
