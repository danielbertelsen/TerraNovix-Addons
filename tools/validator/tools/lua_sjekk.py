"""Lett Lua-skanner for tools/validate_addon.py: ingen full parser, bare det som trengs for å finne vanlige feil.

`skann(tekst)` gir tokens (navn, tall, tekster, tegn) uten kommentarer, med linjenummer.
`sjekk_lua(...)` returnerer funn som (nivå, linje, kode, melding).
"""
import difflib
import re

NAVN_RE = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
TALL_RE = re.compile(r"0[xX][0-9a-fA-F.]+(?:[pP][+-]?\d+)?|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+")
LANG_RE = re.compile(r"\[(=*)\[")
ÅPNER = {"function", "if", "do", "repeat"}  # `for` og `while` åpner med `do`, så de telles ikke selv
FORBUDT = {"io": "filer", "os": "klokke og operativsystem", "debug": "feilsøkingsbiblioteket", "package": "pakkesystemet",
           "dofile": "filer", "loadfile": "filer", "loadstring": "dynamisk kode", "load": "dynamisk kode", "collectgarbage": "minnestyring"}
EKSTRA = {"on", "on_generate", "random", "api_version", "api_minor", "mod_id"}


def skann(s):
    """Gir en liste av (type, verdi, linje). Typer: name, num, str, sym."""
    t, i, n, linje = [], 0, len(s), 1
    while i < n:
        c = s[i]
        if c == "\n":
            linje += 1
            i += 1
        elif c in " \t\r":
            i += 1
        elif s.startswith("--", i):
            m = LANG_RE.match(s, i + 2)
            if m:
                slutt = s.find("]" + m.group(1) + "]", m.end())
                slutt = n if slutt < 0 else slutt + len(m.group(1)) + 2
                linje += s.count("\n", i, slutt)
                i = slutt
            else:
                k = s.find("\n", i)
                i = n if k < 0 else k
        elif c in "\"'":
            j, ut = i + 1, []
            while j < n and s[j] != c and s[j] != "\n":
                if s[j] == "\\" and j + 1 < n:
                    ut.append(s[j + 1] if s[j + 1] not in "nt" else {"n": "\n", "t": "\t"}[s[j + 1]])
                    j += 2
                else:
                    ut.append(s[j])
                    j += 1
            t.append(("str", "".join(ut), linje))
            i = j + 1
        elif c == "[" and LANG_RE.match(s, i):
            m = LANG_RE.match(s, i)
            slutt = s.find("]" + m.group(1) + "]", m.end())
            slutt = n if slutt < 0 else slutt
            t.append(("str", s[m.end():slutt], linje))
            linje += s.count("\n", i, slutt)
            i = slutt + len(m.group(1)) + 2
        elif c.isdigit() or (c == "." and i + 1 < n and s[i + 1].isdigit()):
            m = TALL_RE.match(s, i)
            t.append(("num", m.group(0), linje))
            i = m.end()
        elif c.isalpha() or c == "_":
            m = NAVN_RE.match(s, i)
            t.append(("name", m.group(0), linje))
            i = m.end()
        else:
            for sym in ("...", "..", "==", "~=", "<=", ">=", "//", "<<", ">>", "::"):
                if s.startswith(sym, i):
                    t.append(("sym", sym, linje))
                    i += len(sym)
                    break
            else:
                t.append(("sym", c, linje))
                i += 1
    return t


def tips(navn, kjente, n=3):
    return difflib.get_close_matches(navn, list(kjente), n=n, cutoff=0.6)


def sjekk_lua(tekst, api, modid, filer, tillatte=None, krever=None):
    """tekst: Lua-kilden. api: innholdet i addon_api.json. filer: mengde med stier i addonen (for require).
    tillatte: mengde med tillatelser fra mod.json (None = ingen liste). krever: mengde `requires`.
    Returnerer (funn, brukte_funksjoner, brukte_hendelser)."""
    funn = []
    f = api["functions"]
    grupper = {n.split(".")[0] for n in f if "." in n}
    toppnavn = {n for n in f if "." not in n} | EKSTRA
    hendelser = set(api["events"])
    toks = skann(tekst)
    brukt, brukt_hendelser = set(), set()
    stakk = []          # åpne blokker: (type, linje)
    paren = 0
    on_paren = []       # parentesdybden der en tnx.on( startet
    funk_dybde = 0
    brace = 0
    reg_kall = []       # (funksjon, parentesdybde, brace-dybde ved start)
    n = len(toks)

    def ft(*a):
        funn.append(a)

    i = 0
    while i < n:
        typ, v, l = toks[i]
        nest = lambda k: toks[i + k] if i + k < n else ("", "", 0)
        if typ == "name":
            if v == "function":
                stakk.append(("function", l))
                funk_dybde += 1
            elif v in ("if", "do", "repeat"):
                # `while ... do` og `for ... do`: do åpner, så de teller via do
                stakk.append((v, l))
            elif v == "end":
                if not stakk or stakk[-1][0] == "repeat":
                    ft("error", l, "L01", "`end` uten noe å lukke" if not stakk else f"`end` men `repeat` fra linje {stakk[-1][1]} skal lukkes med `until`")
                else:
                    k, _ = stakk.pop()
                    if k == "function":
                        funk_dybde -= 1
            elif v == "until":
                if not stakk or stakk[-1][0] != "repeat":
                    ft("error", l, "L01", "`until` uten `repeat`")
                else:
                    stakk.pop()
            elif v in FORBUDT and nest(1)[1] in (".", "(", ":") and not (i > 0 and toks[i - 1][1] in (".", ":")):
                ft("error", l, "L04", f"`{v}` finnes ikke i sandkassen ({FORBUDT[v]} er av). Fjern det.")
            elif v == "require" and nest(1)[1] in ("(", ) and nest(2)[0] == "str":
                navn = nest(2)[1].replace(".", "/")
                if navn + ".lua" not in filer and navn + "/init.lua" not in filer:
                    ft("error", l, "L07", f"`require(\"{nest(2)[1]}\")`: filen {navn}.lua finnes ikke i addonen")
            elif v == "tnx" and not (i > 0 and toks[i - 1][1] in (".", ":")) and nest(1)[1] == ".":
                navn = nest(2)[1]
                full = navn
                if navn in grupper and nest(3)[1] == "." and nest(4)[0] == "name":
                    full = navn + "." + nest(4)[1]
                    ok = full in f
                    if not ok:
                        ft("error", l, "L02", f"`tnx.{full}` finnes ikke i API-et" + hjelp(full, f))
                elif navn in grupper and nest(3)[1] != ".":
                    pass  # for eksempel `local w = tnx.world`
                elif navn not in toppnavn:
                    ft("error", l, "L02", f"`tnx.{navn}` finnes ikke i API-et" + hjelp(navn, list(f) + sorted(EKSTRA)))
                    full = None
                if full in f:
                    brukt.add(full)
                    info = f[full]
                    if full.startswith("register_") or info["register"] and not info["run"]:
                        if on_paren:
                            ft("error", l, "L05", f"`tnx.{full}` kan bare kalles når addonen lastes, ikke inni en hendelse (`tnx.on`)")
                    if info["run"] and not info["register"] and funk_dybde == 0 and not on_paren:
                        ft("error", l, "L06", f"`tnx.{full}` virker bare mens en verden kjører: bruk den inni en hendelse (for eksempel `tnx.on(\"world_started\", ...)`), ikke øverst i filen")
                if navn == "on" and nest(3)[1] == "(" :
                    ev = nest(4)
                    if ev[0] == "str":
                        brukt_hendelser.add(ev[1])
                        if ev[1] not in hendelser:
                            ft("error", l, "L03", f"ukjent hendelse \"{ev[1]}\"" + hjelp(ev[1], hendelser))
                    on_paren.append(paren + 1)
        elif typ == "sym":
            if v == "(":
                paren += 1
            elif v == ")":
                if on_paren and on_paren[-1] == paren:
                    on_paren.pop()
                paren -= 1
            elif v == "{":
                brace += 1
            elif v == "}":
                brace -= 1
        i += 1
    for k, l in stakk:
        ft("error", l, "L01", f"`{k}` fra denne linjen er ikke lukket med `{'until' if k == 'repeat' else 'end'}`")
    if paren != 0:
        ft("error", toks[-1][2] if toks else 1, "L01", "ulik antall ( og )")
    if brace != 0:
        ft("error", toks[-1][2] if toks else 1, "L01", "ulik antall { og }")
    # id-er i register_*: starter de med modens id?
    funn += id_sjekk(toks, f, modid)
    # tillatelser
    if tillatte is not None:
        for fn in sorted(brukt):
            p = api["function_permissions"].get(fn)
            if p and p not in tillatte:
                funn.append(("warn", 0, "P01", f"bruker `tnx.{fn}`, men `permissions` i mod.json mangler \"{p}\" (kallet blir avvist i spillet uten den)"))
        if any(h.startswith("before_") for h in brukt_hendelser) and "events.cancel" not in tillatte:
            funn.append(("warn", 0, "P02", "har en `before_*`-hendelse, men `permissions` mangler \"events.cancel\" (da får den ikke stanse eller endre noe)"))
    return funn, brukt, brukt_hendelser


def hjelp(navn, kjente):
    m = tips(navn.split(".")[-1] if "." in navn and False else navn, kjente)
    return f". Mente du {', '.join('`' + x + '`' for x in m)}?" if m else ""


REG_ID = {"register_block", "register_fluid", "register_item", "register_mob", "register_category", "register_recipe", "register_station", "register_resource",
          "register_biome", "register_cave", "register_structure", "register_multiblock", "register_machine", "register_machine_recipe", "register_component_type",
          "register_tool_material", "register_tool_type", "register_damage_type", "register_status_effect", "register_extension_point", "register_behavior"}
ID_RE = re.compile(r"^[a-z0-9_]+:[a-z0-9_/.\-]+$")


def id_sjekk(toks, f, modid):
    """Finner `tnx.register_x({ id = "..." })` og kontrollerer prefikset."""
    funn = []
    n = len(toks)
    for i in range(n - 6):
        if toks[i][1] == "tnx" and toks[i + 1][1] == "." and toks[i + 2][1] in REG_ID and toks[i + 3][1] == "(" and toks[i + 4][1] == "{":
            dyp, j = 0, i + 4
            delt, start = False, len(funn)
            while j < n:
                if toks[j][1] == "{" and toks[j][0] == "sym":
                    dyp += 1
                elif toks[j][1] == "}" and toks[j][0] == "sym":
                    dyp -= 1
                    if dyp == 0:
                        break
                elif dyp == 1 and toks[j][0] == "name" and toks[j][1] == "id" and j + 2 < n and toks[j + 1][1] == "=" and toks[j + 2][0] == "str" and not (j + 3 < n and toks[j + 3][1] == ".."):
                    idv, l = toks[j + 2][1], toks[j + 2][2]
                    if not idv.startswith(modid + ":"):
                        funn.append(("error", l, "L08", f"id-en \"{idv}\" må starte med modens id og kolon (\"{modid}:\")"))
                    elif not ID_RE.match(idv):
                        funn.append(("error", l, "L08", f"id-en \"{idv}\" har ugyldige tegn (små bokstaver, tall, _ og - er lov)"))
                elif dyp == 1 and toks[j][0] == "name" and toks[j][1] == "shared" and j + 2 < n and toks[j + 1][1] == "=" and toks[j + 2][1] == "true":
                    delt = True  # API 1.122: register_fluid med shared = true har en id i et felles navnerom (metal:iron)
                j += 1
            if delt and toks[i + 2][1] in ("register_fluid", "register_resource"):  # API 1.169: delte ressurser (logistics:steam)
                funn = funn[:start] + [x for x in funn[start:] if "ugyldige tegn" in x[3]]
    return funn
