# Nordic Minecarts: notat til GPT og neste økt

**Hva det er:** skinner og én vogn. Alt tungt går i C++ i kjernen (kurvemesh, kurveverktøy, banefølging); Lua-filene er lim for sjeldne hendelser.

| Fil | Gjør |
|---|---|
| `src/rails.lua` | Kurveprofil `nordic_minecarts:rail` (1 blokk bred, `keep_up`, `ride` 0,16), skinnetanga `rail_tool` (`curve_tool` med `path`, `center`, `split`, `sneak_use`), å ta opp skinner og å bytte sporveksel (`tnx.data` per blokk, `sw:x:y:z`). |
| `src/plates.lua` | Driv-, bremse- og signalskinna: tynne blokker mellom skinnene. Av/på er to blokker. `set_on(x, y, z, on)` er det ene stedet de slås av og på: signaler går også gjennom den (platene er mottakere: signal = kjør). `switch_motor` er en mottaker som setter vekselen med `rails.set_switch`. Signalskinna er en kontaktblokk (`contact`) og sender (`register_signal_node`, kanal `*`). |
| `src/route.lua` | Én bane per tog, satt sammen av skinnene bak og foran, med platene den går over. Lages på nytt under samme id lenge før den tar slutt, så farten beholdes. |
| `src/train.lua` | Turene: den første vogna følger ruta, kjernen drar resten (`chain`). Fører med tast, eller rulling (64 blokker) etter en drivskinne. |
| `src/cart.lua` | Vognblokkene, å sette ut, ta opp og koble vogner, setet og tastene. |
| `src/recipes.lua` | Arbeidsbenk. |
| `tests/minecarts_test.cpp` | Den ekte mod-motoren, sekunder: `bash tests/kjor_tester.sh <terranovix>`. |
| `tests/nm_godot_test.gd` | Ekte verden i Godot: `bash tests/kjor_godot_test.sh <terranovix>`. |
| `tests/nm_spill_test.gd` | Hele spillet med spillerens klikk, og en lampe fra Nordic Circuits: `bash tests/kjor_spill_test.sh <terranovix> [mappe for bilder]`. |

**Kjente grenser:** vogner med kiste lastes og losses for hånd; en vogn som ruller inn der verdenen ikke er lastet, stanser der; platene følger ikke helningen i en bakke.

**Teksturer:** `textures/nordic_minecarts/{blocks,items}/<navn>.png`, 64x64. De nye i 0.5.0 lages av `tools/lag_teksturer_050.py`.
