"""Addon-validatoren: vinduer fra addons (ui.*, API 1.36, `map` fra 1.42, `tabs` og `list` fra 1.53, `slots` fra 1.74, `image` og `inventory` fra 1.77, `machine` på slots fra 1.100, `graph` og `quick` fra 1.117, `canvas` og `lines`/`mono` fra 1.135, `nodes` fra punkt 592, `catalog` fra punkt 625, docs/Vinduer-fra-addons.md).
Brukes av validate_addon.py.

- U01 (feil): et element i en `widgets = { ... }`-liste har en feil som kan ses i koden: ukjent `type`, ukjent felt, et felt
  som ikke hører til typen, manglende `id` (alle unntatt `label` og `map`), manglende `text` (`label`, `button`), samme `id` to ganger,
  eller en `color` som ikke er `#rrggbb` / `#rrggbbaa` (samme regler som native/src/core/mod/ui/ui_window.cpp).
- U02 (advarsel): addonen åpner vinduer med knapper (`tnx.ui.open`), men lytter ikke på `ui_action`, så knappene gjør ingenting.
- U03 (advarsel): et felt har `notify = true`, men addonen lytter ikke på `ui_changed`, så endringen kommer aldri fram.
"""
import re

from validate_skjema import FARGE, _linje, _tabell, _toppfelt

TYPER = {"label", "button", "toggle", "slider", "choice", "text", "item", "map", "tabs", "list", "slots", "image", "graph", "canvas", "nodes", "catalog", "recipe"}
FELLES = {"type", "id", "text", "args", "inline", "tab"}
FELT = {"toggle", "slider", "choice", "text", "tabs", "list", "nodes"}  # kan ha notify
EGNE = {
    "label": {"color", "size"},
    "button": {"close", "enabled"},
    "toggle": {"value", "notify"},
    "slider": {"min", "max", "step", "value", "notify"},
    "choice": {"options", "value", "notify"},
    "text": {"value", "max_length", "placeholder", "notify", "lines", "mono"},
    "tabs": {"tabs", "value", "notify"},
    "list": {"rows", "height", "value", "search", "press", "placeholder", "notify", "cell"},
    "item": {"item", "count", "enabled"},
    "map": {"center", "radius", "size", "markers", "fog", "frame", "terrain", "curves", "press", "width"},
    "slots": {"size", "columns", "max", "can_take", "can_put", "accepts", "items", "inventory", "machine", "quick"},
    "image": {"image", "item", "width", "height"},
    "graph": {"series", "min", "max", "height"},
    "canvas": {"width", "height", "background", "shapes", "press", "drag"},
    "nodes": {"kinds", "types", "value", "height", "max_nodes", "notify"},
    "catalog": {"columns", "rows", "cell", "search", "filters"},
    "recipe": {"layout", "columns", "inputs", "outputs", "station", "time"},
}
ID = re.compile(r"[a-z0-9_]{1,32}")


def _elementer(t):
    """Tabellene på øverste nivå i en liste { {..}, {..} }: (startposisjon i t, innhold)."""
    ut, i = [], 0
    while i < len(t):
        if t[i] == "{":
            inn = _tabell(t, i)
            if inn is None:
                break
            ut.append((i, inn))
            i += len(inn) + 2
        else:
            i += 1
    return ut


def sjekk_lua(tekst, fil, f):
    """U01 for én Lua-fil. Gir True hvis filen åpner vinduer (til U02)."""
    if "tnx.ui.open" not in tekst:
        return False
    for m in re.finditer(r"\bwidgets\s*=\s*\{", tekst):
        liste = _tabell(tekst, m.end() - 1)
        if liste is None:
            continue
        sett = set()
        for pos, el in _elementer(liste):
            lin = _linje(tekst, m.end() + pos)
            felt = dict(_toppfelt(el))
            s = re.fullmatch(r"\"([^\"]*)\"", felt.get("type", ""))
            if not s:
                continue  # typen kommer fra en variabel: kan ikke sjekkes her
            typ = s.group(1)
            if typ not in TYPER:
                f.feil(fil, lin, "U01", f"ui.open: elementtypen \"{typ}\" finnes ikke (bruk {', '.join(sorted(TYPER))})")
                continue
            for navn in felt:
                if navn.startswith("_"):
                    continue
                if navn not in FELLES and navn not in EGNE[typ]:
                    alle = FELLES | set().union(*EGNE.values())
                    hvor = "hører ikke til en " + typ if navn in alle else "er ukjent"
                    f.feil(fil, lin, "U01", f"ui.open: feltet \"{navn}\" {hvor} (en {typ} har {', '.join(sorted(FELLES | EGNE[typ]))})")
            idv = re.fullmatch(r"\"([^\"]*)\"", felt.get("id", ""))
            if (typ not in ("label", "map", "image", "graph", "canvas") or felt.get("press") == "true" or felt.get("terrain") == "true") and "id" not in felt:
                f.feil(fil, lin, "U01", f"ui.open: en {typ} trenger \"id\" (små bokstaver, tall og _)")
            elif idv and not ID.fullmatch(idv.group(1)):
                f.feil(fil, lin, "U01", f"ui.open: id \"{idv.group(1)}\" må være 1-32 små bokstaver, tall og _")
            elif idv:
                if idv.group(1) in sett:
                    f.feil(fil, lin, "U01", f"ui.open: id \"{idv.group(1)}\" står to ganger i samme vindu")
                sett.add(idv.group(1))
            if typ in ("label", "button") and "text" not in felt:
                f.feil(fil, lin, "U01", f"ui.open: en {typ} trenger \"text\"")
            if typ == "tabs" and "tabs" not in felt:
                f.feil(fil, lin, "U01", "ui.open: et faneelement (tabs) trenger \"tabs\", en liste med 2-8 { id, text }")
            if typ == "tabs" and "tab" in felt:
                f.feil(fil, lin, "U01", "ui.open: faneelementet (tabs) kan ikke selv stå på en fane (\"tab\")")
            if typ == "graph" and "series" not in felt:
                f.feil(fil, lin, "U01", "ui.open: en graf (graph) trenger \"series\", en liste med 1-4 { values, color, text, kind }")
            if typ == "nodes" and "kinds" not in felt:
                f.feil(fil, lin, "U01", "ui.open: en nodeeditor (nodes) trenger \"kinds\", en liste med 1-128 { id, text, inputs, outputs, params }")
            if typ == "image" and ("image" in felt) == ("item" in felt):
                f.feil(fil, lin, "U01", "ui.open: et bilde (image) trenger nøyaktig én av \"image\" (tekstur-id) og \"item\" (gjenstand)")
            if typ == "slots" and "machine" in felt and any(k in felt for k in ("items", "max", "accepts", "inventory")):
                f.feil(fil, lin, "U01", "ui.open: slots bundet til en maskin (machine, API 1.100) fylles av motoren: ikke items, max, accepts eller inventory")
            if typ == "slots" and felt.get("inventory") == "true" and "accepts" not in felt:
                f.feil(fil, lin, "U01", "ui.open: slots med inventory = true trenger \"accepts\" (gjenstandene som vises)")
            c = re.fullmatch(r"\"([^\"]*)\"", felt.get("color", ""))
            if c and not FARGE.fullmatch(c.group(1)):
                f.feil(fil, lin, "U01", f"ui.open: color \"{c.group(1)}\" må være \"#rrggbb\" eller \"#rrggbbaa\"")
    return True


def har_notify(tekst):
    """Åpner filen vinduer med felt som har `notify = true`? (til U03)"""
    return "tnx.ui.open" in tekst and re.search(r"\bnotify\s*=\s*true\b", tekst) is not None


def sjekk_addon(åpner, lytter, f, notify_fil="", endret_lytter=True):
    """U02: vinduer uten noen som hører på knappene. U03: felt med notify uten noen som hører på ui_changed."""
    if notify_fil and not endret_lytter:
        f.advar(notify_fil, 0, "U03", "et felt i et vindu har notify = true, men addonen har ingen tnx.on(\"ui_changed\", ...); endringen kommer da aldri fram")
    if åpner and not lytter:
        f.advar(åpner, 0, "U02", "addonen åpner vinduer med tnx.ui.open, men har ingen tnx.on(\"ui_action\", ...); knappene gjør da ingenting")
