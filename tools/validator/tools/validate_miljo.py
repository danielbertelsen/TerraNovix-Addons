"""Addon-validatoren: miljøtjenesten (calendar.*, wind.*, climate.*, register_dimension `climate`, API 1.46, docs/Miljo.md). Brukes av validate_addon.py.

- E01 (feil): valgene i et kall som står rett i koden har en feil som kan ses der. `tnx.wind.set({ ... })`: ukjent felt (kjente: strength, speed, direction,
  seconds), ingen av strength, speed og direction, strength utenfor 0-1, speed utenfor 0-60, seconds utenfor 1-86400. `tnx.climate.add_source(id, x, y, z, { ... })` (radiation og save fra API 1.120): ukjent felt
  (kjente: delta, radius, flat, seconds), delta mangler eller er utenfor -200 til 200, radius utenfor 1-64. `tnx.calendar.set_time(n)` utenfor 0-24 og
  `tnx.calendar.set_speed(n)` utenfor 0-10. I `register_dimension`: `climate` uten `temperature`. I `register_climate` (punkt 641): `precipitation` utenfor 0-1,5 og `wind`
  utenfor 0-3. `register_wind_effect`: tall utenfor grensene. `register_weather`: `precip` som ikke er "rain" eller "none". Samme regler som native/src/core/mod/api/api_environment.cpp og api_register_data.cpp.
"""
import re

from validate_grav import _argumenter
from validate_skjema import _linje, _tabell, _toppfelt

TALL = re.compile(r"-?\d+(\.\d+)?")


def _tall(v):
    v = v.strip()
    return float(v) if TALL.fullmatch(v) else None


def _felt(tekst, args, nr):
    """Tabellen i argument `nr` som feltnavn -> tekst, eller (None, linje) når det ikke er en tabell rett i koden."""
    if len(args) <= nr:
        return None, 0
    verdi, pos = args[nr]
    start = pos + len(verdi) - len(verdi.lstrip())
    t = _tabell(tekst, start)
    if t is None:
        return None, 0
    return dict(_toppfelt(t)), _linje(tekst, start)


def _grense(f, fil, lin, hva, felt, navn, lo, hi, tekst_lo_hi):
    if navn not in felt:
        return
    v = _tall(felt[navn])
    if v is not None and not lo <= v <= hi:
        f.feil(fil, lin, "E01", f"{hva}: \"{navn}\" må være {tekst_lo_hi}")


def sjekk_lua(tekst, fil, f):
    """E01 for én Lua-fil."""
    for m in re.finditer(r"\bwind\.set\s*\(", tekst):
        args = _argumenter(tekst, m.end())
        felt, lin = _felt(tekst, args or [], 0)
        if felt is None:
            continue
        for navn in felt:
            if navn not in {"strength", "speed", "direction", "seconds"} and not navn.startswith("_"):
                f.feil(fil, lin, "E01", f"wind.set: feltet \"{navn}\" er ukjent (kjente: strength, speed, direction, seconds)")
        if not {"strength", "speed", "direction"} & set(felt):
            f.feil(fil, lin, "E01", "wind.set: gi strength, speed eller direction")
        _grense(f, fil, lin, "wind.set", felt, "strength", 0, 1, "et tall fra 0 til 1")
        _grense(f, fil, lin, "wind.set", felt, "speed", 0, 60, "et tall fra 0 til 60 (m/s)")
        _grense(f, fil, lin, "wind.set", felt, "seconds", 1, 86400, "et tall fra 1 til 86400")
    for m in re.finditer(r"\bclimate\.add_source\s*\(", tekst):
        args = _argumenter(tekst, m.end())
        if not args:
            continue
        felt, lin = _felt(tekst, args, 4 if len(args) >= 5 else 2)  # (id, x, y, z, valg) eller (id, { x, y, z }, valg)
        if felt is None:
            continue
        for navn in felt:
            if navn not in {"delta", "radiation", "radius", "flat", "seconds", "save"} and not navn.startswith("_"):
                f.feil(fil, lin, "E01", f"climate.add_source: feltet \"{navn}\" er ukjent (kjente: delta, radiation, radius, flat, seconds, save)")
        if "delta" not in felt and "radiation" not in felt:  # API 1.120: en strålekilde trenger ikke delta
            f.feil(fil, lin, "E01", "climate.add_source: \"delta\" (grader, -200 til 200) eller \"radiation\" (0 til 10000) mangler")
        _grense(f, fil, lin, "climate.add_source", felt, "radiation", 0, 10000, "et tall fra 0 til 10000")
        _grense(f, fil, lin, "climate.add_source", felt, "delta", -200, 200, "et tall fra -200 til 200")
        _grense(f, fil, lin, "climate.add_source", felt, "radius", 1, 64, "et tall fra 1 til 64")
    for navn, lo, hi in (("set_time", 0, 24), ("set_speed", 0, 10)):
        for m in re.finditer(r"\bcalendar\." + navn + r"\s*\(", tekst):
            args = _argumenter(tekst, m.end())
            v = _tall(args[0][0]) if args else None
            if v is not None and not lo <= v <= hi:
                f.feil(fil, _linje(tekst, m.start()), "E01", f"calendar.{navn}: tallet må være fra {lo} til {hi}")
    for m in re.finditer(r"\bregister_climate\s*\(", tekst):
        felt, lin = _felt(tekst, _argumenter(tekst, m.end()) or [], 0)
        _grense(f, fil, lin, "register_climate", felt or {}, "precipitation", 0, 1.5, "et tall fra 0 (det faller aldri noe) til 1,5")
        _grense(f, fil, lin, "register_climate", felt or {}, "wind", 0, 3, "et tall fra 0 til 3 (1 er åpent land)")
    for m in re.finditer(r"\bregister_wind_effect\s*\(", tekst):
        felt, lin = _felt(tekst, _argumenter(tekst, m.end()) or [], 0)
        for navn, lo, hi in (("amount", 0, 3000), ("opacity", 0, 1), ("size", 0.01, 1), ("speed", 1, 60), ("fog", 0, 0.1), ("tint_amount", 0, 1)):
            _grense(f, fil, lin, "register_wind_effect", felt or {}, navn, lo, hi, f"et tall fra {lo} til {hi}")
    for m in re.finditer(r"\bregister_weather\s*\(", tekst):
        felt, lin = _felt(tekst, _argumenter(tekst, m.end()) or [], 0)
        if felt and re.fullmatch(r"([\"'])(?!rain\1|none\1).*\1", felt.get("precip", "").strip()):
            f.feil(fil, lin, "E01", "register_weather: \"precip\" må være \"rain\" (temperaturen avgjør regn, sludd eller snø) eller \"none\"; sand kommer fra wind_effects i register_climate")
    for m in re.finditer(r"\bregister_dimension\s*\(", tekst):
        args = _argumenter(tekst, m.end())
        felt, lin = _felt(tekst, args or [], 0)
        if not felt or "climate" not in felt:
            continue
        c = felt["climate"].strip()
        t = _tabell(tekst, tekst.find(c, m.end())) if c.startswith("{") else None
        if t is not None and "temperature" not in dict(_toppfelt(t)):
            f.feil(fil, lin, "E01", "register_dimension: climate trenger \"temperature\" (grader)")
