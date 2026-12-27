# Videoene av TerraNovix

Lager teaseren (stående, 1080 x 1920, ca. 30 s) og den lange videoen (liggende, 1920 x 1080, ca. 2:20) uten håndarbeid. Skriptet bygger verdenene, kjører kameraet, legger på tekst, piler og logoer, og klipper. Lyden er spillets egen; musikk legges på etterpå.

Manus: https://claude.ai/artifact/BNSauPxmMTE4woCx8CHoZ2

## Kjøre på PC-en

Krever ferdig bygd `game/bin` i TerraNovix-mappa, og promoverdenen. Kjernen må ha rettelsen «Kjøretøyene følger bildene når spillet filmes» (`endringer/2026-12-26-film-kjoretoy.md`), ellers går toget og båten for fort i filmen, og varene på båndene blinker.

```
python tools/video/video.py bygg   --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
python tools/video/video.py bilder teaser --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
python tools/video/video.py bilder lang   --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
python tools/video/video.py fps    --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
python tools/video/video.py film teaser --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
python tools/video/video.py film lang   --core C:\TerraNovix --promo C:\TerraNovix_Home\promobilde
```

- `bygg` lager verdenene `promo`, `natur` og `verksted` i `ut/hjem_*` (`--worlds navn` for bare én). Trengs før `bilder` og `fps`; `film` gjør det selv.
- `bilder` tar ett bilde midt i hvert opptak. Se over dem før filmingen.
- `fps` måler bildefrekvensen i et vanlig spill med samme innstillinger. Tallet står på sluttbildet i den lange videoen. Mål alene, uten andre tester på PC-en.
- Snø som ligger på sporet stopper toget, så `film` rydder sporet først. Opptakene tas i biter på ca. 20 sekunder, for Godots avi-filer tåler ikke mer enn 4 GB.
- `film` gir `ut/teaser.mp4` og `ut/lang.mp4`. Filmen er 60 bilder i sekundet uansett hvor fort maskinen tegner. Opptakene går over i hverandre på et halvt sekund (`FADE` i `filmscener.py`).
- Hvert opptak blir liggende som `ut/lang/navn.mp4`. Med `--only navn navn` filmes bare de, og hele filmen klippes på nytt med dem i. `klipp` klipper på nytt uten å filme.
- `--fra gammel.mp4` sammen med `--only` henter resten av opptakene ut av en film som er klippet uten overganger. Ta en kopi av filmen først, `film` skriver over `ut/lang.mp4`.
- `--godot` sier hvor Godot er, hvis den ikke finnes av seg selv. ffmpeg hentes med pip hvis den mangler.
- Mens den kjører ligger det en `game/override.cfg` i TerraNovix-mappa (bildestørrelsen). Den tas vekk etterpå.

Prøve i skyen, med lite bilde og lett grafikk: legg til `--scale 0.4 --lett`.

## Filene

| Fil | Hva |
|---|---|
| `filmscener.py` | Opptakene i begge videoene: kamera, tekst, årstid og klokke. **Tekst og rekkefølge endres her.** |
| `verksted.py`, `dybder.py` | Verdenen med ett tun per addon, og trollhallen |
| `bygg_film.gd` | Stegene som bygger (utvider `../benchmark/bygg.gd`) |
| `film.gd`, `overlay.gd` | Kameraet, og det som ligger oppå bildet |
| `film_hook/` | Hjelpeaddon: finner landsbyer, legger skinner, rydder jernbanen, setter folk på torget |

Verdenene i `ut/hjem_*` blir endret mens det filmes: dyr settes ut, kistene ved båndene fylles, og snø og bål blir liggende. Derfor bygger `film` verdenene opptakene bruker, på nytt først (med `--only` bare de som trengs). `--behold` hopper over det, for prøver.
