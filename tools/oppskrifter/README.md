# Oppskriftsoversikt (punkt 782)

    bash tools/oppskrifter/run.sh <sti til TerraNovix> [ut-mappe]

Bare et utvalg addons (ta med det de avhenger av, i `depends` i mod.json; uten `nordic_recipes` mangler det smelteverket og støpingen lager):

    ONLY="nordic_smithing nordic_machines" bash tools/oppskrifter/run.sh <sti til TerraNovix>

Starter spillet uten vindu med base og alle addonene, henter alt spillet kjenner (også det Lua registrerer) og regner ut:

- `priser.csv`: hva hver ting koster i råvarer, og hvilken hakke som skal til (0 ingen, 1 stein, 2 kobber, 3 jern, 4 diamant).
- `funn.json`: `missing` (kan ikke skaffes), `no_process` (krever en prosess ingenting gir), `loops` (gir mer enn de tar),
  `yields` (barrer per råmalm), `unused`, `early` (maskindel med høyt tier som kan lages tidlig), `odd` og `two_ways` (priser som skiller seg ut).
- `grid` i `funn.json` (punkt 889, `grid.py`): `not_in_grid` er oppskrifter for hånd eller arbeidsbenk som rutenettet ikke kan lage
  (`process` eller med tid), og `clashes` er to oppskrifter som fyller de samme rutene med ulikt resultat. Begge skal være tomme,
  bortsett fra det som er for stort for 3 × 3 (i dag de fire båtsettene i Nordic Boats).

`bash tools/oppskrifter/rutenett_test.sh <sti til TerraNovix>` legger hver eneste oppskrift i det ekte rutenettet (2 × 2 for hånd, 3 × 3 ved stasjonen), slik Shift-klikk i Nordic Recipes gjør, og feiler hvis noe annet enn oppskriftens egen ting kommer ut.

Kjør også hver addon for seg (`ONLY="<addon> <det den avhenger av> nordic_recipes"`): `missing` viser da hva addonen ikke klarer alene.

Det bare skript gir spilleren (fiske, egg, olje ...) står i `sources.json`. Legg til en linje når et nytt skript deler ut noe.
Prisen er billigste vei. Vekten per råvare (1–6 etter hakke) brukes bare til å sammenligne.
