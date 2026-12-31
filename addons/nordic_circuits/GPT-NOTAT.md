# Nordic Circuits: notat til GPT og neste økt

**Hva det er:** kretser som i Red Power. Signalnettet, flateledningene og kontaktblokkene går i C++ i kjernen; Lua-filene er bare lim for sjeldne hendelser.

| Fil | Gjør |
|---|---|
| `src/wires.lua` | Bar ledning (lyser med signal, `wire.lit`): `shape = "wire"` (flateledning, API 1.187) med signalrollen `repeater`, så den ikke mister styrke, og kanal `"*"` (kobler til alle farger). Isolerte ledninger i 16 farger (én kanal per farge) og buntkabel (`bundle` med alle 16, API 1.195). Alle andre noder har også kanal `"*"`. |
| `src/inputs.lua` | Spak, knapper (bytter til `_on`-blokk), trykkplater og snubletråd (`contact = true`, `block_entered`/`block_left`). |
| `src/lamps.lua` | 16 farger, av/på-blokk; `light` 15 og `emissive` 3 på på-blokka. Sjekker nivået 0,5 s etter et bytte. |
| `src/gates.lua` | OG, ELLER, IKKE, RS-lås, forsinker som porter i kjernen (`role = "gate"`, C++, API 1.195). De fire dreiningene (`<id>`, `_rw`, `_rn`, `_re`) er egne blokker fra før `rotates` virket på `shape = "boxes"` (525), og porten snus mot spilleren når den settes. Forsinkeren: en blokk per tid (`delay`, `delay_2` … `delay_5` = 0,2–1,0 s), pinnen på plata viser tiden; høyreklikk bytter blokk. |
| `src/piston.lua` | Skyver opptil 12 blokker med `world.move_region`; hodet settes i `region_moved`. Stopper ved `unbreakable`/`protected`. Alle seks retninger (`up_down`). |
| `src/dispenser.lua` | Eget lager (`storage = { slots = 9 }`). Ved stigende signal: én gjenstand derfra, inn i kista foran eller ut som drop. Alle seks retninger. |
| `src/plc.lua` | PLS (0.5.0): blokkene, strømmen (omformer 230 V → eget 24 V-nett `nordic_circuits:dc`), bussrollene og navn på nye porter. Alt som regnes, går i kjernen (`docs/PLS.md`, `docs/IO-og-buss.md` i spillet). |
| `src/plc_window.lua` | Editoren (fanene FBD og Lua) og navnevinduet. Lua-fanen tegnes på nytt én gang i sekundet; FBD-fanen får bare nye verdier (`ui.live`, fire ganger i sekundet), siden et nytt vindu bygger skjemaet på nytt. I `tnx.data`: kladden (`draft:x,y,z`) og skjemaet (`fbd:x,y,z`). |
| `src/screen.lua` | Skjermen (0.7.0). Feltene er en komponent (`nordic_circuits:screen`) som vises på bussen med `register_io`, så PLS-en skriver dem uten Lua her. `component_changed` tegner skjermen på nytt med `fx.set`, høyst fire ganger i sekundet. Stedene ligger i `tnx.data` (`screens`), siden effekter ikke lagres. Høyst 512. |
| `src/hatch.lua` | Signalluka (0.9.0): en bussport uten buss (`ports = {}`) med eget program, så kjernen gjør alt per steg. Vinduet med farger og funksjoner. Merkelappen `tnx:control_hatch` = I/O-porten (heter PLS-luke i spillet) og signalluka; andre addoner skriver `"#tnx:control_hatch"` i veggene sine. |
| `src/hatch_program.lua` | Oppsettet til programmet og tilbake. Hver farge er en linje `--@ farge\|retning\|…` øverst i programmet, så det finnes bare ett sted. Test: `lua5.4 tests/test_hatch.lua`. |
| `src/fbd_kinds.lua` | Blokkene i FBD: porter, felt og farger. Valgene i inn- og utblokkene kommer fra bussen. |
| `src/fbd_compile.lua` | Skjema til Lua (`compile`), og fra en feil i Lua tilbake til blokka (`find_error`). Verdiene ligger i `out.v`, tilstanden til timere og låser i `mem.s`. Test: `lua5.4 tests/test_fbd.lua`. |
| `src/recipes.lua` | Arbeidsbenk; lampefarger bare med Nordic Farming. |
| `tests/plc_spill_test.gd` | PLS-en i det ekte spillet med Nordic Power og Nordic Farming: kvern styrt fra en spak, først i Lua og så i FBD, og så en skjerm med knapp over to bussradioer. Kjør `bash tests/kjor_plc_test.sh <terranovix> [mappe for bilder]`. |
| `tests/hatch_spill_test.gd` | Begge lukene i veggen på reaktoren i Nordic Nuclear, satt opp i vinduet. `TEST=hatch_spill_test bash tests/kjor_plc_test.sh <terranovix> [mappe for bilder]`. |
| `tests/nc_godot_test.gd` | Ekte verden i Godot: ledning, spak, knapp, plate, porter, forsinker, stempel, plassering opp/ned, dispenser. Kjør `bash tests/kjor_godot_test.sh <terranovix>` (trenger `tools/godot_oppsett.sh` og `godot --import` først). |

**Retninger:** dreide blokker heter `<id>` (forside sør), `_rw`, `_rn`, `_re`, og for knapp, stempel og dispenser `_ru` (opp) og `_rd` (ned). Venstre/høyre er sett fra porten mot utgangen (`util.lua`).

**Grenser (core-punkt i oppgavelista):**
- 517 én ledningstype per rute (isolerte og bunt finnes fra 0.2.0; flere typer i samme rute kommer i core senere).
- Portene og spaken vender bare i de fire vannrette retningene.

**Teksturer:** plassholdere, oppført i artifacten «Missing textures». Navn: `textures/nordic_circuits/blocks/<navn>.png`, 16×16.
