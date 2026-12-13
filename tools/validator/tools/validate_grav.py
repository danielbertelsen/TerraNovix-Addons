"""Addon-validatoren: maskinell graving (world.dig, world.can_dig, API 1.40, docs/Maskinell-graving.md). Brukes av validate_addon.py.

- G01 (feil): valgene i en `tnx.world.dig(...)` eller `tnx.world.can_dig(...)` som står rett i koden har en feil som kan ses der:
  ukjent felt (kjente: into, tool, tier, as, tag), `into` mangler, `into` er en tekst som ikke er "drop", `tier` uten `tool`,
  eller `tier` som ikke er et helt tall fra 0 til 5. Samme regler som native/src/core/mod/api/api_dig.cpp.
"""
import re

from validate_skjema import _linje, _tabell, _toppfelt

FELT = {"into", "tool", "tier", "as", "tag"}


def _argumenter(tekst, start):
    """Argumentene (tekst) på øverste nivå i parentesen som starter rett før `start`, og posisjonen til hvert, eller None."""
    dybde, i, fra, ut = 0, start, start, []
    while i < len(tekst):
        c = tekst[i]
        if c in "({[":
            dybde += 1
        elif c in ")}]":
            if dybde == 0:
                ut.append((tekst[fra:i], fra))
                return ut
            dybde -= 1
        elif c == "," and dybde == 0:
            ut.append((tekst[fra:i], fra))
            fra = i + 1
        elif c == '"' or c == "'":
            j = tekst.find(c, i + 1)
            i = j if j > 0 else len(tekst)
        i += 1
    return None


def sjekk_lua(tekst, fil, f):
    """G01 for én Lua-fil."""
    for m in re.finditer(r"\bworld\.(dig|can_dig)\s*\(", tekst):
        args = _argumenter(tekst, m.end())
        if not args:
            continue
        # world.dig({ x, y, z }, valg) eller world.dig(x, y, z, valg)
        nr = 3 if len(args) >= 4 else 1
        if len(args) <= nr or len(args) == 3:
            f.feil(fil, _linje(tekst, m.start()), "G01", f"world.{m.group(1)}: valgene mangler (minst {{ into = {{ x, y, z }} }} eller {{ into = \"drop\" }})")
            continue
        verdi, pos = args[nr]
        start = pos + len(verdi) - len(verdi.lstrip())
        t = _tabell(tekst, start)
        if t is None:
            continue  # en variabel: kan ikke ses her
        lin = _linje(tekst, start)
        hva = "world." + m.group(1)
        felt = dict(_toppfelt(t))
        for navn in felt:
            if navn not in FELT and not navn.startswith("_"):
                f.feil(fil, lin, "G01", f"{hva}: feltet \"{navn}\" er ukjent (kjente: {', '.join(sorted(FELT))})")
        if "into" not in felt:
            f.feil(fil, lin, "G01", f"{hva}: \"into\" mangler (et lager {{ x, y, z }} eller \"drop\")")
        else:
            v = felt["into"].strip()
            if v[:1] in "\"'" and v.strip("\"'") != "drop":
                f.feil(fil, lin, "G01", f"{hva}: \"into\" er en tekst, men bare \"drop\" er lov (ellers en posisjon {{ x, y, z }})")
        if "tier" in felt:
            if "tool" not in felt:
                f.feil(fil, lin, "G01", f"{hva}: \"tier\" trenger \"tool\" (verktøytypen, for eksempel \"pickaxe\")")
            v = felt["tier"].strip()
            if re.fullmatch(r"-?\d+(\.\d+)?", v) and (float(v) != int(float(v)) or not 0 <= float(v) <= 5):
                f.feil(fil, lin, "G01", f"{hva}: \"tier\" må være et helt tall fra 0 til 5")
