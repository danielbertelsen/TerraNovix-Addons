# TerraNovix official addons

Marked for TerraNovix-addons. Repoet inneholder bare struktur, verktøy og CI. Spillet henter `index.json` herfra («Hent addons»). Zip-ene ligger i GitHub Releases (feltet `download`), ikke i git. Spillbygg fra før punkt 672 kan ikke laste dem ned og må oppdateres. Lisens: se [LICENSE.md](LICENSE.md), kilder: [KREDITT.md](KREDITT.md).

```
index.json                       generert av CI etter merge, aldri i en PR
addons/<id>/src/                 addonens filer (mod.json øverst)
addons/<id>/CHANGELOG.md         valgfritt
docs/api/                        API-docs fra spillrepoet (liste, oversikt, endringslogg), kopiert av sync_validator
tools/bygg_indeks.py             sjekk, bygg og indeks
tools/sync_validator.py          henter validatoren fra spillrepoet
tools/validator/                 kopi av validate_addon.py med det den trenger
.github/workflows/               pr.yml (sjekk) og publish.yml (publiser)
```

## Levere en addon (PR)
1. Legg filene i `addons/<id>/src/` (`mod.json` øverst, mappenavn = `id`).
2. `mod.json` må ha `version` (semver) og en eksplisitt `permissions`-liste (kan være tom).
3. Endrer du en addon som allerede er utgitt, må `version` økes. En utgitt versjon endres aldri.
4. Åpne en PR **uten `index.json`**. To PR-er som begge endrer `index.json` får konflikt, så sjekken i CI feiler hvis de er med. Har du kjørt `bygg` lokalt: `git checkout origin/main -- index.json` (zip-ene i `releases/` ignoreres av git).
5. CI kjører `validate_addon.py --streng` på hver endret addon og sjekker versjonsreglene.
6. Etter merge til `main` bygger `publish.yml` zip-en, legger den i en GitHub Release `<id>-<versjon>` (som også lager taggen), regenererer `index.json` og committer den. Feiler den (rød kjøring på `main`), blir ingenting utgitt før det er rettet, for eksempel når to PR-er har brukt samme versjonsnummer: øk `version` i en ny PR. Versjonssjekken bruker taggene (`git fetch --tags` lokalt).

Lokalt: `python tools/bygg_indeks.py sjekk [id]` og `python tools/bygg_indeks.py bygg`. Trenger bare Python 3.

## Holde validatoren ajour
Validatoren er en kopi fra spillrepoet. Etter API-endringer i spillet:
```
python tools/sync_validator.py /sti/til/terranovix
```
og commit `tools/validator/` og `docs/api/` (commit-id-en står i `tools/validator/SPILL_COMMIT`). `--motor` (ekte mod-motor) kjøres ikke i CI ennå.

## `index.json`
Format 1, se punkt 2 i planen. Feltene `url`, `download`, `sha256`, `size`, `validated_api` og `versions` fylles av CI; resten kopieres fra `mod.json`. `older` (også fra CI) holder eldre utgaver med andre krav (`api`, `requires`), så et eldre spill får den nyeste det kan bruke.
