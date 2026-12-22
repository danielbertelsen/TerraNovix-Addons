# Nordic Circuits: notat til GPT og neste økt

**Hva det er:** kretser som i Red Power. Signalnettet, flateledningene og kontaktblokkene går i C++ i kjernen; Lua-filene er bare lim for sjeldne hendelser.

| Fil | Gjør |
|---|---|
| `src/wires.lua` | Rød ledning: `shape = "wire"` (flateledning, API 1.187) med signalrollen `repeater`, så den ikke mister styrke, og kanal `"*"` (kobler til alle farger). Isolerte ledninger i 16 farger (én kanal per farge) og buntkabel (`bundle` med alle 16, API 1.193). Alle andre noder har også kanal `"*"`. |
| `src/inputs.lua` | Spak, knapper (bytter til `_on`-blokk), trykkplater og snubletråd (`contact = true`, `block_entered`/`block_left`). |
| `src/lamps.lua` | 16 farger, av/på-blokk; `light` 15 og `emissive` 3 på på-blokka. Sjekker nivået 0,5 s etter et bytte. |
| `src/gates.lua` | OG, ELLER, IKKE, RS-lås, forsinker som porter i kjernen (`role = "gate"`, C++, API 1.193). De fire dreiningene (`<id>`, `_rw`, `_rn`, `_re`) er fortsatt egne blokker til `rotates` virker på `shape = "boxes"` (525), og porten snus mot spilleren når den settes. Forsinkeren: høyreklikk gir 1–4 steg (`signal.set_delay`). |
| `src/piston.lua` | Skyver opptil 12 blokker med `world.move_region`; hodet settes i `region_moved`. Stopper ved `unbreakable`/`protected`. |
| `src/dispenser.lua` | Ved stigende signal: én gjenstand fra kista bak, inn i kista foran eller ut som drop. |
| `src/recipes.lua` | Arbeidsbenk; lampefarger bare med Nordic Farming. |
| `tests/nc_godot_test.gd` | Ekte verden i Godot: ledning, spak, knapp, plate, porter, forsinker, stempel. Kjør `bash tests/kjor_godot_test.sh <terranovix>` (trenger `tools/godot_oppsett.sh` og `godot --import` først). Dispenseren er ikke med (kistene bor i spillserveren). |

**Retninger:** dreide blokker heter `<id>` (forside sør), `_rw`, `_rn`, `_re`. Venstre/høyre er sett fra porten mot utgangen (`util.lua`).

**Grenser (core-punkt i oppgavelista):**
- 517 én ledningstype per rute (isolerte og bunt finnes fra 0.2.0; flere typer i samme rute kommer i core senere).
- 518 stempel/dispenser/porter kan ikke vende opp eller ned.
- 519 dispenseren har ikke eget lager.

**Teksturer:** plassholdere, oppført i artifacten «Missing textures». Navn: `textures/nordic_circuits/blocks/<navn>.png`, 16×16.
