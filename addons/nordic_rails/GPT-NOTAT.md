# Nordic Rails: notat til GPT og neste økt

**Hva det er:** gruvevogner på smale skinner (`src/carts/`) og brede tog spilleren bygger selv (`src/trains/`). Til punkt 865 var det to addons. Bevegelsen (banefølging, koblinger, kurvemesh, kurveverktøy) er C++ i kjernen; Lua legger ruta og svarer på klikk. Mens et tog kjører, regner Lua to ganger i sekundet; gruvevognene bare ved hendelser.

| Fil | Gjør |
|---|---|
| `src/tracks.lua` | Felles: spor nær et punkt (med en huskeboks per spor), ta opp spor, stillingen til en sporveksel (`tnx.data`, `sw:x:y:z`), koblingene til et kjøretøy. |
| `src/switches.lua` | Felles: sporvekselnøkkelen. Den tar den nærmeste vekselen av de to slagene. |
| `src/recipes.lua` | Arbeidsbenk, for begge. |
| `src/carts/rails.lua` | Kurveprofil `nordic_rails:rail` (1 blokk bred, `keep_up`, `ride` 0,16), skinnetanga `rail_tool` (`curve_tool` med `path`, `center`, `split`, `sneak_use`), å ta opp skinner og å finne sporvekslene. |
| `src/carts/plates.lua` | Driv-, bremse- og signalskinna: tynne blokker mellom skinnene. Av/på er to blokker. `set_on(x, y, z, on)` er det ene stedet de slås av og på: signaler går også gjennom den (platene er mottakere: signal = kjør). `switch_motor` er en mottaker som setter vekselen med `rails.set_switch`. Signalskinna er en kontaktblokk (`contact`) og sender (`register_signal_node`, kanal `*`). |
| `src/carts/route.lua` | Én bane per tog, satt sammen av skinnene bak og foran, med platene den går over. Lages på nytt under samme id lenge før den tar slutt, så farten beholdes. |
| `src/carts/run.lua` | Turene: den første vogna følger ruta, kjernen drar resten (`chain`). Fører med tast, eller rulling (64 blokker) etter en drivskinne. |
| `src/carts/cart.lua` | Vognblokkene, å sette ut, ta opp og koble vogner, setet og tastene. |
| `src/trains/track.lua` | Kurveprofilen `nordic_rails:track`, skinnetang (`track_layer`), stigningsgrense, advarsel om trangt spor. |
| `src/trains/blocks.lua` | Blokkene i understell og boggi, strukturmalene, førersetet. Nesa på en vogn er +x. |
| `src/trains/route.lua` | Ruta til et tog: én bane (`paths.create`) satt sammen av sporene, med vekselvalg. |
| `src/trains/cars.lua` | Sette ut vogn og boggier, drivboggi, ta opp vogn og spor, oversikt over et helt tog. |
| `src/trains/bore.lua` | Tunnelboren: ett steg (1 blokk) om gangen, to ganger i sekundet mens den går. Planen (punktene foran enden av sporet) er med i ruta som `extra` til `Route.build`; sporet legges 2 blokker om gangen ved å bytte ut kurven under samme id. `D.start/stop/set/turn/status` er for vinduet og for en styringsluke (punkt 877). |
| `src/trains/layer.lua` | Hva ett steg av tunnelen skal grave og tette. Bare lesing. |
| `src/trains/bore_window.lua` | Vinduet på styreskapet. |
| `src/trains/couple.lua` | Klikk på koblingsbjelken, automatisk kobling. |
| `src/trains/effects.lua` | Hjul, lyd og eksos: `fx.set` på boggiene og eksosrørene, regnet ut på nytt to ganger i sekundet for togene i drift. |
| `src/trains/power.lua` | Vekt, trekkraft i bakker, bremser og brensel. Alle tallene som skal balanseres, står øverst. |
| `src/trains/signals.lua` | Lyssignaler: strekninger, hvilke vogner som står der, og hvilke tog som har holdt av en strekning. |
| `src/trains/cargo.lua` | Lasteramper, luker, og væskeutgavene med Nordic Logistics (valgfri). Går én gang i sekundet når det finnes ramper. |
| `src/trains/stations.lua` | Stasjonsskiltene: navn, vindu og punktet på sporet. |
| `src/trains/auto.lua` | Kjørecomputeren: vindu, valg av vei, sporveksler og pådrag for tog uten fører. Farten styres fortsatt av `drive.lua`. |
| `src/trains/electric.lua` | Matestasjonene (multiblokk med 22 kV-klemme på toppen): hvilket spor de når, og energien togene tar fra dem. |
| `src/trains/drive.lua` | Førersete, pådrag, bremselengde, stopp foran hindringer, HUD. |
| `tests/kjor_tester.sh <terranovix>` | C++-test mot den ekte mod-motoren: gruvevogner, tog, og begge i samme verden (`test_both`). |
| `tests/kjor_tog_spill_test.sh <terranovix> [bildemappe]` | Togene i det ekte spillet: stå på dekket, sett deg, kjør. Med bildemappe også bilder. |
| `TEST=nt_bore_spill_test.gd bash tests/kjor_tog_spill_test.sh <terranovix> [bildemappe]` | Tunnelboren i det ekte spillet: gjennom stein og vann, last i vogna, gjennom en kiste og en ovn med noe i, og stopp når føreren går av. |
| `tests/kjor_vogn_spill_test.sh <terranovix> [bildemappe]` | Gruvevognene i det ekte spillet, med en lampe fra Nordic Circuits. |
| `tests/kjor_vogn_godot_test.sh <terranovix>` | En gruvevogn i en ekte verden i Godot, rett fram og gjennom en veksel. |

**Vogner og tog i samme addon**
- `seat_input`, `item_used`, `timer` og `block_changed` når nå begge halvdelene. Sjekk taggen (`nordic_rails:cart`, `:car`, `:bogie`) og bruk egne navn på timere (`cart_scrap` mot `scrap`).
- Rutene er med vilje hver sin `route.lua`: en gruvevogn velger gren etter retningen i skjøten og legger ruta 64 blokker fram, et tog ser 8 blokker inn i grenen, planlegger og snur.
- Grensene per addon deles: 512 spor (kurver), 256 timere, 128 effekter.
- `tracks.near` finner også skinner en annen addon har lagt når `mod` ikke er gitt (gruvevognene). Togene ser bare egne spor.

**Må huskes (tog)**
- `subgrids.spawn` med `yaw` dreier blokkene i malen, ikke kjøretøyet: lokal +x følger da ikke nesa. Vogner settes derfor ut med yaw 0 og flyttes på plass med `teleport` og `follow`.
- Ruta må legges på nytt under **samme bane-id** og `follow` kalles med ny `at` i samme hendelse. En ny id stabler vognene oppå hverandre.
- En rute skal aldri gå over samme spor to ganger, ellers finner kjernen feil plass til en nykoblet vogn (sløyfer).
- `subgrids.follow` med `stop_at` bak kjøretøyet stopper ikke. Derfor `halt` når det er fritt mindre enn 0,05 blokker.
- Boksen til et subgrid låses når det settes ut. Rungene i hjørnene må derfor være med i malen.
- Klikk om bord (API 1.204) har `frame` = vogna og vognas egne celler. `C.clicked(e)` gir vogna; `item_used` i `cars.lua` regner om til verdenen. Klikkene kommer bare når `api` i mod.json er 1.204 eller nyere.
- Koblingsbjelken svarer bare på tom hånd, så man kan bygge på den. Førersetet har `interact = "mod"` og bruker alle klikk (snik for å bygge mot det).
- En addon har høyst 128 `fx.set`: 96 går til boggier og 24 til eksosrør. Boggier i ro gir fra seg plassen først.
- `tools/lag_effekter.py <terranovix>` lager hjulmodellen og lydene med kode. `wheelset.glb` må dekke blokkhjulene i `blocks.lua`.

- Et tog holder av hele strekningen det kjører på (`claims`), ikke bare der vognene står. Ellers slipper et signal i den andre enden inn et tog imot.
- Blokker satt med `world.set_block` om bord er på plass først i neste steg. Derfor venter «ta opp vogn» litt før kjøretøyet løses opp.
- Væskeluka er et lite lager i `tnx:fluid`-nettet om bord. Prioriteten byttes ved rampa: -50 under lasting (tankene trekker fra luka), 50 under lossing. Nye tanker i Logistics virker uten endring her så lenge de er lager i `tnx:fluid`.
- Vekta er `subgrids.body(id, { gravity = false })` som gir massen og slås av igjen med en gang. En tom tabell avvises. Egne blokker har `density` 250, ellers er bare dekket på 15 blokker over 110 tonn. Vekta leses når toget starter eller kobles om, ikke mens det kjører. Innholdet (`cargo` i `power.lua`) er 5 kg ganger gjenstandens `weight` (standard 1, fra `items.list`), og tettheten for væske. Hvilke blokker som kan ha noe i seg, huskes i `holds`.
- Testene kjører i kreativ (`look(yaw, false)` er survival). Kistene om bord bor på den interne serveren (`main._host.game.containers_net`).
- Et tog uten fører langt fra spillere må holde chunkene selv (`tnx.chunks.hold`), ellers sier `follow` `not_loaded` og toget står. Budsjettet er 64 chunker for hele addonen.
- `Route.plan` kan snu underveis: den gir da bare veien til snupunktet (`turn = true`), og resten finnes når toget står der. Hele toget må forbi vekselen med 5 blokkers klaring (`SWITCH_ROOM` + 2). En veksel toget står over, gir bare den veien den ligger. Veksler med mer enn to veier videre støttes ikke av computeren.
- Veggene er samme grå tekstur med `tint` per farge (`B.PAINT` i `blocks.lua`): en ny farge er én linje i tabellen, navn i `lang` og ingen ny tekstur.
- Registrer aldri blokker i en `pairs()`-løkke: rekkefølgen må være lik hos server og klient, ellers får ingen koblet seg til. `test_order` sjekker det.
- Mateskapet er kontrolleren i en multiblokk og et lager i `tnx:power` med port bare opp, og virker bare når stasjonen er formet. Hele delen finnes bare når Nordic Power er lastet. Toget tar energi ved å skrive `level` i `tnx:grid_node`. Nivået huskes i `tnx.data`, for `grid.info` er `nil` i ulastet land.
- `tests/kjor_tester.sh` kjører togtesten i seks deler (del 6 er tunnelboren) samtidig. Spilltesten for tog bruker også `nordic_power`.

**Ikke laget ennå:** klokkeslett i ruta, synlig koblingsstang, vogner på dimensjoner utenom hovedverdenen.

**Kjente grenser (gruvevogner):** vogner med kiste lastes og losses for hånd; en vogn som ruller inn der verdenen ikke er lastet, stanser der; platene følger ikke helningen i en bakke.

**Teksturer:** gruvevognene er 64x64 (`tools/lag_teksturer_vogner_050.py`). Togene: plassholdere, 16x16 (`wheel` 32x32), `textures/nordic_rails/{blocks,items}/<navn>.png`, oppført i artifacten «Missing textures».
