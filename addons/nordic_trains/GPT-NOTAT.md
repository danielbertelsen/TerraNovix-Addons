# Nordic Trains: notat til GPT og neste økt

**Hva det er:** brede tog spilleren bygger selv. Bevegelsen (banefølging, koblinger, kurvemesh) er C++ i kjernen; Lua legger ruta og svarer på klikk. Mens et tog kjører, regner Lua to ganger i sekundet, ellers ingenting.

| Fil | Gjør |
|---|---|
| `src/rails.lua` | Kurveprofilen `nordic_trains:track`, skinnetang (`track_layer`), stigningsgrense, advarsel om trangt spor. |
| `src/blocks.lua` | Blokkene i understell og boggi, strukturmalene, førersetet. Nesa på en vogn er +x. |
| `src/route.lua` | Ruta til et tog: én bane (`paths.create`) satt sammen av sporene, med vekselvalg. |
| `src/cars.lua` | Sette ut vogn og boggier, drivboggi, ta opp vogn og spor, oversikt over et helt tog. |
| `src/couple.lua` | Klikk på koblingsbjelken, automatisk kobling, sporvekselnøkkel. |
| `src/effects.lua` | Hjul, lyd og eksos: `fx.set` på boggiene og eksosrørene, regnet ut på nytt to ganger i sekundet for togene i drift. |
| `src/power.lua` | Vekt, trekkraft i bakker, bremser og brensel. Alle tallene som skal balanseres, står øverst. |
| `src/signals.lua` | Lyssignaler: strekninger, hvilke vogner som står der, og hvilke tog som har holdt av en strekning. |
| `src/cargo.lua` | Lasteramper, luker, og væskeutgavene med Nordic Logistics (valgfri). Går én gang i sekundet når det finnes ramper. |
| `src/stations.lua` | Stasjonsskiltene: navn, vindu og punktet på sporet. |
| `src/auto.lua` | Kjørecomputeren: vindu, valg av vei, sporveksler og pådrag for tog uten fører. Farten styres fortsatt av `drive.lua`. |
| `src/electric.lua` | Matestasjonene (multiblokk med 22 kV-klemme på toppen): hvilket spor de når, og energien togene tar fra dem. |
| `src/drive.lua` | Førersete, pådrag, bremselengde, stopp foran hindringer, HUD. |
| `tests/kjor_tester.sh <terranovix>` | C++-test mot den ekte mod-motoren (ca. 10 s etter at motoren er bygd): skjøt, veksel, kobling, rygging, opptak og full fart rundt en sløyfe. |
| `tests/kjor_godot_test.sh <terranovix> [bildemappe]` | Det ekte spillet: stå på dekket, sett deg, kjør. Med bildemappe også bilder. |

**Må huskes**
- `subgrids.spawn` med `yaw` dreier blokkene i malen, ikke kjøretøyet: lokal +x følger da ikke nesa. Vogner settes derfor ut med yaw 0 og flyttes på plass med `teleport` og `follow`.
- Ruta må legges på nytt under **samme bane-id** og `follow` kalles med ny `at` i samme hendelse. En ny id stabler vognene oppå hverandre.
- En rute skal aldri gå over samme spor to ganger, ellers finner kjernen feil plass til en nykoblet vogn (sløyfer).
- `subgrids.follow` med `stop_at` bak kjøretøyet stopper ikke. Derfor `halt` når det er fritt mindre enn 0,05 blokker.
- Boksen til et subgrid låses når det settes ut. Rungene i hjørnene må derfor være med i malen.
- Klikk om bord (API 1.204) har `frame` = vogna og vognas egne celler. `C.clicked(e)` gir vogna; `item_used` i `cars.lua` regner om til verdenen. Klikkene kommer bare når `api` i mod.json er 1.204 eller nyere.
- Koblingsbjelken svarer bare på tom hånd, så man kan bygge på den. Førersetet har `interact = "mod"` og bruker alle klikk (snik for å bygge mot det).
- En addon har høyst 32 `fx.set`: 24 går til boggier og 8 til eksosrør. Boggier i ro gir fra seg plassen først.
- `tools/lag_effekter.py <terranovix>` lager hjulmodellen og lydene med kode. `wheelset.glb` må dekke blokkhjulene i `blocks.lua`.

- Et tog holder av hele strekningen det kjører på (`claims`), ikke bare der vognene står. Ellers slipper et signal i den andre enden inn et tog imot.
- Blokker satt med `world.set_block` om bord er på plass først i neste steg. Derfor venter «ta opp vogn» litt før kjøretøyet løses opp.
- Væskeluka er et lite lager i `tnx:fluid`-nettet om bord. Prioriteten byttes ved rampa: -50 under lasting (tankene trekker fra luka), 50 under lossing. Nye tanker i Logistics virker uten endring her så lenge de er lager i `tnx:fluid`.
- Vekta er `subgrids.body(id, { gravity = false })` som gir massen og slås av igjen med en gang. En tom tabell avvises. Egne blokker har `density` 250, ellers er bare dekket på 15 blokker over 110 tonn. Vekta leses når toget starter eller kobles om, ikke mens det kjører. Innholdet (`cargo` i `power.lua`) er 5 kg per ting, siden API-et ikke lar en addon lese `weight` på en gjenstand, og tettheten for væske. Hvilke blokker som kan ha noe i seg, huskes i `holds`.
- Testene kjører i kreativ (`look(yaw, false)` er survival). Kistene om bord bor på den interne serveren (`main._host.game.containers_net`).
- Et tog uten fører langt fra spillere må holde chunkene selv (`tnx.chunks.hold`), ellers sier `follow` `not_loaded` og toget står. Budsjettet er 64 chunker for hele addonen.
- `Route.plan` kan snu underveis: den gir da bare veien til snupunktet (`turn = true`), og resten finnes når toget står der. Hele toget må forbi vekselen med 5 blokkers klaring (`SWITCH_ROOM` + 2). En veksel toget står over, gir bare den veien den ligger. Veksler med mer enn to veier videre støttes ikke av computeren.
- Veggene er samme grå tekstur med `tint` per farge (`B.PAINT` i `blocks.lua`): en ny farge er én linje i tabellen, navn i `lang` og ingen ny tekstur.
- Registrer aldri blokker i en `pairs()`-løkke: rekkefølgen må være lik hos server og klient, ellers får ingen koblet seg til. `test_order` sjekker det.
- Mateskapet er kontrolleren i en multiblokk og et lager i `tnx:power` med port bare opp, og virker bare når stasjonen er formet. Hele delen finnes bare når Nordic Power er lastet. Toget tar energi ved å skrive `level` i `tnx:grid_node`. Nivået huskes i `tnx.data`, for `grid.info` er `nil` i ulastet land.
- `tests/kjor_tester.sh` kjører testen i fem deler samtidig. Godot-testen bruker også `nordic_power`.

**Ikke laget ennå:** klokkeslett i ruta, synlig koblingsstang, vogner på dimensjoner utenom hovedverdenen.

**Teksturer:** plassholdere, 16x16 (`wheel` 32x32), `textures/nordic_trains/{blocks,items}/<navn>.png`, oppført i artifacten «Missing textures».
