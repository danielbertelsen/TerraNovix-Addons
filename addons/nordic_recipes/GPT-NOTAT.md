# Nordic Recipes: notat til GPT og neste økt

**Hva det er:** gjenstandslista og (senere) oppskriftsvinduet, bygget som en vanlig addon så andre kan lage sin egen variant. Alt tungt ligger i core: elementet `catalog` (søk i C++, tegner bare siden som vises), sidepaneler (`dock = true`) og taster over gjenstander (`context = "item"`). Se `docs/api/` og «Vinduer fra addons» i spillrepoet.

| Fil | Gjør |
|---|---|
| `src/sources.lua` | Finner alt som lager eller bruker en gjenstand: håndverk og ovn (`recipes.*`), maskiner (`production.recipes`), drops fra blokker og dyr (`blocks.list`, `mobs.types`) og egne oppskrifter fra andre addons. Tar bort alt med avslåtte gjenstander. |
| `src/recipes.lua` | Panelet til venstre: viser oppføringene som elementet `recipe`, tastene R og U, blaing, klikk videre, favoritter (`tnx.data`, per spiller per verden) og «Legg inn»/Shift-klikk (`ui.fill_recipe`). |
| `src/main.lua` | Åpner sidepanelet når spilleren kommer inn, tasten I skjuler og viser det, klikk i kreativ gir gjenstanden. |

## For andre addons

Legg `"optional_depends": ["nordic_recipes"]` i mod.json. Uten Nordic Recipes skjer ingenting.

**Egne oppskrifter** (bier, handel, noe en maskin gjør uten oppskrift): feltene er de samme som i elementet `recipe` (se `docs/Vinduer-fra-addons.md` i core).
```lua
tnx.extend("nordic_recipes:recipes", "mymod:honey", { layout = "flow", station = "mymod:hive", time = 60,
  inputs = { { item = "base:flower" } }, outputs = { { item = "mymod:honey", count = 1, chance = 0.5 } } })
```

**Maskinens eget oppsett:** id-en er maskinen (din egen), `slots` sier hvilken rute hver buffer står i (`x` 0-9, `y` 0-7), `arrow` hvor pilen står. Mangler en buffer i `slots`, brukes standardoppsettet (inn og ut på rad).
```lua
tnx.extend("nordic_recipes:machine_views", "mymod:crusher", { arrow = { x = 2, y = 0 },
  slots = { ["#mymod:ore"] = { x = 0, y = 0 }, ["mymod:dust"] = { x = 4, y = 0 }, ["base:gravel"] = { x = 4, y = 1 } } })
```

**Ikke gjort:** at lista er skjult huskes ikke til neste gang spilleren kommer inn. Panelet tegnes ikke på nytt når noe låses opp mens det står åpent; neste klikk eller åpning viser det. Nordic Ores trenger ikke eget maskinoppsett (én plass inn, én ut). Nordic Smithing legger inn smelting, legering og støping som egne oppskrifter (`recipe_views.lua`). Dyr vises som egget sitt. Nivånavnene i verktøykravet er basens materialer (stein, kobber, jern, diamant); et verktøymateriale fra en annen addon nevnes ikke.
