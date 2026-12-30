# Nordic Boats: notat til GPT og neste økt

**Hva det er:** båter som egne blokkrom (subgrid). Oppdrift, slagside, vann i skroget og kollisjon er C++ i kjernen; Lua setter båtene ut, leser tastene og svarer på klikk.

| Fil | Gjør |
|---|---|
| `src/blocks.lua` | Skrogblokkene, de fire malene og tallene per båttype (`B.KINDS`: dybde, ripe, advarsel, plassen om bord). Baugen er +x. |
| `src/boats.lua` | Sette ut, gå om bord, veie, lense, varsle, synke og ta opp. |
| `src/drive.lua` | Årer, pådrag, ror, brems og HUD. Tallene som skal balanseres, står øverst. |
| `src/own.lua` | Skrog spilleren bygger selv: måle, sjøsette (`subgrids.assemble_connected`) og gjøre om til blokker igjen. Tallene per båt ligger i `S.own[id]` (samme felter som `B.KINDS`, pluss `own` og `heading`) og lagres i `tnx.data` under `own`. |
| `src/cargo.lua` | Lasting ved kai: kaiblokker, luker, og timeren `cargo` hvert sekund. Kaiblokkene lagres i `tnx.data` under `dock:<frame>:<x>:<y>:<z>`; er det ingen, går ikke timeren. |
| `src/harbors.lua` | Havneskiltene (`H.all`, lagret samlet under `harbors`) og veiene mellom dem. `S.track` tar opp turen mens en spiller kjører en båt med styrecomputer; veien lagres som tekst under `leg:<båt>:<fra>><til>`. |
| `src/auto.lua` | Styrecomputeren: vinduet, ruta (`auto:<båt>`) og `S.pilot`, som styrer båten hver tick. Tallene som skal balanseres, står øverst. |
| `src/sails.lua` | Seilene: vinden sett fra båten, kraften etter kurs (`POLAR`) og hvilke blokker som vises (oppe, nede, på hvilken side). Tallene som skal balanseres, står øverst. |
| `src/fuel.lua` | Brenselet i kassene. |
| `src/effects.lua` | Årene, motorlyd, røyk og skum: høyst to `fx.set` per båt, 10 båter samtidig. |
| `src/lights.lua` | Lanternene: `_off`-blokker, og ett `fx.set`-lys per båt (høyst 12; med effects.lua blir det 32, grensen for en addon). |
| `src/ropes.lua` | Fortøyning og slep. Slepet er en `chain`-kobling i kjernen; tauet er en kurve som legges på nytt når endene flytter seg. Lagres med `tnx.data`. |
| `tests/kjor_tester.sh <terranovix>` | C++-test mot den ekte mod-motoren (ca. 20 s når motoren er bygd). |
| `tests/kjor_godot_test.sh <terranovix> [bildemappe]` | Det ekte spillet (ca. 1,5 min). Med bildemappe også bilder. |

**Må huskes**
- Årer, motor og ror bruker `subgrids.push` (krever `steady_push`): kraften gjelder i én tick uansett bildefrekvens, så den gis på nytt hver tick. Testen kjører robåten med både 0,05 s og 0,005 s per steg. `ropes.lua` bruker fortsatt `subgrids.set_velocity`, for der skal farten settes og ikke dyttes.
- Kjernen skjærer bort vannet i rommene og i veggene, også bak en kiste som står inntil et tynt skrog. Skrogblokker trenger derfor ikke å fylle hele cellen.
- Trevirke er lettere enn vann, så kjernen lar et vannfylt skrog flyte. `SOAK` og `SUNK` i `boats.lua` legger på vekt slik at motorbåten synker.
- Skrogets tetthet må gi en dybde over 1,0 (dørken), ellers lekker ikke et hull i bunnen.
- Boksen til en subgrid låses ved utsettingen. Masta gir motorbåten høyden; det som bygges over den, veier ikke og flyter ikke.
- `subgrids.spawn` med `yaw` dreier blokkene i malen: båter settes ut med yaw 0 og flyttes med `teleport`.
- Klikk om bord har `frame` = båten og båtens egne celler (krever `"api"` 1.204 eller nyere).
- Registrer aldri blokker i en `pairs()`-løkke: rekkefølgen må være lik hos server og klient.
- En båt med noe bygd på seg må ryddes før båtshaken virker, også når den ligger på bunnen.

- Koblede båter kolliderer ikke med hverandre i kjernen: `fend` i `ropes.lua` holdt lekteren ute av skøyta da den stoppet.
- En fortøyd båt slås av som kropp når den ligger stille, og `S.weigh`/`S.soak` slår den på igjen når noe endrer seg.
- Tunge blokker høyt oppe gir slagside: styrehuset har `THIN` tetthet, og vanlig glass (2500 kg) ga 5 graders krenging.
- Maskinrommet er bekmørkt uten lampe; malen har en tent lanterne der.

- Et eget skrog beholder retningen det ble bygd i, så baugen er ikke alltid lokal +x. Bruk `S.bow(g)` (grader fra verdenen, i radianer) og `kind.heading`, aldri `g.yaw` alene. Slå opp båttypen med `S.get(id)`, ikke `B.KINDS[g.tag]`.
- `helm` har fire dreininger: grunnstillingen peker mot sør (+z), og malene bruker `helm_re`. Sammenlign med `B.turned(id)`.
- Hva som er grunn og ikke skrog, avgjøres av `stop()` i `own.lua`: kategorien `natural` (ikke det som hugges med øks), alt som graves med spade, og beddingen.
- Lasting: avstanden måles i båtens egne retninger (`subgrids.to_local`) til midten av luka, så båten kan ligge skjevt. Bare `base:chest` og lasteluker regnes som last.
- Væskeluka bytter prioritet i nettet (`tnx:grid_node`): under lasting trekker tankene om bord fra den, under lossing gir de til den.
- HUD-en viser én melding om gangen. Send derfor aldri to på rad til samme spiller.
- Rute: ute på veien peker baugen mot punktet foran, og bare motoren skyver. Innen 10 blokker eller halvannen båtlengde fra hver ende går den sakte, holder retningen spilleren hadde og bruker sidepropeller. Kjøres veien motsatt, snur den utenfor kaia og rygger inn.
- `S.docked[id]` er en båt computeren har lagt til kai: `S.moored` i `ropes.lua` svarer ja, så den holdes stille og slås av som kropp.
- Kjernen lar en båt stå til alle chunkene boksen er i, er lastet (punkt 650). `hold` i `auto.lua` må derfor dekke hele båten.
- `SIDE` i `auto.lua` er sterk med vilje: med 0,8 kom ikke en motorbåt med seks steinblokker fra kai i strøm.
- En addon har 4096 nøkler og 1 MiB i `tnx.data`: hver vei og hver kaiblokk bruker én.
- Språkfilene har tekstene under `strings`. En nøkkel utenfor vises som nøkkel uten at noe feiler.
- C++-testen må ha hele vannfamilien (`water_flow_1`–`14`, `water_fall`), ellers regner kjernen vannet som en blokk og båten kan ikke settes ned.

- Seil: `drive.lua` teller dem i `D.engines` og gir kraften videre. Å heise bytter blokker (`sail`, `sail_roll`, `sail_line`); et slikt bytte skal ikke veie båten på nytt. Seilene fires når føreren går fra rattet, og styrecomputeren bruker bare motor.
- Kjernen regner en kanalvegg ved siden av en båt som ligger på skrå, som grunn (`WorldSet::on_ground` bruker boksen rundt den dreide båten) og bremser den. Derfor er friksjonen i `body()` nesten null (`SLIP` i `boats.lua`).
- Rute der det ikke er plass til å snu, lagres med `;trang` bak veien (`harbors.lua`). Da holder båten retningen den ble kjørt i, også bakover.
- Slep på rute: båten må ha lært veien begge veier, for den kan ikke snu med slep. I elv kan lekteren drive sidelengs og ta borti noe nedstrøms for ruta.

**Ikke laget ennå:** årer på egne skrog, vekt av det som ligger i kister.

**Teksturer:** plassholdere, 16x16, `textures/nordic_boats/{blocks,items}/<navn>.png`, oppført i artifacten «Missing textures». `tools/lag_effekter.py <terranovix>` lager årene (`oars.glb` med animasjonen `row`) og motorlyden med kode.
