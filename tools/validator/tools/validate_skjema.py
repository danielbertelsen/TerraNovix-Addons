"""Sjekker for innstillinger og HUD i en addon (API 1.33, docs/HUD-og-innstillinger.md). Brukes av tools/validate_addon.py.

- M14 (feil): en rad i `settings` eller `world_options` i mod.json følger ikke skjemaet (samme regler som
  native/src/core/mod/base/addon_settings.cpp; spillet hopper over slike rader, så innstillingen finnes ikke).
- M15 (advarsel): Lua kaller `tnx.settings.get("navn")` med en id som ikke står i `settings` eller `world_options`.
- H01 (feil): `tnx.hud.set(...)` har en kjent feil i definisjonen som kan ses i koden: ukjent felt, ukjent `type` eller
  `anchor`, eller en `color` som ikke er `#rrggbb` / `#rrggbbaa`.
- S04 (tips): språknøkkelen `setting.<id>.label` mangler for en innstilling.
"""
import re

TYPER = ("toggle", "slider", "choice")
ID = re.compile(r"[a-z0-9_]{1,48}")
HUD_FELT = {"type", "text", "args", "value", "max", "color", "anchor", "order", "seconds", "size", "width", "height", "item", "image", "center", "radius", "markers", "terrain", "fog", "curves", "panel"}
HUD_TYPER = {"text", "bar", "icon", "image", "map"}  # icon, image og map fra API 1.117
HUD_ANKER = {"top_left", "top", "top_right", "left", "right", "bottom_left", "bottom_right"}
FARGE = re.compile(r"#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})")


def _tall(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def _rad_feil(r):
    """Hvorfor en rad ikke er gyldig, eller None."""
    if not isinstance(r, dict):
        return "er ikke et objekt"
    if not isinstance(r.get("id"), str) or not ID.fullmatch(r["id"]):
        return "trenger \"id\" med små bokstaver, tall og _ (høyst 48 tegn)"
    t = r.get("type")
    if t not in TYPER:
        return "\"type\" må være toggle, slider eller choice"
    if "default" not in r:
        return "mangler \"default\""
    d = r["default"]
    if t == "toggle" and not isinstance(d, bool):
        return "\"default\" for en toggle må være true eller false"
    if t == "slider":
        if not (_tall(r.get("min")) and _tall(r.get("max"))) or r["max"] <= r["min"]:
            return "en slider trenger tallene \"min\" og \"max\", med max over min"
        if not _tall(d):
            return "\"default\" for en slider må være et tall"
        if "step" in r and (not _tall(r["step"]) or r["step"] < 0):
            return "\"step\" må være et tall fra 0"
    if t == "choice":
        o = r.get("options")
        if not isinstance(o, list) or not o:
            return "en choice trenger en liste \"options\" med { \"value\": ... }"
        verdier = []
        for x in o:
            if not isinstance(x, dict) or not isinstance(x.get("value"), (str, int, float, bool)):
                return "hver oppføring i \"options\" trenger \"value\" (tekst, tall eller true/false)"
            verdier.append(x["value"])
        if d not in verdier:
            return "\"default\" er ikke et av valgene i \"options\""
    return None


def sjekk_mod_json(mj, mf, f):
    """M14. Gir alle gyldige id-er (settings og world_options)."""
    ider = []
    for nøkkel in ("settings", "world_options"):
        rader = mj.get(nøkkel)
        if rader is None:
            continue
        if not isinstance(rader, list):
            f.feil(mf, 0, "M14", f"\"{nøkkel}\" må være en liste med innstillinger")
            continue
        for i, r in enumerate(rader, 1):
            hvorfor = _rad_feil(r)
            if hvorfor:
                f.feil(mf, 0, "M14", f"{nøkkel} nr. {i} {hvorfor} (spillet hopper over den)")
            elif r["id"] in ider:
                f.feil(mf, 0, "M14", f"id-en \"{r['id']}\" brukes to ganger i settings/world_options (bare den første gjelder)")
            else:
                ider.append(r["id"])
            if nøkkel == "world_options" and isinstance(r, dict) and "tab" in r and r["tab"] not in ("general", "advanced", "addons"):
                f.feil(mf, 0, "M14", f"world_options nr. {i}: \"tab\" må være general, advanced eller addons")
    if len(ider) > 64:
        f.feil(mf, 0, "M14", "høyst 64 innstillinger per addon")
    return ider


def _linje(tekst, pos):
    return tekst.count("\n", 0, pos) + 1


def _tabell(tekst, start):
    """Teksten i { ... } som starter på `start` (med nøstede klammer), eller None."""
    if start >= len(tekst) or tekst[start] != "{":
        return None
    dybde = 0
    for i in range(start, len(tekst)):
        if tekst[i] == "{":
            dybde += 1
        elif tekst[i] == "}":
            dybde -= 1
            if dybde == 0:
                return tekst[start + 1:i]
    return None


def _toppfelt(t):
    """Feltnavn og verdier på øverste nivå i en Lua-tabell (enkelt: navn = verdi, adskilt med komma utenfor klammer)."""
    ut, dybde, start = [], 0, 0
    deler = []
    for i, c in enumerate(t):
        if c in "{([":
            dybde += 1
        elif c in "})]":
            dybde -= 1
        elif c == "," and dybde == 0:
            deler.append(t[start:i])
            start = i + 1
    deler.append(t[start:])
    for d in deler:
        m = re.match(r"\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$", d, re.S)
        if m:
            ut.append((m.group(1), m.group(2).strip()))
    return ut


def sjekk_lua(tekst, fil, ider, f):
    """M15 og H01 for én Lua-fil."""
    for m in re.finditer(r"tnx\.settings\.get\(\s*\"([^\"]*)\"", tekst):
        if m.group(1) not in ider:
            kjente = ", ".join(ider) if ider else "ingen"
            f.advar(fil, _linje(tekst, m.start()), "M15", f"settings.get(\"{m.group(1)}\"): addonen har ingen innstilling med den id-en i mod.json (kjente: {kjente}); den gir nil")
    for m in re.finditer(r"tnx\.hud\.set\(", tekst):
        # Tredje argument: finn første { etter to komma på øverste nivå.
        i, dybde, komma = m.end(), 0, 0
        while i < len(tekst) and komma < 2:
            c = tekst[i]
            if c in "({[":
                dybde += 1
            elif c in ")}]":
                if dybde == 0:
                    break
                dybde -= 1
            elif c == "," and dybde == 0:
                komma += 1
            i += 1
        while i < len(tekst) and tekst[i] in " \t\r\n":
            i += 1
        t = _tabell(tekst, i)
        if t is None:
            continue
        lin = _linje(tekst, m.start())
        for navn, verdi in _toppfelt(t):
            if navn not in HUD_FELT:
                f.feil(fil, lin, "H01", f"hud.set: ukjent felt \"{navn}\" (kjente: {', '.join(sorted(HUD_FELT))})")
                continue
            s = re.fullmatch(r"\"([^\"]*)\"", verdi)
            if not s:
                continue
            if navn == "type" and s.group(1) not in HUD_TYPER:
                f.feil(fil, lin, "H01", f"hud.set: type \"{s.group(1)}\" finnes ikke (bruk {', '.join(sorted(HUD_TYPER))})")
            if navn == "anchor" and s.group(1) not in HUD_ANKER:
                f.feil(fil, lin, "H01", f"hud.set: anchor \"{s.group(1)}\" finnes ikke (bruk {', '.join(sorted(HUD_ANKER))})")
            if navn == "color" and not FARGE.fullmatch(s.group(1)):
                f.feil(fil, lin, "H01", f"hud.set: color \"{s.group(1)}\" må være \"#rrggbb\" eller \"#rrggbbaa\"")


def sjekk_lang(språk_flat, ider, f):
    """S04: hver innstilling bør ha setting.<id>.label i språkfilene."""
    for p, s in språk_flat.items():
        mangler = [i for i in ider if f"setting.{i}.label" not in s]
        if mangler:
            f.info(p, 0, "S04", f"mangler setting.<id>.label for {', '.join(mangler[:4])} (menyen viser da id-en)")
