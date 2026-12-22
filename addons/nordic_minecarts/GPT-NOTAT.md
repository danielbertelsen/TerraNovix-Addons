# Nordic Minecarts: notat til GPT og neste økt

**Hva det er:** skinner og én vogn. Alt tungt går i C++ i kjernen (kurvemesh, kurveverktøy, banefølging); Lua-filene er lim for sjeldne hendelser.

| Fil | Gjør |
|---|---|
| `src/rails.lua` | Kurveprofil `nordic_minecarts:rail` (1 blokk bred: to skinner, sviller hver 0,5 blokk, `keep_up`, `ride` 0,16), skinnelegger `rail_tool` (`curve_tool` med `path = true`, 1 skinne per 2 blokker), skinnenøkkel `wrench` (tar nærmeste skinne bort og gir tilbake skinner). |
| `src/cart.lua` | Vognblokka, strukturen `nordic_minecarts:cart` og høyreklikk med `minecart` på en skinne: `subgrids.spawn`, spilleren settes i setet, `seat_input` (W/S) starter/stopper `subgrids.follow` på banen. |
| `src/recipes.lua` | Arbeidsbenk. |
| `tests/nm_godot_test.gd` | Ekte verden i Godot: skinne, vogn settes ut, kjører. `bash tests/kjor_godot_test.sh <terranovix>`. |

**Kjente grenser (ikke gjort):** ingen sporveksel, signalskinner, drevne skinner eller bremseskinner; vogna kan ikke plukkes opp igjen (bare tas av skinnen); flere vogner kobles ikke; styring bare W/S (fram/bak langs banen). Skinnene har ingen kollisjon (man går over dem).

**Teksturer:** plassholdere, oppført i artifacten «Missing textures». `textures/nordic_minecarts/{blocks,items}/<navn>.png`, 16x16.
