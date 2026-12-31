# Oppskriftsoversikt (punkt 782)

    bash tools/oppskrifter/run.sh <sti til TerraNovix> [ut-mappe]

Bare et utvalg addons (ta med det de avhenger av, i `depends` i mod.json; uten `nordic_recipes` mangler det smelteverket og støpingen lager):

    ONLY="nordic_smithing nordic_machines" bash tools/oppskrifter/run.sh <sti til TerraNovix>

Starter spillet uten vindu med base og alle addonene, henter alt spillet kjenner (også det Lua registrerer) og regner ut:

- `priser.csv`: hva hver ting koster i råvarer, og hvilken hakke som skal til (0 ingen, 1 stein, 2 kobber, 3 jern, 4 diamant).
- `funn.json`: `missing` (kan ikke skaffes), `no_process` (krever en prosess ingenting gir), `loops` (gir mer enn de tar),
  `yields` (barrer per råmalm), `unused`, `early` (maskindel med høyt tier som kan lages tidlig), `odd` og `two_ways` (priser som skiller seg ut).

Det bare skript gir spilleren (fiske, egg, olje ...) står i `sources.json`. Legg til en linje når et nytt skript deler ut noe.
Prisen er billigste vei. Vekten per råvare (1–6 etter hakke) brukes bare til å sammenligne.
