"""Addon-validatoren: effekter fra addons (fx.*, API 1.38, docs/Effekter-fra-addons.md). Brukes av validate_addon.py.

- F01 (feil): en effektbeskrivelse som står rett i koden (siste tabell i `tnx.fx.play(...)` / `tnx.fx.set(...)`, eller tilstandene i `fx = { ... }`
  i `register_machine`) har en feil som kan ses der: ukjent felt, `effect` som ikke finnes, tall utenfor grensene, `color` som ikke er
  `#rrggbb`, `rate`/`seconds`/`follow` i fx.play, `seconds`/`follow` i en maskin, en maskintilstand som ikke finnes, eller ingen av
  `effect`, `sound` og `light` (samme regler som native/src/core/mod/ui/fx.h).
- F02 (advarsel): `sound` i en effekt peker på en lyd-id som ikke finnes i addonens egen sounds.json (og ikke i en annen addon: da må
  den stå i depends). Basens lyder kan brukes fritt.
- Fra API 1.55 hører `model` (deler som beveger seg), `register_particle` og maskintilstanden `unloaded` med i F01 (samme regler som
  native/src/core/mod/ui/fx_parts.h), og
- F03 (feil): en modell, tekstur eller partikkeltype i addonens eget navnerom som effekten peker på, finnes ikke: `model.id` uten
  `models/<navn>.glb`, `texture` uten `textures/<navn>.png`, eller `effect = "mymod:x"` uten `register_particle` (motoren avviser dem
  når addonen lastes).
"""
import json
import re

from validate_skjema import _linje, _tabell, _toppfelt

EFFEKTER = {"sparks", "flame", "bubbles", "splash", "mist", "dust", "chips", "foam", "smoke", "smoke_thin"}
FELT = {"effect", "sound", "volume", "pitch", "muffle", "color", "end_color", "amount", "lifetime", "speed", "size", "gravity", "spread", "offset", "light", "model", "range", "rate", "seconds", "follow", "screen"}
SKJERM_FELT = {"text", "args", "face", "color", "background", "size", "width", "height", "align", "image", "item", "shapes", "pixels", "press"}  # image: API 1.183, shapes: punkt 593, item: punkt 808
DEL_FELT = {"id", "texture", "spin", "slide", "swing", "animation", "speed", "pivot", "offset", "turn", "scale", "follow_drive", "light"}
DEL_TALL = {"speed": (0, 8), "scale": (0.1, 4), "turn": (0, 3)}
BEVEGELSE = {"spin": ("rpm", -600, 600), "slide": ("distance", -2, 2), "swing": ("degrees", 0, 180)}
PARTIKKEL_FELT = {"id", "texture", "frames", "amount", "lifetime", "speed", "spread", "gravity", "size", "color", "end_color", "alpha", "additive", "drag", "rotate", "grow", "area"}
PARTIKKEL_TALL = {"amount": (1, 64), "frames": (1, 16), "lifetime": (0.1, 5), "speed": (0, 20), "size": (0.02, 2), "gravity": (-30, 30), "spread": (0, 180),
                  "alpha": (0, 1), "drag": (0, 20), "rotate": (0, 720), "grow": (0, 8), "area": (0, 2)}
TALL = {"volume": (0, 4), "pitch": (0.25, 4), "amount": (1, 64), "lifetime": (0.1, 5), "speed": (0, 20), "size": (0.02, 2), "gravity": (-30, 30), "spread": (0, 180),
        "range": (4, 96), "rate": (0.2, 10), "seconds": (0, 3600)}
LYS_TALL = {"energy": (0.1, 4), "range": (1, 12), "flicker": (0, 1)}
TILSTANDER = {"off", "unformed", "idle", "unloaded", "working", "blocked", "unpowered"}
FARGE = re.compile(r"#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})")
STR = re.compile(r"\"([^\"]*)\"")


def _tall(v):
    try:
        return float(v)
    except ValueError:
        return None


class Eiendeler:
    """Det addonen selv har som en effekt kan peke på: modeller (models/), teksturer (textures/) og partikkeltyper (register_particle)."""

    def __init__(self, modid="", filer=(), partikler=()):
        self.modid = modid
        self.modeller = {f"{modid}:{f.rsplit('/', 1)[-1][:-4]}" for f in filer if f.startswith("models/") and f.endswith(".glb")}
        self.teksturer = {f"{modid}:{f.rsplit('/', 1)[-1][:-4]}" for f in filer if f.startswith("textures/") and f.endswith(".png")}
        self.partikler = set(partikler)

    def egen(self, ident):
        return bool(self.modid) and ident.startswith(self.modid + ":")


def partikkel_ider(tekster):
    """Id-ene i alle `tnx.register_particle({ id = "..." })` i addonens Lua-filer."""
    ut = set()
    for tekst in tekster:
        for m in re.finditer(r"\bregister_particle\(\s*\{", tekst):
            inn = _tabell(tekst, m.end() - 1)
            for navn, v in _toppfelt(inn or ""):
                s = STR.fullmatch(v)
                if navn == "id" and s:
                    ut.add(s.group(1))
    return ut


def _elementer(t):
    """Elementene på øverste nivå i en Lua-tabell (adskilt med komma utenfor klammer)."""
    ut, dybde, start = [], 0, 0
    for i, c in enumerate(t):
        if c in "{([":
            dybde += 1
        elif c in "})]":
            dybde -= 1
        elif c == "," and dybde == 0:
            ut.append(t[start:i].strip())
            start = i + 1
    ut.append(t[start:].strip())
    return [e for e in ut if e]


def _del(felt, art, fil, lin, f, eid):
    """Én del av `model`."""
    d = dict(felt)
    for navn in d:
        if not navn.startswith("_") and navn not in DEL_FELT:
            f.feil(fil, lin, "F01", f"fx: model.{navn} er ukjent (bruk {', '.join(sorted(DEL_FELT))})")
    if "id" not in d:
        f.feil(fil, lin, "F01", "fx: en del i model må ha id (som \"mymod:vifte\", models/vifte.glb i addonen)")
    for navn, hva, sett in (("id", "modellen", "modeller"), ("texture", "teksturen", "teksturer")):
        m = STR.fullmatch(d.get(navn, ""))
        if m and eid is not None and eid.egen(m.group(1)) and m.group(1) not in getattr(eid, sett):
            mappe, ende = ("models", "glb") if navn == "id" else ("textures", "png")
            f.feil(fil, lin, "F03", f"fx: {hva} \"{m.group(1)}\" finnes ikke (legg {m.group(1).split(':', 1)[1]}.{ende} i addonens {mappe}/)")
    for navn, (lo, hi) in DEL_TALL.items():
        v = _tall(d.get(navn, ""))
        if v is not None and (not lo <= v <= hi or (navn == "turn" and v != int(v))):
            f.feil(fil, lin, "F01", f"fx: model.{navn} må være fra {lo} til {hi}")
    for navn, (mengde, lo, hi) in BEVEGELSE.items():
        if not d.get(navn, "").startswith("{"):
            continue
        inn = dict(_toppfelt(_tabell(d[navn], 0) or ""))
        for k in inn:
            if not k.startswith("_") and k not in ({"axis", mengde} | ({"seconds"} if navn != "spin" else set())):
                f.feil(fil, lin, "F01", f"fx: model.{navn}.{k} er ukjent (bruk axis, {mengde}{'' if navn == 'spin' else ', seconds'})")
        m = STR.fullmatch(inn.get("axis", ""))
        if m and m.group(1) not in ("x", "y", "z"):
            f.feil(fil, lin, "F01", f"fx: model.{navn}.axis må være \"x\", \"y\" eller \"z\"")
        if mengde not in inn:
            f.feil(fil, lin, "F01", f"fx: model.{navn} må ha {mengde}")
        v = _tall(inn.get(mengde, ""))
        if v is not None and not lo <= v <= hi:
            f.feil(fil, lin, "F01", f"fx: model.{navn}.{mengde} må være fra {lo} til {hi}")
        v = _tall(inn.get("seconds", ""))
        if v is not None and not 0.1 <= v <= 60:
            f.feil(fil, lin, "F01", f"fx: model.{navn}.seconds må være fra 0.1 til 60")
    if d.get("follow_drive") == "true" and art != "maskin":
        f.feil(fil, lin, "F01", "fx: model.follow_drive virker bare i maskineffekter (fx i register_machine)")


def _modell(verdi, art, fil, lin, f, eid):
    """`model`: én del eller en liste av høyst fire."""
    if art == "play":
        f.feil(fil, lin, "F01", "fx: \"model\" virker bare i fx.set og i maskineffekter (en modell blir stående; fx.play skjer én gang)")
    if not verdi.startswith("{"):
        if STR.fullmatch(verdi):
            f.feil(fil, lin, "F01", "fx: model må være en tabell som { id = \"mymod:vifte\", spin = { axis = \"y\", rpm = 60 } }")
        return
    inn = _tabell(verdi, 0) or ""
    felt = _toppfelt(inn)
    if any(n == "id" for n, _ in felt) or not [e for e in _elementer(inn) if e.startswith("{")]:
        _del(felt, art, fil, lin, f, eid)
        return
    deler = [e for e in _elementer(inn) if e.startswith("{")]
    if len(deler) > 4:
        f.feil(fil, lin, "F01", "fx: høyst 4 deler i model")
    for e in deler:
        _del(_toppfelt(_tabell(e, 0) or ""), art, fil, lin, f, eid)


def _partikkel(felt, fil, lin, f, eid):
    """Beskrivelsen i register_particle."""
    d = dict(felt)
    for navn in d:
        if not navn.startswith("_") and navn not in PARTIKKEL_FELT:
            f.feil(fil, lin, "F01", f"register_particle: feltet \"{navn}\" er ukjent (bruk {', '.join(sorted(PARTIKKEL_FELT))})")
    m = STR.fullmatch(d.get("id", ""))
    if "id" not in d or (m and eid is not None and eid.modid and not eid.egen(m.group(1))):
        f.feil(fil, lin, "F01", f"register_particle: id må stå i addonens eget navnerom (som \"{eid.modid if eid else 'mymod'}:royk\")")
    tex = STR.fullmatch(d.get("texture", d.get("id", "")))
    if tex and eid is not None and eid.egen(tex.group(1)) and tex.group(1) not in eid.teksturer:
        f.feil(fil, lin, "F03", f"register_particle: teksturen \"{tex.group(1)}\" finnes ikke (legg {tex.group(1).split(':', 1)[1]}.png i addonens textures/, eller pek på en annen med texture)")
    for navn, (lo, hi) in PARTIKKEL_TALL.items():
        v = _tall(d.get(navn, ""))
        if v is not None and (not lo <= v <= hi or (navn in ("amount", "frames") and v != int(v))):
            f.feil(fil, lin, "F01", f"register_particle: {navn} må være fra {lo} til {hi}")
    for navn in ("color", "end_color"):
        m = STR.fullmatch(d.get(navn, ""))
        if m and not FARGE.fullmatch(m.group(1)):
            f.feil(fil, lin, "F01", f"register_particle: {navn} \"{m.group(1)}\" må være \"#rrggbb\"")


def _def(felt, art, fil, lin, f, lyder, eid=None):
    """Sjekker én beskrivelse (felt = [(navn, verdi)]). art: play, set eller maskin."""
    d = dict(felt)
    for navn in d:
        if navn.startswith("_"):
            continue
        if navn not in FELT:
            f.feil(fil, lin, "F01", f"fx: feltet \"{navn}\" er ukjent (bruk {', '.join(sorted(FELT))})")
    if art != "set" and "follow" in d:
        f.feil(fil, lin, "F01", "fx: \"follow\" virker bare i fx.set")
    if art == "play" and ("rate" in d or "seconds" in d):
        f.feil(fil, lin, "F01", "fx: \"rate\" og \"seconds\" virker bare i fx.set og i maskineffekter (fx.play skjer én gang)")
    if art == "maskin" and "seconds" in d:
        f.feil(fil, lin, "F01", "fx: \"seconds\" virker ikke i maskineffekter (de varer så lenge tilstanden)")
    if "effect" in d:
        m = STR.fullmatch(d["effect"])
        if m and ":" in m.group(1):
            if eid is not None and eid.egen(m.group(1)) and m.group(1) not in eid.partikler:
                f.feil(fil, lin, "F03", f"fx: partikkeltypen \"{m.group(1)}\" er ikke registrert (kall tnx.register_particle først)")
        elif m and m.group(1) not in EFFEKTER:
            f.feil(fil, lin, "F01", f"fx: effekten \"{m.group(1)}\" finnes ikke (bruk {', '.join(sorted(EFFEKTER))}, eller en egen type fra register_particle som \"mymod:royk\")")
    if "model" in d:
        _modell(d["model"], art, fil, lin, f, eid)
    if "screen" in d:  # API 1.117: en skjerm på en side av blokka
        if art == "play":
            f.feil(fil, lin, "F01", "fx: \"screen\" virker bare i fx.set og i maskineffekter (en skjerm blir stående; fx.play skjer én gang)")
        if d["screen"].startswith("{"):
            sk = dict(_toppfelt(_tabell(d["screen"], 0) or ""))
            for k in sk:
                if not k.startswith("_") and k not in SKJERM_FELT:
                    f.feil(fil, lin, "F01", f"fx: screen.{k} er ukjent (bruk {', '.join(sorted(SKJERM_FELT))})")
            if not any(k in sk for k in ("text", "shapes", "image", "item")):
                f.feil(fil, lin, "F01", "fx: screen trenger \"text\", \"shapes\", \"image\" eller \"item\"")
            m = STR.fullmatch(sk.get("face", ""))
            if m and m.group(1) not in ("north", "east", "south", "west", "up", "down"):
                f.feil(fil, lin, "F01", "fx: screen.face må være north, east, south, west, up eller down")
    for navn, (lo, hi) in TALL.items():
        if navn in d:
            v = _tall(d[navn])
            if v is not None and not lo <= v <= hi:
                f.feil(fil, lin, "F01", f"fx: {navn} må være fra {lo} til {hi}")
            if navn == "amount" and v is not None and v != int(v):
                f.feil(fil, lin, "F01", "fx: amount må være et helt tall")
    for navn in ("color", "end_color"):
        if navn in d:
            m = STR.fullmatch(d[navn])
            if m and not FARGE.fullmatch(m.group(1)):
                f.feil(fil, lin, "F01", f"fx: {navn} \"{m.group(1)}\" må være \"#rrggbb\"")
    if d.get("light", "").startswith("{"):
        inn = _toppfelt(_tabell(d["light"], 0) or "")
        for navn, v in inn:
            if navn == "color":
                m = STR.fullmatch(v)
                if m and not FARGE.fullmatch(m.group(1)):
                    f.feil(fil, lin, "F01", f"fx: light.color \"{m.group(1)}\" må være \"#rrggbb\"")
            elif navn in LYS_TALL:
                t = _tall(v)
                if t is not None and not LYS_TALL[navn][0] <= t <= LYS_TALL[navn][1]:
                    f.feil(fil, lin, "F01", f"fx: light.{navn} må være fra {LYS_TALL[navn][0]} til {LYS_TALL[navn][1]}")
            elif not navn.startswith("_"):
                f.feil(fil, lin, "F01", f"fx: light.{navn} er ukjent (bruk color, energy, range, flicker)")
    if not ({"effect", "sound", "light", "model", "screen"} & set(d)):
        f.feil(fil, lin, "F01", "fx: gi minst én av effect, sound, light, model og screen")
    if "sound" in d and lyder is not None:
        m = STR.fullmatch(d["sound"])
        if m and m.group(1) not in lyder:
            f.advar(fil, lin, "F02", f"fx: lyden \"{m.group(1)}\" står ikke i addonens sounds.json (en lyd fra basen eller en avhengighet er greit)")


def _kall_siste_tabell(tekst, start):
    """Siste argument (en tabell) i kallet som har åpningsparentesen rett før `start`, og posisjonen dens, eller None."""
    dybde, i, slutt = 1, start, None
    while i < len(tekst):
        c = tekst[i]
        if c == '"':
            j = tekst.find('"', i + 1)
            i = (j if j >= 0 else len(tekst)) + 1
            continue
        if c in "({[":
            dybde += 1
        elif c in ")}]":
            dybde -= 1
            if dybde == 0:
                slutt = i
                break
        i += 1
    if slutt is None:
        return None
    arg = 0
    dybde = 0
    siste = start
    for i in range(start, slutt):
        c = tekst[i]
        if c in "({[":
            dybde += 1
        elif c in ")}]":
            dybde -= 1
        elif c == "," and dybde == 0:
            siste = i + 1
    t = tekst[siste:slutt].lstrip()
    if t.startswith("{"):
        return siste + (len(tekst[siste:slutt]) - len(t))
    return None


def sjekk_lua(tekst, fil, f, lyder=None, eid=None):
    """F01, F02 og F03 for én Lua-fil. Gir True hvis filen bruker effekter. `eid` (Eiendeler) er det addonen selv har."""
    brukt = False
    for m in re.finditer(r"\bregister_particle\(\s*\{", tekst):
        brukt = True
        inn = _tabell(tekst, m.end() - 1)
        if inn is not None:
            _partikkel(_toppfelt(inn), fil, _linje(tekst, m.start()), f, eid)
    for m in re.finditer(r"\btnx\.fx\.(play|set)\(", tekst):
        brukt = True
        pos = _kall_siste_tabell(tekst, m.end())
        if pos is None:
            continue
        inn = _tabell(tekst, pos)
        if inn is not None:
            _def(_toppfelt(inn), m.group(1), fil, _linje(tekst, pos), f, lyder, eid)
    if "register_machine" in tekst:
        # Egne tilstander (API 1.114): `states = { "fault", ... }` i samme fil teller som gyldige fx-nøkler.
        egne = set()
        for m in re.finditer(r"\bstates\s*=\s*\{", tekst):
            liste = _tabell(tekst, m.end() - 1)
            if liste is not None:
                egne.update(re.findall(r"[\"']([a-z0-9_]+)[\"']", liste))
        for m in re.finditer(r"\bfx\s*=\s*\{", tekst):
            brukt = True
            liste = _tabell(tekst, m.end() - 1)
            if liste is None:
                continue
            lin = _linje(tekst, m.end())
            for stat, v in _toppfelt(liste):
                if stat.startswith("_"):
                    continue
                if stat not in TILSTANDER and stat not in egne:
                    f.feil(fil, lin, "F01", f"fx: \"{stat}\" er ikke en maskintilstand (bruk {', '.join(sorted(TILSTANDER))} eller en i states)")
                    continue
                inn = _tabell(v, 0) if v.startswith("{") else None
                if inn is not None:
                    _def(_toppfelt(inn), "maskin", fil, lin, f, lyder, eid)
    return brukt


def lyd_ider(rot, modid, filer):
    """Lyd-id-ene addonen selv har i sounds.json (None hvis filen ikke finnes)."""
    if "sounds.json" not in filer:
        return None
    try:
        d = json.loads((rot / "sounds.json").read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return None
    s = d.get("sounds") if isinstance(d, dict) else None
    return set(s) if isinstance(s, dict) else set()
