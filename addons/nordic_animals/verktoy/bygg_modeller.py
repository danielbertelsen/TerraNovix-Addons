"""Lager alle modellene i src/models/. Bruk: python3 verktoy/bygg_modeller.py [mappe]"""
import pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent / "nordic_enemies/tools"))  # figurene lages med samme verktøy som fiendene
import fugler
import pattedyr
import sjodyr
from sculpt import Model

NAMES = {pattedyr: ["fox", "hare", "winter_hare", "red_deer", "goat", "cat", "dog", "squirrel", "reindeer", "wolf", "polar_bear", "sleeping_bear", "moose"],
         fugler: ["ptarmigan", "magpie", "bullfinch", "common_gull"], sjodyr: ["cod", "herring", "salmon", "squid", "humpback"]}

if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else HERE.parent / "src/models"
    textures = out.parent / "textures/nordic_animals/mobs"
    textures.mkdir(parents=True, exist_ok=True)
    for module, names in NAMES.items():
        for name in names:
            m = Model(name)
            getattr(module, name)(m)
            print(name, m.save(out / (name + ".glb")), "trekanter")
            if hasattr(m, "gear"):  # salen: modellen har den gjennomsiktig, spillet bytter inn dette bildet (riding.lua)
                m.gear.save(textures / ("saddle_" + name + ".png"), optimize=True)
