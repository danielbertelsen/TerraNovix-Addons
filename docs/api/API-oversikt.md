# API-oversikt: inngangen til mod-API-et

Dette er stedet å begynne når du skal finne noe i mod-API-et. Siden peker videre og gjentar ikke innholdet i temadokumentene.

Versjonen, og hvor mange funksjoner, hendelser og egenskaper API-et har nå, står øverst i [[docs/API-liste|API-liste]]. Står det et annet versjonsnummer i et dokument, er det versjonen delen kom i, ikke versjonen nå.

API-liste, [[docs/API-endringslogg|API-endringslogg]] og `tools/addon_api.json` er ikke i git. `python tools/api_docs.py` lager dem fra C++-kilden og `endringer/`; `start.bat` gjør det når spillet bygges.

## Hvor står hva
| Du vil | Les |
|---|---|
| Lage din første addon | [[docs/Kom i gang med addons|Kom i gang med addons]] |
| Mappen, `mod.json`, datafilene, verdensgenerering, alle hendelsene | [[docs/Moddutvikling|Moddutvikling]] |
| Ett område (nett, maskiner, entiteter ...) | tabellen «Områdene» under |
| Alle funksjonene, hendelsene og tillatelsene, uten unntak | [[docs/API-liste|API-liste]] (generert fra koden, så den er alltid komplett) |
| Hva som kom i hvilken versjon | [[docs/API-endringslogg|API-endringslogg]] (kort tabell fram til 1.213: «Versjonene» nederst) |
| Hva API-et mangler | [[docs/API-plan/10_IMPLEMENTATION_STATUS|Implementeringsstatus]] (status per område i GPTs plan, med de viktigste hullene øverst) |
| Sjekke en addon før den prøves | [[docs/Addon-validator|Addon-validator]] (`python tools/validate_addon.py <mappe>`) |
| Pakken GPT får | [[docs/GPT-pakken|GPT-pakken]] (lages ved behov med `python tools/gpt_pakke.py`) |
| Eksempler å kopiere | `tests/fixtures/examples/` (ett tema per addon) og `tests/fixtures/addons_api/api_test` (ett kall per funksjon) |
| Planen og kravene fra GPT | [[docs/API-plan/LES_MEG_FØRST|API-plan]] |

Reglene for dette prosjektet: core leverer API-et, innholdet lages av addons. Repoet har ingen offisielle addons utenom `base`, og det som trengs for å prøve API-et, ligger i test-addonen `api_test`.

## Områdene
«Fra API» er versjonen området kom i, og versjoner som la til noe vesentlig. Plan-id er funksjonsområdet i [[docs/API-plan/02_FUNCTIONAL_SYSTEMS|GPTs plan]].

| Område | Dokument | Fra API | Egenskap (`requires`) | Plan-id |
|---|---|---|---|---|
| Addonen selv: mappe, `mod.json`, versjon, avhengigheter | [[docs/Moddutvikling\|Moddutvikling]] | 1.0, 1.1, 1.15 | `optional_depends`, `extensions` | F01, F02 |
| Tillatelser og regler per addon | [[docs/Tillatelser\|Tillatelser]] | 1.10 | `permissions` | F62 |
| Innstillinger per addon og verdens regler | [[docs/HUD-og-innstillinger\|HUD og innstillinger]] | 1.33, 1.52 | `addon_settings`, `world_rules` | F05 |
| Addon-data per verden | [[docs/Addon-data\|Addon data]] | 1.7 | `addon_data` | F60 |
| Slå av og erstatte ting fra andre addons | [[docs/Disable\|Disable]] | 1.0 | `disable` | F02 |
| Komponenter, materialer og tilstand per blokk | [[docs/Komponenter\|Komponenter]] | 1.0, 1.8, 1.17 | `components`, `component_state`, `block_fields` | F03, F15 |
| Blokker og verden | [[docs/Moddutvikling\|Moddutvikling]] | 1.0, 1.34 |  | F16, F41 |
| Graving med utbytte | [[docs/Maskinell-graving\|Maskinell graving]] | 1.40 | `digging` | F41 |
| Gjenstander, verktøy, utstyr og inventar | [[docs/Gjenstander-API\|Gjenstander API]], [[docs/Inventar-fra-Lua\|Inventar fra Lua]] | 1.0, 1.17, 1.110 | `item_state`, `inventory_slots`, `carry_weight` | F17 |
| Stabler med tilstand gjennom lagre, nett og maskiner | [[docs/Stabler-med-tilstand\|Stabler med tilstand]] | 1.54 | `stack_state` | F17, F33 |
| Oppskrifter og stasjoner, lese oppskrifter fra Lua | [[docs/Crafting\|Crafting]] | 1.0, 1.59, 1.67 | `crafting_grid`, `recipe_book` | F42 |
| Verdensgenerering: terreng, biomer, malm, strukturer, veier | [[docs/Moddutvikling\|Moddutvikling]] | 1.0, 1.51 | `worldgen`, `worldgen_road_decor` | F08, F09, F10, F13 |
| Bestilte deler: `on_demand`, bestilling og skjulte oppskrifter | [[docs/Bestilte-deler\|Bestilte deler]] | 1.106 | `item_orders`, `empty_tags` | F31 |
| Finne genererte strukturer (landsbyer, hvelv) | [[docs/Strukturer-fra-Lua\|Strukturer fra Lua]] | 1.116 | `structure_find` | F10 |
| Huler fra addons | [[docs/Huler-fra-addons\|Huler fra addons]] | 1.45, 1.108, 1.199 | `worldgen_caves`, `cave_lakes`, `cave_decor`, `cave_structures`, `cave_looks` | F08 |
| Underjordiske steder | [[docs/Underjordiske-steder\|Underjordiske steder]] | 1.200 | `worldgen_places` | F08 |
| Bergarter | [[docs/Bergarter\|Bergarter]] | 1.202 | `worldgen_rocks` | F08 |
| Landskapet i «Ny generator» (elver, fjell, landmasse …) i `terrain_profile` | [[docs/Terrengprofil\|Terrengprofil]] | 1.207 | `worldgen_landscape` | F08 |
| Lootabeller (kister i strukturer) og forekomster med prospektering | [[docs/Loot-og-prospektering\|Loot og prospektering]] | 1.72 | `loot_tables`, `deposits` | F10, F13 |
| Vær, kalender, vind og temperatur | [[docs/Miljo\|Miljo]] | 1.0, 1.46 | `environment` | F11, F12 |
| Forurensing ute: ruter med myke kanter, vind, regn og skog, utslipp fra blokker, maskiner og rom, følger for planter, dyr, vann og spilleren | [[docs/Forurensing\|Forurensing]] | punkt 854, 864 | `pollution`, `pollution_kinds` | F12 |
| Dimensjoner (flere verdener) | [[docs/Dimensjoner\|Dimensjoner]] | 1.29, 1.31, 1.61, 1.86, 1.118 | `frames`, `dimensions`, `entity_worlds`, `dimension_life`, `dimension_sky`, `dimension_clock`, `world_border`, `dimension_sky_look`, `created_dimensions`, `dimension_travel`, `dimension_containers`, `dimension_retrogen` | F07, F49 |
| Heis og tog (blokksteg) og kjøretøy med eget rutenett | [[docs/Subgrids\|Subgrids]] | 1.30, 1.32, 1.204 | `moving_structures`, `subgrids`, `vehicle_blocks` | F19 |
| Kjøretøyfysikk: helning og krenging, miljø (friksjon, tetthet, motstand, `physics.*`), kropp med krefter og oppdrift (`subgrids.body/push`), baner med boggier (`paths.*`, `subgrids.follow`), koblinger og ledd (`subgrids.couple`) | [[docs/Kjoretoyfysikk\|Kjøretøyfysikk]] | 1.102 | `subgrid_tilt`, `physics_env`, `subgrid_body`, `subgrid_paths`, `subgrid_couple`, `path_keep_facing` | F20, F22-F25 |
| Chunkloading og fjernsimulering | [[docs/Chunkloading\|Chunkloading]] | 1.3 | `chunk_holds` | F59 |
| Tid borte for blokker, verdens klokke og takter, maskiner, nett, transport, signalnett og multiblokker i lange steg, budsjett per addon, tak og standarder for server | [[docs/Oppdateringsprofiler\|Oppdateringsprofiler]] | 1.60, 1.63, 1.66, 1.69, 1.70 | `update_profiles`, `update_intervals`, `update_machines`, `update_grid`, `update_budget`, `update_signals` | F59 |
| Områder med eier og rettigheter | [[docs/Omrader\|Omrader]] | 1.37 | `areas` | F14, F50 |
| Kartet: tåke, lag og markører som følger | [[docs/Kart\|Kart]] | 1.83 | `map_fog`, `map_layers`, `map_follow` | F58 |
| Kart med landet tegnet, kurver, dra, zoom og klikk | [[docs/Kart\|Kart]] | punkt 853 | `map_terrain` | F58 |
| Navigasjon som tjeneste (rute, avstand, nåbarhet) | [[docs/Navigasjon\|Navigasjon]] | 1.82 | `navigation_service` | F26, F44 |
| Kister og gjenstander på bakken fra Lua | [[docs/Kister-og-gjenstander-pa-bakken\|Kister og gjenstander på bakken]] | 1.81 | `containers`, `ground_items` | F17, F33 |
| Småverktøy: tidtakere, skann, stråle, inn og ut av områder | [[docs/Smaaverktoy\|Småverktøy]] | 1.67 | `timers`, `world_scan`, `raycast`, `area_presence` | F41, F59, F14 |
| Småting: måne, lysnivå, stråling, musikk, versjonskrav, innstillinger per spiller, tid per addon, lagrede tidtakere | [[docs/Smaating-1-120\|Småting i API 1.120]] | 1.120 | `moon_phases`, `world_light`, `radiation`, `music`, `depends_versions`, `player_settings`, `addon_time`, `kept_timers` | |
| Ruter: bærere (kjøretøy på bane, dyr, NPC-er, entiteter), flere stopp, last mellom kister, tidtabell | [[docs/Ruter\|Ruter]] | 1.121 | `routes`, `route_timetables`, `subgrid_stop_at` | |
| Veinavigasjon: kjøretøy som finner veien selv langs veier og over bakken, også i ruter | [[docs/Veinavigasjon\|Veinavigasjon]] | 1.128 | `subgrid_drive`, `route_drive` | F26 |
| Skjermoppsett format 2: felles handlinger med kontekst, lenker til egne og innebygde skjermer, Tilbake/Esc ett steg, egne variabler (`vars.json`, `checkbox`), nødbryter Ctrl+Shift+F5 | [[docs/Skjermoppsett\|Skjermoppsett]] | 1.147 | `screen_nav`, `screen_vars` | |
| Fyllnivå inni tanker (`fill_view` på en lagernode); skjold på dedikert server | [[docs/Tankvisning\|Tankvisning]] | 1.146 | `tank_fill_view` | |
| Rotor på akselen til en maskin, moment og treghet, dreiemoment tilbake til bæreren | [[docs/Rotorer-og-ledd\|Rotorer og ledd]] | 1.148 | `rotor_drive`, `rotor_reaction` | |
| Rotorlast tilbake på maskinen, treghet med det som henger på | [[docs/Rotorer-og-ledd\|Rotorer og ledd]] | 1.149 | `rotor_load` | |
| Kurver som modell: skinner, rør, kabler og høyspentledninger som glatt mesh langs en kurve fra en profil addonen gir (`register_curve_profile`, `curves.*`), spenn med kjedelinje, bane for tog langs kurven; kollisjon, treff og feste i blokker (1.151), kurveverktøy med forhåndsvisning og pris (`curve_tool` i `register_item`, 1.152), svai i vind og `ride` (1.153) | [[docs/Kurver\|Kurver]] | 1.150 | `curves`, `curve_collision`, `curve_attach`, `curve_tool`, `curve_sway`, `curve_ride` | |
| Rotorer (propell, kranarm, møllevinger) og ledd med grenser, fjær og brudd etter kraft | [[docs/Rotorer-og-ledd\|Rotorer og ledd]] | 1.145 | `subgrid_rotors`, `joint_limits` | F23, A10, A19 |
| Småting 3: trådløst dempet av blokker, kiste-hendelse, dyrs treffsoner på spilleren, vanskelighetsgrad og dyr per verden | [[docs/Trådløse-signaler\|Trådløse signaler]] | 1.144 | `wireless_walls`, `container_events`, `player_hitzones`, `world_mob_rules` | F05, F17, F30, F40 |
| Navigasjon om bord på et kjøretøy (`aboard`) og vektløs ferdsel (`float`, `grip`) | [[docs/Navigasjon\|Navigasjon]] | 1.143 | `nav_aboard`, `nav_float` | F26, A16, A23 |
| Påkjørsel (kjøretøy mot dyr og spillere, addonen bestemmer skaden) og dreiemoment fra skjeve treff | [[docs/Kjoretoyfysikk\|Kjøretøyfysikk]] | 1.142 | `vehicle_hit_entities`, `contact_torque` | F19, F21, F22, A17, A18 |
| Verdier fra Lua i skjermoppsett (`lua:<navn>` i bind, visible_if, enabled_if og value), menyskjermene som data | [[docs/Skjermoppsett\|Skjermoppsett]] | 1.141 | `screen_values` | |
| `modify_block` på blokker med varianter (dører, senger, stiger, trapper, tilkoblende og dreide blokker, modeller, maler) | [[docs/Endre-innhold\|Endre innhold]] | 1.140 | `modify_block_variants` | |
| Kjøretøy mot kjøretøy, bakken dreier en fri kropp, kjøretøy om bord, hengende last, landstrøm | [[docs/Kjoretoyfysikk\|Kjøretøyfysikk]] | 1.139 | `vehicle_collision`, `ground_tilt`, `subgrid_aboard`, `hanging_load`, `shore_power` | F19, F20, F21, F22, F23 |
| 3D-modeller for gjenstander og utstyr, egne spilleranimasjoner, dyreklipp for fly/svøm, overkropp og på kommando | [[docs/Modeller-og-animasjoner\|Modeller og animasjoner]] | 1.138 | `player_animations`, `item_models`, `worn_models`, `mob_clips`, `player_clips` | F54, F55, A07, A08, A15, A16 |
| Regler per verden og `rules.set` mens spillet går, væskefysikk per verden, private og offentlige verdener | [[docs/Regler-per-verden\|Regler per verden]] | 1.137 | `world_rules_per_world`, `rules_set`, `world_fluids`, `world_areas` | F05, F07, A22, A23 |
| Oppskrifter med tilstand (kvalitet, renhet) inn og ut, og sjanse på produkter og biprodukter | [[docs/Maskiner-og-produksjon\|Maskiner og produksjon]] | 1.136 | `recipe_quality`, `recipe_chance` | |
| Tekstfelt over flere linjer (editor med like brede tegn) og tegneflate med former, klikk og drag i vinduer | [[docs/Vinduer-fra-addons\|Vinduer fra addons]] | 1.135 | `ui_text_lines`, `ui_canvas` | F57, A14 |
| Nodeeditor i vinduer (funksjonsblokkskjema): noder, porter, ledninger, verdier live | [[docs/Nodeeditor\|Nodeeditor]] | punkt 592 | `ui_nodes` | F57, A14 |
| Endre blokker og dyr fra andre (`modify_block`, `modify_mob`), prioritet mellom addons, lister over alt som finnes, merkelapper på dyr og væsker, områdehendelser for dyr | [[docs/Endre-innhold\|Endre innhold]] | 1.134 | `modify_block`, `modify_mob`, `content_lists`, `catalog_drops`, `mod_priority`, `mob_tags`, `fluid_tags`, `area_mobs` | |
| Nett-hendelser (delt, sammenslått, overbelastet), trådløst mellom verdener, viskositet og kompressibilitet i væsker, lekkende rør | [[docs/Energi-og-nett\|Energi og nett]], [[docs/Væsker-og-gass\|Væsker og gass]] | 1.133 | `grid_events`, `wireless_worlds`, `fluid_viscosity`, `pipe_leaks` | |
| Lyd gjennom vegger (`muffle` på blokker, `sound.muffle`) og tonehøyde (`pitch` i `play_sound` og effekter) | [[docs/Lyd-demping-og-tonehoyde\|Lyd gjennom vegger og tonehøyde]] | 1.132 | `sound_muffle`, `sound_pitch` | F56, A08 |
| Dekning og flokkplassering for dyr, NPC-er og entiteter (`mobs.find_cover`, `mobs.flank`) | [[docs/Dekning-og-flokk\|Dekning og flokk]] | 1.131 | `mob_cover`, `mob_flank` | F28, A24 |
| Eget utseende per dyr/NPC, entiteter som bygger, gjenoppliving av døde NPC-er og entiteter | [[docs/Utseende-og-bygging\|Utseende og bygging]] | 1.130 | `mob_look`, `ent_build`, `ent_respawn` | F27, A15 |
| Dyreliv: unger, vekst, melk og ull med verktøy, egg som klekkes, temperatur, kulde, flokk og drops etter størrelse | [[docs/Dyreliv\|Dyreliv]] | 1.160 | `mob_life` | punkt 310 |
| Dyr bytter hud når et produkt er tomt (`empty_look`: klippet sau), `textures` og `tints` i dyrets utseende | [[docs/Dyreliv\|Dyreliv]] | 1.161 | `mob_empty_look` | punkt 312 |
| Dytt og tilbakeslag på dyr, NPC-er og entiteter, stråler som treffer dyr og spillere, treffsoner i spillerens slag | [[docs/Dytt-og-treffsoner\|Dytt og treffsoner]] | 1.129 | `entity_push`, `raycast_entities`, `melee_zones` | F21, F22, F30 |
| Prosjektiler, treffsoner og seter (sikte, ri, førerplass) | [[docs/Prosjektiler-og-seter\|Prosjektiler og seter]] | 1.68 | `projectiles`, `hitzones`, `seats` | F21, F27, F30, F47 |
| Væsker og gass | [[docs/Væsker-og-gass\|Væsker og gass]] | 1.0, 1.39, 1.122 | `fluids`, `shared_fluids` | F39 |
| Temperatur, blanding og faseendring i væsker | [[docs/Væsketemperatur\|Væsketemperatur]] | 1.75 | `fluid_heat` | F39 |
| Ressurser og nett (energi, væske, ting) | [[docs/Energi-og-nett\|Energi og nett]] | 1.6, 1.12, 1.16, 1.123 | `resource_grid`, `standard_resources`, `grid_storage`, `grid_ports`, `grid_priority` | F33, F36, F37, F38 |
| Transport i nettet og transportoppdrag | [[docs/Transport-i-nettet\|Transport i nettet]] | 1.16, 1.20, 1.21, 1.52 | `grid_transport`, `transport_orders`, `filter_tags` | F35, F48, F51 |
| Skuffer og store lagre: mange slag, varer og antall på fronten, slag på forsiden, lagre som kister for NPC-er | [[docs/Transport-i-nettet\|Transport i nettet]] | punkt 807 | `grid_drawers`, `block_hit`, `storage_chests` | F35 |
| Signaler | [[docs/Signal-og-data\|Signal og data]] | 1.14 | `signals` | F40 |
| Romdeteksjon: lukkede rom, dører og hull, ankre, lagring, naborom, lekkasje | [[docs/Romdeteksjon\|Romdeteksjon]] | 1.78, 1.84, 1.88 | `rooms`, `room_persistence`, `room_neighbors`, `room_tools`, `room_wall_events`, `room_frame_links` | F14 |
| Atmosfære: gass og temperatur per rom, luft ute per verden, isolasjon, varme og gass fra blokker, strømmer, ventiler, grenser | [[docs/Atmosfære\|Atmosfære]] | 1.92, 1.93 | `atmosphere`, `atmosphere_flows` | F12 |
| Anti-juks på dedikert server: serveren eier inventaret, regnskap med datablokk og slitasje, crafting-sjekk, gravetid, drops på serveren, kommandoer og modus på serveren, utkasting | [[docs/Anti-juks\|Anti-juks]] | 1.94, 1.97 | | |
| Trådløse signaler (kanal, rekkevidde, forsinkelse) | [[docs/Trådløse-signaler\|Trådløse signaler]] | 1.73 | `wireless` | F40 |
| 1.74 | Dra-plasser i vinduer: elementet `slots`, hendelsen `ui_move` |
| Maskiner, drivverk og produksjonsplan | [[docs/Maskiner-og-produksjon\|Maskiner og produksjon]] | 1.14, 1.41, 1.43, 1.48, 1.54, 1.56, 1.114, 1.125, 1.158, 1.162 | `machines`, `fuel_drive`, `production_planning`, `safe_dismantle`, `universal_machines`, `drive_train`, `machine_manual`, `machine_facing`, `machine_states`, `machine_screen`, `machine_capacity` | F43, F45 |
| Multiblokker | [[docs/Multiblokker\|Multiblokker]] | 1.13, 1.124, 1.163 | `multiblocks`, `multiblock_frames`, `frame_open_top`, `multiblock_tags` | F18 |
| Byggehjelp: forhåndsvisning og autobygg | [[docs/Byggehjelp\|Byggehjelp]] | 1.57 | `build_aid` | F18, A04 |
| PLS (programmerbare blokker) | [[docs/PLS\|PLS]] | 1.21 | `plc` | F46 |
| I/O-katalog og buss for PLS (også trådløs), signal per side | [[docs/IO-og-buss\|I/O og buss]] | punkt 590, 591, 594 | `io_catalog`, `bus`, `signal_faces`, `wireless_bus`, `bus_hatch`, `io_fill`, `io_converters` | F46, A14 |
| Dyr | [[docs/Mobs\|Mobs]] | 1.0, 1.11, 1.19, 1.105, 1.119 | `server_mob_events`, `held_mobs`, `navigation_modes`, `mob_scale`, `mob_data`, `mob_use`, `mob_follow`, `mob_attack`, `mob_act`, `mob_senses`, `mob_gear` | F26, F27, F28 |
| NPC-er | [[docs/NPC-API\|NPC API]] | 1.0, 1.19, 1.109 | `npcs`, `npc_use` | F26, F44 |
| Spilleren | [[docs/Gjenstander-API\|Gjenstander API]] | 1.0, 1.31 |  | F27 |
| Entiteter, relasjoner, eierskap og grupper | [[docs/Entiteter\|Entiteter]] | 1.22, 1.27, 1.35 | `entities`, `relations` | F27, F31 |
| Egne entitetsslag (robot, drone ...) | [[docs/Entitetsslag\|Entitetsslag]] | 1.76, 1.109 | `entity_kinds`, `ent_use` | F27 |
| Utstyr og temming for entitetsslag | [[docs/Entitetsslag\|Entitetsslag]] | 1.80 | Bilder (`image`), stabeltilstand (`data`, `bar`, `note`) og spillerens inventar (`inventory = true`) i vinduer fra addons |
| 1.79 | `entity_gear` | F27 |
| Skade og statuseffekter | [[docs/Skade-og-effekter\|Skade og effekter]] | 1.17, 1.18 | `damage_effects`, `effect_persistence` | F30 |
| Behov og hukommelse | [[docs/Behov-og-hukommelse\|Behov og hukommelse]] | 1.28 | `needs`, `entity_memory` | F28, F29 |
| Livssyklus og målsett | [[docs/Livssyklus-og-atferd\|Livssyklus og atferd]] | 1.50 | `entity_life`, `entity_goals` | F28, F29 |
| Jobbkø og mål som motoren utfører | [[docs/Jobbko\|Jobbkø]] | 1.85, 1.87 | `job_queue`, `goal_actions`, `job_dependencies`, `job_stores` | F28, F44 |
| Tech-tree og tidsaldre | [[docs/Tech-tree\|Tech-tree]] | punkt 803 | `tech_tree` |  |
| Ferdigheter og opplåsing, krav i oppskrifter | [[docs/Ferdigheter\|Ferdigheter]] | 1.23, 1.62 | `skills`, `recipe_unlocks`, `recipe_locks` | F32 |
| Valuta, kontoer og handel med gjenstander | [[docs/Valuta\|Valuta]] | 1.24, 1.62 | `economy`, `trade` | F51, F52 |
| Kontrakter og oppdrag, betingelser i verden | [[docs/Kontrakter\|Kontrakter]] | 1.25, 1.62 | `contracts`, `contract_world` | F53 |
| Kart og markører | [[docs/Kart\|Kart]] | 1.26, 1.42 | `map_markers`, `ui_map` | F58 |
| HUD (tekst, stolper, ikon, bilde, minikart) | [[docs/HUD-og-innstillinger\|HUD og innstillinger]] | 1.33, 1.117 | `hud`, `hud_rich` | F57 |
| Vinduer og taster | [[docs/Vinduer-fra-addons\|Vinduer fra addons]] | 1.36, 1.42, 1.53, 1.74, 1.80, 1.117, 1.158 | `ui_windows`, `addon_keys`, `ui_lists`, `ui_slots`, `ui_slot_state`, `ui_graph`, `ui_quick_move`, `ui_side_windows`, `ui_inventory_all`, `ui_catalog`, `ui_dock`, `key_item_context`, `ui_recipe`, `ui_fill_recipe`, `ui_recipe_free`, `menu_keys` | F57, F58 |
| Skjermoppsett som data: menyer, inventar, HUD og tema uten kode; knapper til Lua og skjermer åpnet fra Lua | [[docs/Skjermoppsett\|Skjermoppsett]] | data (format 2), 1.71, 1.147 | `screens` | F57 |
| Sider i guideboka (`guide/<språk>/*.md`), uten kode | [[docs/Guidebok\|Guidebok]] | punkt 695 | | |
| Effekter, lys, lyd, modeller som beveger seg og egne partikler | [[docs/Effekter-fra-addons\|Effekter fra addons]] | 1.0, 1.38, 1.55, 1.117, 1.206, punkt 593 | `fx`, `fx_models`, `fx_screens`, `vehicle_fx`, `fx_screen_shapes` | F54, F55, F56, F58 |

Andre dokumenter som hører til API-et: [[docs/Blokkfysikk|Blokkfysikk]], [[docs/Byggeblokker|Byggeblokker]], [[docs/Trapper og halvblokker|Trapper og halvblokker]], [[docs/Blokkmodeller|Blokkmodeller]], [[docs/Kategorier|Kategorier]], [[docs/Lyd|Lyd]], [[docs/Språk|Språk]], [[docs/Spawn|Spawn]], [[docs/Terrengprofil|Terrengprofil]], [[docs/Terrengstoffer|Terrengstoffer]], [[docs/Hvelv-og-hulestrukturer|Hvelv og hulestrukturer]], [[docs/Heis-og-tog|Heis og tog]], [[docs/Transportoppdrag|Transportoppdrag]], [[docs/Nett-i-spillet|Nett i spillet]], [[docs/Taster-fra-addons|Taster fra addons]], [[docs/Valgfrie-avhengigheter|Valgfrie avhengigheter]], [[docs/Addon-mapper-og-zip|Addon-mapper og zip]], [[docs/Addon-marked|Hent addons]], [[docs/Base-addon|Base-addon]], [[docs/Plassholdere|Plassholdere]] og [[docs/Flerspiller|Flerspiller]].

## Alle funksjonene
Signaturene er hentet fra koden (`tools/addon_api.json`). Den fullstendige lista, generert og alltid komplett, står i [[docs/API-liste|API-liste]]; lista under er ordnet etter tema og kan henge etter. Tillatelsen et kall trenger står i parentes. Hva hvert kall gjør, står i dokumentet for området.

**Addonen selv: mappe, `mod.json`, versjon, avhengigheter** ([[docs/Moddutvikling|Moddutvikling]]):

- `tnx.register_extension_point(definition)`
- `tnx.extend(point, id, data)`
- `tnx.info()`
- `tnx.log(level, text)`
- `tnx.register_lang(locale, strings [, name])`
- `tnx.register_command(definition)`
- `tnx.extensions.has(point)`
- `tnx.extensions.points()`
- `tnx.extensions.list(point)`
- `tnx.extensions.get(point, id)`
- `tnx.mods.version(id)`
- `tnx.mods.is_loaded(id)`

**Tillatelser og regler per addon** ([[docs/Tillatelser|Tillatelser]]):

- `tnx.permissions.has(name)`
- `tnx.permissions.list()`
- `tnx.permissions.all()`

**Innstillinger per addon og verdens regler** ([[docs/HUD-og-innstillinger|HUD og innstillinger]]):

- `tnx.settings.get(id [, player])`
- `tnx.settings.all([player])`
- `tnx.rules.get(name [, world])`
- `tnx.rules.all([world])`
- `tnx.rules.set(name, value [, world])` (API 1.137)

**Stabler med tilstand gjennom lagre, nett og maskiner** ([[docs/Stabler-med-tilstand|Stabler med tilstand]]):

- `tnx.items.key(item [, data])`
- `tnx.items.split_key(key)`
- `tnx.items.key_state(key [, type])`
- `tnx.items.key_with_state(key, type, values)`
- `tnx.machines.slot(x, y, z, slot)`
- `tnx.machines.set_slot(x, y, z, slot, key [, count])` (`world.edit`)

**Addon-data per verden** ([[docs/Addon-data|Addon data]]):

- `tnx.data.get(key)`
- `tnx.data.set(key, value)` (data.store)
- `tnx.data.remove(key)`
- `tnx.data.keys()`
- `tnx.data.clear()`
- `tnx.data.version()`
- `tnx.data.usage()`

**Slå av og erstatte ting fra andre addons** ([[docs/Disable|Disable]]):

- `tnx.disable(spec)`
- `tnx.disable_item(id)`
- `tnx.modify_item(id, changes)`
- `tnx.disable_biomes(list)`
- `tnx.replace_biomes(table)`
- `tnx.replace_recipe(definition)`
- `tnx.remove_recipe(id)`
- `tnx.remove_recipes_for(item_id)`
- `tnx.lock_recipe(id, unlock)`

**Komponenter, materialer og tilstand per blokk** ([[docs/Komponenter|Komponenter]]):

- `tnx.register_component_type(definition)`
- `tnx.register_material(definition)`
- `tnx.set_components(target, spec)`
- `tnx.materials.get(id)`
- `tnx.materials.list()`
- `tnx.components.get(target)`
- `tnx.components.type(id)`
- `tnx.components.get_block(x, y, z [, type])`
- `tnx.components.set_block(x, y, z, type, values)` (world.edit)

**Blokker og verden** ([[docs/Moddutvikling|Moddutvikling]]):

- `tnx.register_block(definition)`
- `tnx.world.dig(x, y, z, options)` (world.edit)
- `tnx.world.can_dig(x, y, z, options)`
- `tnx.world.explode(x, y, z, radius [, options])` (world.explode)
- `tnx.world.block_exists(id)`
- `tnx.world.has_tag(id, tag)`
- `tnx.world.get_block(x, y, z)`
- `tnx.world.set_block(x, y, z, id)` (world.edit)
- `tnx.world.move_region(x1, y1, z1, x2, y2, z2, dx, dy, dz [, tag])` (world.edit)
- `tnx.world.can_move_region(x1, y1, z1, x2, y2, z2, dx, dy, dz)`

**Gjenstander, verktøy, utstyr og inventar** ([[docs/Gjenstander-API|Gjenstander API]]):

- `tnx.register_item(definition)`
- `tnx.register_tool_type(definition)`
- `tnx.register_tool_material(definition)`
- `tnx.register_equipment_slot(definition)`
- `tnx.register_category(definition)`
- `tnx.add_to_tag(tag, members)`
- `tnx.inventory.give(player, item, count [, data])` (players.items)
- `tnx.inventory.take(player, item, count)` (players.items)
- `tnx.inventory.count(player, item)`
- `tnx.inventory.held(player)`
- `tnx.inventory.set_held_data(player, data)` (players.items)
- `tnx.items.exists(id)`
- `tnx.items.drop(item, count, x, y, z)` (players.items)
- `tnx.inventory.get_held_state(player [, type])`
- `tnx.inventory.set_held_state(player, type, values)` (players.items)
- `tnx.items.state_data(item, state)`, hele inventaret (API 1.110, [[docs/Inventar-fra-Lua|Inventar fra Lua]]):
- `tnx.inventory.list(player)`
- `tnx.inventory.get(player, slot)`
- `tnx.inventory.weight(player)`
- `tnx.inventory.get_state(player, slot [, type])`
- `tnx.inventory.move(player, from, to [, count])` (players.items)
- `tnx.inventory.take_slot(player, slot [, count])` (players.items)
- `tnx.inventory.set_slot(player, slot, item, count [, data])` (players.items)
- `tnx.inventory.set_slot_data(player, slot, data)` (players.items)
- `tnx.inventory.set_slot_state(player, slot, type, values)` (players.items)
- `tnx.inventory.select(player, slot)` (players.items), og bestilte deler (API 1.106, [[docs/Bestilte-deler|Bestilte deler]]): `on_demand` på gjenstander og blokker, `orders` i mod.json
- `tnx.order(id_or_list)`
- `tnx.items.ordered(id)`
- `tnx.items.orders(id)`. Væskebeholdere (API 1.167, [[docs/Væskebeholdere|Væskebeholdere]]): `container`, `fluid` og `leftover` på gjenstander
- `tnx.items.fluid(item)`
- `tnx.items.filled(container, fluid)`
- `tnx.inventory.fill_held(player, fluid [, available])` og
- `tnx.inventory.empty_held(player [, fluid])` (players.items). Virker også på dedikert server fra API 1.65 ([[docs/Flerspiller|Flerspiller]] «Inventaret på serveren»)

**Oppskrifter og stasjoner** ([[docs/Crafting|Crafting]]):

- `tnx.register_recipe(definition)`
- `tnx.register_station(definition)`
- `tnx.register_assembly(definition)`
- `tnx.register_station_module(definition)`
- `tnx.recipes.list([filter])`
- `tnx.recipes.get(id)`
- `tnx.recipes.for_item(item)`
- `tnx.recipes.uses(item)` (API 1.67)
- `tnx.recipes.plan(request)`: mellomledd, rekkefølge og det som mangler (punkt 875)
- `tnx.recipes.locked(player, id)`

**Verdensgenerering: terreng, biomer, malm, strukturer, veier** ([[docs/Moddutvikling|Moddutvikling]]):

- `tnx.register_ore(definition)`
- `tnx.register_pool(definition)`
- `tnx.register_biome(definition)`
- `tnx.biome_options(list)`
- `tnx.biome_roles(table)`
- `tnx.terrain_profile(table)`
- `tnx.register_structure(definition)`
- `tnx.register_road(definition)`
- `tnx.on_generate(options, function)`

**Finne genererte strukturer** ([[docs/Strukturer-fra-Lua|Strukturer fra Lua]]):

- `tnx.structures.find(x, z, radius [, filter])`
- `tnx.structures.nearest(x, z [, filter])` (API 1.116)

**Huler fra addons** ([[docs/Huler-fra-addons|Huler fra addons]]):

- `tnx.register_cave(definition)`
- `tnx.register_landform(definition)`, punkt 540 ([[docs/Landformer|Landformer]])

**Vær, kalender, vind og temperatur** ([[docs/Miljo|Miljo]]):

- `tnx.register_weather(definition)`
- `tnx.register_climate(definition)`
- `tnx.register_wind_effect(definition)`
- `tnx.register_season_profile(definition)`
- `tnx.register_biome_color(definition)`
- `tnx.calendar.get()`
- `tnx.calendar.set_time(hour)` (weather.control)
- `tnx.calendar.set_speed(factor)` (weather.control)
- `tnx.wind.get([frame])`
- `tnx.wind.at(x, y, z)`
- `tnx.wind.set(definition)` (weather.control)
- `tnx.wind.clear()` (weather.control)
- `tnx.climate.at(x, y, z)`
- `tnx.climate.at_many(list)`
- `tnx.climate.felt(who [, { wearing }])`
- `tnx.climate.set_wetness(who, wetness)` (entities.edit)
- `tnx.climate.temperature(x, y, z)`
- `tnx.climate.add_source(id, x, y, z, definition)`
- `tnx.climate.remove_source(id)`
- `tnx.climate.clear_sources()`
- `tnx.climate.sources()`
- `tnx.register_pollutant(definition)` (punkt 854, [[docs/Forurensing|Forurensing]]); blokkfeltet `pollution`
- `tnx.pollution.at(x, y, z)`
- `tnx.pollution.at_many(list)`
- `tnx.pollution.block(x, y, z)`
- `tnx.pollution.clear([id])` (world.edit)
- `tnx.pollution.configure(id, changes)`
- `tnx.pollution.emit(id, x, y, z, amount [, height])` (world.edit)
- `tnx.pollution.set_block(x, y, z, definition or nil)` (world.edit)
- `tnx.pollution.stats()`
- `tnx.weather.get([frame])`
- `tnx.weather.set(id [, seconds [, frame]])` (weather.control)

**Dimensjoner (flere verdener)** ([[docs/Dimensjoner|Dimensjoner]]):

- `tnx.register_dimension(definition)`
- `tnx.dimensions.allow_weather(dimension, weather)`
- `tnx.dimensions.list()`
- `tnx.dimensions.info(id or frame)`
- `tnx.dimensions.frame(id)`
- `tnx.dimensions.create(definition)`
- `tnx.dimensions.remove(id)`
- `tnx.dimensions.set_border(id or frame, border)`
- `tnx.dimensions.inside_border(x, y, z)`
- `tnx.mobs.teleport(uid, x, y, z)`
- `tnx.entities.teleport(ref, x, y, z)`
- `tnx.subgrids.teleport(id, pos)`

**Heis og tog (blokksteg) og kjøretøy med eget rutenett** ([[docs/Subgrids|Subgrids]]):

- `tnx.subgrids.assemble(x1, y1, z1, x2, y2, z2 [, tag])` (world.edit)
- `tnx.subgrids.assemble_connected(x, y, z [, { stop, tag, check }])` (world.edit)
- `tnx.subgrids.disassemble(id)` (world.edit)
- `tnx.subgrids.move_to(id, { x, y, z, yaw, pitch, roll, speed, turn_speed, accel, decel })` (world.edit)
- `tnx.subgrids.move_by(id, { forward, left, up, turn, pitch, roll, speed, turn_speed, accel, decel })` (world.edit)
- `tnx.subgrids.turn(id, angle [, radius [, speed [, { accel, decel }]]])` (world.edit)
- `tnx.subgrids.stop(id)` (world.edit)
- `tnx.subgrids.set_ease(id, accel [, decel])` (world.edit)
- `tnx.subgrids.set_collide(id, on [, clearance])` (world.edit)
- `tnx.subgrids.stops(x, y, z)`
- `tnx.subgrids.get(id)`
- `tnx.subgrids.list([frame])`
- `tnx.subgrids.to_world(id, x, y, z)`
- `tnx.subgrids.to_local(id, x, y, z)`
- `tnx.paths.get(id)`
- `tnx.paths.list()`
- `tnx.paths.remove(id)`
- `tnx.paths.at(id, t)`
- `tnx.paths.nearest(id, x, y, z)`
- `tnx.physics.sample(x, y, z)`
- `tnx.physics.submerged(x, y, z)`
- `tnx.subgrids.couplers(id)`
- `tnx.subgrids.remove_coupler(id, name)`
- `tnx.subgrids.couplers_near(id, coupler [, range])`
- `tnx.subgrids.decouple(id, coupler)`
- `tnx.subgrids.train(id)` (koblinger, [[docs/Kjoretoyfysikk|Kjøretøyfysikk]])
- `tnx.subgrids.leave(id)`
- `tnx.subgrids.carried(id)`
- `tnx.subgrids.set_hit_vehicles(id, on)` (om bord og kollisjon mellom kjøretøy)

**Kurver som modell** ([[docs/Kurver|Kurver]]):

- `tnx.register_curve_profile(definition)`
- `tnx.curves.create(id, { profile, points | from, to, sag, smooth, loop, path, attach })`
- `tnx.curves.remove(id)`
- `tnx.curves.get(id)`
- `tnx.curves.list([mod])`
- `tnx.curves.at(id, distance)`
- `tnx.curves.nearest(id, x, y, z)`
- `tnx.curves.at_point(x, y, z)`
- `tnx.curves.profiles()`
- `tnx.register_attach_points(definition)`
- `tnx.curves.attach_points(x, y, z)`

**Chunkloading og fjernsimulering** ([[docs/Chunkloading|Chunkloading]]):

- `tnx.chunks.hold(name, x1, y1, z1, x2, y2, z2)` (chunks.hold)
- `tnx.chunks.release(name)`
- `tnx.chunks.release_all()`
- `tnx.chunks.list()`
- `tnx.chunks.budget()`
- `tnx.chunks.is_loaded(x, y, z)`

**Tid borte for blokker og verdens klokke** ([[docs/Oppdateringsprofiler|Oppdateringsprofiler]]):

- `tnx.register_crop(definition)` (punkt 815, [[docs/Dyrking|Dyrking]]): en åkerplante som motoren lar vokse
- `tnx.register_update(definition)`
- `tnx.updates.now()`
- `tnx.updates.limits()`
- `tnx.updates.stats()`
- `tnx.updates.set(pos, intervals)`
- `tnx.updates.request(pos)`
- `tnx.updates.info(pos)` (API 1.70). Hendelsene `block_update` (også med fast takt `near`/`away`, API 1.63, og `reason = "request"`, API 1.70) og `updates_stretched` (med `scope`, API 1.70). Dyr uten spiller nær: `mob_away`. Maskiner (`update` i `register_machine`, API 1.66), nett (`update` i `register_grid_node`, API 1.69), signalnett (`update` i `register_signal_node`) og multiblokker (`update` i `register_multiblock`, API 1.70) i lange steg. Budsjett per addon og serverprofiler: `rules.addons.updates.addon_away_ms`, `rules.addons.server`.

**Områder med eier og rettigheter** ([[docs/Omrader|Omrader]]):

- `tnx.areas.create(owner, area)` (entities.edit)
- `tnx.areas.update(id, changes)` (entities.edit)
- `tnx.areas.remove(id)` (entities.edit)
- `tnx.areas.set_owner(id, owner)` (entities.edit)
- `tnx.areas.set_role(id, entity, role)` (entities.edit)
- `tnx.areas.get(id)`
- `tnx.areas.list([filter])`
- `tnx.areas.at(pos)`
- `tnx.areas.can(entity, right, pos)`
- `tnx.areas.rights(entity, pos)`

**Småting i API 1.120** ([[docs/Smaating-1-120|Småting i API 1.120]]):

- `tnx.world.light(x, y, z)`
- `tnx.climate.radiation(x, y, z)`; blokkfeltene `radiation` og `shield` (punkt 752)
- `tnx.sound.music(player, id [, options])`
- `tnx.sound.ambient(player, id [, options])`
- `tnx.sound.playing(player)`
- `tnx.mods.time([addon])`
- `tnx.mods.times()`
- `tnx.settings.of_player(player)`; månen i `calendar.get`, `radiation` i `register_dimension` og `climate.add_source`, versjonskrav i `depends`, `settings.get(id, player)`, `save = true` på tidtakere og klimakilder

**Ruter** ([[docs/Ruter|Ruter]]):

- `tnx.routes.create(id, def)`
- `tnx.routes.remove(id)`
- `tnx.routes.get(id)`
- `tnx.routes.list([mod])`
- `tnx.routes.pause(id [, on])`
- `tnx.routes.depart(id)`
- `tnx.routes.go_to(id, index)`
- `tnx.routes.set_cargo(id, item, count)`; `stop_at` i `subgrids.follow`

**Veinavigasjon** ([[docs/Veinavigasjon|Veinavigasjon]]):

- `tnx.subgrids.drive(id, to [, valg])`
- `tnx.subgrids.plan_drive(id, to [, valg])`; ruter med kjøretøy uten `path`

**Småverktøy** ([[docs/Smaaverktoy|Småverktøy]]):

- `tnx.timers.after(seconds [, name] [, data] [, options])`
- `tnx.timers.every(seconds [, name] [, data] [, options])`
- `tnx.timers.cancel(id_or_name)`
- `tnx.timers.list()`
- `tnx.world.scan(x1, y1, z1, x2, y2, z2 [, options])`
- `tnx.world.raycast(x, y, z, dx, dy, dz [, options])`. Hendelsene `timer`, `area_entered` og `area_left`

**Prosjektiler, treffsoner og seter** ([[docs/Prosjektiler-og-seter|Prosjektiler og seter]]):

- `tnx.projectiles.spawn(x, y, z, vx, vy, vz [, options])`
- `tnx.projectiles.remove(id)`
- `tnx.projectiles.get(id)`
- `tnx.projectiles.list()`
- `tnx.register_hitzones(id, zones)`
- `tnx.hitzones.get(id)`
- `tnx.hitzones.at(entity, x, y, z)`
- `tnx.seats.sit(rider, target [, options])` (players.move eller mobs.control)
- `tnx.seats.leave(rider)`
- `tnx.seats.get(rider)`
- `tnx.seats.input(rider)`
- `tnx.seats.riders(target)`
- `tnx.seats.list()`. Hendelsene `projectile_hit`, `projectile_expired`, `seat_entered`, `seat_left` og `seat_input`
- `tnx.players.list()` har `look` og `eye` for å sikte (API 1.68)

**Væsker og gass** ([[docs/Væsker-og-gass|Væsker og gass]]):

- `tnx.register_fluid(definition)`
- `tnx.fluids.get(id)`
- `tnx.fluids.list()`
- `tnx.fluids.at(x, y, z)`
- `tnx.fluids.take(x, y, z [, max])`
- `tnx.fluids.place(x, y, z, id, amount)`
- `tnx.fluids.temperature(x, y, z)`
- `tnx.fluids.heat(x, y, z, joules)`
- `tnx.fluids.set_temperature(x, y, z, degrees)` (API 1.75, [[docs/Væsketemperatur|Væsketemperatur]]), hendelsen `fluid_phase_changed`

**Ressurser og nett (energi, væske, ting)** ([[docs/Energi-og-nett|Energi og nett]]):

- `tnx.register_resource(definition)`
- `tnx.register_grid_node(definition)`
- `tnx.register_grid_node_type(definition)`
- `tnx.bind_grid_node(binding)`
- `tnx.grid.node_types([mod])`
- `tnx.grid.set_variant(x, y, z, block [, player])`
- `tnx.grid.info(x, y, z)`
- `tnx.grid.members(x, y, z [, options])`
- `tnx.grid.converter(x, y, z)`
- `tnx.grid.converters([filter])`
- `tnx.grid.set(x, y, z, values)`

**Transport i nettet og transportoppdrag** ([[docs/Transport-i-nettet|Transport i nettet]]):

- `tnx.transport.order(request)` (world.edit)
- `tnx.transport.orders()`
- `tnx.transport.order_info(id)`
- `tnx.transport.cancel_order(id)`
- `tnx.transport.pause_order(id, paused)`
- `tnx.transport.contents(x, y, z)`
- `tnx.transport.insert(x, y, z, id, amount)` (world.edit)
- `tnx.transport.extract(x, y, z, id, amount [, token])` (world.edit)
- `tnx.transport.reserve(x, y, z, id, amount)`
- `tnx.transport.release(token)`
- `tnx.transport.reservations()`
- `tnx.transport.send(request)` (world.edit)
- `tnx.transport.cancel(id)`
- `tnx.transport.transfers()`
- `tnx.transport.set_filter(x, y, z, filter)` (world.edit)
- `tnx.transport.filter(x, y, z)`

**Signaler** ([[docs/Signal-og-data|Signal og data]]):

- `tnx.register_signal_node(definition)`
- `tnx.signal.info(x, y, z)`
- `tnx.signal.set(x, y, z, level)` (world.edit)
- `tnx.signal.send(x, y, z, data)`

**Romdeteksjon** ([[docs/Romdeteksjon|Romdeteksjon]]):

- `tnx.register_room_anchor(definition)`
- `tnx.rooms.enable([options])`
- `tnx.rooms.at(x, y, z)`
- `tnx.rooms.get(id)`
- `tnx.rooms.list([filter])`
- `tnx.rooms.contains(id, x, y, z)`
- `tnx.rooms.blocks(id [, options])`
- `tnx.rooms.trace(x, y, z [, options])`
- `tnx.rooms.watch(x, y, z, name)`
- `tnx.rooms.unwatch(name)`
- `tnx.rooms.probe(x, y, z)`
- `tnx.rooms.rescan(x, y, z)`
- `tnx.rooms.limits()`. Fra 1.84:
- `tnx.rooms.neighbors(id)`
- `tnx.rooms.of(ref)`
- `tnx.rooms.sweep(min, max)`. Hendelser: `room_formed`, `room_opened`, `room_sealed`, `room_changed`, `room_broken`, `rooms_scanned`. Blokkfeltene `seal` og (fra 1.84) `leak`.

**Atmosfære** ([[docs/Atmosfære|Atmosfære]], 1.92):

- `tnx.atmosphere.enable([{ heat_capacity }])`
- `tnx.atmosphere.at(x, y, z)`
- `tnx.atmosphere.get(room)`
- `tnx.atmosphere.of(ref)`
- `tnx.atmosphere.outside([world])`
- `tnx.atmosphere.set_outside(world, gases [, options])`
- `tnx.atmosphere.add_outside(world, gases [, options])`
- `tnx.atmosphere.set(room, { gases, temperature })`
- `tnx.atmosphere.add(room, gas, amount)`
- `tnx.atmosphere.take(room, gas, amount)`
- `tnx.atmosphere.heat(room, kj)`
- `tnx.atmosphere.limits()`. Fra 1.93:
- `tnx.atmosphere.transfer(from, to, gas, amount)`
- `tnx.atmosphere.set_flow(key, x, y, z, { gas, rate, power })`
- `tnx.atmosphere.clear_flow(key)`
- `tnx.atmosphere.flows()`
- `tnx.atmosphere.set_block(x, y, z, { heat, emits } or nil)`
- `tnx.atmosphere.block(x, y, z)`
- `tnx.atmosphere.watch(key, room, cond)`
- `tnx.atmosphere.unwatch(key)`
- `tnx.atmosphere.watches()`, og `vent` på gasslagre. Hendelser: `atmosphere_breach`, `atmosphere_lost`, `atmosphere_crossed` (1.93). Blokkfeltene `insulation`, `heat` og `emits`, og `atmosphere` i `register_dimension`. Ingen gasser i kjernen: addonen gir verdenen luft.

**Trådløse signaler** ([[docs/Trådløse-signaler|Trådløse signaler]]):

- `tnx.register_wireless_node(definition)`
- `tnx.wireless.info(x, y, z)`
- `tnx.wireless.set(x, y, z, level)` (world.edit)
- `tnx.wireless.send(x, y, z, data)`
- `tnx.wireless.set_channel(x, y, z, channel)` (world.edit)

**Maskiner, drivverk og produksjonsplan** ([[docs/Maskiner-og-produksjon|Maskiner og produksjon]]):

- `tnx.register_machine(definition)`
- `tnx.register_machine_recipe(definition)`
- `tnx.machines.info(x, y, z)`
- `tnx.machines.list([machine])`
- `tnx.machines.summary()`
- `tnx.machines.types()`
- `tnx.machines.insert(x, y, z, id, amount)` (world.edit)
- `tnx.machines.extract(x, y, z, id, amount)` (world.edit)
- `tnx.machines.drain(x, y, z)` (world.edit)
- `tnx.machines.configure(x, y, z, options)` (world.edit)
- `tnx.machines.set_state(x, y, z, state [, reason])` (world.edit, API 1.114)
- `tnx.production.plan(request)`
- `tnx.production.recipes([filter])`

**Multiblokker** ([[docs/Multiblokker|Multiblokker]]):

- `tnx.register_multiblock(definition)`
- `tnx.multiblock.info(x, y, z)`
- `tnx.multiblock.set_fill(x, y, z, fill)` (world.edit)
- `tnx.multiblock.check(id, x, y, z)`
- `tnx.multiblock.list([id])`

**Byggehjelp** ([[docs/Byggehjelp|Byggehjelp]]):

- `tnx.multiblock.plan(id, x, y, z [, options])`
- `tnx.build.preview(player, id, cells [, options])`
- `tnx.build.clear_preview(player [, id])`
- `tnx.build.previews(player)`
- `tnx.build.place(cells, options)` (world.edit)

**PLS (programmerbare blokker)** ([[docs/PLS|PLS]]):

- `tnx.register_plc(definition)`
- `tnx.plc.set_program(x, y, z, source)` (world.edit)
- `tnx.plc.program(x, y, z)`
- `tnx.plc.status(x, y, z)`
- `tnx.plc.start(x, y, z)` (world.edit)
- `tnx.plc.stop(x, y, z)` (world.edit)
- `tnx.plc.set_vars(x, y, z, vars)` (world.edit)
- `tnx.plc.list()`

**I/O og buss** ([[docs/IO-og-buss|I/O og buss]]):

- `tnx.register_io(definition)`
- `tnx.register_bus_node(definition)`
- `tnx.io.functions(x, y, z)`
- `tnx.io.read(x, y, z [, name])`
- `tnx.bus.devices(x, y, z)`
- `tnx.bus.set_name(x, y, z, name)` (world.edit)

**Dyr** ([[docs/Mobs|Mobs]]):

- `tnx.register_mob(definition)`
- `tnx.register_behavior(definition)`
- `tnx.mobs.spawn(id, x, y, z)` (mobs.control)
- `tnx.mobs.list()`
- `tnx.mobs.damage(uid, amount)` (mobs.control)
- `tnx.mobs.steer(uid, x, z [, run [, seconds]])` (mobs.control)
- `tnx.mobs.stand(uid [, seconds])` (mobs.control)
- `tnx.mobs.kill(uid)` (mobs.control), og for ett dyr (API 1.105, «Dyr fra addons» i [[docs/Mobs|Mobs]]):
- `tnx.mobs.say(target, text, args)` (mobs.control), kort replikk i en snakkeboble over hodet, punkt 732 ([[docs/Utseende-og-bygging|Utseende og bygging]])
- `tnx.mobs.set_label(target, label)` (mobs.control), navn og status over hodet, punkt 607 ([[docs/Utseende-og-bygging|Utseende og bygging]])
- `tnx.mobs.set_scale(uid, scale)`
- `tnx.mobs.set_data(uid, key, value)`
- `tnx.mobs.remove(uid)`
- `tnx.mobs.set_type(uid, id)`
- `tnx.mobs.set_behavior(uid, behavior, on)`
- `tnx.mobs.follow(uid, target [, options])` (alle mobs.control); hendelsene `mob_used` og `mob_removed`; dyr del 2 (API 1.119, «Dyr del 2»):
- `tnx.mobs.attack(uid, target [, options])`
- `tnx.mobs.noise(x, y, z, radius [, kind])`
- `tnx.mobs.equip(uid, slot, item)`
- `tnx.mobs.unequip(uid, slot)` (alle mobs.control)
- `tnx.mobs.senses(uid)`
- `tnx.mobs.equipment(uid)`, `senses` og `equipment` i `register_mob`, `act` for dyr og `act = { attack }`; hendelsene `mob_attack_ended`, `mob_arrived`, `mob_stuck`, `mob_saw`, `mob_lost_sight`, `mob_heard`, `mob_equipped`, `mob_unequipped` Klipp på dyret ([[docs/Modeller-og-animasjoner|Modeller og animasjoner]]):
- `tnx.mobs.play_clip(uid, clip [, options])` og
- `tnx.mobs.stop_clip(uid)` (mobs.control).

**NPC-er** ([[docs/NPC-API|NPC API]]):

- `tnx.npcs.create(id, type, x, y, z [, name [, owner [, yaw]]])` (mobs.control)
- `tnx.npcs.remove(id)` (mobs.control)
- `tnx.npcs.move_to(id, x, y, z [, reach [, via]])` (mobs.control)
- `tnx.npcs.set_yaw(id, yaw)` (mobs.control), punkt 583
- `tnx.npcs.set_pace(id, factor)` (mobs.control), punkt 872
- `tnx.npcs.cancel(id)` (mobs.control)
- `tnx.npcs.give(id, item, count)` (mobs.control)
- `tnx.npcs.take(id, item, count)` (mobs.control)
- `tnx.npcs.place(id, x, y, z, block [, facing])` (world.edit)
- `tnx.npcs.build(id, structure, x, y, z [, rotation [, options]])` (world.edit)
- `tnx.npcs.order(id, player, structure, x, y, z [, rotation [, options]])` (mobs.control)
- `tnx.npcs.protect_area(area, x1, y1, z1, x2, y2, z2 [, owner])` (mobs.control)
- `tnx.npcs.unprotect_area(area)` (mobs.control)
- `tnx.npcs.list()`
- `tnx.npcs.get(id)`; høyreklikk gir hendelsen `npc_used` (API 1.109)

**Spilleren** ([[docs/Gjenstander-API|Gjenstander API]]):

- `tnx.players.damage(player, amount [, cause])` (players.affect)
- `tnx.players.heal(player, amount)` (players.affect)
- `tnx.players.feed(player, amount)` (players.affect)
- `tnx.players.list()` (med `name`, punkt 853)
- `tnx.players.teleport(id, x, y, z)` (players.move)
- `tnx.players.message(id, key [, args])` Animasjoner ([[docs/Modeller-og-animasjoner|Modeller og animasjoner]]):
- `tnx.players.play_animation(player, id [, options])`
- `tnx.players.stop_animation(player)`
- `tnx.players.animation(player)`.

**Egne entitetsslag** ([[docs/Entitetsslag|Entitetsslag]]):

- `tnx.register_entity_kind(definition)`
- `tnx.ents.spawn(id, kind, x, y, z [, name [, owner [, yaw]]])` (mobs.control)
- `tnx.ents.remove(id)` (mobs.control)
- `tnx.ents.move_to(id, x, y, z [, reach [, via]])` (mobs.control)
- `tnx.ents.follow(id, path [, options])` (mobs.control)
- `tnx.ents.set_yaw(id, yaw)` (mobs.control), punkt 583
- `tnx.ents.cancel(id)` (mobs.control)
- `tnx.ents.give(id, item, count)` (mobs.control)
- `tnx.ents.take(id, item, count)` (mobs.control)
- `tnx.ents.get(id)`
- `tnx.ents.list([kind])`
- `tnx.ents.kinds()`
- `tnx.ents.equip(id, slot, item)` (mobs.control)
- `tnx.ents.unequip(id, slot)` (mobs.control)
- `tnx.ents.equipment(id)`
- `tnx.ents.tame(id, owner [, options])` (mobs.control, entities.edit)
- `tnx.ents.untame(id)` (mobs.control, entities.edit); høyreklikk gir hendelsen `ent_used` (API 1.109)

**Entiteter, relasjoner, eierskap og grupper** ([[docs/Entiteter|Entiteter]]):

- `tnx.register_relation(definition)`
- `tnx.register_group(definition)`
- `tnx.entities.list([filter])`
- `tnx.entities.get(ref)`
- `tnx.entities.ref(target)`
- `tnx.entities.state(ref [, type])`
- `tnx.entities.set_state(ref, type, values)` (entities.edit)
- `tnx.entities.relate(from, relation, to [, value])` (entities.edit)
- `tnx.entities.unrelate(from, relation, to)` (entities.edit)
- `tnx.entities.relation(from, relation, to)`
- `tnx.entities.relations(ref [, relation [, direction]])`
- `tnx.entities.set_owner(ref, owner)` (entities.edit)
- `tnx.entities.owner(ref)`
- `tnx.entities.owned(owner)`
- `tnx.entities.join(ref, group [, rank])` (entities.edit)
- `tnx.entities.leave(ref, group)` (entities.edit)
- `tnx.entities.groups(ref)`
- `tnx.entities.members(group)`
- `tnx.entities.relation_types()`
- `tnx.entities.group_types()`

**Skade og statuseffekter** ([[docs/Skade-og-effekter|Skade og effekter]]):

- `tnx.register_damage_type(definition)`
- `tnx.register_status_effect(definition)`
- `tnx.damage.types()`
- `tnx.damage.deal(target, amount, type)`
- `tnx.effects.types()`
- `tnx.effects.apply(target, effect [, options])`
- `tnx.effects.remove(target, effect)`
- `tnx.effects.clear(target)`
- `tnx.effects.list(target)`
- `tnx.effects.has(target, effect)`
- `tnx.effects.modifier(target, name)`

**Behov og hukommelse** ([[docs/Behov-og-hukommelse|Behov og hukommelse]]):

- `tnx.register_need(definition)`
- `tnx.needs.types()`
- `tnx.needs.get(ref, need)`
- `tnx.needs.list(ref)`
- `tnx.needs.set(ref, need, value)` (entities.edit)
- `tnx.needs.add(ref, need, amount)` (entities.edit)
- `tnx.needs.remove(ref, need)` (entities.edit)
- `tnx.memory.remember(ref, key, value [, seconds])` (entities.edit)
- `tnx.memory.recall(ref, key)`
- `tnx.memory.forget(ref, key)` (entities.edit)
- `tnx.memory.list(ref)`

**Livssyklus og målsett** ([[docs/Livssyklus-og-atferd|Livssyklus og atferd]]):

- `tnx.register_life_cycle(definition)`
- `tnx.register_goal_set(definition)`
- `tnx.life.types()`
- `tnx.life.start(ref, cycle [, age])` (entities.edit)
- `tnx.life.stop(ref)` (entities.edit)
- `tnx.life.get(ref)`
- `tnx.life.set_age(ref, age)` (entities.edit)
- `tnx.life.breed(a, b)` (entities.edit)
- `tnx.goals.types()`
- `tnx.goals.assign(ref, set)` (entities.edit)
- `tnx.goals.unassign(ref)` (entities.edit)
- `tnx.goals.get(ref)`
- `tnx.goals.evaluate(ref, set)`. Fra 1.85: `act` på regler og betingelsen `shift`.

**Jobbkø** ([[docs/Jobbko|Jobbkø]]):

- `tnx.jobs.post(job)` (entities.edit)
- `tnx.jobs.get(id)`
- `tnx.jobs.list([board [, kind]])`
- `tnx.jobs.claim(worker [, board])` (entities.edit)
- `tnx.jobs.take(id, worker)` (entities.edit)
- `tnx.jobs.renew(id, worker)` (entities.edit)
- `tnx.jobs.release(id, worker [, reason])` (entities.edit)
- `tnx.jobs.done(id, worker)` (entities.edit)
- `tnx.jobs.cancel(id)` (entities.edit)
- `tnx.jobs.set_priority(id, priority)` (entities.edit)
- `tnx.jobs.set_data(id, data)` (entities.edit)
- `tnx.jobs.of(worker)`
- `tnx.jobs.join(worker, board [, shift])` (entities.edit)
- `tnx.jobs.leave(worker [, board])` (entities.edit)
- `tnx.jobs.worker(worker)`
- `tnx.jobs.add_store(board, x, y, z)` (entities.edit)
- `tnx.jobs.remove_store(board, x, y, z)` (entities.edit)
- `tnx.jobs.stores(board)`. Fra 1.87: `after` på jobber. Hendelser: `job_posted`, `job_claimed`, `job_released`, `job_done`, `job_cancelled`, `job_arrived`.

**Ferdigheter og opplåsing** ([[docs/Ferdigheter|Ferdigheter]]):

- `tnx.register_skill(definition)`
- `tnx.register_unlock(definition)`
- `tnx.register_age({ id, after | under, icon })`
- `tnx.register_tech(item, { needs })`
- `tnx.tech.ages([player])`
- `tnx.tech.missing(player, item)`
- `tnx.skills.types()`
- `tnx.skills.unlock_types()`
- `tnx.skills.get(ref, skill)`
- `tnx.skills.list(ref)`
- `tnx.skills.add_xp(ref, skill, amount)` (entities.edit)
- `tnx.skills.set_level(ref, skill, level)` (entities.edit)
- `tnx.skills.has(ref, unlock)`
- `tnx.skills.can_unlock(ref, unlock)`
- `tnx.skills.unlock(ref, unlock [, force])` (entities.edit)
- `tnx.skills.forget(ref, unlock)` (entities.edit)
- `tnx.skills.unlocks(ref)`. Oppskrifter kan kreve opplåsinger med `requires_unlock` (API 1.62)

**Valuta og kontoer** ([[docs/Valuta|Valuta]]):

- `tnx.register_currency(definition)`
- `tnx.economy.currencies()`
- `tnx.economy.balance(ref, currency)`
- `tnx.economy.balances(ref)`
- `tnx.economy.give(ref, currency, amount [, reason])` (economy.edit)
- `tnx.economy.take(ref, currency, amount [, reason])` (economy.edit)
- `tnx.economy.transfer(from, to, currency, amount [, reason])` (economy.edit)
- `tnx.economy.exchange(a, b, deal [, reason])` (economy.edit)
- `tnx.trade.request(a, b, offer [, reason])` (economy.edit med penger, players.items med gjenstander)
- `tnx.trade.pending()`

**Kontrakter og oppdrag** ([[docs/Kontrakter|Kontrakter]]):

- `tnx.contracts.offer(from, to, definition)` (entities.edit)
- `tnx.contracts.accept(id, ref)` (entities.edit)
- `tnx.contracts.progress(id, counter, amount)` (entities.edit)
- `tnx.contracts.cancel(id [, reason])` (entities.edit)
- `tnx.contracts.get(id)`
- `tnx.contracts.list([filter])`. Betingelsene `kill`, `mine`, `craft`, `visit` og `deliver` sjekker motoren selv (API 1.62)

**Kister og gjenstander på bakken** ([[docs/Kister-og-gjenstander-pa-bakken|Kister og gjenstander på bakken]], API 1.81):

- `tnx.containers.list(x, y, z)`
- `tnx.containers.count(x, y, z, item)`
- `tnx.containers.insert(x, y, z, item, count [, options])` (world.edit)
- `tnx.containers.extract(x, y, z, item, count [, options])` (world.edit)
- `tnx.containers.move(from, to, item, count [, options])` (world.edit)
- `tnx.containers.clear(x, y, z [, options])` (world.edit)
- `tnx.drops.list([options])`
- `tnx.drops.get(uid)`
- `tnx.drops.spawn(item, count, x, y, z [, options])` (players.items)
- `tnx.drops.remove(uid [, count])` (players.items). `containers.*` leser og flytter innholdet i kister og ovner (`count` og `item` tar også `#merkelapp`); `drops.*` leser, legger ut og tar gjenstander som ligger på bakken.

**Kart og markører** ([[docs/Kart|Kart]]):

- `tnx.map.add_marker(owner, marker)` (entities.edit)
- `tnx.map.update_marker(id, changes)` (entities.edit)
- `tnx.map.remove_marker(id)` (entities.edit)
- `tnx.map.get(id)`
- `tnx.map.markers([filter])`
- `tnx.map.visible(player [, filter])` Fra 1.83:
- `tnx.map.explored/reveal/hide/exploration` (reveal og hide: entities.edit)
- `tnx.register_map_layer`
- `terrain`, `curves` og `press` i `map`-elementet, og `tnx.ui.live` med `{ markers }` (punkt 853)
- `tnx.map.layers/set_layer/layer_shown`, `follow` på markører og `fog` i `map`-elementet.

**HUD** ([[docs/HUD-og-innstillinger|HUD og innstillinger]]):

- `tnx.hud.set(player, id, definition)`
- `tnx.hud.remove(player, id)`
- `tnx.hud.clear(player)`
- `tnx.hud.list(player)`
- `tnx.notify(player, definition)`

**Vinduer og taster** ([[docs/Vinduer-fra-addons|Vinduer fra addons]]):

- `tnx.register_key(definition)`
- `tnx.ui.open(player, id, definition)`
- `tnx.ui.close(player, id)`
- `tnx.ui.fill_recipe(player, recipe)`
- `tnx.ui.list(player)`
- `tnx.ui.live(player, id, field, live)` ([[docs/Nodeeditor|Nodeeditor]])
- `tnx.ui.values(player, id)`

**Skjermer** ([[docs/Skjermoppsett|Skjermoppsett]]):

- `tnx.screens.open(player, id)`
- `tnx.screens.close(player [, id])`
- `tnx.screens.list()`
- `tnx.screens.set(player, name, value)`

**Effekter, lys og lyd** ([[docs/Effekter-fra-addons|Effekter fra addons]]):

- `tnx.play_sound(id [, x, y, z [, volume]])`
- `tnx.fx.play(x, y, z, definition)`
- `tnx.fx.set(id, x, y, z, definition)`
- `tnx.fx.remove(id)`
- `tnx.fx.clear()`
- `tnx.fx.list()`
- `tnx.register_particle(definition)`


## Hendelsene
Alle 204 står i tabellen «Hendelser» i [[docs/Moddutvikling|Moddutvikling]], med feltene i `e`. «Før»-hendelsene (`before_...`) kan stoppe eller endre det som skjer, og trenger tillatelsen `events.cancel`.

## Versjonene
Tabellen går til 1.213. Nyere versjoner står bare i [[docs/API-endringslogg|API-endringslogg]].

Hoveddelen øker når noe bryter gamle addons (ikke skjedd), deldelen når noe legges til. 1.44 og 1.49 finnes ikke: numrene ble hoppet over da PR-er ble renummerert før de ble merget.

| Versjon | Nytt |
|---|---|
| 1.0 | Blokker, væsker, gjenstander, oppskrifter, dyr, vær, verdensgenerering, NPC-er, hendelser, komponenter og materialer |
| 1.1 | `api` som område, `requires` |
| 1.2, 1.4, 1.5, 1.9 | «Før»-hendelser: blokkendring, skade på dyr, bruk av gjenstand, kiste, dør, innhøsting, arbeidsbenk, blokktilstand |
| 1.3 | `chunks.*` |
| 1.6 | Ressurser og nett |
| 1.7 | `data.*` |
| 1.8 | Tilstand per blokk fra GDScript |
| 1.10 | Tillatelser og regler per addon |
| 1.11 | Dyrehendelser og `mobs.*` på dedikert server, dyr i holdte chunker |
| 1.12 | Lagring, ventiler og porter i nettet, ressurstypene `item` og `fluid` |
| 1.13 | Multiblokker |
| 1.14 | Signaler, maskiner og produksjonsplan |
| 1.15 | Valgfrie avhengigheter og utvidbare registre |
| 1.16 | Ting med id over nettet: `transport.*`, filter, reservasjon, prioritet og tap |
| 1.17, 1.18 | Skadetyper, statuseffekter, tilstand på stabelen i hånden, `tnx:block_fields`, `before_player_damage` |
| 1.19 | Bevegelsestyper for navigasjon |
| 1.20 | Nett og maskiner vist i spillet, porter mot kister, overføring gjennom ventiler |
| 1.21 | PLS og transportoppdrag |
| 1.22 | Felles entitetsmodell, relasjoner, eierskap og grupper |
| 1.23 til 1.26 | Ferdigheter (1.23), valuta (1.24), kontrakter (1.25), kartmarkører (1.26) |
| 1.27, 1.28 | `entity_appeared`/`entity_left`, behov og hukommelse |
| 1.29 | `frame` i posisjoner |
| 1.30 | `world.move_region` (heis og tog) |
| 1.31 | Dimensjoner |
| 1.32 | Subgrids |
| 1.33 | Innstillinger per addon og HUD |
| 1.34, 1.35 | `world.has_tag`, helse i `entities.get` på server, fast uid for dyr |
| 1.36 | Vinduer fra addons |
| 1.37 | Områder |
| 1.38 | `fx.*` |
| 1.39 | Felles væsketyper, gass, inntak og utløp, trykk |
| 1.40 | `world.dig` |
| 1.41 | `machines.drain`, `before_machine_remove` |
| 1.42 | `map`-elementet i vinduer og `register_key` |
| 1.43 | Universelle maskiner |
| 1.45 | `register_cave` |
| 1.46 | Kalender, vind og klima som tjeneste |
| 1.47 | Strukturer i huler og hvelv |
| 1.48 | Drivverk for maskiner |
| 1.50 | Livssyklus og målsett |
| 1.51 | Veipynt i `register_road` |
| 1.52 | Verdens regler fra Lua (`rules.*`), `settings_changed`, `#merkelapp` og 24 oppføringer i transportfiltre |
| 1.53 | Faner og lister i vinduer, `notify` og `ui_changed` |
| 1.54 | Stabler beholder tilstanden gjennom lagre, nett og maskiner (stabelnøkler, plasser i maskiner) |
| 1.55 | Modeller som beveger seg i effekter (`model`), egne partikkeltyper (`register_particle`), maskinflagget `unloaded` |
| 1.56 | Håndbryter på maskiner: `manual` Av har forrang over signal, PLS og andre addons |
| 1.57 | Byggehjelp: `multiblock.plan`, forhåndsvisning (`build.preview`) og autobygg (`build.place`) |
| 1.58 | Hendelsen `block_used`: høyreklikk på en blokk |
| 1.59 | Crafting-rutenettet: oppskriftstypene `shaped` og `shapeless` |
| 1.60 | Tid borte for blokker: `register_update`, `block_update` med `dt`, `updates.*`, søvn som `dt`, takter som innstillinger (`rules.addons.sim`), måling per system |
| 1.61 | Dyr, NPC-er og gjenstander i andre verdener (`frame` i `mobs.spawn`, `npcs.create`, `items.drop`), `players.teleport` på dedikert server |
| 1.62 | Handel med penger og gjenstander i én operasjon (`trade.request`, `before_trade`, `trade_done`, `trade_failed`), kontraktsbetingelser motoren sjekker i verden (`kill`, `mine`, `craft`, `visit`, `deliver`), `requires_unlock` i oppskrifter |
| 1.63 | Fast takt for blokker (`near`, `away` i `register_update`, `block_update` med `reason = "interval"` og `mode`), `updates_stretched`, dyr uten spiller nær roamer ikke og får tiden som `mob_away` |
| 1.64 | NPC-er uten spiller nær gjør jobbene i grove steg (ingen ny funksjon) |
| 1.65 | Inventaret på dedikert server: `inventory.*`, gjenstandshendelsene med spillerens id, handel og `deliver` mellom spillere (protokoll 23) |
| 1.66 | Maskiner og PLS i grove steg uten spiller nær (`update` på `register_machine`, `away_period` på `register_plc`, flere sykluser per steg, `count` i `machine_done`), lagrede hold (`holds.json`) |
| 1.67 | Småverktøy: lese crafting-oppskrifter (`recipes.*`), tidtakere (`timers.*`, `timer`), `world.scan`, `world.raycast`, `area_entered` og `area_left` |
| 1.68 | Prosjektiler (`projectiles.*`), treffsoner (`register_hitzones`, `hitzones.*`), seter (`seats.*`) og hvor spilleren ser i `players.list` |
| 1.69 | Nett og transport i lange steg borte (`update` på `register_grid_node`, klynger som hviler, maskiner jobber med levert energi, bufferne begrenser steget) |
| 1.70 | Budsjett per addon for arbeid borte, `updates.set/request/info`, signalnett og multiblokker i lange steg borte; serverprofiler og dyretak i reglene |
| 1.71 | Knapper i skjermoppsett rett til Lua (`lua:<navn>`, `screen_action`) og skjermer åpnet fra Lua (`screens.open/close/list`) |
| 1.72 | Lootabeller (`register_loot_table`, `loot.*`, `loot` i `register_structure`: kister i strukturer fylles første gang de åpnes) og forekomster med prospektering (`register_deposit`, `deposits.*`, `deposit_depleted`) |
| 1.73 | Trådløse signaler: `register_wireless_node`, `wireless.*`, hendelsene `wireless_changed` og `wireless_message` |
| 1.75 | Temperatur i tanker, blanding, utveksling over nettet, koking, kondensering og frysing etter data på væsketypen (`fluids.temperature/heat/set_temperature`, `fluid_phase_changed`, `phases` på ressurser, `heat_power`/`heat_loss`/`heat_conduct`/`temperature` på noder) |
| 1.76 | Egne entitetsslag fra addons: `register_entity_kind`, `ents.*`, referansen `ent:<id>`, hendelsene `ent_*` |
| 1.78 | Romdeteksjon: blokkfeltet `seal`, `register_room_anchor`, `rooms.*`, hendelsene `room_formed`, `room_opened`, `room_sealed`, `room_changed`, `room_broken` og `rooms_scanned` |
| 1.79 | Utstyr og temming for entitetsslag: `equipment` og `tame`, `ents.equip/unequip/equipment/tame/untame`, hendelsene `ent_equipped`, `ent_unequipped`, `ent_tamed`, `ent_untamed` |
| 1.81 | Kister og gjenstander på bakken fra Lua: `containers.list/count/insert/extract/move/clear` og `drops.list/get/spawn/remove` |
| 1.82 | Navigasjon som tjeneste: `nav.path`, `nav.distance`, `nav.reachable` med søkebudsjett per addon |
| 1.83 | Kartet: tåke over uutforsket område (`map.explored/reveal/hide/exploration`, `fog` i `map`-elementet), kartlag (`register_map_layer`, `map.layers/set_layer/layer_shown`) og markører som følger en entitet (`follow`) |
| 1.84 | Romdeteksjon steg 2: rom lagres med verdenen og sover når chunkene ikke er lastet, `leak` på blokker, `walls`, `leak` og `neighbors` på rommet, `rooms.neighbors/of/sweep`, rom som flyttes med `world.move_region` og subgrids, én `room_opened` per åpning, tid per søk og tidsbudsjett per steg |
| 1.85 | Jobbkø (`jobs.*`: tavler, prioritet, reservasjon, skift, krav) og mål som motoren utfører (`act` i målsett: `work`, `go`, `flee`, `wander`, `stay`; betingelsen `shift`) |
| 1.86 | Dimensjoner del 2: holdte områder gir liv i andre verdener, `spawning` (dyr av seg selv), `height` og `sky = false` per verden, utloggede spillere starter i riktig verden |
| 1.87 | Rekkefølge mellom jobber (`after`) og lagre som arbeidere henter blokker fra til `place`-jobber (`jobs.add_store/remove_store/stores`) |
| 1.88 | Romdeteksjon steg 3: `rooms.blocks`, `rooms.trace`, `rooms.watch/unwatch`, `room_changed` `walls` og `linked`, rom henger sammen gjennom åpen dør mellom kjøretøy og stasjon |
| 1.89 | Handel og levering beholder data (kvalitet, slitasje) på stabler mellom spillere og ved feil; egenskapen `trade_stack_data` |
| 1.90 | Myk start og stopp for subgrids: `accel`/`decel` i `subgrids.move_to/move_by/turn`, `subgrids.set_ease`, `speed` i `subgrids.get`; egenskapen `subgrid_ease` |
| 1.91 | Dyr og entitetsslag med `.glb`-modell og animasjonsklipp (`model` i `register_mob`/`register_entity_kind`), lys på modelldeler (`light` i effektmodeller); egenskapen `mob_models` |
| 1.92 | Luft og temperatur i rom (`atmosphere.*`, steg 1): gass per rom, ute per verden (`set_outside`, `atmosphere` i `register_dimension`), blokkfeltene `insulation`, `heat`, `emits`, `atmosphere_breach`/`atmosphere_lost`, innetemperatur i `climate.at`; egenskapen `atmosphere` |
| 1.93 | Lufta i rom, steg 2: strømmer (`atmosphere.set_flow/clear_flow/flows`), `set_block`, `transfer`, `watch` og `atmosphere_crossed`, `vent` på gasslagre; egenskapen `atmosphere_flows` |
| 1.94 | Anti-juks steg 1 på dedikert server: `cheat_suspected`, `before_anticheat_kick`, reglene `anticheat`, `anticheat_kick`, `anticheat_lag_ms` og `admins` ([[docs/Anti-juks\|Anti-juks]]) |
| 1.95 | Blokkfeltet `box_looks`: ugjennomsiktige og gjennomsiktige deler i samme boksblokk ([[docs/Byggeblokker\|Byggeblokker]]) |
| 1.96 | Høye dører, luker (`trapdoor`) og `swing` på alle blokker ([[docs/Byggeblokker\|Byggeblokker]]) |
| 1.97 | Anti-juks steg 2: serveren eier inventaret (S_INVENTORY), `item_crafted` sjekkes, `cheat_suspected` `item_changed`, kommandoer og spillmodus på serveren ([[docs/Anti-juks\|Anti-juks]]) |
| 1.98 | Merkelapper (`#tag`) som maskinbuffere, 64 buffere per maskin ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.99 | Klima: høyde over havet (`lapse`) og vær (`temperature_delta`) i `climate.at` og utetemperaturen i atmosfæren ([[docs/Miljo\|Miljø]]) |
| 1.100 | Plasser i vinduer bundet til maskinbuffere (`machine` på `slots`, egenskapen `ui_machine_slots`): motoren flytter de ekte tingene ([[docs/Vinduer-fra-addons\|Vinduer fra addons]]) |
| 1.101 | Formet modell på multiblokker (`formed_model` i `register_multiblock`, egenskapen `formed_models`): én .glb for hele konstruksjonen når den er formet ([[docs/Formet-modell\|Formet modell]]) |
| 1.102 | Kjøretøy som heller og krenger: `pitch` og `roll` i `subgrids.move_to/move_by/get` og hendelsene, `not_level`, `block` i `subgrid_stopped`; egenskapen `subgrid_tilt` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.103 | Miljø: blokkfeltene `friction`, `density`, `drag`, friksjon for spillere, dyr, NPC-er og gjenstander, `physics.block/sample/submerged`; egenskapen `physics_env` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.104 | Kjøretøy som kropper: `subgrids.body`, `subgrids.push`, `subgrids.set_velocity`, `velocity` og `body` i `subgrids.get`, `speed` i `subgrid_stopped`; egenskapen `subgrid_body` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.105 | Ett dyr fra addoner: `mobs.spawn` gir et nummer og tar `{ data, scale }`, `mobs.set_scale`, `set_data`, `remove`, `set_type`, `set_behavior`, `follow`, atferden `follow`, hendelsene `mob_used` og `mob_removed`; egenskapene `mob_scale`, `mob_data`, `mob_use`, `mob_follow` ([[docs/Mobs\|Mobs]]) |
| 1.106 | Bestilte deler: `on_demand` på gjenstander og blokker, `orders` i mod.json, `tnx.order`, `tnx.items.ordered`/`orders`, ubestilte deler skjules i lister og oppskrifter; tomme merkelapper; egenskapene `item_orders`, `empty_tags` ([[docs/Bestilte-deler\|Bestilte deler]]) |
| 1.107 | Baner og boggier: `paths.create/get/list/remove/at/nearest`, `subgrids.follow` med aksler, hendelsene `subgrid_path_node/end/blocked`; egenskapen `subgrid_paths` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.108 | Huler og biomer: strukturer (`where: "cave"`) og hvelv ser huler fra `register_cave`; 32 addon-huler per verden (16 per addon); `fill_below` (innsjø), `floor`/`ceiling`/`decor` (pynt som data); myk overgang ved biomgrenser; `priority` på addon-biomer; egenskapene `cave_lakes`, `cave_decor`, `cave_structures`, `biome_priority` ([[docs/Huler-fra-addons\|Huler fra addons]]) |
| 1.109 | Høyreklikk på NPC-er og entiteter: hendelsene `npc_used` og `ent_used` med det spilleren holder, også på dedikert server (protokoll 30); klikk på dem gir ikke lenger `mob_used`; egenskapene `npc_use`, `ent_use` ([[docs/NPC-API\|NPC API]], [[docs/Entitetsslag\|Entitetsslag]]) |
| 1.110 | Hele inventaret fra Lua: `inventory.list/get/move/take_slot/set_slot/set_slot_data/get_state/set_slot_state/select`, bærevekt (`weight` på gjenstander, `inventory.weight`), også på dedikert server (protokoll 31); egenskapene `inventory_slots`, `carry_weight` ([[docs/Inventar-fra-Lua\|Inventar fra Lua]]) |
| 1.111 | Koblinger og ledd: `subgrids.add_coupler/remove_coupler/couplers/couple/decouple/couplers_near/train` med leddene `rigid`, `hinge` og `chain`, hendelsene `subgrid_coupled/decoupled/coupling_stretched`; egenskapen `subgrid_couple` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.112 | Serveren eier helsa (anti-juks steg 4): `before_player_damage` for all skade også på dedikert server, `before_player_death`, `player_respawned`, `players.set_spawn`, regelen `respawn_delay`, `dead`/`spawn` i `players.list`; egenskapen `player_life`, protokoll 32 ([[docs/Anti-juks\|Anti-juks]]) |
| 1.113 | Bevegelsessjekken på dedikert server (anti-juks steg 3): `players.push`, `players.exempt`, `cheat_suspected` med `speed`/`fly`/`noclip`, regelen `anticheat_air_grace`; egenskapen `player_movement`, protokoll 33 ([[docs/Anti-juks\|Anti-juks]]) |
| 1.114 | Maskiner med retning: `rotates` på maskiner, nett- og signalnoder (dreide varianter er samme maskin), `sides` per buffer og plass, egne tilstander (`states`, `machines.set_state`) med egen `fx`, kubeblokker med `rotates` og teksturene `front/back/left/right`; egenskapene `machine_facing`, `machine_states` ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.115 | Addonkommandoer uten juks: `public = true` på `register_command` (alle spillere, også i survival og på server uten admin); egenskapen `public_commands` ([[docs/Juks\|Juks]]) |
| 1.116 | Finne genererte strukturer: `structures.find`, `structures.nearest` (landsbyer, hvelv, delene deres); egenskapen `structure_find` ([[docs/Strukturer-fra-Lua\|Strukturer fra Lua]]) |
| 1.117 | Vinduer og HUD del 2: HUD-tekst over flere linjer, `icon`, `image` og minikart (`map`) i `hud.set`; `graph`, vinduer side om side (`side`) og Shift-klikk i `slots` (`quick`); skjerm på en blokk (`screen` i `fx.set`); egenskapene `hud_rich`, `ui_graph`, `ui_quick_move`, `ui_side_windows`, `fx_screens` ([[docs/Vinduer-fra-addons\|Vinduer fra addons]]) |
| 1.118 | Dimensjoner del 3: dyr, NPC-er og kjøretøy mellom verdener (`mobs.teleport`, `entities.teleport`, `subgrids.teleport`), egen klokke (`clock`, `calendar.get(frame)`), egen himmel (`sky` som tabell), verdensgrense (`border`, `dimensions.set_border`), verdener som lages mens spillet går (`dimensions.create/remove`), kister og retrogen i alle verdener ([[docs/Dimensjoner\|Dimensjoner]]) |
| 1.119 | Dyr del 2: `mobs.attack`, `act` for dyr og `act = { attack }`, sanser (`senses`, `mob_saw`, `mob_heard`, `mobs.noise`, `mobs.senses`), utstyr på dyr (`equipment`, `mobs.equip`) ([[docs/Mobs\|Mobs]]) |
| 1.120 | Småting: månefaser i `calendar.get`, `world.light`, stråling (`radiation`, `climate.radiation`), `sound.music`/`sound.ambient`, versjonskrav i `depends`, `settings.get(id, player)`, `mods.time`/`mods.times`, tidtakere og kilder med `save = true` ([[docs/Smaating-1-120\|Småting i API 1.120]]) |
| 1.121 | Ruter: `routes.*` med bærere, stopp, last og tidtabell, `stop_at` i `subgrids.follow` og hendelsen `subgrid_path_stop` ([[docs/Ruter\|Ruter]]) |
| 1.122 | Delte væsker: `register_fluid` med `shared = true` (`metal:iron`), `fluids.exists` ([[docs/Væsker-og-gass\|Væsker og gass]]) |
| 1.123 | Felles strøm og aksel: standardressursene `tnx:power` og `tnx:shaft`, `grid.resources` ([[docs/Energi-og-nett\|Energi og nett]]) |
| 1.124 | Multiblokk med variabel størrelse: `frame` i `register_multiblock`, hendelsen `multiblock_resized` ([[docs/Multiblokker\|Multiblokker]]) |
| 1.125 | Brenseldrift: `kind = "fuel"` i `drives` (brensel, temperatur, fart etter varme) ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.126 | Skjold: `shield = { block, arc, wear }` på gjenstander, handlingen `block` ([[docs/Gjenstander-API\|Gjenstander-API]]) |
| 1.127 | Utbytte etter slitasje: `yield` på maskinoppskrifter ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.128 | Veinavigasjon: `subgrids.drive`, `subgrids.plan_drive`, kjøretøy på vei i ruter ([[docs/Veinavigasjon\|Veinavigasjon]]) |
| 1.129 | Dytt og tilbakeslag (`mobs.push`, `entities.push`, `entities.knockback`), `world.raycast` med `entities`, treffsoner i spillerens slag ([[docs/Dytt-og-treffsoner\|Dytt og treffsoner]]) |
| 1.130 | `mobs.set_look`, `ents.place/build/order`, `ents.respawn`, `npcs.respawn` ([[docs/Utseende-og-bygging\|Utseende og bygging]]) |
| 1.131 | `mobs.find_cover`, `mobs.flank` ([[docs/Dekning-og-flokk\|Dekning og flokk]]) |
| 1.132 | Lyd gjennom vegger og tonehøyde: blokkfeltet `muffle`, `sound.muffle`, `pitch` i `play_sound` og effekter ([[docs/Lyd-demping-og-tonehoyde\|Lyd gjennom vegger og tonehøyde]]) |
| 1.133 | Nett-hendelser (`grid_split`, `grid_merged`, `grid_overloaded`), trådløst mellom verdener (`worlds`), `viscosity`/`compressibility` på væsker, lekkende rør (`leak_rate`, `grid.repair`) |
| 1.134 | `modify_block`, `modify_mob`, `priority` i mod.json, `blocks.list`/`items.list`/`mobs.types`, merkelapper på dyr og væsker (også i kontrakter), `area_entered`/`area_left` for dyr og NPC-er ([[docs/Endre-innhold\|Endre innhold]]) |
| 1.135 | `text` med `lines` og `mono` (opptil 20 000 tegn), elementet `canvas` (linjer, rektangler, sirkler, mangekanter, tekst; klikk og drag med `x`, `y`, `shape`) ([[docs/Vinduer-fra-addons\|Vinduer fra addons]]) |
| 1.136 | `takes`, `requires`, `gives` og `{ amount, chance }` i maskinoppskrifter, `made`/`gave` i `machine_done` ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.137 | `rules` og `fluids` på dimensjoner, `rules.get/all` med verden, `rules.set`, `dimensions.set_fluids`, `world` i `areas.create` og retten `enter` ([[docs/Regler-per-verden\|Regler per verden]]) |
| 1.138 | `model` og `animations` på gjenstander, `worn.model(s)`, `register_animation`, `players.play_animation`, `mobs.play_clip`, `fly`/`swim`/`clips`/`upper` på dyremodeller ([[docs/Modeller-og-animasjoner\|Modeller og animasjoner]]) |
| 1.139 | kollisjon mellom kjøretøy, `subgrids.board/leave/carried/set_hit_vehicles`, `follow_ground`, hengende last i kjetting, `shore = true` på nettnoder ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.140 | `modify_block` gjelder alle variantene av en blokk, og id-en til en mal endrer alle blokkene den ble til ([[docs/Endre-innhold\|Endre innhold]]) |
| 1.141 | Verdier fra Lua i skjermoppsett: `screens.set(player, name, value)` og `lua:<navn>` i `bind`, `visible_if`, `enabled_if` og `value` ([[docs/Skjermoppsett\|Skjermoppsett]]) |
| 1.142 | Påkjørsel: `vehicle_hit` og `subgrids.set_hit_entities`, og dreiemoment fra skjeve treff (`spin`, `other_spin` i `subgrid_collided`) ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.143 | Navigasjon om bord og i vektløst rom: `nav.path` med `aboard`, bevegelsestypen `float` og `grip` ([[docs/Navigasjon\|Navigasjon]]) |
| 1.144 | Småting 3: `min_signal` på trådløse noder, `container_changed`, treffsoner på spilleren fra dyr, `difficulty`/`mobs_hostile` per verden |
| 1.145 | Rotorer og ledd: `joint = "rotor"` i `subgrids.couple`, `subgrids.spin`, `subgrids.set_joint`, `subgrids.joint`, grenser, fjær og `break_force` ([[docs/Rotorer-og-ledd\|Rotorer og ledd]]) |
| 1.146 | Skjold på dedikert server (protokoll 37, flagget `F_BLOCK`) og `fill_view` på lagernoder: fyllnivået tegnet inni tanken ([[docs/Tankvisning\|Tankvisning]]) |
| 1.147 | Skjermoppsett format 2 (bryter menypakker i format 1): felles handlingskatalog, `screen:` til innebygde skjermer, tilbake-stabel, `vars.json` med `set:`/`toggle:`/`var:` og `checkbox`, nødbryter ([[docs/Skjermoppsett\|Skjermoppsett]]) |
| 1.148 | Rotor på akselen til en maskin (`drive`), `max_torque`, treghet og dreiemoment tilbake til bæreren ([[docs/Rotorer-og-ledd\|Rotorer og ledd]]) |
| 1.149 | Rotorlast tilbake på maskinen (`shaft_torque`, `drive.load`/`power`) og treghet med det som henger på rotoren ([[docs/Rotorer-og-ledd\|Rotorer og ledd]]) |
| 1.150 | Kurver som modell: `register_curve_profile`, `curves.create/remove/get/list/at/nearest/profiles`, kjedelinje med `sag`, `path = true`; egenskapen `curves` ([[docs/Kurver\|Kurver]]) |
| 1.151 | Kurver: `collision` (`hit`/`solid`) og `hitbox` i profilen, `world.raycast` med `curves = true`, prosjektiler stopper, `attach` og hendelsen `curve_broken` ([[docs/Kurver\|Kurver]]) |
| 1.152 | Kurveverktøyet: `curve_tool` i `register_item` (dra og plasser med forhåndsvisning, feste til kurveender, pris per blokk), `before_curve_place` og `curve_placed` ([[docs/Kurver\|Kurver]]) |
| 1.153 | Kurver: `sway = { amount, speed }` (svai i vind på skjermkortet) og `ride` i profilen, kabler fra verktøyet festes i mastene, byggebudsjett per bilde ([[docs/Kurver\|Kurver]]) |
| 1.154 | Verdensreglene `hunger` og `natural_regen` (faktor 0-10, 0 = av), også per verden og på dedikert server ([[docs/Survival\|Survival]]) |
| 1.155 | Spilleren er en .glb med klipp; leddene `arm_*_lower`, `leg_*_lower`, `foot_*` i `register_animation`; `register_animation` med `clip` (og `model`) spiller klipp fra spillerfiguren eller en egen .glb ([[docs/Spillerfigur\|Spillerfigur]]) |
| 1.156 | Varme fra blokker med `heat` også ute: lokalt, avtar med avstanden, dempet av regn (70 %) og vind (opptil 95 %); `heat_delta` i `climate.at` og `atmosphere.at`, `heat_damping` på værtyper ([[docs/Miljo\|Miljø]]) |
| 1.157 | Strukturverktøyet: eksport av et område til `worldgen.json`-format, `turn_blocks`, `contents`, `states` og `markers` i strukturer ([[docs/Strukturverktoy\|Strukturverktøy]]) |
| 1.158 | `screen = false` på maskiner (eget vindu, ingen blokkskjerm), `inventory = "all"` (hele inventaret plass for plass i vinduer), inventarplasser følger spilleren, maskinplasser tar så mye som får plass ([[docs/Vinduer-fra-addons\|Vinduer fra addons]], [[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.159 | Strukturverktøyet runde 2: `requires` i strukturer, id uten addon, eget vindu (tasten K) med markørliste ([[docs/Strukturverktoy\|Strukturverktøy]]) |
| 1.160 | Dyreliv: `life` på dyr (unger, vekst, produkter, egg, temperatur), atferden `herd`, `size` på drops, `hatch` og `leftover` på gjenstander |
| 1.161 | Klippet sau med egen hud: `empty_look` på et produkt i `life.products`, `textures` og `tints` i dyrets utseende |
| 1.162 | `capacity` i `machines.configure`: egne kapasiteter per maskin, også for trakter, nett og vinduets maskinplasser ([[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) |
| 1.163 | `open_top` i ramme-multiblokker (boks uten tak) og rennende væske ut av menyene ([[docs/Multiblokker\|Multiblokker]]) |
| 1.164 | `tip` på former i `canvas` (tooltip) og E lukker addon-vinduer ([[docs/Vinduer-fra-addons\|Vinduer fra addons]]) |
| 1.165 | Dyrelivet for addons: `mobs.get_life`, `mobs.set_life`, `life` i `mobs.list`, hendelsene `mob_fed`, `mob_harvested`, `mob_bred`, `mob_hatched`, `mob_grown`, og `wild`, `off_young`, `defend_young` i `life` ([[docs/Dyreliv\|Dyreliv]]) |
| 1.168 | Væsketanker i maskiner (`tags` på væsker gir `#merkelapp`-buffere, rør og luker fyller dem, [[docs/Maskiner-og-produksjon\|Maskiner og produksjon]]) og bøtte mot væskekilde i verden ([[docs/Væskebeholdere\|Væskebeholdere]]) |
| 1.167 | Flukt og jakt (`flee` med `when`/`to`/`remember`/`alarm`, `hunt` med `pack`/`prefer`/`min_pack`/`sated`, [[docs/Mobs\|Mobs]]), temming (`tame` i `life`, `mob_tamed`, [[docs/Dyreliv\|Dyreliv]]), luker i multiblokker (`hatches`, [[docs/Multiblokker\|Multiblokker]]) og væskebeholdere (`items.fluid`, `items.filled`, `inventory.fill_held`, `inventory.empty_held`, [[docs/Væskebeholdere\|Væskebeholdere]]) |
| 1.169 | Nett for bånd og rør: `role = "conveyor"`, `connects.sides = 6` og `to = { "grid" }`, `tnx:items`/`tnx:fluid`/`tnx:gas` og `shared = true`, `belt_view` ([[docs/Transport-i-nettet\|Transport i nettet]]) |
| 1.177 | 15 væskenivåer (kilde 15, rennende 1–14) og verdensregelen `infinite_fluids` med blokkfeltet `fluid_infinite` ([[docs/Regler-per-verden\|Regler per verden]]) |
| punkt 873 | `sound` i `register_grid_node`: lyd fra pumper, kompressorer og bånd mens de går ([[docs/Transport-i-nettet\|Transport i nettet]]) |
| 1.179 | Det som går gjennom vises: `item`, `arms_in` og `arms_out` i `tnx:grid_node`, `pipe_view` (glassrør), `belt_view.cargo = "item"` og stigende bånd, tanker med væskens tekstur ([[docs/Transport-i-nettet\|Transport i nettet]]) |
| 1.181 | Ny strømmodell trinn 1 (punkt 433): nett etter ressurs, ikke spenning; den sterkeste kilden setter spenningen; verdier per blokk med `ranges` og `grid.set`; `max_current`, `current`, `max_voltage`, `resistance` (spenningsfall), `accepts`; omformere med `role = "converter"` og `ratio` (`grid.converter(s)`; `register_transformer`, `voltages` og `grid.set_voltage` er borte); hendelsene `grid_voltage_conflict`, `grid_voltage_mismatch`, `grid_overvoltage`; lagret topologi. |
| 1.182 | Ny strømmodell trinn 2 (punkt 434): mekanisk kraft på `tnx:shaft` med `rpm`, `max_torque`, `torque`, `max_rpm` (turtall settes av den sterkeste kilden, overlast gjør akselen saktere); gir med `ratio` (negativ snur), elmotor og generator med ulik ressurs på sidene; kjeder og reimer med `grid.link` (`kind = "chain"`, `ratio`); maskiner og rotorer får turtallet fra nettet. |
| 1.185 | Kjøretøy rett fra en struktur: `subgrids.spawn(structure, x, y, z [, yaw [, tag]])` (punkt 451). Glatt visning av `world.move_region` på klienten (punkt 452, ingen API-endring). |
| 1.186 | Felles styring fra tastene til den som sitter: `tnx.seats.input(rider)` (taster, blikkretning `yaw` og verdensretning `dir`) og `seats.sit(.., { drive = true })` som styrer et ridedyr i motoren (punkt 429). |
| 1.187 | Flateledninger: `shape = "wire"` i `register_block`, festet til flata man klikker, strøm og signal rundt hjørner, én modell per type (punkt 499, [[docs/Flateledninger\|Flateledninger]]) |
| 1.188 | Stempler: `register_stamp` / `stamps` i `worldgen.json` (ferdige landskap i verdenskartet, rotasjon, tilkoblingspunkter, sperring av elver/landsbyer/veier; punkt 507, [[docs/Stempler\|Stempler]]) |
| 1.180 | Spillerens egen modus: `mode` i `players.list()` og `entities.get` (`creative`/`survival`, også etter `gamemode`) |
| 1.196 | Blokkdreining: `rotates` virker på `shape = "boxes"` (knapper, spaker), og `up_down = true` gir `_ru`/`_rd` (forsiden opp og ned) for terninger og boksblokker, også for nett- og signalnoder og maskiner (punkt 525 og 518, [[docs/Blokkmodeller\|Blokkmodeller]]) |
| 1.197 | `wire.lit` (0–3): en flateledning lyser av seg selv (`emissive`) mens den fører signal ([[docs/Flateledninger\|Flateledninger]]) |
| 1.198 | Tunneltyper for hovedveiene: `register_tunnel` / `tunnels` i worldgen.json (høyde, foring mot væske, portal, lamper; punkt 515, [[docs/Tunneler\|Tunneler]]) |
| 1.199 | Utseende på generatorens egne huler: `register_cave` med `shape = "look"` (gulv, tak, vegg, pynt etter biom); huletall i `terrain_profile.caves` (punkt 459, [[docs/Huler\|Huler]]) |
| 1.200 | Underjordiske steder av deler: `placement.where = "place"` i `register_structure`, `caves.places` i `terrain_profile`, `kind = "place"` i `structures.find`, `worldgen_places` (punkt 459, [[docs/Underjordiske-steder\|Underjordiske steder]]) |
| 1.202 | Bergarter i lag og soner, og malm etter bergart: `register_rock` / `rocks` i worldgen.json, `rocks.*` i `terrain_profile`, `worldgen_rocks` (punkt 459, [[docs/Bergarter\|Bergarter]]) |
| 1.203 | Tog i svinger: dreid boks for `subgrids.follow` og koblede vogner, `keep_facing`, `path_keep_facing` ([[docs/Kjoretoyfysikk\|Kjøretøyfysikk]]) |
| 1.204 | Blokker om bord på kjøretøy: `frame` i `block_used` og `item_used`, `containers.*` i kjøretøy, retning på blokker som bygges; `vehicle_blocks` (punkt 545, 546, 548, [[docs/Subgrids\|Subgrids]]) |
| 1.206 | `fx.set` og `fx.play` på et kjøretøy vises for alle og følger det; `vehicle_fx` (punkt 544, [[docs/Effekter-fra-addons\|Effekter fra addons]]) |
| 1.207 | Landskapet i «Ny generator» i `terrain_profile`: `biomes.size`, `land.size`, `land.hills`, `mountains.amount`, `rivers.amount`, `rivers.falls`, `lakes.amount`, `coast.fjords`, `coast.sea`; `worldgen_landscape` (punkt 510, [[docs/Terrengprofil\|Terrengprofil]]) |
| 1.208 | Lamper og pilarer på hovedveier (`"network": true`), punkt 462, [[docs/Veier\|Veier]] |
| 1.210 | Tørre rom i kjøretøy (`subgrids.get(id).dry`), punkt 552, [[docs/Subgrids\|Subgrids]] |
| 1.211 | Ekte kollisjonsbokser på kjøretøy (`vehicle_shapes`), punkt 552, [[docs/Subgrids\|Subgrids]] |
| 1.212 | Stigende vann og synking (`subgrids.pump`, `subgrid_flooding`, `subgrids.get(id).water`), punkt 552, [[docs/Subgrids\|Subgrids]] |
| 1.213 | Brudd: `base:normal` og tallene i `terrain_profile` som bare den gamle generatoren brukte, er fjernet; alt som ikke er flatt, er `base:regions` (punkt 462, [[docs/Ny-generator\|Ny generator]]) |
| 1.192 | Brutyper for hovedveiene: `register_bridge` / `bridges` i worldgen.json (bro, stikkrenne, viadukt med pilarer og buer; valg etter vann, lengde, høyde og prioritet; punkt 514, [[docs/Bruer\|Bruer]]) |
| 1.194 | Blokkfeltet `storage = { slots }`: eget lager i en addonblokk (kistevindu, lagring og `containers.*`; punkt 519) |
| 1.195 | Logikkporter i C++ (`role = "gate"`: and, or, not, xor, nand, nor, latch, delay; `signal.set_delay`), kanal `"*"` og buntkabel (`bundle`) i signalnettet (punkt 517 og 520, [[docs/Signal-og-data\|Signaler]]) |
| 1.193 | Kurveverktøyet for skinner: `curve_tool.center`, `radius` (sirkelbue, musehjulet) og `split` (sporveksel), og `curves.at_point(x, y, z)` (punkt 523, [[docs/Kurver\|Kurver]]) |
| 1.191 | Hovedveier i verdenskartet: `"network": true` på `register_road` med veiprofil (skulder, grøft), krav (stigning, bru, tunnel, kostnader) og bestillinger av bruer og tunneler (punkt 513, [[docs/Veier\|Veier]]) |
| 1.178 | Elveblokker: blokkfeltet `fluid_currents` på en væskekilde lager 8 × 15 blokker som alltid renner én vei (`fluid_current` 0–7); generatoren legger elver av basens vann ([[docs/Elver|Elver]]) |
| 1.176 | `curve_tool.group`: trefasede luftlinjer med to klikk, én leder per festepunktnavn, ett spenn for nett, lagring og fjerning ([[docs/Kurver\|Kurver]]) |
| 1.174 | `emissive` (0 til 3) på blokker: selvlysende flater ([[docs/Lys-og-himmel\|Lys og himmel]]) |
| 1.173 | `register_grid_node_type`, `bind_grid_node`, `grid.node_types` (nodetyper som deles mellom blokkvarianter), `grid.set_variant` (bytte variant med bevart tilstand), `node_type` og `node_ports` i `grid.info`, `variant` i `block_changed` ([[docs/Energi-og-nett\|Energi og nett]]) |
| 1.172 | `register_transformer`, `grid.transformer`, `grid.transformers` (transformatorer mellom nett med ulik spenning), `voltages` og `grid.set_voltage` (spenning som kan byttes), `register_attach_points` og `curves.attach_points` (festepunkter for kurveverktøyet) ([[docs/Energi-og-nett\|Energi og nett]], [[docs/Kurver\|Kurver]]) |
| 1.171 | `grid.link`, `grid.unlink`, `grid.links` (luftspenn mellom to nettnoder knyttet til en kurve), `segment_limit`, grenser og tap per kant, `grid_link_removed`, `grid_edge_overloaded`, og festeblokkene (`from_block`, `to_block`, `attach`) i `before_curve_place` og `curve_placed` ([[docs/Energi-og-nett\|Energi og nett]]) |
| 1.170 | `conveyor` på blokker (bånd som flytter spillere, dyr og gjenstander), `grid.set_ports` (porter per blokk) og `power` på nettnoder (en pumpe som trenger strøm) ([[docs/Energi-og-nett\|Energi og nett]]) |

## Holde dette ved like
Etter en API-endring: beskriv den i endringsfila til PR-en ([[endringer/LES_MEG|endringer]]) med `api: ny`, og oppdater temadokumentet. Nytt område: en egen rad i tabellen «Områdene», ved siden av det den ligner på. Ny funksjon: en egen linje i området sitt under «Alle funksjonene». Skriv punktet («punkt 552») i stedet for API-nummeret, for nummeret er ikke kjent før PR-en er merget. Tabellen «Versjonene» får ikke nye rader. `python tools/test_gpt_verktoy.py` sier fra hvis en funksjon eller hendelse mangler i docs.
