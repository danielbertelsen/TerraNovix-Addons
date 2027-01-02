# Nordic Animals: endringer

## 0.14.0 (punkt 803)
- **Tech-treet (punkt 803):** tingene ligger i steinalderen og jernalderen.

## 0.13.0 (punkt 809)
- **Sild og laks** svømmer i havet sammen med torsken, blekkspruten og knølhvalen.
- Med Nordic Boats gir sild, torsk og laks fisk i stedet for kjøtt, og snor virker som snøre til fiskestanga (det ordner Nordic Boats).

## 0.12.1 (punkt 881)
- **Hjort og rein hopper over vanlige gjerder** (`"jump": 10.5`). De andre dyrene stoppes. Krever et spillbygg med punkt 881.

## 0.12.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.

## 0.11.1 (punkt 832)
- **Salen synes:** rein, hjort og elg får sal med dekken, sete og stigbøyler på ryggen når du legger den på. En unge har ikke sal før den er voksen.
- **Bjørnen i hi har lukkede øyne** som synes (før lå de skjult inni hodet).
- Elgen har fått sin egen kopi av basens modell, med sal (`src/models/moose.glb`).

## 0.11.0 (punkt 837)
- **Nye modeller:** alle 17 dyrene og bjørnen i hi er formede figurer med ledd i stedet for bokser, i samme stil som fiendene i Nordic Enemies.
- **Nye animasjoner:** alle har egne bevegelser for å stå, gå, løpe, bli skadet og dø. Føttene står fast på bakken, haren og ekornet hopper, hjort, rein og geit beiter, hunden logrer, måken seiler mellom vingeslagene, fuglene folder vingene når de lander, blekkspruten skyter seg fram og hvalen slår med halen.
- Rytteren sitter etter den nye rygghøyden på rein og hjort.
- Haren i vinterpels er et eget slag (`nordic_animals:winter_hare`), siden en modell ikke kan få nye farger mens spillet går. Den byttes tilbake når vinteren er over.
- Modellene lages av `verktoy/bygg_modeller.py`, med tegneverktøyet i `nordic_enemies/tools`.

## 0.10.1 (punkt 831)
- **Snik med mat:** hjort og villrein lar deg komme nær når du sniker med hvete eller eple i hånden. Uten mat eller uten sniking flykter de som før. Elgen flyktet aldri fra spillere og er uendret.
- Krever et spillbygg med punkt 831; på eldre bygg flykter de som før.

## 0.10.0 (punkt 787)
Vinter og ridning. Ingenting i core eller base er endret.
- **Bjørnen sover om vinteren:** brunbjørnen ligger flatt i hi til våren. Slår du den, våkner den og går til angrep, og sovner ikke igjen før etter to minutter.
- **Vinterpels:** fjellharen er hvit om vinteren.
- **Ridning:** hjort og elg kan temmes (hvete eller eple) og ris som villreinen. Rytteren står nå på ryggen, ikke oppå hodet.
- Årstidene følger kalenderen. I verdener uten årstider skjer det ingenting.
- Elgen står fortsatt redd eller sint som før til den er temmet. Hjorten er redd for spillere, så den må lokkes forsiktig, som reinen.

## 0.9.4
- Sider i guideboka (punkt 624).

## 0.9.3
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.9.2
- **Rettet:** du kunne ikke spise med H når Nordic Animals var på, fordi grynt-tasten til reinen også var H og tok trykket. Reinen grynter nå med Y (kan endres under Kontroller).

## 0.9.1
- **Rettet:** en hund som jaget et dyr mer enn 32 blokker bort fra deg, ble stående der. Nå kommer den tilbake til deg etter jakta.

## 0.9.0 (punkt 577)
Melk, egg og en hund som forsvarer deg. Ingenting i core eller base er endret.
- **Melk:** voksne geiter og villrein melkes med en tom bøtte (`life.products`), som kua i basen. Geita har ny melk etter 10 minutter, reinen etter 15. Det går saktere når det er varmere eller kaldere enn dyret liker.
- **Egg:** fjellrypa legger rypeegg med 10 til 20 minutters mellomrom (`life.lay`). Egget kan spises (2 mat). Blir det liggende på bakken, klekkes det med 25 % sjanse til en rypeunge som vokser opp.
- **Hund** (`dog.lua`): en temmet, voksen hund angriper dyret som skader eieren eller hunden, og dyret eieren slår. Den angriper aldri dyr som har en eier, NPC-er eller spillere. En hund som har fått beskjed om å bli, blir der den er. Valper er ikke med.
- Alle hunder flykter nå bare når de har under 30 % helse igjen, ikke ved første slag. Ellers ville hunden løpt fra kampen, fordi flukt går foran angrep i motoren.
- Ny tillatelse: `events.cancel`. Den trengs for å få vite at spilleren blir skadet (`before_player_damage`). Addonen stopper eller endrer aldri skaden.
- Plassholdertekstur: rypeegget (16x16, tegnet i kode).

## 0.8.2
Ferdige teksturer for de sju dyredelene: ben, pels, tøyler, sal, sene, snor og talg. Ingen annen endring.

## 0.8.1 (punkt 429)
Ridningen styres nå av motoren (krever core med API 1.186). Ingen endring i base.
- **Reinen går så lenge du holder inne tasten:** før stoppet den etter ca. ett sekund og svingte ikke med musa. Nå bruker `seats.sit` valget `drive`, så motoren styrer dyret hvert tikk: fram dit du ser, til siden, løp med sprint, snik går av.
- **H får reinen til å grynte** (`register_key`, kan endres under Kontroller; plassholderlyd av geitebelet).
- Ikke med: flere ridedyr (bare villrein er tamt og stort nok i dag), bakover (dyret snur seg), hopp over blokker for rytteren.

## 0.8.0 (punkt 405)
Dyredeler, sal og tøyler. Ingenting i core eller base er endret (basens dyr får nye drops med `modify_mob`).
- **Nye gjenstander** (kategori «Dyredeler»): snor, ben, sene, pels, talg, sal og tøyler.
- **Drops:** ulv, isbjørn (mye pels), rev og basens bjørn gir pels; hjort, villrein, geit, hund, isbjørn, basens bjørn, elg og ku gir ben, sener og talg. Mengden følger dyrets størrelse. Basens drops for bjørn, elg og ku står uendret med i `parts.lua` (`drops` byttes ut i hele, så en annen addon som endrer disse dyrene sine drops, kan komme i konflikt).
- **Oppskrifter ved arbeidsbenken:** snor av tre ull eller to sener; sal (lær, snor, jernbarre); tøyler (snor, lær). Nordic Building Blocks sin rokk gir mer snor, og stearinlys lages av snor og talg der.
- **Ri på villrein** (`riding.lua`): eieren av en tam villrein høyreklikker med salen, så med tøylene i hånden for å sette seg på. Fram styrer reinen dit du ser, snik går av. Bare eieren kan sale og ri. Bruker `mob_used`, `seats.sit`, `seat_input` og `mobs.steer`; salen lagres på dyret (`mobs.set_data`). Nye tillatelser: `players.items`, `players.move`, `mobs.control`.
- Ikke med: salen dropper ikke igjen når reinen dør, og bare villrein kan ri (flere arter er én linje i `riding.lua`). Ridinga er ikke prøvd i spillet ennå.
- Plassholdertekstur: sju 16x16 gjenstandsbilder tegnet i kode (kilde i PR-en). Ønsket til de ekte bildene står i «Missing textures».

## 0.7.0
- Flukt, frykt, jakt og temming er nå data i mobs.json og kjører i motoren (core punkt 324 og 325, API 1.167). Krever API 1.167.
- Rein, hjort og geit: `flee` med `when` skadet, så noe eller alarm, `from` ulv, isbjørn og bjørn (rein og hjort også spillere), `remember` 120 s og `keep_away`, og `alarm` i `herd`, så hele flokken flykter samlet.
- Ulv: `hunt` med `pack` (flokken angriper samme bytte), `prefer` unge og svake, `min_pack` (elg krever tre ulver) og `sated` (mett 10 minutter etter et drap). Rev: mett 5 minutter. Ekorn: `flee` med `to: tree`.
- Temming: `life.tame` på geit, villrein (50 %), hund og katt (80 %). Den som mater, blir eier med sjansen, og eieren slår «følg meg» og «bli her» av og på med tom hånd. Meldingene og markeringen over dyret kommer fra motoren.
- Fjernet: herd_fear.lua, predators.lua, feed.lua og ekornflukten. Bare ulvehylet, elgendringen og modellene er igjen i Lua. Tillatelsene `mobs.control` og `entities.edit` trengs ikke lenger.
- Ny test `tests/test_data.py` (sjekker feltene i mobs.json). Testet i ekte spill i skyen. Ikke spilltestet på PC.

## 0.6.0
- Flokk og fare (punkt 3): villrein, hjort og geit har sanser (syn 18 blokker, 300 grader, hørsel 10). Ser et dyr en ulv, isbjørn eller bjørn (rein og hjort også en spiller innen 10 blokker, ikke eieren), eller blir det skadet, flykter alle av samme art innen 16 blokker samlet bort fra faren i 7 s. De husker stedet i 2 minutter (`memory` `nordic_animals:danger`) og går unna det etterpå. Den gamle reinflokken med fast formasjon (reindeer_herd.lua) er erstattet av motorens `herd` og denne felles frykten.
- Rovdyr og byttedyr (punkt 4): ulver jakter i flokk og velger unger først, så det svakeste dyret (minst helse). En voksen elg tas bare av en flokk på minst tre. Når ulvene har drept, er de mette i 10 minutter (ingen jakt). Reven jakter hare, rype og høne og er mett i 5 minutter etter et bytte. Ulven unngår bjørn og isbjørn, og rein og geit unngår ulv.
- Valpene til reven jakter heller ikke (`off_young`).
- Testet i ekte spill i skyen. Ikke spilltestet på PC.

## 0.5.0
- Bruker dyrelivet i motoren (`life` i mobs.json, API 1.165) i stedet for egen Lua: mat, paring, unger som vokser fra 0,5 til full størrelse, villparing i yngletida (`wild` med årstider), kullstørrelse og tetthet (`crowd`). Krever nå API 1.165.
- Ulv og isbjørn: valpene jakter ikke og angriper ikke (`off_young`), og mora angriper den som skader ungen (`defend_young`).
- Ungene følger mora gjennom flokkatferden `herd`, som nå står hos alle de 10 dyrene som får unger. En skadet reinkalv skremmer fortsatt flokken til mora.
- Tamdyr: den som mater geit, rein, hund eller katt først, blir eier (hendelsen `mob_fed`). Med tom hånd slår eieren «følg meg» av og på som før.
- Elgen er nå basens elg (`base:moose`). Addonen erstatter den ikke lenger, men gir den Nordic-biomene (`#tundra`, `#swamp`) og elgbrølet. Egne lyder på basens bjørn og høne er fjernet.
- Drops: katt, hund, ekorn og knølhval dropper kjøtt (hunden også skinn), og kjøtt, skinn og fjær er mindre fra en unge (`size`).
- Fjernet: species.lua, life.lua, family.lua, mother.lua og disable.json. Ingen alderdom lenger: dyrene dør ikke av seg selv etter 30 døgn (tettheten holder bestanden nede).
- Tillatelser: `players.affect` og `players.items` trengs ikke lenger.
- Testet i ekte spill i skyen (to matede geiter fikk eier og to kje på 0,5, to ulver fikk valper som ikke jakter, `modify_mob` på elgen uten advarsel). Ikke spilltestet på PC.

## 0.4.1
- Kategorien «Verden» (`category: world`) i Hent addons. Ingen endring i spillet.

## 0.4.0
- Bruker dyrefunksjonene fra API 1.105 (core punkt 186), så addonen krever nå API 1.105.
- Små unger: en nyfødt er halvparten så stor og vokser jevnt til full størrelse som voksen.
- Ungen følger mora med motorens `follow` (ingen Lua-styring lenger). Ungen kjennes igjen sikkert ved fødselen, med data på dyret, i stedet for etter art og sted.
- Valper jakter ikke, og elg- og isbjørnunger slår ikke tilbake før de er voksne (`mobs.set_behavior`).
- Mating med høyreklikk for geit, villrein, hund og katt (hvete eller eple til geit og rein, kjøtt til hund og katt). Mat gjør en voksen klar til å pare seg i 30 s, og to klare dyr av samme art innen 8 blokker får unger med en gang, uansett årstid. Mat til en unge gjør at den vokser fortere. Den som mater først, blir eier, og eieren slår «følg meg» av og på med tom hånd.
- Ny tillatelse: `players.items` (ta maten fra inventaret).
- Når Nordic Animals er på, gjør høyreklikk på et dyr ikke noe annet (du spiser ikke og bygger ikke mens du sikter på dyret). Slik virker `mob_used` i motoren.
- Ikke spilltestet på PC.

## 0.3.0
- Livsløp for 11 landdyr (rev, hare, hjort, geit, katt, hund, ekorn, villrein, ulv, isbjørn, elg): unge, voksen og gammel, og dyret dør av alderdom etter ca. 30 spilldøgn. Naturlig spawnede dyr er voksne.
- Avkom: to voksne av samme art innen 8 blokker, friske (minst 75 % helse) og uten ventetid, får unger i artens yngletid (vår for de fleste, vinter for isbjørn, hele året for katt og hund, og hele året i verdener uten årstider). Kullstørrelse per art, ca. 2 døgn mellom kullene, og ingen nye unger når det er mange av arten innen 32 blokker.
- Mor og unge: ungen fødes ved mora, får relasjonen `nordic_animals:mother` og holder seg ved henne til den er voksen. Kalver følger mora, ikke reinsdyrflokken.
- Ungen skadet: ulv, isbjørn og elg går til angrep på den som gjorde det (spiller eller dyr). Andre mødre flykter med ungene, og en reinkalv skremmer hele flokken.
- Elgen finnes også i biomer med merkelappene `#tundra` og `#swamp` (vidda og myr fra Nordic Biomes).
- Nye tillatelser: `entities.edit` (livssyklus og relasjoner) og `players.affect` (mora som forsvarer ungen).
- Ungene er like store som de voksne til core punkt 186 er ferdig.
- Prøvd i ekte spill i skyen (3 kull på 160 s, ungene holdt seg 1 til 4 blokker fra mora). Ikke spilltestet på PC.
