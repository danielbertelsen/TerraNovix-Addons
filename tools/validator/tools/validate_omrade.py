"""Addon-validatoren: områder med eier, roller og rettigheter (areas.*, API 1.37, docs/Omrader.md). Brukes av validate_addon.py.

- O01 (feil): en `tnx.areas.create(...)` eller `tnx.areas.update(...)` med en tabell som har en feil som kan ses i koden:
  ukjent felt, `from`/`to` mangler i `create` (uten `world`, API 1.137), både `world` og `from`/`to`, en rettighet i `protect`, `everyone` eller `roles` som ikke er små bokstaver, tall,
  `_` og `:` (`*` går bare i en rolle), eller rollen `owner` (den har alltid alt og kan ikke endres). Samme regler som
  native/src/core/mod/world/areas.cpp.
"""
import re

from validate_skjema import _linje, _tabell, _toppfelt

FELT = {"name", "name_key", "from", "to", "world", "protect", "everyone", "roles", "members", "priority", "data"}
RETT = re.compile(r"[a-z0-9_:]{1,64}")


def _kall(tekst, start):
    """Den første { ... }-tabellen på øverste nivå i parentesen som starter rett før `start` (argumentet etter eieren/id-en)."""
    dybde, i = 0, start
    while i < len(tekst):
        c = tekst[i]
        if c == "(":
            dybde += 1
        elif c == ")":
            if dybde == 0:
                return None
            dybde -= 1
        elif c == "{" and dybde == 0:
            return i
        elif c == '"' or c == "'":
            j = tekst.find(c, i + 1)
            i = j if j > 0 else len(tekst)
        i += 1
    return None


def _rettigheter(felt, fil, lin, hva, f, stjerne):
    for r in re.findall(r"\"([^\"]*)\"", felt):
        if r == "*" and stjerne:
            continue
        if not RETT.fullmatch(r):
            f.feil(fil, lin, "O01", f"{hva}: rettigheten \"{r}\" må være små bokstaver, tall, _ og : (som \"build\" eller \"mymod:sell\")")


def sjekk_lua(tekst, fil, f):
    """O01 for én Lua-fil."""
    for m in re.finditer(r"\bareas\.(create|update)\s*\(", tekst):
        slutt = _kall(tekst, m.end())
        if slutt is None:
            continue
        t = _tabell(tekst, slutt)
        if t is None:
            continue
        lin = _linje(tekst, slutt)
        hva = "areas." + m.group(1)
        felt = dict(_toppfelt(t))
        for navn in felt:
            if navn not in FELT and not navn.startswith("_"):
                f.feil(fil, lin, "O01", f"{hva}: feltet \"{navn}\" er ukjent (kjente: {', '.join(sorted(FELT))})")
        if "world" in felt and ("from" in felt or "to" in felt):
            f.feil(fil, lin, "O01", f"{hva}: gi enten \"world\" (hele verdenen, API 1.137) eller \"from\" og \"to\"")
        elif m.group(1) == "create" and "world" not in felt:
            for n in ("from", "to"):
                if n not in felt:
                    f.feil(fil, lin, "O01", f"{hva}: \"{n}\" mangler (to hjørner { '{ x, y, z }' }, eller world = id for hele verdenen)")
        for n in ("protect", "everyone"):
            if n in felt:
                _rettigheter(felt[n], fil, lin, hva, f, False)
        if "roles" in felt:
            roller = _tabell(felt["roles"], 0) if felt["roles"].strip().startswith("{") else None
            for navn, verdi in _toppfelt(roller or ""):
                if navn == "owner":
                    f.feil(fil, lin, "O01", f"{hva}: rollen \"owner\" har alltid alle rettigheter og kan ikke endres")
                _rettigheter(verdi, fil, lin, hva, f, True)
