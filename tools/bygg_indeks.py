#!/usr/bin/env python3
"""Sjekker addoner, bygger zip-er og genererer index.json.

  python tools/bygg_indeks.py sjekk [id ...]   validerer (alle, eller de som er nevnt) og sjekker versjonsreglene
  python tools/bygg_indeks.py bygg             bygger zip-er for nye versjoner i releases/ (ikke i git) og skriver index.json
  python tools/bygg_indeks.py endret <base>    skriver id-ene til addoner som er endret siden git-referansen <base>

Regler (markedsplanen ligger i spillrepoet):
- addons/<id>/src/mod.json er sannheten. Mappenavnet må være lik `id`, `version` må være semver,
  og `permissions` må stå i mod.json (en offisiell addon skal si hva den trenger).
- En utgitt versjon (taggen <id>-<versjon>, zip-en ligger i GitHub Releases) endres aldri. Endres src
  uten at `version` er økt, feiler sjekken.
- Zip-ene er deterministiske (sortert, fast tid), så innholdet kan sammenlignes.
"""
import hashlib
import json
import re
import subprocess
import sys
import tempfile
import zipfile
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDONS = ROOT / "addons"
RELEASES = ROOT / "releases"
INDEX = ROOT / "index.json"
VALIDATOR = ROOT / "tools" / "validator" / "tools" / "validate_addon.py"
API_JSON = ROOT / "tools" / "validator" / "tools" / "addon_api.json"
SEMVER = re.compile(r"^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-[0-9A-Za-z.-]+)?$")
ZIP_TID = (1980, 1, 1, 0, 0, 0)
INDEX_FORMAT = 1
MAKS_ELDRE = 10  # indeksen skal holde seg langt under spillets grense på 1 MiB
RELEASE_URL = "https://github.com/danielbertelsen/TerraNovix-Addons/releases/download"  # publish.yml legger zip-ene dit


def semver_nokkel(v):
    m = SEMVER.match(v)
    hoved = tuple(int(x) for x in m.groups())
    return (hoved, 1 if "-" not in v else 0, v)


def alle_ider():
    if not ADDONS.is_dir():
        return []
    # en mappe uten src/ er ikke en addon ennå (nordic_colonies har bare byggene til punkt 601 kommer)
    return sorted(p.name for p in ADDONS.iterdir() if p.is_dir() and not p.name.startswith(".") and (p / "src").is_dir())


def les_mod(id_):
    return json.loads((ADDONS / id_ / "src" / "mod.json").read_text(encoding="utf-8"))


def kildefiler(id_):
    src = ADDONS / id_ / "src"
    return sorted(p for p in src.rglob("*") if p.is_file() and "__pycache__" not in p.parts)


def bygg_zip(id_, ut):
    """Deterministisk zip med mod.json øverst."""
    src = ADDONS / id_ / "src"
    with zipfile.ZipFile(ut, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in kildefiler(id_):
            navn = p.relative_to(src).as_posix()
            info = zipfile.ZipInfo(navn, ZIP_TID)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            z.writestr(info, p.read_bytes())


def sha256(sti):
    return hashlib.sha256(Path(sti).read_bytes()).hexdigest()


def release_sti(id_, versjon):
    return RELEASES / id_ / f"{id_}-{versjon}.zip"


def sjekk_mod(id_, feil):
    mod_sti = ADDONS / id_ / "src" / "mod.json"
    if not mod_sti.exists():
        feil.append(f"{id_}: addons/{id_}/src/mod.json mangler")
        return None
    try:
        mod = les_mod(id_)
    except Exception as e:
        feil.append(f"{id_}: mod.json er ikke gyldig JSON ({e})")
        return None
    if mod.get("id") != id_:
        feil.append(f"{id_}: mappenavnet må være lik id i mod.json (fant «{mod.get('id')}»)")
    v = mod.get("version")
    if not isinstance(v, str) or not SEMVER.match(v):
        feil.append(f"{id_}: version må være semver (x.y.z), fant «{v}»")
        return None
    if "permissions" not in mod or not isinstance(mod["permissions"], list):
        feil.append(f"{id_}: mod.json må ha en eksplisitt permissions-liste (kan være tom)")
    return mod


def valider(ider, feil):
    if not ider:
        return
    if not VALIDATOR.exists():
        feil.append("tools/validator mangler: kjør tools/sync_validator.py")
        return
    for id_ in ider:
        r = subprocess.run([sys.executable, "-I", str(VALIDATOR), str(ADDONS / id_ / "src"), "--streng", "--json", "--stille"],
                           capture_output=True, text=True, cwd=ROOT)
        try:
            data = json.loads(r.stdout)
            funn = [f for res in data["results"] for f in res["findings"] if f["level"] in ("error", "warn")]
        except Exception:
            feil.append(f"{id_}: validatoren ga uleselig svar (kode {r.returncode}): {r.stdout[:300]} {r.stderr[:300]}")
            continue
        for f in funn:
            feil.append(f"{id_}: [{f['level']}] {f.get('file', '')}:{f.get('line', '')} {f.get('code', '')} {f.get('message', '')}")
        if r.returncode not in (0, 1):
            feil.append(f"{id_}: validatoren feilet med kode {r.returncode}")


def forrige():
    """Oppføringene i index.json: det som alt er utgitt."""
    if not INDEX.exists():
        return {}
    return {a["id"]: a for a in json.loads(INDEX.read_text(encoding="utf-8"))["addons"]}


def eldre_versjoner(utgitt, post):
    """Eldre utgaver et eldre spill kan bruke, nyeste først: forrige utgave tas vare på når kravene (api, requires) endres."""
    krav = lambda a: (a.get("api", 1), a.get("requires", []))
    eldre = utgitt.get("older", [])
    if utgitt and utgitt["version"] != post["version"]:
        felt = ("version", "api", "requires", "depends", "optional_depends", "permissions", "size", "url", "download", "sha256")
        eldre = [{k: utgitt[k] for k in felt if k in utgitt}, *eldre]
    # samme krav som den nyeste: den nyeste passer de samme spillene
    return [a for a in eldre if krav(a) != krav(post)][:MAKS_ELDRE]


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, cwd=ROOT)


def sjekk_versjon(id_, mod, feil):
    """Utgitt versjon er uforanderlig: finnes taggen, må kilden være lik den som ble tagget."""
    tag = f"{id_}-{mod['version']}"
    if git("rev-parse", "-q", "--verify", f"refs/tags/{tag}").returncode:
        gamle = [v for v in forrige().get(id_, {}).get("versions", []) if semver_nokkel(v) >= semver_nokkel(mod["version"])]
        if gamle:
            feil.append(f"{id_}: versjon {mod['version']} er ikke høyere enn utgitt versjon {max(gamle, key=semver_nokkel)} (mangler du tagger? git fetch --tags)")
        return
    utgitt = {}
    for linje in git("ls-tree", "-r", "-z", tag, "--", f"addons/{id_}/src").stdout.split("\0"):
        if linje:
            info, sti = linje.split("\t", 1)
            utgitt[sti] = info.split()[2]
    filer = [p.relative_to(ROOT).as_posix() for p in kildefiler(id_)]
    if utgitt != dict(zip(filer, git("hash-object", "--", *filer).stdout.split())):
        feil.append(f"{id_}: innholdet er endret, men version {mod['version']} er allerede utgitt. Øk version i mod.json")


def cmd_sjekk(args):
    feil = []
    ider = args or alle_ider()
    gyldige = []
    for id_ in ider:
        if not (ADDONS / id_).is_dir():
            continue  # slettet addon: ikke noe å sjekke
        mod = sjekk_mod(id_, feil)
        if mod:
            sjekk_versjon(id_, mod, feil)
            gyldige.append(id_)
    valider(gyldige, feil)
    if feil:
        print("Sjekken feilet:")
        for f in feil:
            print(" -", f)
        return 1
    print(f"OK: {len(gyldige)} addon(er) sjekket" + (f" ({', '.join(gyldige)})" if gyldige else " (ingen addoner ennå)"))
    return 0


def cmd_bygg(_args):
    feil = []
    poster = []
    api = ""
    if API_JSON.exists():
        a = json.loads(API_JSON.read_text(encoding="utf-8")).get("api", {})
        api = f"{a.get('major', 1)}.{a.get('minor', 0)}" if isinstance(a, dict) else str(a)
    nye = []
    gamle = forrige()
    for id_ in alle_ider():
        antall = len(feil)
        mod = sjekk_mod(id_, feil)
        if not mod or len(feil) > antall:
            continue
        sti = release_sti(id_, mod["version"])
        utgitt = gamle.get(id_, {})
        if utgitt.get("version") == mod["version"]:
            # alt utgitt: hash og størrelse hører til fila i Releases, ikke bygg på nytt
            size, sha = utgitt["size"], utgitt["sha256"]
        else:
            sti.parent.mkdir(parents=True, exist_ok=True)
            bygg_zip(id_, sti)
            size, sha = sti.stat().st_size, sha256(sti)
            nye.append(f"{id_}-{mod['version']}")
        poster.append({
            "id": id_,
            "name": mod.get("name", id_),
            "version": mod["version"],
            "description": mod.get("description", ""),
            "api": mod.get("api", 1),
            "requires": mod.get("requires", []),
            "depends": mod.get("depends", []),
            "optional_depends": mod.get("optional_depends", []),
            "permissions": mod.get("permissions", []),
            "size": size,
            "url": sti.relative_to(ROOT).as_posix(),  # spillet krever feltet; filen ligger bare i Releases
            "download": f"{RELEASE_URL}/{id_}-{mod['version']}/{sti.name}",
            "sha256": sha,
            "validated_api": api,
            "versions": sorted({*utgitt.get("versions", []), mod["version"]}, key=semver_nokkel),
        })
        eldre = eldre_versjoner(utgitt, poster[-1])
        if eldre:
            poster[-1]["older"] = eldre
    if feil:
        print("Kunne ikke bygge indeksen:")
        for f in feil:
            print(" -", f)
        return 1
    innhold = {"format": INDEX_FORMAT, "generated": "", "addons": poster}
    gammel = json.loads(INDEX.read_text(encoding="utf-8")) if INDEX.exists() else None
    if gammel is not None and {**gammel, "generated": ""} == innhold:
        print("index.json er uendret")
        return 0
    innhold["generated"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    INDEX.write_text(json.dumps(innhold, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("Bygget:", ", ".join(nye) if nye else "ingen nye zip-er", "- index.json oppdatert")
    return 0


def cmd_endret(args):
    if len(args) != 1:
        print("bruk: endret <git-ref>")
        return 2
    r = subprocess.run(["git", "diff", "--name-only", f"{args[0]}...HEAD", "--", "addons"], capture_output=True, text=True, cwd=ROOT)
    if r.returncode != 0:
        print(r.stderr, file=sys.stderr)
        return 2
    ider = sorted({p.split("/")[1] for p in r.stdout.split() if p.startswith("addons/") and p.count("/") >= 2})
    ider = [i for i in ider if (ADDONS / i / "src").is_dir() or not (ADDONS / i).is_dir()]  # uten src/: ikke en addon ennå (en slettet addon skal fortsatt meldes)
    print(" ".join(ider))
    return 0


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("sjekk", "bygg", "endret"):
        print(__doc__)
        return 2
    return {"sjekk": cmd_sjekk, "bygg": cmd_bygg, "endret": cmd_endret}[sys.argv[1]](sys.argv[2:])


if __name__ == "__main__":
    sys.exit(main())
