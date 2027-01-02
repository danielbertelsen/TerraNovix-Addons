#!/usr/bin/env python3
"""Sjekker en TerraNovix-addon før den prøves i spillet (docs/Addon-validator.md).

  python tools/validate_addon.py <addon-mappe | addon.zip> [flere ...]
        [--streng]     advarsler teller som feil
        [--json]       maskinlesbart svar
        [--motor]      kjør også den ekte mod-motoren (bygg først: scons addoncheck, eller se docs/Addon-validator.md)
        [--stille]     bare feil og advarsler

Sjekker mod.json (id, api mot gjeldende API-versjon, requires, depends, optional_depends, permissions, main),
at alle JSON-filer er gyldige og har riktige rotfelt, at id-ene starter med modens id, at oppskrifter og
teksturer peker på noe som finnes, at språknøklene dekker det spilleren ser, og Lua-koden: kjente funksjoner
(`tnx.*`), kjente hendelser, sandkassen, register_* bare ved lasting, run-funksjoner bare i hendelser og tillatelser.
Kjenner API-et fra C++-kilden (tools/api_extract.py), eller fra addon_api.json i kopien i addon-repoet.
Avslutter med 0 hvis det ikke er feil, 1 ved feil, 2 ved bruksfeil.
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

HER = Path(__file__).resolve().parent
ROOT = HER.parent
sys.path.insert(0, str(HER))
import lua_sjekk  # noqa: E402
import validate_omrade  # noqa: E402
import validate_skjema  # noqa: E402
import validate_fx  # noqa: E402
import validate_vindu  # noqa: E402
import validate_vaeske  # noqa: E402
import validate_grav  # noqa: E402
import validate_miljo  # noqa: E402
import validate_skjerm  # noqa: E402

try:  # i spillrepoet: rett fra C++-kilden
    import api_extract
    API = api_extract.hent()
except ImportError:  # kopien i addon-repoet har bare JSON-filen
    API = json.loads((HER / "addon_api.json").read_text(encoding="utf-8"))
SPILL = (API["api"]["major"], API["api"]["minor"])
DEP_KRAV = re.compile(r"^([A-Za-z0-9_]*)\s*((?:[,\s]*(?:>=|<=|==|>|<|=|\^|~|@)\s*[0-9][A-Za-z0-9.+-]{0,31})*)[,\s]*$")
ID_ADDON = re.compile(r"^[a-z][a-z0-9_]{1,31}$")
ID_BLOKK = re.compile(r"^[a-z0-9_]+:[a-z0-9_/.\-]+$")
KJENTE_MOD_FELT = {"format", "id", "name", "version", "description", "author", "category", "api", "requires", "depends", "optional_depends",
                   "permissions", "main", "runtime", "data_version", "license", "url", "website", "icon", "world_options", "settings",
                   "world_types", "conflicts", "retrogen", "orders", "priority", "_kommentar"}
KJENTE_ROT = {  # fil: (felt som minst ett av dem bør finnes, alle kjente felt)
    "blocks.json": ({"blocks", "fluids"}, {"format", "blocks", "fluids"}),
    "items.json": ({"items", "tool_types", "tool_materials", "assembly", "stack", "fuel", "aliases"}, {"format", "items", "tool_types", "tool_materials", "assembly", "stack", "fuel", "aliases"}),
    "recipes.json": ({"recipes", "replace", "remove", "remove_for"}, {"format", "recipes", "replace", "remove", "remove_for"}),
    "crops.json": ({"crops"}, {"format", "crops"}),
    "stations.json": ({"stations", "modules"}, {"format", "stations", "modules"}),
    "mobs.json": ({"mobs"}, {"format", "mobs"}),
    "categories.json": ({"categories"}, {"format", "categories"}),
    "tags.json": ({"tags"}, {"format", "tags"}),
}
BASE_DATA = ROOT / "game" / "mods" / "base"
# Hvilken egenskap (requires) hører til hvilke funksjoner. Bare et hint: et kall til noe spillet ikke har feiler først når det kjører.
EGENSKAP = [("npcs.", "npcs"), ("chunks.", "chunk_holds"), ("data.", "addon_data"), ("multiblock.", "multiblocks"), ("register_multiblock", "multiblocks"),
            ("signal.", "signals"), ("register_signal_node", "signals"), ("machines.drain", "safe_dismantle"), ("before_machine_remove", "safe_dismantle"), ("machines.", "machines"), ("register_machine", "machines"), ("production.", "production_planning"),
            ("transport.order", "transport_orders"), ("transport.cancel_order", "transport_orders"), ("transport.pause_order", "transport_orders"),
            ("plc.", "plc"), ("register_plc", "plc"), ("register_io", "io_catalog"), ("io.", "io_catalog"), ("register_bus_node", "bus"), ("bus.", "bus"), ("transport.", "grid_transport"), ("register_resource", "resource_grid"), ("register_grid_node", "resource_grid"), ("grid.", "resource_grid"),
            ("register_damage_type", "damage_effects"), ("register_status_effect", "damage_effects"), ("damage.", "damage_effects"), ("effects.", "damage_effects"),
            ("inventory.get_held_state", "item_state"), ("inventory.set_held_state", "item_state"), ("items.state_data", "item_state"),
            ("register_extension_point", "extensions"), ("extend", "extensions"), ("extensions.", "extensions"), ("mods.version", "optional_depends"),
            ("settings.", "addon_settings"), ("hud.", "hud"), ("register_key", "addon_keys"), ("ui.", "ui_windows"), ("screens.", "screens"), ("fx.", "fx"), ("register_particle", "fx_models"), ("calendar.", "environment"), ("wind.", "environment"), ("climate.", "environment"), ("fluids.", "fluids"),
            ("world.dig", "digging"), ("containers.", "containers"), ("drops.", "ground_items"), ("nav.", "navigation_service"), ("map.explored", "map_fog"), ("map.reveal", "map_fog"), ("map.hide", "map_fog"), ("map.exploration", "map_fog"), ("register_map_layer", "map_layers"), ("map.layers", "map_layers"), ("map.set_layer", "map_layers"), ("map.layer_shown", "map_layers"), ("build.", "build_aid"), ("multiblock.plan", "build_aid"), ("register_cave", "worldgen_caves"), ("register_stamp", "worldgen_stamps"), ("register_bridge", "worldgen_bridges"), ("register_tunnel", "worldgen_tunnels"), ("register_rock", "worldgen_rocks"), ("register_seabed", "worldgen_seabed"), ("register_landform", "worldgen_landforms"), ("items.ordered", "item_orders"), ("items.orders", "item_orders"), ("world.can_dig", "digging"), ("components.", "components"), ("register_component_type", "components"), ("set_components", "components"), ("permissions.", "permissions")]
IGNORER_PREFIKS = {"base", "tnx", "c", "http", "https", "file", "res", "user", "player", "mob", "npc", "group"}


class Funn:
    def __init__(self):
        self.liste = []

    def add(self, nivå, fil, linje, kode, msg):
        self.liste.append({"level": nivå, "file": fil, "line": linje, "code": kode, "message": msg})

    def feil(self, *a):
        self.add("error", *a)

    def advar(self, *a):
        self.add("warn", *a)

    def info(self, *a):
        self.add("info", *a)


def les_json(tekst, fil, f):
    """Leser JSON; gir (verdi eller None). Forklarer vanlige feil (komma, kommentarer, enkle fnutter) og påpeker dobbelte nøkler."""
    dubletter = []

    def par(pairs):
        d = {}
        for k, v in pairs:
            if k in d:
                dubletter.append(k)
            d[k] = v
        return d

    try:
        v = json.loads(tekst, object_pairs_hook=par)
    except json.JSONDecodeError as e:
        hint = ""
        linjer = tekst.splitlines()
        nær = "\n".join(linjer[max(0, e.lineno - 2):e.lineno])
        if re.search(r",\s*$", "\n".join(linjer[max(0, e.lineno - 2):e.lineno - 1])) and re.match(r"\s*[}\]]", linjer[e.lineno - 1] if e.lineno - 1 < len(linjer) else ""):
            hint = " (etterfølgende komma før } eller ] er ikke lov i JSON)"
        elif "//" in nær or "/*" in nær:
            hint = " (kommentarer er ikke lov i JSON; bruk et felt som `_kommentar`)"
        elif "'" in nær:
            hint = " (JSON bruker dobbelte fnutter, ikke enkle)"
        f.feil(fil, e.lineno, "J01", f"ugyldig JSON: {e.msg} (kolonne {e.colno}){hint}")
        return None
    for k in sorted(set(dubletter)):
        f.advar(fil, 0, "J02", f"nøkkelen \"{k}\" står to ganger i samme objekt; bare den siste gjelder")
    return v


def åpne(sti, tmp):
    p = Path(sti)
    if p.is_file() and p.suffix == ".zip":
        ut = Path(tmp) / p.stem
        ut.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(p) as z:
            for n in z.namelist():
                m = (ut / n).resolve()
                if ut.resolve() not in m.parents and m != ut.resolve():
                    raise SystemExit(f"{sti}: usikker sti i zip-filen ({n})")
            z.extractall(ut)
        if not (ut / "mod.json").exists():
            under = [d for d in ut.iterdir() if d.is_dir() and (d / "mod.json").exists()]
            if len(under) == 1:
                ut = under[0]
        return ut
    return p


def base_ider():
    """Alle `base:`-navn spillet kjenner (løst: alt som står i basens JSON, pluss generte verktøy, væsker og former)."""
    ider, tekstur = set(), set()
    if BASE_DATA.exists():
        for fil in BASE_DATA.glob("*.json"):
            tekst = fil.read_text(encoding="utf-8")
            ider |= set(re.findall(r"base:[a-z0-9_]+", tekst))
        try:
            it = json.loads((BASE_DATA / "items.json").read_text(encoding="utf-8"))
            for m in it.get("tool_materials", {}):
                for t in it.get("tool_types", {}):
                    ider.add(f"{m}_{t}")
                    ider.add(f"{m}_{t}_head")
        except Exception:
            pass
    for p in (ROOT / "game" / "assets" / "textures" / "base").glob("**/*.png"):
        tekstur.add("base:" + p.stem)
    return ider, tekstur


def slå_sammen_ider(d):
    ut = set()
    for blokk in d:
        ut.add(blokk)
    return ut


def sjekk_addon(rot, f, navn):
    rot = Path(rot)
    filer = {str(p.relative_to(rot)).replace("\\", "/") for p in rot.rglob("*") if p.is_file()}
    mj_tekst = (rot / "mod.json").read_text(encoding="utf-8") if "mod.json" in filer else None
    if mj_tekst is None:
        f.feil("mod.json", 0, "M01", "mod.json mangler")
        return None
    mj = les_json(mj_tekst, "mod.json", f)
    if mj is None:
        return None
    if not isinstance(mj, dict):
        f.feil("mod.json", 0, "M01", "mod.json må være et objekt")
        return None
    modid = mj.get("id", "")
    mf = "mod.json"
    if not isinstance(modid, str) or not ID_ADDON.match(modid):
        f.feil(mf, 0, "M02", "\"id\" må være 2-32 tegn: små bokstaver, tall og _, og starte med en bokstav")
        modid = rot.name if ID_ADDON.match(rot.name) else "ukjent"
    elif modid in ("base", "tnx", "c"):
        f.feil(mf, 0, "M02", f"id-en \"{modid}\" er reservert")
    elif rot.name != modid and not rot.name.endswith(".zip"):
        f.info(mf, 0, "M03", f"mappa heter \"{rot.name}\" men id-en er \"{modid}\" (det går fint, men det er enklest om de er like)")
    for k in mj:
        if k not in KJENTE_MOD_FELT:
            f.advar(mf, 0, "M04", f"ukjent felt \"{k}\" i mod.json" + lua_sjekk.hjelp(k, KJENTE_MOD_FELT))
    for k in ("name", "version", "description"):
        if not isinstance(mj.get(k), str) or not mj.get(k):
            f.advar(mf, 0, "M05", f"\"{k}\" mangler (vises i addon-listen)")
    if "format" not in mj:
        f.advar(mf, 0, "M05", "\"format\": 1 mangler")
    # api
    if "api" not in mj:
        f.feil(mf, 0, "M06", f"\"api\" mangler (skriv \"api\": 1, eller \"api\": \"1.{SPILL[1]}\" for å kreve nyere deler)")
    else:
        feil = sjekk_api(mj["api"])
        if feil:
            f.feil(mf, 0, "M06", feil)
    krever = mj.get("requires", [])
    if not isinstance(krever, list) or not all(isinstance(x, str) for x in krever):
        f.feil(mf, 0, "M07", "\"requires\" må være en liste med egenskapsnavn")
        krever = []
    for x in krever:
        if x not in API["capabilities"]:
            f.feil(mf, 0, "M07", f"ukjent egenskap \"{x}\" i requires" + lua_sjekk.hjelp(x, API["capabilities"]) + f" (kjente: {', '.join(API['capabilities'])})")
    dep, valgfri = [], []
    for felt, mål in (("depends", dep), ("optional_depends", valgfri)):
        v = mj.get(felt, [])
        if not isinstance(v, list) or not all(isinstance(x, str) for x in v):
            f.feil(mf, 0, "M08", f"\"{felt}\" må være en liste med addon-id-er")
            continue
        ids = []
        for x in v:
            # API 1.120: en versjon kan stå etter id-en ("zoo>=1.2", "zoo>=1.2,<2", "zoo^1.2", "zoo~1.2", "zoo=1.4.0")
            m = DEP_KRAV.match(x.strip())
            if not m:
                f.feil(mf, 0, "M08", f"\"{x}\" i {felt}: versjonskravet må se ut som \"zoo>=1.2\", \"zoo>=1.2,<2\", \"zoo^1.2\" eller \"zoo~1.2\"")
                continue
            ids.append(m.group(1))
        mål.extend(ids)
        for x in ids:
            if x == modid:
                f.feil(mf, 0, "M08", f"\"{felt}\" kan ikke inneholde addonen selv")
            elif not ID_ADDON.match(x):
                f.feil(mf, 0, "M08", f"\"{x}\" i {felt} er ikke en gyldig addon-id")
    for x in set(dep) & set(valgfri):
        f.advar(mf, 0, "M08", f"\"{x}\" står både i depends og optional_depends")
    if "orders" in mj:  # API 1.106: bestilte deler fra andre addoner (docs/Bestilte-deler.md)
        best = mj["orders"]
        if not isinstance(best, list) or len(best) > 512:
            f.feil(mf, 0, "M16", "\"orders\" må være en liste med høyst 512 gjenstands- eller blokk-id-er")
        else:
            for x in best:
                if not isinstance(x, str) or x.startswith("#") or not ID_BLOKK.match(x):
                    f.feil(mf, 0, "M16", f"\"{x}\" i orders er ikke en id som \"deler:tannhjul\" (merkelapper kan ikke bestilles)")
    perm = None
    if "permissions" in mj:
        perm = mj["permissions"]
        if not isinstance(perm, list) or not all(isinstance(x, str) for x in perm):
            f.feil(mf, 0, "M09", "\"permissions\" må være en liste med tillatelsesnavn")
            perm = None
        else:
            for x in perm:
                if x not in API["permissions"]:
                    f.feil(mf, 0, "M09", f"ukjent tillatelse \"{x}\"" + lua_sjekk.hjelp(x, API["permissions"]) + f" (kjente: {', '.join(API['permissions'])})")
            perm = set(perm)
    runtime = mj.get("runtime", "lua")
    if runtime != "lua":
        f.feil(mf, 0, "M10", f"spillet støtter bare \"runtime\": \"lua\" (ikke \"{runtime}\")")
    main = mj.get("main", "main.lua" if "main.lua" in filer else "")
    if main and main not in filer:
        f.feil(mf, 0, "M10", f"hovedfila \"{main}\" finnes ikke")
    dv = mj.get("data_version", 0)
    if not isinstance(dv, int) or isinstance(dv, bool) or dv < 0:
        f.feil(mf, 0, "M11", "\"data_version\" må være et heltall fra 0")
    pr = mj.get("priority", 0)  # API 1.134: hvem som vinner når addons endrer samme felt (modify_block, modify_mob, modify_item)
    if not isinstance(pr, int) or isinstance(pr, bool) or pr < -100 or pr > 100:
        f.feil(mf, 0, "M11", "\"priority\" må være et heltall fra -100 til 100")
    innstillinger = validate_skjema.sjekk_mod_json(mj, mf, f)  # M14: settings og world_options (API 1.33)
    # JSON-filer
    data = {}
    for fil in sorted(filer):
        if fil == "mod.json" or not fil.endswith(".json"):
            continue
        v = les_json((rot / fil).read_text(encoding="utf-8-sig"), fil, f)
        if v is None:
            continue
        data[fil] = v
        if fil in KJENTE_ROT:
            if not isinstance(v, dict):
                f.feil(fil, 0, "J03", "må være et objekt")
                continue
            minst, alle = KJENTE_ROT[fil]
            if not (set(v) & minst):
                f.feil(fil, 0, "J03", f"forventer et av feltene {', '.join(sorted(minst))} i toppen")
            for k in v:
                if k not in alle and not k.startswith("_"):
                    f.advar(fil, 0, "J03", f"ukjent felt \"{k}\" i toppen" + lua_sjekk.hjelp(k, alle))
    validate_skjerm.sjekk_addon(data, filer, f)  # K01 til K03: skjermoppsett som data (screens/, docs/Skjermoppsett.md)
    egne = id_sjekk(data, modid, f)
    ref_sjekk(data, egne, modid, dep + valgfri, f)
    tekstur_sjekk(data, filer, modid, f)
    lang_sjekk(data, filer, egne, modid, f)
    validate_skjema.sjekk_lang({p: flat(v["strings"]) for p, v in data.items() if p.startswith("lang/") and isinstance(v, dict) and isinstance(v.get("strings"), dict)}, innstillinger, f)
    # Lua
    brukt = set()
    namespaces = set()
    delte_ns = set()
    vindu_fil, vindu_lytter = "", False
    notify_fil, endret_lytter = "", False
    fx_eid = validate_fx.Eiendeler(modid, filer, validate_fx.partikkel_ider((rot / fil).read_text(encoding="utf-8-sig") for fil in filer if fil.endswith(".lua")))
    for fil in sorted(filer):
        if fil.endswith(".lua"):
            tekst = (rot / fil).read_text(encoding="utf-8-sig")
            fn, b, _ = lua_sjekk.sjekk_lua(tekst, API, modid, filer, perm, set(krever))
            for nivå, linje, kode, msg in fn:
                f.add(nivå, fil, linje, kode, msg)
            validate_skjema.sjekk_lua(tekst, fil, innstillinger, f)  # M15 og H01 (API 1.33)
            validate_fx.sjekk_lua(tekst, fil, f, validate_fx.lyd_ider(rot, modid, filer), fx_eid)  # F01 og F02 (API 1.38), F03 (API 1.55)
            if validate_vindu.sjekk_lua(tekst, fil, f) and not vindu_fil:  # U01 (API 1.36)
                vindu_fil = fil
            validate_omrade.sjekk_lua(tekst, fil, f)  # O01 (API 1.37)
            validate_vaeske.sjekk_lua(tekst, fil, f)  # V01 og V02 (API 1.39)
            delte_ns |= validate_vaeske.delte_navnerom(tekst)  # delte væsker (API 1.122) har egne navnerom
            validate_grav.sjekk_lua(tekst, fil, f)  # G01 (API 1.40)
            validate_miljo.sjekk_lua(tekst, fil, f)  # E01 (API 1.46)
            vindu_lytter = vindu_lytter or re.search(r"tnx\.on\(\s*\"ui_action\"", tekst) is not None
            endret_lytter = endret_lytter or re.search(r"tnx\.on\(\s*\"ui_changed\"", tekst) is not None
            if not notify_fil and validate_vindu.har_notify(tekst):  # U03 (API 1.53)
                notify_fil = fil
            brukt |= b
            for typ, val, _ in lua_sjekk.skann(tekst):
                m = re.fullmatch(r"#?([a-z][a-z0-9_]{1,31}):[a-z0-9_/.\-]+", val) if typ == "str" else None
                if m:
                    namespaces.add(m.group(1))
    validate_vindu.sjekk_addon(vindu_fil, vindu_lytter, f, notify_fil, endret_lytter)  # U02 (API 1.36) og U03 (API 1.53)
    for fil, v in data.items():
        if fil.startswith("screens/"):
            continue  # skjermoppsett har "screen:<id>" og "accent:0.5", som ikke er id-er fra andre addoner
        namespaces |= set(re.findall(r'"#?([a-z][a-z0-9_]{1,31}):[a-z0-9_/.\-]+"', json.dumps(v)))
    for ns in sorted(namespaces - IGNORER_PREFIKS - {modid} - set(dep) - set(valgfri) - delte_ns):
        f.advar("mod.json", 0, "M12", f"refererer til \"{ns}:...\", men \"{ns}\" står ikke i depends eller optional_depends")
    mangler = {}
    for fn in sorted(brukt):
        for pre, cap in EGENSKAP:
            if fn == pre or (pre.endswith(".") and fn.startswith(pre)):
                if cap not in krever:
                    mangler.setdefault(cap, fn)
                break
    for cap, fn in mangler.items():
        f.info("mod.json", 0, "M13", f"bruker `tnx.{fn}`; legg gjerne \"{cap}\" i requires så et eldre spill gir en tydelig feil i stedet for en krasj")
    if any(x.startswith("before_") for x in re.findall(r'tnx\.on\(\s*"(before_[a-z_]+)"', "\n".join((rot / p).read_text(encoding="utf-8-sig") for p in filer if p.endswith(".lua")))) and "cancelable_events" not in krever:
        f.info("mod.json", 0, "M13", "har en `before_*`-hendelse; legg gjerne \"cancelable_events\" i requires")
    # dublette komponenttyper: motoren avviser den andre med "a component type cannot be replaced"
    sett = {}
    for p in sorted(filer):
        if not p.endswith(".lua"):
            continue
        for m in re.finditer(r'register_component_type\(\s*\{\s*id\s*=\s*"([^"]+)"', (rot / p).read_text(encoding="utf-8-sig")):
            if m.group(1) in sett and sett[m.group(1)] != p:
                f.feil(p, 0, "M14", f"komponenttypen \"{m.group(1)}\" er allerede registrert i {sett[m.group(1)]}")
            sett.setdefault(m.group(1), p)
    return modid


def sjekk_api(v):
    """Samme regler som parse_api_range i C++: 1, "1", "1.2", "1-2", "1.2-2.1"."""
    if isinstance(v, bool) or not isinstance(v, (int, str)):
        return "\"api\" må være et tall eller en tekst (for eksempel 1 eller \"1.12\")"
    s = str(v).strip()
    m = re.fullmatch(r"(\d+)(?:\.(\d+))?(?:\s*-\s*(\d+)(?:\.(\d+))?)?", s)
    if not m:
        return f"\"api\": \"{s}\" er ikke et gyldig område (bruk 1, \"1.2\", \"1-2\" eller \"1.2-2.1\")"
    lo = (int(m.group(1)), int(m.group(2) or 0))
    hi = (int(m.group(3)), int(m.group(4)) if m.group(4) is not None else 10**9) if m.group(3) else (lo[0], 10**9) if m.group(2) is not None or True else lo
    if m.group(3) is None and m.group(2) is None:
        hi = (lo[0], 10**9)
    if lo > SPILL:
        return f"addonen vil ha mod-API {lo[0]}.{lo[1]}, men spillet har {SPILL[0]}.{SPILL[1]}"
    if hi < SPILL:
        return f"addonen er laget for en eldre hovedversjon (API {s}); spillet har {SPILL[0]}.{SPILL[1]}"
    return ""


def egne_id(v, nøkler):
    for k in nøkler:
        l = v.get(k) if isinstance(v, dict) else None
        if isinstance(l, list):
            for d in l:
                if isinstance(d, dict) and isinstance(d.get("id"), str):
                    yield k, d["id"]


def id_sjekk(data, modid, f):
    egne = {"block": set(), "item": set(), "mob": set(), "fluid": set(), "category": set(), "station": set(), "recipe": set()}
    sett = [("blocks.json", [("blocks", "block"), ("fluids", "fluid")], True), ("items.json", [("items", "item")], True),
            ("mobs.json", [("mobs", "mob")], False), ("categories.json", [("categories", "category")], True), ("recipes.json", [("recipes", "recipe")], False),
            ("stations.json", [("stations", "station")], False)]
    for fil, felt, strengt in sett:
        v = data.get(fil)
        if not isinstance(v, dict):
            continue
        for nøkkel, art in felt:
            l = v.get(nøkkel)
            if l is None:
                continue
            if not isinstance(l, list):
                f.feil(fil, 0, "I01", f"\"{nøkkel}\" må være en liste")
                continue
            sett_ids = set()
            for i, d in enumerate(l):
                if not isinstance(d, dict):
                    f.feil(fil, 0, "I01", f"oppføring {i + 1} i \"{nøkkel}\" må være et objekt")
                    continue
                idv = d.get("id")
                if not isinstance(idv, str):
                    f.feil(fil, 0, "I01", f"oppføring {i + 1} i \"{nøkkel}\" mangler \"id\"")
                    continue
                if idv in sett_ids:
                    f.feil(fil, 0, "I02", f"id-en \"{idv}\" er brukt to ganger i {fil}")
                sett_ids.add(idv)
                if not idv.startswith(modid + ":"):
                    if strengt or (not idv.startswith("base:") and ":" in idv and idv.split(":")[0] not in ("base",)):
                        if strengt:
                            f.feil(fil, 0, "I03", f"id-en \"{idv}\" må starte med \"{modid}:\"")
                    continue
                if not ID_BLOKK.match(idv):
                    f.feil(fil, 0, "I03", f"id-en \"{idv}\" har ugyldige tegn (små bokstaver, tall, _ og - er lov)")
                if "on_demand" in d and not isinstance(d["on_demand"], bool):  # API 1.106
                    f.feil(fil, 0, "I04", f"\"on_demand\" på \"{idv}\" må være true eller false")
                egne[art].add(idv)
    return egne


def hent_refs(rec):
    ut = []
    for ing in rec.get("ingredients", []) if isinstance(rec.get("ingredients"), list) else []:
        ut.append(ing if isinstance(ing, str) else ing.get("item") if isinstance(ing, dict) else None)
    res = rec.get("result")
    if isinstance(res, dict):
        ut.append(res.get("item"))
    elif isinstance(res, str):
        ut.append(res)
    return [x for x in ut if isinstance(x, str)]


# Merkelappene spillet selv leser: aldrene (STANDARD i native/src/core/mod/entities/tech.cpp) og veiene.
KJERNE_TAGGER = {"tnx:road"} | {f"tnx:{a}_age{k}" for a in ("stone", "copper", "iron", "gold", "diamond", "tech", "future") for k in ("", "_key")}


def ref_sjekk(data, egne, modid, andre, f):
    base, _ = BASE_KJENT
    alle_egne = set().union(*egne.values())
    tags = set()
    t = data.get("tags.json")
    if isinstance(t, dict) and isinstance(t.get("tags"), dict):
        tags = set(t["tags"])
    for navn in sorted(x for x in tags if x.startswith("tnx:") and x not in KJERNE_TAGGER):
        f.advar("tags.json", 0, "R03", f"merkelappen \"{navn}\" brukes ikke av spillet" + lua_sjekk.hjelp(navn, KJERNE_TAGGER))
    r = data.get("recipes.json")
    if isinstance(r, dict):
        for nøkkel in ("recipes", "replace"):
            for rec in r.get(nøkkel, []) if isinstance(r.get(nøkkel), list) else []:
                if not isinstance(rec, dict):
                    continue
                for ref in hent_refs(rec):
                    sjekk_ref(ref, "recipes.json", alle_egne, base, modid, tags, f)
    m = data.get("mobs.json")
    if isinstance(m, dict):
        for mob in m.get("mobs", []) if isinstance(m.get("mobs"), list) else []:
            for d in (mob.get("drops", []) if isinstance(mob, dict) and isinstance(mob.get("drops"), list) else []):
                if isinstance(d, dict) and isinstance(d.get("item"), str):
                    sjekk_ref(d["item"], "mobs.json", alle_egne, base, modid, tags, f)


def sjekk_ref(ref, fil, egne, base, modid, tags, f):
    tag = ref.startswith("#")
    navn = ref.lstrip("#")
    if tag:
        if navn.startswith(modid + ":") and navn not in tags:
            f.info(fil, 0, "R01", f"merkelappen {ref} står ikke i tags.json (fint hvis Lua lager den med tnx.add_to_tag)")
        return
    if navn.startswith(modid + ":") and navn not in egne:
        f.feil(fil, 0, "R01", f"\"{navn}\" finnes ikke i denne addonen (stavefeil? husk at blokker også er gjenstander)")
    elif navn.startswith("base:") and base and navn not in base:
        f.advar(fil, 0, "R02", f"\"{navn}\" finnes ikke i basen" + lua_sjekk.hjelp(navn, base))


def tekstur_sjekk(data, filer, modid, f):
    ref = []
    for fil in ("blocks.json", "items.json", "mobs.json"):
        v = data.get(fil)
        if v is None:
            continue
        for nøkkel in ("textures", "texture"):
            for t in samle(v, nøkkel):
                ref.extend([t] if isinstance(t, str) else [x for x in t.values() if isinstance(x, str)] if isinstance(t, dict) else [])
    _, base_t = BASE_KJENT
    for t in sorted(set(ref)):
        if t.startswith(modid + ":"):
            n = t.split(":", 1)[1]
            if not any(p.startswith(f"textures/{modid}/") and Path(p).stem == n and p.endswith(".png") for p in filer):
                f.feil("textures", 0, "T01", f"teksturen \"{t}\" finnes ikke: legg textures/{modid}/<mappe>/{n}.png i addonen (eller bruk en basetekstur)")
        elif t.startswith("base:") and base_t and t not in base_t:
            f.advar("textures", 0, "T02", f"basen har ingen tekstur \"{t}\"" + lua_sjekk.hjelp(t, base_t))


def samle(v, nøkkel):
    if isinstance(v, dict):
        for k, x in v.items():
            if k == nøkkel:
                yield x
            else:
                yield from samle(x, nøkkel)
    elif isinstance(v, list):
        for x in v:
            yield from samle(x, nøkkel)


def lang_sjekk(data, filer, egne, modid, f):
    språk = {p: v for p, v in data.items() if p.startswith("lang/")}
    ønsket = []
    for art, pre in (("block", "block"), ("fluid", "block"), ("item", "item"), ("mob", "mob"), ("category", "itemcat")):
        for idv in egne[art]:
            ønsket.append(f"{pre}.{modid}." + idv.split(":", 1)[1].replace("/", "."))
    if not språk:
        if ønsket:
            f.advar("lang", 0, "S01", "ingen språkfiler (lang/nb.json og lang/en.json): spilleren ser id-ene i stedet for navn")
        return
    for p in ("lang/nb.json", "lang/en.json"):
        if p not in språk:
            f.advar(p, 0, "S01", "mangler (lag både norsk og engelsk)")
    for p, v in språk.items():
        s = v.get("strings") if isinstance(v, dict) else None
        if not isinstance(s, dict):
            f.feil(p, 0, "S02", "forventer { \"strings\": { \"nøkkel\": \"tekst\" } }")
            continue
        s = flat(s)
        mangler = [k for k in ønsket if k not in s]
        if mangler:
            f.advar(p, 0, "S03", f"mangler {len(mangler)} språknøkler, for eksempel {', '.join(mangler[:4])}")
        for k, t in s.items():
            if not isinstance(t, str):
                f.feil(p, 0, "S02", f"verdien til \"{k}\" må være tekst")


def flat(d, pre=""):
    ut = {}
    for k, v in d.items():
        if isinstance(v, dict):
            ut.update(flat(v, pre + k + "."))
        else:
            ut[pre + k] = v
    return ut


def kjør_motor(mapper, f):
    kandidater = [ROOT / "native" / "bench" / n for n in ("addon_check", "addon_check.exe")] + [Path(x) for x in ("/tmp/addon_check",)]
    exe = next((p for p in kandidater if p.exists()), None)
    if not exe:
        f.advar("motor", 0, "E00", "fant ikke addon_check; bygg den: `cd native && scons addoncheck` (eller se docs/Addon-validator.md). Hopper over --motor.")
        return
    r = subprocess.run([str(exe)] + [str(Path(m).resolve()) for m in mapper], cwd=ROOT / "native", capture_output=True, text=True)
    for linje in (r.stdout + r.stderr).splitlines():
        if linje.startswith("FEIL"):
            f.feil("motor", 0, "E01", linje[5:].strip())
        elif linje.startswith("ADVARSEL"):
            f.advar("motor", 0, "E02", linje[9:].strip())
        elif linje.startswith("LOGG"):
            f.info("motor", 0, "E03", linje[5:].strip())


BASE_KJENT = (set(), set())


def main(argv=None):
    ap = argparse.ArgumentParser(description="Sjekker en TerraNovix-addon.")
    ap.add_argument("addoner", nargs="+")
    ap.add_argument("--streng", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--motor", action="store_true")
    ap.add_argument("--stille", action="store_true")
    a = ap.parse_args(argv)
    global BASE_KJENT
    BASE_KJENT = base_ider()
    tmp = tempfile.mkdtemp(prefix="tnx_validate_")
    ferdig, mapper, resultat = 0, [], []
    try:
        for sti in a.addoner:
            if not Path(sti).exists():
                print(f"{sti}: finnes ikke", file=sys.stderr)
                return 2
            rot = åpne(sti, tmp)
            mapper.append(rot)
            f = Funn()
            modid = sjekk_addon(rot, f, sti)
            if a.motor:
                kjør_motor([rot], f)
            ant = {n: sum(1 for x in f.liste if x["level"] == n) for n in ("error", "warn", "info")}
            resultat.append({"addon": sti, "id": modid, "counts": ant, "findings": f.liste})
            if ant["error"] or (a.streng and ant["warn"]):
                ferdig = 1
        if a.json:
            print(json.dumps({"api": f"{SPILL[0]}.{SPILL[1]}", "results": resultat}, ensure_ascii=False, indent=1))
        else:
            for r in resultat:
                print(f"== {r['addon']} (id {r['id']}, mod-API {SPILL[0]}.{SPILL[1]})")
                tegn = {"error": "FEIL    ", "warn": "ADVARSEL", "info": "tips    "}
                for x in sorted(r["findings"], key=lambda x: ({"error": 0, "warn": 1, "info": 2}[x["level"]], x["file"], x["line"])):
                    if a.stille and x["level"] == "info":
                        continue
                    sted = x["file"] + (f":{x['line']}" if x["line"] else "")
                    print(f"  {tegn[x['level']]} {sted}  [{x['code']}] {x['message']}")
                c = r["counts"]
                print(f"  -> {c['error']} feil, {c['warn']} advarsler, {c['info']} tips" + ("  OK" if not c["error"] else ""))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return ferdig


if __name__ == "__main__":
    sys.exit(main())
