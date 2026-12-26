# Benchmark (punkt 620 og 621)

Faste testverdener som bygges av skript og måles likt hver gang. Målet er tydelige angrepspunkter for optimalisering.

```
python tools/benchmark/bench.py bygg by     --core C:\TerraNovix    # en gang (verdenen lagres i tools/benchmark/ut/)
python tools/benchmark/bench.py kjor by     --core C:\TerraNovix    # så mange ganger du vil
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
| `server` | Naturlig verden (seed 3), dedikert server, en spiller i hver av landsbyene (én tegner og måler, resten er uten tegning) | `--landsbyer` (kjør) |
| `sp` | Byen med 60 innbyggere, 3 tog mellom stasjoner, strømnett med 160 forbrukere, 2 vannhjul, 4 PLS-er | |
| `mp` | Seed 3 med dedikert server: et industriområde over spawn (8 tog, 4 båter, nett med 900 forbrukere, 4 vannhjul, 12 PLS-er) der målingen står, og en bot i hver av landsbyene | `--landsbyer` |

Hver kjøring venter til lasting er ferdig (60 s til), snur seg i ett minutt og flyr en sirkel i ett minutt. `ut/<scene>-<tid>.json` har:
FPS, 1 % lav, p99, verste bilde, core/GDScript/Lua per bilde (klient og server), hakkloggen, `/simstats` fra serveren og
feil fra loggene. `--headless` måler uten tegning (skyen), `--sek 15` er en rask prøve.

Strømkilden i nettene er `bench_hook:source` (uten brensel), så det er nettet som måles. Vannhjulene produserer strøm på
ordentlig. `kjøretøy: N, M flyttet seg` viser at togene og båtene går under målingen; står de, er tallene ikke gyldige.

Alle på samme maskin: i `server` og `mp` deler botene CPU-en med serveren, så sammenlign bare kjøringer med samme `--landsbyer`.
Landsbyfolk er begrenset til 56 figurer i verden, så flere enn tre fulle landsbyer gir ikke flere figurer.
