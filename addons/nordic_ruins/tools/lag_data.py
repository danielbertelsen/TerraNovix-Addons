#!/usr/bin/env python3
"""Lager delene (tools/draw/ -> src/depths/drawn_*.lua), blocks.json, språkfilene og plassholderteksturene til stedene under jorden.
Kjør: python3 tools/lag_data.py (trenger pillow og lupa)"""
import json, os, random
from PIL import Image

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
STONE, WOOD = {"sound": "stone", "tool": "pickaxe"}, {"sound": "wood", "tool": "axe", "flammable": 10}
BONE, GOLD, RUST = "nordic_ruins:bone", "nordic_ruins:gold", "nordic_ruins:rust"


def boxes(*b):
    return {"shape": "boxes", "boxes": [list(x) for x in b]}


def looks(*l):
    return {"box_looks": [x and {"transparent": "none", "textures": {"all": x}} for x in l]}


# id: (nb, en, felter)
B = {
    "bones": ("Knokler", "Bones", {**STONE, "hardness": 0.3, "color": "#d8cfb6", "rotates": True, "textures": {"all": BONE}, "shape_full": "base:stone",
              **boxes([.1, 0, .2, .7, .09, .3], [.3, 0, .45, .4, .08, .95], [.55, 0, .6, .95, .09, .7], [.65, .02, .15, .75, .1, .5], [.15, 0, .7, .25, .08, .85])}),
    "skull": ("Hodeskalle", "Skull", {**STONE, "hardness": 0.3, "color": "#ded5bd", "textures": {"all": BONE}, "shape_full": "base:stone", "rotates": True, "place": "face_player",
              **boxes([.28, .1, .25, .72, .5, .7], [.33, 0, .5, .67, .14, .76], [.34, .24, .7, .44, .36, .72], [.56, .24, .7, .66, .36, .72]),
              **looks(BONE, BONE, "base:coal_block_dark", "base:coal_block_dark")}),
    "bone_block": ("Stor knokkel", "Great bone", {**STONE, "hardness": 1.2, "color": "#d6ccb2", "shape": "rounded", "edges": {"style": "round", "radius": 0.2}, "textures": {"all": BONE}}),
    "urn": ("Gravurne", "Burial urn", {**STONE, "hardness": 0.4, "color": "#8a5a3c", "shape_full": "base:clay", "textures": {"all": "base:clay"}, "tint": "#a56a45",
            **boxes([.32, 0, .32, .68, .08, .68], [.22, .08, .22, .78, .5, .78], [.3, .5, .3, .7, .62, .7], [.25, .62, .25, .75, .7, .75])}),
    "tomb": ("Steinkiste", "Stone coffin", {**STONE, "hardness": 2.0, "color": "#6c717b", "shape_full": "base:slate", "textures": {"all": "base:slate"},
             **boxes([.08, 0, 0, .92, .7, 1], [0, .7, 0, 1, .9, 1]), **looks(None, "base:stone_bricks")}),
    "rune_stone": ("Runestein", "Rune stone", {**STONE, "hardness": 2.5, "color": "#5f6670", "shape_full": "base:granite", "textures": {"all": "base:stone"}, "rotates": True, "place": "face_player",
                   "light": 5, "emissive": 1,
                   **boxes([.15, 0, .3, .85, .8, .7], [.25, .8, .34, .75, 1, .66], [.3, .2, .7, .36, .75, .72], [.36, .6, .7, .5, .66, .72], [.36, .4, .7, .46, .46, .72], [.58, .2, .7, .64, .75, .72], [.64, .5, .7, .74, .56, .72], [.52, .3, .7, .58, .36, .72]),
                   **looks(None, None, *["nordic_ruins:rune"] * 6)}),
    "fire_bowl": ("Ildfat", "Fire bowl", {**STONE, "hardness": 1.5, "color": "#4c4540", "light": 13, "emissive": 2, "shape_full": "base:stone", "textures": {"all": RUST},
                  **boxes([.42, 0, .42, .58, .45, .58], [.3, 0, .3, .7, .08, .7], [.18, .45, .18, .82, .62, .82], [.26, .62, .26, .74, .7, .74], [.36, .7, .36, .64, .95, .64]),
                  **looks(None, None, None, "nordic_ruins:embers", "nordic_ruins:embers")}),
    "fire_pit": ("Bål", "Fire pit", {**WOOD, "hardness": 1.0, "color": "#c05a1c", "light": 14, "emissive": 2, "shape_full": "base:oak_log", "textures": {"all": "base:oak_log_side"},
                 **boxes([0, 0, .1, 1, .2, .34], [0, 0, .66, 1, .2, .9], [.1, .2, 0, .34, .4, 1], [.66, .2, 0, .9, .4, 1], [.34, 0, .34, .66, .85, .66], [.05, 0, .36, .95, .14, .64]),
                 **looks(None, None, None, None, "nordic_ruins:embers", "nordic_ruins:embers")}),
    "embers": ("Glør", "Embers", {**STONE, "hardness": 0.4, "color": "#d2551a", "light": 7, "emissive": 1, "shape_full": "base:basalt", "textures": {"all": "nordic_ruins:embers"},
               **boxes([.1, 0, .2, .4, .1, .5], [.5, 0, .1, .85, .13, .4], [.3, 0, .6, .75, .1, .9])}),
    "hanging_lantern": ("Gruvelykt", "Mine lantern", {**STONE, "hardness": 0.6, "color": "#e0a552", "light": 12, "emissive": 2, "shape_full": "base:stone", "textures": {"all": RUST},
                        **boxes([.47, .7, .47, .53, 1, .53], [.32, .62, .32, .68, .7, .68], [.32, .2, .32, .68, .28, .68], [.37, .28, .37, .63, .62, .63]),
                        **looks(None, None, None, "nordic_ruins:embers")}),
    "prop": ("Gruvestokk", "Mine prop", {**WOOD, "hardness": 1.5, "color": "#6b4a2b", "shape_full": "base:oak_log", "textures": {"side": "base:oak_log_side", "top": "base:oak_log_top", "bottom": "base:oak_log_top"},
             **boxes([.28, 0, .28, .72, 1, .72])}),
    "beam": ("Gruvebjelke", "Mine beam", {**WOOD, "hardness": 1.5, "color": "#8a6238", "shape_full": "base:oak_planks", "rotates": True, "textures": {"all": "base:planks_warm"},
             **boxes([0, .5, .22, 1, 1, .78])}),
    "old_rails": ("Gamle skinner", "Old rails", {"sound": "stone", "tool": "pickaxe", "hardness": 0.6, "color": "#7a5236", "shape_full": "base:oak_planks", "rotates": True, "textures": {"all": RUST},
                  **boxes([.18, .06, 0, .26, .14, 1], [.74, .06, 0, .82, .14, 1], [.05, 0, .15, .95, .06, .32], [.05, 0, .65, .95, .06, .82]), **looks(None, None, "base:planks_dark", "base:planks_dark")}),
    "old_cart": ("Gammel gruvevogn", "Old mine cart", {**STONE, "hardness": 1.5, "color": "#6e5a4a", "shape_full": "base:stone", "rotates": True, "textures": {"all": RUST},
                 **boxes([.12, .25, .02, .88, .35, .98], [.05, .35, 0, .15, .9, 1], [.85, .35, 0, .95, .9, 1], [.15, .35, 0, .85, .9, .1], [.15, .35, .9, .85, .9, 1],
                         [.15, .35, .1, .85, .7, .9], [.16, 0, .12, .28, .3, .36], [.72, 0, .12, .84, .3, .36], [.16, 0, .64, .28, .3, .88], [.72, 0, .64, .84, .3, .88]),
                 **looks(None, None, None, None, None, "base:gravel", None, None, None, None)}),
    "rubble": ("Steinrøys", "Rubble", {**STONE, "hardness": 0.8, "color": "#7f7f7c", "shape_full": "base:stone", "textures": {"all": "base:stone"},
               **boxes([.05, 0, .1, .55, .35, .6], [.5, 0, .35, .95, .28, .9], [.15, 0, .55, .5, .22, .95], [.55, 0, .05, .85, .2, .4], [.3, .3, .25, .6, .5, .55])}),
    "gold_heap": ("Gullhaug", "Heap of gold", {**STONE, "hardness": 0.5, "color": "#e3b23c", "drops": "base:gold_ingot", "shape_full": "base:gold_ore", "textures": {"all": GOLD},
                  **boxes([.05, 0, .1, .95, .14, .9], [.15, .14, .2, .8, .28, .8], [.3, .28, .3, .65, .4, .65])}),
    "cobweb": ("Spindelvev", "Cobweb", {"sound": "wood", "hardness": 0.3, "drops": [], "color": "#dcdcdc", "shape": "cross", "sway": 0, "transparent": "cutout", "textures": {"all": "nordic_ruins:cobweb"}}),
    "old_net": ("Gammelt garn", "Old net", {"sound": "wood", "hardness": 0.3, "drops": [], "color": "#8a7a5a", "shape": "cross", "sway": 0, "transparent": "cutout", "firm": True, "textures": {"all": "nordic_ruins:old_net"}}),
    "fur_bed": ("Skinnfell", "Fur bed", {"sound": "wood", "hardness": 0.4, "color": "#7a5b3e", "shape_full": "base:dirt", "textures": {"all": "nordic_ruins:fur"}, **boxes([0, 0, 0, 1, .25, 1])}),
    "hanging_meat": ("Hengende kjøtt", "Hanging meat", {"sound": "wood", "hardness": 0.4, "drops": "base:raw_meat", "color": "#9b4338", "shape_full": "base:clay", "textures": {"all": "base:clay"}, "tint": "#a3483c",
                     **boxes([.47, .7, .47, .53, 1, .53], [.3, .1, .36, .7, .72, .64], [.38, 0, .42, .62, .1, .58]), **looks(RUST, None, None)}),
    "bars": ("Gammelt gitter", "Old bars", {**STONE, "hardness": 2.5, "color": "#5f5349", "shape_full": "base:stone", "rotates": True, "textures": {"all": RUST},
             **boxes(*[[.1 + .25 * i, 0, .45, .18 + .25 * i, 1, .55] for i in range(4)], [0, .45, .46, 1, .55, .54])}),
    "cauldron": ("Gryte", "Cauldron", {**STONE, "hardness": 1.5, "color": "#45403c", "shape_full": "base:stone", "textures": {"all": RUST}, "tint": "#6d6a68",
                 **boxes([.15, .1, .15, .85, .2, .85], [.08, .2, .08, .2, .75, .92], [.8, .2, .08, .92, .75, .92], [.2, .2, .08, .8, .75, .2], [.2, .2, .8, .8, .75, .92], [.2, 0, .2, .3, .1, .3], [.7, 0, .2, .8, .1, .3], [.45, 0, .7, .55, .1, .8], [.2, .2, .2, .8, .55, .8]),
                 **looks(*[None] * 8, "base:mud")}),
}


def texture(name, base, spread, extra=None):
    rnd = random.Random(name)
    im = Image.new("RGBA", (32, 32))
    for y in range(32):
        for x in range(32):
            k = rnd.randint(-spread, spread)
            im.putpixel((x, y), tuple(max(0, min(255, c + k)) for c in base) + (255,))
    if extra:
        extra(im, rnd)
    os.makedirs(os.path.join(SRC, "textures", "nordic_ruins"), exist_ok=True)
    p = os.path.join(SRC, "textures", "nordic_ruins", name + ".png")
    if not os.path.exists(p): im.save(p)  # ferdige teksturer skrives ikke over


def cracks(color, n):
    def f(im, rnd):
        for _ in range(n):
            x, y = rnd.randrange(32), rnd.randrange(32)
            for _ in range(9):
                im.putpixel((x % 32, y % 32), color)
                x, y = x + rnd.choice((0, 1, 1)), y + rnd.choice((-1, 0, 1))
    return f


def coins(im, rnd):
    for _ in range(60):
        x, y = rnd.randrange(32), rnd.randrange(32)
        for i, c in ((0, (255, 226, 120, 255)), (1, (246, 200, 82, 255)), (2, (150, 100, 24, 255))):
            im.putpixel(((x + i) % 32, y), c)


def web(im, rnd):
    import math
    for y in range(32):
        for x in range(32):
            dx, dy = x - 1, y - 1
            r, a = math.hypot(dx, dy), math.degrees(math.atan2(dy, dx))
            on = r < 30 and (min(abs(a - k) for k in (0, 18, 36, 54, 72, 90)) * r < 42 or min(abs(r - k * (1 - .05 * math.sin(math.radians(a * 10)))) for k in (8, 14, 20, 26)) < .55)
            im.putpixel((x, y), (225, 225, 230, 255) if on else (0, 0, 0, 0))


TWICE = {"grave": ["niches_short", "niches_long", "way", "ribs", "bend", "crypt"], "mine": ["drift", "drift_long", "drift_bare", "crawl", "bend", "stope"],
         "troll": ["tunnel", "tunnel_long", "bend", "climb", "den", "shut1"]}


def net(im, rnd):
    for y in range(32):
        for x in range(32):
            knot = (x + y) % 8 < 1 or (x - y) % 8 < 1
            hole = rnd.random() < 0.04
            im.putpixel((x, y), (138, 122, 90, 255) if knot and not hole else (0, 0, 0, 0))
    for x in range(32):  # flottørlina øverst
        im.putpixel((x, 0), (90, 70, 45, 255))
        im.putpixel((x, 1), (90, 70, 45, 255))
    for x in (6, 22):
        for dx in range(4):
            for dy in range(4):
                im.putpixel((x + dx, 1 + dy), (170, 120, 70, 255))


def draw():
    from lupa.lua54 import LuaRuntime
    here = os.path.dirname(os.path.abspath(__file__)).replace(os.sep, "/")
    for kind in TWICE:
        lua = LuaRuntime()
        lua.execute(f'package.path = "{here}/draw/?.lua"')
        parts, grid = lua.eval(f'(require("{kind}"))'), lua.eval('(require("grid"))')
        out = []
        for name in sorted(parts):
            for take in range(2 if name in TWICE[kind] else 1):
                grid.take = take
                part = parts[name]()
                out.append(f'D.{name}{"_b" if take else ""} = {part.text(part)}')
        with open(os.path.join(SRC, "depths", f"drawn_{kind}.lua"), "w", encoding="utf-8") as f:
            f.write("-- Made by tools/lag_data.py from tools/draw/, do not edit. Each part: its doors, then its layers from below.\nlocal D = {}\n" + "\n".join(out) + "\nreturn D\n")


def main():
    draw()
    out = []
    for name, (_, _, f) in B.items():
        f = {k: v for k, v in f.items()}
        if f.get("box_looks"):  # mørke øyehuler
            for l in f["box_looks"]:
                if l and l["textures"]["all"] == "base:coal_block_dark":
                    l["textures"]["all"] = "base:basalt"
        out.append({"id": "nordic_ruins:" + name, "category": "nordic_ruins:depths", **f})
    with open(os.path.join(SRC, "blocks.json"), "w", encoding="utf-8") as f:
        f.write('{ "format": 1, "blocks": [\n  ' + ",\n  ".join(json.dumps(b, ensure_ascii=False) for b in out) + "\n] }\n")
    for i, lang in enumerate(("nb", "en")):
        s = {"itemcat.nordic_ruins.depths": ("Under bakken", "Under the ground")[i]}
        s.update({"block.nordic_ruins." + n: v[i] for n, v in B.items()})
        with open(os.path.join(SRC, "lang", lang + ".json"), "w", encoding="utf-8") as f:
            json.dump({"format": 1, "locale": lang, "strings": s}, f, ensure_ascii=False, indent=2)
            f.write("\n")
    texture("bone", (216, 207, 182), 9, cracks((165, 150, 120, 255), 9))
    texture("gold", (214, 160, 48), 14, coins)
    texture("rust", (112, 82, 62), 16, cracks((70, 52, 42, 255), 10))
    texture("fur", (118, 88, 60), 20, cracks((84, 60, 40, 255), 30))
    texture("rune", (120, 205, 225), 12)
    texture("embers", (226, 108, 30), 26, cracks((255, 214, 96, 255), 14))
    texture("cobweb", (0, 0, 0), 0, web)
    texture("old_net", (0, 0, 0), 0, net)


main()
