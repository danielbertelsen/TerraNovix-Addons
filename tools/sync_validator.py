#!/usr/bin/env python3
"""Kopierer validatoren fra spillrepoet (danielbertelsen/terranovix) inn i tools/validator/.

Bruk:  python tools/sync_validator.py <sti til spillrepo-checkout>

Kopierer tools/validate_*.py, lua_sjekk.py, addon_api.json, basens JSON (game/mods/base/*.json), skjemaet for skjermoppsett
og navnene på basens teksturer (tomme filer, bare navnene brukes). Kopierer også API-docs (API-liste, API-oversikt, API-endringslogg) til docs/api/. Kjør etter hver API-endring i
spillet og commit resultatet. Skriver tools/validator/SPILL_COMMIT med commit-id-en det ble hentet fra.
"""
import shutil
import subprocess
import sys
from pathlib import Path

HER = Path(__file__).resolve().parent
UT = HER / "validator"


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    kilde = Path(sys.argv[1]).resolve()
    if not (kilde / "tools" / "validate_addon.py").exists():
        print("Fant ikke tools/validate_addon.py i", kilde)
        return 2
    # addon_api.json, API-liste og API-endringslogg er ikke i git i spillrepoet: lag dem først
    subprocess.run([sys.executable, str(kilde / "tools" / "api_docs.py")], check=True)
    if UT.exists():
        shutil.rmtree(UT)
    (UT / "tools").mkdir(parents=True)
    for p in list((kilde / "tools").glob("validate_*.py")) + [kilde / "tools" / "lua_sjekk.py", kilde / "tools" / "addon_api.json"]:
        shutil.copy2(p, UT / "tools" / p.name)
    base = UT / "game" / "mods" / "base"
    base.mkdir(parents=True)
    for p in (kilde / "game" / "mods" / "base").glob("*.json"):
        shutil.copy2(p, base / p.name)
    skjema = Path("game") / "data" / "screens" / "schema.json"  # reglene for screens/ i en addon
    (UT / skjema).parent.mkdir(parents=True)
    shutil.copy2(kilde / skjema, UT / skjema)
    tex = UT / "game" / "assets" / "textures" / "base"
    tex.mkdir(parents=True)
    for p in (kilde / "game" / "assets" / "textures" / "base").glob("**/*.png"):
        (tex / p.name).touch()
    # API-docs: generert liste, oversikt og endringslogg (links mellom dem peker til spillrepoet)
    api = HER.parent / "docs" / "api"
    api.mkdir(parents=True, exist_ok=True)
    for navn in ("API-liste.md", "API-oversikt.md", "API-endringslogg.md"):
        if (kilde / "docs" / navn).exists():
            shutil.copy2(kilde / "docs" / navn, api / navn)
    try:
        c = subprocess.run(["git", "-C", str(kilde), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    except Exception:
        c = ""
    (UT / "SPILL_COMMIT").write_text(c + "\n", encoding="utf-8")
    print("Validator kopiert fra", kilde, c)
    return 0


if __name__ == "__main__":
    sys.exit(main())
