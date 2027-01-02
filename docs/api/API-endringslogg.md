# Endringslogg for mod-API-et

Versjon er `hoved.del` (ADR 0011). Hoveddelen øker når noe bryter gamle addons, deldelen når vi bare legger til. Loggen lages av `python tools/api_docs.py`: nye endringer skrives i `endringer/` ([[endringer/LES_MEG|slik]]), ikke her.

Oversikten over hele API-et (områder, funksjoner, kort versjonstabell) står i [[docs/API-oversikt|API-oversikt]]. Numrene 1.44, 1.49, 1.201 og 1.209 finnes ikke: de ble hoppet over da PR-er ble renummerert før de ble merget.

## 1.299 (2027-01-02, Strukturer på havbunnen (punkt 941))
- `placement.water = [min, maks]` i `register_structure`: strukturen står på bunnen under så dypt vann (vrak, garn).
- Test: `native/bench/seabed_test.cpp`.
- Egenskaper: `structure_water_depth`.

## 1.298 (2027-01-02, Mer liv på havbunnen (punkt 941))
- **`tnx.register_seabed(definition)`** og `seabed` i `worldgen.json`: rygger, groper, bunnblokker og vekster i flekker under vann (`docs/Havbunn.md`).
- Blokker: `"waterlogged": true` for ting som ikke er kryss og ligger i vannet.
- Den som svømmer i tare eller andre vekster under vann, er nå under vann (før så det tørt ut der).
- Test: `native/bench/seabed_test.cpp`.
- Egenskaper: `worldgen_seabed`.

## 1.297 (2027-01-02, Kort F3-visning (punkt 939) og ramme rundt HUD-elementer (punkt 940))
- **F3** viser en kort info-tekst (FPS, verste bildetid, posisjon, biom, versjon, skjermkort). **Shift+F3** viser alle tallene. Samme tast skjuler den igjen.
- **`tnx.hud.set(p, id, { panel = true, ... })`** samler elementene ved samme `anchor` i en felles ramme.
- Egenskaper: `hud_panel`.

## 1.296 (2027-01-02, Tidsaldre (punkt 803, steg 2 og 3))
- **Sju tidsaldre i core** (stein, kobber, jern, gull, diamant, tech, fremtid). Ting legges i dem med merkelapper (`tnx:iron_age`), og merkelappen `tnx:iron_age_key` er det som åpner dem. Oppskriftene som lager tingene, er låst til alderen er åpen. Basens metaller, verktøy og stasjoner er merket.
- **Tech-treet på skjermen**: tasten L eller knappen i inventaret. Aldrene til venstre, tingene med piler fra oppskriftene til høyre, søk, og venstreklikk til guideboka. Menypakker kan plassere knappen med delen `tech_button`.
- **`tnx.register_age({ id, after | under, icon })`** og **`tnx.register_tech(item, { needs })`** for egne aldre, nivåer og krav.
- **`tnx.tech.missing(player, item)`**, **`tnx.tech.ages([player])`** og hendelsen `age_reached`.
- Nytt verdensvalg «Tech-tree» (regelen `tech`): felles (standard), hver for seg eller av. Kreativ er alltid åpen.
- `args` i `tnx.notify` kan ha `"item:<id>"`, som vises som navnet på gjenstanden.
- Test: `native/bench/tech_test.cpp`, `game/tools/test_tech.gd`, `game/tools/test_tech_screen.gd`.
- Egenskaper: `tech_tree`.

## 1.295 (2027-01-02, Kompass, dreiende minikart og veipunkter i verden (punkt 934–936))
- **Markører med `world = true`** (`map.add_marker` / `map.update_marker`) vises ute i verden, med navn og avstand, for dem som får se markøren (egne, gruppens, `visible = "all"`; lag som er slått av og tåke gjelder). Utenfor bildet står de på skjermkanten.
- **Kompass:** en gjenstand med `compass = true` viser himmelretningene nede til høyre på skjermen mens den holdes. Basespillet har `base:compass` (4 jern og en pinne ved arbeidsbenken).
- **Minikartet:** pila svinger med blikket (den pekte alltid nord). Ny innstilling «Minikartet dreier med deg».
- Test: `native/bench/map_fog_test.cpp`, `game/tools/test_world_marks.gd`.
- Egenskaper: `world_markers`.

## 1.294 (2027-01-02, Felles varsel (punkt 803, steg 1))
- **`tnx.notify(player, { title, text, args, icon, seconds, sound })`** viser en liten boks midt på i toppen, også over åpne menyer. `"all"` gir den til alle.
- Høyst tre vises samtidig, resten venter på tur. To nye innstillinger: varsler og varsellyd.
- Pakkene: `S_MOD_UI` kan være `notify`.
- Test: `native/bench/hud_settings_test.cpp`, `game/tools/test_notices.gd`.
- Egenskaper: `notify`.

## 1.293 (2027-01-02, Addons kan bruke venstre hånd (punkt 915))
- **`offhand = true`** i `register_item`: gjenstanden virker fra venstre hånd (`item_used`, `hold`).
- **`hand`** (`"right"` eller `"left"`) i `item_used`, `item_use_start`, `item_use_end` og `before_item_use`.
- Tenner og spade virker også fra venstre hånd, og slites der.
- Pakkene: `C_USE_ITEM` og `args` i `C_ITEM_EVENT` har `hand`.
- Egenskaper: `offhand_items`.

## 1.292 (2027-01-02, Oppdateringsprofil på dreide blokker (punkt 928))
- **`register_update`** på en blokk med `rotates` gjelder nå også de dreide variantene (`_rw`, `_rn`, `_re`, og `_ru`/`_rd` med `up_down`). `e.block` i `block_update` er varianten.
- Test: `native/bench/update_wake_test.cpp`.
- Egenskaper: `update_turned`.

## 1.291 (2027-01-01, Venstre hånd, kropp i førsteperson og kamera i tredjeperson (punkt 892, 893, 894, 914))
- **Venstre hånd** er utstyrsplassen `offhand` i basen: hele stabler av alt uten egen plass på kroppen. `F` bytter hendene (flyging av/på er flyttet til `G`). Høyreklikk bruker høyre hånd først, og venstre bare når høyre ikke gjorde noe. En fakkel der lyser. Addons leser og skriver plassen som `"offhand"` i `inventory.*`; `register_equipment_slot{ id = "offhand" }` er ikke lenger nødvendig, men skader ikke.
- `C_WORN` / `S_WORN` kan ha `@off`: gjenstanden i venstre hånd.
- **Førsteperson:** kroppen og beina synes når du ser ned, armen sitter lavere, og figuren slår ikke mens en kiste, arbeidsbenk eller maskin er åpen.
- **Tredjeperson:** kameraet står over skulderen, og spilleren bygger der krysset står. Hold venstre Alt for å svinge kameraet rundt figuren og zoome med hjulet.
- **Brudd:** lydhendelsen `player_jump` og lyden `base:player_jump` er fjernet.
- Test: `game/tools/test_hands_camera.gd`.
- Egenskaper: `offhand`.

## 1.290 (2027-01-01, Gjenstander på skjermer, og flere skjermer (punkt 808))
- **`screen.item`** i `fx.set`: ikonet til en gjenstand eller blokk på en side av en blokk (gjenstandsrammer).
- En addon kan ha **4096** skjermer (før 512).
- Test: `native/bench/fx_screens_test.cpp`, `game/tools/test_addon_screens.gd`.
- Egenskaper: `screen_items`.

## 1.289 (2027-01-01, Grinder og gjerder (punkt 900))
- **`"door": { "height": 1, "gate": true }`** er en grind: den står midt i cella med to halvdeler, og gjerder og vegger kobler seg til den på begge sider. Settes den mellom gjerder, legger den seg langs dem. Egen form med `door.boxes` og `door.open_boxes`.
- Gjerder, vegger og ruter i strukturer (`register_structure`) kobler seg nå til naboene i malen, som når en spiller setter dem ned.
- Test: `game/tools/test_block_connect.gd`, `native/bench/structure_extras_test.cpp`.
- Egenskaper: `fence_gates`.

## 1.288 (2027-01-01, Addon-taster og knapper i inventaret, ovnen og benken (punkt 890))
- **`register_key`** har `context = "any"`: tasten virker i spillet og med inventaret, en kiste, ovnen, en arbeidsbenk eller et maskin- eller addon-vindu åpent. I et tekstfelt er den en vanlig bokstav.
- **`button`** (bare med `context = "any"`) setter en knapp over de vinduene som gjør det samme som tasten.
- Sidepanelene fra addons legger seg nå også ved blokkskjermen for nett og maskiner.
- Test: `game/tools/test_addon_menu_keys.gd`, `native/bench/ui_window_test.cpp`.
- Egenskaper: `menu_keys`.

## 1.287 (2027-01-01, Styringsluker på generatorer, motorer og trafoer (punkt 877))
- **`run` fra en PLS eller styringsluke stopper blokka i nettet:** en kilde, et lager eller en multiblokk-omformer er ute av nettet så lenge `run` er usant, også når maskinen bare viser en tilstand. Blokkas egen bryter røres ikke.
- **Omformere kan leses:** `power` (W ut), `rpm` og `voltage` (`voltage_b` når begge sidene er strøm).
- Maskiner uten oppskrifter og drivverk viser ikke lenger `speed`, `recipe`, `select_recipe`, `progress` og `cycles` i lista over det de kan.
- Test: `native/bench/plc_io_test.cpp`.
- Egenskaper: `io_converters`.

## 1.286 (2027-01-01, Dreide og tilkoblede blokker i multiblokker, tekstfelt som følger tastene (punkt 876))
- En blokk i `walls`, `corners`, `inside`, `key` eller `hatches` gjelder nå også variantene spillet lager av den: dreide (`rotates`) og tilkoblede (`connects`). Før passet bare blokka slik den er skrevet, og en addon kan ikke føre opp variantene selv. Nå kan en boks ha skap, terminaler og kabler i seg.
- Test: `native/bench/multiblock_frame_test.cpp`.
- **Tekstfelt med `notify`** i addon-vinduer melder nå også 0,35 sekunder etter siste tast, ikke bare ved Enter eller når feltet mister fokus. Svaret fra addonen tar verken markøren eller det spilleren har skrevet imens. Antallsvinduet i Logistics og Bifrost regner dermed planen ut av tallet som står der. Test: `game/tools/test_addon_list.gd`.
- **Tom egen server:** `calendar.get()` ga `nil` til første spiller kom, fordi været ble pauset før det hadde publisert klokka. Den publiseres nå når serveren settes opp.
- Egenskaper: `multiblock_variants`.

## 1.285 (2027-01-01, Flere biomer i ett stempel (punkt 870))
- **`biomes` og `biome_file`** på et stempel: en rå fil med én byte per punkt sier hvilket biom som ligger hvor (0 = det klimaet gir). En isbre får is på breen, grus foran og vanlig skog utenfor.
- **`cliff`** på et biom: blokken i de bratte sidene i stedet for stein (is i isveggen, basalt i lavakanten). Gjelder `base:regions`.
- `patches` virker nå også på et biom som kommer fra et stempel, og `dip` kan være 0 (gress i berget uten en grop).
- `"cold": false` på et biom holder det snøfritt også over snøgrensa.
- Basens vulkankjegler legges ikke lenger på et stempel.
- Test: `native/bench/stamp_test.cpp`.
- Egenskaper: `stamp_biome_map`.

## 1.284 (2026-12-31, Varer som reiser i rørene, og utregning av mellomledd (punkt 875))
- **`travel`** (blokker per sekund) i `transport.send` og `transport.order`: tingene går synlig gjennom rør, bånd og ventiler og er framme når de har gått hele veien. Plassen i målet holdes av. Brytes veien, finner de en annen, snur eller faller på bakken. De lagres med verdenen.
- **`recipes.plan`**: hva som må lages, i hvilken rekkefølge, for å få et antall av en ting, med alle mellomledd, merkelapper, maskinoppskrifter, låste oppskrifter, det som tas fra lageret, det som mangler og det som blir til overs. Den vet ingenting om rør.
- **`transport.transfers`** har `travel` og `sent`.
- **`cell`** på en liste i et vindu (`ui.open`): radene blir ruter i et rutenett med bilde og antall, opptil 1000, med samme søk og klikk.
- Et vindu som ligger under et annet, husker søket og rullingen til det kommer fram igjen.
- **Rettet:** `transport.send` til og fra en luke i en multiblokk flyttet ingenting, fordi reservasjonen lå på luka og ikke på styringen.
- `S_MOD_UI` kan være `parcels` (varene på vei). En klient som ikke kjenner det, ser bort fra det.
- **`grid.members`** kan gi bare én ressurs (`resource`), og maskinene av en type som står inntil nettet (`machines`), så en addon slipper å gå gjennom hvert rør.
- **Raskere:** et stort rørnett i ro koster 13 % av før i nettsteget (3060 rør: 13,4 til 1,8 ms). Hvem som står inntil rørene, huskes til noe endres, og rørene leses ikke på nytt. Maskiner der alt har `port = "none"`, er ikke med i den automatiske fordelingen.
- Minnet om naboene kastes bare når en blokk inntil nettet endres, og kontrollen hvert tiende sekund er delt på to steg.
- **Jevnere bilder på klienten:** glassrørene (`pipe_view.gd`) leste hvert rør to ganger i sekundet, også de tomme: 15 ms med 2016 rør. `find_block_states` har fått `carrying` (bare noder som fører noe), og det samme koster nå 0,4 ms.
- Varene på vei tegnes av `ParcelField` (C++): bare der varen er nå, med modellen innen 24 blokker, som en liten kloss i varens farge til 72, og ikke lenger unna. 2000 varer: 2,6 millioner trekanter ned til 55 000. Måles med `game/tools/bench_parcels.gd`.
- `flow` på rørene teller ikke lenger pakker på vei (`travel`): de tegnes for seg selv, og hvert rør i nettet slipper å skrives på nytt. `delivered` på nettet teller dem fortsatt.
- **Rettet:** varer på vei falt på bakken når verdenen ble lastet igjen, eller når en spiller kom tilbake, fordi kartet og nettet kommer inn litt etter litt. De venter nå og leter på nytt til rørene er på plass.
- Test: `native/bench/parcel_test.cpp`, `native/bench/craft_plan_test.cpp`, `game/tools/test_parcel_view.gd`.
- Egenskaper: `transport_travel`, `recipe_plan`, `ui_list_grid`, `grid_members_machines`.

## 1.283 (2026-12-31, Lagre som skuffer, og lagre som kister (punkt 807))
- **`slots`** på et `storage` for gjenstander kan være opptil 64 (var 8). Slag 9 og oppover ligger i `tnx:grid_contents_1` til `_7`, åtte i hver. Et slag beholder plassen sin når et annet tar slutt.
- **`gather = true`** på et lager: av lagre med lik prioritet får det som alt har slaget, resten av det.
- **`contents_view = true`**: varene og antallene tegnes på forsiden (1, 2 eller 4 slag). Alt er ett tegnekall.
- **`slot_capacity`** følger med når `grid.set` endrer `capacity`.
- **Lagre er kister:** `containers.*`, jobbkøen (NPC-er som henter og leverer) og ruter virker på lagre i et typet nett for gjenstander, med `kind = "storage"`. En node med **`access = "network"`** svarer for alle lagrene i nettet sitt.
- **`front_hit = true`** i `register_block` og hendelsen **`block_hit`**: et slag på forsiden går til addonen og graver ikke. Sniking graver som vanlig.
- **`block_used`** har `face`, `u` og `v`: hvor på blokka spilleren klikket.
- **Rettet:** `inventory.take_slot` synes i `get`, `list` og `held` med en gang. To raske klikk kunne ta samme stabel to ganger.
- Test: `native/bench/drawers_test.cpp`, `game/tools/test_drawers.gd`.
- Egenskaper: `grid_drawers`, `block_hit`, `storage_chests`.

## 1.282 (2026-12-31, Forurensing med ferdige følger (punkt 864))
- **Kjernen har røyk (`tnx:smoke`) og sur gass (`tnx:sour_gas`) selv**, med følger for planter, dyr, vann og spilleren: varsel i fire trinn, lunger som slites (`tnx:lungs`), hoste, og surt vann som svir.
- **To verdensinnstillinger:** hvor sterkt det virker (`pollution`: av, mild, vanlig, streng) og hvor lenge det varer (`pollution_time`).
- **Egne slag med egne følger:** `toxic`, `acid`, `radiation` og `effect` i `register_pollutant`.
- **`pollution` i maskinoppskrifter:** enheter per runde. Hver addon sier hva dens egne maskiner slipper ut. Den vanlige ovnen gir litt røyk.
- **Piper og filtre:** `pollution.set_block` virker også på maskinene og på `pollution.emit` uten `height`, og hendelsen `pollution_sources` sier hvert 10. sekund hva som slapp ut og hva filteret tok.
- `pollution.at` har fått `level` og `bad_water`, og klær (`tnx:clothing`) feltet `air` for masker.
- **Brudd:** addonene kan ha seks egne slag til sammen, ikke åtte. `pollution.emit` uten `height` følger filteret og pipa på blokka.
- Test: `native/bench/pollution_life_test.cpp`.
- Egenskaper: `pollution_kinds`.

## 1.281 (2026-12-31, Arbeidstempo for NPC-er (punkt 872))
- **`npcs.set_pace(id, factor)`**: hvor fort en NPC går, bygger og graver, fra 0,5 til 2 (1 er vanlig). Lagres med NPC-en.
- Egenskaper: `npc_pace`.

## 1.280 (2026-12-31, Styringsluker i maskiner og multiblokker (punkt 877))
- **`"#merkelapp"` i `register_multiblock`** (`key`, `walls`, `corners`, `inside`) godtar alle blokkene i merkelappen. `#tnx:control_hatch` er styringslukene, så en maskinaddon tar imot dem uten å kreve addonen som har dem. En `formed_model` skjuler dem ikke.
- **En programmerbar blokk som også er en `port`** ser maskinen den står ved fra sitt eget program. Med `ports = {}` er den ikke på noen buss.
- **`fill`** på maskiner: hvor full hver buffer er, 0 til 1.
- Flate ikoner (ledninger, planter og ting på bakken) får fargetonen til blokka (`tint`); de 16 isolerte ledningene var alle hvite.
- Test: `native/bench/plc_io_test.cpp`, `game/tools/test_formed_models.gd`, `game/tools/test_block_icons.gd`.
- Egenskaper: `multiblock_tags`, `bus_hatch`, `io_fill`.

## 1.279 (2026-12-31, Lyd på pumper, kompressorer og bånd (punkt 873))
- `sound` i `register_grid_node` går som en løkke nær spilleren så lenge noden fører noe. Høyst fire løkker om gangen, valgt i C++.
- Test: `native/bench/near_sounds_test.cpp`, `game/tools/test_belt_item_game.gd`.
- Egenskaper: `node_sound`.

## 1.278 (2026-12-31, Stempler ved kysten og stempler med eget biom (punkt 867 og 868))
- **`"coast": true`** i `register_stamp` / `stamps`: stempelet legges over en strandlinje, med høyder over havet i stedet for over landet rundt. Kjernen velger sted og dreining der land og sjø langs kanten passer med kartet. For fjorder, skjærgårder og klippekyst.
- **`"biome": "mymod:svaberg"`**: biomet på det tørre landet i stempelet, også lavt ved sjøen. Før fikk lave holmer alltid kystbiomet (sand).
- `rarity` på et biom kan være 0: da finnes det bare på stempler som ber om det.
- Stempler uten feltene gir samme land som før.
- Test: `native/bench/stamp_test.cpp`.
- Egenskaper: `coast_stamps`, `stamp_biomes`.

## 1.277 (2026-12-31, Forurensingen synes (punkt 854))
- **`look`** i `register_pollutant` og `pollution.configure`: `{ haze, plants, water }`, hver `{ from, full, color }`. Spilleren ser dis der hen står, gress, løv og avlinger som blir brune, og farget vann. Blokkene er de samme.
- Ny pakke `S_POLLUTION` fra serveren: et kart på 64 × 64 ruter rundt hver spiller, bare når det er endret.
- Ny innstilling under Avansert: **Forurensing synes**.
- Test: `native/bench/pollution_test.cpp` og `game/tools/test_pollution_view.gd`. Demo: `/api_test_smog`.
- Egenskaper: `pollution_look`.

## 1.276 (2026-12-31, Forurensing ute (punkt 854))
- **`register_pollutant`**: en addon lager et slag forurensing (sot, sur gass, støv) med halveringstid i luft og bakke, styrke, spredning, vind, regn og skog. Høyst 8 slag i en verden. Kjernen har ingen selv.
- **Blokkfeltet `pollution`** (enheter i minuttet per slag) i `register_block` og `modify_block`: aktive blokker slipper ut, etter samme regel som varmen.
- **`pollution.at`, `at_many`, `emit`, `set_block`, `block`, `configure`, `clear` og `stats`**. `set_block` gir én blokk et filter (`factor`), en pipehøyde (`height`) eller egne tall (`rates`).
- `gas` på et slag: gassen i et rom blir til forurensing når den lekker ut.
- `growth` og `spawn` på et slag: åkerplanter (også basens hvete og bær) og nye fredelige dyr bremses og stopper.
- Test: `native/bench/pollution_test.cpp`. Demo: `/api_test_smog`.
- Egenskaper: `pollution`.

## 1.275 (2026-12-31, Stråling fra blokker og skjerming i vegger (punkt 752))
- **Blokkfeltet `radiation`** (0 til 10000 enheter per time én blokk unna): blokka stråler opptil 16 blokker. Også i `modify_block`.
- **Blokkfeltet `shield`** (0 til 1): delen av strålingen én blokk stopper. Uten feltet regnes den av tettheten for hele blokker og væsker (jord og stein 50 %).
- **`climate.add_source` med `radiation`** stoppes nå av blokkene imellom. Med `flat = true` går den gjennom alt, som før.
- `climate.at` og `climate.radiation` tar med begge deler i `source_radiation`.
- Test: `native/bench/radiation_test.cpp`. Demo: `/api_test_rad_wall`.
- Egenskaper: `block_radiation`.

## 1.274 (2026-12-31, Kart med landet tegnet (punkt 853))
- **`terrain = true`** på `map`-elementet i `ui.open` og `hud.set` tegner landet sett ovenfra: ekte blokker nær spilleren, og fliser fra serveren ellers. `fog` dekker det spilleren ikke har utforsket, i alle zoomer.
- **`curves = { ["mod:profil"] = "#rrggbb" }`** tegner skinner, rør og kabler som streker.
- I et vindu drar spilleren kartet og zoomer med hjulet. **`press`** gir `ui_action` med `x`, `z`, `y`, `right` og `marker`. `width` 120-1600, `size` til 900, høyst 256 markører. Markører kan ha `id` og `yaw`.
- **`ui.live(player, id, field, { markers })`** bytter markørene uten å bygge vinduet på nytt.
- **`players.list()` har `name`.**
- **Rettet:** på en server fikk spillerne et nytt nummer hver gang de koblet til, så det addonene hadde lagret om én spiller (kartmerker, utforsket land, ferdigheter) kunne havne hos en annen. Nummeret følger nå spillerprofilen.
- Protokoll: `C_MAP` (81) og `S_MAP` (82), og `MapTile` i `S_WORLD`.
- Test: `native/bench/map_land_test.cpp`, `game/tools/test_addon_land.gd`.
- Egenskaper: `map_terrain`.

## 1.273 (2026-12-31, Riktig størrelse på partikler og raskere store kratere (punkt 847 og 766))
- **`size` og `grow` virker**, også for addonenes partikler. Før ble alle partikler tegnet 1 blokk store. Størrelsene i `effects.json` er stilt inn på nytt. En addon som har satt en liten `size` uten å se noen forskjell, kan trenge en større.
- **Store eksplosjoner graves fortere:** serveren bruker opptil 8 ms per tikk på dem i stedet for høyst 4000 blokker, og tar blokkene samlet per chunk. `/boom <radius> <blokker per tikk>` virker som før.
- **`tnx.on("block_changed", f, { subgrid = true })`** hører bare om blokker på subgrids (båter, tog). En addon som bare følger med på egne kjøretøy, slipper da å bli spurt om hver blokk i et krater.
- **Ny flamme og vannsprut:** flammen har en levende form i stedet for et fast bilde, og faste flammer brenner jevnt uten å blinke. Vannspruten er strakte dråper, lett dusj og en ring i vannflata. Addonenes `effect = "flame"` og `"splash"` får det samme.
- **Fakler og ild får flammen med en gang.** Før ble de funnet ved tilfeldige prøver, og en ny fakkel kunne stå uten flamme i ca. 10 sekunder. Nå finner `VoxelWorld.find_near` dem (C++).
- Test: `test_effects.gd`, `client_find_test.cpp`, `explosion_api_test.cpp`, `explode_test.cpp`.

## 1.272 (2026-12-31, Tomter som går mykt over i landet rundt (punkt 768))
- **`placement.plot.blend`** i `register_structure` (0 til 48 blokker): terrenget utenfor tomta skråner jevnt fra tomtehøyden til landet rundt, med biomets egne blokker, planter og trær. Uten `blend` er kanten skarp som før. Se docs/Moddutvikling.md.
- Rettet: kanten av en tomt kunne bli kuttet ved en chunkgrense når bygget sto helt ytterst i ruta si.
- Test: `native/bench/gen_village_test.cpp`.

## 1.271 (2026-12-31, Store tanker og maskiner (punkt 842, 848, 849 og 850))
- **Maskiner** kan ha 256 buffere (var 64). Har en `#merkelapp` flere medlemmer enn det er plass til, sier loggen hvilken maskin og hvilke id-er som falt ut. Lagret tilstand har bare de bufferne maskinen har.
- **`multiblock.set_fill(x, y, z, { item, level })`** viser væsken inne i en formet `frame`.
- **`ranges.capacity`** og `grid.set(x, y, z, { capacity })` gir ett lager i et nett sin egen størrelse. `grid.info` gir `capacity`.
- **`grid.members(x, y, z [, { reach, role, max }])`** lister blokkene i nettet, også bare de som kan sende til blokka.
- **`items.list`** gir `weight` (vekten av én, samme tall som bærevekten).
- **`network_fill = false`** på et lager: nettet fyller det aldri, det bare gir. **`slot_capacity`**: det meste av én id, så noe ingen vil ha ikke stenger for resten.
- Test: `native/bench/big_storage_test.cpp`, `game/tools/test_multiblock_fill.gd`.
- Egenskaper: `machine_buffers_256`, `grid_capacity`, `grid_members`, `multiblock_fill`, `item_weight`, `grid_network_fill`.

## 1.270 (2026-12-30, Nattsyn som statuseffekt (punkt 834))
- **`modifiers = { night_vision = 10 }`** i `register_status_effect`: spilleren ser i mørket. Tallet går fra 1 (av) til 10 (fullt). Blokker, vann, modeller, dyr og gjenstander lyses opp i mørket; ute om dagen er alt som før. Se tabellen i `docs/Skade-og-effekter.md`.
- **Brudd:** brukte en addon navnet `night_vision` til noe eget, virker det nå også på spilleren.
- Pakkene: `S_VITALS` har det nye slaget `night_vision` med en faktor i `amount`, som `speed`.
- Shaderne er ikke endret, så bildet koster det samme med og uten effekten.
- Test: `game/tools/test_effect_modifiers.gd`. Demo: `/api_test_night`.
- Egenskaper: `night_vision`.

## 1.269 (2026-12-30, Lys i hånda fra addon-gjenstander (punkt 813))
- **`held_light = { range = 12, color = "#aaddff" }`** i `register_item` og `items.json`: gjenstanden lyser opp rundt den som holder den, også hos de andre spillerne. `range` er blokker (1 til 16, fakkelen har 9), `color` kan utelates (vanlig blokklys). En lykt som er en blokk, får det med en rad med blokkens id. Før gjaldt det bare fakkelen i basen. Lyset er bare å se: `world.light` og dyr som spawner, merker det ikke.
- Docs: `docs/Gjenstander-API.md`, «Lys i hånda». Tester: `native/bench/item_light_test.cpp`, `game/tools/test_held.gd`. Demo: `/api_test_lamp`.
- Egenskaper: `held_light`.

## 1.268 (2026-12-30, Dyr lar en snikende spiller med mat komme nær (punkt 831))
- Nytt felt `sneak_food` i `flee` (liste med gjenstander): en spiller som sniker med en av dem i hånden, skremmer ikke dyret (`when: "saw"`). Uten mat eller uten sniking flykter det som før, og skade skremmer det alltid.
- Test: `native/bench/mob_mind_test.cpp`.
- Egenskaper: `mob_sneak_food`.

## 1.267 (2026-12-30, PLS-porten leser kister (punkt 822))
- En I/O-port ved en kiste eller ovn gjør den til en enhet på bussen, med `contents` (`{ [id] = antall }`) i `inp.io.<navn>` og `io.read`. Står porten også ved noe med andre funksjoner (maskin, lager, batteri, lampe), går det foran, så oppsett som virket før, er uendret.
- En kiste koster bare noe når programmet leser den.
- Test: `native/bench/plc_io_test.cpp`, `tools/test_game_query.gd`.
- Egenskaper: `io_chests`.

## 1.266 (2026-12-30, Addons kobler seg bedre sammen (punkt 820, 824 og 827))
- **Brensel etter merkelapp (820):** `fuel` i en brenseldrift kan ha `#merkelapp`, og en `#merkelapp`-buffer kan stå i en av maskinens egne grupper (`group`). Maskiner tok alt imot varer etter merkelapp; dette var det som manglet, så brensel måtte skrives inn vare for vare.
- **Addon-blokker som vei (824):** `add_to_tag("tnx:road", { "mymod:asphalt" })` gjør blokka til vei for `subgrids.drive`, `subgrids.plan_drive` og ruter. **Brudd:** merkelappen `road` uten navnerom er borte. Ingen addon kunne fylle den.
- **Registre som lastes senere (827):** `extend` til et register som ikke finnes ennå, gir fortsatt `false`, men oppføringen tas vare på og kommer med når eieren åpner registeret. Passer den ikke `fields` da, hoppes den over med en advarsel.
- Test: `native/bench/machine_tags_test.cpp`, `road_drive_test.cpp`, `extension_test.cpp`.
- Egenskaper: `machine_tag_fuel`, `road_tag`, `extend_waits`.

## 1.265 (2026-12-30, Høyere grenser for addons (punkt 819))
- **Lagrede data** (`data.*`): 4096 nøkler (før 256) og 1 MiB (før 256 KiB) per addon. Alle addons til sammen har fortsatt 8 MiB per verden. Autolagringen bygger tabellen uten å søke gjennom nøklene, så mange nøkler gir ikke hakk.
- **Effekter** (`fx.set`): 128 per addon (før 32). Skjermen holder 384 effekter fra alle addons til sammen (før 96); grensene for lys, lydløkker og modelldeler er de samme.
- Test: `native/bench/addon_data_test.cpp`, `native/bench/fx_test.cpp`.

## 1.264 (2026-12-30, Låste oppskrifter i ovnen og maskinene (punkt 816))
- **`requires_unlock`** virker nå også for `smelting` og i `register_machine_recipe`. Ovnen og maskinene går etter det spillerne i verdenen har låst opp til sammen; håndverk går som før etter spilleren selv. En maskin som bare har råvarer til låste oppskrifter, står i `idle` med grunnen `locked`.
- **`lock_recipe(id, unlock)`** låser en oppskrift som finnes, også fra basen eller en annen addon (håndverk, ovn eller maskin).
- **`recipes.locked(player, id)`** gir opplåsingene som mangler, eller `nil`. `production.recipes` viser `requires_unlock`.
- `ui.fill_recipe` legger ikke inn en låst oppskrift. Ovnens skjerm og guideboka skriver hva som kreves.
- **Brudd:** `locked = true` på en `smelting`-oppskrift stopper nå også ovnen.
- Pakkene: `S_UNLOCKS` har fått `world`, opplåsingene alle spillerne har til sammen.
- Test: `native/bench/recipe_lock_test.cpp`, `game/tools/test_crafting.gd`, `game/tools/test_crafting_world.gd`.
- Egenskaper: `recipe_locks`.

## 1.263 (2026-12-30, Åkerplanter som data fra addons (punkt 815))
- **`crops.json`** og **`tnx.register_crop({ stages, seconds, soil, rain, stop_seasons })`**: addonen beskriver planten, og motoren (C++) lar den vokse trinn for trinn, også for tiden chunken var ulastet eller natta ble sovet bort. Ingen Lua per plante. Se `docs/Dyrking.md`.
- `register_update` på et trinn i din egen plante avvises.
- Test: `native/bench/crops_test.cpp`.
- Egenskaper: `crops`.

## 1.262 (2026-12-30, Maskiner som gir kraft etter last, og byggehjelp for bokser i fri størrelse (punkt 814 og 817))
- **Maskin som gir kraft (814):** `generates = { resource = "tnx:shaft" }` i `register_machine` gjør maskina til kilde i nettet. Syklusen går så fort som nettet trekker: halv last bruker halvt så mye brensel, og uten last bruker den ingenting (`idle` med grunnen `no_load`). `machines.info` har `generates = { resource, rate, flow, load }`. Se `docs/Maskiner-og-produksjon.md`, «Maskiner som gir kraft».
- **Byggehjelp for `frame` (817):** `multiblock.plan` virker nå for bokser i fri størrelse, med `size` og `side` eller `min`. `build.preview` og `build.place` tar cellene som før, og noe som står i veien inni boksen vises rødt. Se `docs/Byggehjelp.md`.
- Test: `native/bench/machine_output_test.cpp`, `native/bench/build_test.cpp`.
- Egenskaper: `machine_generates`, `frame_plan`.

## 1.261 (2026-12-30, Flere virkninger av statuseffekter (punkt 811))
- `modifiers` i `register_status_effect` virker nå selv på spillere for `jump` (hopphøyde), `dig` (gravefart), `attack` (skade på dyr), `health` (største helse) og `fall` (fallfart, for å sveve), ved siden av `speed` og `armor`. Tabellen står i `docs/Skade-og-effekter.md`.
- **Brudd:** brukte en addon et av disse navnene til noe eget, virker det nå også på spilleren.
- Pakkene: `S_VITALS` har de nye slagene `jump`, `dig` og `fall` med en faktor i `amount`, som `speed`.
- Test: `game/tools/test_effect_modifiers.gd`.
- Egenskaper: `player_effect_modifiers`.

## 1.260 (2026-12-30, Naturlig spawning: lys, trygge soner og huler (punkt 763))
- **habitat `max_light`** (0-15): dyret dukker bare opp av seg selv der det er så mørkt.
- **habitat `depth = [min, maks]`**: dyret dukker opp på et gulv i en hule så mange blokker under bakken.
- **Trygge soner:** et område med `hostile_spawn` i `protect` får ingen fiendtlige dyr av seg selv.
- Test: `native/bench/areas_test.cpp`, `game/tools/test_mobs.gd`.
- Egenskaper: `spawn_light`, `spawn_safe_zones`, `spawn_underground`.

## 1.259 (2026-12-30, Eksplosjoner for addons (punkt 762))
- **`world.explode(x, y, z, radius [, options])`** sprenger et krater på 1 til 64 blokker, med effekter, skade og dytt på spillere, dyr, NPC-er og entiteter. `options`: `damage`, `push`, `blocks`, `effects`, `by`, `tag`. Se [[docs/Eksplosjoner|Eksplosjoner]].
- **Vern:** 16 blokker rundt startpunktet i hovedverdenen og områder som vokter `break` blir stående.
- **Hendelser:** `before_explosion` (kan stoppes og endres) og `explosion`. Ny tillatelse `world.explode`, ny skadeårsak `explosion`.
- **Flere eksplosjoner samtidig** deler blokkene per servertikk, og et krater med radius 64 gjør seg klart på 11 ms mot 29 før.
- api_test: `/api_test_boom [antall] [radius] [mellomrom]` og `/api_test_mine_field [antall]`. `game/tools/bench_blast.gd --antall 10 20 30` måler FPS og ms.
- Test: `native/bench/explosion_api_test.cpp`.
- Egenskaper: `explosions`.

## 1.258 (2026-12-29, Forsøk: eksplosjoner (punkt 756))
- `/boom <radius> [blokker per tikk]` (standard 4000 per tikk, 0 = alt på én gang) sprenger et krater med lys, ild, røyk, løse biter og risting.
- Effektene varmes opp bak lasteskjermen, så den første eksplosjonen ikke hakker.
- Måling: `start.bat benchmark sprengning`.
- `tnx.on("block_changed", f, { blocks = { "min_mod:*" }, player = true })`: lytt bare etter bestemte blokker, eller bare når en spiller gjorde det. Basens bilder, rammer og skilt bruker det, så serveren blir raskere når mange blokker endres.

## 1.257 (2026-12-29, Snik + høyreklikk på et kurveverktøy (punkt 733))
- **`curve_tool.sneak_use = true`**: snik + høyreklikk sender `item_used` i stedet for å legge en kurve, så ett verktøy kan både legge og fjerne (skinneleggeren i Nordic Trains).
- Egenskaper: `curve_tool_sneak_use`.

## 1.256 (2026-12-29, Snakkeboble over NPC-er (punkt 732))
- **`mobs.say(target, text, args)`** viser en kort replikk i en boble over hodet (`mobs.control`).
- Ny pakke `S_MOB_SAY` fra server til klient: `{ uid, text, args }`.
- Test: `game/tools/test_mob_labels.gd`, `native/bench/mob_look_test.cpp`.
- Egenskaper: `mob_say`.

## 1.255 (2026-12-29, Høyt siv og fakkel på vegg (punkt 731 og 734))
- Plante med `stacked` får egne bilder for alene (`side`), øverst (`top`) og nederst (`bottom`) i en søyle. Basens siv bruker det.
- `cross`-blokk med `wall_mount` kan henge på en vegg og faller ned når veggen forsvinner. Basens fakkel bruker det.

## 1.254 (2026-12-28, Automatisk radius for skinner og rød forhåndsvisning (punkt 691))
- Verktøy med `curve_tool.radius = { min, max }`: radiusen følger det spilleren sikter på, og en ny skinne går ut i tangenten til den den bygger videre på. **Brudd:** `default` og C_MOD_UI { curve_place = { radius } } brukes ikke, og musehjulet endrer ikke radiusen.
- Høyden følger også: ut fra en lagt skinne med samme stigning, inn i neste med dens stigning, og frem til punktet man sikter på.
- Forhåndsvisningen er rød med modell også når buen er for krapp, og når serveren eller en addon sier nei.
- `before_curve_place` kalles også mens spilleren sikter, med `preview = true`. Meldinger og andre handlinger den gir da, når ingen.
- Pakkene: C_MOD_UI { curve_place } kan ha `check` (nummer), og serveren svarer med S_MOD_UI { curve_check, seq, ok, key, args }.

## 1.253 (2026-12-27, Guidebok i spillet (punkt 695))
- Tasten P og knappen «Guide» i inventaret åpner en bok med ett kapittel per addon, sti øverst, søk, hjem, tilbake og fram.
- **Mappen `guide/` i en addon:** tekstfiler per språk (`guide/nb/*.md`, `guide/en/*.md`) blir sidene til addonen, uten Lua. Se `docs/Guidebok.md`.
- Hver addon får kapitler med blokkene, gjenstandene, dyrene og biomene sine av seg selv, med oppskrifter og fakta fra spillet. Det som er slått av, er grått.
- Startguide for basen og sider om styring, verdener og addons, på norsk og engelsk.
- Zip-addons pakker nå også ut `.md`-filer og bilder i jpg og webp.
- Tester: `game/tools/test_guide.gd`.

## 1.252 (2026-12-27, Snillere kollisjon for kjøretøy (punkt 692))
- **Strø og småstein stopper ikke lenger kjøretøy**: en blokk med bokser som alle ligger innenfor en kvart blokk fra gulvet, teller ikke (vann, planter og snølag gjorde det ikke fra før).
- **`subgrids.set_collide(id, on, clearance)`**: blokker lavere enn `clearance` blokker over bunnen av boksen stopper ikke kjøretøyet. For vogner som er bredere enn sporet.
- **`subgrids.stops(x, y, z)`**: om blokka her er en som stopper et kjøretøy.
- **Skinner kan legges over strø**: kurveverktøyet regner slike blokker som fri bane.
- **`subgrids.spawn(..., overlap)`**: kjøretøyet kan lages der cellene ikke er frie, når det flyttes rett på plass etterpå.
- Test: `native/bench/subgrid_spawn_test.cpp`, `native/bench/vehicle_shape_test.cpp`, `native/bench/curve_tool_test.cpp`.
- Egenskaper: `vehicle_clearance`.

## 1.251 (2026-12-27, Lite sidepanel, riktig navn i inventaret og «Blokker»-knappen fjernet (punkt 688, 689, 686))
- **`fit = true`** i `ui.open` (sammen med `dock = true`): sidepanelet er så stort som innholdet, høyst `width` bredt, og står inntil menyen. Knappene i det er små.
- Plassene i elementet `recipe` er 40 piksler (før 52).
- Navnelinja i inventaret følger det som ligger under musa: den viste navnet på forrige gjenstand når innholdet i plassen ble byttet, og etter at musa hadde forlatt plassen.
- Øverst i filtrene i gjenstandskatalogen står det nå «Alle addons» og «Alle kategorier» (før «Addons» og «Kategorier», som så ut som overskrifter).
- `items.list`, `blocks.list` og `mobs.types` gir opptil 65536 oppføringer (før 4096). Med alle Nordic-addonene er det rundt 8000 gjenstander.
- **Brudd:** `block_menu` i `ui.open` og «Blokker»-knappen er fjernet (egenskapen `ui_block_menu` også). Gjenstandslista i Nordic Recipes gjør jobben.
- Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `game/tools/test_addon_dock.gd`, `game/tools/test_inventory_slots.gd`, `native/bench/ui_catalog_test.cpp`.
- Egenskaper: `ui_dock_fit`.

## 1.250 (2026-12-26, Avslåtte ting i maskinoppskrifter og raskt merkelapp-oppslag (punkt 648))
- **Maskinoppskrifter med noe som er slått av** (en gjenstand med `disabled`, eller en blokk slått av i `disable.json` eller i verdenen) står ikke lenger i `production.recipes` og i maskinens egne lister, og ingen maskin starter dem. En syklus som alt går i en lagret verden, gjøres ferdig. Før gjaldt det bare håndverk og ovn.
- **`items.list({ tag })`, `blocks.list({ tag })` og `world.has_tag`** slår opp medlemmene av en merkelapp én gang i stedet for å lete gjennom alle addonenes data for hver gjenstand. Med alle Nordic-addonene tok ett kall rundt 140 ms.
- Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]], [[docs/Disable|Disable]]. Tester: `native/bench/machine_tags_test.cpp`, `game/tools/test_content_changes.gd`.

## 1.249 (2026-12-26, Ekte gress: fyldige tuster og gress på bakken nær spilleren (punkt 644))
- **`tuft`** i en plante (`"shape": "cross"`): planten tegnes som tre flater i stjerne med ulik dreining, plass og høyde fra rute til rute, i stedet for et kryss. `base:tall_grass` og `base:fern` bruker det.
- **`cover`** i en blokk: id-en til en plante som vokser som kort gress oppå blokken (tre flater i stjerne som fyller blokka, 12 trekanter) når det er luft over. `base:grass` har den nye planten `base:short_grass` med egen tett tekstur (`short_grass.png`), malt i samme farge som `grass_top.png` og uten `tint`, så stråene får nøyaktig bakkens farge i alle årstider. Gresset svaier i vinden og følger årstidsfargene som planten.
- Gresset lages bare i chunkene nærmest spilleren (`grass_distance` på `VoxelWorld`) og tones ned mot bakken utover (`grass_reach` i `block.gdshader`).
- Ny innstilling **Gress på bakken** (`grass_detail`): Av, Nær (24 blokker) eller Langt (48 blokker).
- Nivåvalget i `client_world.cpp` er flyttet til `client_world_lod.cpp`.
- Test: `lod_far_test` og `mesh_split_test`.

## 1.248 (2026-12-26, Hendelsen `before_player_eat` (punkt 639))
- **`before_player_eat`** `{ player, item, food, hunger, max_hunger }` kommer når spilleren har spist, før maten metter. En addon med tillatelsen `events.cancel` kan endre `food` (`{ change = { food = 2 } }`), eller svare `false` så maten ikke metter.
- Serveren spør, så det gjelder også i flerspiller. Uten addons som lytter koster det ingenting.
- Docs: [[docs/Moddutvikling|Moddutvikling]]. Test: `native/bench/effects_test.cpp` og `tools/test_server_vitals.sh`.
- Egenskaper: `before_eat`.

## 1.247 (2026-12-26, Varme fra ild, fakkel, lava og tent ovn (punkt 638))
- **Basens blokker varmer:** ovn mens den brenner (4 kW), ild (3), lava (1 per blokk) og fakkel (0,25). Ute varmer de lufta rundt seg, dempet av været, og i rom med luft varmer de rommet. Leses med `climate.at` der spilleren står. Spillet selv bruker ikke tallet ennå.
- **En ovn (`interact = "furnace"`) gir varmen sin bare mens den brenner.** Gjelder også addonblokker med ovn.
- **`modify_block(id, { heat = 2 })`:** en addon kan sette varme på basens og andres blokker.
- Varmen forsvinner med det samme når ild brenner ut eller lava renner bort, ute og i rom. Før ble den hengende til blokkene ble lest på nytt.
- Hvor mye regnet demper varmen, følger biomet der blokka står, ikke der du står. Der to biomer møtes, blandes de rute for rute, og dempingen hoppet fra rute til rute.
- Søket etter varme blokker hopper over like rader og er 1,5 til 3 ganger raskere.
- Docs: [[docs/Miljo|Miljø]]. Tester: `native/bench/heat_outdoor_test.cpp`, `atmo1_test.cpp`, `modify_test.cpp`, `room_fill_test.cpp`, `game/tools/test_atmosphere.gd`.
- Egenskaper: `modify_block_heat`.

## 1.246 (2026-12-26, Følt temperatur per person (punkt 637))
- **`tnx.climate.felt(who)`**: temperaturen en spiller, et dyr eller en NPC kjenner, med lufta der de er (rom og bål), vinden, egen væte og klærne de har på seg (`tnx:clothing`). Motoren holder væten per person: den stiger i regn og vann og synker i opphold, fortest i varmen.
- **`tnx.climate.set_wetness(who, 0..1)`** setter væten.
- Spillet selv gjør ingenting med tallet. Nordic Survival og Nordic Colonies bruker det.
- Docs: [[docs/Miljo|Miljø]]. Test: `native/bench/felt_test.cpp`.
- Egenskaper: `climate_felt`.

## 1.245 (2026-12-26, Grafikkpakke 4: flatt løv på bakken og fosser med dybde (punkt 612))
- **`layer_flat`** i en blokk med `"shape": "layer"`: laget tegnes som ett flatt ark rett over bakken uten sider, og bildet dreies en kvart omgang fra rute til rute. To trekanter per rute.
- **Løv på bakken** (`base:leaf_litter_1..2`) bruker det, med to nye teksturer: spredte blader (`leaf_litter`) og tett (`leaf_litter_dense`).
- **Fosser:** fallende vann er hvitere og har flere striper, og foran hvert fall står et lag til (`FLOW_FALL_FRONT`) som shaderen skyver ut fra fallet og tegner bare stripene av, så fossen får dybde. `fall_depth` og `fall_white` i `water.gdshader`.
- Test: `lod_far_test` (flatt lag) og `water_slope_test` (det fremre laget).

## 1.244 (2026-12-26, Lys som når lenger enn 15 blokker (punkt 550))
- **Nytt blokkfelt** `light_range` (16–32 blokker), i blokkdata, `register_block` og `modify_block`. `light` er fortsatt styrken ved kilden.
- Vanlige blokker koster det samme som før. `world.light` regner fortsatt bare `light` blokker.
- Test: `native/bench/light_look_test.cpp`.
- Egenskaper: `block_light_range`.

## 1.243 (2026-12-26, Egen farge og styrke på lyset fra blokker (punkt 550))
- **Nye blokkfelt** `light_temperature` (kelvin, 1000–12000), `light_color` ("#rrggbb") og `light_strength` (0,125–1,875), i blokkdata, `register_block` og `modify_block`. `light` er fortsatt rekkevidden (0–15).
- Lys med ulik farge blandes der de møtes.
- Det vanlige blokklyset (fakler, lykter) er mindre oransje: `#ffc896` i stedet for `#ff9a44`. Lava og ild i basen beholder den gamle fargen.
- Test: `native/bench/light_look_test.cpp`.
- Farge og styrke ligger i en egen verdi per hjørne (`CUSTOM1.x`), bare på flater med slikt lys i nærheten.
- Egenskaper: `block_light_color`.

## 1.242 (2026-12-26, Landskapsvalg og landformer for kontinenter (punkt 540))
- **Fanen Landskap** i «Opprett verden» gjelder nå også verdenstypen Kontinenter: biomstørrelse, hav, fjell, fjellhøyde, sletter (nytt valg), åser, elver, store innsjøer, fosser og fjorder, og profilene Normal, Fjordland, Sletteland og Innsjøland. Med alt på Normal er landet det samme som før.
- **`register_landform`** / `landforms` i `worldgen.json`: en addon former landet i flekker av en kontinentverden (lag av åser, rygger og taffelfjell, terrasser, flate land) med tall. Se `docs/Landformer.md`.
- Terrengprofilen har to nye tall: `land.plains` og `mountains.height` (bare kontinenter). `terrain_profile` fra addons gjelder nå også kontinenter for `coast.sea`, `coast.fjords`, `mountains.amount`, `land.hills` og `lakes.amount`.
- En tunnel som to hovedveier deler, lages én gang, ikke én gang per vei. Før kunne den få to tunneltyper eller lamper fra begge ender.
- Test: `native/bench/landform_test.cpp`, `game/tools/test_worlds.gd`.
- Egenskaper: `worldgen_landforms`.

## 1.241 (2026-12-25, Greiner og løvdusker på trærne (punkt 645))
- Trærne nær deg har greiner som vokser ut fra stammen, med dusker av løv eller nåler i stedet for løvkuber. Greinene kobler seg selv til naboblokkene, så det gjelder alle trær, også fra addons og trær du endrer på.
- Om vinteren står løvtrærne igjen med nakne greiner og kvister i stedet for å bli usynlige. Overgangen er gradvis høst og vår, og noen trær er før andre. Snøvær legger snø på kvistene, og skogen i det fjerne får samme farge.
- **Ny innstilling «Løv på trærne»** under Grafikk: Fyldig (standard) eller Enkelt (løvkuber som før, med kvister om vinteren).
- **`"bare_texture": "mod:tekstur"` i blokkdefinisjonen** (egenskapen `block_bare_texture`): kvistteksturen til treslaget. Uten feltet får løvtrær `base:twigs`. Nye teksturer i base: `twigs` og `twigs_birch`.
- Egenskaper: `block_bare_texture`.

## 1.240 (2026-12-25, Snøfokk og egne vindvirkninger (punkt 641, del 3))
- **Snøfokk** kommer av seg selv i sterk vind der det er vinter og kaldt, også fra klar himmel (`base:snow_drift`, fra 8 m/s og på fullt fra 20).
- **`tnx.register_wind_effect`:** en addon bestemmer hvordan det vinden river med seg ser ut (farge, partikler, tåke, lys, lyd), og biomet tar det i bruk med `wind_effects` i `register_climate`. `base:sand` og `base:snow_drift` kan også endres.
- **Innstillingen Partikler** (av, få, mange) gjelder nå også regn, snø, sand og snøfokk.
- **Rettet:** årstidsprofiler og biomfarger fra addons (`register_season_profile`, `register_biome_color`) nådde ikke fram til været i spillet.
- Docs: [[docs/Vær|Vær]]. Tester: `native/bench/weather_test.cpp`, `mod_test.cpp`, `game/tools/test_weather_fx.gd`.
- Egenskaper: `wind_effects`.

## 1.239 (2026-12-25, Enklere vær som følger biom og årstid (punkt 641, del 1))
- **Fire værtyper:** `base:clear`, `base:cloudy`, `base:precipitation` og `base:storm`. Hver verden har ett vær, og hvert sted tolker det: temperaturen avgjør regn, sludd eller snø, og biomet avgjør hvor mye det faller og hva vinden gjør. **Brudd:** `base:rain`, `base:thunder`, `base:snow`, `base:fog` og `base:sandstorm` finnes ikke lenger, og `precip` i `register_weather` er bare `"rain"` eller `"none"`.
- **Vind i m/s** med eget liv, uavhengig av himmelen: storm er 20–30, og det kan blåse hardt fra klar himmel. `wind.set` tar `speed`. **Brudd:** `wind.get().speed` er ekte m/s (var styrken ganger 8).
- **`register_climate`** får `precipitation` (0–1,5), `wind` (0–3) og `wind_effects` (`{ { id = "base:sand", from = 10, full = 20 } }`). **Brudd:** listen `weather` åpner bare for vær fra addons. Basens fire kommer overalt.
- **Årstidene glir** mellom midten av hver årstid i stedet for å hoppe ved midnatt, så senhøsten går fra regn via sludd til snø.
- `climate.at().wet` er sant bare der det faller regn eller sludd, ikke i snø eller i en ørken.
- Været velges og temperaturen regnes i C++ (`weather_sim.cpp`, `climate_model.h`), på ett sted for spillet og addonene.
- Docs: [[docs/Vær|Vær]], [[docs/Miljo|Miljø]]. Tester: `native/bench/weather_test.cpp`, `game/tools/test_weather.gd`, `test_weather_fx.gd`, `test_environment.gd`.
- Egenskaper: `weather_types`, `climate_wind`, `climate_precipitation`.

## 1.238 (2026-12-25, Effektiv temperatur, le og stormvarsel (punkt 641, del 2))
- **`climate.at` gir `effective_temperature`:** temperaturen på stedet, også i et rom eller ved et bål, justert for vinden og nedbøren der (vindkjøling med ekte formel, og inntil 25 % mer varmetap i regn). I tillegg `wind_speed` (m/s), `precipitation`, `precipitation_amount` og `wind_effects`.
- **Le bak vegger:** en vegg eller skråning på vindsiden gir le, ikke bare et tak. Det gjelder også `wind.at` og varmen fra blokker ute. Under bakken og i et rom er det vindstille.
- **`climate.at_many(list)`:** mange steder i ett kall.
- **Stormvarsel:** hendelsen `weather_warning` kommer omtrent ett minutt før en storm, og `weather.get` har `remaining` og `next`.
- **Kommandoen `/climate`** viser tallene der du står.
- **Brudd:** `climate.at().wet` er `false` under tak og under bakken.
- For C++: `ModApi::climate_here` og `effective_temperature` (`place_climate.h`).
- Docs: [[docs/Miljo|Miljø]], [[docs/Vær|Vær]]. Tester: `native/bench/environment_test.cpp`, `weather_test.cpp`, `game/tools/test_environment.gd`.
- Egenskaper: `effective_temperature`, `climate_at_many`, `weather_warning`.

## 1.237 (2026-12-25, Rom som varmes raskere (punkt 640))
- **`tnx.atmosphere.enable({ heat_capacity = 1.25 })`**: en addon kan si hvor tregt rom skifter temperatur (kJ/K per celle, 0,1 til 100000, standard 10 som før). Ber flere addons om det, gjelder det laveste. Verdensregelen `addons.atmosphere.heat_capacity` slår dem når den er satt.
- Docs: [[docs/Atmosfære|Atmosfære]]. Test: `native/bench/atmo1_test.cpp`.
- Egenskaper: `atmosphere_heat_capacity`.

## 1.236 (2026-12-25, Klær med varme (punkt 636))
- **Komponenttypen `tnx:clothing`** med `warmth` (0 til 40 grader) og `rain` (0 til 1, andel nedbør plagget holder ute). Enhver addon kan knytte den til egne gjenstander og andres med `set_components` eller `components.json`, og leser den med `components.get`. Motoren bruker den ikke selv ennå.
- Docs: [[docs/Gjenstander-API|Gjenstander]] og [[docs/Komponenter|Komponenter]]. Test: `native/bench/component_test.cpp`.
- Egenskaper: `clothing`.

## 1.235 (2026-12-25, Kjøretøy av det som henger sammen (punkt 634))
- **`subgrids.assemble_connected(x, y, z, { stop, tag, check })`** gjør blokkene som henger sammen med én blokk til et kjøretøy, så spilleren kan bygge en båt fritt. Den stopper ved luft, væske og blokkene i `stop`.
- `check = true` ser bare etter: størrelse, vekt, tørre rom, hvor høyt vannet renner inn, og hvor dypt båten blir liggende (eller at den synker).
- Vannet lukker seg der båten lå, også i rommene, og ei elv får elveblokkene sine tilbake.
- Treblokker (`sound: "wood"`) uten egen `density` veier nå 600 kg per m3, ikke 1500, så en båt av planker flyter.
- Test: `native/bench/subgrid_connect_test.cpp`.
- Egenskaper: `connected_hull`.

## 1.234 (2026-12-25, Elvestrøm tar med seg båter (punkt 633))
- En kropp (`subgrids.body`) som ligger i rennende væske, driver med den: motstanden regnes mot farten vannet har, ikke mot stille vann. En elv tar båten med ca. 1 blokk i sekundet.
- **`subgrids.body(id, { current = false })`** slår det av, for en fortøyd båt. Lagres med kjøretøyet.
- Bare strømmen i overflata teller. De svake strømmene under en stille sjø flytter ikke båter.
- Nye sjekker i `test_vehicle_blocks.gd` viser at halvblokker og tynne vegger om bord har sin egen form når man går (punkt 632, løst i punkt 552).
- Test: `native/bench/subgrid_body_test.cpp`.
- Egenskaper: `water_current`.

## 1.233 (2026-12-25, Drops i listene til addons (punkt 631))
- **`blocks.list`** gir `drops` (det blokka slipper når den graves) og `harvest` (høyreklikk-høsting, som en moden bærbusk), og **`mobs.types`** gir `drops`: lister av `{ item, chance, min, max }`. En blokk som gir seg selv har ikke `drops`.
- Slik kan en oppskriftsviser vise hvor en gjenstand kommer fra når den ikke lages: malm, busker og dyr. Sjette del av oppskriftsvinduet (punkt 623).
- Docs: [[docs/Endre-innhold|Endre innhold]]. Test: `game/tools/test_content_changes.gd`.
- Egenskaper: `catalog_drops`.

## 1.232 (2026-12-25, Legg inn oppskriften, fritt oppsett og «brukes i» gjennom merkelapp (punkt 630))
- **`tnx.ui.fill_recipe(player, recipe)`**: legger ingrediensene til en oppskrift i spillerens rutenett for håndverk, fra inventaret hans. Det som lå der går tilbake først, og ruter han mangler noe til blir tomme. Rutenettet ligger hos spilleren, så serveren sjekker oppskriften og sender beskjeden.
- **`layout = "free"`** i elementet `recipe`: hver plass har `x` og `y`, og `arrow = { x, y }` sier hvor pilen står. Slik kan en oppskrift vises med samme oppsett som maskinens eget vindu. På en smal plass krympes oppsettet.
- **`production.recipes({ uses = vare })`** finner også oppskrifter som tar varen gjennom en `#merkelapp`.
- Femte del av oppskriftsvinduet (punkt 623). Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]], [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Tester: `game/tools/test_fill_recipe.gd`, `native/bench/tools_test.cpp`, `native/bench/ui_recipe_test.cpp`, `native/bench/machine_tags_test.cpp`.
- Egenskaper: `ui_fill_recipe`, `ui_recipe_free`.

## 1.231 (2026-12-25, Oppskrift-element i vinduer (punkt 629))
- **`{ type = "recipe", id = ... }`** i `ui.open`: én oppskrift tegnet slik benken (`layout = "grid"`), ovnen (`"furnace"`) eller en maskin (`"flow"`) viser den. Addonen sender `inputs` og `outputs` (fra `recipes.get`, `production.recipes` eller en egen oppskriftstype), `station` og `time`; spillet tegner plassene, bytter bilde gjennom medlemmene i en merkelapp og gir `ui_action` med `item`, `right` og `shift` når spilleren klikker på en plass.
- Plassene har gjenstanden under musa, så taster med `context = "item"` (punkt 627) virker på dem.
- `recipes.get` og `recipes.list` gir `station_block`, blokka som er stasjonen (`base:crafting_table` for `base:workbench`), så en viser får bilde av stasjonen også for stasjoner fra addons.
- Sidepaneler (punkt 626) blir aldri bredere enn plassen: linjer brytes, og for høyt innhold blar. Rettet etter PC-test: panelet til venstre dekket inventaret i kreativ.
- Punkt 628 (felles oppskriftsregister) trengs ikke: oppslagene finnes allerede, og en egen oppskriftstype er bare data i dette elementet.
- Fjerde del av oppskriftsvinduet (punkt 623). Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `native/bench/ui_recipe_test.cpp`, `game/tools/test_addon_recipe.gd`.
- Egenskaper: `ui_recipe`.

## 1.230 (2026-12-25, Taster over gjenstander (punkt 627))
- **`context = "item"`** i `tnx.register_key`: tasten virker når en meny er åpen og musa er over en gjenstand (inventaret, kister, katalogen, plasser i addon-vinduer), og `key_pressed` får `item`. Serveren sjekker at gjenstanden finnes.
- Tredje del av oppskriftsvinduet (punkt 623). Docs: [[docs/Taster-fra-addons|Taster fra addons]]. Tester: `native/bench/ui_window_test.cpp`, `game/tools/test_addon_window.gd`.
- Egenskaper: `key_item_context`.

## 1.229 (2026-12-25, Sidepaneler ved inventaret og alle menyer (punkt 626))
- **`dock = true`** i `ui.open` (med `side = "left"` eller `"right"`): vinduet er et sidepanel som vises ved siden av inventaret, kister, ovnen, benken og alle addon-vinduer, og fyller plassen ut til skjermkanten i hele høyden. Det holder ikke på kontrollene, lukkes ikke med Esc og blir stående når spilleren dør.
- En katalog med `rows = 0` fyller høyden, og valgene og sideteksten i katalogen krymper i et smalt panel.
- Andre del av oppskriftsvinduet (punkt 623). Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `game/tools/test_addon_dock.gd`, `native/bench/ui_catalog_test.cpp`.
- Egenskaper: `ui_dock`.

## 1.228 (2026-12-25, Katalog-element i vinduer (punkt 625))
- **`{ type = "catalog", id = ... }`** i `ui.open`: alle gjenstandene i spillet i et rutenett med søk (navn, id, `@addon`, `#merkelapp`) og valg av addon og kategori. Spillet fyller det selv, så addonen sender bare `columns`, `rows` (0 = det som får plass), `cell`, `search` og `filters`. Et klikk gir `ui_action` med `item`, `right` og `shift`.
- Søket ligger i C++ (`ItemSearch`) og rutenettet tegner bare siden som vises. Nye ikoner lages høyst 3 ms per bilde.
- Første del av oppskriftsvinduet (punkt 623). Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `native/bench/ui_catalog_test.cpp`, `game/tools/test_addon_catalog.gd`.
- Egenskaper: `ui_catalog`.

## 1.227 (2026-12-25, Basens merkelapper i blokkfiltre og språknøkler som argument (punkt 615 og 614))
- **Rettet:** `#base:logs` og andre merkelapper fra basen i `world.scan` (`blocks`), `world.raycast` (`ignore`, `only`), `projectiles.spawn` og `subgrids.drive_to` (`roads`) traff ingenting. De slås nå opp på samme måte som `world.has_tag`.
- **`args` kan være språknøkler** i `players.message`, HUD-elementer, vinduer (også listerader, faner og tegneflaten), skjermer på blokker og `mobs.set_label`: verdien vises på spillerens språk. En tekst som ikke er en nøkkel, vises som den er.
- Test: `native/bench/tools_test.cpp`, `game/tools/test_addon_hud.gd`.
- Egenskaper: `translated_args`.

## 1.226 (2026-12-25, Grafikkpakke 2: grønn li, dis i dalene, snøgrense, glans og vann uten striper (punkt 610))
- **`"gloss": 0..1` i blokkdefinisjonen** (egenskapen `block_gloss`): hvor blank flaten er (0 = matt som før, 1 = blank). I base: is, glass, obsidian, skifer og snø. Uten feltet er blokken som før.
- **Grønn li:** fra LOD 1 ser sidene på gressblokker ut som toppen, så en li ikke blir stripete av de brune sidene.
- **Dis i dalene** (`mist` i `himmel.json`): lav dis som tetner med avstanden, i blokkene, det fjerne landet og vannet. Følger innstillingen Avstandståke (0 = av).
- **Jevn snøgrense:** fra LOD 2 tar celler med blandet overflate fargen til flertallet rundt seg, så fjellene ikke er prikkete.
- **Vann uten striper:** bølger som er kortere enn et par piksler tas ut, så vann sett flatt ikke flimrer i vannrette striper.
- Nettpakkene er uendret. Se `docs/Lys-og-himmel.md`.
- Egenskaper: `block_gloss`.

## 1.225 (2026-12-25, Navn og status over hodet på dyr, NPC-er og entiteter (punkt 607))
- **`mobs.set_label(target, { name, status, args, color })`** viser navn og status over hodet, på språket til hver spiller. `nil` tar teksten bort.
- Vises for de 24 nærmeste innen 16 blokker. Innstillingen «Navn over hodet på dyr og folk» slår det av.
- Protokoll: ny pakke `S_MOB_LABEL` `{ uid, label }`, sendt bare når teksten endres.
- Test: `game/tools/test_mob_labels.gd`, `native/bench/mob_look_test.cpp`.
- Egenskaper: `mob_labels`.

## 1.224 (2026-12-25, Lange ruter for NPC-er og addons (punkt 600))
- **`nav.request(from, to [, options])`** bestiller et langt rutesøk (opptil 50000 celler, standard 20000) og gir et nummer med en gang. Søket står i kø og regnes noen celler per bilde (600 for alle til sammen), så det gir ikke hakk. **`nav.result(id)`** gir `status = "pending"` mens søket venter og siden samme svar som `nav.path`, én gang. **`nav.cancel(id)`** avbestiller.
- **Ruter huskes og deles:** en rute som nådde fram, huskes i to minutter. Den som spør om samme mål fra en celle på ruten (samme kropp, samme verden), får resten av ruten uten nytt søk, etter en sjekk av at den fortsatt kan gås.
- **Veier foretrekkes:** `prefer = { blokker eller #merkelapper }` og `prefer_cost` (0,1 til 1, standard 0,5) i `nav.path` og `nav.request`, og som felt på dyret (`register_mob`): et steg på de blokkene er billigere, så ruten følger veien når omveien ikke er for lang.
- **NPC-er og entiteter:** når det vanlige søket (600 celler) ikke når fram, bestiller NPC-en et langt søk, står til svaret kommer og går så hele ruten. Dyr er som før.
- Søket er `MobPathSearch` og køen `MobRoutes` i `native/src/core/mobs/` (C++). Addons som bruker `nav.path` virker som før.
- Tester: `native/bench/mob_routes_test.cpp` (måler også 100 og 200 innbyggere som spør samtidig), `nav_api_test.cpp`, `game/tools/test_nav_long.gd`.
- Egenskaper: `nav_request`, `nav_prefer`.

## 1.223 (2026-12-25, Arbeid og bæring for NPC-er (punkt 599))
- **Bærejobber:** `jobs.post` med `carry` (gjenstand), `amount`, `from` og `to`. Arbeidere med `act = { work = tavle }` henter varen, går til målet og leverer. Uten `from` eller `to` brukes lagrene til tavla.
- **Maskiner, ovner og `storage`-blokker** kan være start, mål og lager (`jobs.add_store`), også i andre verdener enn hovedverdenen. For maskiner gjelder reglene til `machines.insert`/`machines.extract`, så en innbygger kan legge malm i en knuser fra et annet addon. Ovner tar `slot`.
- **Grave- og hoggejobber:** `jobs.post` med `dig` (en blokk eller en boks, høyst 4096 celler) og `only` (hvilke blokker). Arbeideren får det blokkene slipper, og bærer det til nærmeste lager.
- **Overskudd etter bygging** bæres tilbake til lageret (slagene arbeideren hentet). Ny fase `unloading` i `goals.get`.
- **Varianter i en mal** (seng mot sør, dør i begge halvdeler, trapp og vindu som er dreid, gjerde med armer) regnes som gjenstanden som setter dem: byggeren trenger `base:bed`, ikke `base:bed_fs` og `base:bed_hs`. Det gjelder behov (`needed`, `missing`), henting, retur og riving. Én seng dekker fot og hode, én dør begge halvdeler. Blokka som settes, er varianten fra malen.
- Reglene ligger i C++ (`core/mod/entities/job_work.cpp`, `goal_runner_work.cpp`, `core/mod/api/api_jobs.cpp`). GDScript er lim: handlingen `npc_dig` og spørsmålet `npc_sack_take`.
- Test: `game/tools/test_npc_work.gd` (ekte kister), `native/bench/job_machine_test.cpp`, `jobs_test.cpp`.
- Egenskaper: `job_carry`, `job_dig`, `job_machine_stores`.

## 1.222 (2026-12-25, En byggmester med full sekk står ikke lenger fast (retting til punkt 598))
- **Feilen:** en oppgradering river først, så sekken (16 plasser) ble full av det som ble revet. Det den hentet fikk ikke plass og gikk tapt, bygget sto, og `npc_needs_material` ble sendt mange ganger i sekundet.
- **Legger fra seg først:** ved lageret legger arbeideren fra seg det resten av planen ikke bruker, før den henter. `npc_needs_material` har fått `needed` (det resten av planen bruker i alt).
- **Tar aldri mer enn det er plass til:** resten blir i lageret. Det sekken ikke har plass til når noe rives, graves eller gis (`npcs.give`), slippes på bakken ved NPC-en i stedet for å forsvinne.
- **Spør høyst hvert tiende sekund** for samme blokk.
- **Hoppede blokker prøves igjen:** et steg som ble gitt opp fordi noen sto i veien eller NPC-en ikke nådde fram, prøves én gang til, sist i planen. Først da meldes `npc_step_failed`. Blokker som alt står, går NPC-en ikke bort til.
- **Full sekk ved riving:** når det som rives ikke lenger får plass, går NPC-en til nærmeste lager og legger fra seg det bygget ikke trenger (`npc_needs_material` med `full = true`). Flere slag hentet på samme tur telles nå riktig mot plassen i sekken.
- **Står selv i veien:** NPC-en går til et sted ved siden av cella der det går an å stå. Et byggeoppdrag begynner når NPC-en er innen `reach` (høyst 16) fra ankeret, ikke bare 3,5.
- **Fundament som alt er fast**, går NPC-en ikke bort til: et bygg som tas opp igjen etter en pause, kommer raskt dit det slapp.
- **Hopper mot en vegg:** står NPC-en stille i to sekunder på vei til en blokk, ber den om en rute rundt i stedet for å hoppe på stedet til tiden går ut.
- Test: `native/bench/jobs_test.cpp` (full sekk under oppgradering).

## 1.221 (2026-12-25, Byggeordrer (punkt 598))
- **`npcs.build`, `npcs.order`, `ents.build`, `ents.order` og jobber med `build`** tar `options`: `from` (bare forskjellen fra malen som står der bygges: oppgradering mellom to nivåer), `clear` (tomta ryddes: luft i malen graves ut, blokker i veien byttes), `foundation` og `foundation_depth` (fyll under bygget ned til fast grunn).
- **NPC-er henter materialer selv** når de bygger for en jobbtavle med lagre: de går til lageret, tar det resten av planen mangler (opptil 64 av hvert slag per tur) og bygger videre der de slapp. `npc_needs_material` har nå `missing`.
- **Høyere enn 4,5 blokker:** stegene i en byggeplan når 32 blokker opp og ned (`npc_build_height` på dyreslaget), så vegger, tak og sjakter bygges fra bakken.
- Blokker med retning følger dreiningen av bygget. Planen kan ha 8192 steg (før 4096 blokker).
- **I C++:** byggeplanen (`core/mobs/npc_plan.h`) og byggerens bilder mellom to blokker (`NpcJobSim`, `core/mobs/npc_build_step.h`). GDScript setter selve blokka. Skymåling, 200 byggere: 2,37 → 0,52 ms per bilde (`game/tools/bench_npc.gd`).
- Test: `game/tools/test_npc_orders.gd`, `game/tools/test_npc_native.gd`, `native/bench/npc_plan_test.cpp`, `npc_build_step_test.cpp`, `jobs_test.cpp`.
- Egenskaper: `npc_build_options`, `job_build_fetch`.

## 1.220 (2026-12-25, Trådløs buss for PLS (punkt 594))
- **Bussen over radio:** en bussblokk (`register_bus_node`) som også er en trådløs node (`register_wireless_node`, `transceiver`) fører bussen videre til de andre på samme kanal, når begge er innenfor rekkevidden til hverandre. `wireless.set_channel` bytter kanal.
- **Rettet:** en busskabel med `connects` leder bussen i alle variantene sine, og en dreid PLS (`rotates`) kjører programmet sitt og beholder det etter omstart.
- **Rettet:** et vindu som får nytt innhold mens spilleren skriver, beholder markøren, angre og fokus i tekstfeltene og listene.
- Test: `native/bench/plc_io_test.cpp`.
- Egenskaper: `wireless_bus`.

## 1.219 (2026-12-25, Skjermer på blokker med tegning og trykk (punkt 593))
- **`shapes`, `pixels` og `press` i `screen`** (`fx.set` og maskineffekter): en skjerm på en blokkside kan ha stolper, grafer, lamper og knapper, med de samme formene som `canvas` i vinduer.
- **Hendelsen `fx_pressed`:** spilleren høyreklikker på skjermen, og addonen får punktet og formen under det. Serveren sjekker avstanden og finner formen selv.
- Skjermer teller ikke lenger mot de 32 effektene per addon. En addon kan ha 512 effekter som bare er en skjerm, og de sendes bare til spillerne i nærheten.
- Test: `native/bench/fx_screens_test.cpp`, `game/tools/test_addon_screens.gd`.
- Egenskaper: `fx_screen_shapes`.

## 1.218 (2026-12-25, Nodeeditor i vinduer fra addons (punkt 592))
- **Elementet `nodes`:** noder med innganger, utganger og felt som spilleren setter ut, flytter og kobler. Addonen gir slagene, og får det ferdige skjemaet som verdien til feltet. Zoom, panorering, minikart og ledninger som følger musa skjer hos spilleren.
- **`ui.live`:** viser verdier på utgangene og feil på nodene uten å bygge vinduet på nytt. Ny pakke `ui_live` i S_MOD_UI.
- Vinduer kan være opptil 1600 piksler brede (900 før).
- **Rettet:** serveren kastet svar fra vinduer på over 16 KB, så lange tekster i et felt over flere linjer forsvant i flerspiller. Grensen er nå 192 KB.
- Test: `native/bench/ui_nodes_test.cpp`, `game/tools/test_addon_nodes.gd`.
- Egenskaper: `ui_nodes`.

## 1.217 (2026-12-25, I/O-katalog, buss og signal per side for PLS (punkt 590, 591))
- **`register_io`, `io.functions`, `io.read`:** hver blokk har en liste med funksjoner automatikk kan lese og sette. Maskiner, nettnoder, multiblokker og signalmoduler har sine fra før; en addon navngir felt i egne komponenter.
- **`register_bus_node`, `bus.devices`, `bus.set_name`:** busskabler, I/O-porter og enheter. Et program bruker `inp.io.<navn>` og `out.io.<navn>`.
- PLS-en har sin egen bryter på maskiner (`run`, `speed`), adskilt fra `enabled`. Den slippes når programmet stopper. Ny grunn: `plc_off`.
- **Signalrollen `io`:** eget nivå ut og inn på hver side og hver kanal (`out.signal`, `out.bundle`, `inp.bundle`), og meldinger inn (`inp.messages`).
- `out` og det programmet holder lagres i `plc.json`. `plc.status` har `io_errors`.
- Test: `native/bench/plc_io_test.cpp`.
- Egenskaper: `io_catalog`, `bus`, `signal_faces`.

## 1.216 (2026-12-25, NPC-er: dører, retning, klipp og grense (punkt 583), og hakk når nye dyr kommer (586))
- **`opens_doors = true`** i `register_mob` og `register_entity_kind`: ruten går gjennom dører, og dyret åpner dem og lukker dem etter seg. Addoner spørres med `before_door_toggle` (`player = 0`, `uid`, `npc` eller `ent`).
- **`npcs.set_yaw(id, yaw)`** og **`ents.set_yaw(id, yaw)`**, `yaw` som siste felt i `npcs.create` og `ents.spawn`, og `yaw` i `npcs.get`/`npcs.list`.
- Grensen er 256 NPC-er per verden (før 64). NPC-er som står eller går langs en rute regnes i samme takt som dyr.
- .glb-klipp som bare dreier et lem, beholder plassen fra hvilestillingen i fila.
- 586: modeller og mesher til dyreslagene lages mens verdenen lastes, nye dyr får tegningene fordelt på flere bilder (1 ms per bilde), og klientens ende av den lokale kanalen leverer høyst 2 ms pakker per bilde.
- 608: dyr langt unna går synlig, også på «Lav»: 30 positurer i sekundet til 64 blokker og 15 lenger ute på «Normal» (før 15 til 48 og så 5; «Lav» sto stille fra 24 og får nå 10).
- Test: `game/tools/test_npc_doors.gd`, `test_mob_models.gd`, `test_mob_view_native.gd`, `test_local_pipe.gd`, `native/bench/mod_test.cpp`, `mob_turns_test.cpp`. Måling: `game/tools/bench_npc.gd`.
- Egenskaper: `npc_doors`, `npc_yaw`.

## 1.215 (2026-12-25, Basens varer i maskinbuffere, egne klipp på multiblokker (punkt 580, 555))
- **`#merkelapp`** i maskinbuffere, plasser og nettfiltre tar nå også basens medlemmer (`#base:logs`), ikke bare det addons har lagt til.
- **`formed_model.clips`** tar maskinens egne `states` (`register_machine`), ikke bare motorens tilstander. `register_machine` avviser klipp for en tilstand maskinen ikke har.
- Egenskaper: `formed_clip_states`.

## 1.214 (2026-12-25, Rett vann i fosser og båter (punkt 468 og 557))
- **`subgrids.push`** gjelder nå i én tick (0,1 s som standard) uansett bildefrekvens. Før varte dyttet ett serversteg, så en motor ble svakere jo høyere FPS var. En addon som dytter hver tick, får den farten kraften skal gi, og kan be om `steady_push`. **Brudd:** krefter som er skrudd opp for å veie opp for dette, blir for sterke.
- Vannet utenfor vises ikke lenger mellom et tynt skrog og en kiste som står inntil det, og heller ikke i hjørnene.
- Bratte fosser har ikke lenger mørkeblå trekanter på sidene eller «hull» ved kanten der sanden vises.
- Test: `native/bench/subgrid_body_test.cpp`, `flood_test.cpp` og `water_slope_test.cpp`.
- Egenskaper: `steady_push`.

## 1.213 (2026-12-24, punkt 462: den gamle generatoren er fjernet)
- **Brudd:** verdenstypen `base:normal` finnes ikke lenger. Alle verdener som ikke er flate, også verdenstyper og dimensjoner fra addons, lages av generatoren `base:regions` ([[docs/Ny-generator|Ny generator]]) med planlagte huler, bergarter i lag, hovedveier, landsbyflater og stempler.
- **Brudd:** tallene i `terrain_profile` som bare den gamle brukte er borte: `shapes.desert.dunes`, `mountains.to`, `rivers.half_width`, `rivers.creek_half_width`, `caves.tunnel`, `caves.hall_threshold` og `caves.lava_threshold`. En addon som setter dem, lastes ikke. Bruk `rivers.amount`, `caves.large`, `caves.small`, `caves.size` og `mountains.amount` ([[docs/Terrengprofil|Terrengprofil]]).
- Rettet: hovedveier går helt inn til gata i landsbyene fra site-kroken, og rundt hustomtene i stedet for gjennom dem.
- Rettet: `replace_biomes` etterlot enkelte kolonner av det gamle biomet der tre biomer møtes. Core 0.109.0, generatorversjon 14, kartversjon 12. Test: `gen_test`, `gen_biome_test`.

## 1.212 (2026-12-24, punkt 552: stigende vann og synking)
- Et hull i skroget, eller en ripe under vann, slipper nå vannet **gradvis** inn i rommet, til det står like høyt inne som ute. Vannet tegnes, veier og gir slagside, og båten synker når den blir for tung ([[docs/Subgrids|Subgrids]], «Stigende vann og synking»). Før var rommet vått med en gang.
- **`subgrids.pump(id, m3 [, x, y, z])`** tar vann ut (negativt) eller fyller i, i ett rom eller alle. Gir `{ ok, moved }`.
- **`subgrids.get(id)`** har `water` og `rooms`, og `dry` er nå det som fortsatt er tørt.
- Hendelsen **`subgrid_flooding`** når vann begynner å renne inn.
- **Merk:** oppdriften (`subgrids.body`) og `physics.submerged` regnes av blokkene og de tette rommene, ikke av hele boksen. Et kjøretøy med mye luft i boksen (mast, åpent dekk) ligger dypere enn før.
- Egenskapen `hull_flooding`. Core 0.108.0, protokoll 46. Test: `native/bench/flood_test.cpp`.

## 1.211 (2026-12-24, punkt 552: ekte kollisjonsbokser på kjøretøy)
- Et kjøretøy kolliderer nå med **de solide blokkene om bord**, slått sammen til få bokser, ikke med én boks rundt alt ([[docs/Subgrids|Subgrids]], «Kollisjonsbokser»). Gjelder alle kjøretøy (også tog) mot verdenen, mot andre kjøretøy og ved påkjørsel. `subgrid_stopped`, `subgrid_collided` og `vehicle_hit` sendes som før, men ikke lenger for luft inne i boksen.
- Den som er om bord, kolliderer med formen på halvblokker, trapper, tynne vegger og modeller, ikke med hele cella.
- **Merk:** en addon som regnet med at den tomme plassen i boksen var stengt (en lasteprofil), må sette blokker der eller sjekke plassen selv.
- Egenskapen `vehicle_shapes`. Core 0.107.0. Ingen nye funksjoner, ingen ny protokoll. Test: `native/bench/vehicle_shape_test.cpp`.

## 1.210 (2026-12-24, punkt 552: tørre rom i kjøretøy)
- Verdenens vann går ikke lenger gjennom skroget på en båt: i de **tørre rommene** i et kjøretøy tegnes ikke vannflata, og spillere, dyr, gjenstander og kameraet er ikke i vann. Gjelder alle kjøretøy uten at addonen gjør noe ([[docs/Subgrids|Subgrids]], «Tørre rom»).
- **`subgrids.get(id).dry`**: hvor mange m3 tørre rom kjøretøyet har, 0 når det er hull i bunnen. Ikke med i `subgrids.list`.
- Egenskapen `dry_rooms`. Core 0.106.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/hull_test.cpp`, `game/tools/test_dry_rooms.gd`.

## 1.208 (2026-12-24, punkt 462: lamper og pilarer på hovedveier)
- `lamp`, `lamp_post`, `lamp_every`, `lamp_height`, `lamp_side`, `pier` og `pier_every` på en vei virker nå også når veien har `"network": true` ([[docs/Veier|Veier]]). Pilarer står bare under dekke over tørre senkninger, aldri i vann. Core 0.104.0. Ingen brudd. Test: `native/bench/road_map_test.cpp`.

## 1.207 (2026-12-23, punkt 510: landskapet i «Ny generator»)
- Nye tall i `terrain_profile`, bare for `base:regions`: `biomes.size`, `land.size`, `land.hills`, `mountains.amount`, `rivers.amount`, `rivers.falls`, `lakes.amount`, `coast.fjords` og `coast.sea` ([[docs/Terrengprofil|Terrengprofil]]). Alle er 1 som standard, og da er verdenen den samme som før.
- Spilleren velger det samme i fanen **Landskap** i «Opprett verden» ([[docs/Opprett verden|Opprett verden]]). Valget ganges med tallet addonene har satt.
- Når `mountains.amount` er under 1, blir stempler som er over 150 blokker høye (`hi`), sjeldnere, og ved 0 kommer de ikke.
- Egenskapen `worldgen_landscape`. Core 0.97.0. Ingen brudd, ingen ny protokoll, regionkartets format uendret. Test: `native/bench/landscape_test.cpp`.

## 1.206 (2026-12-23, punkt 544: effekter på kjøretøy)
- **`fx.set` og `fx.play`** med et kjøretøys id som `frame` (`fx.set(id, { x, y, z, frame = togId }, def)`) vises for alle i verdenen kjøretøyet er i, og følger det mens det kjører, dreier og heller. Stedet, `offset`, modeller og skjermer regnes i kjøretøyets egne retninger. Partiklene slippes i verdenen, så røyken blir hengende igjen bak toget. Før ble slike effekter ikke vist. Det samme gjelder effekter på maskiner om bord og `sound.play` med et sted på kjøretøyet ([[docs/Effekter-fra-addons|Effekter fra addons]]).
- En effekt som er satt på et kjøretøy, blir borte når kjøretøyet er borte, men addonen må fjerne den med `fx.remove`.
- Egenskapen `vehicle_fx`. Core 0.95.0. Ingen ny protokoll. Test: `game/tools/test_addon_fx.gd`.

## 1.204 (2026-12-23, punkt 545, 546 og 548: blokker om bord på kjøretøy)
- **`block_used` og `item_used`** (og `item_use_start`/`item_use_end`) kommer også for blokker i et kjøretøy (subgrid). `x, y, z` er da kjøretøyets egne celler og `frame` er kjøretøyets id, som i `world.get_block({ x, y, z, frame })`. `before_item_use`, `before_container_open`, `before_door_toggle`, `before_harvest` og `before_station_open` har også `frame` når blokken ikke står i hovedverdenen. **Se på `frame`** før du bruker `x, y, z`: en lytter som ikke gjør det, tror klikket gjaldt hovedverdenen. Derfor får bare addons med `"api": "1.204"` eller nyere i `mod.json` disse fire hendelsene fra kjøretøy; eldre addons får dem fra verdenene som før.
- **`containers.*`** virker om bord med `frame` = kjøretøyets id; grunnen `frame` finnes ikke lenger. Innholdet følger blokkene ved `subgrids.assemble` og `disassemble`, og er på plass når `subgrid_assembled` og `subgrid_disassembled` kommer.
- Trapper, dører, luker, senger og blokker med `rotates` får retning i kjøretøyets egne retninger når spilleren bygger dem om bord ([[docs/Subgrids|Subgrids]]).
- Egenskapen `vehicle_blocks`. Protokoll 43. Core 0.93.0. Test: `game/tools/test_vehicle_blocks.gd`.

## 1.203 (2026-12-23, punkt 543, 547 og 549 tog i svinger)
- **Dreid boks på bane** (punkt 543): `subgrids.follow` (og ruter) og det som er koblet til et kjøretøy i bevegelse, prøves mot blokkene med boksen dreid med kjøretøyet, som `subgrids.drive` alt gjorde, og høyden følger hellingen. Før gjaldt den rette boksen rundt hjørnene, så lange vogner stoppet i svinger de hadde plass i. Ikke rotorer.
- **`keep_facing = true`** i `subgrids.follow` (punkt 549): kjøretøyet og vognene det drar i kjetting beholder den veien nesen står langs banen. Uten valget snus de langs banen som før. Lagres med verdenen, og ruter tar det med når kjøretøyet alt står på rutens bane ([[docs/Kjoretoyfysikk|Kjøretøyfysikk]]).
- Kollisjon mellom kjøretøy ser bare nærmere på par der boksene møtes (punkt 547).
- Egenskapen `path_keep_facing`. Core 0.92.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/subgrid_couple_test.cpp`.

## 1.202 (2026-12-23, punkt 459 bergarter)
- **`register_rock`** / `rocks` i `worldgen.json`: bergarter i lag (`shape = "layer"`) eller soner (`"zone"`) med vekt, høyde og `ores` (hvor mye det er av hver malm i bergarten) ([[docs/Bergarter|Bergarter]]). Lag, soner og `ores` gjelder `base:regions`; i andre verdenstyper blir bergarten klumper i steinen. Høyst 32 per addon.
- Malm og bassenger som kan erstatte `base:stone` (standard for `replaces`), kan også ligge i bergartene.
- Nye tall i `terrain_profile`: `rocks.layers`, `rocks.thickness`, `rocks.fold`, `rocks.zones` og `rocks.zone_size`.
- Egenskapen `worldgen_rocks`. Core 0.91.0. Ingen brudd, ingen ny protokoll, regionkartet uendret; huler, jord og vann er de samme. Test: `native/bench/rocks_test.cpp`.

## 1.200 (2026-12-23, punkt 459 underjordiske steder)
- **`placement.where = "place"`** med `place = { parts, ends, size, weight }` i `register_structure`: et sted under bakken satt sammen av deler som møtes i dører ([[docs/Underjordiske-steder|Underjordiske steder]]). Dørene er markører av typen `door`, og hoveddelen har markøren `entrance`. Bare i `base:regions`: huleplanen gir stedet plass og fører en gang til inngangen.
- Nytt tall i `terrain_profile`: `caves.places` (0 til 2, standard 0.5).
- `structures.find` gir `kind = "place"`.
- Egenskapen `worldgen_places`. Core 0.89.0. Ingen brudd, ingen ny protokoll, regionkartet uendret; verdener uten et slikt sted får samme huler som før. Test: `native/bench/place_test.cpp`.

## 1.199 (2026-12-23, punkt 459 huler)
- **`shape = "look"`** i `register_cave` / `caves`: hogger ingenting, men kler hulene generatoren lager selv, med `floor`, `ceiling`, `wall` og `decor` etter biom og høyde ([[docs/Huler-fra-addons|Huler fra addons]]). Den første som passer, vinner.
- Verdener av typen `base:regions` har nye, planlagte huler ([[docs/Huler|Huler]]) i stedet for støyhulene. Nye tall i `terrain_profile`: `caves.large`, `caves.small`, `caves.entrances`, `caves.size`, `caves.links` og `caves.loops`. `caves.tunnel`, `caves.hall_threshold` og `caves.lava_threshold` gjelder nå bare de andre verdenstypene.
- Strukturer med `"where": "cave"` settes midt i en hall i cella si i `base:regions`.
- Egenskapen `cave_looks`. Core 0.87.0. Ingen brudd, ingen ny protokoll, regionkartets innhold uendret. Test: `native/bench/caveplan_test.cpp`.

## 1.198 (2026-12-22, punkt 515 tunneler)
- **`register_tunnel`** / `tunnels` i `worldgen.json`: tunneltyper som hovedveiene hogger ut der de bestiller en tunnel ([[docs/Tunneler|Tunneler]]). Valg: `roads`, `min_length`/`max_length`, `priority`. Utseende: `height` (3–8), `wall` (foring mot væske), `portal` (ring rundt åpningen), `lamp`, `lamp_every`, `portal_out`/`portal_in` (munningen: en boks ut av og inn i fjellet, standard cores enkle boks), `portal_structure`/`portal_structure_diagonal` (en ferdig bygd portal fra en struktur). Uten en type som passer hogges en tunnel 4 høy med veiens `base`. Væske slipper aldri inn; huler som krysses står åpne. Høyst 16 per addon.
- Egenskapen `worldgen_tunnels`. Core 0.86.0. Boringene holder seg unna vann ved endene (litt færre tunneler enn før). Ingen brudd, ingen ny protokoll, regionkartet uendret. Test: `native/bench/tunnel_map_test.cpp`.

## 1.197 (2026-12-22, ledninger som lyser med signal)
- **`wire.lit`** (0 til 3) i `register_block` med `shape = "wire"`: ledningen tegnes med så mye `emissive` mens den fører signal. Egenskapen `wire_lit`.
- Rettet: en flateledning som går inn i en tynnere ledning (eller en port) hadde åpen ende.
- Core 0.85.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/face_wire_test.cpp`.

## 1.196 (2026-12-22, punkt 525 og 518 blokkdreining)
- **`rotates` på `shape = "boxes"`** (punkt 525): boksene dreies om midten av cella i de fire variantene (`_rw`, `_rn`, `_re`), og plasseringen velger retning som for terninger og modeller. Før ble ingenting satt (spillet lette etter et skråtak). Knapper, spaker og stempelhoder som skrives mot nordveggen i dreining 0 (forsiden mot sør) sitter riktig på alle vegger.
- **`up_down = true`** sammen med `rotates` på en terning eller boksblokk (punkt 518): to varianter til, `_ru` (forsiden opp) og `_rd` (forsiden ned). Blokka slik den er skrevet vippes en kvart omdreining om øst-vest-aksen, så baksiden (nord) går ned eller opp. Klikk på et gulv gir forsiden opp, i et tak forsiden ned (`place = "face_away"` motsatt); på en vegg som før. Teksturene `front`, `back`, `top` og `bottom` følger med.
- Nett- og signalnoder, maskiner (`sides`, `machines.info` gir `turn` 4/5 og `facing` `u`/`d`) dreies med. Effekter (`fx`) og festepunkter på `_ru`/`_rd` står som skrevet (ikke vippet). Modeller (`shape = "model"`) og skråtak får ikke `up_down`.
- Egenskapene `block_turn_up_down` og `turned_boxes`. Core 0.84.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/machine_facing_test.cpp`, `game/tools/test_turned_boxes.gd`.

## 1.195 (2026-12-22, punkt 517 og 520 porter og buntkabel)
- **`role = "gate"`** i `register_signal_node`: en logikkport regnet i C++ uten Lua ([[docs/Signal-og-data|Signaler]]). Felt: `logic` (`and`, `or`, `not`, `xor`, `nand`, `nor`, `latch`, `delay`), `inputs` (flater eller sider, standard venstre, høyre og bak), `output` (standard `front`), `set`/`reset` (lås), `delay` (1–50 steg). Utgangen er `max` eller 0, ett steg etter inngangene, og bare ut av utgangsflata. Dreies med `rotates`.
- **`signal.set_delay(x, y, z, steps)`**: forsinkelsen for én forsinker (lagres i feltet `delay` i `tnx:signal_node`). Trenger `world.edit`.
- **`channel = "*"`**: noden kobler til alle kanaler (rød ledning, porter og lamper som i Red Power), men ikke til buntkabel. Isolerte ledninger er noder med hver sin kanal.
- **`bundle = { kanaler }`** på en `wire` eller `repeater`: en buntkabel som fører opptil 32 kanaler side om side. Den kobles til andre buntkabler og til noder med en av kanalene. `signal.info` gir `channels`.
- Egenskapene `signal_gates` og `signal_bundles`. Core 0.83.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/signal_gate_test.cpp`.

## 1.194 (2026-12-22, punkt 519 eget lager i addonblokker)
- **`storage = { slots }`** på `register_block` (1–108 plasser): blokka er en kiste med så mange plasser, med kistevindu, lagring, flerspiller og `containers.*` ([[docs/Kister-og-gjenstander-pa-bakken|Kister og gjenstander på bakken]]). Kan ikke brukes sammen med `shape = "wire"`/`"fluid"` eller en annen `interact` enn `"chest"`. Core 0.82.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/storage_test.cpp`, `game/tools/test_storage_block.gd`.

## 1.193 (2026-12-22, punkt 523 skinner med kurveverktøyet)
- **`curve_tool`** får `center` (frie ender midt i blokka), `radius = { min, max, default }` (rette strekk og sirkelbuer i alle vinkler (punkt 533, core 0.86.1), musehjulet endrer radiusen) og `split` (sporveksel: en ende midt på en kurve med samme profil deler den) ([[docs/Kurver|Kurver]]). `curve_placed`/`before_curve_place` får `radius`, `split_from` og `split_to`. Ny melding `curve_tool.too_tight`.
- **`curves.at_point(x, y, z)`**: kurvene med en ende i samme blokk, med retningen inn i kurven.
- Spillet sender nå punktene spilleren siktet på (ikke de festede); serveren fester selv som før. Core 0.81.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/curve_rail_test.cpp`.

## 1.192 (2026-12-22, punkt 514 bruer)
- **`register_bridge`** / `bridges` i `worldgen.json`: brutyper som hovedveiene bygger der de bestiller en bru ([[docs/Bruer|Bruer]]). Valg: `roads`, `over` (`creek`, `river`, `lake`, `dip`), `min_length`/`max_length`, `min_height`/`max_height`, `priority`. Utseende: `style` (`deck` eller `culvert`), `deck`, `deck_depth`, `rail`, `rail_height`, `pier`, `pier_every`, `pier_width`, `arch`, `arch_depth`, `pipe`, `opening`. Uten en type som passer legges veiens enkle dekke som før. Vannet endres aldri. Høyst 16 per addon.
- Egenskapen `worldgen_bridges`. Core 0.80.0. Ingen brudd, ingen ny protokoll, regionkartet uendret. Test: `native/bench/bridge_map_test.cpp`.

## 1.191 (2026-12-22, punkt 513 hovedveier)
- **`"network": true`** på en vei (`register_road` / `roads`): i `base:regions`-verdener legges veien i verdenskartet etter vannet, mellom landsbyflatene (knutepunktene fra `s.knot`) og stemplenes `road`/`bridge`-punkter, med rutesøk der bratt land og vannkryssing koster mye ([[docs/Veier|Veier]]). Veien bestiller bruer over vann og dype senkninger og tunneler der det er billigere enn å gå over fjellet; 513 legger et enkelt brudekke.
- Nye felt: `stamps`, `shoulder`, `shoulder_surface`, `ditch`, `max_grade`, `links`, `max_length`, `bridge_span`, `bridge_clearance`, `bridge_cost`, `climb_cost`, `steep_cost`, `tunnel_min`, `tunnel_max`, `tunnel_cost`. Docs lister hvilke felt som virker for hovedveier.
- Egenskapen `worldgen_map_roads`. Core 0.79.0. Ingen brudd, ingen ny protokoll, regionkartet uendret. Test: `native/bench/road_map_test.cpp`.

## 1.190 (2026-12-22, punkt 512 landsbyflater, steg 2)
- **Site-krok**: `on_generate({ stage = "site", structure = "mod:landsby" }, function(s) ... end)` kjøres én gang per landsbyflate når verdenskartet lages ([[docs/Landsbyflater|Landsbyflater]]). `s` har flata (midte, radius, terrasser, tomtene `s.plots`) og `s.house`, `s.area`, `s.road`, `s.knot`, `s.land`, `s.ground`, `s.random`. Husene og gatene erstatter barna og stiene; ubrukte tomter jevnes aldri ut.
- `placement.site.shape`: nye former `"terrain"` (kanten følger terrenget) og `"plots"` (bare det kroken bruker jevnes; standard med krok). Nytt felt `plot` (tomtestørrelse).
- Core fjerner trær og planter på flater, tomter og gater. `g.surface(x, z).site` forteller om kolonnen er en slik plass.
- Egenskapen `worldgen_site_hooks`. Ingen brudd, ingen ny protokoll. Test: `native/bench/site_test.cpp`.

## 1.189 (2026-12-22, punkt 512 landsbyflater)
- **`placement.site`** på en struktur ([[docs/Landsbyflater|Landsbyflater]]): i `base:regions`-verdener får landsbyen en flate med terrasser som verdenskartet finner etter vannet. Felt: `size` (S/M/L eller radius), `shape`, `terraces`, `step`, `max_cut`, `max_fill`, `land`, `above_water`, `water_distance`, `blend`, `min_distance`, `tries` og `options` (verdensvalg som styrer `chance`, `spacing` og `min_distance`).
- Stempler: ny lenke `site` med `radius` og `structure`; slike flater legges før flatene i villmarka.
- Egenskapen `worldgen_sites`. Regionkart versjon 8. Core 0.78.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/site_test.cpp`.

## 1.188 (2026-12-22, punkt 507 stempler)
- **`register_stamp(definition)`** og `stamps` i `worldgen.json` ([[docs/Stempler|Stempler]]): et ferdig stykke land (en rå fil med én byte per punkt, 8–1024 punkter per side, 1–16 blokker per punkt, høyst 4096 blokker på tvers) som verdenskartet i `base:regions`-verdener får FØR vannet regnes. Felt: `id`, `file` (i `worldgen.json`) eller `data`, `width`, `height`, `res`, `lo`, `hi`, `rotation` (0, 45, 90 eller `"free"`), `weight`, `spacing`, `blend`, `land_min`, `land_max`, `blocks` (`rivers`, `villages`, `roads`: hva stempelet sperrer av flaten sin) og `links` (`water_in`, `water_out`, `road`, `bridge`, `building`).
- Grov del (16 blokker per punkt) går inn i verdenskartet; finere del legges til per kolonne og dempes til null nær vann. Elver sperres der `blocks` har `rivers`; landsbyer og veier holdes unna med `villages` og `roads`.
- Nye `.bin`-filer under `stamps/` tas med i addon-pakken. Ny kommando `/find stamp <navn>`.
- Core 0.75.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/stamp_test.cpp`.

## 1.187 (2026-12-21, punkt 499 flateledninger)
- **`shape = "wire"` i `register_block`:** tynne ledninger som festes til siden av blokka man klikker på, med flere flater i samme rute, rundt inner- og ytterhjørner, og én flate som knuses om gangen. Addonen registrerer én blokk med `wire = { width, height }` og valgfritt én `model` (et rett stykke); kjernen lager de 63 variantene og klipper og dreier modellen. Virker med `register_grid_node` og `register_signal_node`. Se [[docs/Flateledninger|Flateledninger]]. Egenskapen `face_wires`.
- `grid.set_ports` avviser en flateledning.
- Core 0.74.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/face_wire_test.cpp`, `game/tools/test_face_wires.gd`; api_test `wires.lua` (`/api_test_wires`).

## 1.186 (2026-12-20, punkt 429 felles styring fra tastene til den som sitter)
- **`tnx.seats.input(rider)`:** tastene rytteren holder nå, `{ forward, strafe, jump, sneak, sprint, yaw, dir = { x, z } }` (eller `nil` før spilleren har sendt noe). `dir` er verdensretningen tastene ber om (fram = dit spilleren ser, til siden relativt til blikket, lengde 0 til 1). Les den hvert tikk i stedet for å vente på `seat_input`, som bare kommer når en tast endres. De samme inndataene styrer et ridedyr, et tog, en båt eller et annet kjøretøy.
- **`seats.sit(rider, mob, { drive = true })`:** motoren styrer dyret selv hvert tikk etter tastene og blikket (fram, til siden, `sprint` = løp), uten Lua. Bare for dyr; en blokk eller en entitet styres av addonen med `seats.input`.
- **`seat_input`** har fått `yaw`, og klienten sender blikkretningen mens spilleren går, så retningen er fersk.
- Core 0.69.0. Ingen brudd, ingen ny protokoll (`seat` i svaret fra klienten har feltet `yaw`). Test: `native/bench/projectile_test.cpp`.

## 1.185 (2026-12-20, punkt 451 kjøretøy fra en struktur, punkt 452 glatt stempel)
- **`subgrids.spawn(structure, x, y, z [, yaw [, tag]])`:** lager et kjøretøy rett fra en registrert struktur (`register_structure`), uten å bygge den i verden først. Malens anker står i `x, y, z`, `yaw` rundes til en kvart omdreining, dreide blokkvarianter og komponentverdier (`states`) følger med. `{ ok, id, blocks }` straks og `subgrid_assembled` i neste tick; `unknown_structure`, `empty`, `too_big`, `not_loaded`, `blocked`, `wrong_frame`. Tillatelse `world.edit`. Se [[docs/Subgrids|Subgrids]]. Egenskapen `subgrids`.
- **Glatt `world.move_region`:** ingen API-endring. Klienten tegner en flytting som en glidende kopi i ca. 0,25 s (nytt `VoxelWorld.slide_region`, `ClientWorld::set_slide_hidden`), så stempel, porter og heiser ikke hopper. Se [[docs/Heis-og-tog|Heis og tog]], «Glatt visning».
- Core 0.64.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/subgrid_spawn_test.cpp`, `game/tools/test_region_slide.gd`.

## 1.184 (2026-12-20, punkt 450 kontaktblokker, punkt 453 entiteter langs en bane)
- **`contact = true` på en blokk:** hendelsene `block_entered` og `block_left` (`ref, kind, type, uid, block, x, y, z, frame`, og `reason = "gone"` når den som sto der er borte) når en spiller, et dyr, en NPC, en entitet, en gjenstand på bakken eller et kjøretøy kommer inn i eller går ut av blokkas celle. Sjekket hvert tikk i C++ på serveren (også dedikert), bare når en kontaktblokk finnes og noen lytter. Til trykkplater, snubletråder og detektorskinner. Se [[docs/Kontaktblokker|Kontaktblokker]]. Egenskapen `block_contact`.
- **`ents.follow(id, path [, options])`:** en entitet glir langs en bane (`paths.create` eller en kurve med `path = true`) med stigning og sving, flyttet av motoren hvert tikk (en vogn, en taubanegondol). `speed`, `accel`, `decel`, `reverse`, `at`, `stop_at` og `push` (en spiller dytter den langs banen). Hendelsene `ent_path_node`, `ent_path_end` og `ent_path_blocked`. `ents.cancel` og `ents.remove` tar den av banen, `ents.get` har `follow`. Se [[docs/Entitetsslag|Entitetsslag]], «Langs en bane». Egenskapen `ent_follow`.
- Core 0.63.0. Ingen brudd, ingen ny protokoll. Test: `native/bench/ent_follow_test.cpp`; api_test `carts.lua` (`/api_test_tripwire`, `/api_test_cart`).

## 1.183 (2026-12-20, punkt 442 hold og slipp, punkt 443 bilde på blokkskjerm)
- **`hold = { max, slow }` på en gjenstand:** bruken begynner når høyreknappen går ned og slutter når den slippes. Nye hendelser `item_use_start` og `item_use_end` (`held_seconds`, `charge` 0..1, `canceled`); spillet viser en lade-indikator og saktner gangen. Gjenstanden gir ikke `item_used`. Se [[docs/Gjenstander-API|Gjenstander-API]], «Hold og slipp». Egenskapen `item_hold`.
- **`screen.image`** i `fx.set` og maskineffekter: et bilde fra addonens `textures/` på blokkskjermen (et maleri). Se [[docs/Effekter-fra-addons|Effekter fra addons]]. Egenskapen `screen_images`.
- Core 0.62.0. Ingen brudd, ingen ny protokoll (C_ITEM_EVENT tar de to nye hendelsene). Tester: `item_hold_test.cpp`, `test_item_hold.gd`; api_test `holdbow.lua`.

## 1.182 (2026-12-20, punkt 434: ny strømmodell, trinn 2: mekanisk kraft)
Se [[docs/Energi-og-nett|Energi og nett]], «Mekanisk kraft». Bryter med addons som brukte `voltage`, `max_current`, `current`, `max_voltage` eller `resistance` på `tnx:shaft` (de heter nå `rpm`, `max_torque`, `torque`, `max_rpm`; motstand finnes ikke på aksel).
- **`tnx:shaft` har turtall og moment:** den sterkeste kilden setter turtallet (`rpm`) i akselnettet, momentet (`max_torque`, `torque`) går gjennom blokkene, effekten er `rpm × 2π/60 × N·m`. Navnene gjelder i `register_grid_node`, `ranges`, `grid.set` og `grid.info` (`rpm`, `torque`, `overspeed`, `network.rpm`, `network.rated_rpm`).
- **Overlast gjør akselen saktere:** nettet går med turtallet ganger andelen forbrukerne får. `tnx:grid_node.rpm` har turtallet nå, med fortegn etter retningen.
- **Omformere med to ressurser** (`a.resource`, `b.resource`): elmotor (strøm til aksel) og generator (aksel til strøm). **Negativ `ratio`** på et gir snur retningen.
- **Kjeder og reimer:** `grid.link` mellom to akselnoder gir `kind = "chain"` og tar `ratio`, `max_torque`, `max_rpm` og `loss`. `ratio = 1` slår akslene sammen; en annen ratio gjør kjeden til en omformer. Nye `reason`: `not_shaft`, `shaft_needs_chain`, `resistance_on_shaft`, `bad_ratio`.
- **Maskiner og rotorer:** en maskin med akseldrift på en akselnode får turtall og moment fra nettet (`machines.configure` trengs ikke); rotorer følger med, og momentet de trenger blir last i akselnettet. En rotor kan følge en vanlig akselblokk.
- Egenskapen `grid_shaft`. Test `native/bench/grid_shaft_test.cpp`, api_test `axles.lua` (`/api_test_axle`).

## 1.181 (2026-12-20, punkt 433: ny strømmodell, trinn 1: elektrisk kjerne)
**Bryter med gamle addons** (Daniel: ingen bakoverkompatibilitet, gamle verdener slettes). Se [[docs/Energi-og-nett|Energi og nett]], «Spenning i nettet», «Verdier per blokk», «Spenningsfall», «Omformere» og «Lagret topologi».
- **Nett etter ressurs:** spenningen deler ikke nett lenger. Den sterkeste kilden (mest W, så `priority`, så lavest plass) setter spenningen i nettet; en kilde med en annen spenning gir ingenting (`status = "conflict"`). Uten egen kilde kommer spenningen over en omformer (ganger `ratio`), en ventil eller et lager. `voltage` på en leder eller forbruker betyr ingenting (motoren advarer).
- **Nye verdier i `register_grid_node`:** `max_current` (A; kilde og leder, kan erstatte `rate`), `current` (A, forbruker), `max_voltage` og `resistance` (ohm; leder, også `grid.link`), `accepts = { min, max }` (forbruker), og `ranges` (verdiene én blokk kan få: liste eller `{ min, max }` per felt).
- **`grid.set(x, y, z, values)`** gir én plassert node egne verdier innenfor `ranges` (`false` = typens igjen), i tilstanden `tnx:grid_values`. Erstatter `voltages`, `grid.set_voltage` og `tnx:grid_voltage`.
- **Spenningsfall:** `resistance` gir tap I²R og fall I·R på veien fra kilden (med forrige stegs strøm); `grid.info` gir `voltage` ved blokka, `drop`, `values`, `ranges`, `status`, `overvoltage`, `current`, og `network.voltage`, `governor`, `conflicts`.
- **Omformere:** `register_grid_node({ role = "converter", ratio, efficiency, rate, a, b, block | multiblock, ... })` erstatter `register_transformer`; `grid.converter` og `grid.converters` erstatter `grid.transformer(s)`; `reason = "voltage_conflict"` når begge sider har egne kilder som `ratio` ikke passer.
- **Hendelser:** `grid_voltage_conflict`, `grid_voltage_mismatch`, `grid_overvoltage` og `_ended`-variantene.
- **Lagret topologi:** nett (og signalnett) finnes bare igjen når nodene endres; et kutt gjelder straks, nye blokker venter `addons.sim.grid_rebuild` / `signal_rebuild` sekunder uten nye (spillet 1 s / 0,3 s, høyst 5 s). 2400 kantkabler: 7,5 → ca. 1,5 ms per nettsteg.
- Egenskapene `grid_values`, `grid_converters` og `grid_voltage_events`; `grid_transformers` og `grid_voltages` er borte. Core 0.60.0. Ingen ny protokoll. Tester: `native/bench/grid_values_test.cpp`, `grid_power_test.cpp`, `grid_topo_test.cpp`.

## 1.180 (2026-12-19, punkt 347: spillerens egen modus til Lua)
- **`mode`** (`"creative"` eller `"survival"`) i `players.list()` og `entities.get("player:<id>")`: spillerens egen spillmodus, også den kommandoen `gamemode` ga hen, ikke bare verdensregelen `mode`. En addon (som luker i Nordic Smithing) kan nå sjekke `mode` på spilleren i stedet for `rules.get("mode")`. Serveren eier modusen (`net/server_commands.gd`), og den følger med øyeblikksbildet til modene (`mod_bridge.snapshot`), så den er riktig også på dedikert server. Mangler feltet (ingen server ennå), bruk verdensregelen.
- Core 0.58.0. Ingen brudd, ingen ny protokoll.

## 1.179 (2026-12-19, punkt 392–396: gjenstander og væske vises i bånd, rør og tanker)
- **`item` i tilstanden `tnx:grid_node`** (tekst): gjenstanden eller væsken (id-en, uten data) som sist gikk gjennom blokka i en typet ressurs: en leder, et bånd eller en ventil viser det det mest gikk gjennom nettet i siste steg (tom når ingenting gikk), et lager viser det det har mest av, en kilde det den lager. Lages av motoren ved siden av `flow` og `level`, lagres med blokka, og alle klienter får den (også i flerspiller). Brukes til å tegne det som går gjennom.
- **`arms_in` og `arms_out`** (hele tall 0–63): for en leder med `pipe_view` flatene innholdet kommer inn fra og går ut av i siste steg (bit per flate: east, west, up, down, south, north). Motoren regner det ut fra hvem som ga og hvem som tok (korteste vei fra leverandørene mot mottakerne); blindveier og rør som står har 0.
- **`pipe_view`** i `register_grid_node` på en vanlig leder av en typet ressurs (et glassrør): `true` eller `{ speed = 1.5, radius = 0.2, cargo_size = 0.2, cargo_count = 2 }`. Klienten tegner gjenstandene (ikonet eller kuben) som beveger seg langs armene, eller væsken (tekstur og farge fra væsketypen) som en kjerne med striper som renner samme vei. Bare tegning, regnet på skjermkortet.
- **`belt_view.cargo = "item"`**: den ekte gjenstanden går langs båndet i stedet for fargede kasser, med tetthet etter `flow` mot `rate` (opptil `cargo_count`). Bånd som går opp eller ned (`out` er opp- eller nedflaten og `in` en vannrett flate, `grid.set_ports` eller `ports`) tegnes som en rampe på 45° som stiger en blokk.
- Katalogen (`ModHost.get_grid_catalog()`) har `fluids = { id = { color, gas } }` og `pipe_view` per node. Tanker med `fill_view` bruker teksturen og fargen til væsken de holder mest av (kildeblokka i verden for typen); `color` i `fill_view` er reserven.
- Egenskapene `grid_item_state`, `belt_cargo_item` og `pipe_view`. Core 0.57.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/belt_test.cpp`, `game/tools/test_belt_view.gd`, `game/tools/test_pipe_view.gd`, `game/tools/test_tank_fill.gd`. Docs: [[docs/Transport-i-nettet|Transport i nettet]], [[docs/Tankvisning|Tankvisning]].

## 1.178 (2026-12-19, punkt 385: elver i generatoren)
- **`fluid_currents: true`** i `register_block` og blokkdata (og `register_fluid`), bare på en væskekilde (form `fluid`, full nivå, ikke fallende): lager i tillegg 8 × 15 **elveblokker** `<id>_current_<retning>_<nivå>` (retning `e`, `se`, `s`, `sw`, `w`, `nw`, `n`, `ne`; nivå 1–15). En elveblokk har blokkfeltet `fluid_current` (0–7, 0 = øst/+x og så hver 45° mot sør/+z), hører til familien, renner alltid sin vei (`flow_at` gir 0,6 full strøm, vannet tegnes med strømstriper den veien) og endres aldri av væskesteget: den sprer nivået sitt til luft ved siden av og holder oppe væske som ligger på den, som en kilde. De står ikke i noen liste og kan ikke plasseres for hånd (`inventory: "none"`, `placeable: false`). `fluid_current` kan også settes for hånd på en væskeblokk.
- Basens vann har `fluid_currents`, og generatoren (versjon 13) legger elver og bekker av dem: vannflata faller i trinn på 1/15 blokk i stedet for hele blokker, og vannet renner nedstrøms. Egenskapen `fluid_currents`. Core 0.51.0. Ingen ny protokoll. Tester: `native/bench/river_gen_test.cpp`. Docs: [[docs/Elver|Elver]].

## 1.177 (2026-12-19, punkt 383: 15 væskenivåer og uendelige kilder)
- **15 nivåer:** en væske har nå kilde og fall på nivå 15 og rennende nivå 1 til 14 (før 8 og 1 til 7), så vannflatene blir nesten glatte. `register_fluid` lager 16 blokker (`id`, `id_fall`, `id_flow_1` til `id_flow_14`). `fluid_level` i blokkdata går fra 1 til 15 (uten feltet: 15). `fluid_drop` og `drop` i `fluids`/`dimensions.set_fluids` går fra 1 til 14; vann (1) når 14 blokker ut, basens lava har `fluid_drop` 4 og når fortsatt 3. `fluids.at` gir `level` 1–15. **Brudd for addons som skriver væskeblokker for hånd med `fluid_level` 8 som kilde:** de må bruke 15 og ha nivå 1–14, ellers mangler familien nivåer og står stille. Med `register_fluid` skjer det av seg selv. Gamle verdener er ikke kartlagt (id-ene for nivå 8–14 er nye).
- **Uendelige kilder:** verdensregelen `infinite_fluids` (true/false, standard false, valg i «Opprett verden» og i spillet, også per verden med `rules.set`): rennende væske med to kilder inntil seg sideveis og fast grunn eller en kilde under blir kilde. Gjelder bare væsker der kilden har det nye blokkfeltet `fluid_infinite: true` (`register_fluid` tar det også); vann i basen har det, lava ikke.
- Egenskapene `fluid_levels_15` og `infinite_fluids`. Core 0.49.0. Ingen ny protokoll. Tester: `native/bench/fluid_test.cpp`, `native/bench/world_rules_test.cpp`, måling `native/bench/fluid_perf_test.cpp`. Docs: [[docs/Regler-per-verden|Regler per verden]] («Uendelige kilder»).

## 1.176 (2026-12-18, punkt 376: trefasede luftlinjer; GPTs oppdrag for Nordic Power)
- **`curve_tool.group = { "a", "b", "c" }`** i `register_item` (2 til 6 festepunktnavn, krever `sag`, ikke sammen med `path`): verktøyet legger én leder per navn fra masta spilleren klikket først til masta hen klikker så, med to klikk. Leder `a` går fra festepunktet `a` på den første masta til `a` på den andre, så faserekkefølgen holdes selv om mastene står i vinkel (punktene følger blokkas dreining). Hver leder er sin egen kurve med eget sig mellom de nøyaktige punktene. Prisen er for alle lederne (`per_block` ganger summen av lengdene), `max_length` gjelder per leder. Forhåndsvisningen viser alle tre.
- **Ett spenn:** lederne deler `bundle` (id-en til den første) og `phase` (punktnavnet); `curves.get` gir begge. Å fjerne én (`curves.remove`, en mast som rives) fjerner alle, lagres og lastes sammen i `curves.json`, og de henger i de samme blokkene, så ett `grid.link` på den første lederen (id-en i `curve_placed`) er hele spennet.
- `before_curve_place` og `curve_placed` får `group = true`, `id` (den første lederen), `length` (summen) og `phases = { { name, id, from, to, length } }`; `from_block`, `to_block` og `attach` er de to mastene. `curve_broken` kommer én gang per spenn med id-en til den første lederen. Ny melding `curve_tool.no_points` når en mast mangler et av punktene. Egenskapen `curve_groups`.
- Core 0.46.0. Ingen brudd, ingen ny protokoll (hver leder sendes som vanlig `curve_set`). Tester: `native/bench/curve_tool_test.cpp`, `game/tools/test_curve_tool.gd`. Docs: [[docs/Kurver|Kurver]] («Trefaset linje»).

## 1.175 (2026-12-18, punkt 373: årstidsfarger og biomfarger)
- **`season`** i `register_block` og blokkdata: fargeprofilen blokka følger i årstidene. `"deciduous"` (løvtrær: høstfarger, løvfall, løv på bakken), `"evergreen"`, `"grass"`, `"crop"`, en egen profil (`"mod:krystall"`) eller `{ profile, faces }` for bare noen flater (`faces` = `top`, `bottom`, `east`, `west`, `north`, `south`). Uten feltet skjer ingenting (blokker med grønn `tint` følger den gamle regelen)
- **`register_season_profile({ id, spring, summer, autumn, winter })`**: egen fargeprofil. Hver årstid er `{ color, alt, amount }` (hex, alternativfarge for en del av blokkene, hvor mye av fargen som erstatter blokkens egen). Fargene blandes jevnt og følger antall dager per årstid. Høyst 11 egne profiler. Løvfall og løv på bakken gjelder bare `deciduous`
- **`register_biome_color({ id, color })`**: en faktor på fargen til gress og løv med fargeprofil i et biom (også ett fra basen). Glatt overgang mellom biomene
- Innstillingene «Årstidsfarger» (av, enkel, full) og «Biomfarger» styrer visningen hos spilleren. Ingenting lagres: fargene regnes fra blokkdata, biom og dagteller. Se [[docs/Vær|Vær]] «Årstidsfarger»

## 1.174 (2026-12-18, punkt 374: selvlysende blokker)
- **`emissive`** (0 til 3) i `register_block` og blokkdata: flatene ser selvlysende ut (vinduer om natta, lykter, krystaller). 0 = vanlig, 1 til 3 = en tredjedel, to tredjedeler eller helt uavhengig av lysnivået (også AO), med glød i mørket. Påvirker bare utseendet, ikke hvor mye lys blokka gir fra seg (det er `light`). Samme sted: innstillingen «Lys fra addons» (8/16/32 flakkende lys samtidig, før 8) og delene i `fx.set` med `texture` lyses nå av blokklyset der de står. Core 0.41.0. Test: `native/bench/emissive_test.cpp`, `game/tools/test_addon_fx.gd`. Docs: [[docs/Lys-og-himmel|Lys og himmel]].

## 1.173 (2026-12-18, punkt 375: nodetyper som deles mellom blokkvarianter; GPTs oppdrag for Nordic Power)
- **Nodetyper:** `register_grid_node_type({ id, .. })` (feltene til `register_grid_node`, med `id` i stedet for `block`) og `bind_grid_node({ block, node_type, ports, rotates })`. Mange blokkvarianter (rett kabel, sving, veggkabel) deler én type og én plass av de 1024 nodetypene; bindingene har sin egen grense (16 384). Portene: typens, så bindingens (dreid med blokka), så `grid.set_ports` (verdensflater; `nil` gir bindingens igjen). `grid.node_types([mod])` gir tellingene og typene. `register_grid_node` er som før (en type og en binding på én gang). Egenskapen `grid_node_types`.
- **Bytte variant:** `grid.set_variant(x, y, z, block [, player])` bytter en plassert node til en annen blokk med samme nodetype og beholder tilstanden (innhold, filtre, reservasjoner, overføringer, egne porter, spenning, luftspenn). Serveren gjør det i neste tick bare hvis blokka fortsatt er den samme; `block_changed` får `variant = true`. Krever `world.edit`, eier av blokka eller typen, og med `player` områdevern. Vanlig `world.set_block` river og setter opp som før. Egenskapen `grid_variant_swap`.
- `grid.info` gir `node_type` (den kanoniske typen; en blokk fra `register_grid_node` er sin egen) og `node_ports` (fasongens porter, dreid, før `grid.set_ports`). Spillets katalog har `node_type` per nodeblokk.
- Core 0.39.0. Ingen brudd, ingen ny protokoll (byttet er en blokkendring som før, og tilstanden sendes på nytt etter den). Tester: `native/bench/grid_types_test.cpp`, `native/bench/component_state_test.cpp`. Måling: `native/bench/grid_types_bench.cpp`. Docs: [[docs/Energi-og-nett|Energi og nett]] («Nodetyper og blokkvarianter», «Bytte variant», «Flytte en addon til nodetyper»). Eksempel: `tests/fixtures/examples/delte_noder`.

## 1.172 (2026-12-18, punkt 360–362: transformatorer, spenning som kan byttes, festepunkter; GPTs oppdrag for Nordic Power)
- **Transformatorer (360):** `register_transformer({ id, resource, rate, efficiency, reversible, priority, a, b, block | multiblock, rotates })` kobler to tallnett med ulik spenning, som én blokk med en flate per side eller som en formet multiblokk med terminalblokker. Retning etter tilbud og last, aldri mer ut enn inn ganger `efficiency`, ringer brytes. `grid.transformer(x, y, z)` og `grid.transformers([filter])` gir effekt, strøm og spenning på begge sider og `reason` når den står. Egenskapen `grid_transformers`.
- **Spenning som kan byttes (361):** `voltages` på kilder, forbrukere og lagre, og `grid.set_voltage(x, y, z, voltage)` (tilstanden `tnx:grid_voltage`, krever `world.edit`). `grid.info` gir `voltages` og `own_voltage`. Egenskapen `grid_voltages`.
- **Festepunkter (362):** `register_attach_points({ block | multiblock, points })` og `curves.attach_points(x, y, z)`. Kurveverktøyet setter endene på punktene i forhåndsvisningen og på serveren; hendelsene får `point`, `from_point` og `to_point`. Egenskapen `attach_points`.
- Core 0.37.0. Ingen brudd, ingen ny protokoll. Gamle nett og verdener er uendret (uten transformatorer og `voltages` regnes alt som før). Tester: `native/bench/grid_power_test.cpp`, `native/bench/attach_points_test.cpp`, `game/tools/test_curve_tool.gd`. Docs: [[docs/Energi-og-nett|Energi og nett]] («Transformatorer», «Spenning som kan byttes», «Hva Nordic Power bruker»), [[docs/Kurver|Kurver]] («Festepunkter»). Eksempel: `tests/fixtures/examples/kraftlinje`.

## 1.171 (2026-12-18, punkt 357–359: luftspenn-kant, festeblokker i kurvehendelsene, strøm per kant; GPTs oppdrag for Nordic Power)
- **Luftspenn-kant (357):** `grid.link(id, spec)`, `grid.unlink(id)` og `grid.links([filter])`: en kant mellom to nettnoder knyttet til en plassert kurve. Serveren validerer kurve, eier, festeblokker, ressurs, spenning, verden og områdevern; stabil id, samme kall igjen endrer ingenting; kanten fjernes når kurven eller en node går (`grid_link_removed`), venter mens en ende ikke er lastet (et anker holder området lastet), og lagres med verden. Egenskapen `grid_links`.
- **Festeblokker (358):** `before_curve_place` og `curve_placed` får `from_block`, `to_block` og `attach` (`{ x, y, z, frame, block, grid = { resource, role, voltage, typed } }`), så en addon kan avvise et spenn mellom nett med ulik spenning. Egenskapen `curve_event_blocks`.
- **Strøm per kant (359):** `max_current` (A), `max_rate`, `loss` og `resistance` på spennet, `segment_limit` på kabler; et nett med kanter regnes som et tre, og en gren over grensen skrus ned mens de andre går videre. `grid.info` gir `current`, `flow_from`, `flow_to` og `links`; hendelsene `grid_edge_overloaded` og `grid_edge_overload_ended` gir målt og nominell verdi og sted. Wattbaserte nett uten spenn og uten `segment_limit` er uendret. Egenskapen `grid_edge_limits`.
- Core 0.36.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/grid_links_test.cpp`, `native/bench/curve_tool_test.cpp`. Docs: [[docs/Energi-og-nett|Energi og nett]], «Luftspenn og grenser per kant».

## 1.170 (2026-12-18, punkt 356: bånd som flytter ting, porter per blokk, noder som trenger strøm, Nordic Logistics økt B)
- **Bånd som flytter det som står oppå (L5):** blokkfeltet `conveyor = { speed, dir }` (0-8 blokker per sekund, retning i dreining 0, snur med blokka). Spillere, dyr, NPC-er og gjenstander på blokka får båndets fart; dyrene i C++ (`core/body.cpp`), spilleren og gjenstandene med samme regel i GDScript. Serverens bevegelsessjekk regner med farten. Egenskapen `block_conveyor`. Docs: [[docs/Transport-i-nettet|Transport i nettet]], «Bånd som flytter det som står oppå».
- **Porter per blokk (L6):** `grid.set_ports(x, y, z, ports)` gir én plassert nettnode egne porter (tilstanden `tnx:grid_ports`), `nil` gir typens igjen; `grid.info` gir `ports`. Krever `world.edit`. Egenskapen `grid_node_ports`. Docs: [[docs/Energi-og-nett|Energi og nett]], «Porter per blokk».
- **Noder som trenger strøm (L7):** `power = { resource, rate, faces }` i `register_grid_node`: noden tar `rate` fra et nett av en annen tallressurs ved siden av og virker med andelen den får (en pumpe som er ventil i væskenettet og forbruker i strømnettet). `grid.info` gir `power` og `unpowered`. Egenskapen `grid_node_power`. Docs: «Nett som trenger strøm».
- Core 0.35.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/grid_ports_test.cpp`, `native/bench/body_test.cpp`, `game/tools/test_belt_push.gd`, `game/tools/test_mob_native.gd`. Eksempel: `api_test/belts.lua` (`/api_test_belt_pump`, `/api_test_ports`).

## 1.169 (2026-12-18, punkt 355: nett-API for bånd og rør, Nordic Logistics økt A)
- **Bånd (L1):** `role = "conveyor"` (eller `directed = true` på en `conductor`) i `register_grid_node`: en leder med bakside (`in`) og forside (`out`) for typede ressurser. Bånd i rad er én linje uten forsinkelse, kan stå side om side uten å blande seg, slår seg sammen når et bånd peker inn i siden av et annet, og snur med blokka (`rotates`). Ting går bare fra det som står bak til det som står foran linjen, også for maskiner og `transport.send`. `grid.info` gir `role = "conveyor"` og `network.lines`. Egenskapen `grid_conveyors`. Docs: [[docs/Transport-i-nettet|Transport i nettet]], «Bånd og rettede ledere».
- **Tilkobling på seks sider og mot nettnoder (L2):** `connects = { sides = 6 }` gir 64 varianter (også opp og ned), og `to = { "grid" }` kobler til nettnoder med samme ressurs når portene vender mot hverandre. Nettnoden til en tilkoblende blokk gjelder alle variantene. Blokker satt med `world.set_block` får nå riktig variant, og naboene bytter form. Docs: [[docs/Byggeblokker|Byggeblokker]], «Rør».
- **Delte ressurser (L3):** standardressursene `tnx:items`, `tnx:fluid` og `tnx:gas` (typede), og `register_resource{ shared = true }` for en id i et felles navnerom som flere addons kan registrere likt. Egenskapen `shared_resources`. Docs: [[docs/Energi-og-nett|Energi og nett]].
- **Visuell flyt (L4):** `belt_view` på et bånd: klienten tegner en rullende overflate og kasser som går langs båndet mens det fører noe (shader, ingen GDScript per bilde). Bare tegning.
- Core 0.34.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/belt_test.cpp`, `game/tools/test_block_connect.gd`, `game/tools/test_belt_view.gd`.

## 1.168 (2026-12-17, punkt 338 og 339: væsketanker i maskiner, bøtte mot væskekilde)
- **Væsketanker i maskiner (punkt 339):** `tags` i `register_fluid` gjør væsken til medlem av merkelappen i maskinenes `#merkelapp`-buffere. `buffers = { ["#tnx:fuel"] = { capacity = 8, port = "in" } }` er en tank for alt flytende brensel, og en buffer med væskens id er en tank for én væske. Rør og varenett fyller den (også gjennom luker i multiblokker: `hatches` med `buffers = { "#tnx:fuel" }`), en tank med `port = "out"` gir til rør og tanker ved siden av, og oppskrifter tar og gir væske (desimaler). Egenskapen `machine_fluid_tanks`. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]], «Væsketanker».
- **Bøtte mot væskekilde (punkt 338):** høyreklikk med en tom beholder (`container`) mot en kildeblokk gir den fylte utgaven og tar bort kilden; en fylt beholder (`fluid` + `leftover`) helles ut som en kildeblokk. Gjelder alle væsker med blokker, også fra addoner (punkt 327 lager de fylte beholderne). `item_used` kommer med cella til væsken. Egenskapen `bucket_pickup`. Docs: [[docs/Væskebeholdere|Væskebeholdere]].
- Core 0.30.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/machine_tank_test.cpp`, `game/tools/test_server_buckets.gd`.

## 1.167 (2026-12-17, punkt 324–327: flukt og jakt, temming, luker i multiblokker, væskebeholdere)
- **Flukt med mål (punkt 324):** `flee` i `behaviors` får `when` (`hurt`, `health_below`, `saw`, `cold`, `hot`, `alarm`; uten `when` som før: bare `hurt`), `from` og `range` (hva og hvor nær for `saw`, også `"player"`; eieren skremmer ikke sitt eget dyr), `to` (`away`, `cover`, `tree`/`climb`, `door`/`room`, `mother`, `herd`, `home`; `shelter` bytter blokkene), `remember` og `keep_away` (dyret husker det farlige stedet og holder seg unna). **`alarm`** i `herd` eller `flee`: alle av samme slag innen så mange blokker flykter sammen. Egenskapene `mob_flee` og `mob_alarm`.
- **Jakt i flokk (punkt 324):** `hunt` får `pack` (jegere innen så mange blokker angriper samme bytte), `prefer` (`young`, `weak`), `min_pack` (`{ dyr = antall }`, unger unntatt) og `sated` (sekunder uten jakt etter et drap, også for flokken; lagres med dyret). Det som sjekkes ofte for mange dyr, regnes i C++ (`core/mob_mind.h`). Egenskapen `mob_pack_hunt`. Docs: [[docs/Mobs|Mobs]] «Flukt og jakt».
- **Temming (punkt 325):** `tame = { food, chance }` i `life`. Den som mater med temmematen blir eier (`tnx:owner`, `keep`), dyret følger eieren, og eieren bytter mellom «følg meg» og «bli her» med tom hånd (beskjed og merke over dyret). Hendelsen **`mob_tamed`** (`player`, `item`). `life` i `mobs.list`/`mobs.get_life` har `owner` og `stay`. Egenskapen `mob_tame`. Docs: [[docs/Dyreliv|Dyreliv]].
- **Luker i multiblokker (punkt 326):** `hatches = { { block, buffers, mode }, .. }` i `register_multiblock`: trakter, varenett og rør som rører en luke i en formet konstruksjon, går til kontrollerens maskin (bare `buffers`, bare `in`/`out`/`both`). `multiblock.info` gir `hatches`. Egenskapen `multiblock_hatches`. Docs: [[docs/Multiblokker|Multiblokker]].
- **Væskebeholdere (punkt 327):** gjenstander med `container = { amount, mask }` (tom) eller `fluid = { id, amount }` og `leftover` (full). Spillet lager en fylt utgave av hver tom beholder for hver væske som ikke er gass, også væsker fra addoner (`base:bucket_lava`, `base:bucket_mymod_petrol`), med merkelappen `#tnx:fuel` når væsken har `properties.fuel`. Nye funksjoner **`items.fluid`**, **`items.filled`**, **`inventory.fill_held`** og **`inventory.empty_held`**. Egenskapen `fluid_items`. Docs: [[docs/Væskebeholdere|Væskebeholdere]].
- Core 0.28.0. Ingen brudd, ingen ny protokoll. Tester: `native/bench/mob_mind_test.cpp`, `multiblock_hatch_test.cpp`, `fluid_items_test.cpp`, `game/tools/test_mob_fear.gd`, `test_mob_tame.gd`, `test_fluid_items.gd`.

## 1.166 (2026-12-17, punkt 322: knapp for blokkmenyen i addon-vinduer)
- **`block_menu = true` i `ui.open`**: vinduet får en «Blokker»-knapp i toppen som åpner blokkmenyen (kreativpaletten med søk) som eget panel på høyre side av vinduene. I kreativ modus virker den som en spawner: klikk legger en full stabel i spillerens inventar, høyreklikk én. Vinduets `slots` med `inventory = "all"` viser den ved neste oppdatering (to ganger i sekundet), så den kan dras videre til maskinplassene. I overlevelse gir menyen ingenting; plassen er holdt av til oppskrifter (ikke laget ennå). Egenskapen `ui_block_menu`.
- Core 0.27.0. Ingen brudd, ingen ny protokoll (feltet følger vinduet i `S_MOD_UI`). Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `game/tools/test_addon_block_menu.gd`, `native/bench/ui_rich_test.cpp`.
## 1.165 (2026-12-17, punkt 318: dyrelivet for addons)
- **Hendelser fra dyrelivet** (`life`): `mob_fed` (mat, med `player`, `item`, `what` = `love`/`grow`/`wait`), `mob_harvested` (bøtte, saks: `what` = produktet eller `wait`, `count`), `mob_bred` (`partner`, `babies`), `mob_hatched` (`babies`, `item`) og `mob_grown`. Mat til dyr med `life` gir fortsatt ingen `mob_used`, så addonen gjør den som mater til eier i `mob_fed`. Ungene står i `mobs.list` i samme hendelse.
- **`life` i `mobs.list`** og de nye hendelsene: `{ baby, grow, mother, love, cooldown, products, egg }`. **`mobs.get_life(uid)`** gir det samme for ett dyr, og **`mobs.set_life(uid, fields)`** endrer det (`baby`, `grow`, `mother`, `love`, `cooldown`, `products`, `egg`; trenger `mobs.control`), så en addon kan sette i gang paring uten mat.
- **Nye felt i `life`**: `wild` (`true` eller `{ chance_per_minute, seasons }`: voksne dyr blir parringsklare av seg selv i yngletida, og er villige når et annet kommer), `off_young` (atferder som er av for unger, for eksempel `["hunt"]`) og `defend_young` (`true` eller `{ radius, seconds, damage }`: moren angriper den som skader ungen).
- Egenskapen `mob_life_api`. Core 0.26.0. Ingen brudd. Docs: [[docs/Dyreliv|Dyreliv]]. Tester: `native/bench/mob_life_test.cpp`, `game/tools/test_mob_life_api.gd`.

## 1.164 (2026-12-17, punkt 321: tooltip på tegneflaten, E lukker addon-vinduer)
- **`tip` (og `tip_args`) på former i `canvas`**: en tekst (språknøkkel eller tekst, høyst 200 tegn) som vises som tooltip når musa er over formen; den øverste formen med `tip` under musa vinner. `tip_args` er som `args` på `text`. En flate med `tip` tar imot musa også uten `press`. Egenskapen `ui_canvas_tip`.
- **E (inventartasten) lukker addon-vinduet** som Esc, og addonen får `ui_closed`. Har et tekstfelt eller søkefelt i vinduet fokus, får feltet tasten og vinduet lukkes ikke. Egenskapen `ui_close_key`.
- Core 0.25.0. Ingen brudd. Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `native/bench/ui_canvas_test.cpp`, `game/tools/test_addon_canvas.gd`.

## 1.163 (2026-12-17, punkt 319 og 320: åpen topp i rammer, rennende væske ut av menyene)
- **`open_top = true` i `frame`** (`register_multiblock`): en boks av variabel størrelse uten tak. Innsiden går opp til det øverste laget veggene stenger inne; et tak gjør ingenting. Egenskapen `frame_open_top`. Docs: [[docs/Multiblokker|Multiblokker]]. Test: `native/bench/multiblock_frame_test.cpp`.
- Feilretting (punkt 320): rennende og fallende væskeblokker (`_flow_1` til `_flow_7`, `_fall`, også basens vann og lava) står ikke lenger i kreativmenyen eller andre lister; bare kildeblokka. `/give` virker som før.
- Core 0.23.0. Ingen brudd.

## 1.162 (2026-12-16, punkt 313: kapasitet per maskin)
- **`capacity` i `machines.configure`:** `{ [buffer- eller gruppe-id] = antall }` gir denne ene maskinen egne kapasiteter, så et større smelteverk kan ta mer enn et lite av samme blokk. Gjelder innsetting fra API-et, trakter og nett, vinduets maskinplasser og plassen til outputs. Medlemmene i en `#merkelapp`-gruppe følger gruppas tall. `false` for én id (eller `capacity = false`) gir kapasiteten som registrert tilbake. Mindre enn det som ligger der: ingenting går tapt, det blir bare ikke plass til mer. Lagres på blokka (`caps` i `tnx:machine`). `machines.info` viser kapasiteten maskinen har nå.
- Egenskapen `machine_capacity`. Core 0.22.0. Ingen brudd. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Test: `native/bench/machine_capacity_test.cpp`

## 1.161 (2026-12-16, punkt 312: klippet sau med egen hud)
- **`empty_look` på et produkt** i `life.products`: utseendet dyret har mens produktet ikke er klart (sauen er klippet), og som byttes tilbake når det vokser ut. Samme felter som `mobs.set_look` (`tint`, `colors`, `hidden`), pluss to nye som foreløpig bare finnes i `empty_look` (ikke i Lua-funksjonen): **`textures`** (`{ nøkkel: tekstur-ID }`: delene med teksturen `nøkkel` tegnes med den nye; for boksdyr er nøkkelen tekstur-ID-en til delen, for .glb-modeller nummeret på teksturen i den rekkefølgen modellen bruker dem, «1» først) og **`tints`** (`{ nøkkel: farge }`: ganges inn i fargen til de samme delene). Byttet skjer bare når tilstanden endres og synkes til alle spillere (dyret sendes på nytt med det nye utseendet). Unger beholder vanlig utseende. Basens sau bruker `base:sheep_shorn` (plassholder til Daniel leverer teksturen).
- Egenskapen `mob_empty_look`. Core 0.21.0. Ingen brudd. Test: `game/tools/test_mob_life.gd`

## 1.160 (2026-12-16, punkt 310: dyreliv)
- **`life` på dyr** (`mobs.json` / `register_mob`): mat som gir unger (`food`, `love_seconds`, `cooldown`, `litter`, `crowd`), vekst (`grow_seconds`, `baby_scale`, `feed_grow`), produkter som høstes med et verktøy (`products`: melk med bøtte, ull med saks), egg (`lay`), temperatur (`comfort`, `comfort_span`, `comfort_min`) og kulde (`cold`). Høyreklikk med maten eller verktøyet går til serveren også uten `mob_used`-lyttere, og gir ingen `mob_used`.
- **Atferden `herd`** (flokk) før `wander`, og **`size: true`** på en drop (antallet ganges med dyrets størrelse).
- **`hatch`** på en gjenstand (egg på bakken klekkes) og **`leftover`** på mat (det du får tilbake når den er spist).
- `mob_killed` kan ha `cause = "cold"`. Egenskapen `mob_life`. Core 0.20.0. Ingen brudd. Docs: [[docs/Dyreliv|Dyreliv]]. Test: `game/tools/test_mob_life.gd`

## 1.159 (2026-12-16, punkt 304: strukturverktøy runde 2)
- **`requires` i `register_structure` / `structures`:** en liste med addon-id-er. Strukturen hoppes over med en advarsel når en av dem ikke er lastet (`base` teller alltid som lastet). Strukturverktøyet fyller den ut fra blokkene, gjenstandene og komponentene.
- **Id uten addon:** en struktur-id uten `:` får addonens id foran (`hytte` blir `<addon>:hytte`), så verktøyet kan eksportere bare navnet.
- **Strukturverktøyet** har fått eget vindu (tasten K, oppsettet `structure_tool` som data) med markørliste («Slett» per linje og «Slett alle»), og en gjennomsiktig boks og markørene vises i verden. Fanen Struktur i juksmenyen er borte. Nye kommandoer `struct markat` og `struct unmark <nr|all>`.
- Egenskapen `structure_requires`. Core 0.19.0. Ingen brudd. Tester: `native/bench/structure_extras_test.cpp`, `game/tools/test_structure_tool.gd`

## 1.158 (2026-12-16, punkt 305 og 306: eget maskinvindu og hele inventaret i vinduer)
- **`screen = false` i `register_machine`** (punkt 305): addonen har sitt eget vindu for maskinen. Et høyreklikk åpner da ikke spillets blokkskjerm, og klikket brukes opp (ingen blokk settes mot maskinen), så addonen åpner vinduet sitt i `block_used`. Sikteinfoen vises som før. Står i `machines.types()` og nettkatalogen. Egenskapen `machine_screen`.
- **`inventory = "all"` på `slots`** (punkt 306): spillerens hele inventar plass for plass, som i inventarskjermen: hotbaren (1-9) og så sekken, alle gjenstander, også stabler med data (de vises, men kan ikke flyttes ut av inventaret ennå). Uten `size` og `accepts` (størrelsen er inventarets). Inni elementet sorterer spilleren som i inventaret (slå sammen eller bytt, spillets egen flytting); mot andre plasser og maskinbuffere tar og gir det som `inventory = true`. Egenskapen `ui_inventory_all`.
- **Inventarplassene følger spilleren:** vinduer med `inventory = true` eller `"all"` fylles på nytt to ganger i sekundet når spilleren har fått eller mistet noe (før bare når vinduet ble sendt på nytt).
- **Stabelen på pekeren** (klikk og plukk, punkt 249) løftes av plassen den kom fra, som i inventaret: plassen viser det som er igjen.
- **Maskinplasser tar så mye som får plass:** et drag inn i en `slots` bundet til en maskin som har plass til færre enn draget, flytter så mange som får plass (før ble hele draget avvist med «the machine has room for N»). Feilen kommer nå bare når det ikke er plass til én (`the machine has no room for ...`). `ui_move` har antallet som ble flyttet.
- Core 0.18.0. Ingen brudd. Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]], [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Tester: `native/bench/ui_inventory_all_test.cpp`, `game/tools/test_addon_slot_state.gd`

## 1.157 (2026-12-16, punkt 304: strukturverktøy)
- **Strukturverktøyet** i spillet eksporterer et område som en struktur i `worldgen.json`-format: kommandoen `struct` og fanen Struktur i juksmenyen, slått på med verdensregelen `structure_tool` (krever juks). Se [[docs/Strukturverktoy|Strukturverktøy]].
- **Nye felt i `register_structure` / `structures`:** `turn_blocks` (dreide varianter følger strukturens dreining; av som standard), `contents` (fast innhold eller en lootabell for én celle, med plass), `states` (komponentverdier på en celle, for eksempel maskinbuffere) og `markers` (`{ type, at, name, dir }`; den første `entrance` blir inngangen).
- **`structures.find`/`nearest`** gir `markers` på hver del og samlet (`{ type, name, x, y, z, dir, piece }` i verdenskoordinater, dreid med delen).
- **`loot.spot`** gir `"=item*antall@plass,..."` for en kiste med fast innhold; `loot_chest_opened` kommer med `table = ""` for dem.
- `palette` kan ha 92 tegn (var 64).
- Egenskapen `structure_extras`. Core 0.17.0. Ingen brudd: uten de nye feltene lages strukturene bit for bit som før. Tester: `native/bench/structure_extras_test.cpp`, `game/tools/test_structure_tool.gd`

## 1.156 (2026-12-16, punkt 291: varme fra blokker ute)
- **Blokker med `heat` varmer også ute**, ikke bare lufta i et lukket rom. Er blokka aktiv (den tente varianten, en maskin som går, eller `heat` satt med `atmosphere.set_block`), blir det varmere rundt den: `degrees_per_kw` (4) grader ved blokka per kW, avtakende lineært til rekkevidden `reach` (3) ganger kvadratroten av kW, høyst 16 blokker. En ovn på 2 kW gir 8 grader ved blokka og 0 etter 4,2 blokker.
- **Synes i** `climate.at` (nytt felt `heat_delta`, med i `temperature`; `source_delta` er fortsatt bare `climate.add_source`), `climate.temperature` og `atmosphere.at`/`atmosphere.of` ute (`temperature`, og `heat_delta` når den ikke er 0). Rommene bruker ikke varmen ute: en blokk i eller ved et rom med luft varmer rommet og ikke lufta utenfor.
- **Været demper:** hver værtype har `heat_damping` (0 til 1, også i `register_weather`): regn og torden 0,7, snø 0,8, de andre 0. Vinden kommer i tillegg: `wind_damping` (0,95) ganger vindstyrken på stedet (som `wind.at`, så `wind.set` virker også her): full vind lar 5 % være igjen. Under tak (en blokk over, opptil 8) gjelder ikke nedbørsdempingen, og vinden er en tidel. Dempingene ganges.
- **Tall som data:** `heat` i `data/vaer.json` (`degrees_per_kw`, `reach`, `max_radius`, `wind_damping`, `enabled`) og `heat_damping` per værtype; spillet sender dem til kjernen med klimamodellen.
- **Kostnad:** kjernen holder en indeks over blokkene med `heat` i chunkene en spillers utsyn vil ha (en skanning av blokk-id-ene per chunk, på nytt når en blokk i den endres og hvert 30. sekund, høyst 24 chunker per steg), og et spørsmål ser bare på de få blokkene i nærheten. Ingenting skjer før en blokktype har `heat`. Bare chunker i utsynet teller (en holdt chunk langt unna gir ingen varme ute).
- Core 0.16.0. Ingen brudd. Docs: [[docs/Miljo|Miljø]]. Test: `native/bench/heat_outdoor_test.cpp`, `game/tools/test_environment.gd`

## 1.155 (2026-12-16, punkt 9: spillerfigur som .glb)
- **Spilleren tegnes av en .glb** (`player.glb` i basen, `game/mods/base/models/`) med klipp, i stedet for de seks boksene. Armer har to ledd og bein tre (hofte, kne, ankel).
- **Nye deler i `register_animation`** (nøkkelbilder): `arm_r_lower`, `arm_l_lower` (albuer), `leg_r_lower`, `leg_l_lower` (knær), `foot_r`, `foot_l` (ankler), også som `part` i `worn.model(s)`.
- **Klipp fra en .glb i `register_animation`**: `{ id, clip, model?, loop?, length? }`. `clip` er et klipp i spillerfiguren (`Wave`, `Sit`, `Aim` ...) eller, med `model` (`models/<navn>.glb` i addonen med samme noder som player.glb), i addonens egen fil, for eksempel en `Freezing`-stilling. `players.play_animation` spiller den som andre animasjoner; den ligger oppå gange og løp og bøyer seg med figuren.
- Rettelse: animasjonene fra `register_animation` ble aldri lest inn i spillet (`players.play_animation` gjorde ingenting); nå leses de og modellene ved start (`main.gd`).
- Nye lydhendelser `player_jump`, `player_land` og `player_explode` (figuren faller fra hverandre ved død). Egenskapen `player_clips`. Core 0.14.0. Ingen brudd. Docs: [[docs/Modeller-og-animasjoner|Modeller og animasjoner]], [[docs/Spillerfigur|Spillerfigur]]. Tester: `native/bench/anim_test.cpp`, `game/tools/test_model_anims.gd`, `game/tools/test_worn.gd`

## 1.154 (2026-12-15, punkt 275: sult og helbredelse som verdensregler)
- **Reglene `hunger` og `natural_regen`** (tall 0-10, standard 1, 0 = av): faktor på hvor fort sulten synker og på den naturlige helbredelsen. Les dem med `rules.get`, sett dem med `rules.set(navn, verdi [, verden])`; spillet følger dem straks, per verden, også på dedikert server. Gir en overlevelsesaddon mulighet til å slå av vanilla-sulten og ta over med `players.feed`/`players.heal`. Fanen Verden og «Opprett verden» har valgene. Core 0.10.0, ingen protokoll-bump. Docs: [[docs/Survival|Survival]].

## Rettelser uten ny API-versjon (2026-12-15, core 0.10.1: bugs 279-280)
- Kommandoen `rule hunger` / `rule natural_regen` godtar alle tall fra 0 til 10 (ikke bare 0, 0,5, 1, 2, 4) og avviser andre verdier med en feilmelding i stedet for å sette 1 stille.
- Endrer en addon en regel for hele spillet med `rules.set`, får klientene beskjed (S_MODE), så fanen Verden viser den nye verdien.

## Rettelser uten ny API-versjon (2026-12-15, core 0.9.2: bugs 276-278)
- Rotorlasten (`drive.load`, `drive.power`) teller også når maskinen går på strøm fordi akselen er under `min_rpm`. Det rotoren trekker fra akselen telles ikke i energien til strømdriften.
- `curves.create` bygger linja én gang (ikke to) og løser kjedelinja én gang per spenn, ikke per punkt: 200 kabler på en gang tok ca. 140 ms, nå ca. 10 ms. Klienten bygger også kollisjonen innenfor byggebudsjettet.
- Vær som `base:sandstorm` og `api_test:dust` har navn i språkfilene (`weather.name.<id>`). Jukstasten for neste vær er flyttet fra V (kamera) til N.

## 1.153 (2026-12-15, punkt 269 steg 4: svai i vind og rettelser)
- **`sway = { amount, speed }`** i `register_curve_profile`: kurven svaier med vinden fra klimaet, mest på midten av spennet. Gjøres i vertex-shaderen; kollisjon og bane følger den stille kurven.
- **`ride`** i `register_curve_profile`: høyden over kurvens punkter der banen fra `path = true` ligger. Standard for `keep_up` er toppen av omrisset, så vogner står på skinnetoppen og ikke på skinnefoten. `curves.get` og lagrede kurver bruker profilens verdi.
- Kurveverktøyet fester et spenn i fast blokk i endene (`attach`), så kabelen forsvinner med `curve_broken` når masten rives. Spillet sender blokken det siktet på (`from_block`, `to_block`).
- Klienten bygger høyst ca. 2 ms med kurvemesher per bilde (ikke ett langt bilde når 200 kurver kommer samtidig). `api_test`: navn på `rail_piece`, `rail_tool`, `cable_tool`.
- Egenskapene `curve_sway` og `curve_ride`. Core 0.9.0, protokoll 40. Ingen brudd for addoner (en profil med `keep_up` og `path` får banen litt høyere, som er rettelsen). Docs: [[docs/Kurver|Kurver]]. Tester: `curve_tool_test.cpp`, `test_curves.gd`.

## 1.152 (2026-12-15, punkt 269 steg 3: kurveverktøyet)
- **`curve_tool = { profile, max_length, sag, path, cost = { item, per_block } }`** i `register_item`: spilleren legger en kurve med to høyreklikk og ser en forhåndsvisning (rød når noe er i veien, den er for lang eller for dyr) mens hen sikter. Endene fester seg til enden av kurver med samme profil og går videre i samme retning.
- Serveren sjekker alt på nytt, tar betalt per blokk (gratis i kreativ) og legger kurven, som eies av verktøyets addon. Hendelsene **`before_curve_place`** (kan si nei) og **`curve_placed`** `{ player, item, mod, id, profile, frame, from, to, length, cost, snapped_from, snapped_to }`.
- Egenskapen `curve_tool`. Core 0.8.0, protokoll 39 (`C_MOD_UI { curve_place }`). Ingen brudd. Docs: [[docs/Kurver|Kurver]]. Tester: `native/bench/curve_tool_test.cpp`, `game/tools/test_curve_tool.gd`. Demo: `/api_test_curve_tools`.

## 1.151 (2026-12-15, punkt 269 steg 2: kollisjon, treff og feste for kurver)
- **`collision`** i `register_curve_profile`: `"none"` (standard), `"hit"` (stråler og prosjektiler) eller `"solid"` (også spillere og dyr, som kan stå oppå). **`hitbox = { u1, v1, u2, v2 }`** gir boksen tvers over kurven (standard: omrisset av profilen).
- **`world.raycast(..., { curves = true })`** treffer kurver: `{ kind = "curve", curve, along, frame, distance, point, normal }`. Uten valget går strålen gjennom som før.
- **Prosjektiler** stopper mot kurver (`curves = false` i `projectiles.spawn` velger bort): `projectile_hit` med `kind = "curve"`, `curve`, `along`.
- **`attach`** i `curves.create` (høyst 16 blokker): blir en av blokkene luft, fjernes kurven og alle addoner får hendelsen **`curve_broken`** `{ id, mod, profile, x, y, z, frame, block }`. `curves.get` gir også `collision` og `attach`.
- Egenskapene `curve_collision` og `curve_attach`. Core 0.7.0. Ingen brudd, ingen ny protokoll. Docs: [[docs/Kurver|Kurver]]. Tester: `native/bench/curve_hit_test.cpp`, `game/tools/test_curves.gd`. Demo: `/api_test_curves` (faste skinner og rør, kabler i mastetoppene).

## 1.150 (2026-12-15, punkt 269 steg 1: kurver som modell)
- **`register_curve_profile`:** tverrsnittet addonen gir: former (`points`, `rect`, `circle`; lukket eller åpen, glatt eller kantet, lokk) og deler som gjentas langs kurven (`box` hver `every` blokk), med utseende (`color`, `alpha`, `texture`, `metallic`, `roughness`, `texture_length`, `two_sided`). `keep_up` holder tverrsnittet loddrett (skinner), ellers dreier det minst mulig (rør, kabler).
- **`curves.create/remove/get/list/at/nearest/profiles`:** en kurve gjennom punkter (glattes som en bane, `smooth`, `loop`) eller et spenn `from`, `to` med `sag` (kjedelinje). `path = true` legger en bane med samme id, så et tog kan følge skinnene. Lagres med verden (`curves.json`) og sendes til alle spillere (`curve_set`, `curve_remove` i S_MOD_UI); klienten lager meshen selv i C++ (`CurveMesher`), delt i biter på 32 blokker.
- Egenskapen `curves`. Ingen brudd, ingen ny protokoll. Ingen kollisjon ennå (steg 2). Docs: [[docs/Kurver|Kurver]]. Tester: `native/bench/curve_test.cpp`, `game/tools/test_curves.gd`. Demo: `/api_test_curves` (`curves.lua`). Ikke sett på PC.

## 1.149 (2026-12-15, punkt 264: last tilbake på maskinen og treghet med det som henger på rotoren)
- **Treghet:** `inertia` i `subgrids.joint` teller også det som er festet til rotoren med `rigid` eller sitter på en rotor videre ut.
- **Last:** rotorer som følger en aksel trekker `shaft_torque` (N·m ved akselen) fra maskinen; `drive.load`, `drive.power` og `drive.energy` i `machines.info` viser det. `subgrids.joint` gir `shaft_torque`. Egenskapen `rotor_load`. Ingen brudd. Docs: [[docs/Rotorer-og-ledd|Rotorer og ledd]]. Test: `native/bench/subgrid_rotor_drive_test.cpp`. Demo: `/api_test_crane_drive` (`joints.lua`). Ikke sett på PC.

## 1.148 (2026-12-14, punkt 258: rotor på drivverket og dreiemoment tilbake til bæreren)
- **`drive = { x, y, z, frame, drive, ratio }`** på rotorer (`subgrids.couple`, `subgrids.set_joint`, `subgrids.spin`): motoren følger `rpm` og `torque` til akselen på en maskin (`tnx:machine_drive`); `ratio` gir utveksling, `drive = false` kobler fra. Maskin av eller annen drift gir stillstand; en chunk som ikke er lastet lar rotoren gå som før.
- **`max_torque`** (N·m) og **treghet:** en rotor øker farten med høyst moment delt på treghetsmomentet (`inertia` i `subgrids.joint`) til det den bærer.
- **Dreiemoment tilbake:** `reaction` (N·m om aksen) i `subgrids.joint`; en bærer som er en fri kropp dreies motsatt vei av en rotor som øker eller bremser farten (en kranarm som svinger dreier bilen).
- `subgrids.joint` gir også `max_torque`, `inertia`, `reaction`, `drive`. Lagres med koblingen. Egenskapene `rotor_drive` og `rotor_reaction`. Ingen brudd. Docs: [[docs/Rotorer-og-ledd|Rotorer og ledd]]. Test: `native/bench/subgrid_rotor_drive_test.cpp`, `subgrid_joint_test.cpp`. Demo: `/api_test_crane_drive` (`joints.lua`). Ikke sett på PC.

## 1.147 (2026-12-14, punkt 256 steg 1: felles skjerm-API, format 2)
- **Skjermoppsett format 2.** Én handlingskatalog for alle skjermer (`actions` i `game/data/screens/schema.json`) med stabile id-er; hver handling sier hvilken kontekst den trenger (`world`, `game`, `inventory` osv.), og hver skjerm sier hvilken kontekst den gir. Knapper som ikke kan gjøres der de står, er grå. Egne skjermer arver konteksten fra skjermen som åpnet dem, så en undermeny fra «Velg verden» kan ha `edit_world`.
- **Lenker:** `screen:<id>` går også til innebygde skjermer (`world_select`, `server_select`, `addons`, `settings` fra menyene, `settings` i spillet). Tilbake og Esc går ett steg tilbake i en stabel, også i skjermer åpnet med `tnx.screens.open` (der kan `screen:` åpne flere av addonens skjermer oppå hverandre). `close` lukker alle.
- **Egne variabler:** `screens/vars.json` (bool, `default`, `keep = "session" | "local"`), handlingene `set:<var>=true|false` og `toggle:<var>`, elementet `checkbox`, og `var:<navn>` i `visible_if`, `enabled_if` og `bind`. Variablene til en addon som åpner skjermer fra Lua er addonens egne. `screens.list()` regner ikke med `vars.json`.
- **Nødbryter:** Ctrl+Shift+F5 slår av menypakken hvor som helst; handlingen `disable_pack` gjør det samme.
- **Brudd for menypakker:** format 1 leses ikke lenger (sjekken sier hva som må skrives om). Nye navn: `singleplayer` → `screen:world_select`, `multiplayer` → `screen:server_select`, `addons` → `screen:addons`, `settings` → `screen:settings`, `resume` → `close`. Spillets egne oppsett og `api_test` er skrevet om. Lua-API-et er uendret, så addons uten `screens/` merker ingenting. Forge Interface (official-addons) må skrives om til format 2.
- Egenskapene `screen_nav` og `screen_vars`. Ingen ny protokoll. Docs: [[docs/Skjermoppsett|Skjermoppsett]]. Test: `game/tools/test_screen_nav.gd` (også eksempelet «Avansert» i `api_test`). Ikke sett på PC.

## 1.146 (2026-12-14, punkt 257: skjold på server og fyllnivå i tanker)
- **Skjold på dedikert server:** et skjold (`shield` på en gjenstand i utstyret, API 1.126) stopper nå slag fra dyr også i flerspiller. Klienten melder at skjoldet holdes oppe med flagget `F_BLOCK` (32) i `C_STATE`; serveren leser skjoldet fra utstyret i sin kopi av inventaret (så klienten kan ikke finne på et sterkere), regner åpningen fra blikkretningen og stedet dyret står, og stopper andelen `block`. Slitasjen går på skjoldet i kopien og i regnskapet, og klienten sliter på sitt når serveren sender `S_VITALS` `blocked`. Slag bakfra, uten flagg eller uten skjold går gjennom. `before_player_damage` og rustning virker som før, så rekkefølgen er lik som i enspiller. **Protokoll 37.**
- **`fill_view` i `register_grid_node`** (bare for `role = "storage"`): `{ from = {x,y,z}, to = {x,y,z}, color = "#rrggbb", alpha = 0.1-1 }`. Klienten tegner en boks inni blokka som vokser nedenfra med `level / capacity`, så en tankmodell (gjennomsiktig blokk eller `shape = "model"`) viser hvor full den er. `from` og `to` er brøker av blokka (0 til 1) når tanken er full. Bare tegning: lageret, kollisjonen og nettet er som før. Virker i flerspiller (tilstanden `tnx:grid_node` får alle klienter). Står i katalogen (`grid.catalog`). Se [[docs/Tankvisning|Tankvisning]].
- Egenskapen `tank_fill_view`. Ingen brudd. Tester: `game/tools/test_server_shield.gd`, `game/tools/test_tank_fill.gd`, `native/bench/tank_fill_test.cpp`. Demo: `api_test:glass_tank` (`fluids.lua`). Ikke sett på PC. Gjenstår fra 247: bare `bind` i skjermoppsett (punkt 256).

## 1.145 (2026-12-14, punkt 245: rotorer og ledd med grenser)
- **Rotor som ledd:** `subgrids.couple(.., { joint = "rotor", axis, speed | rpm | to, accel, free, spring, damping, rest })`: `b` dreier om en akse gjennom `a`s koblingspunkt (propell, kranarm, tårn). Motoren holder en fart eller dreier til en vinkel; uten motor virker fjær og demping. En blokk i veien stopper rotoren, ikke bæreren.
- **`subgrids.spin(id, { axis, at, .. } | false)`:** et kjøretøy dreier om en egen akse (møllevinger på et tårn av vanlige blokker, hjul, dreieskive); `spin` i `subgrids.get`, lagres med verdenen.
- **Ledd med grenser:** `min`/`max` på rotor og hengsel, `spring`/`damping`/`rest` (stiv drag på hengsel, elastisk tau på en hengende last), `break_force` på alle ledd. Kraften gjennom leddet måles hvert steg (masse ganger akselerasjon, glattet); leddet ryker over grensen.
- **`subgrids.set_joint(id, coupler, { .. })`** og **`subgrids.joint(id, coupler)`**. Hendelsene `subgrid_rotor_arrived`, `subgrid_joint_limit`, `subgrid_rotor_blocked`, og `subgrid_decoupled` med `reason = "broken"` og `force`.
- Kjøretøy som dreier eller beveger seg uten mål (rotor, tauet, kropp) tegnes nå videre mellom meldingene på klienter i flerspiller (flagget `moving` i plasseringen). Ingen ny protokoll.
- Egenskapene `subgrid_rotors` og `joint_limits`. Ingen brudd. Docs: [[docs/Rotorer-og-ledd|Rotorer og ledd]]. Test: `native/bench/subgrid_joint_test.cpp`. Demo: `/api_test_crane2`, `/api_test_windmill`, `/api_test_snap`, `/api_test_joints_off` (`joints.lua`). Ikke sett på PC.

## 1.144 (2026-12-14, punkt 247: småting 3)
- **Trådløst dempet av blokker:** `register_wireless_node` tar `min_signal` (0 til 1); vegger mellom sender og mottaker demper som lyd. `wireless.info` viser verdien.
- **Hendelsen `container_changed`** når en kiste endres (`x, y, z, frame, kind, items`).
- **Dyrs treffsoner på spilleren:** `before_player_damage` får `zone` for angrep fra dyr, og `hitzone_at("player", ..)` brukes også på dedikert server.
- **Regler per verden:** `difficulty`, `mobs_hostile` og `mobs_passive` følges per verden (`rules.set`, `rules` på en dimensjon).
- Egenskapene `wireless_walls`, `container_events`, `player_hitzones`, `world_mob_rules`. Ikke med: skjold på dedikert server, fyllnivå på tankmodellen og `bind` i skjermoppsett (hører til punkt 256). Ikke sett på PC.

## 1.143 (2026-12-14, punkt 246: navigasjon om bord og i vektløst rom)
- **`nav.path(.., { aboard = id })`:** søker i kjøretøyets lokale celler (`from`/`to` uten `frame`, eller `frame = id`), og hvert punkt får `world = { x, y, z, frame }` regnet fra der kjøretøyet står nå; svaret har `aboard`. Ruten gjelder like fullt når kjøretøyet beveger seg: mannskapet går i lokale celler og addonen regner verdensposisjonen med `subgrids.to_world`. `nav.distance` og `nav.reachable` tar samme valg.
- **Bevegelsestypen `float` og valget `grip`:** vektløs ferdsel i luft i alle seks retninger; `grip = true` krever at hver celle berører en fast blokk. Virker i `nav.path`, `npcs.move_to(.., via)`, dyr og entiteters `movement`.
- Egenskapene `nav_aboard` og `nav_float`. Ingen brudd, ingen ny protokoll. Docs: [[docs/Navigasjon|Navigasjon]]. Tester: `native/bench/nav_aboard_test.cpp`, `game/tools/test_nav_query.gd`. Demo: `/api_test_crew <id> <fx> <fy> <fz> <tx> <ty> <tz>` og `/api_test_float <x> <y> <z>` (`nav.lua`). Ikke sett på PC.

## 1.142 (2026-12-14, punkt 243: påkjørsel og dreiemoment fra skjeve treff)
- **Påkjørsel:** et kjøretøy som går fortere enn `min_speed` (standard 2 blokker per sekund) og med boksen sin går inn i et dyr, en NPC, en entitet eller en spiller, gir alle addoner hendelsen **`vehicle_hit`** (`id`, `target`, `kind`, `type`, `speed`, `mass`, `blocks`, `direction`, `at`, `tag`, `mod`, `frame`). Motoren gjør ingen skade: addonen bestemmer (`players.damage`, `mobs.damage`, `entities.knockback`). De som sitter i et sete, de som alt var inni boksen da kjøretøyet kom (passasjerer) og de som står på taket, treffes ikke. Hver kan treffes høyst hvert `cooldown`. sekund.
- **`subgrids.set_hit_entities(id, on [, { min_speed, cooldown }])`:** slår påkjørsel av eller på for ett kjøretøy (standard på) og setter terskelfarten (0 til 100) og ventetiden (0 til 60 sekunder). `subgrids.get` har `hit_entities` og `hit_speed`; innstillingen lagres med kjøretøyet.
- **Dreiemoment:** en kropp som blir truffet utenfor tyngdepunktet av en annen kropp, begynner å snurre om den lodrette aksen (rotasjonsstøt etter armen til treffpunktet og boksens treghetsmoment), og støtet blir svakere når en del av kraften går i svingen. `subgrid_collided` har `spin` og `other_spin` (grader per sekund hver kropp fikk, 0 for et kjøretøy som kjøres eller et treff rett i tyngdepunktet).
- Egenskapene `vehicle_hit_entities` og `contact_torque`. Ingen brudd, ingen ny protokoll (alt skjer på serveren). Docs: [[docs/Kjoretoyfysikk|Kjøretøyfysikk]]. Test: `native/bench/vehicle_hit_test.cpp`. Demo: `/api_test_runover <x> <y> <z>` og `/api_test_skew <x> <y> <z>` (`cargo.lua`). Ikke sett på PC.

## 1.141 (2026-12-13, punkt 248: verdier fra Lua i skjermoppsett, menyskjermene som data)
- **`screens.set(player, name, value)`:** en verdi per spiller (tekst opptil 200 tegn, tall eller true/false; nil fjerner) som skjermoppsett viser med `"bind": "lua:<name>"`, `"visible_if"`/`"enabled_if": "lua:<name>"` og `"value": "lua:<name>"` på en stolpe. Gjelder addonens egne skjermer, og `pause_menu`, `death_screen`, `inventory` og `hud` når addonen er menypakken. Lik verdi sendes ikke på nytt; verdiene glemmes når spilleren går ut av verdenen.
- **Menyskjermene som data:** `settings`, `world_select`, `world_create` og `addons` er nye kjerneskjermer i menypakken (`screens/<id>.json`) med deler, vilkår og handlinger. Nytt felles felt `max_width` på alle elementer. Ingen Lua her (menyene vises uten verden).
- Egenskapen `screen_values`. Ingen brudd, ingen ny protokoll (verdiene går som handlingen `screen_value` i `S_MOD_UI`). Docs: [[docs/Skjermoppsett|Skjermoppsett]]. Tester: `native/bench/screens_test.cpp`, `game/tools/test_screen_values.gd`. Demo: `/api_test_screen_set <navn> [verdi]` (`screens.lua`; mana-stolpe og mynter i HUD-en, VIP i pausemenyen), `screens/settings.json` og `screens/world_select.json` i api_test. Ikke sett på PC.

## 1.140 (2026-12-13, punkt 238: modify_block for blokker med varianter)
- **`modify_block` gjelder alle variantene:** trapper og halvblokker, dører og luker, senger, stiger, tilkoblende blokker, dreide blokker og modeller endres på en gang. Før ble de hoppet over med en advarsel (trapper og halvblokker fulgte ikke med). Hver variant beholder nummeret sitt og plassen i blokkmenyen.
- Id-en til en mal med `material_variants` endrer alle blokkene malen ble til. Id-en til en variant (f.eks. en halvblokk) gir en advarsel som sier hvilken blokk som skal endres.
- Egenskapen `modify_block_variants`. Ingen brudd. Docs: [[docs/Endre-innhold|Endre innhold]]. Test: `game/tools/test_content_changes.gd`. Demo: `content.lua` i api_test (stigen lyser på alle veggene, senga knuses med en gang). Ikke sett på PC.

## 1.139 (2026-12-13, punkt 227: kjøretøy mot kjøretøy, bakken, om bord, hengende last, landstrøm)
- **Kollisjon mellom kjøretøy:** én dreid boks per kjøretøy. Et kjøretøy som kjøres, stopper foran et annet (`reason = "vehicle"`, `by`), kropper spretter etter massene, og en kropp blir liggende på taket til et annet. Hendelsen `subgrid_collided`, `subgrids.set_hit_vehicles(id, on)`.
- **Bakken dreier en fri kropp:** en kropp på bakken heller etter bakken under endene (bakke, kant) og sklir ned skråninger; `follow_ground = false` i `subgrids.body` gir det gamle.
- **Om bord:** `subgrids.board(id, carrier [, at])`, `subgrids.leave(id)`, `subgrids.carried(id)`, hendelsene `subgrid_boarded` og `subgrid_left`, `aboard` i `subgrids.get`. Følger bæreren også til en annen verden.
- **Hengende last:** en kropp bare i kjettinger faller, flyter og svinger selv, og holdes når kjettingen er stram (draget går til den som holder).
- **Landstrøm:** `shore = true` i `register_grid_node`; to slike noder i ulike rammer (kjøretøy og verden) som står inntil hverandre, gjør nettene til ett. Hendelsene `grid_shore_connected` og `grid_shore_disconnected`, `shore` i `grid.info`.
- Egenskapene `vehicle_collision`, `ground_tilt`, `subgrid_aboard`, `hanging_load`, `shore_power`. Ingen brudd i API-et, men kjøretøy som kjøres inn i hverandre stopper nå, og kropper heller med bakken. Docs: [[docs/Kjoretoyfysikk|Kjøretøyfysikk]], [[docs/Energi-og-nett|Energi og nett]]. Test: `native/bench/vehicle_contact_test.cpp`. Demo: `/api_test_ferry`, `/api_test_crash`, `/api_test_crane`, `/api_test_slope`, `/api_test_shore` (`cargo.lua`). Ikke sett på PC.

## 1.138 (2026-12-13, punkt 225: modeller og animasjoner)
- **Gjenstander med egen 3D-modell:** `model = { id, texture, scale, offset, rotation, first_person, ground }` i `register_item`. Tegnes i hånda (tredje- og førsteperson), hos andre spillere og på bakken.
- **Utstyr med modell:** `worn.model` eller `worn.models` (høyst 4) med `part`, sitter på en del av figuren og følger den. Bare modell gir ingen bokser.
- **Spilleranimasjoner:** `register_animation` (nøkler med `head`, `body`, `arm_r`, `arm_l`, `leg_r`, `leg_l`, `held`, `lift`), `players.play_animation/stop_animation/animation`, og ti innebygde `base:`-animasjoner (sitte, ligge, sikte, blokkere, holde med to hender, stikke, hogge, vinke, peke, juble). `animations = { hold, use }` på gjenstander. Sete gir `base:sit`.
- **Dyr:** `fly` og `swim` i `model.animations`, `clips` og `upper` (overkroppen: angrep og skade mens beina går), `mobs.play_clip/stop_clip` (tillatelsen `mobs.control`).
- Egenskapene `player_animations`, `item_models`, `worn_models`, `mob_clips`. Protokoll 36 (`@hand`/`@anim` i utstyret, `clip` i `S_MOB_ADD`). Ingen brudd. Docs: [[docs/Modeller-og-animasjoner|Modeller og animasjoner]]. Tester: `native/bench/anim_test.cpp`, `game/tools/test_model_anims.gd`. Demo: `/api_test_sword`, `/api_test_horns`, `/api_test_pose`, `/api_test_eat` (`anims.lua`). Ikke sett på PC.

## 1.137 (2026-12-13, punkt 228: regler per verden, rules.set, væskefysikk per verden, private verdener)
- **Regler per verden:** `rules` i `register_dimension`/`dimensions.create`, `rules.get(name, world)` og `rules.all(world)`. Spillet følger `keep_inventory` per verden.
- **`rules.set(name, value [, world])`** (tillatelsen `dimensions.manage`): endrer en regel mens verdenen kjører. For hele spillet bruker spillet den straks og lagrer den i world.json (også på dedikert server); egne regler og regler per verden lagres i `dimension_state`. `settings_changed` får `by`, og `world`/`frame` for én verden.
- **Væskefysikk per verden:** `fluids = { [fluid_family] = { drop, slow, flow } }` i `register_dimension`, og `dimensions.set_fluids(world, fluids)` mens spillet går (også hovedverdenen). Gjelder rennende vann og lava i verden.
- **Private og offentlige verdener:** `world = id` i stedet for `from`/`to` i `areas.create` gjør hele verdenen til et område. Ny rett `enter`, sjekket i `before_world_change` (`area_denied`). `member` og `guest` har `enter`.
- Egenskapene `world_rules_per_world`, `rules_set`, `world_fluids`, `world_areas`. Ingen brudd. Docs: [[docs/Regler-per-verden|Regler per verden]]. Tester: `native/bench/world_rules_test.cpp`, `game/tools/test_world_rules.gd`. Demo: `/api_test_rule`, `/api_test_still`, `/api_test_private` (`worldrules.lua`), og Mars har egne regler og vann. Ikke sett på PC.

## 1.136 (2026-12-13, punkt 224: oppskrifter med tilstand og sjanse)
- **Sjanse på utganger:** `outputs = { [id] = { amount, chance } }` i `register_machine_recipe` (biprodukter som kommer av og til).
- **`takes`** bruker opp stabler fra plasser (med dataene), **`requires`** krever en tilstand i en plass (`min`/`max`/`equals`, `default`; ellers grunnen `slot_state`), **`gives`** legger nye stabler med data i plasser (`item`, `count`, `chance`, `keep`, `data` med faste eller utregnede verdier fra en plass: kvalitet etter renhet). Bygger på `yield` fra 1.127.
- Trekningene er faste per sted og syklus. `machine_done` får `made` og `gave`. `production.recipes` viser `chance`, `takes`, `requires`, `gives`; `production.plan` regner med forventet mengde. `machines.drain` gir tilbake stabler som er tatt i en syklus som ikke ble ferdig (lagres i `tnx:machine` som `took`).
- Oppskriftlesingen er flyttet fra `machine.cpp` til `machine_parse.cpp`, det nye i `machine_quality.cpp`. Egenskapene `recipe_quality` og `recipe_chance`. Ingen brudd. Håndverksoppskrifter for spilleren har ikke dette ennå. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Test: `native/bench/machine_quality_test.cpp`. Demo: `/api_test_smelt [renhet]` (`quality.lua`). Ikke sett på PC.

## 1.135 (2026-12-13, punkt 223: tekstfelt over flere linjer og tegneflate i vinduer)
- **`text` med `lines`** (2-30): et felt over flere linjer der Enter og Tab beholdes (`\n`, `\t`), `max_length` opptil 20 000 tegn (standard 2000; høyst 40 000 per vindu). **`mono = true`**: like brede tegn, linjenummer og markert linje, til kode (ST). Et felt på én linje er som før.
- **Elementet `canvas`**: en tegneflate (`width` 40-860, `height` 40-600, `background`) med inntil 600 former (`line` med `points` og `arrow`, `rect`, `circle`, `poly`, `text`; `id`, `color`, `fill`, `width`). Med **`press = true`** gir et klikk `ui_action` med `x`, `y`, `shape` (øverste form med id under punktet, funnet av serveren) og `right`; med **`drag = true`** også `from_x`, `from_y`, `from_shape`. Krympes likt når vinduet er smalere.
- Egenskapene `ui_text_lines` og `ui_canvas`. Ingen brudd. Tekstfeltet er flyttet til `ui_text.cpp`. Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. Tester: `native/bench/ui_canvas_test.cpp`, `game/tools/test_addon_canvas.gd`. Demo: `/api_test_editor` (`editor.lua`). Ikke sett på PC.

## 1.134 (2026-12-13, punkt 233: endre det som finnes, lister, prioritet, merkelapper på dyr og væsker, områdehendelser for dyr)
- **`modify_block(id, changes)`** og **`modify_mob(id, changes)`**: endrer blokker og dyr fra basen og andre addons (som `modify_item`). Tas i bruk når alle addons er lastet.
- **`priority`** i mod.json (-100 til 100): når flere addons endrer samme felt, vinner den høyeste (ved lik den som lastes sist). Loggen sier fra om hver konflikt.
- **`blocks.list`**, **`items.list`** og **`mobs.types`** (med `filter = { mod, tag, search, max }`): alt som finnes, med merkelapper. Spillet gir listene når alt er registrert (`ModHost.set_catalog`).
- **Merkelapper på dyr og væsker**: `tags` i `register_mob`/`modify_mob` og `register_fluid`; `world.has_tag` svarer for dem. Kontrakter `kill`, `mine` og `craft` tar `"#merkelapp"`.
- **`area_entered` / `area_left` for dyr, NPC-er og entiteter** (`kind`, `ref`, `uid`, `id`), bare til addons med `api` fra 1.134; spillerhendelsene har også fått `kind` og `ref`.
- `modify_item` og `disable_item` er flyttet til `api_modify.cpp` (uendret). Egenskapene `modify_block`, `modify_mob`, `content_lists`, `mod_priority`, `mob_tags`, `fluid_tags` og `area_mobs`. Ingen brudd. Docs: [[docs/Endre-innhold|Endre innhold]]. Tester: `native/bench/modify_test.cpp`, `game/tools/test_content_changes.gd`. Demo: `content.lua` i `api_test`. Ikke sett på PC.

## 1.133 (2026-12-13, punkt 232: nett-hendelser, trådløst mellom verdener, viskositet og lekkende rør)
- **Hendelser for nettet**: `grid_split` (et nett er delt, med delene i `networks`), `grid_merged` (nett slått sammen), `grid_overloaded` / `grid_overload_ended` (forbrukerne vil ha mer enn den svakeste kabelen bærer; én gang når det starter og slutter). `grid.info` har `network.overloaded`.
- **Trådløst mellom verdener**: `worlds = true` i `register_wireless_node`. To noder med det når hverandre i ulike verdener (uten rekkevidde og forsinkelse). `wireless.info` viser `worlds`.
- **Viskositet og kompressibilitet** på væsketyper (`register_fluid`): `viscosity` (1 = vann) deler rørets `rate`; `compressibility` (0-1) bestemmer hvordan trykket i en tank følger fyllet. `fluids.get` viser begge.
- **Rør som lekker av seg selv**: `leak_rate` og `leak_chance` på en `conductor` i et typet væske- eller gassnett. Lekker over `max_pressure` eller tilfeldig; hendelsen `grid_leak_started`, `grid.info` viser `leaking`, **`grid.repair(x, y, z)`** tetter (trenger `world.edit`).
- Egenskapene `grid_events`, `wireless_worlds`, `fluid_viscosity` og `pipe_leaks`. Ingen brudd: uten de nye feltene er alt som før. Docs: [[docs/Energi-og-nett|Energi og nett]], [[docs/Trådløse-signaler|Trådløse signaler]], [[docs/Væsker-og-gass|Væsker og gass]]. Tester: `native/bench/grid_events_test.cpp`, `native/bench/wireless_test.cpp`. Demo: `leaks.lua` i `api_test`. Ikke sett på PC.

## 1.132 (2026-12-13, punkt 231: lyd gjennom vegger og tonehøyde)
- **Demping gjennom vegger**: lyder med sted (blokk- og dyrelyder, `play_sound` med sted, `fx.play`, `fx.set`) blir svakere og dumpere av blokkene mellom lyden og spilleren. Blokkfeltet **`muffle`** (0-1; uten det bestemmer formen: hel blokk 0,6, glass 0,35, plante 0,05 ...). `"muffle": false` i `sounds.json` eller `{ muffle = false }` slår det av. Dyrs hørsel (`senses.hearing`, `mobs.noise`) dempes likt, og `mob_heard` har `gain`.
- **`sound.muffle(x1, y1, z1, x2, y2, z2)`**: `{ gain, blocks, cutoff, unloaded }`, samme regnestykke fra Lua.
- **Tonehøyde**: `play_sound(id, x, y, z, volume, pitch)` (0,25-4, eller `{ pitch, muffle }`), og `pitch`/`muffle` i `fx.play`/`fx.set`.
- Egenskapene `sound_muffle` og `sound_pitch`. Ingen brudd. Docs: [[docs/Lyd-demping-og-tonehoyde|Lyd gjennom vegger og tonehøyde]]. Tester: `native/bench/sound_muffle_test.cpp`, `game/tools/test_acoustics.gd`. Demo: `sound.lua` i `api_test`. Ikke sett på PC.

## 1.131 (2026-12-13, punkt 230: dekning og flokktaktikk for dyr)
- **`mobs.find_cover(target, threat [, valg])`**: steder der dyret, NPC-en eller entiteten kan stå skjult for en trussel (synslinja blokkert av en blokk), nærmest først, med `distance` og `from_threat`. **`mobs.flank(members, target [, valg])`**: plass rundt et mål til hvert flokkmedlem (omringing eller tang med `arc`, `radius`, `facing`, `spacing`). Begge er rene spørsmål, ingenting settes i gang: addonen styrer med `mobs.steer`/`npcs.move_to` og angriper med `mobs.attack`. Trenger `mobs.control`.
- Egenskapene `mob_cover` og `mob_flank`. Ingen brudd. Docs: [[docs/Dekning-og-flokk|Dekning og flokk]]. Test: `native/bench/mob_tactics_test.cpp`. Demo: `tactics.lua` i `api_test`. Ikke sett på PC.

## 1.130 (2026-12-13, punkt 229: eget utseende, entiteter som bygger, gjenoppliving)
- **`mobs.set_look(target, look)`**: ett dyr, en NPC eller en entitet får eget utseende: `look = { tint = "#rrggbb", colors = { ["3"] = "#rrggbb" }, hidden = { 5 } }` (farge over alt, farge på enkeltbokser, bokser som ikke tegnes). Tom tabell gir det vanlige igjen. Lagres med dyret og med NPC-en/entiteten, sendes til klientene (valgfritt felt `look` i S_MOB_ADD) og står som `look` i `mobs.list`. Trenger `mobs.control`.
- **`ents.place`, `ents.build`, `ents.order`**: som `npcs.place`, `npcs.build` og `npcs.order`, for entiteter. Svar: hendelsene `ent_placed`, `ent_build_started`, `ent_needs_material`, `ent_step_failed`, `ent_build_done`. Bestilling godtar også eier satt med `entities.set_owner`. `ents.place`/`ents.build` trenger `world.edit`.
- **`ents.respawn(id [, x, y, z])`** og **`npcs.respawn(id [, x, y, z])`**: gjenoppliver en død entitet/NPC (samme id, last og tilstand bevart, ny kropp med full helse). Hendelsene `ent_respawned` og `npc_respawned`. Trenger `mobs.control`.
- Egenskapene `mob_look`, `ent_build` og `ent_respawn`. Ingen brudd. Docs: [[docs/Utseende-og-bygging|Utseende og bygging]]. Tester: `native/bench/mob_look_test.cpp`, `game/tools/test_mob_look.gd`. Demo: `appearance.lua` i `api_test`. Ikke sett på PC.

## 1.129 (2026-12-13, punkt 226: dytt, tilbakeslag, stråler mot dyr og treffsoner i slag)
- **`mobs.push(target, { x, y, z })`** og **`entities.push(ref, { x, y, z })`**: legger fart (blokker per sekund) til et dyr, en NPC, en entitet (og med `entities.push` en spiller). **`entities.knockback(ref, from, strength [, up])`**: vannrett bort fra et punkt eller en entitet, som et slag. Trenger `mobs.control` (og `players.move` for spillere).
- **`world.raycast`**: nye valg `entities` (`true` eller en liste av `"player"`, `"mob"`, `"npc"`, `"ent"`) og `skip` (referanser strålen går gjennom). Entitetstreff gir `kind = "entity"`, `entity`, `type`, `zone`, `multiplier`, `distance`, `point`; blokktreff har nå `kind = "block"`.
- **Treffsonene fra `register_hitzones` gjelder spillerens egne slag**: skaden ganges med `multiplier`, og `before_mob_damage` får `zone` når slaget er fra en spiller. Nytt valgfritt felt `p` (treffpunktet) i `C_HIT_MOB`.
- Egenskapene `entity_push`, `raycast_entities` og `melee_zones`. Ingen brudd. Docs: [[docs/Dytt-og-treffsoner|Dytt og treffsoner]]. Test: `native/bench/entity_push_test.cpp`. Demo: `push.lua` i `api_test`. Ikke sett på PC.

## 1.128 (2026-12-13, punkt 209: veinavigasjon for kjøretøy)
- **`subgrids.drive(id, to [, valg])`**: kjøretøyet finner veien selv langs veier og over bakken (A* over cellene der det får plass, veiblokker billigere enn mark, høyst `step` opp og `drop` ned) og kjører dit på akslene. Lange veier kjøres i etapper, treff gir nytt søk. Valg: `speed`, `accel`, `decel`, `reach`, `roads`, `offroad`, `climb`, `step`, `drop`, `width`, `length`, `height`, `axles`, `max_nodes`.
- **`subgrids.plan_drive(id, to [, valg])`**: bare søket (`status`, `length`, `points`, `cells`, `road_cells`, `expanded`).
- Hendelsene `subgrid_drive_arrived`, `subgrid_drive_replanned` og `subgrid_drive_stuck`. `drive` i `subgrids.get`.
- **Ruter**: et kjøretøy uten `path` kjører på veier til stopp med `pos`; `drive` i `routes.create` er valgene. `route_stuck` får grunnen fra kjøringen.
- Et kjøretøy som kjører selv, kolliderer med boksen dreid med seg (sett ovenfra), ikke med firkanten rundt de dreide hjørnene. `paths.create` nekter id-er som begynner med `#` (motorens egne).
- Egenskapene `subgrid_drive` og `route_drive`. Ingen brudd. Docs: [[docs/Veinavigasjon|Veinavigasjon]]. Test: `native/bench/road_drive_test.cpp`. Demo: `roaddrive.lua` i `api_test` (`/api_test_car`, `/api_test_bus`). Ikke sett på PC.

- Rettelse uten ny versjon (bug 221): `act = { attack }` i et målsett tar ikke lenger tilbake et angrep som `mobs.attack` (nytt mål eller `nil`) stoppet; det venter til den ordren er slutt eller minnet nevner en annen ([[docs/Mobs|Mobs]], «Dyr del 2»).

## 1.127 (2026-12-12, punkt 215: utbytte etter slitasje)
- **`yield = { slot, key, full, empty, min }`** på `register_machine_recipe`: utgangsmengdene skaleres etter hvor slitt stabelen i en plass er (`key` er et tall i stabelens data; faktor 1 ved `full`, `min` ved `empty`). Plassen må stå i `needs`. Hele mengder holdes hele.
- Egenskapen `recipe_yield`. Ingen brudd. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Test: `native/bench/machine_yield_test.cpp`. Demo: `yield.lua` i `api_test` (`/api_test_yield`). Ikke sett på PC.

## 1.126 (2026-12-12, punkt 214: skjold som blokkerer)
- **`shield = { block, arc, wear }`** på `register_item`: gjenstanden fungerer som skjold når den bæres. Handlingen `block` (R) holder det oppe, og treff fra dyr innenfor `arc` grader foran spilleren stoppes med andelen `block`; hvert stoppede treff sliter `wear` på skjoldet. Ukjente felt eller verdier utenfor området gir feil ved lasting.
- Spillkode: `Vitals.damage(amount, why, from, at)` (retning), `Vitals.blocking/shield_block/shield_arc/facing`, signalet `blocked`, `Player._update_shield`. Bare enspiller; dedikert server er et dokumentert hull ([[docs/Gjenstander-API|Gjenstander-API]]).
- Egenskapen `shield_items`. Ingen brudd. Test: `native/bench/shield_item_test.cpp` (bare valideringen; selve blokkeringen er GDScript og er ikke kjørt i Godot). Demo: `shield.lua` i `api_test` (`/api_test_shield`). Ikke sett på PC.

## 1.125 (2026-12-12, punkt 213: brenseldrift med temperatur)
- **Drift av typen `fuel`** i `drives` på `register_machine`: `{ id, kind = "fuel", group, fuel = { [buffer] = sekunder per enhet }, min_temp, full_temp, max_temp, ambient, heat_time, cool_time, power }`. Motoren brenner én enhet brensel av gangen mens maskinen vil jobbe, varmer maskinen mot `max_temp` mens noe brenner og kjøler den ellers, og farten følger temperaturen. Årsakene `cold` og `no_fuel` når den står.
- `machines.info(...).drive` har `temperature`, `burning`, `burn_left`, `fuel_speed`; `machines.types()` viser brenseldrifta. Tilstanden lagres i `tnx:machine_drive` (`temperature`, `burn`).
- Egenskapen `fuel_drive`. Ingen brudd. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]]. Test: `native/bench/machine_fuel_test.cpp`. Demo: `fuel.lua` i `api_test` (`/api_test_fuel_forge`). Ikke sett på PC.

## 1.124 (2026-12-12, punkt 212: multiblokk med variabel størrelse)
- **`frame` i `register_multiblock`:** en boks av hvilken som helst størrelse mellom `min` og `max` (innsiden, 1 til 22 per akse), med vegger av oppgitte blokker, valgfritt egne kanter og hjørner (`corners`), valgfritt hva som kan fylle innsiden (`inside`, luft som standard). Kontrolleren står i en flate av skallet. Motoren finner boksen og gir `size`, `volume`, `min` og `max` i `multiblock.info`, `multiblock.check` og hendelsene.
- Ny hendelse `multiblock_resized` når en formet boks får ny størrelse uten å gå i stykker.
- Egenskapen `multiblock_frames`. Ingen brudd (mønster-multiblokker er uendret). Docs: [[docs/Multiblokker|Multiblokker]]. Test: `native/bench/multiblock_frame_test.cpp`. Demo: `frame.lua` i `api_test` (`/api_test_boxframe`). Ikke sett på PC.

## 1.123 (2026-12-12, punkt 211: felles strøm og aksel)
- **Standardressurser:** `tnx:power` (elektrisk effekt, W) og `tnx:shaft` (mekanisk effekt på en felles aksel, W) finnes alltid og kan brukes i `register_grid_node`, `power` og `drives` uten å registreres. Maskiner fra ulike addons deler da strøm og aksel uten å avhenge av hverandre.
- `tnx.grid.resources()` lister alle ressurser (`standard = true` for de to).
- Egenskapen `standard_resources`. Ingen brudd. Docs: [[docs/Energi-og-nett|Energi og nett]]. Test: `native/bench/shared_power_test.cpp`. Demo: `shared.lua` i `api_test` (`/api_test_shared_power`). Ikke sett på PC.

## 1.122 (2026-12-12, punkt 210: delte væsker)
- **Delte væsker:** `register_fluid` med `shared = true` tar en `id` i et felles navnerom (`metal:iron`, `gas:argon`). Den første addonen lager typen og blokkene (`<addon>:metal_iron` osv.), alle andre som registrerer samme `id` bruker den uten feil. `fluids.get(id)` har `shared` og `users`.
- `tnx.fluids.exists(id)`.
- Egenskapen `shared_fluids`. Ingen brudd. Docs: [[docs/Væsker-og-gass|Væsker og gass]]. Test: `native/bench/shared_fluid_test.cpp`. Demo: `shared.lua` i `api_test` (`/api_test_shared_fluid`). Ikke sett på PC.

## 1.121 (2026-12-12, punkt 200 del 1: ruter)
- **Ruter:** `routes.create/remove/get/list/pause/depart/go_to/set_cargo`. En bærer (`subgrid:<id>` på en bane, `mob:<uid>`, `npc:<id>`, `ent:<id>`) går fra stopp til stopp, losser og laster mellom rutens lasterom og en kiste ved stoppet, venter `wait` sekunder og drar etter tidtabellen (`depart = { every, offset }` eller `{ hours }`). `loop`, `capacity`, `speed`, `reach`. Lagres med verdenen (`entities.json`, `routes`).
- Hendelsene `route_arrived`, `route_unloaded`, `route_loaded`, `route_departed`, `route_stuck`, `route_done`.
- **Stopp på en bane:** `subgrids.follow` tar `stop_at` (en node eller en avstand): kjøretøyet bremser og stopper med dreiepunktet der. Ny hendelse `subgrid_path_stop`. `subgrids.get` viser `follow.stop_at`.
- Egenskapene `routes`, `route_timetables`, `subgrid_stop_at`. Tillatelse: `world.edit` (og `mobs.control` for dyr, NPC-er og entiteter som bærer). Ingen brudd. Docs: [[docs/Ruter|Ruter]]. Test: `native/bench/routes_test.cpp`. Demo: `routes.lua` i `api_test`. Ikke sett på PC.

## 1.120 (2026-12-12, punkt 201: småting)
- **Månefaser:** `calendar.get()` gir `moon_phase` (0-7, en runde på 8 dager), `moon` (navnet), `moon_light` og `moon_age`, også i verdener med egen klokke.
- **Lysnivå:** `tnx.world.light(x, y, z)` gir `{ sky, block, level, daylight }`, regnet ut på serveren fra blokkene rundt (`light_probe.h`).
- **Stråling:** `radiation` i `register_dimension` (bakgrunn ute) og i `climate.add_source` (strålekilder); `climate.at` gir `radiation`, `background_radiation`, `source_radiation`, og `climate.radiation(x, y, z)`.
- **Musikk og bakgrunnslyd:** `tnx.sound.music(player, id [, { volume, fade, loop }])`, `tnx.sound.ambient(...)` og `tnx.sound.playing(player)`; spiller 0 = alle (også de som kommer senere). Ny innstilling «Musikk» (`music_volume`).
- **Versjonskrav i depends:** `"zoo>=1.2"`, `"zoo>=1.2,<2"`, `"zoo^1.2"`, `"zoo~1.2"` i `depends` og `optional_depends`; en addon med krav som ikke holder lastes ikke.
- **Innstillinger per spiller:** `settings.get(id, player)`, `settings.all(player)`, `settings.of_player(player)`, `settings_changed` med `scope = "player"`; klienten sender spillerens valg (`C_ADDON_SETTINGS`).
- **Tid per addon:** `tnx.mods.time([addon])` og `tnx.mods.times()` (Lua-tid per addon: siste sekund, toppen, totalt, lengste kall).
- **Lagrede tidtakere og kilder:** `{ save = true }` på `timers.after/every` (fjerde argument) og i `climate.add_source` lagrer dem med verdenen (`entities.json`, `kept`).
- Egenskapene `moon_phases`, `world_light`, `radiation`, `music`, `depends_versions`, `player_settings`, `addon_time`, `kept_timers`. Protokoll 35 (`C_ADDON_SETTINGS`, `sound_channel` i `S_MOD_UI`). Ingen brudd. Docs: [[docs/Smaating-1-120|Småting i API 1.120]]. Tester: `native/bench/extras_test.cpp`, `game/tools/test_addon_extras.gd`. Demo: `extras.lua` i `api_test`. Ikke sett på PC.

## 1.119 (2026-12-12, punkt 199: dyr del 2)
- **Angrip dette målet:** `tnx.mobs.attack(uid, target [, { damage, range, cooldown, chase, give_up }])` for dyr, NPC-er og entiteter mot et dyr, en NPC/entitet eller en spiller; `nil` slutter. Hendelsen `mob_attack_ended` (`target`, `reason`: `dead`, `gone`, `far`, `time`, `stopped`).
- **`act` for dyr:** målsett på vanlige dyr (`mob:<uid>`) utføres av motoren som for NPC-er (`go`, `flee` løper, `wander`, `stay`; ikke `work`), med hendelsene `mob_arrived` og `mob_stuck`. Ny `act = { attack = nøkkel }` angriper entiteten i minnet (også NPC-er og entiteter).
- **Sanser:** `senses = { sight, fov, hearing, see }` i `register_mob`. Hendelsene `mob_saw`, `mob_lost_sight` og `mob_heard` (skritt fra spillere og `tnx.mobs.noise(x, y, z, radius [, kind])`), og `tnx.mobs.senses(uid)`.
- **Utstyr på dyr:** `equipment` i `register_mob` (som for entitetsslag), `tnx.mobs.equip/unequip/equipment`, hendelsene `mob_equipped` og `mob_unequipped`; plassens effekter går på dyret mens utstyret sitter, og utstyret lagres med dyret.
- Egenskapene `mob_attack`, `mob_act`, `mob_senses`, `mob_gear`. `mobs.attack`, `mobs.noise`, `mobs.equip` og `mobs.unequip` trenger `mobs.control`. Ingen brudd, ingen ny protokoll. `mob_sim.gd` er gjort mindre (angrep på spillere og atferder fra addoner er flyttet til `mob_combat.gd` og `mob_orders.gd`). Docs: [[docs/Mobs|Mobs]] «Dyr del 2». Tester: `native/bench/mob_orders_test.cpp`, `game/tools/test_mob_orders.gd`. Demo: `beasts.lua` i `api_test` (`/api_test_hound` ...). Ikke sett på PC.

## 1.118 (2026-12-12, punkt 197: dimensjoner del 3)
- **Flytte mellom verdener:** `tnx.mobs.teleport(uid, { x, y, z, frame })` og `tnx.entities.teleport(ref, pos)` flytter et dyr, en NPC eller en entitet med en gang, også til en annen verden. `tnx.subgrids.teleport(id, { x, y, z, frame, yaw, pitch, roll })` setter et kjøretøy på en ny plass, også i en annen verden (det stopper og koblingene slippes; hendelsen `subgrid_teleported` med `from_frame`). Spillere: hendelsene `before_world_change` (kan stoppes) og `player_changed_world`, også på dedikert server.
- **Egen klokke og kalender:** `clock = { day_length, offset, seasons, season_days }` i `register_dimension`. `tnx.calendar.get(frame)` gir klokka og årstiden i den verdenen (`own_clock = true`), og himmelen i spillet følger den.
- **Egen himmel:** `sky` kan være en tabell `{ zenith, horizon, ground, fog, light_color, light, sun, moon, stars, clouds }` (`dimensions.info` gir den som `sky_look`).
- **Verdensgrense:** `border = { radius, x, z }` i `register_dimension`, og `tnx.dimensions.set_border(id eller ramme, border)` mens spillet går (også hovedverdenen, lagres med verdenen). Spillere går ikke forbi den og kan ikke bygge eller bryte utenfor (serveren sjekker også). `tnx.dimensions.inside_border(pos)`.
- **Verdener som lages mens spillet går:** `tnx.dimensions.create(def)` (gir rammen; hendelsen `dimension_created` når den kan brukes) og `tnx.dimensions.remove(id)` (hendelsen `dimension_removed`; spillere sendes hjem, mappen slettes). `world_type` og `seed` lar mange verdener dele generator og land. Lagres i world.json (`dimension_state`). Tillatelsen `dimensions.manage`.
- **Kister og loot i alle verdener:** `containers.*` virker i alle verdener (ikke i kjøretøy), kistene i spillet hører til en verden, og lootkister fylles også i andre verdener.
- **Retrogen** gjelder alle verdener, ikke bare hovedverdenen.
- Egenskapene `dimension_clock`, `world_border`, `dimension_sky_look`, `created_dimensions`, `dimension_travel`, `dimension_containers`, `dimension_retrogen`. Protokoll 34 (`S_DIMENSIONS`, `dimension_state` i `S_WELCOME`). Ingen brudd. Docs: [[docs/Dimensjoner|Dimensjoner]]. Tester: `native/bench/dimension_more_test.cpp`, `game/tools/test_dimension_worlds.gd`. Eksempel: `worlds.lua` i `api_test`.

## 1.117 (2026-12-12, punkt 195: vinduer og HUD del 2)
- **HUD:** tekst over flere linjer (`\n`, `size` 10-48, `width` der teksten brytes), og tre nye typer i `hud.set`: `icon` (ikonet til en gjenstand eller en tekstur, med tekst ved siden av), `image` (et bilde, `width`/`height`) og `map` (et minikart med `radius` og `markers`; uten `center` følger det spilleren). Tekster kan nå være 400 tegn.
- **Vinduer:** elementet `graph` (1-4 serier med inntil 240 tall som linjer eller stolper, `min`/`max`, `height`), `side = "left"/"right"` på `ui.open` (det nyeste vinduet på hver side vises samtidig, side om side), og **Shift-klikk** i `slots`: hele stabelen går til første plass som tar den i de andre `slots`-elementene (eller dem i `quick`; `quick = false` slår det av). `ui_move` har `quick = true` da.
- **Skjerm på en blokk:** `screen = { text, args, face, color, background, size, width, height, align }` i `fx.set` og maskineffekter: en tekst på én side av blokka (skilt, monitor), som byttes ut med `fx.set` igjen og dreies med maskiner som har `rotates`.
- Egenskapene `hud_rich`, `ui_graph`, `ui_quick_move`, `ui_side_windows` og `fx_screens`. Ingen brudd, ingen ny protokoll (alt går i `S_MOD_UI` som før). Docs: [[docs/HUD-og-innstillinger|HUD og innstillinger]], [[docs/Vinduer-fra-addons|Vinduer fra addons]], [[docs/Effekter-fra-addons|Effekter fra addons]]. Tester: `native/bench/ui_rich_test.cpp`, `game/tools/test_addon_rich.gd`. Demo: `/api_test_hud2`, `/api_test_graph`, `/api_test_bscreen`. Ikke sett på PC.

## 1.116 (2026-12-12, punkt 198: finne genererte strukturer fra Lua)
- **`tnx.structures.find(x, z, radius [, filter])`** og **`tnx.structures.nearest(x, z [, filter])`**: hvor generatoren setter ut landsbyer, hvelv og andre strukturer med `placement`, nærmeste først, med `id`, `mod`, `kind` (`village`, `vault`, `cave`, `underground`, `surface`), anker, `rotation`, `distance` og delene (husene eller rommene). Filter `id`, `mod`, `limit`, `pieces`, og `radius` for `nearest`.
- Svaret er generatorens plan, så det virker også der ingen chunk er laget ennå, og i andre verdener. Et søk ser på høyst 20 000 ruter.
- Egenskapen `structure_find`. Ingen brudd. Docs: [[docs/Strukturer-fra-Lua|Strukturer fra Lua]]. Test: `native/bench/structure_find_test.cpp`. Demo: `/api_test_structures`. Ikke sett på PC.

## 1.115 (2026-12-12, punkt 196: addonkommandoer uten juks)
- **`public = true`** på `register_command`: kommandoen er ikke juks. Alle spillere kan bruke den, også i survival uten juks og på en dedikert server der de ikke er admin. Konsollen åpnes da også uten juks, med bare de offentlige kommandoene og `help`. Serveren sjekker selv.
- Juks (`give`, `time` osv.) og addonkommandoer uten `public` virker som før.
- Egenskapen `public_commands`. Ingen brudd. Docs: «Kommandoer uten juks» i `docs/Juks.md`. Test: `game/tools/test_cheats.gd`. Demo: `/api_test_where`. Ikke sett på PC.

## 1.114 (2026-12-12, punkt 194: maskiner med retning og egne tilstander)
- **`rotates = true`** i `register_machine`: de dreide variantene av blokka (`id_rw`, `id_rn`, `id_re`) er samme maskin, så spilleren setter den ned med forsiden mot seg. Blokka må ha `rotates = true`. Ikke sammen med `multiblock`.
- **Kubeblokker med `rotates`**: spillet lager nå dreide varianter også for vanlige kuber (før bare modeller), med teksturene `front`, `back`, `left` og `right` som følger retningen.
- **`sides`** på buffere og plasser (`front`, `back`, `left`, `right`, `top`, `bottom`): hvilke sider et typet nett eller transport kan nå dem fra. Sidene dreies med maskina.
- Nett- og signalnoden på en dreid maskin dreies med (porter, `in`/`out`, inntak, utløp). `rotates = true` på `register_grid_node` og `register_signal_node` gjør det samme uten maskin.
- **Egne tilstander:** `states = { ... }` (1 til 8) i `register_machine` og **`tnx.machines.set_state(x, y, z, state [, reason])`** (bare addonen som eier maskina). Maskina står i tilstanden til den tømmes; `fx` kan ha egne tilstander som nøkler. Lagres som `custom`/`custom_reason` i `tnx:machine`.
- Effektene til en dreid maskin dreies med blokka. `machines.info` gir `turn`, `facing`, `custom` og `sides` per buffer; `machines.types` gir `rotates` og `states`.
- Egenskapene `machine_facing` og `machine_states`. Ingen brudd. Docs: «Retning og egne tilstander» i `docs/Maskiner-og-produksjon.md`. Test: `native/bench/machine_facing_test.cpp`. Demo: `/api_test_facing`, `/api_test_fault`. Ikke sett på PC.

## 1.113 (2026-12-12, punkt 191: serveren sjekker bevegelsen)
- **Bevegelsessjekken på dedikert server** (anti-juks steg 3): fart (budsjett), fly (overlevelse) og gjennom vegger. Spilleren flyttes tilbake med `S_MOVE` (protokoll 33). `cheat_suspected` kan ha `kind` `speed`, `fly` og `noclip`. Regelen `anticheat_air_grace`.
- **`players.push(player, { x, y, z })`**: dytter spilleren med en fart (blokker per sekund, -100 til 100 per akse), i enspiller og på dedikert server. Sjekken vet om dyttet.
- **`players.exempt(player, kinds, seconds)`**: `speed`, `fly`, `noclip` eller `all` i opptil 600 sekunder (0 avslutter). Gjør bare noe på dedikert server.
- Begge trenger `players.move`. Egenskapen `player_movement`. Ingen brudd. Docs: [[docs/Anti-juks|Anti-juks]]. Test: `tools/test_server_movement.sh` (addonen `tests/fixtures/addons_mp/movetest`). Ikke sett på PC.

## 1.112 (2026-12-12, punkt 191: serveren eier helsa)
- **Helse, sult og pust på dedikert server** (anti-juks steg 4): serveren regner skaden selv, så `before_player_damage` kommer for all skade også der (fall, lava, drukning, sult, slag), med spillerens id. `players.list` og `entities.get("player:N")` har tallene fra serveren, og `players.list` har også `dead` og `spawn`.
- **`before_player_death`** `{ player, cause, x, y, z, frame, keep_inventory, health, attacker_id? }`: før spilleren dør. `{ cancel = true }` redder hen med `health` (standard 1, kan endres med `change`); `{ change = { keep_inventory = true } }` lar hen beholde inventaret. Død i tomrommet kan ikke stoppes.
- **`player_respawned`** `{ player, x, y, z, frame }` og **`players.set_spawn(player, { x, y, z [, frame] })`** (`nil` fjerner stedet; tillatelsen `players.move`). Stedet går foran senga.
- **`player_died`** har nå `x, y, z, frame, keep_inventory`. På dedikert server sendes den av serveren, ikke klienten.
- Regelen **`respawn_delay`** (sekunder, 0 til 300): dødsskjermen venter så lenge.
- Protokoll 32: `S_VITALS` «state» og «hurt», `C_RESPAWN`. Egenskapen `player_life`. Ingen brudd. Docs: [[docs/Anti-juks|Anti-juks]], [[docs/Survival|Survival]]. Test: `tools/test_server_vitals.sh` (addonen `tests/fixtures/addons_mp/lifetest`). Ikke sett på PC.

## 1.111 (2026-12-12, punkt 166 steg 4: koblinger og ledd)
- **Koblingspunkter:** `subgrids.add_coupler(id, name, { x, y, z, kind })`, `subgrids.remove_coupler`, `subgrids.couplers(id)`.
- **`subgrids.couple(a, coupler_a, b, coupler_b, { joint, range, length })`** med leddene `rigid`, `hinge` og `chain` (på en bane følger vognene på samme bane), `subgrids.decouple`, `subgrids.couplers_near` og `subgrids.train`. Den som kjøres, drar gruppen; en kropps `push` flytter også det den drar. Treffer én boks en blokk, stopper hele gruppen (`by` i `subgrid_stopped`/`subgrid_path_blocked`).
- Hendelsene **`subgrid_coupled`**, **`subgrid_decoupled`** og **`subgrid_coupling_stretched`**. Koblingene lagres i `couplings.json`.
- Rettet (punkt 204, ingen API-endring): banekurven dypper ikke under punktene der flat bane går over i stigning, `velocity` er 0 når et kjøretøy på bane er stoppet fra en hendelse, og `yaw` på bane holder seg mellom -180 og 180.
- Egenskapen `subgrid_couple`. Ingen brudd. Docs: «Koblinger og ledd» i `docs/Kjoretoyfysikk.md`. Test: `native/bench/subgrid_couple_test.cpp`. Demo: `/api_test_couple`, `/api_test_trailer`. Ikke sett på PC.
## 1.110 (2026-12-12, punkt 193: hele inventaret fra Lua)
- **Lese hver plass:** `inventory.list(player)` gir `{ size, selected, slots, equipment, weight }`, `inventory.get(player, slot)` én stabel, `inventory.get_state(player, slot [, type])` tilstanden på en stabel. `slot` er et tall fra 1 (1-9 er hotbaren) eller id-en til en utstyrsplass.
- **Endre hver plass** (`players.items`): `inventory.move(player, from, to [, count])` (tom plass, oppå lik stabel, eller bytte når hele stabelen flyttes; utstyr tar bare det som hører hjemme der), `inventory.take_slot`, `inventory.set_slot` (også tømme med `nil`), `inventory.set_slot_data`, `inventory.set_slot_state`, `inventory.select` (plassen i hånden).
- **Bærevekt:** feltet `weight` på gjenstander (standard 1, også i `modify_item`) og `inventory.weight(player)`. Motoren gjør ingenting med vekten selv.
- Virker på dedikert server: serveren endrer sin kopi og regnskapet først og sender `S_INV_OP` av slaget `slot` (protokoll 31). `set_held_data` flytter nå også tingen i regnskapet til den nye stabeltypen (før kunne det gi en unødvendig retting).
- Egenskapene `inventory_slots` og `carry_weight`. Docs: [[docs/Inventar-fra-Lua|Inventar fra Lua]]. Test: `game/tools/test_inventory_slots.gd`, `tools/test_server_inventory.sh`. Ikke sett på PC.

## 1.109 (2026-12-12, punkt 192: høyreklikk på NPC-er og entiteter)
- Hendelsene **`npc_used`** (`player, id, uid, type, item, count, x, y, z, frame, name`) og **`ent_used`** (samme, med `kind` i stedet for `type`): en spiller høyreklikket en NPC eller en entitet av et slag fra `register_entity_kind`. `item` er det spilleren holder (`""` for tom hånd). Når en addon lytter, gjør klikket ikke noe annet (ingen spising eller bygging), som `mob_used`. Gir samtale, NPC-butikk og temming med klikk.
- Et klikk på en NPC eller en entitet gir ikke lenger `mob_used` (det gjorde det i 1.105–1.108). Uten lytter på `npc_used`/`ent_used` gjør klikket det det ellers gjør.
- Virker på dedikert server: klienten sender klikket (`C_USE_MOB`) bare når serveren har lyttere på den rollen (`gates` `npc_use`, `ent_use`), og serveren sender rollen i `S_MOB_ADD` (protokoll 30). Serveren sjekker avstand og verden og bruker sin egen kopi av inventaret.
- Eieren står ikke i hendelsen: bruk `entities.owner("npc:" .. id)` eller `entities.owner("ent:" .. id)`.
- Egenskapene `npc_use` og `ent_use`. Docs: [[docs/NPC-API|NPC API]], [[docs/Entitetsslag|Entitetsslag]]. Test: `game/tools/test_npc_use.gd`. Demo: høyreklikk `api_test_npc` og `api_test_robot` (`talk.lua`). Ikke sett på PC.

## 1.108 (2026-12-12, punkt 188: huler og biomer fra addoner)
- **Strukturer og hvelv ser addon-huler:** `"where": "cave"` og hvelvenes ramper regner med hulene fra `register_cave`. En åpen addon-hule er et sted å stå; en fylt (vann, lava, innsjø under vannflaten) unngås som lava.
- **32 addon-huler per verden** (var 8) og **16 per addon** (var 8).
- **`fill_below = { block, y }`** i `register_cave`: en underjordisk innsjø, blokken opp til høyden y og `fill` over.
- **Pynt som data:** `floor`, `ceiling`, `floor_chance`, `ceiling_chance` og `decor` (høyst 8 `{ block, on = "floor"|"ceiling", chance }`). Legges bare på åpen luft og aldri i chunkens øverste og nederste rad, så ingenting svever.
- **Myk overgang:** en hule med `biomes`/`except_biomes` smalner av over omtrent 8 blokker inn mot biomgrensen i stedet for å stoppe som en vegg. Den går fortsatt aldri inn i et biom den ikke er for.
- **`priority`** på addon-biomer (-100 til 100, standard 0): høyest prioritet vinner der flere addon-biomer gjør krav på samme sted. Med bare 0 er verdenen lik som før.
- Egenskapene `cave_lakes`, `cave_decor`, `cave_structures`, `biome_priority`. Ingen brudd; addon-huler med `biomes` ser litt annerledes ut ved grensene. Docs: [[docs/Huler-fra-addons|Huler fra addons]], [[docs/Hvelv-og-hulestrukturer|Hvelv og hulestrukturer]], Moddutvikling (`priority`). Test: `native/bench/gen_cave_decor_test.cpp`. Ikke sett på PC.
## 1.107 (2026-12-12, punkt 166 steg 3: baner og boggier)
- Nytt område **`paths.*`**: `paths.create(id, points, { loop, smooth })` legger en bane (glattet gjennom punktene, eller rette stykker; løkker; navngitte noder), `paths.get`, `paths.list`, `paths.remove`, `paths.at` (punkt og retning langs banen) og `paths.nearest`. Banene lagres i `paths.json`.
- **`subgrids.follow(id, path, { speed, accel, decel, axles = { front, rear }, reverse, at })`**: kjøretøyet kjører langs banen på to aksler, så det svinger riktig og heller med stigningen. Plassen på banen lagres.
- Hendelsene **`subgrid_path_node`**, **`subgrid_path_end`** og **`subgrid_path_blocked`**. `subgrids.get` har `follow`. `move_to`, `stop` og `set_velocity` tar kjøretøyet av banen.
- Egenskapen `subgrid_paths`. Ingen brudd. Docs: «Baner og boggier» i `docs/Kjoretoyfysikk.md`. Test: `native/bench/subgrid_path_test.cpp`. Demo: `/api_test_rail`. Ikke sett på PC.

## 1.106 (2026-12-12, punkt 187: bestilte deler)
- **`on_demand = true`** på gjenstander (`items.json`, `register_item`, `modify_item`) og blokker (`blocks.json`, `register_block`): en bestillingsvare som bare vises når en annen addon bestiller den.
- **`orders`** i mod.json (høyst 512 id-er) og **`tnx.order(id_or_list)`** ved lasting. Bruk med id i en oppskrift, maskin, maskinoppskrift, multiblokk eller stasjon fra en annen addon bestiller også, og en bestilt del bestiller bestillingsvarene i oppskriftene som lager den, helt ned. `#merkelapper` bestiller ingenting.
- En ubestilt del er borte fra kreativmenyen, kategoriene og Lag/Oppskrifter og kan ikke lages (heller ikke i rutenettet), men finnes i verden, inventar og med `/give` (ikke `disabled`). Med juks på vises alt.
- **`tnx.items.ordered(id)`** og **`tnx.items.orders(id)`**.
- **Tomme merkelapper:** `tags.json` og `add_to_tag` godtar en tom liste (egenskapen `empty_tags`).
- Egenskapene `item_orders` og `empty_tags`. Ingen brudd. Validatoren: `M16` (`orders`) og `I04` (`on_demand`). Docs: `docs/Bestilte-deler.md`. Tester: `native/bench/item_orders_test.cpp`, `game/tools/test_item_orders.gd`. Demo: `/api_test_parts`. Ikke sett på PC.

## 1.105 (2026-12-12, punkt 186: ett dyr fra addoner)
- **`mobs.spawn(id, x, y, z [, { data, scale }])` gir et nummer** (`token`) som kommer igjen i `mob_spawned` sammen med `mod`, så addonen vet hvilket dyr den laget. `mob_spawned` har også `data` og `scale` når dyret har dem (også etter lasting).
- **`mobs.set_scale(uid, scale)`** (0,1 til 4): modell, treffboks, kollisjon og øyehøyde følger med, og den lagres.
- **`mobs.set_data(uid, key, value)`**: verdier på dyret (høyst 32, felles for alle addoner), i `mobs.list` og alle dyrehendelser som `data`, lagres.
- **`mobs.remove(uid)`** (uten drops og uten `mob_killed`) og **`mobs.set_type(uid, id)`** (kalv til ku: beholder uid, plass, data, størrelse og andelen helse). Ny hendelse **`mob_removed`** (`reason`: `mod`, `far`, `rules`, `lost`).
- **`mobs.set_behavior(uid, behavior, on)`**: en atferd av eller på for ett dyr. **`mobs.follow(uid, target [, options])`** og atferden `{ "do": "follow" }`: følge et dyr eller en spiller.
- Ny hendelse **`mob_used`**: en spiller høyreklikket et dyr, med det hen holder. Når en addon lytter, gjør klikket ikke noe annet.
- `mobs.list` har `scale`, `data`, `off` og `follow`. Protokoll 29: `C_USE_MOB`, `scale` i `S_MOB_ADD` (sendes på nytt når et dyr bytter slag eller størrelse), `mob_use` i `gates`.
- Egenskapene `mob_scale`, `mob_data`, `mob_use`, `mob_follow`. Ingen brudd. Docs: «Dyr fra addons» i `docs/Mobs.md`. Tester: `native/bench/mob_api_test.cpp`, `game/tools/test_mob_traits.gd`. Demo: `/api_test_calf`. Ikke sett på PC.

## 1.104 (2026-12-12, punkt 166 steg 2: kjøretøy som kropper med krefter og oppdrift)
- **`subgrids.body(id, { mass, drag, angular_drag, friction, buoyancy, gravity })`**: kjøretøyet flyttes av kreftene på det hver tick: tyngde, oppdrift fra væska (i midten av den våte delen, så det retter seg opp), motstand fra mediet langs egne akser, friksjon mot bakken langs og på tvers (hjul), og dytt fra addonen. Massen er blokkenes `density` lagt sammen når `mass` mangler. `false` slår det av.
- **`subgrids.push(id, { fx, fy, fz, forward, up, right, yaw, pitch, roll })`** (newton og newtonmeter, gjelder én tick) og **`subgrids.set_velocity`**.
- `subgrids.get` har `velocity` for alle kjøretøy og `body = { mass, grounded, wet, lift }` for kropper. `subgrid_stopped` har `body` og `speed` når en kropp treffer en blokk i minst 1 blokk i sekundet.
- Egenskapen `subgrid_body`. Ingen brudd: kjøretøy uten `subgrids.body` er som før. Docs: «Kropp og krefter» i `docs/Kjoretoyfysikk.md`. Test: `native/bench/subgrid_body_test.cpp`. Demo: `/api_test_boat`. Ikke sett på PC.

## Rettelser etter PC-testen av 1.98 (2026-12-12, ingen ny API-versjon)
- **171, gå til et mål rett over:** `npcs.move_to`/`ents.move_to` og jobbkøens henting ga aldri `stuck` når målet lå innen rekkevidde i planet men for høyt (en kiste 3 blokker over): NPC-en travet under målet uten å «stå fast». Nå avgjør ruten det med en gang: `npc_stuck`/`ent_stuck` med `no_path` etter rundt ett sekund, og jobben slippes. Finnes det en trapp opp, går den opp.
- **174, trykk i rom med hull:** en temperaturendring er nå isobar gjennom åpne sider (dør, hull): lufta som kjøling trekker inn eller varme skyver ut, følger med, så et rom med hull holder trykket ute mens det kjølner (før sank det opptil ca. 1 kPa under). En trykkforskjell jevner seg fortsatt ut i takten `open_rate` (et brudd tømmer rommet like fort som før). Lekkasjer (`leak`) er ikke åpne sider.
- **176, `box_looks`:** eksemplet i `docs/Byggeblokker.md` brukte en blokk-id (`base:oak_planks`) som teksturnavn; teksturen heter `base:planks_warm`. En tekstur som ikke finnes ga plassholderfarge uten et ord: nå kommer en advarsel når addonene er lastet. En massiv boks med egne teksturer arver ikke lenger blokkas `tint` (glassfargen farget treverket).
- **170, dyr i holdte områder i andre verdener:** en lastet chunk med bare luft ble regnet som ulastet, så et dyr som sto i den første luftchunken over flat mark, var «utenfor» holdet og fikk `mob_away`. I enspiller kunne dyr i en annen verden enn den spilleren ser, heller ikke lese blokkene sine. Begge er rettet; `mob_away: false` gir nå fulle steg også der. Samme feil gjorde at blokktilstand, nettflytting og `sys_set_block` ble avvist i rene luftchunker.
- **175, lekkasje ved avslutning:** kommandoer fra addons holdt juks-konsollen i live (1377 objekter med `api_test`). Rettet.

## 1.103 (2026-12-12, punkt 166 steg 1: miljø, friksjon, tetthet og motstand)
- Nye blokkfelt **`friction`** (0-2, standard 0.6), **`density`** (kg/m3; standard 1000 for væsker, 1500 for faste blokker) og **`drag`** (0-50 per sekund; standard 2 for væsker). `register_fluid` gir væskens `density` videre til blokkene. Basen: is 0.05, gjørme 0.35, lava 3100/6.
- **Friksjon for alle entiteter:** spillere, dyr og NPC-er akselererer og bremser etter grepet på blokka de står på (`friction / 0.6`, 0.05-1.5); gjenstander på bakken glir lenger på is. Uten feltene er alt som før.
- Nytt område **`physics.*`**: `physics.block(block)`, `physics.sample(x, y, z)` (medium, tetthet, motstand, grep under, tyngde, lufttetthet, vind) og `physics.submerged(id)` (hvor mye av et kjøretøy som er i væske). Lufttettheten følger verdenens trykk ute når en addon har satt `atmosphere.set_outside`.
- Egenskapen `physics_env`. Ingen brudd. Docs: «Miljø» i `docs/Kjoretoyfysikk.md`, `docs/Blokkfysikk.md`. Tester: `native/bench/physics_env_test.cpp`, `game/tools/test_ground_friction.gd`. Demo: `/api_test_physics`. Ikke sett på PC.

## 1.102 (2026-12-12, punkt 166 steg 0: kjøretøy som heller og krenger)
- **`pitch` og `roll`** på subgrids: `subgrids.move_to(id, { pitch, roll })` går til en helning og krengning (grader), `subgrids.move_by(id, { pitch, roll })` legger til. Positiv `pitch` løfter nesa (lokal +x), positiv `roll` senker høyre side (lokal +z). Dreiningen er R = Ry(yaw) · Rz(pitch) · Rx(roll). `turn_speed` gjelder den største av de tre dreiningene, og `accel`/`decel` gjelder også.
- `subgrids.get` og hendelsene `subgrid_assembled`, `subgrid_arrived`, `subgrid_stopped` og `subgrid_disassembled` har `pitch` og `roll`. `subgrids.to_world`/`to_local`, seter, prosjektiler, rom over rammer og tegningen bruker hele dreiningen. Boksen (`box`) er boksen rundt de åtte dreide hjørnene.
- `subgrids.disassemble` gir `not_level` når kjøretøyet heller mer enn én grad.
- **`subgrid_stopped` har `block`** (og `at.block`): navnet på blokka som sto i veien (bare ved `blocked`).
- Protokoll 28: `SubgridPose` har `pitch`, `roll` og farten for dem. Lagres i `subgrids.json` (eldre filer leses som 0).
- Egenskapen `subgrid_tilt`. Ingen brudd. 1.100 og 1.101 hører til punkt 184 og 185 (PR 354). Docs: `docs/Kjoretoyfysikk.md`. Test: `native/bench/subgrid_tilt_test.cpp`. Demo: `/api_test_plane <x> <y> <z>`. Ikke sett på PC.

## 1.101 (2026-12-12, punkt 185: formet modell på multiblokker)
- `register_multiblock` kan ha **`formed_model = { id, texture, offset, scale, hide, clips, light }`**: når konstruksjonen er formet og står nær (LOD 0), tegner spillet én .glb for hele konstruksjonen i stedet for blokkene, med blokklys, klipp per maskintilstand og omriss rundt hele. Blokkene står i verden som før; brytes en del, kommer de tilbake.
- Ny egenskap `formed_models`. Ingen tillatelse, ingen brudd. Se `docs/Formet-modell.md`. Tester: `native/bench/formed_model_test.cpp`, `game/tools/test_formed_models.gd`. Ikke sett på PC.

## 1.100 (2026-12-12, punkt 184: plasser bundet til maskinbuffere)
- `slots`-elementer i vinduer kan ha **`machine = { x, y, z, buffers }`**: plassene viser maskinens buffere, motoren fyller dem og følger dem opp, og flytter de ekte tingene selv (maskin ↔ inventar, maskin ↔ maskin, maskin ↔ vanlige plasser). Mot inventaret gir bufferen fra seg først (tilbake hvis spillet sier nei), og spillet tar fra spilleren før bufferen får tingene, så en luke som tar samtidig ikke gir differanse. `ui_move` har `from.machine`/`to.machine`.
- Ny egenskap `ui_machine_slots`. Krever `world.edit` (og `players.items` med inventaret). Ingen brudd. Se «Plasser bundet til en maskin» i `docs/Vinduer-fra-addons.md`. Test: `native/bench/ui_machine_slots_test.cpp`. Ikke sett på PC.
- I spillet (ikke API): fanen Addons viser «Oppdater til x» for addons hentet under Hent addons når kilden har en nyere versjon (punkt 183, `docs/Addon-marked.md`).

## 1.99 (2026-12-12, punkt 150 steget «Klima»: høyde og vær i temperaturen)
- `climate.at` regner med **høyden over havet** (`temperature_curve.lapse` i `data/vaer.json`, 5 grader per 100 blokker i basen; ikke under havet, i en flat verden eller på en subgrid) og **været** (nytt felt `temperature_delta` på værtypen; regn -3, snø -3, torden -4, skyet og tåke -1). Begge er med i `base_temperature`, og svaret har de nye feltene `height_delta` og `weather_delta`.
- `tnx.register_weather` tar `temperature_delta`. `register_dimension` sitt `sea_level` brukes som høyden regnes fra i den verdenen.
- Atmosfæren: utetemperaturen til et rom følger høyden og været, og rommene ser på den igjen når været skifter.
- Spillet (snø, is, været der spilleren står) regner det samme i `game/scripts/weather_climate.gd`; `weather.gd` er delt (også `weather_snow.gd`). Ingen brudd: en verden uten `lapse` og `temperature_delta` gir samme tall som før. Se «Høyde og vær» i `docs/Miljo.md`. Tester: `native/bench/environment_test.cpp`, `native/bench/atmo_klima_test.cpp`, `game/tools/test_environment.gd`. Ikke sett på PC.

## 1.98 (2026-12-11, punkt 182: merkelapper som maskinbuffere)
- En maskinbuffer kan være en **`#merkelapp`** (`buffers = { ["#mymod:ore"] = 8 }`): én buffer for hvert medlem, i gruppa `#mymod:ore`. Oppskrifter tar `["#mymod:ore"] = n` som input. Medlemmer fra addons som lastes etter maskinen tas med. Se «Merkelapper som buffere» i `docs/Maskiner-og-produksjon.md`.
- Grensene er hevet: 64 buffere per maskin (var 32) og 64 felt per komponenttype (var 32).
- Andre addons har kunnet legge oppskrifter på en maskin siden 1.42; nytt er at de kan få nye råvarer inn via merkelappen. Ingen brudd. 1.97 hører til anti-juks steg 2. Test: `native/bench/machine_tags_test.cpp`. Ikke sett på PC.

## 1.97 (2026-12-11, punkt 160 steg 2: serveren eier inventaret)
- Endret på dedikert server: serverens kopi av inventaret er sannheten. Klienten får det lagrede inventaret ved innlogging, og et inventar som ikke stemmer, rettes med hele inventaret fra serveren (S_INVENTORY). Datablokka teller, og slitasjen fra graving, slag, pløying og tenneren regner serveren selv. Sekk, utstyr, plassen i hånden og modus lagres bare fra serverens kopi.
- **`item_crafted`** på dedikert server kommer bare når serveren har godtatt crafting-en: oppskriften, `locked`/`requires_unlock`, stasjonen (innen 8 meter, med moduler og tier) og ingrediensene.
- **`cheat_suspected`** har den nye `kind` **`item_changed`** (datablokk eller slitasje som ikke stemmer).
- **Juks-kommandoer på dedikert server**: `command`-hendelsen fra `tnx.register_command` kommer nå også på serveren, med spillerens id, når spilleren har lov (`rules.cheats` eller `admins`). Spillmodusen (`gamemode`) eier serveren, per spiller.
- Protokoll 27 (`S_INVENTORY`, `C_CRAFT`, `C_COMMAND`, `S_COMMAND`, `S_MODE`). Ingen brudd for addoner. Docs: `docs/Anti-juks.md`, `docs/Juks.md`. Tester: `game/tools/test_item_ledger.gd`, `tools/test_anticheat.sh` (også en admin). Ikke sett på PC.

## 1.96 (2026-12-11, punkt 177 og 179: universelle dører, luker og sving)
- Dører kan være 1 til 4 blokker høye (`door.height`), med `textures_mid` for radene i midten. Nøkkelen har rad `l`, `a`, `b`, `u` (to høye dører er uendret: `l` og `u`).
- Ny blokktype **`trapdoor`** (luker i én blokk, 16 blokker, `before_door_toggle` gjelder).
- Nytt blokkfelt **`swing`** (`group`, `open`, `leaf`, `pivot`, `axis`, `angle`): alle blokker med `watch_changes` og `swing` får en sving ved bytte mellom åpen og lukket i samme gruppe. Døra og luka får det av seg selv, addoner kan sette det på egne blokker.
- Svingen bruker teksturene til blokka (eik og gran beholder hvert sitt treverk), blokkfargen som reserve. Se `docs/Byggeblokker.md`. Test: `game/tools/test_door_swing.gd`. Ikke sett på PC.

## 1.95 (2026-12-11, punkt 176: ugjennomsiktige og gjennomsiktige deler i samme blokk)
- Nytt blokkfelt **`box_looks`** på boksblokker: per boks egen `transparent` (`blend`/`none`), `textures` og `tint`. Én blokk kan ha trekarm tegnet i vanlig mesh og glass i glassmeshen. `connects.post_look` og `arm_look` for tilkoblende blokker. Se `docs/Byggeblokker.md`. Ingen Lua-funksjoner. Test: `native/bench/mesh_box_parts_test.cpp`. Ikke sett på PC.

## 1.94 (2026-12-11, punkt 160 steg 0 og 1: anti-juks for gjenstander og blokker)
- Hendelsen **`cheat_suspected`** `{ player, kind, detail, count }` (bare på dedikert server): serveren rettet eller nektet noe klienten gjorde. `kind` er `item_missing`, `dig_fast`, `craft_invalid` eller `place_invalid`.
- Den avbrytbare hendelsen **`before_anticheat_kick`** `{ player, kind, count }`: svar `false` for å beholde en spiller som anti-juks ellers ville kastet ut.
- Nye regler: `rules.anticheat` (on/log/off), `rules.anticheat_kick` og `rules.anticheat_lag_ms`. I tillegg kan `admins` (profil-ID-er) stå i world.json.
- Endret på dedikert server: dropsene fra bryting og høsting lages av serveren. Et inventar med ting fra ingenting rettes. Plassering, kasting, kister, nett og oppskrifter krever at spilleren har tingene. Et brudd godtas først etter gravetiden. Protokoll 26 (`C_DIG`, `extra` i C_INVENTORY).
- Ingen brudd for addoner. Docs: `docs/Anti-juks.md`. Tester: `game/tools/test_item_ledger.gd`, `tools/test_anticheat.sh`. Ikke sett på PC.

## Merknad (2026-12-11, punkt 174, ingen ny versjon)

Atmosfære: gass jevner ut trykket gjennom åpninger (til ute og mellom rom), ikke mengden per m3. Et varmt rom med hull ut til kaldere luft med samme trykk steg før til ca. 102 kPa mens det kjølnet; nå holder det trykket ute. Ved lik temperatur er regnestykket det samme som før. Docs om varmekapasiteten (10 kJ/K per celle, ikke 1,2) og om takten for rom med strøm er gjort tydeligere. Test: `native/bench/atmo_test.cpp`.
## Merknad (2026-12-11, punkt 178, ingen ny versjon)

Død for dyr med `.glb`-modell: har `model.animations.death` et klipp som finnes i fila, spilles det. Ellers, og dyret har `parts`, spres boksdelene som hos boksedyr (modellen skjules). Har det verken klipp eller `parts`, velter det som før. Se `docs/Dyremodeller-glb.md`. Test: `game/tools/test_mobs.gd` og `test_mob_models.gd`.

## Merknad (2026-12-11, punkt 171, ingen ny versjon)

En gå-jobb (`npcs.move_to`/`ents.move_to`) der ruten er gått ferdig innen rekkevidde i planet, men målet ligger for høyt over, gir nå `npc_stuck`/`ent_stuck` (`no_path`) etter ca. ett sekund i stedet for å vente ut timeouten (90 s +). Jobbarbeidere slipper da jobben som ved annen fastkjøring.

## Merknad (2026-12-11, romsveip, ingen ny versjon)
- Romsveipet hopper over lukkede naturlige hulrom uten dør, anker eller bygd skallblokk. Regelen `rules.addons.rooms.sweep_natural` slår det av eller på (PR 333). Se `docs/Romdeteksjon.md`.

## Merknad (2026-12-11, punkt 150 steg 3, ingen ny versjon)
- `/simstats` har linja «Atmosfære» og systemet `atmosphere`; `rules.addons.atmosphere` slipper nå gjennom `addon_rules.gd`. Test: `game/tools/test_atmosphere.gd`. Ingen endring i Lua-API-et.

## 1.93 (2026-12-11, punkt 150 steg 2: strømmer, ventiler og grenser for lufta i rom)
- **`atmosphere.set_flow(key, x, y, z, { gas, rate, power })`**, **`clear_flow(key)`**, **`flows()`**: strømmer av gass (Nm3/s, negativt er sluk) og varme (kW) inn i rommet posisjonen er i, som går også når ingen addon-kode kjører. De går mens rommet er våkent (også når chunken bare holdes) og står mens det sover. Lagres med verdenen, høyst 1024 per addon.
- **`atmosphere.set_block(x, y, z, { heat, emits } or nil)`** og **`atmosphere.block(x, y, z)`**: slår varme og gass fra én blokk av og på eller gir andre tall; forsvinner når blokka byttes.
- **`atmosphere.transfer(from, to, gas, amount)`**: flytter gass eller blandingen mellom rom, eller til og fra `"outside"` (vifter, luftsluser).
- **`atmosphere.watch(key, room or "all", cond)`**, **`unwatch(key)`**, **`watches()`** og hendelsen **`atmosphere_crossed`** (`key, addon, room, frame, cond, value, state`): én gang når grensen krysses og én gang når verdien er tilbake.
- **`vent`, `vent_mode` og `target`** på et lager i en gassressurs (`register_grid_node`): blåser gassen inn i rommet på den flaten, eller suger rommets luft inn, til `target` kPa.
- Endret: et rom som bare et hold holder, regnes hvert `away`-sekund også når noe skjer i det. Tillatelsen `world.edit` gjelder også `transfer`, `set_flow`, `clear_flow` og `set_block`.
- Egenskapen `atmosphere_flows`. Ingen brudd. Docs: `docs/Atmosfære.md`. Test: `native/bench/atmo2_test.cpp`. Eksempel: `atmosphere.lua` i `api_test`. Ikke sett på PC.

## 1.92 (2026-12-11, punkt 150 steg 1: luft og temperatur i rom)
- **`atmosphere.*`**: hvert rom som romdeteksjonen følger, holder en mengde av hver gass (Nm3 per gass-id) og én temperatur. `enable`, `at`, `get`, `of`, `outside`, `set_outside`, `add_outside`, `set`, `add`, `take`, `heat`, `limits`. Kjernen har ingen standardgasser: uten at en addon gir verdenen gasser ute, er det vakuum og nye rom er tomme.
- **`atmosphere` i `register_dimension`** (kPa per gass, `{}` = vakuum). **Blokkfeltene `insulation`** (0-1), **`heat`** (kW) og **`emits`** (Nm3/s per gass); `heat` og `emits` gjelder bare aktive blokker (den tente varianten, en maskin som arbeider).
- Utveksling gjennom åpninger (`open_rate`), `leak` og vegger (`wall_u`, `insulation`), også mellom naborom. Takt etter hva som skjer (med en gang / 1 s / 10 s / 30 s borte / aldri for sovende rom, som tar igjen fraværet når de våkner). Lagres i `atmosphere.json`. Regler `rules.addons.atmosphere`.
- Hendelsene **`atmosphere_breach`** og **`atmosphere_lost`**. `climate.at` har `outdoor_temperature`, og i et rom med luft er `temperature` rommets og `room` rommets id. Tillatelsen `world.edit` gjelder `atmosphere.set/add/take/heat`.
- Egenskapen `atmosphere`. Ingen brudd. Docs: `docs/Atmosfære.md`. Test: `native/bench/atmo1_test.cpp`. Eksempel: `atmosphere.lua` i `api_test`. Ikke sett på PC. Steg 2 (strømmer, `vent`, `watch`, `atmosphere_crossed`) gjenstår.

## 1.91 (2026-12-11, punkt 162: animerte modeller for dyr og maskiner)
- **`model`** i `register_mob` og `register_entity_kind` (NPC-er og entitetsslag bruker samme kropp): en `.glb` fra addonen i stedet for boksene i `parts`, med klipp for `idle`, `walk`, `run`, `attack`, `hurt` og `death`. Felt: `id`, `texture`, `scale`, `offset`, `turn`, `animations`, `walk_speed`, `light`. Docs: `docs/Dyremodeller-glb.md`.
- **`light`** (`{ color, energy, range, offset }`) på en del i `model` i effekter og maskineffekter (`fx.set`, `register_machine`): lyset sitter på delen og snurrer og glir med den.
- Egenskapen `mob_models`. Ingen brudd. Test: `native/bench/mob_model_test.cpp`, `game/tools/test_mob_models.gd`. Ikke sett på PC.

## Uten ny versjon (2026-12-10, punkt 103 etappe 3: HUD-en som data)
- **`screens/hud.json`** i en menypakke bytter spillets HUD: delene `hotbar`, `health`, `hunger`, `breath`, `crosshair`, `held_name`, `dig_progress` og `notice` med egne mål og bilder, det nye elementet `bar` (en stolpe bundet til `health`, `hunger`, `breath`, `dig` eller `held_durability`), tekster (`bind`) og vilkår (`visible_if`) fra spilleren. Bare data, ingen Lua. Se «HUD-en» i [[docs/Skjermoppsett|Skjermoppsett]].
- Eneste endring i Lua-API-et: `hud` er nå en kjerneskjerm, så `screens.open(player, "hud")` avvises og `screens.list()` tar den ikke med. Ingen ny egenskap.
- Test: `game/tools/test_hud_layout.gd`. Eksempel: `screens/hud.json` i `api_test`. Ikke sett på PC.
## 1.90 (2026-12-11, punkt 165: myk start og stopp for subgrids)
- **`accel` og `decel`** (blokker i sekundet i andre) i `subgrids.move_to` og `subgrids.move_by`, og som femte argument til `subgrids.turn(id, angle, radius, speed, { accel, decel })`. Kjøretøyet bygger opp farten fra stillstand og bremser så det stopper nøyaktig på målet; er veien for kort til toppfarten, blir profilen en trekant. `max_speed` er et annet navn for `speed`.
- **`subgrids.set_ease(id, accel [, decel])`** setter det én gang for alle senere flyttinger (lagres med kjøretøyet; `decel` er som standard lik `accel`). `subgrids.get` har nye felt `speed` (farten nå), `accel` og `decel`.
- En ny flytting mens kjøretøyet går, fortsetter fra farten det har. `subgrids.stop` og kollisjon stopper fortsatt med en gang. Uten `accel`/`decel` (0, standard) er bevegelsen akkurat som i 1.32: ingen brudd.
- Egenskapen `subgrid_ease`. Docs: «Myk start og stopp» i `docs/Subgrids.md`. Test: `native/bench/subgrid_test.cpp` (`test_ease` og Lua-toget). Demo: `/api_test_vehicle <x> <y> <z> soft`. Ikke sett på PC.

## 1.89 (2026-12-11, punkt 161: handel og levering beholder datablokka på stabler)
- **Handel mellom to spillere flytter stablene selv**, ikke bare «så mange av gjenstanden»: kvalitet, slitasje og annen data på stabelen (`data`) følger med fra den som gir til den som får. Før ble det som ble tatt, gitt som nye gjenstander uten data (et slitt verktøy ble som nytt, en amulett mistet ladingen). Spillhandlingen `trade_items` har et nytt felt `moves` (`{ from, to, items }`) for dette; `take` og `give` er som før for det som går til eller fra en NPC, en gruppe eller et dyr (det som ødelegges eller lages har ingen data).
- **Feilet handel og levering gir stablene tilbake med data** på dedikert server (tidsavbrudd, nei fra en klient, spiller som går, sent ja). Gjenstander som venter på en spiller som har gått (`pending_items`) husker også datablokka.
- Ingen ny Lua-funksjon. Egenskapen `trade_stack_data` sier at addonen kan stole på dette. Ingen brudd. Docs: «Handel med gjenstander» i `docs/Valuta.md`, «Inventaret på serveren» i `docs/Flerspiller.md`. Test: `native/bench/trade_test.cpp`, `game/tools/test_inventory_net.gd`. Ikke sett på PC.

## 1.88 (2026-12-11, punkt 145 steg 3: romverktøy og rest av romdeteksjonen)
- **`rooms.blocks(id [, { block, limit, list }])`**: det som står inne i rommet (tellinger per blokk og en liste). **`rooms.trace(x, y, z [, { to }])`**: korteste vei ut av rommet, åpningen den ender i og veggene som lekker. **`rooms.watch(x, y, z, name)` / `rooms.unwatch(name)`**: et anker uten blokk (høyst 32 per addon, lagres ikke).
- **`room_changed` med `reason = "walls"`** når veggblokker byttes til andre blokker med samme tetthet (stein til tøy): `changes`, `leak`, `walls`. Kroken i `change_block` noterer nå også slike bytter (en blokk som ikke er luft byttet til en annen), ikke bare endringer i tetthet.
- **Rom over rammer:** en åpen dør mellom et kjøretøy (subgrid) og en stasjon gir `to = <rom-id>` i stedet for `outside` (i `room_opened`, `rooms.get`, `rooms.neighbors`). Hvert 25. steg ses dørene på nytt, og `room_changed` med `reason = "linked"` (`x, y, z, to, old_to`) melder at koblingen ble en annen.
- I spillet: sikteinfoen på et rom-anker viser rommet, og `/simstats` har linja «Rom». Egenskapene `room_tools`, `room_wall_events` og `room_frame_links`. Ingen brudd. Docs: `docs/Romdeteksjon.md`. Test: `native/bench/room3_test.cpp`. Demo: `api_test_room_blocks`, `api_test_room_trace`, `api_test_room_watch`. Ikke sett på PC.

## Uten ny versjon (2026-12-11, rettelser etter PC-testene)
- Romsveipet ser på alle lastede chunker nær spillerne (ikke bare de med «watched» blokker); et `partial` søk sveiper hele chunken; `room2_test` har SCons-mål. `ents.untame` og `entities.set_owner(ref, nil)` fjerner også eier-teksten fra `ents.spawn`/`npcs.create`. Vinduer med `inventory = true` som åpnes før serveren vet hva spilleren har (rett etter `player_joined` på dedikert server) fylles og sendes på nytt når det er kjent.

## 1.87 (2026-12-11, punkt 148 del 2: rekkefølge mellom jobber og henting av materialer)
- **`after`** på `jobs.post`: et jobbnummer eller en liste (høyst 16). Jobben venter til de er gjort; `claim` hopper over den, `take` svarer `blocked`, `jobs.get` viser `after` og `blocked`. Avbrytes en av dem, avbrytes ventende jobber med `reason = "dependency"`.
- **Lagre:** `jobs.add_store(board, x, y, z)`, `jobs.remove_store`, `jobs.stores`. En arbeider med `act = { work }` som skal sette en blokk (`place`) den ikke har, går først til nærmeste kiste med blokken, tar opptil 16 (ikke flere enn jobben trenger) og går så til jobben. Ingen kiste har den: jobben slippes med `no_material`. Ny `phase = "fetching"` i `goals.get`. Bare kister i hovedverdenen. Lagrene lagres med tavla.
- Egenskapene `job_dependencies` og `job_stores`. Ingen brudd: tavler uten lagre og jobber uten `after` virker som i 1.85. Docs: `docs/Jobbko.md`. Test: `native/bench/jobs_test.cpp`. Demo `api_test_jobs` har nå en kiste som lager og en inspeksjon som venter på muren. Ikke sett på PC.

## 1.86 (2026-12-11, punkt 159: dimensjoner del 2, liv, himmel og høyde)
- **Holdte områder i andre verdener:** `chunks.hold` med `frame` holdt chunkene fra før; nå simuleres dyr og NPC-er som står i et slikt område også uten spiller i verdenen (borte-modus, tidsbudsjett og dyretak som hjemme). Holdte dyr lagres først. GDScript: `VoxelWorld.get_held_chunk_count/get_held_chunks/is_chunk_loaded` tar `frame`.
- **`spawning`** i `register_dimension`: dyr kommer av seg selv rundt spillere i verdenen, etter biomet i dimensjonens egen generator (`VoxelWorld.get_terrain_info(x, z, frame)`).
- **`height`** (blokker, 64-1024, aldri høyere enn hovedverdenen) og **`sky = false`** (ingen himmellys, sol, måne, stjerner eller skyer) virker nå i klienten og serveren. `dimensions.info` har `height` og `spawning`.
- **Utloggede spillere** starter i verdenen de logget av i, på en dedikert server.
- Egenskapene `dimension_life` og `dimension_sky`. Ingen brudd. Utsatt: NPC-bygging i andre verdener (venter på jobbkøen for NPC-er). Docs: `docs/Dimensjoner.md`. Test: `native/bench/dimension_test.cpp`, `game/tools/test_dimension_life2.gd`. Ikke sett på PC.
## 1.85 (2026-12-11, punkt 148: jobbkø og mål som motoren utfører)
- **Jobbkø:** `jobs.post/get/list/claim/take/renew/release/done/cancel/set_priority/set_data/of/join/leave/worker`. Delte tavler der flere arbeidere tar jobber: høyest prioritet, så nærmest, så eldst; `workers` og `count`; krav om ferdighet (`skill`, `level`) og gruppe (`group`); reservasjon med `lease` (mistes med `lease` eller `gone`); `expires`; skift per arbeider (`jobs.join(.., { from, to })`, også over midnatt). Lagres i `entities.json` (`jobs`). Skriving trenger `entities.edit`.
- **Hendelser:** `job_posted`, `job_claimed`, `job_released`, `job_done`, `job_cancelled`, `job_arrived`.
- **Mål som motoren utfører:** `act` på en regel i `register_goal_set`: `work` (tar jobber fra tavler, går dit, setter blokka med `place` eller bygger malen med `build`, ellers `job_arrived`), `go` (til et sted eller noe i hukommelsen), `flee`, `wander` og `stay`. Bare NPC-er og egne entiteter; addonen trenger `mobs.control`. `goals.get` har `act = { act, phase, job, target }`, `goals.types` viser `act` per regel.
- **Betingelsen `{ shift = true | false }`** i målsett.
- Egenskapene `job_queue` og `goal_actions`. Ingen brudd: målsett uten `act` virker som før. Docs: `docs/Jobbko.md`. Test: `native/bench/jobs_test.cpp`. Demo `api_test_jobs`, `api_test_jobs_info`, `api_test_jobs_rush`, `api_test_jobs_clear` (`jobs.lua`). Ikke sett på PC.

## 1.84 (2026-12-11, punkt 145 steg 2: romdeteksjon som lagres, naborom og lekkasje)
- **Lagring og sovende rom:** rommene lagres med verdenen (`rooms.json` ved siden av addon-dataene) og finnes igjen med samme id når chunkene er lastet. Et rom i en chunk som lastes ut, sover (ingen celler i minnet) og vekkes med samme id. Endret mens det sov: `room_changed` med `woke`; borte: `room_broken` med `woke`. `rooms.get` og `rooms.list` viser sovende rom med `asleep = true`.
- **Blokkfeltet `leak`** (0-1) og på rommet `walls` (veggsider per blokk-id) og `leak` (summen over veggsidene). Motoren bruker ikke tallene selv.
- **Naborom:** `rooms.neighbors(id)` og `neighbors` i `rooms.get` og `room_formed`: rom bak en vegg på én blokk, en dør eller et hull, med `via`, `open` (en åpning leder dit nå, så addonen kan blande innholdet) og `faces`.
- **Én `room_opened` per åpning:** et hull på flere blokker (en vegg mellom to rom som rives) er én hendelse med `count` og `cells`. Hull inn i et annet kjent rom teller ikke mot taket på 16 hull.
- **`rooms.of(ref)`:** rommet en spiller, et dyr, en NPC eller en entitet står i.
- **Rom som flyttes:** et rom der alle veggene flyttes like langt med `world.move_region` eller inn i et subgrid, følger med og beholder id-en (`room_changed` med `moved`, `offset`, `old_frame`).
- **Rom fra før:** første gang `building` er på i en verden, letes det i de lastede chunkene nær spillerne (regelen `sweep`). `rooms.sweep(min, max)` gjør det samme for en boks. Slutter med `rooms_scanned` med `sweep = true`.
- **Tid og budsjett:** `rooms_scanned` har `ms` og `cells`. `rooms.limits` har tidene (`scan_ms_*`, `step_ms_*`) og tellerne `sleeping`, `woken`, `moved`, `sweeping`. Nye regler i `rules.addons.rooms`: `ms_per_step` (4), `safety_seconds` (60), `safety_away` (300, for rom bare et hold holder lastet) og `sweep` (sant).
- Egenskapene `room_persistence` og `room_neighbors`. Ingen brudd: addons som teller `room_opened` per celle får nå færre hendelser. Docs: `docs/Romdeteksjon.md`. Test: `native/bench/room2_test.cpp`, `game/tools/test_rooms.gd`. Demo `api_test_room_links`, `api_test_room_of`, `api_test_room_sweep`, `api_test_room_times`, `api_test_cloth` i `api_test` (`rooms.lua`). Ikke sett på PC.

## 1.83 (2026-12-10, punkt 157: kartet med tåke, lag og markører som følger)
- **Utforsket område:** `map.explored`, `map.reveal`, `map.hide`, `map.exploration`. Motoren husker fliser på 16 x 16 blokker per entitet og ramme, lagret med verdenen (`entities.json`, `explored`). Spillere viser selv det rundt seg (`rules.addons.map = { enabled, reveal_radius = 48 }`). `map.reveal` og `map.hide` trenger `entities.edit`.
- **Tåke i `map`-elementet:** `fog = true` (radius høyst 512) og `frame`. Kjernen legger `fog_mask` på elementet når vinduet åpnes, og `game/ui/addon_map.gd` tegner det usette mørkt.
- **Kartlag:** `register_map_layer({ id, label | label_key, icon, color, fog })`, `map.layers`, `map.set_layer`, `map.layer_shown`. `map.visible` hopper over lag spilleren har slått av og markører i `fog`-lag på usett grunn. Valget lagres med verdenen.
- **Markører som følger:** feltet `follow` på `map.add_marker` / `map.update_marker` (en entitet; `pos` trengs ikke). Motoren flytter markøren én gang i sekundet og fjerner den med årsaken `gone` når entiteten er borte.
- Egenskapene `map_fog`, `map_layers`, `map_follow`. Ingen brudd. Docs: `docs/Kart.md`. Test: `native/bench/map_fog_test.cpp`, `game/tools/test_addon_window.gd`. Demo `api_test_fog`, `api_test_reveal`, `api_test_follow` (`mapfog.lua`). Ikke sett på PC.

## 1.82 (2026-12-10, punkt 158: navigasjon som tjeneste)
- **`nav.path(from, to [, options])`, `nav.distance(..)`, `nav.reachable(..)`:** rutefinningen dyr og NPC-er bruker (gå, svømme, fly, klatre), som svar til en addon. Kroppen er et dyr (`mob`) eller bygd av `movement`, `height`, `climb` og `pass_through`; `via`, `reach` og `max_nodes` som for NPC-er. Virker i alle verdener (`frame` i posisjonene) og på dedikert server.
- **Søkebudsjett per addon:** 2400 celler i sekundet (to sekunders spann), høyst 2000 per søk. `nav.path` svarer `status = "budget"` når det er brukt opp, `nav.distance` og `nav.reachable` gir en feil. Verdensregelen `rules.addons.nav` (`enabled`, `max_nodes_per_second`, `max_nodes_per_call`) justerer eller slår av.
- Egenskapen `navigation_service`. Ingen brudd. Docs: `docs/Navigasjon.md`. Test: `native/bench/nav_api_test.cpp`, `game/tools/test_nav_query.gd`. Demo `api_test_nav` i `api_test` (`nav.lua`). Ikke sett på PC.

## 1.81 (2026-12-10, punkt 155: kister og gjenstander på bakken fra Lua)
- **`containers.list/count/insert/extract/move/clear`:** leser og endrer kister og ovner i verden, i ett kall (alt eller ingenting med `all = true`), med datablokker, `slot` for ovner og `as` for områder som vokter `open`. Endring krever `world.edit`. Kistene finnes bare i hovedverdenen.
- **`drops.list/get/spawn/remove`:** gjenstander på bakken: liste nær et punkt eller i en verden, hente, legge ut (gir `uid`-ene, med `data`, `velocity`, `delay`) og fjerne. Å skrive krever `players.items`.
- Virker på dedikert server. Egenskapene `containers` og `ground_items`. Ingen brudd. Docs: `docs/Kister-og-gjenstander-pa-bakken.md`. Test: `native/bench/container_api_test.cpp`, `game/tools/test_game_query.gd`. Demo i `api_test` (`containers.lua`). Ikke sett på PC.

## 1.80 (2026-12-10, punkt 156: bilder, stabeltilstand og inventar i vinduer)
- **Elementet `image`:** `{ type = "image", image = "mymod:navn" | item = "mod:gjenstand", width, height, text }`: et bilde fra en tekstur i addonens egen mappe eller ikonet til en gjenstand.
- **Stabeltilstand i `slots`:** `data` (datablokka, høyst 200 byte), `bar` (0-1, stolpe) og `note` (tooltip) per oppføring i `items`. Tilstanden følger stabelen; bare stabler med lik gjenstand og like data slås sammen, ellers bytter hele stabler plass. `ui_move` har `data` og `other_data`.
- **`inventory = true` på `slots`:** viser spillerens egne ting (gjenstandene i `accepts`, én plass hver). Et drag mellom inventaret og en plass i vinduet er ett uttak eller gi i spillet, alt eller ingenting (også på dedikert server), og `ui_move` kommer først når spillet har svart. Krever tillatelsen `players.items`. Stabler med data går ikke inn i inventaret ennå.
- Egenskapen `ui_slot_state`. Test: `native/bench/ui_slot_state_test.cpp`, `game/tools/test_addon_slot_state.gd`. Demo i `api_test` (`api_test_slots`). Ikke prøvd på PC.

## 1.79 (2026-12-10, punkt 163 = punkt 147 steg 2: utstyr og temming for entitetsslag)
- **`equipment` i `register_entity_kind`:** utstyrsplassene til slaget, en liste (1 til 8) av plass-id-er (`"core"`) eller `{ id, accepts, effects }`. `accepts` er gjenstandene plassen tar (tom: alt); `effects` er en tabell fra gjenstand til opptil fire statuseffekter som entiteten har så lenge gjenstanden sitter (`register_status_effect`, for eksempel `armor` og `speed`).
- **`tnx.ents.equip(id, slot, item)`**, **`ents.unequip(id, slot)`** og **`ents.equipment(id)`.** Utstyret er entitetstilstand (`tnx:equipment`, `{ plass = gjenstand }`), lagres med verdenen og ryddes bort med entiteten. `ents.get` og `ents.list` har feltet `equipment`. Motoren flytter ingenting fra lasten eller sekken: addonen tar gjenstanden ut selv og gir den tilbake ved `unequip`. Effektene fornyes hvert sekund mens utstyret sitter og tas av med én gang ved bytte og `unequip`.
- **`tame` i `register_entity_kind`** (`{}` eller `{ limit = n }`), **`tnx.ents.tame(id, owner [, options])`** og **`ents.untame(id)`:** eierskap til en entitet av slaget som relasjonen `tnx:owner`. `ents.tame` gir `{ ok, reason }` (`owned`, `protected` når et område vokter `use` der entiteten står og spilleren mangler den, `limit`); `options.force` tar over en eier. Sirkler avvises.
- **Hendelser:** `ent_equipped`, `ent_unequipped`, `ent_tamed`, `ent_untamed`. Alle fire funksjonene trenger `mobs.control`; `ents.tame` og `ents.untame` også `entities.edit`.
- Egenskapen `entity_gear`. Mangler: at en spiller temmer med høyreklikk (ingen spillerhandling mot entiteter finnes ennå, addonen kaller `ents.tame` fra en kommando, gjenstand eller hendelse), utstyr som tegnes på entiteten, og bygge-jobb. Test: `native/bench/ents_gear_test.cpp`. Eksempel: `api_test_robot_equip`, `api_test_robot_tame` i `api_test`. Ikke prøvd på PC.

## 1.78 (2026-12-10, punkt 145 steg 1: romdeteksjon)
- **Lukkede rom som motoren finner og følger.** Ingenting regnes før en addon kaller `tnx.rooms.enable([{ detect = "anchors" | "building" }])`: `anchors` følger bare rom rundt ankerblokker, `building` også rom som oppstår der noe bygges. Søket starter fra det som bygges, gjennom én felles kø (chunken venter 10 s på ro, høyst 30), med seks stråler før fyllingen og et tak på celler per steg. Se [[docs/Romdeteksjon|Romdeteksjon]].
- **Et rom lagrer cellene og skallet sitt.** En ødelagt veggblokk gir et hull, en dør som åpnes gir en åpning, og rommet er åpent men beholder id-en. En blokk inne i rommet endrer volumet straks, og en sjekk bakerst i køen finner rom som er delt (den største delen beholder id-en). Rom som møtes, slås sammen.
- **Blokkfeltet `seal`** (`blocks.json`, `register_block`): `auto`, `full`, `none`, `portal` eller en liste med disse og sidenavn. Uten feltet kommer tettheten fra formen. Blokker laget med `door` er porter (`portal`) av seg selv.
- **Funksjoner:** `tnx.register_room_anchor({ block, side, scan, variants })`, `tnx.rooms.enable`, `rooms.at`, `rooms.get`, `rooms.list`, `rooms.contains`, `rooms.probe`, `rooms.rescan`, `rooms.limits`. Lesing er fri, ingen ny tillatelse.
- **Hendelser:** `room_formed`, `room_opened`, `room_sealed`, `room_changed` (`grew`, `shrank`, `merged`, `split`, `opening_closed`), `room_broken` (`open`, `filled`, `merged`, `anchor_removed`) og `rooms_scanned`. Ny komponenttype `tnx:room` (`id`, `volume`, `sealed`, `other`) på ankeret.
- **Regler:** `rules.addons.rooms { enabled, max_volume, max_extent, max_rooms, cells_per_step, settle_seconds, settle_max, max_scans }` og takten `rules.addons.sim.rooms` (0,2 s).
- Egenskapen `rooms`. Ingen protokollendring. `api_test` har `rooms.lua` (`api_test_rooms`, `api_test_room`, `api_test_room_scan`, `api_test_room_list`, `api_test_room_box`, `api_test_hatch`). Tester: `native/bench/room_test.cpp`, `game/tools/test_rooms.gd`. Ikke med ennå: lagring med verdenen, naborom, lekkasje, subgrids (steg 2) og verktøy (steg 3). Ikke prøvd på PC.
## 1.76 (2026-12-10, punkt 147: egne entitetsslag fra addons)
- **`tnx.register_entity_kind({ id, health, width, height, speed, movement, parts, slots, behaviors, ... })`:** et slag som ikke er dyr og ikke NPC (robot, drone ...), uten atferd, habitat og naturlig spawning. `id` i addonens eget navnerom. Felt som for `register_mob` (ikke `type` og `habitat`), pluss `slots` (lasten, 1 til 64, standard 8).
- **`tnx.ents.*`:** `spawn(id, kind, x, y, z [, name [, owner]])`, `remove`, `move_to(id, x, y, z [, reach [, via]])`, `cancel`, `give`, `take`, `get`, `list([kind])` og `kinds()`. Entiteten har en stabil id addonen velger, lagres med verdenen, fjernes ikke for å være langt unna og tegnes som et dyr (også på dedikert server, uten ny melding i protokollen). Skriving trenger `mobs.control`.
- **Referansen `ent:<id>`** i den felles entitetsmodellen (`{ ent = id }`): `entities.get/list` (`kind = "ent"`), eier, relasjoner, grupper og tilstand virker; `entities.ref({ mob = uid })` gir `ent:<id>` for kroppen.
- **Hendelser:** `ent_spawned`, `ent_removed`, `ent_arrived`, `ent_stuck`, `ent_waiting`, `ent_died`. Dyrehendelsene har feltet `ent` der en NPC har `npc`.
- Egenskapen `entity_kinds`. Mangler i steg 1: utstyr, temming (se [[docs/Entitetsslag|Entitetsslag]]). `api_test` har `robot.lua` (`api_test_robot`, `api_test_robot_go`, `api_test_robot_load`, `api_test_robot_info`, `api_test_robot_remove`). Test: `native/bench/ents_test.cpp`, `game/tools/test_ents.gd`. Ikke prøvd på PC.

## 1.75 (2026-12-10, punkt 152: temperatur og faseendring i væsker)
- **Temperatur i tanker:** hver tank i et typet væske- eller gassnett har én temperatur (`tnx:grid_heat`, lagres med verden). Det som kommer inn blander seg etter varmekapasitet, tankene i et nett jevner seg ut over rørene, og `heat_power`, `heat_loss` og `heat_conduct` på nodene styrer varme, tap og utveksling.
- **Faseendring etter data:** `heat_capacity`, `temperature`, `boil_point`, `boils_to`, `latent_heat` og `freeze_point` i `register_fluid` (også `fluids.get`). Koking og kondensering bruker varmen over eller under kokepunktet; frosne tanker slipper ingenting inn eller ut. Standardtypene har data (vann koker ved 100 til damp og fryser ved 0).
- **`phases = true`** i `register_resource`: nett som bærer væske og gass sammen, så en kjel beholder dampen. Ellers slipper produktet ut.
- **Funksjoner og hendelse:** `fluids.temperature`, `fluids.heat`, `fluids.set_temperature`, `fluid_phase_changed`. Egenskap: `fluid_heat`. Eksempel: `api_test/boil.lua`. Se [[docs/Væsketemperatur|Væsketemperatur]]. Ikke sett i spillet (bare kjernetest `fluid_heat_test`).

## 1.74 (2026-12-10, punkt 146: dra-plasser i vinduer)
- **Elementet `slots`** i `tnx.ui.open`: et rutenett av gjenstandsplasser (`size` 1-54, `columns`, `items`, `max`, `accepts`, `can_take`, `can_put`) der spilleren drar en stabel til en annen plass, i samme element eller et annet `slots`-element i vinduet (Ctrl = halvparten, Shift = én). Høyst 120 plasser per vindu. Se [[docs/Vinduer-fra-addons|Vinduer fra addons]].
- **Hendelsen `ui_move`** (`player, window, from, to, item, count, swapped, other_item, other_count, values`) til addonen som eier vinduet. Serveren husker innholdet i plassene og sjekker hver flytting (plassene finnes, stabelen er stor nok, `can_take`/`can_put`/`accepts`/`max`, bytte bare av hele stabler), i ett stykke; avvises den, får klienten vinduet på nytt. `ui.values(player, id)[<element>]` er innholdet i plassene nå.
- Egenskapen `ui_slots`. Protokoll **25** (`C_MOD_UI` kan ha `move`). `api_test` har `slots.lua` (`api_test_slots`). Tester: `native/bench/ui_slots_test.cpp`, `game/tools/test_addon_slots.gd`. Ikke prøvd på PC.

## 1.73 (2026-12-10, punkt 149: trådløse signaler)
- **Radiolenker uten kabel:** `tnx.register_wireless_node({ block, role, channel, range, speed, max })`: en blokk som sender (`transmitter`), mottar (`receiver`) eller begge (`transceiver`, standard). Bare noder på samme kanal og innen rekkevidde (blokker, fra midte til midte, 1 til 4096, standard 32) hører hverandre, og aldri på tvers av verdener (frames). `speed` (blokker per sekund) gir forsinkelse som vokser med avstanden; uten `speed` er signalet framme i neste steg. Se [[docs/Trådløse-signaler|Trådløse signaler]].
- **Funksjoner:** `tnx.wireless.info(x, y, z)`, `tnx.wireless.set(x, y, z, level)` (world.edit), `tnx.wireless.send(x, y, z, data)`, `tnx.wireless.set_channel(x, y, z, channel)` (world.edit). Nivået en mottaker ser er det høyeste av senderne i rekkevidde, hver slik den var `avstand / speed` sekunder siden.
- **Hendelser:** `wireless_changed` (`x, y, z, frame, channel, from, to`) og `wireless_message` (`x, y, z, frame, channel, from, distance, data`). Ny komponenttype `tnx:wireless_node` (`output`, `input`, `channel`), lagret med verdenen. Regel `rules.addons.wireless.enabled`.
- Egenskapen `wireless`. `api_test` har `wireless.lua` (`api_test_wireless`, `api_test_radio_ping`, `api_test_radio_tune`). Test: `native/bench/wireless_test.cpp`. Ikke prøvd på PC.

## 1.72 (2026-12-10, punkt 151: lootabeller i strukturer og forekomster med prospektering)
- **Lootabeller:** `tnx.register_loot_table({ id, pools = { { rolls, chance, entries = { { item | table, weight, count, quality } } } } })`, `tnx.loot.roll(table, { seed, luck })` (samme seed gir samme svar), `tnx.loot.tables()`, `tnx.loot.get(id)`. Se [[docs/Loot-og-prospektering|Loot og prospektering]].
- **Kister i strukturer:** `loot = { { block, table } }` på `register_structure` (og `structures` i `worldgen.json`). Generatoren skriver ned hver slik kiste som et lootpunkt (`loot_spots.txt`); spillet fyller kista første gang den åpnes (`ModHost.take_loot`), én gang per kiste. `tnx.loot.spot(x, y, z)` sier hvilken tabell en uåpnet kiste har. Hendelsen `loot_chest_opened`.
- **Forekomster:** `tnx.register_deposit({ id, kind, resource, cell, chance, y, radius, thickness, amount, richness, biomes, frames })`: skjulte kropper som regnes ut fra seeden, uten at chunker lastes. `tnx.deposits.types()`, `near(x, y, z, radius [, filter])`, `at(x, y, z)` (testboring), `get(id)`, `extract(id, amount)` (avtakende produksjon med `fraction`, hendelsen `deposit_depleted`) og `restore(id, amount)`. Det som er tatt lagres i `deposits.json`.
- Egenskapene `loot_tables` og `deposits`. `api_test` har `loot.lua` (`api_test_loot`, `api_test_deposits`, `api_test_drill`, `api_test_belt_pump`) og lootkista i hvelvene. Test: `native/bench/loot_test.cpp`. Ikke prøvd på PC.

## 1.71 (2026-12-10, punkt 103 etappe 2: knapper i skjermoppsett til Lua, skjermer fra Lua)
- **`"action": "lua:<navn>"`** på en knapp i et skjermoppsett (`screens/<skjerm>.json`: pausemenyen, inventaret og egne skjermer) gir hendelsen **`screen_action`** `{ player, screen, button }`. Bare addonen som eier skjermen får den. Trenger ikke juks (i motsetning til `command:`).
- **`screens.open(player, id)`** viser en av addonens egne skjermer hos en spiller, **`screens.close(player [, id])`** lukker den, **`screens.list()`** gir id-ene. Addonen trenger ikke være menypakke.
- **Sikkerhet:** serveren sjekker hvert trykk mot sin egen kopi av addonens filer (addonen er lastet, skjermen er dens, knappen står i oppsettet med `lua:`), høyst 10 trykk per spiller per tikk. Spillet kan ikke lage `screen_action` med `emit_event`.
- Modpakken tar med bildene i `screens/` (png, jpg, webp), og `ModHost.get_screens()` gir spillet filene og knappene. Protokoll 24: `C_MOD_UI` kan være `{ screen, button }`, `S_MOD_UI` kan ha `screen_open` og `screen_close`.
- Egenskapen `screens`. Tester: `native/bench/screens_test.cpp`, `game/tools/test_screen_lua.gd`. Eksempel: `screens.lua` og `screens/api_test_panel.json` i `api_test` (kommandoen `api_test_screen`, knappen «Lua-panel» i pausemenyen). Docs: [[docs/Skjermoppsett|Skjermoppsett]] «Knapper til Lua og skjermer fra Lua». Ikke sett på PC.
- Ingen brudd.

## 1.70 (2026-12-10, punkt 132 ferdig: budsjett per addon, én blokk, signalnett og multiblokker borte, tak og standarder)
- **Budsjett per addon:** hver addon har sin egen del av tiden til arbeid borte (`rules.addons.updates.addon_away_ms`, standard halvparten av `away_ms`, og `per_addon.<id>.away_ms`). Det som teller: addonens `block_update` borte, dens maskiner borte og dens `updates.request`. Over sin del strekkes bare den addonens takter. `updates_stretched` har `scope` (`"world"` til alle som før, `"addon"` bare til addonen, med `budget`). `updates.stats().addon` gir addonens egne tall, `updates.limits()` har `addon_away_ms`.
- **`updates.set(x, y, z, { near, away } | nil)`:** én blokk får sin egen takt (et tall, `false` = ingen på nivået, utelatt = typens). Følger blokka til den brytes eller byttes, lagres i `updates.json`. **`updates.request(x, y, z)`:** `block_update` i neste tikk med `reason = "request"`. **`updates.info(x, y, z)`:** blokkas plass i planen (`level`, `last`, `next`, `since`, `interval`, `own`, `stretch` ...).
- **Signalnett borte:** `update = { away = N }` på `register_signal_node` (1 til 3600 s). Et nett der alle chunkene er borte, hviler mellom stegene og beholder nivåene. En PLS eller en maskin som leser signalet, teller med sin borte-takt; en uten holder nettet i full takt. Vekkes av `signal.set`, `signal.send`, endrede blokker, nye noder og spillere som kommer nær.
- **Multiblokker borte:** `update = { away = N }` på `register_multiblock`: sikkerhetssjekken (hvert 20. s) venter så lenge borte. Endringer gjenkjennes som før med en gang.
- `updates.stats()` har `signal_resting`, `signal_away`, `signal_away_steps`, `multiblocks_resting`, `multiblocks_away_checks`.
- **Tak og standarder (ingen API-endring, regler):** dedikert server får egne innstillinger i `rules.addons.server` (`preset` `small`/`medium`/`large`, og `chunks`, `updates`, `sim`), og `--serverprofil liten|middels|kraftig`. Dyretak: `rules.addons.chunks.mob_cap` (standard 300), `mob_cap_world`, `mob_caps`. Addoner kan lese `rules.get("server_preset")` på en dedikert server.
- Egenskapene `update_budget` og `update_signals`. Tester: `native/bench/update_budget_test.cpp`, `game/tools/test_server_profile.gd`, dyretak i `test_held_mobs.gd`. Docs: [[docs/Oppdateringsprofiler|Oppdateringsprofiler]] «Budsjett per addon», «Én blokk», «Signalnett og multiblokker borte», «Tak og standarder». Ikke sett på PC.
- Ingen brudd. Merk: multiblokkenes sikkerhetssjekk teller nå i sekunder (20 s) i stedet for steg (100 steg à 0,2 s); det er det samme med standardtakten.

## 1.69 (2026-12-10, oppdateringsprofiler steg 4: nett og transport i lange steg)
- **`update = { away = N }` på `register_grid_node`** (1 til 3600 s). Nett som er koblet med ventiler, er én klynge. En klynge der alle chunkene er borte (bare holdt), hviler og regnes hvert N-te sekund med hele tiden siden sist som `dt`. Intervallet er det korteste av nodenes `update.away`, `update.away` på maskinene på strømnodene og på maskinene båndene mater; en slik maskin uten `update.away` holder klyngen i full takt. En blokk som endres i klyngen, en node som kobler til, eller en spiller som kommer nær, gjør at den regnes med en gang.
- **Lagring klemmes over hele steget** (et batteri som er tomt etter 4 av 30 s gir 4 s strøm). **Maskiner på et strømnett i lange steg** venter til nettet har regnet og jobber med energien som kom til noden (ikke fløten akkurat nå), så nettet og maskinene er enige.
- **Transport:** bånd og rør flytter `rate × dt`, overføringer og transportoppdrag venter mens nettene hviler, inntak og utløp sparer opp.
- **Bufferne begrenser steget:** en maskins `away` (også fra 1.66) blir aldri lengre enn halvparten av det bufferne rommer, så en kjede av maskiner på bånd lager like mye som i full takt.
- `grid.info` har `interval` og `away` i `network`; `updates.stats()` har `grid_resting`, `grid_away` og `grid_away_steps`; lange steg teller i `away_ms_used`.
- Egenskapen `update_grid`. `api_test:fluid_pipe` har `update = { away = 10 }`. Test: `native/bench/update_grid_test.cpp` (batteri, kjede A → bånd → B → bånd → C, hvile og vekking). Benk: nettet 10,2 → 1,5 / 0,7 ms per simulert sekund for 1000 maskiner borte med `away` 5 / 30. Docs: [[docs/Oppdateringsprofiler|Oppdateringsprofiler]] «Nett og transport borte». **Ikke med:** signalnett og multiblokker i lange steg, `updates.set/request/info`, budsjett per addon. Ikke sett på PC.
- Ingen brudd for addoner som ikke har `update.away`.
## 1.68 (2026-12-10, punkt 129: prosjektiler, treffsoner og seter)
- **Prosjektiler:** `projectiles.spawn(x, y, z, vx, vy, vz [, options])` med `gravity`, `drag`, `life`, `owner`, `data`, `tag`, `blocks`, `entities`, `vehicles`, `fluids`, `ignore`, `only`, `pierce` og `look` (en effekt som spillet tegner langs banen). Motoren flytter det hvert tick og finner første treff på blokker, spillere, dyr og kjøretøy (én boks per subgrid). `projectiles.remove`, `projectiles.get`, `projectiles.list`. Hendelsene `projectile_hit` (`kind` `block`, `entity` med `zone` og `multiplier`, eller `vehicle`) og `projectile_expired` (`time`, `unloaded`), bare til addonen som skjøt. Motoren gjør ingen skade: addonen bruker `damage.deal`.
- **Treffsoner:** `register_hitzones(id, zones)` for et dyr eller `"player"` (bokser fra 0 til 1 i entitetens boks, med `multiplier`), `hitzones.get(id)`, `hitzones.at(entity, x, y, z)`. Spillets øyeblikksbilde av dyrene har nå `width`, `height` og `yaw`.
- **Seter:** `seats.sit(rider, target [, options])` på en blokk (også i et kjøretøy: blokker i subgridens ramme) eller på et dyr/en NPC, med `offset`, `tag` og `sneak_leaves`; svar `{ ok, reason }`. `seats.leave`, `seats.get`, `seats.riders`, `seats.list`. Hendelsene `seat_entered`, `seat_left` (`sneak`, `leave`, `moved`, `gone`, `target_gone`, `block_changed`) og `seat_input` (tastene til en spiller som sitter, bare til addonen som satte hen). Trenger `players.move` eller `mobs.control`.
- **`players.list` sier hvor spilleren ser:** `yaw`, `pitch`, `look = { x, y, z }` og `eye = { x, y, z }`, for å sikte.
- Egenskapene `projectiles`, `hitzones` og `seats`. Ingen ny protokoll: prosjektiler og seter går i `S_MOD_UI` (`proj_add`, `proj_remove`, `seat_set`, `seat_clear`) og tastene i `C_MOD_UI { seat = ... }`. `api_test` har `shots.lua` (`api_test_shoot`, `api_test_bounce`, `api_test_sit`, `api_test_ride`). Test: `native/bench/projectile_test.cpp`.
- Docs: [[docs/Prosjektiler-og-seter|Prosjektiler og seter]]. **Ikke med:** sitteanimasjon, stråler som treffer entiteter, treffsoner for spillerens eget slag, prosjektiler og seter som lagres med verdenen. Ikke sett i spillet på PC.
- Ingen brudd.

## 1.67 (2026-12-10, punkt 128: småverktøy)
- **Lese crafting-oppskrifter fra Lua:** `recipes.list([filter])`, `recipes.get(id)`, `recipes.for_item(item)`, `recipes.uses(item)`. Oppskriftene er de spillet bruker (basen, verktøyoppskriftene og alle addoners endringer), med sammenslåtte ingredienser, gjenstandene en `#merkelapp` dekker, mønster, stasjon, tid og `requires_unlock`. Filter på `type`, `station`, `mod`, `result`, `uses`, `unlock`, `search`, `max`. Spillet gir listen til motoren når oppskriftene er bygd (`ModHost.set_recipe_book`, også på dedikert server).
- **Tidtakere:** `timers.after(seconds [, name] [, data])`, `timers.every(...)`, `timers.cancel(id_or_name)`, `timers.list()` og hendelsen `timer { id, name, data, late, every }` (bare til addonen som laget den). Høyst 256 per addon; lagres ikke med verdenen.
- **`world.scan(x1, y1, z1, x2, y2, z2 [, options])`:** teller blokkene i en boks (høyst 65536), eventuelt bare `blocks` (id-er og `#merkelapper`), og lister posisjonene.
- **`world.raycast(x, y, z, dx, dy, dz [, options])`:** den første blokka en stråle treffer, med side, punkt og avstand. `max`, `fluids`, `ignore`, `only`.
- **Hendelsene `area_entered` og `area_left`** (`reason` `moved`, `removed` eller `gone`) for spillere og områdene fra `areas.*`, fem ganger i sekundet mens noen lytter.
- Egenskapene `recipe_book`, `timers`, `world_scan`, `raycast` og `area_presence`. `api_test` har `tools.lua` (`api_test_recipes`, `api_test_timer`, `api_test_scan`, `api_test_ray`, og beskjeder når du går inn og ut av en tomt). Test: `native/bench/tools_test.cpp`.
- Docs: [[docs/Smaaverktoy|Småverktøy]], [[docs/Crafting|Crafting]] «Lese oppskrifter fra Lua», [[docs/Omrader|Områder]]. **Ikke med:** tidtakere som overlever en omstart, stråler som treffer dyr og spillere, `area_entered` for dyr og NPC-er. Ikke sett i spillet på PC.
- Ingen brudd.

## 1.66 (2026-12-10, oppdateringsprofiler steg 3: maskiner, PLS og lagrede hold)
- **`update` på `register_machine`:** `{ away = sekunder, wake = true, max_dt = sekunder }`. En maskin i en chunk som bare et hold holder, regnes hvert `away`-te sekund (minst `rules.addons.updates.min_away`, strekkes når serveren ligger etter), og hvert steg regner hele tiden siden forrige. Produksjonen blir den samme som i full takt, bare grovere. `wake = true` (bare for maskiner uten strøm, signal og aksel) regner tiden en ulastet chunk var borte i ett steg når den lastes igjen; `max_dt` kutter. Maskiner i chunker nær en spiller går som før. Chunker med `wake`-maskiner får tidsstempel som de med `register_update`.
- **Flere sykluser per steg:** en maskin tar så mange sykluser per steg som `dt` rommer (før høyst fire). `machine_done` har et nytt felt `count`: syklusene av én oppskrift i et langt steg kommer som én hendelse (`cycles` er fortsatt maskinens sum).
- **`away_period` på `register_plc`** (0,2 til 3600 s, aldri raskere enn `period`): PLS-en kjører så sjelden mens bare et hold holder chunken. `inp.dt` sier som før hvor lenge siden forrige kjøring.
- **Lagrede hold:** `chunks.hold` lagres med verdenen (`holds.json` ved siden av addon-dataene, hvert halvminutt og når verdenen stopper) og tas opp igjen ved start, før `world_started`, gjennom samme budsjett. Fabrikken går av seg selv etter omstart. Samme navn bytter bare ut området; `chunks.release` fjerner holdet for godt. Regelen `rules.addons.chunks.persist: false` slår det av. Hold i en verden som ikke finnes enda (dimensjon), prøves tre ganger.
- Egenskapene `update_machines` og `persistent_holds`. Tester: `native/bench/update_machines_test.cpp`, `update_holds_test.cpp`; benken `update_profile_bench` har nye rader for maskiner i borte-profil. Ikke sett på PC. **Ikke med:** `updates.set/request/info`, budsjett per addon, lange steg for nett og transport (steg 4).

## 1.65 (2026-12-10, punkt 125: inventaret på dedikert server)
- **`inventory.*` på dedikert server:** `inventory.count`, `held`, `give`, `take`, `set_held_data`, `get_held_state` og `set_held_state` virker for alle spillerne, med verdens-klient-id-en (den i `players.list`). Serveren har en kopi av inventaret som klienten holder oppdatert; endringer gjøres hos klienten et øyeblikk senere. Ingen ny funksjon.
- **Gjenstandshendelsene på dedikert server:** `item_used`, `item_eaten`, `item_broke`, `item_crafted`, `item_picked_up`, `block_used`, `equipment_changed` og `player_died` kommer med riktig `player` (før kom de bare i enspiller, med `player = 1`). Serveren sjekker dem (kjente gjenstander, innen 16 blokker, høyst 20 i sekundet).
- **Handel og `deliver` mellom spillere:** `trade.request` mellom to spillere og med spillere på en dedikert server, alt eller ingenting (hver som gir, tar alt på én gang; sier én nei eller går, får de andre sitt tilbake). `deliver` i kontrakter blir oppfylt der.
- Protokoll 23 (`C_INVENTORY`, `C_ITEM_EVENT`, `S_INV_OP`, `C_INV_RESULT`). Regelen `mob_events: false` slår ikke lenger av broen på serveren, bare dyrehendelsene.
- Egenskapen `server_inventory`. `api_test` sier `"api": "1.65"` og har `serverinv.lua` (`api_test_inv`, `api_test_take_stone`, `api_test_held_mark`, `api_test_swap`). Tester: `game/tools/test_inventory_net.gd`, `tools/test_server_inventory.sh` (ekte server og to klienter, addonen `tests/fixtures/addons_mp/invtest`). Docs: [[docs/Flerspiller|Flerspiller]] «Inventaret på serveren». **Ikke med:** sikkerhet mot juks (klienten sier fortsatt hva hen har), opplåsinger i oppskrifter hos klienten i flerspiller. Ikke sett på PC.
- Spillversjonen sto på 1.63 selv om 1.64 under er skrevet; den er nå 1.65.

## 1.64 (2026-12-10, NPC-er borte)
- En NPC uten spiller nær roamer ikke. Gå- og bygge-jobbene (`npcs.move_to`, `npcs.build`) regnes i grove steg hvert 2. sekund, så arbeidere i holdte områder gjør jobben uten full simulering. Ingen ny funksjon eller hendelse; samme meldinger. Test: `game/tools/test_npc_away.gd`. Ikke sett på PC.

## 1.63 (2026-12-10, oppdateringsprofiler steg 2: fast takt og dyr borte)
- **`register_update({ block, near, away, wake, max_dt })`:** `near` (sekunder, 0 = hvert tikk) og `away` (sekunder, over 0) gir `block_update` med `reason = "interval"` og `mode = "near" | "away"`. `dt` er tiden siden blokka sist fikk en oppdatering, uansett grunn. *Borte* er en chunk som bare et hold holder, etter 10 s uten spiller. `wake = false` er lov sammen med `near` eller `away`.
- **Grenser og strekking:** `rules.addons.updates.min_away` (standard 1 s) og `away_ms` (standard 20). Er motoren bak, strekkes borte-intervallene (`stretch`) og hendelsen `updates_stretched { stretch, late }` kommer. `updates.limits()` og `updates.stats()` har nye felt (`min_away`, `away_ms`, `near_sent`, `away_sent`, `away_ms_used`, `stretch`, `late`, `cells_near`, `cells_away`).
- **Dyr borte:** et dyr uten spiller nær (holdt område, bare spillere i andre verdener, vedvarende dyr langt unna) roamer ikke. Hendelsen **`mob_away { uid, id, x, y, z, dt, age }`** kommer hvert 5. sekund (`rules.addons.chunks.mob_away_s`); `rules.addons.chunks.mob_away: false` gir de fulle stegene tilbake. `life.*` og `needs.*` går som før.
- Rettet: `[sim]`-linja i serverloggen viste alltid 0 lastede chunker; den har nå en dyrelinje (også i `/simstats`). Serveren har bildetak (`--maks-bilder`, standard 60).
- Egenskapen `update_intervals`. `api_test` sier `"api": "1.63"` (`api_test:herb`, `mob_away`). Tester: `native/bench/update_wake_test.cpp` (Step 2), `game/tools/test_held_mobs.gd` (Borte-modus). **Ikke med:** lagrede hold, `updates.set/request/info`, budsjett per addon. Ikke sett på PC.

## 1.62 (2026-12-10, punkt 120: handel med gjenstander, krav i oppskrifter og kontrakter i verden)
- **`trade.request(a, b, offer [, reason])`**: penger og gjenstander mellom to entiteter i én handel, alt eller ingenting. Skjer i neste tick: `before_trade` (kan stoppes), motoren holder pengene, spillet flytter gjenstandene (spillhandlingen `trade_items` og svaret `ModHost.item_op_result`), så `trade_done` eller `trade_failed` med `error`. `trade.pending()` lister det som venter. NPC-er og grupper har ikke inventar: det de gir, lages, det de får, forsvinner.
- **Kontraktsbetingelser motoren sjekker selv:** `kill` (dyr spilleren drepte), `mine` (blokker spilleren brøt), `craft` (gjenstander spilleren laget), `visit` (`at`, `radius`) og `deliver` (gjenstandene tas når kontrakten er ferdig; tilstanden `delivering` mens spillet tar dem).
- **`requires_unlock` i oppskrifter:** en opplåsing eller en liste med 1 til 8. Spillet viser oppskriften som «Låst: krever …» til spilleren har dem (`ModHost.get_unlocks`).
- Egenskapene `trade`, `contract_world` og `recipe_unlocks`. `api_test` sier `"api": "1.62"`, med `trade.lua` (`api_test_sell`, `api_test_trade_ruby`, `api_test_trade_list`, `api_test_world_quest`, oppskriften `api_test:deep_pick`). Test: `native/bench/trade_test.cpp`.
- Docs: [[docs/Valuta|Valuta]] «Handel med gjenstander», [[docs/Kontrakter|Kontrakter]] «Betingelser i verden», [[docs/Ferdigheter|Ferdigheter]] «Krav i oppskrifter», [[docs/Crafting|Crafting]]. **Ikke med:** gjenstander for andre enn den lokale spilleren (dedikert server, to spillere), stabler med data i handel, `kill` med merkelapper, ovnen sjekker ikke `requires_unlock`, ingen handelsskjerm (addonene lager vinduer). Ikke sett i spillet på PC.

## 1.61 (2026-12-10, punkt 118: dyr, NPC-er og gjenstander i andre verdener, og teleport på dedikert server)
- **Dyr, NPC-er og gjenstander bor i verdenen de settes ut i:** `mobs.spawn`, `npcs.create` og `items.drop` med `{ x, y, z, frame }` setter dem i den verdenen (før havnet de i hovedverdenen). De regnes på bare mens en spiller i samme verden er nær, de lagres med `frame`, og spillere ser, slår og plukker bare opp det som er i deres verden. `mob_spawned`, `mob_hurt`, `mob_killed`, `mob_think` og `npc_*` har `frame`, og `mobs.list` og `entities.*` sier hvilken verden dyret er i.
- **`players.teleport` virker på dedikert server**, også til en annen verden (protokoll 22, melding `S_TELEPORT`). Serveren husker hvilken verden hver spiller er i, sender bare dyr og gjenstander fra den verdenen, og været verdenen har.
- Egenskapen `entity_worlds`. `api_test` sier `"api": "1.61"`, med kommandoene `api_test_mars_life` og `api_test_mars_count` i `dimensions.lua`.
- Docs: [[docs/Dimensjoner|Dimensjoner]], «Dyr, NPC-er og gjenstander» og «På en dedikert server». **Ikke med:** holdte områder for dyr utenfor hovedverdenen, naturlig spawning i andre verdener, NPC-bygging i andre verdener, og å starte på nytt i verdenen en spiller logget av i. Ikke sett i spillet: se testrapporten i PR-en.

## 1.60 (2026-12-10, oppdateringsprofiler steg 0 og 1: tid borte, verdens klokke og måling)
- **`register_update({ block, wake, max_dt })` og hendelsen `block_update`:** en blokk får vite hvor lenge den har vært borte. Når en lagret chunk med blokka lastes igjen, får addonen som registrerte den `block_update` med `dt` (sekunder av verdens klokke), `inactive`, `reason` (`wake` eller `skip`) og `capped`. Motoren holder tiden, addonen har formelen. `near` og `away` (fast takt) avvises foreløpig og kommer i neste steg.
- **`updates.now()`, `updates.limits()`, `updates.stats()`:** verdens klokke (står når verdenen er pauset eller serveren er tom og pauset, felles for alle dimensjoner, lagres med verdenen), grensene og tellerne.
- **Søvn som `dt`:** natta som soves bort flytter klokka, og registrerte blokker får `block_update` med `reason = "skip"`. Regelen `rules.addons.updates.sleep_dt` (standard på) gjelder hele verdenen.
- **Taktene er innstillinger:** tikklengden og stegene til nett, maskiner, signaler, PLS, multiblokker, effekter og entiteter er flyttet fra konstanter til `rules.addons.sim` (standardene er som før: 0,1 / 0,5 / 0,5 / 0,2 / 0,2 / 0,2 / 0,5 / 1,0 s). Systemene får den virkelige steglengden.
- **Måling:** tellere per system (ms per simulert sekund), jukskommandoen `/simstats`, en `[sim]`-linje i serverloggen mens noe holdes, og benken `update_profile_bench`.
- I spillet: basens åker og bærbusker tar igjen tiden du var borte (`farming.gd`), også natta som soves bort. Regler `rules.addons.updates` (`enabled`, `sleep_dt`, `min_dt`, `max_dt`, `wake_ms`). Egenskapen `update_profiles`.
- Docs: [[docs/Oppdateringsprofiler|Oppdateringsprofiler]]. `api_test` sier `"api": "1.60"` og har `updates.lua` (`api_test_sprout`, `api_test_updates`). Tester `update_wake_test` og `test_away_growth.gd`. Svarer delvis på API-plan F59.
- Ikke med: fast takt nær og borte, lagrede hold, lange steg for maskiner, PLS, nett og transport (steg 2 til 4 i planen), chunker ingen har endret, og PC-måling av hva et hold koster.
- Ingen brudd: uten `register_update` og uten de nye reglene går alt i samme takt som før.
## 1.59 (2026-12-10, punkt 141: crafting-rutenettet er tilbake ved siden av listen)
- **Oppskriftstypene `shaped` og `shapeless`** i `register_recipe`, `replace_recipe` og `recipes.json`. `shaped`: `pattern` (1 til 3 rader av like lange tegn, mellomrom eller `.` = tom rute) og `key` (tegn -> gjenstand, `#merkelapp` eller `{ item }`). `shapeless`: `ingredients` (gjenstand, `#merkelapp` eller `{ item, count }`, til sammen høyst 9 ruter). Som `process` kan de ha `station`, `needs`, `tier`, `time` og `locked`; uten `station` er de for hånd hvis de får plass i 2 × 2 og ellers `base:workbench`. Før ble typene avvist.
- **I spillet:** 2 × 2 rutenett i inventaret (survival) og 3 × 3 ved arbeidsbenken og stasjoner, med resultatplass (bare oppskrifter uten `time`). Oppskriftslisten viser de samme oppskriftene med ingredienser. `tool_types.pattern` gir også rutenettmønster for verktøy. Egenskapen `crafting_grid`.
- Basen: planker, kvister, fakler, arbeidsbenk, kiste, ovn, stige, halvblokk av stein og primitiv øks er `shaped`/`shapeless`.
- Docs: [[docs/Crafting|Crafting]], «Rutenettet». `api_test` sier `"api": "1.59"` og har `grid.lua`. Svarer på punkt 141. **Ikke med:** å lese oppskrifter fra Lua (`recipes.list`), se hullet i [[docs/API-oversikt|API-oversikt]].
- Ingen brudd.

## 1.58 (2026-12-10, punkt 126: høyreklikk på en blokk)
- **Hendelsen `block_used`** `{ player, block, x, y, z, item }`: spilleren høyreklikket en blokk. Den kommer en gang per ny trykking (ikke mens knappen holdes), ikke når spilleren sniker (da bygger hun mot blokka), og før spillet åpner en skjerm eller setter en blokk. `block` er navnet (`"mymod:terminal"`), `item` det som er i hånden (`""` når tom). Hendelsen kommer for alle blokker, så lytteren sjekker `e.block`. Den kan ikke stoppe noe: bruk `before_item_use`, `before_station_open` og `before_container_open` til det. Slik låser en addon opp møbler, butikker og terminaler fra sin egen blokk, og åpner et vindu med `ui.open`.
- Egenskapen `block_use`. Gjelder bare spilleren på maskinen som kjører verdenen (som `item_used`); høyreklikk fra en klient på dedikert server er ikke koblet til ennå.
- `api_test` sier `"api": "1.58"` og har `blockuse.lua` (blokka `api_test:terminal`). Svarer på punkt 126 (API-hull 2 i `api-analyse-2026-12-09.md` i prosjektfilene).
- Ingen brudd.

## 1.57 (2026-12-09, punkt 131: byggehjelp, forhåndsvisning og autobygg)
- **`multiblock.plan(id, x, y, z [, { orientation, mirrored }])`:** alle cellene i en multiblokk slik mønsteret står når det er dreid og speilet, hver med blokka den vil ha, hva som står der nå og `state` (`ok`, `missing`, `wrong`, `unloaded`), pluss `needs` (det som må til for å bygge ferdig). Uten valg brukes varianten som passer best.
- **`build.preview(player, id, cells [, { seconds }])`:** viser en liste celler `{ x, y, z, block }` for én spiller som gjennomsiktige blokker i verden. Spillet skjuler celler der riktig blokk står og gjør celler røde der noe står i veien, uten klientkode i addonen. `build.clear_preview` og `build.previews`. Høyst 4096 celler per kall, 8 forhåndsvisninger per addon og spiller, 8192 celler per spiller.
- **`build.place(cells, { from, as, max })`:** autobygg. Setter cellene som mangler og tar blokkene fra en spillers inventar (`from = "player:1"`) eller et lager, én blokk ut for én blokk satt. Setter bare der det er tomt, sjekker områder som vokter `build`, og betaler aldri to ganger for samme celle. Trenger `world.edit` (og `players.items` når en spiller betaler).
- I spillet: `game/scripts/effects/build_ghost.gd` tegner forhåndsvisningen (`S_MOD_UI` har fått typene `ghost_set` og `ghost_remove`; ingen ny protokollversjon). Egenskapen `build_aid`.
- Docs: [[docs/Byggehjelp|Byggehjelp]]. `api_test` sier `"api": "1.57"` og har `build.lua` (`api_test_blueprint`, `api_test_build`, kranen `api_test:crane`). Tester `build_test` og `test_build_ghost.gd`. Svarer på behov 010 fra Nordic Ores, API-plan F18 og A04.
- Ikke med: spillerens inventar som kilde på dedikert server (kjent hull), retning på blokker i planen, forhåndsvisning som følger siktet av seg selv.
- Ingen brudd.

## 1.56 (2026-12-09, punkt 133: håndbryter på maskiner, Av har forrang)
- **`manual` i `machines.configure`:** `"off"`, `"auto"` (standard) eller `"on"`. `off` har forrang over alt automatisk: maskina står (`state` `off`, grunnen `manual_off`) uansett hva `enabled`, signalet, en PLS eller en annen addon sier. `on` kjører den uten å spørre `enabled` og signalet. `machines.info` har `manual`, og `tnx:machine` har fått feltet `manual`.
- **Bare eieren flytter bryteren:** `manual` kan bare settes av addonen som registrerte maskina, også gjennom `components.set_block`. Andre addons og automatikk bruker `enabled`.
- I spillet viser blokkskjermen «Slått av for hånd». Egenskapen `machine_manual`. Docs: [[docs/Maskiner-og-produksjon|Maskiner og produksjon]], «Håndbryter». `api_test` har `manual.lua` (`api_test_manual`). Test `machine_manual_test`. Svarer på behov 009 fra Nordic Ores, API-plan F43.
- Opprydding uten endring i oppførsel: `machine.cpp` er delt i steget (`machine.cpp`), kallene fra API-et (`machine_access.cpp`) og tilstanden de deler (`machine_state.h`).
- Ingen brudd: uten `manual` oppfører alle maskiner seg som før.

## 1.55 (2026-12-09, punkt 121: modeller som beveger seg, egne partikler og «avlastet»)
- **`model` i effekter:** `fx.set` og maskineffekter (`fx` i `register_machine`) kan ha én til fire deler som beveger seg: en `.glb` fra addonens `models/` som snurrer (`spin = { axis, rpm }`), går fram og tilbake (`slide = { axis, distance, seconds }`), svinger (`swing = { axis, degrees, seconds }`) eller spiller en animasjon fra fila (`animation`). Også `texture`, `speed`, `pivot`, `offset`, `turn`, `scale` og `follow_drive` (farten følger maskinens drivverk). Blokka er huset og står stille; delen tegnes for seg, beholder stillingen når tilstanden skifter, og farten endres mykt.
- **`register_particle(def)`:** addonens egen partikkeltype, brukt som `effect = "mymod:royk"`. Eget bilde (`texture`, `frames` for flere ruter), standardtall og oppførsel (`alpha`, `additive`, `drag`, `rotate`, `grow`, `area`). Høyst 32 per addon.
- **Avlastet:** maskiner har flagget `unloaded` (i `machines.info` og `tnx:machine`): `state` er `idle`, men drivverket leverer (akselen går, eller nettet inntil har noe å gi). `fx` kan ha tilstanden `unloaded`; uten den brukes effekten for `idle`.
- Motoren sjekker ved lasting at modellen, teksturen og partikkeltypen finnes. Høyst 48 modelldeler per skjerm. Innstillingen «Animasjon på blokker» stopper delene. Egenskapen `fx_models`. Validator: `F03` (modell, tekstur eller partikkeltype som ikke finnes), og `F01` dekker de nye feltene. Ingen ny protokollversjon (delene går i `fx_set` som før).
- Docs: [[docs/Effekter-fra-addons|Effekter fra addons]]. `api_test` sier `"api": "1.55"` og har `fxmodels.lua` (`api_test_fan`, `api_test_fx_model`, `api_test_fx_smoke`) med modeller og bilder fra `tools/lag_fx_eksempel.py`. Svarer på behov 012 fra Nordic Ores, API-plan F54 og F55.
- Ikke med: egne shadere, delene lyses ikke av blokklyset, en dreid maskinblokk er ikke en maskin (så `turn` settes for hånd), ingen hendelse når `unloaded` skifter.
- Ingen brudd. `machine_state_changed` er som før (avlastet er ikke en egen tilstand, så addoner som sammenligner med `"idle"` virker videre).

## 1.54 (2026-12-09, punkt 127: stabler beholder tilstanden gjennom lagre, nett og maskiner)
- **Stabelnøkkel:** en stabel med data (slitasje, kvalitet; `data` med typet tilstand under `state`) kjennes på id-en med dataene bak som fast JSON, for eksempel `mymod:bit{"state":{"mymod:wear":{"max":5,"used":3}}}`. `items.key(item [, data])`, `items.split_key(key)`, `items.key_state(key [, type])` og `items.key_with_state(key, type, values)`. Id + data høyst 200 byte.
- **Transport:** nøkkelen brukes der en id brukes (`transport.insert/extract/reserve/send`, `items` i transportoppdrag). Stabelen får sin egen plass i lageret, filtre går etter gjenstandens id, og den kommer ut med de samme dataene. `transport.contents` har `stacks` (`{ key, item, count, data }`). Bare gjenstandsressurser tar stabler med data.
- **Plasser i maskiner:** `slots = { tool = { accepts, capacity, port } }` i `register_machine` (høyst 8), `needs = { tool = 1 }` i `register_machine_recipe` (brukes ikke opp; tom plass gir grunnen `slot_empty`, også midt i en syklus), `machines.slot`, `machines.set_slot` (tillatelsen `world.edit`), `slots` i `machines.info` og `machines.types`. `machines.insert/extract` og `machines.drain` tar og gir nøkler. Ny komponenttype `tnx:machine_slots`. Et typet nett inntil maskina fyller (`port = "in"`, standard) eller tømmer (`"out"`) plassene selv.
- **I spillet:** kister ved porter sender stabler med data inn og ut av nettet, blokkskjermen viser tilstanden i navnet og plassene i en maskin, og «legg inn fra hånden» virker for stabler med data (`C_GRID_MOVE` kan ha `data`; ingen ny protokollversjon). `ModHost.stack_key`.
- Egenskapen `stack_state`. Docs: [[docs/Stabler-med-tilstand|Stabler med tilstand]]. `api_test` sier `"api": "1.54"` og har `stacks.lua` (`api_test_stacks`, boremaskinen `api_test:bore`). Svarer på behov 008 fra Nordic Ores, API-plan F17 og F33.
- Ikke med: tilstand i oppskrifter (krav og produkt), filter på tilstand, stabler med data i ovn og crafting.
- Ingen brudd. `tnx:grid_contents` har samme felt som før (`i0`..`i7` kan nå holde en nøkkel på inntil 200 byte).

## 1.53 (2026-12-09, punkt 119: lister og faner i vinduer)
- **`tabs`:** en rad med 2 til 8 faner (ett `tabs`-element per vindu). Elementer med `tab = "<id>"` vises bare på den fanen. Spilleren bytter fane uten å spørre serveren.
- **`list`:** en liste som ruller, med inntil 200 rader `{ id, text, args, item, count, note, color, enabled }`, `height`, `search` (søkefelt), `placeholder`, `value` (valgt rad) og `press` (et klikk gir `ui_action` med `row`). Høyst 400 rader per vindu. Søk, rulling, fane og felt blir stående når addonen åpner vinduet på nytt med nye rader.
- **`notify = true`** på et felt (`toggle`, `slider`, `choice`, `text`, `tabs`, `list`) gir den nye hendelsen `ui_changed` (`player, window, field, value, values`) når spilleren endrer det. Serveren sjekker verdien først.
- Høyst 96 elementer per vindu (48 før). Egenskapen `ui_lists`. Validator: `U03` (felt med `notify` uten noen som hører på `ui_changed`). Ingen ny protokollversjon (`C_MOD_UI` har fått `changed` og `row`).
- Docs: [[docs/Vinduer-fra-addons|Vinduer fra addons]]. `api_test` har `lists.lua` (`api_test_terminal`). Svarer på behov 009 fra Nordic Ores, API-plan F57.
- Ikke med: plasser man drar gjenstander i, ikoner og bilder, flere vinduer synlige samtidig.
- Ingen brudd.

## 1.52 (2026-12-09, punkt 134: verdens regler fra Lua, `settings_changed`, merkelapper i filtre)
- **`rules.get(name)` og `rules.all()`:** verdens regler slik spillet har dem (`mode`, `difficulty`, `keep_inventory`, `hardcore`, `cheats`, `mobs_passive`, `mobs_hostile`, `drops_max`, `sleep_share`, `spawn`, `seasons`, `season_days`). Bare mens en verden kjører. Egenskapen `world_rules`.
- **Hendelsen `settings_changed`** (`scope, changed, old`): `scope = "rules"` når en regel i verdenen endres mens den kjører (alle addoner), `scope = "settings"` når en av addonens egne innstillinger endres (bare den addonen; `settings.get` gir da den nye verdien).
- **`#merkelapp` i transportfiltre:** `filter = { "#mymod:gems" }` i `register_grid_node` og `transport.set_filter` slipper inn alle medlemmene (også merkelapper inni merkelapper, og medlemmer lagt til senere). Hver liste tar 24 oppføringer (8 før); `tnx:grid_filter` har `f0`..`f23`. Egenskapen `filter_tags`.
- Docs: [[docs/HUD-og-innstillinger|HUD og innstillinger]] og [[docs/Transport-i-nettet|Transport i nettet]]. `api_test` har `rules.lua` (`api_test_rules`). Svarer på behov 001 og 011 fra Nordic Ores, API-plan F05 og F35.
- Ingen brudd.

## 1.51 (2026-12-09, punkt 114: veipynt fra addons)
- **`register_road` / `roads` i `worldgen.json`** får pynt, alt valgfritt: `rail` (rekkverk på begge sider av brudekket), `pier` + `pier_every` (pilarer fra dekket ned til bakken), `lamp` + `lamp_post` + `lamp_every` + `lamp_height` + `lamp_side` (gatelys langs veien, på land og på bruer, begge sider eller én).
- Verden uten disse valgene gir samme terreng som før (veiblokkene er like). Pynten er uavhengig av chunkrekkefølge. Egenskapen `worldgen_road_decor`. Docs: [[docs/Moddutvikling|Moddutvikling]], «Veier og broer».
- Ikke med: buer og flytende øyer som terrengformer, pynt på veier fra `on_generate`-hooks. `api_test` sier `"api": "1.51"` og har `roads.lua` (`api_test:vei`).
- Ingen brudd.

## 1.50 (2026-12-09, punkt 93: livssyklus og mål for entiteter)
- **Livssyklus:** `register_life_cycle` (stadier med alder, levetid, fruktbare stadier, ventetid) og `life.start/stop/get/set_age/breed/types` for alle entiteter. Hendelsene `life_stage_changed`, `life_ended` og `life_bred`. Egenskapen `entity_life`. Tilstanden ligger som `tnx:life` på entiteten.
- **Målsett:** `register_goal_set` (regler `{ goal, when }` med betingelser på behov, hukommelse og stadium) og `goals.assign/unassign/get/evaluate/types`. Motoren regner ut målet hvert sekund og sier fra med `goal_changed`. Egenskapen `entity_goals`. Tilstanden ligger som `tnx:goals`.
- Ny tillatelse-kobling: `life.start/stop/set_age/breed` og `goals.assign/unassign` trenger `entities.edit`. Ingen ny nettmelding. `api_test` sier `"api": "1.50"` og har `life.lua` med `api_test_life`, `api_test_life_info`, `api_test_life_age` og `api_test_life_breed`. API-plan F28 og F29.
- Ingen brudd. (`register_behavior` er fortsatt dyrenes navn på atferd for `mob_think`; målsett er et eget, nytt begrep.)

## 1.48 (2026-12-09, punkt 110: drivverk for maskiner)
- **`drives`** i `register_machine` (i stedet for `power`): opptil 4 drifter per maskin, `{ id, kind = "grid", resource }` (blokka som forbruker i nettet) eller `{ id, kind = "shaft", rpm, torque, min_rpm }` (en mekanisk aksel). Maskinen bruker den første driften som har noe å gi, eller den som er valgt, og kan bytte midt i en syklus uten tap. API-plan A10, F38, R3-17, R5-13. Svarer på behov 006 fra Nordic Ores.
- **Turtall og moment:** `machines.configure(x, y, z, { rpm, torque, drive })`. Addonens eget akselnett gir tallene; motoren gjør dem om til fart (`min(1, rpm/nominell) * min(1, moment/nominelt)`) og effekt.
- **Målt forbruk:** `machines.info` har `drive = { active, selected, rpm, torque, power, load, energy, drives }` (effekt nå, last 0 til 1, energi over tid totalt og per drift). Ny komponenttype `tnx:machine_drive` (bare på maskiner med `drives`; lagres med verdenen). Ny hendelse `machine_drive_changed` (`x, y, z, machine, from, to`). `machines.types` har `drives`.
- Egenskapen `drive_train`. Ingen ny nettmelding. `api_test` sier `"api": "1.48"` og har `drive.lua` med `api_test_mill`, `api_test_shaft` og `api_test_drive`.
- Ingen brudd: `power = { resource }` virker som før (en nettdrift med id `grid`, uten `tnx:machine_drive`).

## 1.47 (2026-12-09, punkt 113: strukturer i huler og hvelv)
- **Struktur i hulrom:** `placement.where = "cave"` setter en struktur i et hulrom i grunnspillets tunneler og haller, på gulvet eller hengende fra taket (`cave = { surface, clear, fit, min_depth }`). Aldri i eller ved lava. Generatoren regner ut hulene fra samme støy som den hugger dem med, så strukturen planlegges uten å lage chunken. Huler fra `register_cave` ses ikke.
- **Hvelv:** en underjordisk struktur (`where = "underground"` eller `"cave"`) med `children` får rom på samme nivå, og `corridor = { width, height, lining, floor }` binder dem til hovedrommet. `entrances = { count, run, max_length, width, height, lining, floor, cap }` lager ramper opp til overflaten (valgfri `cap`-struktur ved åpningen). Uten `corridor` og `entrances` virker underjordiske strukturer som før.
- Verden uten disse valgene gir samme terreng som før. Egenskapen `worldgen_vaults`. Docs: [[docs/Hvelv-og-hulestrukturer|Hvelv og hulestrukturer]].
- Ingen brudd.

## 1.46 (2026-12-09, punkt 92: miljø som tjeneste)
- **Kalenderen** ([[docs/Miljo|Miljø som tjeneste]], API-plan F11): `calendar.get()` gir dag, år, klokke, årstid (med dag i årstiden og hvor langt den er kommet) og om det er natt. `calendar.set_time(hour)` og `calendar.set_speed(factor)` setter klokka eller farten (trenger `weather.control`). Hendelsene `day_changed` og `season_changed`. Klokke og årstid er felles for alle verdener.
- **Vinden:** `wind.get([frame])` (retning, styrke og fart; retningen er felles, styrken følger været i verdenen), `wind.at(x, y, z)` (med le), `wind.set({ strength, direction, seconds })` og `wind.clear()` tvinger vinden en stund (trenger `weather.control`, gjelder alle verdener). Serveren sender den tvungne styrken (`ws` i `S_WEATHER`, ingen ny protokollversjon: eldre klienter hopper over feltet).
- **Temperatur og fuktighet** (F12): `climate.at(x, y, z)` og `climate.temperature(x, y, z)` gir temperatur (biom, årstid og døgn, pluss varmekilder), fuktighet, biom, `sheltered` og `underground` for et sted, også på dedikert server og i andre verdener. `climate.add_source(id, x, y, z, { delta, radius, flat, seconds })`, `remove_source`, `clear_sources` og `sources` legger varme- og kuldekilder i verdenen (høyst 64 per addon, lagres ikke). Spillet selv lar ikke temperaturen gjøre noe: addonen bestemmer.
- **Eget klima per verden:** `register_dimension` tar `climate = { temperature, humidity }`, verdenens eget snitt (årstid og døgn kommer fortsatt oppå). Været og isen i spillet bruker det samme mens spilleren er der. `dimensions.info` har `climate`.
- Tallene for døgnsvingen står nå i `data/vaer.json` (`temperature_curve`), og kjernen får klimamodellen fra spillet; `weather.gd` og kjernen gir samme temperatur (testet).
- Egenskapen `environment`. `ModWorldAccess::terrain_at` (biom og bakkehøyde) er ny for tester som lager egen verden.
- **Validator:** ny kode `E01` (feil i valgene til `wind.set`, `climate.add_source`, `calendar.set_*` og `climate` i `register_dimension`).
- `api_test` sier `"api": "1.46"` og har `environment.lua` med kommandoene `api_test_env`, `api_test_env_time`, `api_test_env_wind`, `api_test_env_wind_clear`, `api_test_env_heat` og `api_test_env_heat_clear`.
- Ingen brudd.

## 1.45 (2026-12-09, punkt 112: huler fra addons)
- **`register_cave(definition)`** og `caves` i `worldgen.json` ([[docs/Huler-fra-addons|Huler fra addons]]): en deklarativ huletype med `shape` (`tunnel` eller `hall`), høyde (`y_min`, `y_max`, `min_depth`), form (`scale`, `squash`, `thickness`/`threshold`), `fill` (luft, vann, lava), `wall` og `wall_width` (foring), `biomes` og `except_biomes` (id-er eller #merkelapper) og `option` (et av/på-valg fra `world_options`, med `option_default`). Grunnspillets huler er uendret; addon-huler kommer i tillegg og lages bare i nytt terreng.
- Egenskapen `worldgen_caves`. Ingen ny nettmelding og ingen ny GENERATOR_VERSION (en verden uten addon-huler er lik som før, hash `ac04f1f95f3c575c`). `api_test` sier `"api": "1.45"` og har `caves.lua` (hulen `api_test:grotte`, av/på med verdensvalget `caves`).
- En verden har plass til 8 addon-huler; flere utelates med advarsel. Ingen brudd.

## 1.43 (2026-12-09, punkt 109: universelle maskiner)
- **Buffergrupper:** `register_machine` tar `groups = { [id] = kapasitet }`, og en buffer kan settes i en gruppe (`group`). Medlemmene har hver sin buffer, men deler plassen. En oppskrift kan ta fra gruppa (`inputs = { [gruppe-id] = n }`): motoren tar fra medlemmene i rekkefølge og husker hva den tok (`taken` i `tnx:machine`), så drain og oppskriftsbytte gir tingene tilbake som det de var. API-plan F35, F43, R5-12. Svarer på behov 005 fra Nordic Ores.
- **Port per buffer:** `{ capacity, port = "in"|"out"|"both"|"none" }` bestemmer hva en buffer er for nettet, trakter og spilleren, uten å gå veien om oppskriftene (F37). `role` i `machines.info` og i nettkatalogen følger den.
- **Reservert utgangsplass:** en syklus som går, holder av plass til outputene sine (`reserved` per buffer i `machines.info`). `machines.insert`, nettet og spilleren kan ikke fylle den, så en syklus ikke blir blokkert midt i. Før kunne en insert fylle utgangen, og syklusen ble stående på 100 %.
- **Flere buffere:** opptil 32 per maskin (var 16). `tnx:machine_buffers` har `b0` til `b31`; `tnx:machine` har et nytt felt `taken` (tekst). `machines.types` har `groups`; `machines.info` har `groups`, `group` og `reserved`.
- Egenskapen `universal_machines`. Ingen ny nettmelding. `api_test` sier `"api": "1.43"` og har `universal.lua` med kommandoen `api_test_forge`.
- Ingen brudd. Merk: en insert i en output-buffer midt i en syklus kan nå få mindre plass enn før (plassen er holdt av).

## 1.42 (2026-12-09, punkt 116: J-skjermen ut av core)
- **Elementet `map` i vinduer** ([[docs/Vinduer-fra-addons|Vinduer fra addons]]): et kart sett ovenfra med `center`, `radius`, `size` og `markers` (`x`, `z`, `text`, `color`, `shape`). Egenskapen `ui_map`. Validatoren (`U01`) kjenner `map`.
- **`register_key` og hendelsen `key_pressed`** ([[docs/Taster-fra-addons|Taster fra addons]]): en addon ber om en tast som kommer i Innstillinger → Kontroller (gruppen «Fra addons»). Egenskapen `addon_keys`. Nettprotokollen er 21: `C_MOD_UI` kan være `{ key = "mod:id" }`.
- **Kart, oppdrag og lommebok: ingen skjerm i spillet** ([[docs/Kart|Kart]], «Skjerm for kart, oppdrag og lommebok»; en addon `social` var med en kort tid, men er fjernet fra repoet). Spillkjernen har ikke lenger egen J-skjerm: `C_SOCIAL`/`S_SOCIAL`, `ModHost.social_view` og `social_accept` er fjernet. Dataene er de samme som før i Lua (`map.visible`, `contracts.list`, `economy.balances`, `contracts.accept`).
- Ingen brudd for addons. Tasten J er ikke bundet til noe i basen.

## Uten ny versjon (2026-12-09, punkt 104: skjermer for kart, oppdrag og lommebok)
- Ingen ny Lua-funksjon. Spillet tegnet markørene, oppdragene og lommeboka til spilleren (fjernet i 1.42, se over; en addon må lage skjermen).
- **Rettet:** `npcs.order` sjekker nå relasjonen `tnx:owner` (`entities.set_owner`) før NPC-ens eier-tekst. Eier en annen NPC-en etter relasjonen, avvises bestillingen (`not_owner`).

## 1.41 (2026-12-09, punkt 108: trygg demontering av maskiner)
- **`machines.drain(x, y, z)`** ([[docs/Maskiner-og-produksjon|Maskiner og produksjon]], API-plan F18/F43, R2-09, T04): gir alt maskina holder, bufferne og inputene til syklusen som går (de lå skjult), som `{ items = { [id] = mengde }, cancelled = oppskrift }`, og avbryter syklusen. Trenger `world.edit`. Svarer på behov 004 fra Nordic Ores.
- **Før-hendelsen `before_machine_remove`** (`x, y, z, machine, new, player`): kommer rett før en maskinblokk brytes eller byttes av en spiller eller serveren, etter områder og `before_block_change`. Addonen henter tingene med `machines.drain`, eller svarer `false` for å beholde maskina. Trenger `events.cancel`. Ikke for blokker motoren flytter (`world.move_region`, subgrids) og ikke for delene av en multiblokk.
- **Oppskriftsbytte gir tilbake:** `machines.configure` med en annen oppskrift enn den syklusen som går, avbryter syklusen og legger inputene tilbake i bufferne. Har bufferen ikke plass, feiler kallet og ingenting endres (bruk `machines.drain`). Før fortsatte den gamle syklusen til den var ferdig, og valget gjaldt først etterpå.
- Egenskapen `safe_dismantle`. Ingen ny nettmelding. `api_test` sier `"api": "1.41"` og har kommandoene `api_test_drain` og `api_test_recipe` og en `before_machine_remove`-lytter.
- Ingen brudd, bortsett fra at et oppskriftsbytte midt i en syklus nå avbryter den.

## 1.40 (2026-12-09, punkt 107: maskinell graving)
- **Graving med utbytte** ([[docs/Maskinell-graving|Maskinell graving]], API-plan F41/M05, R5-17): `world.dig(x, y, z, { into, tool, tier, as, tag })` bryter blokka og gir utbyttet (`drops` i blokkdataene, samme regler som for spilleren) til et lager, en ventil eller en maskinbuffer (`into = { x, y, z }`), eller legger det på bakken (`into = "drop"`). Får ikke alt plass, blir blokka stående og ingenting endres (`no_room`). Svarer på behov 003 fra Nordic Ores.
- `world.can_dig` gir samme svar uten å endre noe. Svarene: `unloaded`, `air`, `unbreakable` (hardhet under 0), `wrong_tool` (feil verktøy eller for lavt nivå), `protected`, `busy`, `no_storage`, `no_room`.
- **Områder:** et område som vokter `break` stopper gravingen, med mindre entiteten i `as` (eieren av boret) har rettigheten.
- **Atomisk:** utbyttet trekkes og plassen sjekkes når addonen kaller (også mot andre graverier i samme tikk); serveren fjerner blokka i neste tikk bare hvis den fortsatt er den samme og ingen `before_block_change` stopper den, og først da kommer tingene i lageret. Hendelsene `dig_done` og `dig_failed`.
- Egenskapen `digging`. `world.dig` trenger `world.edit` (ingen ny tillatelse). Ingen ny nettmelding.
- Motoren kjenner nå `hardness`, `tool`, `tier` og `drops` for hver blokk (C++-registeret), lest fra samme blokkdefinisjon som spillet bruker.
- **Validator:** ny kode `G01` (feil i valgene til `world.dig`/`world.can_dig`).
- `api_test` sier `"api": "1.40"` og har `dig.lua` med kommandoen `api_test_dig` (et bor som graver ned og fyller en kasse).
- Ingen brudd.

## 1.39 (2026-12-09, punkt 91: væsker, tanker, trykk og gass)
- **Væsketyper** ([[docs/Væsker-og-gass|Væsker og gass]]): felles id-er for samme væske. Standardtypene `tnx:water`, `tnx:lava`, `tnx:oil`, `tnx:steam`, `tnx:air`, `tnx:oxygen`, `tnx:hydrogen` og `tnx:natural_gas`. `register_fluid` tar `phase` (`liquid`/`gas`; en gass får ingen blokker), `density`, `properties` (addonens egne egenskaper) og `fluid_type` (blokkene er verdensformen til en type som finnes). Basens vann og lava har `fluid_type` i `blocks.json`. `fluids.get` og `fluids.list`.
- **Gass:** ressurstypen `kind = "gas"` (alltid typet). Gassnett tar bare gasser, typede væskenett ingen gass.
- **Verden og tank:** `intake` og `outlet` på et lager i en typet væskeressurs henter kildeblokker fra verden (den øverste i væsken det treffer, høyst 64 celler, når 8 blokker ut gjennom luft) eller setter dem ut (i den laveste ledige cellen). 1 kildeblokk = 1 m3. For hånd: `fluids.at`, `fluids.take`, `fluids.place` (de to siste trenger `world.edit`). Svarer på behov 007 fra Nordic Ores.
- **Trykk (kPa)** i typede væske- og gassnett: `pressure` på lager (trykket når fullt), ventil (fyller til) og kilde, `min_pressure` på forbruker, `max_pressure` på rør og hendelsen `grid_overpressure`. `grid.info` gir `network.pressure` og `network.fill`, `transport.contents` gir `pressure`.
- Egenskapen `fluids`. Ingen ny tillatelse, ingen ny nettmelding.
- **Validator:** nye koder `V01` (feil i `register_fluid`, `intake`/`outlet`, gass med `typed = false`) og `V02` (egen id for en vanlig væske der det finnes en standardtype).
- `api_test` sier `"api": "1.39"` og har `fluids.lua` med pumpe, tank, utløp, gass med kompressor, brenner og et rør som ryker, og kommandoene `api_test_fluid`, `api_test_fluid_take` og `api_test_fluid_place`.
- Ingen brudd: typede væskenett tar fortsatt id-er som ikke er registrert (som væske).

## 1.38 (2026-12-09, punkt 89: effekter, lys og posisjonslyd fra addons)
- **Effekter** ([[docs/Effekter-fra-addons|Effekter fra addons]]): `fx.play(x, y, z, def)` (én gang), `fx.set(id, x, y, z, def)` (blir stående, kan følge en entitet med `follow`), `fx.remove`, `fx.clear` og `fx.list`. En beskrivelse har partikler (`effect`: sparks, flame, bubbles, splash, mist, dust, chips, med `amount`, `color`, `end_color`, `lifetime`, `speed`, `spread`, `size`, `gravity`, `offset`), en lyd (`sound`, `volume`; i løkke i `fx.set`) og et lys (`light` med `color`, `energy`, `range`, `flicker`). Hos alle spillere i nærheten (`range`, 4 til 96 blokker), også på dedikert server.
- **Maskiner:** `register_machine` tar `fx = { <tilstand> = def }`. Effekten startes og byttes når maskinen skifter tilstand (off, unformed, idle, working, blocked, unpowered) og fjernes når blokken er borte. Svarer på behov 012 fra Nordic Ores (effekter styrt av maskintilstand).
- **Kvoter:** per addon 32 effekter fra `fx.set`, 256 fra maskiner og 8 `fx.play` per tiendedels sekund; på skjermen høyst 96 effekter, 8 lys og 8 lydløkker. Samme `fx.set` to ganger sendes ikke på nytt, og en spiller som kommer til får det som går.
- `play_sound` med sted virker nå også på en dedikert server (lyden går til alle spillere).
- Egenskapen `fx`. Ingen ny tillatelse.
- **Nett:** protokoll 18. `S_MOD_UI` kan ha `fx_play`, `fx_set` og `fx_remove`.
- **Validator:** nye koder `F01` (feil i en effektbeskrivelse) og `F02` (lyden finnes ikke i addonens `sounds.json`).
- `api_test` sier `"api": "1.38"`, har kommandoene `api_test_fx`, `api_test_fx_fire`, `api_test_fx_follow` og `api_test_fx_clear` (`fx.lua`) og effekter på knuseren. Ny eksempel-addon `glodovn`.
- Ingen brudd.

## 1.37 (2026-12-09, punkt 90: eierskap, roller og områder)
- **Områder** ([[docs/Omrader|Områder]]): `areas.create`, `update`, `remove`, `set_owner`, `set_role`, `get`, `list`, `at`, `can` og `rights`. Et område er en boks (`from`, `to`, med ramme) som en entitet eier, med roller (`owner`, `member`, `guest` og egne), `members`, `everyone`, `protect` og `priority`. Det innerste området som vokter en rettighet bestemmer.
- **Motoren håndhever** rettighetene `build`, `break`, `use`, `harvest` og `open` for spillere, før noen addon spørres: `before_block_change`, `before_door_toggle`, `before_harvest`, `before_station_open`, `before_container_open` og `before_block_state_change`. Egne rettigheter (`"mymod:sell"`) besvares av `areas.can`.
- Hendelsene `area_changed` og `area_denied`. Egenskapen `areas`. Skrivende kall trenger `entities.edit` (ingen ny tillatelse). Områdene lagres med verdenen (`entities.json`, nøkkelen `areas`).
- **Validator:** ny kode `O01` (feil i `areas.create` og `areas.update`).
- `api_test` sier `"api": "1.37"` og har kommandoene `api_test_claim`, `api_test_unclaim`, `api_test_area_member`, `api_test_area_guest` og `api_test_area_info` (`areas.lua`).
- Ingen brudd: uten områder spør ikke motoren om noe.

## 1.36 (2026-12-09, punkt 88 del 2: vinduer fra addons)
- **Vinduer** ([[docs/Vinduer-fra-addons|Vinduer fra addons]]): `ui.open(player, id, definition)`, `ui.close`, `ui.list` og `ui.values`. Et vindu har overskrift og inntil 48 elementer: `label` (tekst), `button`, `toggle`, `slider`, `choice`, `text` (tekstfelt) og `item` (gjenstandsplass). Samme id byttes ut, og felt addonen gir samme verdi som sist beholder det spilleren har skrevet. Høyst 4 vinduer per addon og spiller.
- Hendelsene `ui_action` (`player, window, button, values, closed`) og `ui_closed` (`player, window, values, reason`). Bare addonen som eier vinduet får dem, og spillet kan ikke sende dem med `emit_event`.
- **Serveren styrer:** den husker hvert åpne vindu og sjekker svaret: bare knapper som finnes og er på, bare verdier for vinduets felt, glidere innenfor grensene og på trinnene, valg blant alternativene, tekst uten kontrolltegn og ikke lenger enn `max_length`. En glider med hele trinn gir hele tall.
- Egenskapen `ui_windows`. Ingen ny tillatelse.
- **Spillet:** vinduet tegnes av `game/ui/addon_window.gd` (i PlayerHud). Ett vindu vises om gangen (det nyeste); det venter hvis en annen meny er åpen, og lukkes med Esc, krysset eller når spilleren dør.
- **Nett:** protokoll 17. Ny melding `C_MOD_UI` (svaret fra klienten), og `S_MOD_UI` kan ha `ui_open` og `ui_close`.
- **Validator:** nye koder `U01` (feil i `widgets`) og `U02` (vinduer uten `ui_action`).
- `api_test` sier `"api": "1.36"` og har kommandoene `api_test_window` og `api_test_window_close` (`window.lua`). Ny eksempel-addon `byttebod`.
- Ingen brudd.

## 1.35 (2026-12-09, punkt 97: rester fra punkt 80)
- `entities.get('player:N')` har `health`, `max_health`, `hunger` og `max_hunger` også på dedikert server. Klienten eier kroppen, så tallene er det den sist sendte med spillerdataene (høyst fem sekunder gamle).
- En NPC-eier satt med `npcs.create(..., owner)` vises som `owner` i `entities.get` og `entities.owner` når ingen `tnx:owner`-relasjon finnes (`"2"` blir `player:2`). En relasjon vinner.
- Dyr lagres med fast `uid` (i `mobs` i world.json), så `mob:42` er det samme dyret etter omstart. Det addoner skrev om et dyr med `entities.*` (tilstand, eier, relasjoner) lagres derfor nå også. Dyr som ikke ble lagret (over taket) mister tilstanden.
- Ingen brudd.

## 1.34 (2026-12-09, punkt 100: merkelapper i Lua)
- `world.has_tag(id, tag)`: sant hvis blokk- eller gjenstand-id-en er med i merkelappen (`"#base:logs"` eller `"base:logs"`), også gjennom `#merkelapper` inni merkelapper. Leser basens `tags.json` og alt addoner la til med `add_to_tag`/`tags.json`. Virker alltid (også på klienten). Ingen ny tillatelse.
- Bruk: en rute- eller klatre-addon kan sjekke `has_tag(tnx.world.get_block(x, y, z), "#base:logs")` i stedet for å liste alle tresorter selv.
- Ingen brudd.

## 1.33 (2026-12-09, punkt 88 del 1: innstillinger og HUD fra addons)
- **Innstillinger per addon** ([[docs/HUD-og-innstillinger|HUD og innstillinger]]): `settings.get(id)` og `settings.all()` leser addonens egne innstillinger fra `settings` (Addons-skjermen) og `world_options` («Opprett verden») i `mod.json`. Verdien rettes opp mot skjemaet (toggle, slider, choice), og uten valg gis `default`. Virker både ved lasting og med verden. Skjemaet leses nå også av motoren: ugyldige rader gir en advarsel i loggen.
- **HUD-elementer:** `hud.set(player, id, definition)`, `hud.remove`, `hud.clear` og `hud.list`. Tekst eller stolpe i sju faste plasser, med farge, rekkefølge og tid. Høyst 16 per addon og spiller, og et kall som er likt det spilleren alt ser, sendes ikke.
- Egenskapene `addon_settings` og `hud`. Ingen ny tillatelse.
- **Spillet:** HUD-ene tegnes av `game/ui/addon_hud.gd`; innstillingen *Vis HUD fra addons* (Skjerm) skjuler dem.
- **Nett:** protokoll 16. Ny melding `S_MOD_UI` med HUD-elementer og beskjeder til én spiller, så `players.message` virker nå også på en dedikert server.
- **Validator:** nye koder `M14` (skjemaet), `M15` (`settings.get` med ukjent id), `H01` (feil i `hud.set`) og `S04` (manglende tekst til en innstilling).
- `api_test` sier `"api": "1.33"`, har innstillinger i begge lister og kommandoene `api_test_hud`, `api_test_hud_clear` og `api_test_settings` (`ui.lua`). Ny eksempel-addon `statuslinje`.
- Ingen brudd.

## 1.32 (2026-12-09, verdener og subgrids steg 5: kjøretøy med eget rutenett)
- **Subgrids** ([[docs/Subgrids|Subgrids]]): `subgrids.assemble`, `disassemble`, `move_to`, `move_by`, `turn`, `stop`, `set_collide`, `get`, `list`, `to_world`, `to_local`. Et kjøretøy er en egen ramme (fra 1000000) med lokale koordinater, og glir og dreier i alle vinkler. Kollisjon er én boks rundt hele kjøretøyet.
- Hendelsene `subgrid_assembled`, `subgrid_disassembled`, `subgrid_arrived` og `subgrid_stopped`. Egenskapen `subgrids`. Skrivende funksjoner trenger `world.edit`.
- Nett, signaler, maskiner, PLS, multiblokker, transport og transportoppdrag følger blokkene inn i kjøretøyet og ut igjen.
- **Spillet:** kjøretøyet tegnes jevnt (bare transformen flyttes), passasjerer følger med og dreies, spilleren kan grave og bygge i det.
- **Nett:** protokoll 15. `frame` i hodet på alle meldinger fra serveren, nye meldinger `SubgridPose` og `SubgridGone`.
- `api_test` sier `"api": "1.32"` og har `subgrids.lua` med `api_test_vehicle`, `api_test_vehicle_place`, `api_test_vehicle_stop` og `api_test_vehicle_info`.
- Ingen brudd.

## 1.31 (2026-12-08, verdener og subgrids steg 4: dimensjoner)
- **Flere verdener** ([[docs/Dimensjoner|Dimensjoner]]): `register_dimension(id, def)` (registreringsfasen) lager en ny verden med egen generator (`"normal"` eller `"flat"` med `layers`), `biome`, `sea_level`, `sky`, `gravity`, `weather` (tillatte værtyper) og `label`. Hver verden får en ramme (1, 2, …) som lagres i `world.json`.
- **Vær per verden:** alle verdener deler klokke, årstid og værsystem, men hver har sitt eget aktive vær blant de tillatte typene. `dimensions.allow_weather(dimension, weather)` lar en annen addon legge til en værtype. `weather.get([frame])` og `weather.set(id [, seconds [, frame]])`; `weather.set` returnerer `false` når verdenen ikke tillater typen. `weather_changed` har `frame`.
- **Oppslag:** `dimensions.list()`, `dimensions.info(id | frame)` (ramme 0 er `"tnx:main"`), `dimensions.frame(id)`.
- **Reise:** `players.teleport` med en posisjon som har `frame` flytter spilleren til den verdenen (enspiller og vert). Spillet bruker verdenens tyngde og vær.
- Egenskapen `dimensions`. Ny eksempel-addon `mars`; `api_test` sier `"api": "1.31"` og har `api_test:mars` med kommandoene `api_test_mars`, `api_test_home` og `api_test_storm`.
- **Nett:** protokoll 14. Ny melding `ServerMessage::Type::FrameChanged` (`S_FRAME`): klienten glemmer chunkene sine og er i en ny ramme.
- Ingen brudd.

## 1.30 (2026-12-08, verdener og subgrids steg 3: heis og tog)
- **Strukturer som flytter seg ett blokksteg** ([[docs/Heis-og-tog|Heis og tog]]): `world.move_region(x1, y1, z1, x2, y2, z2, dx, dy, dz [, tag])` flytter alle blokkene i en boks (ikke luft og væsker) ett steg på én akse, med komponenttilstanden. `world.can_move_region` sjekker uten å flytte. Hendelsen `region_moved` når serveren har gjort det (eller ikke kunne). Hjørnene kan gis som tabeller med `frame`. Grenser: 64 i hver retning, 32 768 celler, 4 096 blokker. Boksen flyttes hel: cellene den flytter seg inn i, må være fri for blokker (`blocked`).
- **Det motoren husker per blokk følger med:** nett og lagre, signaler og maskiner (leser den flyttede tilstanden), PLS-programmer, multiblokker, transportreservasjoner, overføringer og transportoppdrag.
- **Spillet:** spillere, dyr, NPC-er og gjenstander på eller i strukturen flyttes med (`game/scripts/region_riders.gd`), og kameraet glir. I flerspiller sender serveren `S_REGION_MOVED` (protokoll 13).
- Tillatelsen `world.edit` gjelder `move_region`. Egenskapen `moving_structures`. Ny eksempel-addon `heis`; `api_test` sier `"api": "1.30"` og har `api_test_lift`, `api_test_train` og `api_test_stop`.
- Ingen brudd. Ny intern kommando `ClientCommand::Type::MoveRegion` i `protocol.h` (bare fra serverens egen side, aldri fra en klient).

## 1.29 (2026-12-08, verdener og subgrids steg 1)
- **Rammer i posisjoner** ([[docs/Dimensjoner|Dimensjoner]] og [[docs/Subgrids|Subgrids]]): en posisjon er `(frame, x, y, z)`, og ramme 0 er hovedverdenen. Bare ramme 0 finnes ennå, så ingenting oppfører seg annerledes.
- **Tabellform overalt:** alle de ca. 40 funksjonene som tar `x, y, z` (`world.*`, `components.get_block/set_block`, `grid.info`, `machines.*`, `multiblock.info/check`, `signal.*`, `transport.*`, `plc.*`, `items.drop`, `mobs.spawn`, `npcs.*`, `players.teleport`, `play_sound`, `chunks.hold/is_loaded`) tar også én tabell `{ x, y, z [, frame] }` på samme plass, lest av én felles leser (`native/src/core/mod/base/pos_arg.h`). En ramme som ikke finnes, gir en feil. Transportordre, oppdrag og `near` i `entities.list` og `map.markers` tar `frame` også.
- **`frame` i svar og hendelser:** alle hendelser og svar med en blokkposisjon har `frame` (også hendelser fra spillet, der `frame = 0` legges til). `players.list` og `entities.get` har spillerens `frame`, `chunks.list` har holdets `frame`.
- **Gamle addons:** en addon der `"api"` starter under 1.29 får bare hendelser fra ramme 0 (kompatibilitetsregel 3 i planen). Egenskapen `frames`.
- **Lagring:** `transport.json`, `plc.json` og kartmarkørene skriver `frame` (i lister bare når den ikke er 0) og leser manglende `frame` som 0.
- **Motoren:** `BlockPos` har `frame` (med i `==`, `<` og hash; `offset` beholder den). `ModWorldAccess` og `WorldListener` tar `BlockPos`, `WorldServer` kjenner sin egen ramme (`set_frame`, standard 0) og avviser kommandoer for andre rammer. `ModAction` har `frame` (spillet får `frame` i handlingen).
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen ny tillatelse, ingen GDScript-endring. `api_test` sier nå `"api": "1.29"` og har kommandoen `api_test_frame`.

## 1.28 (2026-12-08, punkt 80 del 7)
- **Behov og hukommelse per entitet** (API-plan F28, F29): `register_need` (`min`, `max`, `start`, `decay`, `low`, `name_key`), `needs.types`, `get`, `list`, `set`, `add`, `remove`, `memory.remember`, `recall`, `forget`, `list`, og hendelsene `need_low` og `need_ok`. Behovene synker med `decay` hvert sekund. Hukommelse kan ha en tid for å glemme. Egenskapene `needs` og `entity_memory`. Se [[docs/Behov-og-hukommelse|Behov og hukommelse]].
- Lagres som entitetstilstand under motorens typer `tnx:needs` og `tnx:memory` (i `entities.json`).
- Skriving trenger `entities.edit` (ingen ny tillatelse).
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen GDScript-endring.

## 1.27 (2026-12-08, punkt 80 del 6)
- **Hendelsene `entity_appeared` og `entity_left`** (API-plan F27): én gang i sekundet ser motoren hvilke spillere, NPC-er og dyr som har kommet eller gått siden sist. Egenskapen `entity_lifecycle`. Se [[docs/Entiteter|Entiteter]].
- `entities.get` for en spiller har `health`, `max_health`, `hunger` og `max_hunger` når spillet sender dem (enspiller og vert; ikke dedikert server ennå). Egenskapen `player_vitals`.
- Spillet: `mod_bridge.gd` legger helse og sult i øyeblikksbildet.
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen ny tillatelse.

## 1.26 (2026-12-08, punkt 80 del 5)
- **Kartmarkører** (API-plan F58): `map.add_marker`, `update_marker`, `remove_marker`, `get`, `markers`, `visible`, og hendelsen `map_marker_changed`. En markør eies av en entitet, har en `BlockPos` (med `frame`, alltid 0), lag, tekst, ikon, farge og synlighet (`owner` eller `all`). `map.visible(player)` gir det spilleren får se: sine egne, gruppenes og det den eier. Markører til en eier som er borte, fjernes. Egenskapen `map_markers`. Se [[docs/Kart|Kart]].
- Lagres med verdenen i `entities.json` (under `markers`).
- Skriving trenger `entities.edit` (ingen ny tillatelse).
- Spillet tegner ikke markørene ennå. Ingen brudd, ingen ny kommando i `protocol.h`, ingen GDScript-endring.

## 1.25 (2026-12-08, punkt 80 del 4)
- **Kontrakter og oppdrag** (API-plan F53): `contracts.offer`, `accept`, `progress`, `cancel`, `get`, `list`, og hendelsene `contract_offered`, `contract_accepted`, `contract_done` og `contract_failed`. Betingelser som data (`counter`, `skill`, `unlock`, `balance`), belønning i penger, erfaring og opplåsinger, frist. Pengene holdes av motoren til kontrakten er ferdig eller feiler. Egenskapen `contracts`. Se [[docs/Kontrakter|Kontrakter]].
- Lagres med verdenen i `entities.json` (under `contracts`).
- Skriving trenger `entities.edit`; penger i belønningen trenger også `economy.edit` (ingen ny tillatelse).
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen GDScript-endring.

## 1.24 (2026-12-08, punkt 80 del 3)
- **Valuta og kontoer** (API-plan F52, F51): `register_currency` (`decimals`, `max`, `name_key`, `symbol`), `economy.currencies`, `balance`, `balances`, `give`, `take`, `transfer`, `exchange` (flere valutaer begge veier i én operasjon), og hendelsen `balance_changed`. Alle entiteter (også grupper) har kontoer. Alt eller ingenting: en konto går aldri under 0 eller over `max`. Egenskapen `economy`. Se [[docs/Valuta|Valuta]].
- Saldoene lagres som entitetstilstand under motorens type `tnx:wallet` (i `entities.json`).
- Ny tillatelse `economy.edit` for `give`, `take`, `transfer` og `exchange`. Addoner uten `permissions`-liste har den som før; en addon med liste må føre den opp.
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen GDScript-endring.

## 1.23 (2026-12-08, punkt 80 del 2)
- **Ferdigheter, erfaring og opplåsing** (API-plan F32): `register_skill` (`max_level`, `xp_per_level`, `growth`, `name_key`), `register_unlock` (`skills`, `unlocks`, `name_key`), `skills.get`, `list`, `add_xp`, `set_level`, `has`, `can_unlock`, `unlock`, `forget`, `unlocks`, `types`, `unlock_types`, og hendelsene `skill_level_changed`, `unlocked` og `unlock_removed`. Alle entiteter (også grupper) kan ha dem. Egenskapen `skills`. Se [[docs/Ferdigheter|Ferdigheter]].
- Lagres som entitetstilstand under motorens typer `tnx:skills` og `tnx:unlocks` (i `entities.json`); `entities.set_state` kan ikke skrive dem.
- Skriving trenger `entities.edit` (ingen ny tillatelse).
- Ingen brudd, ingen ny kommando i `protocol.h`, ingen GDScript-endring.

## 1.22 (2026-12-08, punkt 80)
- **Felles entitetsmodell** (API-plan F27 og F31): spillere, dyr, NPC-er og grupper har samme slags referanse (`"player:1"`, `"mob:42"`, `"npc:mymod:bob"`, `"group:mymod:guild"`, eller tabellformene `{ player = 1 }` osv.). `entities.get`, `entities.list` (filter `kind`, `type`, `near`, `owner`, `group`, `limit`) og `entities.ref` gir én felles visning med `frame` (alltid 0). Egenskapen `entities`. Se [[docs/Entiteter|Entiteter]] og planen for resten i [[docs/Entiteter|Entiteter-plan]].
- Tilstand per entitet: `entities.state` og `entities.set_state` med registrerte komponenttyper (samme sjekk som blokktilstand).
- Relasjoner, eierskap og grupper: `register_relation` (`single`, `symmetric`, `min`, `max`, `default`), `register_group` (`kind`, `name_key`), `entities.relate`, `unrelate`, `relation`, `relations`, `set_owner`, `owner`, `owned`, `join`, `leave`, `groups`, `members`, `relation_types`, `group_types`. Innebygde relasjoner `tnx:owner` og `tnx:member`. Hendelsene `relation_changed` og `entity_gone`. Egenskapen `relations`.
- Lagres med verdenen i `entities.json` (spillere, NPC-er og grupper; ikke vanlige dyr, uid-ene lever ikke over en omstart).
- Ny tillatelse `entities.edit` for alt som skriver. Addoner uten `permissions`-liste har den som før; en addon med liste må føre den opp.
- `effects.*` og `damage.deal` tar også entitetsreferanser, og en NPC treffes gjennom dyret sitt (egenskapen `entity_effect_targets`).
- Spillet: dyrene i øyeblikksbildet (og i `mob_*`-hendelsene) har `npc` når dyret er en NPC, og `npcs.list()` / `npcs.get()` har `uid`.
- Ingen brudd, ingen ny kommando i `protocol.h`.

## 1.21 (2026-12-08, punkt 74)
- **PLS, programmerbare blokker** (API-plan F46, ADR 0015): `register_plc` (`block`, `period`, `steps`, `memory`, `max_source`, `power`), `plc.set_program`, `plc.program`, `plc.status`, `plc.start`, `plc.stop`, `plc.set_vars`, `plc.list`, hendelsen `plc_error`, komponenttypen `tnx:plc` (`state`, `error`) og verdiregelen `rules.addons.plc.enabled`. Programmene kjører i en egen, strengere Lua-sandkasse (ikke addonens): de ser bare `inp` (signal, nett og innhold på sidene, `vars`), skriver `out` (`level`, `message`) og beholder `mem`; grenser for steg, minne, tekst og antall, og et felles budsjett per steg. De lagres i `plc.json`. Egenskapen `plc`. Se [[docs/PLS|PLS]]. Core har ingen PLS-blokk; eksempelet er `api_test:plc`.
- **Transportoppdrag** (API-plan F48): `transport.order` (`from` med opptil 8 stopp, `to`, `items`, `mode` = `once` / `repeat` / `keep`, `when` på et signalnivå, `priority`, `max_runs`, `name`), `transport.orders`, `transport.order_info`, `transport.pause_order`, `transport.cancel_order`, hendelsene `order_done` og `order_failed`. Oppdragene lages av overføringer og lagres i `transport.json`. Egenskapen `transport_orders`. Se [[docs/Transportoppdrag|Transportoppdrag]].
- Overføringer som hører til et oppdrag, har `order` i `transport.transfers()`, `transfer_done` og `transfer_failed`, og kan ikke stoppes én og én med `transport.cancel`.
- Rettet: `print` i en addon skrev en ekstra `userdata: 0x..` til slutt i linja.
- Ingen brudd, ingen ny kommando i `protocol.h`. Koden er også delt opp (`api.cpp`, `mod_manager.cpp` og `lua_runtime.cpp` var over 800 linjer): `api_functions.cpp`, `api_events.cpp`, `mod_run.cpp`, `lua_value.cpp`.

## Rettelser uten API-endring (2026-12-08, punkt 94, funn fra PC-test av 82 til 86)
- Dedikert server: skade, helbredelse og mat fra addoner (`players.damage`, `damage.deal`, effekter) nådde aldri klienten, fordi serveren slo opp spilleren med nettverks-id i stedet for spillernummeret addoner bruker (1 = første spiller inne). Rettet. Addonene gjør ingenting annerledes.
- Dedikert server: `speed` fra effekter virker nå også i flerspiller. Serveren sender farten til klienten når den endrer seg (`S_VITALS` med `kind = "speed"`; ingen ny melding, protokollen er fortsatt 11).
- Blokkskjermen og sikteinfoen viser navnet på blokka fra språkfilene, ellers id-en pent («Ruby bin») i stedet for nøkkelen; enheter vises som «stk», «m³» og så videre i stedet for «1».
- `test_held_mobs.gd` er gjort deterministisk (fast frø og fast kostnad per dyr i stedet for klokka).

## 1.20 (2026-12-08, punkt 83 og 85)
- Nett, maskiner, signaler og multiblokker **vises i spillet** (sikteinfo og blokkskjerm), og spilleren legger inn og tar ut ting i et lager eller en maskins inngangsbuffer. Addonene får hendelsen `grid_player_moved` (`player, x, y, z, op, id, amount`). Ny kommando `GridMove` i `protocol.h` (med `frame`, bare 0 godtas) og meldingene `C_GRID_MOVE` og `S_GRID_MOVED` (**protokoll 11**). Egenskapen `grid_player_access`. Se [[docs/Nett-i-spillet|Nett i spillet]].
- Porter mot kister og ovner: `container = "in" | "out" | "both"` i `register_grid_node` (bare lager i en typet `item`-ressurs). Standard prioritet -50 for `in` og 50 for `out`. Egenskapen `grid_containers`.
- `transport.send` går gjennom ventiler til andre nett (høyst 16 nett, ventilens filter og fart gjelder). Egenskapen `transfer_routes`.
- Reservasjoner og overføringer **lagres** med verdenen (`transport.json`). Egenskapen `transport_persistence`. **Merk:** en addon som reserverte på nytt i `world_started` får nå dobbelt opp; se på `transport.reservations()` først. Det er en endring i oppførsel, men ingen funksjon er fjernet, så hoveddelen er den samme.
- Spillet leser katalogen over registrerte noder, maskiner, signaler, multiblokker og skrivbare komponenter (`ModHost.get_grid_catalog`); ikke et Lua-kall.
- `api_test` har fått trakter (`hopper_in`, `hopper_out`), en leirgrav (`clay_pit`), leire, teglstein, rubinstøv og spaken `api_test:lever` på bryteren, så alt kan prøves i spillet.

## 1.19 (2026-12-08, punkt 82)
- Navigasjon utover land (API-plan F26): dyr og NPC-er har **bevegelsestyper**. Det nye dyrefeltet `movement` (liste av `walk`, `swim`, `fly`, `climb`) setter `fly` og `water` og styrer rutefinningen, som nå også finner vei i luft (fugler) og vann (fisk), og lar dyr som både går og svømmer krysse en dam. Se [[docs/NPC-API|NPC-API]] (Bevegelsestyper og navigasjon).
- `npcs.move_to(id, x, y, z [, reach [, via]])`: `via` (tekst eller liste) begrenser turen til noen av NPC-ens typer. `npcs.get` og `npcs.list` har `movement`. Egenskapen `navigation_modes`.
- Flyvende og svømmende dyr følger rute når de står fast (før ble de stående). Dyr som flyr, får `rise` mot målets høyde når en ordre eller NPC-jobb sender dem dit.
- Ingen brudd: uten `movement` brukes `fly`, `water` og `climb` som før. Ingen nye kommandoer eller meldinger i `protocol.h`.

## 1.18 (2026-12-08, punkt 84 og 86)
- Hullene etter 1.17 er tettet ([[docs/Skade-og-effekter|Skade og effekter]]): spillereffekter **lagres med verdenen** (`effects.json`, egenskapen `effect_persistence`; effektene venter til spilleren er der, tiden står stille imens); modifikatorene `speed` og `armor` leses av spillet (fart og rustning); `bypass_armor` brukes av rustningen (skadetyper uten det minskes av rustning, spillets egne årsaker går forbi); `before_player_damage` kommer også på en **dedikert server** for det serveren selv gjør (dyr som slår, `players.damage`, `damage.deal`, effekter, egenskapen `server_player_damage`; `health` er -1 der), og skade, helbredelse og mat fra addoner sendes til klienten med den nye meldingen `S_VITALS` (**protokoll 10**); basens blokker har nå `tnx:block_fields` (`ModHost.set_base_block_fields`).
- `inventory.get_held_state` rett etter `set_held_state` i samme tick gir den nye verdien (før gav den den gamle).
- Rettet (ikke API): en spiller som ble flyttet langt (teleport, gjenoppstå langt unna) lot gamle chunker ligge lastet for alltid, så nett uten anker fortsatte å gå og et anker så ikke ut til å gjøre noe (`WorldServer::stream`: et hopp på mer enn én chunk tar full gjennomgang). Test i `transport_test` (`ankeret holder nettet i gang når spilleren er 3000 blokker unna`).
- `api_test` registrerer nå `api_test:ruby_wand` som gjenstand (var bare knyttet til en komponent, så spillet viste en plassholder).
- Ingen brudd.

## 1.17 (2026-12-08, punkt 79)
- Skadetyper og statuseffekter (API-plan F30): `register_damage_type` (`bypass_armor`, `immune_mobs`, `immune_players`), `register_status_effect` (`duration`, `max_level`, `damage_per_second`, `heal_per_second`, `damage_type`, `stacking`, `immune_mobs`, `immune_players`, `modifiers`), `damage.types`, `damage.deal`, `effects.types/apply/remove/clear/list/has/modifier`, hendelsene `effect_applied` og `effect_expired`, og verdiregelen `rules.addons.effects.enabled`. Egenskapen `damage_effects`. Se `docs/Skade-og-effekter.md`.
- Før-hendelse for skade på spilleren (F06): `before_player_damage` (`amount` kan endres), fra `Vitals.damage` (enspiller og verten). `mob_damage`-handlingen fra effekter og `damage.deal` bærer nå `cause`.
- Tilstand på gjenstandsstabler (F03, F17): `inventory.get_held_state`, `inventory.set_held_state` (trenger `players.items`) og `items.state_data`. Tilstanden ligger i `data.state` på stabelen og sjekkes mot komponenttypen. Egenskapen `item_state`.
- Adapter for blokkfelt (F03): den skrivebeskyttede komponenttypen `tnx:block_fields` (`flammable`, `burn`, `light`, `damage`, `hardness`, `tier`, `falls`) kommer med i `components.get` og `components.get_block`. Egenskapen `block_fields`. Kan ikke settes (`set_components`, `components.set_block` og `set_held_state` avslår den).
- Ingen brudd. Rettet (punkt 81, ikke API): en maskin uten strøm får ikke lenger framdrift i ventetiden mens nettet leverer ([[docs/Maskiner-og-produksjon|Maskiner og produksjon]]).

## 1.16 (2026-12-08, punkt 78)
- Gjenstander og væsker med id over nettet (API-plan F35): `register_resource` tar `typed = true` (bare `kind` `item` og `fluid`). Et typet nett flytter ting med id mellom lagre (`slots`, standard 8 for gjenstander og 1 for væsker), kilder (`item`, påkrevd), forbrukere, ventiler og maskiner som står inntil en node. Innholdet ligger i den nye komponenttypen `tnx:grid_contents`. Egenskapen `grid_transport`. Se `docs/Transport-i-nettet.md`.
- Filter: `filter` i `register_grid_node` (lagre, forbrukere og ventiler i typede ressurser) og blokkas eget med `transport.set_filter` / `transport.filter` (komponenttypen `tnx:grid_filter`).
- Reservasjoner og overføringer: `transport.reserve`, `transport.release`, `transport.reservations`, `transport.send`, `transport.cancel`, `transport.transfers`, og `transport.contents`, `transport.insert`, `transport.extract`. Hendelsene `grid_delivered`, `transfer_done` og `transfer_failed`. `transport.insert`, `extract`, `send` og `set_filter` trenger `world.edit`.
- Prioritet og tap (egenskapen `grid_priority`): `priority` (-100 til 100) på noder og det nye feltet `priority` i `tnx:grid_node`; `loss` (0 til 0,5 per blokk) på kabler i energi-, væske- og andre utypede nett. `grid.info` har `priority`, og `network.lost`.
- Nett som følger chunkloading (egenskapen `grid_chunks`): `grid.info` har `network.partial` (en port vender mot en ulastet chunk) og `network.hold`; en node med `hold = true` er et anker som holder nettets chunker lastet gjennom chunkbudsjettet til addonen som registrerte den (holdet heter `tnx.grid`).
- Ingen brudd: uten `typed`, `priority`, `loss` og `hold` virker nettet som før. `tnx:grid_node` har fått feltet `priority` (standard 0). `tnx:grid_contents` og `tnx:grid_filter` er nå kjente komponenttyper, og id-ene kan ikke registreres av en addon. Ingen nye kommandoer eller meldinger i `protocol.h`.

## 1.15 (2026-12-08, punkt 73)
- Valgfrie avhengigheter: nytt felt `optional_depends` i `mod.json` (lastes etter de andre hvis de er på, men feiler ikke om de mangler), og `tnx.mods.version(id)`.
- Utvidbare registre: `register_extension_point`, `extend` (gir `false` uten feil når eieren er av), `extensions.has`, `extensions.list`, `extensions.get` og `extensions.points`. Egenskapene `optional_depends` og `extensions`. Se `docs/Valgfrie-avhengigheter.md`.
- Ingen brudd.

## 1.14 (2026-12-08, punkt 72)
- Signaler og data (API-plan F40): `register_signal_node` (rollene `emitter`, `wire`, `repeater`, `receiver`, `channel`, `max`, `ports`), `signal.info`, `signal.set`, `signal.send`, den innebygde komponenttypen `tnx:signal_node` (`output`, `input`) og hendelsene `signal_changed` og `signal_message`. Egenskapen `signals`. Se `docs/Signal-og-data.md`.
- Maskiner og produksjonsplanlegging (F43, F45): `register_machine` (buffere, valgfri `multiblock`, `power`, `signal`), `register_machine_recipe`, `machines.info/list/summary/types/insert/extract/configure`, `production.plan` og `production.recipes`, de innebygde komponenttypene `tnx:machine` og `tnx:machine_buffers`, og hendelsene `machine_started`, `machine_done` og `machine_state_changed`. Egenskapene `machines` og `production_planning`. Se `docs/Maskiner-og-produksjon.md`.
- Nye verdiregler `rules.addons.signals.enabled` og `rules.addons.machines.enabled` (standard true). `signal.set`, `machines.insert`, `machines.extract` og `machines.configure` trenger tillatelsen `world.edit`.
- Ingen brudd. Merk: `tnx:signal_node`, `tnx:machine` og `tnx:machine_buffers` er nå kjente komponenttyper, og id-ene kan ikke registreres av en addon.

## 1.13 (2026-12-08, punkt 71)
- Multiblok-konstruksjoner (API-plan F18): `register_multiblock` (en kontrollerblokk, et mønster av blokker, `key`, `optional`, `rotate`, `mirror`), `multiblock.info`, `multiblock.check` og `multiblock.list`, de innebygde komponenttypen `tnx:multiblock` (`formed`, `orientation`, `mirrored`, `parts`, `multiblock`), hendelsene `multiblock_formed` og `multiblock_broken`, og den avbrytbare `before_multiblock_form` (trenger `events.cancel`). Egenskapen `multiblocks`. Se `docs/Multiblokker.md`.
- Ny verdiregel `rules.addons.multiblocks.enabled` (standard true) slår alt av.
- Ingen brudd. Merk: `tnx:multiblock` er nå en kjent komponenttype, og id-en kan ikke registreres av en addon.

## 1.12 (2026-12-08, punkt 70)
- Felles ressurskontrakt for energi, væsker og gjenstander (ADR 0017): `register_resource` tar valgfri `kind` (`energy`, `fluid`, `item`, `other`; sjekker enheten) og `stock_unit` (enheten til en lagret mengde, utledet fra `unit` når den kan). Gjenstander bruker `1/s` og `1`.
- Lagring på nettet: ny rolle `storage` i `register_grid_node` med `capacity`, valgfri `charge_rate`, `discharge_rate` og `level` (startnivå). Nivået ligger i det nye feltet `level` i `tnx:grid_node`. `flow` kan nå være negativ (lageret tappes). Egenskapen `grid_storage`.
- Porter og retning: `ports` på nettnoder (hvilke flater som kobler) og den nye rollen `valve` (pumpe/diode som flytter opptil `rate` én vei mellom to nett, med akkurat en `in` og en `out`). Egenskapen `grid_ports`.
- `grid.info` har `level` for lagre og `stored`, `storage_capacity` og `storing` i `network`.
- Ingen brudd: uten `ports`, `kind` og lagring virker nettet som i 1.6. `flow` i `tnx:grid_node` hadde `min` 0 og har nå `min` -1e12. Ingen nye kommandoer eller meldinger i `protocol.h`. Se `docs/Energi-og-nett.md`.

## 1.11 (2026-12-08, punkt 68 og 61)
- Dyrehendelser og dyrefunksjoner på dedikert server (punkt 68): `mob_spawned`, `mob_hurt`, `mob_killed` og `mob_think` kommer nå til addons også på en dedikert server (før bare i enspiller), og `mobs.list`, `mobs.spawn`, `mobs.damage`, `mobs.kill`, `mobs.steer` og `mobs.stand` virker der. `player` i hendelsene er den virkelige spiller-ID-en til den som slo (ikke alltid 1). Klienter i flerspiller sender ingenting, så ingen hendelse kommer to ganger. Egenskapen `server_mob_events`. 
- Dyr følger holdte områder (punkt 61): dyr som står i en chunk en addon holder (`chunks.hold`) simuleres også når ingen spiller er nær, fjernes ikke for å være langt unna, og lagres og lastes riktig. En tom server holdes i gang så lenge noe holdes. Egenskapen `held_mobs`. Se `docs/Chunkloading.md`.
- Nye verdiregler i `rules.addons.chunks`: `mobs` (standard true), `mob_ms` (standard 2.0) og `keep_alive` (standard true). Alt kan slås av.
- Ingen brudd: en addon som ikke lytter på dyrehendelser eller holder chunker merker ingenting. Én ting er nytt for gamle addons på server: de som allerede lyttet på `mob_*` i enspiller får nå samme hendelser i flerspiller.

## 1.10 (2026-12-08, punkt 62)
- Tillatelser per addon (ADR 0016): nytt valgfritt felt `permissions` i `mod.json`, de ni tillatelsene `world.edit`, `players.move`, `players.affect`, `players.items`, `mobs.control`, `weather.control`, `chunks.hold`, `data.store` og `events.cancel`, nye funksjoner `permissions.has`, `permissions.list` og `permissions.all`, og egenskapen `permissions`. Et kall uten tillatelse gir en feil som sier hvilken; lyttere på `before_*` fra en addon uten `events.cancel` spørres ikke. Se `docs/Tillatelser.md`.
- Verdens regler for addons (`rules.addons` i `world.json`): tillatelser, grenser for chunk-holds (ADR 0014) og for addon-data (ADR 0013) kommer nå fra verdensinnstillingene og ikke fra faste tall. Spill-API: `ModHost.apply_addon_rules`, `get_permissions`, `get_addon_permissions`.
- Ingen brudd: en addon uten `permissions` i `mod.json` får alle tillatelser, og uten regler gjelder de gamle standardene (64 chunker og 5 ms, 256 KiB data).

## 1.9 (2026-12-08, punkt 60)
- Nye «før»-hendelser `before_door_toggle`, `before_harvest` og `before_station_open` (ADR 0012): døråpning, innhøsting av modne planter og åpning av arbeidsbenk og stasjoner kan stoppes, også i flerspiller (serveren svarer før klienten gjør noe). Egenskapen `action_events`.
- Spillere kan sette tilstand per blokk: komponenttyper kan si `client_writable = true` (standard av), og kommandoen `SetBlockState` (`protocol.h`) lar en klient be serveren sette den. Serveren sjekker rekkevidde, type, verdier og den nye «før»-hendelsen `before_block_state_change`. Egenskapen `client_block_state`. GDScript: `VoxelWorld.request_block_component`. Se `docs/Komponenter.md`.
- Protokollen er versjon 9 (`C_USE_BLOCK`, `C_SET_COMPONENT`).
- Ingen brudd: `describe_type` har et nytt felt `client_writable`, og addons uten de nye lytterne merker ingenting.

## 1.8 (2026-12-08, punkt 59)
- Spillsiden (GDScript) kan lese og sette tilstand per blokk: `VoxelWorld.get_block_state(pos)`, `get_block_component(pos, type)` og `sys_set_block_component(pos, type, values)`. Se `docs/Komponenter.md`. Lua-funksjonene er uendret.
- Ingen brudd, og ingen ny egenskap: Lua-addons merker ingenting.

## 1.7 (2026-12-08)
- Addon-data per verden (ADR 0013 del A): `data.get`, `data.set`, `data.remove`, `data.keys`, `data.clear`, `data.version`, `data.usage` og hendelsen `data_migrate`. Nytt valgfritt felt `data_version` i `mod.json`, ny egenskap `addon_data`. Se `docs/Addon-data.md`.
- Dataene lagres i en ny fil `addon_data.json` i verdens lagringsmappe; regionfiler og `world.json` er uendret, og verdener uten fila starter med tomme tabeller.
- Ingen brudd.

## 1.6 (2026-12-08, punkt 53)
- Ressurser og nett, tynt snitt (ADR 0017): `register_resource`, `register_grid_node`, `grid.info`, den innebygde komponenttypen `tnx:grid_node` (`enabled`, `flow`) og ny egenskap `resource_grid`. Motoren løser nettene hvert halve sekund og skriver resultatet i tilstanden til hver nodeblokk. Se `docs/Energi-og-nett.md`.
- Ingen brudd. Merk: `tnx:grid_node` er nå en kjent komponenttype (`components.type("tnx:grid_node")`), og id-en kan ikke registreres av en addon.

## Uten ny versjon (2026-12-08, punkt 54)
- `terrain_profile` fikk grupper `caves.*`, `ores.*` og `overhangs.*` (se `docs/Terrengprofil.md`). Standardverdiene er verden som før. En addon som bruker dem på et eldre spill får «unknown field» og lastes ikke.
- `register_biome` (data) fikk `ores` (malm som bare starter i biomet) og `overhang` (overheng per biom).

## 1.5 (2026-12-08)
- Nye «før»-hendelser `before_item_use` (bruk av gjenstanden i hånden) og `before_container_open` (åpne kiste eller ovn) (ADR 0012). En lytter kan stoppe dem (`false` / `{ cancel = true, reason }`); ingen verdier kan endres. Også i flerspiller: serveren svarer før klienten gjør noe.
- Ingen brudd: addons uten slike lyttere merker ingenting.

## 1.4 (2026-12-08)
- Ny «før»-hendelse `before_mob_damage` (ADR 0012): en addon kan stoppe skade på et dyr eller endre beløpet (`{ change = { amount = .. } }`). Gjelder alle veier til skade (spillerens slag, mods, fall, andre dyr), også på dedikert server.
- Ingen brudd: addons uten slike lyttere merker ingenting.

## 1.3 (2026-12-08)
- Chunkloading og fjernsimulering (ADR 0014): `chunks.hold`, `chunks.release`, `chunks.release_all`, `chunks.list`, `chunks.budget`, `chunks.is_loaded` og hendelsen `chunk_holds_cut`. Ny egenskap `chunk_holds`. Se `docs/Chunkloading.md`.
- Ingen brudd.

## 1.2 (2026-12-07)
- Avbrytbare hendelser (ADR 0012): ny hendelse `before_block_change` som kommer før en blokk endres. En lytter kan stoppe den (`false` / `{ cancel = true, reason }`) eller bytte blokken (`{ change = { new = ".." } }`). Ny egenskap `cancelable_events`.
- Ingen brudd: addons uten slike lyttere merker ingenting.

## 1.1 (2026-12-07)
- `api` i `mod.json` er nå et område: `1`, `"1.2"`, `"1-2"`, `"1.2-2.1"` (se `docs/Moddutvikling.md`). `api: 1` virker som før og betyr alle 1.x.
- Nytt valgfritt felt `requires` med navn på valgfrie deler av API-et.
- `tnx.api_minor` og `tnx.info().api_minor` / `.capabilities`.
- Ingen brudd.

## 1.0
- Første versjon: `api: 1` måtte være lik spillets versjon.
