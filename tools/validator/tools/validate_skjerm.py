"""Addon-validatoren: skjermoppsett som data (mappen `screens/` i en addon, docs/Skjermoppsett.md).
Brukes av validate_addon.py, og kan kjøres alene: python tools/validate_skjerm.py <addon-mappe>

Reglene leses fra game/data/screens/schema.json, den samme filen spillet bruker (game/scripts/screens.gd),
så validatoren og spillet er alltid enige.

- K01 (feil): et skjermoppsett (`screens/<skjerm>.json`) har en feil: ukjent `type`, felt, handling, vilkår eller del,
  en verdi av feil slag, en id brukt to ganger, et bilde eller en skjerm som ikke finnes i pakken, eller en påkrevd
  knapp/del som mangler (hovedmenyen må ha `addons` og `quit`, pausemenyen `resume` og `main_menu` osv.).
  Fra format 2 (punkt 256): handlingene står i én felles liste i skjemaet (`actions`) med konteksten de trenger (`needs`),
  og en kjerneskjerm må kunne gi den (`context`); `screen:<id>` kan også være en innebygd skjerm (`nav_screens`);
  `set:`/`toggle:`/`var:` og avkrysningsbokser må bruke en variabel som er deklarert i `screens/vars.json`.
- K02 (feil): `screens/theme.json` eller `screens/vars.json` har en feil: ukjent fargenavn eller bilde, farge som ikke er `#rrggbb`/`#rrggbbaa`,
  `scale` utenfor 0.8 til 1.8, eller en skrift/et bilde som ikke finnes i pakken.
- K03 (advarsel): `slide_*`-animasjon på et element som ligger i en beholder (virker bare rett under `free`), eller en
  fil i `screens/` som spillet ikke bruker.
"""
import json
import re
import sys
from pathlib import Path

SKJEMA_FIL = Path(__file__).resolve().parent.parent / "game" / "data" / "screens" / "schema.json"
KJERNE = ["main_menu", "pause_menu", "death_screen", "inventory", "hud", "settings", "world_select", "world_create", "addons", "server_select", "cheat_menu", "structure_tool"]
BILDER = (".png", ".jpg", ".jpeg", ".webp")
_skjema = None


def regel_for(rel):
    """Reglene en fil under screens/ sjekkes mot ("" = ikke et oppsett), som Screens.rules_for i spillet: en skjerm rett i
    mappen, et vindu fra en addon (windows/<vindu>.json, eller windows/<mod>/<vindu>.json i en menypakke) eller en
    blokkskjerm (blocks/<blokk>.json, eller blocks/<mod>/<blokk>.json)."""
    if not rel.endswith(".json"):
        return ""
    deler = rel.split("/")
    if len(deler) == 1:
        return rel[:-5]
    if len(deler) <= 3 and deler[0] == "windows":
        return "addon_window"
    if len(deler) <= 3 and deler[0] == "blocks":
        return "block_screen"
    return ""


# Deler som viser en hel plassgruppe (teller for «required_groups», som PART_GROUPS i game/scripts/screen_check.gd).
DEL_GRUPPER = {"player_main": ["backpack"], "hotbar": ["hotbar"], "equipment": ["equipment"], "hand_crafting": ["craft", "craft_result"]}


def skjema():
    global _skjema
    if _skjema is None:
        _skjema = json.loads(SKJEMA_FIL.read_text(encoding="utf-8"))
    return _skjema


def _tall(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def _talliste(v, antall):
    return isinstance(v, list) and len(v) == antall and all(_tall(x) and abs(x) <= 100000 for x in v)


def trygg_sti(s):
    if not isinstance(s, str) or s == "" or s.startswith("/") or "\\" in s or ":" in s:
        return False
    return all(p not in ("", ".", "..") for p in s.split("/"))


def gyldig_farge(s):
    if not isinstance(s, str):
        return False
    if s.startswith("#"):
        return re.fullmatch(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})", s) is not None
    deler = s.split(":")
    if deler[0] not in skjema()["enums"]["colors"] or len(deler) > 2:
        return False
    return len(deler) == 1 or re.fullmatch(r"[0-9]*\.?[0-9]+", deler[1]) is not None


def _passer(verdi, mønstre):
    for m in mønstre:
        if verdi == m or (m.endswith(":*") and verdi.startswith(m[:-1]) and len(verdi) > len(m) - 1):
            return True
    return False


def _bilde_ok(v, filer):
    return trygg_sti(v) and v.lower().endswith(BILDER) and (not filer or v in filer)


def _lua_ref(v, regler):
    """«lua:<navn>» i bind, value og vilkår (API 1.141), bare på skjermer i spillet («lua_values» i skjemaet)."""
    return isinstance(v, str) and v.startswith("lua:") and regler.get("lua_values", False) and re.fullmatch(r"[a-z0-9_]{1,32}", v[4:]) is not None


def _var_ref(v, regler):
    """«var:<navn>» i bind og vilkår: navnet må være deklarert i vars.json. Gir feiltekst, None (gyldig) eller False (ikke var:)."""
    if not (isinstance(v, str) and v.startswith("var:")):
        return False
    return None if v[4:] in regler.get("_vars", []) else f"variabelen \"{v[4:]}\" er ikke deklarert i vars.json"


def _forbudt(a, regler):
    f = regler.get("forbidden_actions", [])
    return "*" in f or a in f or _passer(a, f)


def _kontekst_ok(trenger, regler):
    ctx = regler.get("context", [])
    return "*" in ctx or all(n in ctx for n in trenger)


def nav_mål(regler):
    """De innebygde skjermene `screen:<id>` kan åpne fra en skjerm med disse reglene."""
    ut = []
    ctx = regler.get("context", [])
    for hvor, liste in skjema().get("nav_screens", {}).items():
        if "*" in ctx or hvor in ctx:
            ut += [t for t in liste if t not in ut]
    return ut


def _lov(regler):
    akt = skjema()["actions"]
    return [a for a in akt if not _forbudt(a, regler) and _kontekst_ok(akt[a].get("needs", []), regler)]


def _handling(v, regler, filer):
    sk = skjema()
    if not isinstance(v, str):
        return "må være en tekst"
    nøkkel = next((a for a in sk["actions"] if _passer(v, [a])), None)
    if nøkkel is None:
        return f"ukjent handling \"{v}\"; denne skjermen har: {', '.join(_lov(regler))}"
    if _forbudt(v, regler):
        return f"handlingen \"{v}\" kan ikke brukes på denne skjermen"
    if not _kontekst_ok(sk["actions"][nøkkel].get("needs", []), regler):
        return f"\"{v}\" trenger {', '.join(sk['actions'][nøkkel]['needs'])}, som denne skjermen ikke har"
    if v.startswith("lua:") and not re.fullmatch(r"[a-z0-9_]{1,32}", v[4:]):
        return "navnet etter \"lua:\" må være 1-32 små bokstaver (a-z), tall og _"
    if v.startswith("screen:"):
        mål = v[7:]
        if mål in nav_mål(regler):
            return None
        if mål in KJERNE:
            return f"\"{mål}\" kan ikke åpnes med screen: herfra; innebygde skjermer som kan åpnes: {', '.join(nav_mål(regler))}"
        if filer and mål + ".json" not in filer:
            return f"skjermen \"{mål}\" finnes ikke i pakken ({mål}.json) og er ikke en innebygd skjerm ({', '.join(nav_mål(regler))})"
    if v.startswith("toggle:"):
        return None if v[7:] in regler.get("_vars", []) else f"variabelen \"{v[7:]}\" er ikke deklarert i vars.json"
    if v.startswith("set:"):
        deler = v[4:].split("=")
        if len(deler) != 2 or deler[1] not in ("true", "false"):
            return "må være \"set:<variabel>=true\" eller \"set:<variabel>=false\""
        return None if deler[0] in regler.get("_vars", []) else f"variabelen \"{deler[0]}\" er ikke deklarert i vars.json"
    return None


def sjekk_vars(data):
    """Feilene i screens/vars.json (variablene i pakken, punkt 256)."""
    feil = []
    if not isinstance(data, dict):
        return ["vars.json må være et objekt { ... }"]
    if data.get("format") != skjema()["format"]:
        feil.append(f"vars.json: \"format\" må være {skjema()['format']}")
    for k in data:
        if k not in ("format", "vars"):
            feil.append(f"vars.json: ukjent felt \"{k}\"")
    vs = data.get("vars", {})
    if not isinstance(vs, dict):
        return feil + ["vars.json: \"vars\" må være et objekt { navn: { default, keep } }"]
    if len(vs) > skjema()["limits"].get("vars", 64):
        feil.append(f"vars.json: høyst {skjema()['limits'].get('vars', 64)} variabler")
    for navn, d in vs.items():
        if not re.fullmatch(r"[a-z0-9_]{1,32}", navn):
            feil.append(f"vars.json: navnet \"{navn}\" må være 1-32 små bokstaver (a-z), tall og _")
        if not isinstance(d, dict):
            feil.append(f"vars.json: \"{navn}\" må være et objekt {{ \"default\": false, \"keep\": \"session\" }}")
            continue
        for k in d:
            if k not in ("type", "default", "keep"):
                feil.append(f"vars.json: \"{navn}\" har ukjent felt \"{k}\"")
        if d.get("type", "bool") != "bool":
            feil.append(f"vars.json: \"{navn}\": \"type\" kan bare være \"bool\" foreløpig")
        if "default" in d and not isinstance(d["default"], bool):
            feil.append(f"vars.json: \"{navn}\": \"default\" må være true eller false")
        if d.get("keep", "session") not in ("session", "local"):
            feil.append(f"vars.json: \"{navn}\": \"keep\" må være \"session\" eller \"local\"")
    return feil


def var_navn(data):
    return list(data.get("vars", {}).keys()) if isinstance(data, dict) and not sjekk_vars(data) else []


def _verdi(v, slag, regler, filer):
    """Feilteksten for en verdi som ikke stemmer med slaget i skjemaet, eller None."""
    sk = skjema()
    if slag in ("condition", "bind", "value") and _lua_ref(v.removeprefix("!") if isinstance(v, str) and slag == "condition" else v, regler):
        return None
    if slag in ("condition", "bind"):
        r = _var_ref(v.removeprefix("!") if isinstance(v, str) and slag == "condition" else v, regler)
        if r is not False:
            return r
    if slag == "var":
        return None if isinstance(v, str) and v in regler.get("_vars", []) else f"må være en variabel som er deklarert i vars.json ({', '.join(regler.get('_vars', [])) or 'pakken har ingen'})"
    en = sk["enums"]
    if slag == "string":
        return None if isinstance(v, str) and len(v) <= sk["limits"]["text"] else f"må være en tekst (høyst {sk['limits']['text']} tegn)"
    if slag == "bool":
        return None if isinstance(v, bool) else "må være true eller false"
    if slag == "int":
        return None if _tall(v) and v == int(v) and 1 <= v <= 64 else "må være et heltall fra 1 til 64"
    if slag == "index":
        return None if _tall(v) and v == int(v) and 0 <= v <= 255 else "må være et heltall fra 0 til 255"
    if slag == "widget_ref":
        if not regler.get("widgets"):
            return "finnes bare i oppsett for vinduer fra addons (screens/windows/)"
        return None if isinstance(v, str) and 1 <= len(v) <= 32 else "må være id-en til et felt i vinduet (1 til 32 tegn)"
    if slag == "field_ref":
        if not regler.get("fields"):
            return "finnes bare i skjermer med felt i grupper (settings)"
        ok = isinstance(v, str) and 1 <= len(v) <= 64 and re.fullmatch(r"[a-z0-9_.:*-]+", v) and ("*" not in v or (v.endswith(".*") and v.count("*") == 1))
        return None if ok else "må være en gruppe-, felt- eller handlings-id (a-z, 0-9, _ . : -, høyst 64 tegn; «prefiks.*» for flere grupper)"
    if slag == "field_bind":
        if not (isinstance(v, str) and 1 <= len(v) <= 64 and re.fullmatch(r"[a-z0-9_.:-]+", v)):
            return "må være en felt-id (a-z, 0-9, _ . : -, høyst 64 tegn)"
        if not regler.get("fields") and not (v.startswith("setting:") or v.startswith("world:")):
            return "må være «setting:<id>» (en innstilling) eller «world:<id>» (en verdensregel) utenfor skjermer med felt i grupper"
        return None
    if slag == "slot_group":
        return None if isinstance(v, str) and v in regler.get("slot_groups", []) else f"ukjent plassgruppe; denne skjermen har: {', '.join(regler.get('slot_groups', [])) or 'ingen plasser'}"
    if slag == "number":
        return None if _tall(v) and 0 <= v <= 100000 else "må være et tall fra 0 og opp"
    if slag == "number01":
        return None if _tall(v) and 0 <= v <= 1 else "må være et tall fra 0 til 1"
    if slag == "vec2":
        return None if _talliste(v, 2) else "må være to tall [x, y]"
    if slag == "inset":
        return None if _tall(v) or _talliste(v, 4) else "må være ett tall eller fire tall [venstre, topp, høyre, bunn]"
    if slag == "color":
        return None if gyldig_farge(v) else f"må være \"#rrggbb\", \"#rrggbbaa\" eller et fargenavn ({', '.join(en['colors'])}), gjerne med \":0.5\" for gjennomsiktighet"
    if slag in ("anchor", "expand", "align", "pack", "text_align", "stretch", "button_style", "camera", "tab_style"):
        return None if isinstance(v, str) and v in en[slag] else f"må være en av: {', '.join(en[slag])}"
    if slag == "panel_style":
        return None if (isinstance(v, str) and v in en["panel_styles"]) or _bilde_ok(v, filer) else f"må være en av {', '.join(en['panel_styles'])}, eller et bilde som finnes i pakken (png, jpg, webp)"
    if slag == "image":
        return None if (isinstance(v, str) and v in en["builtin_images"]) or _bilde_ok(v, filer) else f"må være {', '.join(en['builtin_images'])}, eller et bilde som finnes i pakken (png, jpg, webp)"
    if slag == "condition":
        ok = isinstance(v, str) and v.removeprefix("!") in regler.get("conditions", [])
        return None if ok else f"ukjent vilkår; denne skjermen har: {', '.join(regler.get('conditions', []))} (sett \"!\" foran for «ikke»)"
    if slag == "bind":
        return None if isinstance(v, str) and v in regler.get("binds", []) else f"ukjent verdi; denne skjermen har: {', '.join(regler.get('binds', []))}"
    if slag == "value":
        return None if isinstance(v, str) and v in regler.get("values", []) else f"ukjent tallverdi; denne skjermen har: {', '.join(regler.get('values', [])) or 'ingen tallverdier'}"
    if slag == "part":
        return None if isinstance(v, str) and v in regler.get("parts", []) else f"ukjent del; denne skjermen har: {', '.join(regler.get('parts', [])) or 'ingen deler'}"
    if slag == "action":
        return _handling(v, regler, filer)
    if slag == "animate":
        if not isinstance(v, dict) or v.get("in") not in en["animations"]:
            return f"må være {{ \"in\": en av {', '.join(en['animations'])}, \"time\": sekunder, \"delay\": sekunder }}"
        for k, x in v.items():
            if k not in ("in", "time", "delay") or (k != "in" and not (_tall(x) and 0 <= x <= 5)):
                return "\"time\" og \"delay\" må være tall fra 0 til 5, og ingen andre felt"
        return None
    return None


def sjekk_oppsett(data, skjerm, filer=(), varer=()):
    """(feil, advarsler) for et skjermoppsett. `filer` er stiene under screens/ i pakken, `varer` variablene i vars.json."""
    sk = skjema()
    feil, adv = [], []
    if not isinstance(data, dict):
        return ["må være et objekt { ... }"], adv
    regler = dict(sk["screens"].get(skjerm, sk["screens"]["*"]))
    regler["_vars"] = list(varer)
    if data.get("format") == 1:
        feil.append(f"\"format\" 1 er det gamle formatet; skriv om til format {sk['format']} (se «Fra format 1» i docs/Skjermoppsett.md)")
    elif data.get("format") != sk["format"]:
        feil.append(f"\"format\" må være {sk['format']}")
    if "screen" in data and data["screen"] != skjerm:
        feil.append(f"\"screen\" er \"{data['screen']}\", men filen heter {skjerm}.json")
    topp_ok = ["format", "screen", "root", "focus"] + regler.get("top", [])
    for k, v in data.items():
        if k not in topp_ok:
            feil.append(f"feltet \"{k}\" brukes ikke på denne skjermen" if k in sk["top"] else f"ukjent felt øverst: \"{k}\"")
        else:
            e = _verdi(v, sk["top"][k], regler, filer)
            if e:
                feil.append(f"\"{k}\" {e}")
    if not isinstance(data.get("root"), dict):
        feil.append("\"root\" mangler (et element { \"type\": ... })")
        return feil, adv
    sett = {"antall": 0, "ider": set(), "handlinger": set(), "deler": set(), "grupper": set(), "typer": set()}
    _element(data["root"], regler, filer, feil, adv, sett, 1, "root", False)
    if "focus" in data and data["focus"] not in sett["ider"]:
        feil.append(f"\"focus\" peker på \"{data['focus']}\", som ikke er id-en til et element")
    for a in regler.get("required_actions", []):
        if a not in sett["handlinger"]:
            feil.append(f"skjermen må ha en knapp med \"action\": \"{a}\"")
    for d in regler.get("required_parts", []):
        if d not in sett["deler"]:
            feil.append(f"skjermen må ha delen \"{d}\" ({{ \"type\": \"part\", \"part\": \"{d}\" }})")
    for g in regler.get("required_groups", []):
        if g not in sett["grupper"]:
            feil.append(f"skjermen må vise plassene «{g}» ({{ \"type\": \"slots\", \"group\": \"{g}\" }}, eller delen som viser dem)")
    for t in regler.get("required_types", []):
        if t not in sett["typer"]:
            feil.append(f"skjermen må ha elementet {{ \"type\": \"{t}\" }} (så felt som core legger til senere, ikke blir borte)")
    return feil, adv


def _element(e, regler, filer, feil, adv, sett, dybde, hvor, i_beholder):
    sk = skjema()
    gr = sk["limits"]
    if not isinstance(e, dict):
        feil.append(f"{hvor}: et element må være et objekt {{ ... }}")
        return
    sett["antall"] += 1
    if sett["antall"] == gr["elements"] + 1:
        feil.append(f"for mange elementer (høyst {gr['elements']})")
    if dybde > gr["depth"]:
        feil.append(f"{hvor}: for dypt nestet (høyst {gr['depth']} nivåer)")
        return
    typ = e.get("type", "")
    if not isinstance(typ, str) or typ not in sk["types"]:
        feil.append(f"{hvor}: ukjent \"type\": \"{typ}\" (finnes: {', '.join(sk['types'])})")
        return
    d = sk["types"][typ]
    sett["typer"].add(typ)
    her = f"{hvor} ({typ}" + (f" \"{e['id']}\"" if "id" in e else "") + ")"
    for k, v in e.items():
        if k == "children":
            continue
        slag = d["fields"].get(k, sk["common"].get(k))
        if slag is None:
            feil.append(f"{her}: ukjent felt \"{k}\"")
        else:
            x = _verdi(v, slag, regler, filer)
            if x:
                feil.append(f"{her}: \"{k}\" {x}")
    for k in d.get("required", []):
        if k not in e:
            feil.append(f"{her}: mangler \"{k}\"")
    if "id" in e and isinstance(e["id"], str):
        if e["id"] in sett["ider"]:
            feil.append(f"{her}: id-en \"{e['id']}\" er brukt to ganger")
        sett["ider"].add(e["id"])
    if typ == "button":
        sett["handlinger"].add(e.get("action", ""))
        if "text" not in e:
            feil.append(f"{her}: mangler \"text\"")
    if typ == "label" and "text" not in e and "bind" not in e:
        feil.append(f"{her}: mangler \"text\" eller \"bind\"")
    if typ == "part":
        if e.get("part") in sett["deler"]:
            feil.append(f"{her}: delen \"{e.get('part')}\" kan bare stå ett sted")
        sett["deler"].add(e.get("part"))
        sett["grupper"].update(DEL_GRUPPER.get(e.get("part"), []))
    if typ in ("slot", "slots"):
        sett["grupper"].add(e.get("group"))
    anim = e.get("animate")
    if i_beholder and isinstance(anim, dict) and str(anim.get("in", "")).startswith("slide_"):
        adv.append(f"{her}: \"{anim['in']}\" virker bare på elementer rett under \"free\" (eller roten); bruk \"fade\" eller \"pop\" her")
    if "children" in e:
        if not d.get("children"):
            feil.append(f"{her}: kan ikke ha \"children\"")
        elif not isinstance(e["children"], list):
            feil.append(f"{her}: \"children\" må være en liste")
        else:
            for i, c in enumerate(e["children"]):
                _element(c, regler, filer, feil, adv, sett, dybde + 1, f"{hvor}.children[{i}]", typ != "free")


def sjekk_tema(data, filer=()):
    en = skjema()["enums"]
    feil = []
    if not isinstance(data, dict):
        return ["må være et objekt { ... }"]
    if data.get("format") != skjema()["format"]:
        feil.append(f"\"format\" må være {skjema()['format']}")
    for k in data:
        if k not in ("format", "name", "colors", "textures", "font", "scale"):
            feil.append(f"ukjent felt: \"{k}\"")
    farger = data.get("colors", {})
    if not isinstance(farger, dict):
        feil.append("\"colors\" må være et objekt")
    else:
        for navn, v in farger.items():
            if navn not in en["theme_colors"]:
                feil.append(f"\"colors\": ukjent fargenavn \"{navn}\" (finnes: {', '.join(en['theme_colors'])})")
            elif not (isinstance(v, str) and v.startswith("#") and gyldig_farge(v)):
                feil.append(f"\"colors.{navn}\" må være \"#rrggbb\" eller \"#rrggbbaa\"")
    bilder = data.get("textures", {})
    if not isinstance(bilder, dict):
        feil.append("\"textures\" må være et objekt")
    else:
        for navn, v in bilder.items():
            if navn not in en["theme_textures"]:
                feil.append(f"\"textures\": ukjent bilde \"{navn}\" (finnes: {', '.join(en['theme_textures'])})")
            elif not _bilde_ok(v, filer):
                feil.append(f"\"textures.{navn}\" må være et bilde som finnes i pakken (png, jpg, webp)")
    if "font" in data:
        v = data["font"]
        if not (trygg_sti(v) and v.lower().endswith((".ttf", ".otf")) and (not filer or v in filer)):
            feil.append("\"font\" må være en ttf- eller otf-fil som finnes i pakken")
    if "scale" in data and not (_tall(data["scale"]) and 0.8 <= data["scale"] <= 1.8):
        feil.append("\"scale\" må være et tall fra 0.8 til 1.8")
    return feil


def sjekk_addon(data, filer, f):
    """K01 til K03 for en addon. `data` er de leste JSON-filene (sti -> verdi), `filer` alle stiene i addonen."""
    egne = sorted(p[len("screens/"):] for p in filer if p.startswith("screens/"))
    if not egne:
        return
    varer = var_navn(data.get("screens/vars.json"))
    for rel in egne:
        sti = "screens/" + rel
        if rel == "theme.json":
            if sti in data:
                for msg in sjekk_tema(data[sti], egne):
                    f.feil(sti, 0, "K02", msg)
        elif rel == "vars.json":
            if sti in data:
                for msg in sjekk_vars(data[sti]):
                    f.feil(sti, 0, "K02", msg)
        elif regel_for(rel):
            if sti in data:
                feil, adv = sjekk_oppsett(data[sti], regel_for(rel), egne, varer)
                for msg in feil:
                    f.feil(sti, 0, "K01", msg)
                for msg in adv:
                    f.advar(sti, 0, "K03", msg)
        elif not rel.lower().endswith(BILDER + (".ttf", ".otf")):
            f.advar(sti, 0, "K03", "filen brukes ikke av spillet (screens/ har oppsett i .json rett i mappen, og bilder og skrifter i undermapper)")


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) != 1:
        print(__doc__)
        return 2
    rot = Path(argv[0])
    mappe = rot / "screens"
    if not mappe.is_dir():
        print(f"{rot}: ingen mappe screens/")
        return 2
    filer = sorted(str(p.relative_to(mappe)).replace("\\", "/") for p in mappe.rglob("*") if p.is_file())
    antall = 0
    varer = []
    if (mappe / "vars.json").is_file():
        try:
            varer = var_navn(json.loads((mappe / "vars.json").read_text(encoding="utf-8-sig")))
        except json.JSONDecodeError:
            pass
    for rel in filer:
        if not regel_for(rel):
            continue
        try:
            data = json.loads((mappe / rel).read_text(encoding="utf-8-sig"))
        except json.JSONDecodeError as e:
            print(f"FEIL screens/{rel}:{e.lineno}: ugyldig JSON: {e.msg}")
            antall += 1
            continue
        if rel == "theme.json":
            feil, adv = sjekk_tema(data, filer), []
        elif rel == "vars.json":
            feil, adv = sjekk_vars(data), []
        else:
            feil, adv = sjekk_oppsett(data, regel_for(rel), filer, varer)
        for msg in feil:
            print(f"FEIL screens/{rel}: {msg}")
        for msg in adv:
            print(f"ADVARSEL screens/{rel}: {msg}")
        antall += len(feil)
    print(f"{len(filer)} filer, {antall} feil")
    return 1 if antall else 0


if __name__ == "__main__":
    sys.exit(main())
