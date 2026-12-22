# Nordic Circuits: notat til GPT og neste økt

**Hva det er:** kretser som i Red Power. Signalnettet, flateledningene og kontaktblokkene går i C++ i kjernen; Lua-filene er bare lim for sjeldne hendelser.

| Fil | Gjør |
|---|---|
| `src/wires.lua` | Rød ledning: `shape = "wire"` (flateledning, API 1.187) med signalrollen `repeater`, så den ikke mister styrke. |
| `src/inputs.lua` | Spak, knapper (bytter til `_on`-blokk), trykkplater og snubletråd (`contact = true`, `block_entered`/`block_left`). |
| `src/lamps.lua` | 16 farger, av/på-blokk; `light` 15 og `emissive` 3 på på-blokka. Sjekker nivået 0,5 s etter et bytte. |
| `src/gates.lua` | OG, ELLER, IKKE, RS-lås, forsinker som PLS-blokker med fast program. PLS-en kjenner ikke dreide varianter, så de fire dreiningene (`<id>`, `_rw`, `_rn`, `_re`) er egne blokker, og porten snus mot spilleren når den settes. Utgangsport bare foran. |
| `src/piston.lua` | Skyver opptil 12 blokker med `world.move_region`; hodet settes i `region_moved`. Stopper ved `unbreakable`/`protected`. |
| `src/dispenser.lua` | Ved stigende signal: én gjenstand fra kista bak, inn i kista foran eller ut som drop. |
| `src/recipes.lua` | Arbeidsbenk; lampefarger bare med Nordic Farming. |
| `tests/nc_godot_test.gd` | Ekte verden i Godot: ledning, spak, knapp, plate, porter, forsinker, stempel. Kjør `bash tests/kjor_godot_test.sh <terranovix>` (trenger `tools/godot_oppsett.sh` og `godot --import` først). Dispenseren er ikke med (kistene bor i spillserveren). |

**Retninger:** dreide blokker heter `<id>` (forside sør), `_rw`, `_rn`, `_re`. Venstre/høyre er sett fra porten mot utgangen (`util.lua`).

**Grenser (core-punkt i oppgavelista):**
- 517 én ledningstype per rute, ingen isolerte ledninger eller buntkabel.
- 518 stempel/dispenser/porter kan ikke vende opp eller ned.
- 519 dispenseren har ikke eget lager.
- 520 portene er PLS-programmer: høyst 512 per verden, egen Lua-sandkasse hver.

**Teksturer:** plassholdere, oppført i artifacten «Missing textures». Navn: `textures/nordic_circuits/blocks/<navn>.png`, 16×16.
