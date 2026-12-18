"""Addon-validatoren: væsker, gass og trykk (register_fluid, fluids.*, API 1.39, docs/Væsker-og-gass.md). Brukes av validate_addon.py.

- V01 (feil): en `tnx.register_fluid({...})` eller `tnx.register_grid_node({...})` som står rett i koden har en feil som kan ses der:
  `phase` som ikke er `liquid`/`gas`, en gass med blokkfelt (en gass har bare id, phase, density, color, properties, heat_capacity, temperature og latent_heat), `fluid_type`
  sammen med `phase`/`density`/`properties`, `intake`/`outlet`/`vent` som ikke er en flate, `vent_mode` som ikke er `out`/`in`, `vent_mode`/`target` uten `vent`, eller `typed = false` i en gassressurs.
  Samme regler som native/src/core/mod/sim/fluid_types.cpp og api_fluids.cpp.
- V02 (advarsel): en addon bruker sin egen id for en vanlig væske eller gass (`"mymod:water"`, `"mymod:oxygen"`) der motoren har en
  standardtype (`tnx:water`). Bruk standardtypen, så virker tankene og rørene til alle addons sammen.
"""
import re

from validate_skjema import _linje, _tabell, _toppfelt

STANDARD = {"water", "lava", "oil", "steam", "air", "oxygen", "hydrogen", "natural_gas"}
FLATER = {"east", "west", "up", "down", "south", "north"}
GASS_FELT = {"id", "phase", "density", "color", "properties", "heat_capacity", "temperature", "latent_heat", "shared"}
# Bare der en væsketype er ment: `item =` (det en kilde lager), `id =` i register_fluid og første tekst i et fluids.*- eller transport.*-kall.
EGEN = re.compile(r"(?:\bitem\s*=\s*|register_fluid\s*\(\s*\{\s*id\s*=\s*|\b(?:fluids|transport)\.\w+\s*\([^\"()]*)\"([a-z0-9_]+):(water|lava|oil|steam|air|oxygen|hydrogen|natural_gas)\"")


def _str(v):
    v = v.strip()
    return v[1:-1] if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'" else None


def delte_navnerom(tekst):
    """Navnerommene til delte væsker (register_fluid med shared = true, API 1.122): `metal` i `metal:iron`, og delte ressurser
    (register_resource med shared = true, API 1.169). De trenger ikke stå i depends."""
    ut = set()
    for m in re.finditer(r"\btnx\.register_(?:fluid|resource)\s*\(\s*", tekst):
        t = _tabell(tekst, m.end())
        if t is None:
            continue
        felt = dict(_toppfelt(t))
        if felt.get("shared", "").strip() == "true":
            s = _str(felt.get("id", ""))
            if s and ":" in s:
                ut.add(s.split(":")[0])
    return ut


def sjekk_lua(tekst, fil, f):
    """V01 og V02 for én Lua-fil."""
    for m in re.finditer(r"\btnx\.(register_fluid|register_grid_node|register_resource)\s*\(\s*", tekst):
        t = _tabell(tekst, m.end())
        if t is None:
            continue
        lin = _linje(tekst, m.end())
        felt = dict(_toppfelt(t))
        hva = m.group(1)
        if hva == "register_fluid":
            fase = _str(felt.get("phase", '"liquid"'))
            if fase is not None and fase not in ("liquid", "gas"):
                f.feil(fil, lin, "V01", f"register_fluid: \"phase\" må være \"liquid\" eller \"gas\", ikke \"{fase}\"")
            if fase == "gas":
                for navn in felt:
                    if navn not in GASS_FELT and not navn.startswith("_"):
                        f.feil(fil, lin, "V01", f"register_fluid: en gass har ingen blokker i verden, så \"{navn}\" passer ikke (bare {', '.join(sorted(GASS_FELT))})")
            if "fluid_type" in felt:
                for navn in ("phase", "density", "properties"):
                    if navn in felt:
                        f.feil(fil, lin, "V01", f"register_fluid: med \"fluid_type\" er blokkene en annen types verdensform; ta bort \"{navn}\"")
        elif hva == "register_grid_node":
            for navn in ("intake", "outlet", "vent"):
                if navn in felt and _str(felt[navn]) not in FLATER:
                    f.feil(fil, lin, "V01", f"register_grid_node: \"{navn}\" må være en flate ({', '.join(sorted(FLATER))})")
            # API 1.93: en luftventil på et gasslager (docs/Atmosfære.md)
            if "vent_mode" in felt and _str(felt["vent_mode"]) not in ("out", "in"):
                f.feil(fil, lin, "V01", "register_grid_node: \"vent_mode\" må være \"out\" eller \"in\"")
            if ("vent_mode" in felt or "target" in felt) and "vent" not in felt:
                f.feil(fil, lin, "V01", "register_grid_node: \"vent_mode\" og \"target\" hører til \"vent\"")
        elif hva == "register_resource":
            if _str(felt.get("kind", "")) == "gas" and felt.get("typed", "").strip() == "false":
                f.feil(fil, lin, "V01", "register_resource: en gassressurs er alltid typet; ta bort \"typed = false\"")
    for m in EGEN.finditer(tekst):
        if m.group(1) == "tnx":
            continue
        f.advar(fil, _linje(tekst, m.start()), "V02", f"\"{m.group(1)}:{m.group(2)}\": motoren har standardtypen \"tnx:{m.group(2)}\"; bruk den, så virker tanker og rør fra alle addons sammen")
