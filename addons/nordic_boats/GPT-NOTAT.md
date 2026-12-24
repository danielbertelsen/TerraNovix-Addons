# Nordic Boats: notat til GPT og neste økt

**Hva det er:** båter som egne blokkrom (subgrid). Oppdrift, slagside, vann i skroget og kollisjon er C++ i kjernen; Lua setter båtene ut, leser tastene og svarer på klikk.

| Fil | Gjør |
|---|---|
| `src/blocks.lua` | Skrogblokkene, de fire malene og tallene per båttype (`B.KINDS`: dybde, ripe, advarsel, plassen om bord). Baugen er +x. |
| `src/boats.lua` | Sette ut, gå om bord, veie, lense, varsle, synke og ta opp. |
| `src/drive.lua` | Årer, pådrag, ror, brems og HUD. Tallene som skal balanseres, står øverst. |
| `src/fuel.lua` | Brenselet i kassene. |
| `src/effects.lua` | Årene, motorlyd, røyk og skum: høyst to `fx.set` per båt, 10 båter samtidig. |
| `src/lights.lua` | Lanternene: `_off`-blokker, og ett `fx.set`-lys per båt (høyst 12; med effects.lua blir det 32, grensen for en addon). |
| `src/ropes.lua` | Fortøyning og slep. Slepet er en `chain`-kobling i kjernen; tauet er en kurve som legges på nytt når endene flytter seg. Lagres med `tnx.data`. |
| `tests/kjor_tester.sh <terranovix>` | C++-test mot den ekte mod-motoren (ca. 15 s når motoren er bygd). |
| `tests/kjor_godot_test.sh <terranovix> [bildemappe]` | Det ekte spillet (ca. 1,5 min). Med bildemappe også bilder. |

**Må huskes**
- `subgrids.push` varer ett serversteg, og steget følger bildefrekvensen, mens `tick` kommer ti ganger i sekundet. Kraften ble da nesten borte ved høy FPS. Derfor regner `drive.lua` ny fart og bruker `subgrids.set_velocity` med alle seks tallene (det som mangler, blir 0). Testen kjører robåten med både 0,05 s og 0,005 s per steg.
- Kjernen skjærer bort vannet bare i rommene og i veggcellene som grenser til dem. Det som ligger under vannlinja og kan få en kiste inntil seg, må fylle hele cellen sin, ellers vises vann mellom plata og kista. Derfor er skroget på motorbåten massivt og toftene kasser.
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

**Ikke laget ennå:** seil, helt egne skrog bygd av spilleren (venter på core-punkt 557), vekt av det som ligger i kister, strøm i elver.

**Teksturer:** plassholdere, 16x16, `textures/nordic_boats/{blocks,items}/<navn>.png`, oppført i artifacten «Missing textures». `tools/lag_effekter.py <terranovix>` lager årene (`oars.glb` med animasjonen `row`) og motorlyden med kode.
