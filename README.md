# TerraNovix official addons

Marked for TerraNovix-addons. Repoet inneholder bare struktur, verktøy og CI. Spillet henter `index.json` herfra (senere steg, ikke bygget ennå). Planen står i [docs/Addon-marked-plan.md](docs/Addon-marked-plan.md).

```
index.json                       generert av CI, aldri for hånd
addons/<id>/src/                 addonens filer (mod.json øverst)
addons/<id>/CHANGELOG.md         valgfritt
releases/<id>/<id>-<versjon>.zip ferdige zip-er, bygges av CI, fjernes aldri
docs/api/                        API-docs fra spillrepoet (liste, oversikt, endringslogg), kopiert av sync_validator
docs/                            planer
tools/bygg_indeks.py             sjekk, bygg og indeks
tools/sync_validator.py          henter validatoren fra spillrepoet
tools/validator/                 kopi av validate_addon.py med det den trenger
.github/workflows/               pr.yml (sjekk) og publish.yml (publiser)
```

## Levere en addon (PR)
1. Legg filene i `addons/<id>/src/` (`mod.json` øverst, mappenavn = `id`).
2. `mod.json` må ha `version` (semver) og en eksplisitt `permissions`-liste (kan være tom).
3. Endrer du en addon som allerede er utgitt, må `version` økes. En utgitt versjon endres aldri.
4. Åpne en PR. CI kjører `validate_addon.py --streng` på hver endret addon og sjekker versjonsreglene.
5. Etter merge til `main` bygger CI `releases/<id>/<id>-<versjon>.zip`, regenererer `index.json`, committer det og setter taggen `<id>-<versjon>`.
6. Så lenge GitHub Actions-minuttene er brukt opp (til januar 2027), kjører ikke CI. Da kjører hver addon-PR selv `python tools/bygg_indeks.py bygg` og legger ved den nye zip-en i `releases/` og den oppdaterte `index.json`. Krasjer `index.json` med en annen PR, kjør `bygg` på nytt etter at du har slått sammen med `main`. Når CI går igjen, finner `publish.yml` ingenting nytt og hopper over.

Lokalt: `python tools/bygg_indeks.py sjekk [id]` og `python tools/bygg_indeks.py bygg`. Trenger bare Python 3.

## Holde validatoren ajour
Validatoren er en kopi fra spillrepoet. Etter API-endringer i spillet:
```
python tools/sync_validator.py /sti/til/terranovix
```
og commit `tools/validator/` og `docs/api/` (commit-id-en står i `tools/validator/SPILL_COMMIT`). `--motor` (ekte mod-motor) kjøres ikke i CI ennå.

## `index.json`
Format 1, se punkt 2 i planen. Feltene `url`, `sha256`, `size`, `validated_api` og `versions` fylles av CI; resten kopieres fra `mod.json`.
