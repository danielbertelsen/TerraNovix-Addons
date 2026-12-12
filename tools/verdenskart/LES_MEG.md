# Verdenskart

Lager en verden med basen og addonene du gir, med den ekte generatoren fra spillrepoet (uten Godot), og skriver:
- `biomer.png`: kartet ovenfra, ett biom per farge, skygget etter høyde (elver og innsjøer blå);
- `snitt_<biom>.png`: et loddrett snitt (x-retning, 1 piksel = 1 blokk) gjennom et sted midt i hvert addon-biom. Svart er hulrom, oransje lava, blått vann, turkis is;
- `tall.txt`: andelen av landet per biom med fargen i kartet, og per addon-biom: hulrom per høydebånd og de vanligste blokkene under bakken.

```
bash tools/verdenskart/bygg.sh /sti/til/terranovix            # bygger /tmp/verdenskart (ca. 2 min første gang)
/tmp/verdenskart --spill /sti/til/terranovix --ut /tmp/kart --addon addons/nordic_biomes/src [--seed 3] \
    [--vidde 8192 --steg 8] [--snitt-topp 420] [--punkt x,z] [--valg nordic_biomes#nordic_biomes_cave_ice=0] [--uten-hooks]
python3 tools/verdenskart/verdenskart_png.py /tmp/kart     # .ppm -> .png (trenger Pillow)
```
Uten `--addon` lages grunnspillets verden. `--valg mod#valg=0` slår av et valg fra «Opprett verden». `--uten-hooks` hopper over Lua-krokene (Nordic Biomes har ingen fra 0.5.0; pynten er data).

`bygg.sh` kan også bygge en addons egen generatortest mot de samme objektfilene (tredje argument), se `addons/nordic_biomes/tests/`. Felles kode for å lage verdenen ligger i `verden.h`.
