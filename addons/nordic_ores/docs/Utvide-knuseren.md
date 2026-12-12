# Utvide knuseren fra en annen addon

Knuseren (`nordic_ores:crusher`) har ingen fast malmliste. Bufferne er to merkelapper (core API 1.98):

- `#nordic_ores:crushable`: alt knuseren tar imot (inngang, felles plass 32).
- `#nordic_ores:crushed_materials`: alt knuseren gir fra seg (utgang, felles plass 64).

Hvert medlem blir en egen buffer, også medlemmer som en annen addon legger til senere. Luker, vinduet og nett følger med av seg selv.

## Slik legger du til en malm

`mod.json` i din addon må ha `"depends": ["nordic_ores"]` og `"api": "1.101"` eller nyere. Så, i `main.lua`:

```lua
tnx.add_to_tag("nordic_ores:crushable", { "mymod:raw_bismuth" })
tnx.add_to_tag("nordic_ores:crushed_materials", { "mymod:crushed_bismuth" })
tnx.register_machine_recipe({ id = "mymod:crush_bismuth", machine = "nordic_ores:crusher", time = 4,
    inputs = { ["mymod:raw_bismuth"] = 1 }, outputs = { ["mymod:crushed_bismuth"] = 2 } })
```

Merkelappene må få medlemmene **før** oppskriften registreres (ellers finnes ikke bufferen). Du kan også legge dem i `tags.json` i addonen din.

## Grenser

- Maskinen har høyst 64 buffere i alt. Nordic Ores bruker 32 (16 inn, 16 ut), så det er plass til 16 nye malmer med hver sin knuste vare.
- Bufferne er sortert på id. Kommer en ny malm inn i en verden med knusere som allerede har ting i seg, kan innholdet havne i feil buffer: tøm knuserne før du legger til eller fjerner en addon som utvider den.
- Oppskriften må gi en vare som står i `#nordic_ores:crushed_materials`, og ta en som står i `#nordic_ores:crushable`.

Sjekket med den ekte mod-motoren (en testaddon som la til `raw_bismuth`, og en som prøvde å gi en vare utenfor merkelappen og ble avvist).
