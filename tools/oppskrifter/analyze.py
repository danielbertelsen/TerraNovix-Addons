#!/usr/bin/env python3
"""Reads the game's own dump (dump.sh) and works out what everything costs, what cannot be got, loops that give more than they
take, things nothing uses, and prices that stand out.   python3 analyze.py <terranovix-checkout> <log> <out folder>"""
import collections, json, os, re, statistics, sys
import grid
from pathlib import Path

HERE = Path(__file__).resolve().parent
ADDONS = HERE.parents[1] / "addons"
CORE, LOG, OUT = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
KNOWN = json.loads((HERE / "sources.json").read_text(encoding="utf-8"))  # what only scripts give, checked by hand
FREE = {"tnx:water", "tnx:steam"}   # water is free, steam only carries heat
WEIGHT = {0: 1.0, 1: 1.5, 2: 2.0, 3: 3.0, 4: 6.0}   # raw unit by the pickaxe it takes
BARS = 9   # 1 m3 of molten metal is 9 bars (nordic_ores/src/metals.lua)

D = collections.defaultdict(list)
for line in LOG.open(encoding="utf-8", errors="replace"):
    m = re.match(r"\[mod nx_dump\] (\{.*\})\s*$", line)
    if m:
        o = json.loads(m.group(1))
        if o["nxd"] != "count":
            D[o["nxd"]] += o["v"] or []
assert D["item"] and D["recipe"], "empty dump"

items = {i["id"]: i for i in D["item"] if not i["disabled"]}
blocks = {b["id"]: b for b in D["block"]}

# ---- data files: what the world makes, what is hidden, what scripts mention
world_text, lua_text, hidden, provided = "", {}, set(), set()
ONLY = os.environ.get("ONLY", "").split()   # as for dump.sh
for src in [CORE / "game/mods/base"] + sorted(s for s in ADDONS.glob("*/src") if not ONLY or s.parent.name in ONLY):
    for f in src.rglob("*"):
        if f.suffix == ".json" and re.search(r"worldgen|terrain|biomes|structure", str(f.relative_to(src))):
            world_text += f.read_text(encoding="utf-8")
        if f.suffix == ".lua":
            lua_text[f.relative_to(src.parents[1] if src.name == "src" else src.parent).as_posix()] = f.read_text(encoding="utf-8")
        if f.name == "stations.json":
            d = json.loads(f.read_text(encoding="utf-8"))
            for e in d.get("stations", []) + d.get("modules", []):
                provided |= set(e.get("provides", []))
        if f.name == "blocks.json":
            for b in json.loads(f.read_text(encoding="utf-8")).get("blocks", []):
                if b.get("inventory") == "none":
                    hidden.add(b["id"])
natural = {b for b, v in blocks.items() if v.get("category") == "natural" or f'"{b}"' in world_text}

# ---- recipes: {id, out: {thing: n}, in: [(choices, n)], station: block or None, time}
recipes = []
no_process = []   # recipes that ask for a process (needs) no station or module gives
def rec(rid, out, inp, station=None, kind=""):
    recipes.append({"id": rid, "out": out, "in": inp, "station": station, "kind": kind})

for r in D["recipe"]:
    if set(r.get("needs") or []) - provided:
        no_process.append({"id": r["id"], "needs": sorted(set(r["needs"]) - provided)})
        continue
    station = r.get("station_block")
    if r["type"] == "smelting":
        station = "base:furnace"
    elif not station and r.get("station", "hand") not in ("hand", "furnace"):
        station = r["station"]
    inp = []
    for g in r["ingredients"]:
        choices = g.get("items") or [g["item"]]
        inp.append((choices, g.get("count", 1)))
    rec(r["id"], {r["result"]["item"]: r["result"]["count"]}, inp, station, "craft")

tags = collections.defaultdict(list)
for t in (D["item"], D["block"]):
    for i in t:
        for tag in i.get("tags", []):
            tags["#" + tag].append(i["id"])
machine_block = {m["id"]: m["block"] for m in D["machine"]}
for r in D["machine_recipe"]:
    chance = r.get("chance") or {}
    out = {k: v * chance.get(k, 1) for k, v in (r["outputs"] or {}).items()}
    inp = [(sorted(set(tags[k])) if k.startswith("#") else [k], v) for k, v in (r["inputs"] or {}).items()]
    if out:
        rec(r["id"], out, inp, machine_block.get(r["machine"]), "machine")
for s in D["script_recipe"]:
    d = s["data"]
    # a casting mould is put in the basin and taken out again: it is not spent
    inp = [(x.get("items") or [x["item"]], x.get("count", 1)) for x in d["inputs"] if x.get("item") and not x["item"].endswith("_mould")]
    rec(s["id"], {x["item"]: x.get("count", 1) * x.get("chance", 1) for x in d["outputs"]}, inp, d.get("station"), "script")
ingot = {}
for m in re.findall(r'\{ "([a-z_]+)", \d+, \d+, "#\w+"(?:, (?:"([\w:]+)"|(false)))? \}', lua_text.get("nordic_ores/src/metals.lua", "")):
    ingot[m[0]] = m[1] or ("nordic_smithing:%s_ingot" % m[0] if m[2] else "nordic_ores:%s_ingot" % m[0])
if (ADDONS / "nordic_machines").is_dir() and (not ONLY or "nordic_machines" in ONLY):
    ingot["steel"] = "nordic_machines:steel_ingot"   # as casting.lua: one steel bar
for metal, bar in ingot.items():
    rec("metal_cast_" + metal, {bar: BARS}, [(["metal:" + metal], 1)], "nordic_ores:metal_faucet", "script")
for r in KNOWN["recipes"]:
    rec(r["id"], r["out"], [([k], v) for k, v in r["in"].items()], r.get("station"), "script")

made = collections.defaultdict(list)
for r in recipes:
    for o in r["out"]:
        made[o].append(r)

# ---- raw sources: thing -> (weight, level, how)
raw = {}
def source(thing, level, how, weight=None):
    level = max(level, 0)
    w = WEIGHT[min(level, 4)] if weight is None else weight
    if thing not in raw or (level, w) < (raw[thing][1], raw[thing][0]):
        raw[thing] = (w, level, how)

for b, v in blocks.items():
    craftable = b in made
    for key in ("drops", "harvest"):
        for d in v.get(key) or []:
            # something made in a recipe is not "raw" just because a placed block or one of its states gives it back
            if d["item"] != b and (b in natural or key == "harvest" or not craftable and d["item"] not in made):
                source(d["item"], v.get("tier", 0), "blokk " + b)
    if b in natural and not craftable and (v.get("drops") is None or any(d["item"] == b for d in v["drops"])):
        source(b, v.get("tier", 0), "i verdenen")
for m in D["mob"]:
    if not m["disabled"]:
        for d in m["drops"]:   # an enemy that now and then drops a bar is not the way to get bars
            if d["item"] not in made and d["item"] not in raw:
                source(d["item"], 0, "dyr " + m["id"], 2.0)
for s in KNOWN["sources"]:
    for t in s["things"]:
        source(t, s.get("level", 0), s["how"], s.get("weight"))
loot = set()
def walk(pool):
    for e in pool["entries"]:
        if e.get("item"):
            loot.add(e["item"])
for t in D["loot"]:
    for p in t["pools"]:
        walk(p)

# ---- cost and level: the cheapest way, repeated until nothing changes
cost = {t: w for t, (w, l, h) in raw.items()}
bag = {t: {t: 1.0} for t in raw}
level = {t: l for t, (w, l, h) in raw.items()}
for t in FREE:
    cost[t], bag[t], level[t] = 0.0, {}, 0

def price(r):
    total, mats, lvl = 0.0, collections.Counter(), 0
    if not r["in"]:   # made from nothing (drill, beehive): one raw unit of itself
        total, mats = 1.0, collections.Counter(r["out"])
    for choices, n in r["in"]:
        have = [c for c in choices if c in cost]
        if not have:
            return None
        c = min(have, key=lambda x: (level[x], cost[x], x))
        total += cost[c] * n
        lvl = max(lvl, level[c])
        for k, v in bag[c].items():
            mats[k] += v * n
    if r["station"]:
        if r["station"] not in level:
            return None
        lvl = max(lvl, level[r["station"]])
    return total, mats, lvl

best = {}
for _ in range(60):
    changed = False
    for r in recipes:
        p = price(r)
        if p is None:
            continue
        for o, n in r["out"].items():
            if n <= 0 or (o in raw and raw[o][2] != "bare loot"):
                continue
            new = (p[2], p[0] / n)
            old = (level.get(o, 99), cost.get(o, 1e18))
            if new[0] < old[0] or (new[0] == old[0] and new[1] < old[1] - 1e-9):
                level[o], cost[o] = new
                bag[o] = {k: v / n for k, v in p[1].items()}
                best[o] = r
                changed = True
    if not changed:
        break

# ---- what cannot be got
def state_of_other(t):
    """Turned stairs, flowing fluid, filled cans, oxidised or stripped blocks: states, not things to make."""
    drops = blocks.get(t, {}).get("drops")
    ns, name = t.split(":")
    if t.endswith("_egg") and t != "base:egg" or name.startswith("missing_") or re.search(r"_(flow_\d+|fall)$|:(bucket|jerry_can)_", t):
        return True
    if drops and all(d["item"] != t for d in drops):
        return True
    if t in items and items[t]["block"]:
        if re.search(r"^(metal_|crude$|petrol$|diesel$|heavy_oil$|hot_water$|cooled_water$)|_(exposed|weathered|oxidized)$", name):
            return True
        if name.startswith("stripped_log"):   # an axe on a log (nordic_building_blocks/strip.lua)
            return True
        parts = name.split("_")   # material variants of a crafted block (table_oak from table)
        return any("%s:%s" % (ns, "_".join(parts[:i])) in made for i in range(1, len(parts)))
    return False

def mentions(thing):
    ns, name = thing.split(":", 1)
    pat = re.compile(r'["\']%s["\']|["\']%s["\']' % (re.escape(thing), re.escape(name)))
    return sorted(f for f, t in lua_text.items() if not f.endswith("catalog.lua") and "lang" not in f
                  and (f.startswith(ns + "/") or thing in t) and pat.search(t))

missing = []
for t in sorted(items):
    if t in cost or t in hidden or state_of_other(t):
        continue
    missing.append({"id": t, "loot": t in loot, "recipes": [r["id"] for r in made[t]], "lua": mentions(t),
                    "blocked_on": sorted({c[0] for r in made[t] for c, n in r["in"] if not any(x in cost for x in c)})})

# ---- what nothing uses
used = {c for r in recipes for choices, n in r["in"] for c in choices} | {r["station"] for r in recipes if r["station"]}
unused = []
for t, i in sorted(items.items()):
    if i["block"] or t in used or i.get("category") in ("food", "tools", "combat") or t.endswith("_egg") or "jerry_can_" in t \
            or re.search(r"_(axe|hoe|pickaxe|shovel|sword)$", t):
        continue
    unused.append({"id": t, "level": level.get(t), "lua": mentions(t)})

# ---- parts whose own tier (Nordic Machines, 1-5) does not fit the pickaxe it really takes
parts = [(i, int(t)) for i, t in re.findall(r'id = "([\w:]+)", kind = "\w+", tier = (\d)', lua_text.get("nordic_machines/src/catalog.lua", ""))]
early = [{"id": i, "tier": t, "pickaxe": level[i]} for i, t in parts if i in level and t >= 3 and level[i] <= 1]

# ---- loops that give more than they take (linear programme: every thing must balance with nothing bought)
loops = []
try:
    import numpy as np
    from scipy.optimize import linprog
    rows = []
    for r in recipes:
        if not r["in"] or any(x.startswith("tnx:") for x in r["out"]):
            continue
        variants = [{}]
        for choices, n in r["in"]:
            opts = [c for c in choices if c not in FREE][:40]
            if not opts:
                continue
            variants = [dict(v, **{c: v.get(c, 0) + n}) for v in variants for c in opts][:200]
        for v in variants:
            if not v:
                continue   # only water goes in: that is meant to be free
            net = collections.Counter(r["out"])
            net.subtract(v)
            rows.append((r["id"], v, net))
    for b, v in blocks.items():   # placing a made block and breaking it again
        if b in made and v.get("drops"):
            net = collections.Counter({d["item"]: d["chance"] * (d["min"] + d["max"]) / 2 for d in v["drops"]})
            net[b] -= 1
            if set(net) != {b}:
                rows.append(("bryt " + b, {b: 1}, net))
    banned = set()
    for _ in range(25):
        use = [x for x in rows if x[0] not in banned]
        things = sorted({k for _, _, n in use for k in n})
        ix = {k: i for i, k in enumerate(things)}
        A = np.zeros((len(things), len(use)))
        for j, (_, _, n) in enumerate(use):
            for k, v in n.items():
                A[ix[k], j] = v
        # no thing may run down; at most one unit of recipe runs; most total surplus wins
        res = linprog(-A.sum(axis=0), A_ub=np.vstack([-A, np.ones(len(use))]),
                      b_ub=np.append(np.zeros(len(things)), 1.0), method="highs")
        if res.status or -res.fun < 1e-7:
            break
        picked = [(use[j][0], res.x[j]) for j in range(len(use)) if res.x[j] > 1e-7]
        surplus = {things[i]: v for i, v in enumerate(A @ res.x) if v > 1e-7}
        top = max(x for _, x in picked)
        loops.append({"steps": {i: round(x / top, 3) for i, x in picked}, "gives": {k: round(v / top, 3) for k, v in surplus.items()}})
        banned.add(max(picked, key=lambda p: p[1])[0])
except ImportError:
    loops = None

# ---- bars per raw ore, by each way
yields = {}
for metal, bar in ingot.items():
    f = {bar: 1.0}
    for _ in range(12):
        for r in recipes:
            gain = sum(n * f.get(o, 0) for o, n in r["out"].items())
            for choices, n in r["in"]:
                for c in choices:
                    if c != bar and gain / n > f.get(c, 0) and not c.endswith("_ingot"):
                        f[c] = min(gain / n, 50)
    ores = {k: round(v, 2) for k, v in f.items() if k in raw and re.search(r"(^|[:_])%s(_ore)?$|raw_%s$" % (metal, metal), k)}
    steps = {k: round(v, 2) for k, v in f.items() if re.search(r"(crushed|washed)_%s$" % metal, k)}
    if ores:
        yields[metal] = {**ores, **steps}

# ---- prices: the same kind of thing for different materials, and two ways to one thing
def count(t):
    return sum(bag.get(t, {}).values())
MATS = "iron|copper|gold|steel|stainless_steel|bronze|brass|aluminium|titanium|tungsten|diamond|stone|wood|tin|nickel|cobalt|chromium|lead|silver|zinc|platinum|uranium|lithium"
fam = collections.defaultdict(list)
for t in cost:
    if t in items and t in best:
        name = t.split(":")[1]
        m = re.match(r"^(?:%s)_(.+)$" % MATS, name) or re.match(r"^(.+?)_(?:%s)$" % MATS, name)
        if m:
            fam[m.group(1)].append(t)
odd = []
for k, ts in fam.items():
    if len(ts) < 3:
        continue
    med = statistics.median(count(t) for t in ts)
    for t in ts:
        if med and (count(t) > 2 * med or count(t) < med / 2):
            odd.append({"id": t, "family": k, "raw": round(count(t), 2), "median": round(med, 2), "recipe": best[t]["id"]})
two_ways = []
for t, rs in made.items():
    ps = [(p[0] / r["out"][t], r["id"]) for r in rs if r["kind"] == "craft" and r["out"][t] > 0 and "unpack" not in r["id"] for p in [price(r)] if p and p[0] > 0]
    if len(ps) > 1 and max(ps)[0] > 2 * min(ps)[0]:
        two_ways.append({"id": t, "cheap": min(ps), "dear": max(ps)})

# ---- out
OUT.mkdir(parents=True, exist_ok=True)
def mats(t):
    return " + ".join("%g %s" % (round(v, 2), k) for k, v in sorted(bag[t].items(), key=lambda kv: -kv[1]))
with (OUT / "priser.csv").open("w", encoding="utf-8") as f:
    f.write("id;blokk;niva;raavarer_antall;pris_vektet;raavarer;billigste_oppskrift\n")
    for t in sorted(items):
        if t in cost:
            f.write("%s;%d;%d;%g;%g;%s;%s\n" % (t, items[t]["block"], level[t], round(count(t), 2), round(cost[t], 2), mats(t),
                                               best[t]["id"] if t in best else raw.get(t, ("", "", ""))[2]))
report = {"things": len(items), "recipes": len(recipes), "missing": missing, "unused": unused, "loops": loops, "no_process": no_process, "early": early,
          "yields": yields, "odd": sorted(odd, key=lambda x: x["family"]), "two_ways": two_ways, "grid": grid.check(D["recipe"], tags)}
(OUT / "funn.json").write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
print("things", len(items), "recipes", len(recipes), "priced", sum(t in cost for t in items), "missing", len(missing),
      "unused", len(unused), "loops", None if loops is None else len(loops), "odd", len(odd), "two ways", len(two_ways),
      "not in grid", len(report["grid"]["not_in_grid"]), "grid clashes", len(report["grid"]["clashes"]))
