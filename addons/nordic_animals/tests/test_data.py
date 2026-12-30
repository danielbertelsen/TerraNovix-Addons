"""Sjekker dataene i mobs.json (flukt, jakt, temming, dyreliv). Kjør fra repo-roten:
    python3 addons/nordic_animals/tests/test_data.py
Logikken ligger i motoren (API 1.167); her sjekkes bare at feltene er satt som planlagt."""
import json, pathlib, sys

root = pathlib.Path(__file__).resolve().parent.parent / "src"
mobs = {m["id"].split(":")[1]: m for m in json.loads((root / "mobs.json").read_text(encoding="utf-8"))["mobs"]}
fails = 0


def check(what, ok):
    global fails
    print(("  ok   " if ok else "  FEIL ") + what)
    fails += 0 if ok else 1


def beh(name, do):
    return next((b for b in mobs[name]["behaviors"] if b["do"] == do), None)


for n in ("reindeer", "red_deer", "goat"):
    f, h = beh(n, "flee"), beh(n, "herd")
    check(f"{n}: flykter ved skade, syn og alarm og husker faren", f and set(f["when"]) == {"hurt", "saw", "alarm"} and f["remember"] > 0)
    check(f"{n}: flokken gir alarm", h and h.get("alarm", 0) > 0)
    check(f"{n}: ulv er en trussel", "nordic_animals:wolf" in f["from"])
check("rein og hjort er redde for spillere, geita ikke", all("player" in beh(n, "flee")["from"] for n in ("reindeer", "red_deer")) and "player" not in beh("goat", "flee")["from"])
check("rein og hjort lar en snikende spiller med mat komme nær", all(beh(n, "flee")["sneak_food"] == mobs[n]["life"]["food"] for n in ("reindeer", "red_deer")))
check("ekornet flykter til et tre", beh("squirrel", "flee")["to"] == "tree" and "climb" in mobs["squirrel"])
w = beh("wolf", "hunt")
check("ulven jakter i flokk og velger unge og svake", w["pack"] > 0 and w["prefer"] == ["young", "weak"])
check("elg krever tre ulver", w["min_pack"] == {"base:moose": 3})
check("ulv og rev blir mette etter et drap", w["sated"] > 0 and beh("fox", "hunt")["sated"] > 0)
check("valper og revunger jakter ikke", mobs["wolf"]["life"]["off_young"] == ["hunt"] and mobs["fox"]["life"]["off_young"] == ["hunt"])
check("geit, rein, hjort, hund og katt kan temmes", all(mobs[n]["life"].get("tame") for n in ("goat", "reindeer", "red_deer", "dog", "cat")))
s = mobs["sleeping_bear"]
check("den sovende bjørnen dukker aldri opp av seg selv og gjør ingenting", "habitat" not in s and not s["behaviors"])
import re
winter = [int(n) for n in re.findall(r'\["(\d+)"\]', (root / "seasons.lua").read_text(encoding="utf-8"))]
brown = [i for i, q in enumerate(mobs["hare"]["parts"], 1) if q["color"] in ("#6f6256", "#9a8a74", "#a89783", "#bdaf98")]
check("vinterpelsen farger alle de brune boksene på haren (høyst 32)", winter == brown and len(winter) <= 32)
check("alle landdyr med unger har life og herd", all("life" in mobs[n] and beh(n, "herd") for n in
      ("fox", "hare", "red_deer", "goat", "cat", "dog", "squirrel", "reindeer", "wolf", "polar_bear")))
items = {i["id"]: i for i in json.loads((root / "items.json").read_text(encoding="utf-8"))["items"]}
for n in ("goat", "reindeer"):
    p = mobs[n]["life"]["products"][0]
    check(f"{n}: melkes med bøtte", (p["tool"], p["give"], p["take_tool"]) == ("base:bucket", "base:milk_bucket", True))
egg = items[mobs["ptarmigan"]["life"]["lay"]["item"]]
check("rypa legger egg som klekkes til ryper", egg["hatch"]["mob"] == "nordic_animals:ptarmigan")
check("hunden flykter bare når den er hardt skadet, så den kan forsvare eieren", beh("dog", "flee")["when"] == ["health_below"])
check("ingen atferd fra Lua er igjen", not any(b["do"].startswith("nordic_animals:") for m in mobs.values() for b in m["behaviors"]))
print("Alle sjekker OK" if not fails else f"{fails} feil")
sys.exit(1 if fails else 0)
