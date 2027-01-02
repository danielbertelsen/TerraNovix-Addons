# Nordic Colonies

Din egen bosetting: sett ut et **rådhus**, og folk flytter inn etter hvert som du setter ut senger. Krever Nordic Villages (figurene) og Nordic Building Blocks.

## Versjon 0.1.0 (første del av punkt 601)
- **Rådhuset** lages på arbeidsbenken (8 planker og 4 stein). Der du setter det, blir det en koloni: landet er 65 × 65 blokker rundt rådhuset, og bare du bygger, graver og åpner kister der. Én koloni per spiller, og ikke oppå en annen.
- **Innflytting:** hver seng på koloniens land gir plass til én innbygger. De kommer en om gangen, omtrent ett minutt mellom hver, opp til grensen i innstillingen «Høyeste antall innbyggere per koloni» (50 som standard).
- **Dagen:** innbyggerne rusler rundt rådhuset om dagen og går til senga si om kvelden (kl. 21 til 6). Figurene finnes bare mens en spiller er i nærheten.
- **Vinduet** (høyreklikk rådhuset): kolonien med navn, innbyggerne i en liste med søk, og byggene som kommer.
- Tar du bort rådhuset, legges kolonien ned.

Ikke med ennå: byggmester og bygging (venter på byggeordrer i core, punkt 598), yrker, lager og behov (punkt 602).

## Versjon 0.2.0: behov
Innbyggerne har sult og søvn, og kulde, varme og væte når verdensvalget «Klima påvirker innbyggerne» er på (velges i «Opprett verden», standard på). Reglene og tallene står øverst i `src/needs.lua`: sulten etter ca. tjue minutter, fryser under 5 grader (dobbelt så fort når de er våte), for varme over 28 grader, våte i regn uten tak. Sultne spiser fra kister på koloniens land, og de som fryser eller er for varme, går hjem. Regn alene sender ingen hjem. Behovene står stille mens ingen spiller er i nærheten (figurene finnes ikke da).

## Versjon 0.3.0: byggmester og lager
Lag en **byggeplass** (2 planker + 2 pinner på arbeidsbenken gir 2), sett den der døra til bygget skal være, høyreklikk og velg bygg. Bygget vises gjennomsiktig i verden og kan flyttes og snus før du trykker **Bygg her** (`src/preview.lua`, `tnx.build.preview` i core). Bygg fra andre addons vises ikke, for bare spillet kjenner blokkene deres. Den første ledige innbyggeren blir byggmester, og kolonien får like mange til som nivået på hver byggmesterhytte. Byggmesteren henter materialene fra kistene på koloniens land (alle kistene er lager), rydder tomta og legger grunnmur av stein der bakken mangler. Fanen Bygg i rådhuset viser nivået og hva som mangler, og et trykk på et bygg bestiller neste nivå. Byggmesteren arbeider bare mens en spiller er i nærheten. En bestilling kan ikke avbrytes ennå.

## Versjon 0.4.0: yrker
Hvert arbeidsbygg gir arbeid til like mange innbyggere som nivået sitt, og ledige innbyggere tar yrkene selv. `src/work.lua` sier bare HVA som skal gjøres (jobber på spillets jobbtavler); spillet lar innbyggerne gå, hogge, grave, så og bære.

| Bygg | Yrke | Gjør |
|---|---|---|
| Skogshoggerhytte | Skogshogger | Feller trær (stammer med løv eller bar på toppen) innen 16 blokker fra hytta. Planter ikke nytt: spillet har ikke stiklinger ennå. |
| Gård | Bonde | Høster det som er modent i åkeren og sår på nytt med en blanding av frøene som ligger i kistene: hvete, og vekstene fra Nordic Farming når den er med. Trenger frø (eller poteter og andre røtter) i ei kiste den første gangen. |
| Gruve | Gruvearbeider | Driver en gang (3 × 3) fra bunnen av sjakta, 16 blokker per nivå av gruva. |
| Kjøkken | Kokk | Lager mat av det som ligger i kistene (fra 0.11.0). |
| Verksted | Snekker | Lager det byggmesteren mangler, i så mange steg som trengs (fra 0.12.0). |
| Smie | Smed | Smelter det byggmesteren mangler, gjør malm til barrer og holder et sett verktøy (fra 0.12.0). |
| Fjøs | Fjøsrøkter | Gir kjøtt, melk, ull, lær, egg og fjær for hvete, etter hvilke dyr som står i innhegningen (fra 0.12.0). |
| Fiskerhytte | Fisker | Fisker, også om vinteren. Må stå høyst 16 blokker fra vann (fra 0.12.0). |
| Lagerhus | Bud | Tømmer kistene i arbeidshyttene inn i lagerhuset, og betjener maskiner fra andre addons. |

Alle kistene på koloniens land er lager: arbeiderne legger fra seg i den nærmeste. Navn og status står over hodet på innbyggerne når spillet støtter det.

## Versjon 0.21.0: venner
Fanen Venner i rådhuset (bare for eieren) gir andre spillere rollen `member` i koloniens område, så de kan bygge og åpne kister (`src/friends.lua`). Rådhuset kan bare eieren ta ned. Prøvd med to klienter på en egen server.

## Versjon 0.17.0: større land
`src/colony.lua` `search()` leter opp senger, kister og arbeidsplasser som sto på landet før det ble koloniens: når rådhuset settes, og når landet vokser. Den tar en rute på 16 × 16 i hvert tikk, og venter med ruter som ikke er lastet (`c.unseen`). Prøves av `tests/nc_before_test.gd`.

Landet er en firkant (`C.land` i `src/colony.lua`): kvadratet rådhuset gir, og det byggene ved kanten har lagt til (`c.wide`, `C.reach`). Tallene er `EDGE` og `TOWER` i `src/buildings.lua` og `MOST` i `src/colony.lua`. Prøves av `tests/nc_land_test.gd`.

## Versjon 0.16.0: bymur
Delene er 7 × 7 rundt ankeret, og muren følger midtlinjen (`rampart` i `tools/draw_buildings.py`). Neste del har ankeret sju blokker videre (`B.after` i `src/buildings.lua`), og et hjørne kommer inn i den ene armen og går videre i den andre. Alle bygg med id som begynner på `wall` er deler av muren. Prøves av `tests/nc_walls_test.gd`.

## Versjon 0.15.0: forskning
`src/research.lua` har alle emnene i én tabell: hvor de læres, hva de koster, hvor lang tid de tar og hva de åpner. `R.lock` sier hva et bygg venter på. Kolonien husker `known` (lært) og `study` (i gang, ett emne per hus). Prøves av `tests/nc_research_test.gd`.

## Versjon 0.14.0: evner
`src/skills.lua` har de seks evnene, hvilke to hvert yrke bruker, farten de gir og hvor lang tid det tar å lære. `src/citizens.lua` gir den farten til figuren med `npcs.set_pace`. En innbygger spilleren har valgt yrke til, har `chosen` og blir i yrket. Alle andre får yrket kolonien mangler, den som passer best først. Prøves av `tests/nc_people_test.gd`.

## Versjon 0.11.0: 200 innbyggere
- **Landet** er 65 blokker bredt når rådhuset settes ut, og 81, 97 og 129 når et rådhus er bygd med byggeplassen til nivå 1, 2 og 3 (`LAND` i `src/colony.lua`). 200 senger er 34 boliger på nivå 3.
- **Kjøkkenet** gir én kokk per nivå. En kokk lager en rett på åtte sekunder av det som ligger i kistene (`work.dishes`: alt en ovn lager som innbyggerne spiser, også av det deigen er laget av). Ett kjøkken på nivå 3 dekker omtrent 150 innbyggere, for kokkene sover om natta.
- **Mat til 200** er omtrent 16 brød i minuttet (48 hvete). Det krever flere gårder på nivå 3, og et lager til vinteren: da vokser ingenting.
- **Uten spiller i nærheten** (mer enn 72 blokker fra landet) er figurene borte og ingen jobber deles ut. `src/away.lua` regner ut tiden i snitt når noen er nærmere enn 40 blokker igjen. Bygging og gruvedrift er ikke med.
- Spillet holder høyst 256 NPC-er i hele verdenen, og kolonien stopper på 230. To kolonier med 200 innbyggere får derfor ikke alle figurene samtidig når begge har spillere.

## Trivsel
Rådhuset viser et tall fra 0 til 100: halvparten for dem som er mette, halvparten for dem som ikke mangler noe annet (søvn, varme, tørre klær). Under 50 flytter ingen inn, over 80 kommer de dobbelt så fort, og er tallet under 25 i fem minutter, flytter den som kom sist. Den som ikke har fått noe å spise på ti minutter, forlater kolonien. Sulter flere samtidig, går de én om gangen med et minutt mellom, så du rekker å skaffe mat.

## Vakter og angrep
Et **vakttårn** gir kolonien vakter, like mange som nivået. Vaktene går rundt rådhuset, også om natta, og går etter:
- ulv og bjørn som kommer nærmere enn 20 blokker fra et vakttårn,
- alt som har skadet en innbygger (også en elg),
- fiendene i et angrep.

**Angrep** kommer om natta når kolonien har minst fire innbyggere: én fiende i en liten koloni, og én til for hver tiende innbygger og annenhver vakt (høyst 12). Røvere kommer først, bueskyttere fra ti innbyggere og troll fra tjue. I en verden der fiendtlige dyr er slått av, kommer det ingen angrep. De går etter nærmeste innbygger, og etter eieren når ingen er ute. Når det blir dag, er de borte. Verdensvalget «Angrep på koloniene» er av, sjelden (hver sjette dag) eller ofte (annenhver dag).

Fiendene bruker figuren til landsbyboerne til de får sin egen, og bueskytteren treffer på avstand uten at det tegnes en pil.

## Ly og rom
Innbyggerne går hjem når de fryser eller er for varme, og når spillet varsler storm (omtrent ett minutt før). Regn alene sender ingen hjem, men den som er våt, fryser fortere. Hva de kjenner, regner spillet ut (`climate.felt`): lufta der de står, vinden, hvor våte de er og klærne. Under tak regner det ikke på dem, og vinden er svak. Et hus med seng er et rom spillet følger (senga er anker): en ovn eller et ildsted varmer hele huset, og det holder på varmen når døra er lukket. Bare rom rundt senger letes opp, så en byggmester i arbeid setter ikke i gang leting over hele tomta. Spillet må ha tette vinduer og trapper (punkt 654).

## For andre addons
En addon kan gi kolonien arbeidsplasser, bygg og mat uten å kreve Nordic Colonies: før opp `nordic_colonies` i `optional_depends` og legg oppføringer i registrene med `tnx.extend`, som svarer `false` uten feil når Colonies ikke er med.

| Register | Felt |
|---|---|
| `nordic_colonies:workplace` | `block`, `input` (liste med gjenstander; uten den: alt maskinen tar imot, unntatt barrer og stokker), `output` (uten den: alt maskinen gir fra seg), `after` (en annen arbeidsplass som får varene først), `skill` |
| `nordic_colonies:building` | `levels` (strukturene, laveste nivå først, med samme anker), `name_key`, `front` (blokker fra ankeret ut til døra, standard 6) |
| `nordic_colonies:food` | `item`, `food` (0 til 100), `leftover` (det som er igjen, som en tom bolle; valgfritt, fra 0.10.0) |
| `nordic_colonies:enemy` | `mob` (dyret som blir med i angrepene), `damage`, `range`, `cooldown`, `min_people` (innbyggere før den kommer) (fra 0.7.0) |

Maten og vekstene fra Nordic Farming leses fra registrene der (`nordic_farming:food` og `nordic_farming:crop`): Farming lastes før Colonies og kan ikke skrive i registrene over. `tnx.extend` svarer `false` også når Colonies lastes etterpå, og det gjelder alle addons som Nordic Villages eller Nordic Building Blocks har i `optional_depends`.

Registrene finnes fra 0.1.0. Mat brukes fra 0.2.0, bygg fra 0.3.0 og arbeidsplasser fra 0.4.0.

**Klær** trenger ikke noe register (fra 0.5.0): en gjenstand med komponenten `tnx:clothing` (`warmth` i grader, `rain` fra 0 til 1) som ligger i ei kiste på koloniens land, tas i bruk av en innbygger som fryser eller er gjennomvåt. Hver innbygger har høyst ett varmt plagg og ett mot regn, og bytter til et bedre når det finnes. Colonies har selv ullkofte og regnslag. Registeret `nordic_colonies:clothing` er borte.

Eksempel, en knuser som budet skal betjene (i knuser-addonen, med `"optional_depends": ["nordic_colonies"]`):
```lua
tnx.extend("nordic_colonies:workplace", "mymod:crusher", { block = "mymod:crusher" })
```
Står en slik maskin på koloniens land og kolonien har et lagerhus med ei kiste, bærer budet malm fra kistene inn i maskinen og støvet tilbake til lagerhuset. Maskinen må være satt ut etter at addonen ble slått på.

Knuseren i Nordic Ores og smelteverket i Nordic Smithing er ført opp av Colonies selv (fra 0.22.0), så de trenger ingenting. Knuseren må ha aksling og smelteverket må være bygd, ellers skjer det ingenting. Smelten i smelteverket støper spilleren selv.

# Byggene (punkt 605)

Byggene til kolonien ligger i `structures/`, én fil per bygg og nivå, i samme format som strukturverktøyet og Byggeverkstedet eksporterer. **Filene er kilden.** Ingen skript skriver over dem, så det du finpusser i verkstedet blir stående.

`src/structures.lua` og `src/plans.lua` lages av denne mappa med `python tools/pack.py src`. Kjør den etter at en fil er endret (testen sier fra hvis den er glemt).

| Bygg | Filer | Hva det er |
|---|---|---|
| Rådhus | `townhall_1` til `_3` | Der kolonien styres |
| Bolig | `residence_1` til `_3` | 2, 4 og 6 senger |
| Byggmester | `builder_1` til `_3` | Verksted for den som bygger |
| Lagerhus | `warehouse_1` til `_3` | 4, 10 og 28 kister |
| Skogshogger | `forester_1` til `_3` | Hytte med tømmerstabel |
| Gård | `farm_1` til `_3` | Hytte med inngjerdet åker |
| Kjøkken | `kitchen_1` til `_3` | Ildsteder, bord og kister |
| Gruve | `mine_1` til `_3` | Hytte over en sjakt på 6, 12 og 18 blokker |
| Smie | `smithy_1` til `_3` | Ett ildsted per smed |
| Verksted | `workshop_1` til `_3` | Benker og stabler med planker |
| Fjøs | `barn_1` til `_3` | Hytte med innhegning og dør. Gjerdet er to høyt, for dyr hopper over ett |
| Fiskerhytte | `fishery_1` til `_3` | Hytte med tørkestativ |

Nivå 1 er tømmer under torvtak, nivå 2 er bordkledning under skifer, nivå 3 er større med høyere vegger. Byggene bruker blokker fra base, Nordic Villages og Nordic Building Blocks.

## Hente ut og finpusse
1. Kopier filene i `addons/nordic_colonies/structures/` til `Dokumenter\TerraNovix\Strukturer\nordic_colonies\` (lag mappa).
2. Start spillet, Hovedmeny → **Byggeverksted**, og velg addonene **Nordic Villages** og **Nordic Building Blocks**.
3. I Library ligger byggene under mappa `nordic_colonies`, samlet per bygg. **Åpne** setter et bygg inn på tomta, **Nivåer** viser nivåene side ved side.
4. Bygg om som du vil, og trykk **Eksporter** med samme navn (`residence_2`). Fila overskrives der den ligger.

## Legge tilbake
Kopier de endrede filene fra `Dokumenter\TerraNovix\Strukturer\nordic_colonies\` tilbake til `addons/nordic_colonies/structures/` og commit dem (eller last dem opp til Claude). `python tools/pack.py src` sjekker at filene er hele.

## Dette må stå igjen for at kolonien skal virke
- **Navnet** er filnavnet (`id` i fila). Nytt nivå: `residence_4`.
- **Ankeret** er samme punkt i alle nivåene av et bygg: midt på bakveggen, én blokk over gulvet. Da ligger nivåene oppå hverandre, og byggmesteren bygger bare forskjellen. Flytt ikke bakveggen: la bygget vokse framover og til sidene.
- **Markørene** sier hva som er hvor. Flytt dem gjerne, men behold dem:

| Type | Navn | Betyr |
|---|---|---|
| `entrance` | | Cella utenfor døra |
| `hut` | byggets navn | Der addonen setter byggets egen blokk. Cella må være fri |
| `home` og `bed` | `citizen_0`, `citizen_1` … | Ett par per seng: `bed` på fotenden, `home` på den frie cella ved siden av |
| `work` | yrket | Der arbeideren står |
| `store` | `s0`, `s1` … | Én per kiste i lagerhuset |
| `field` | `a` og `b` | To motsatte hjørner av åkeren (gården) eller innhegningen (fjøset) |
| `shaft` | `top` | Toppen av gruvesjakta |

- Bruker du blokker fra en annen addon, skriver verktøyet den i `requires`. Da må Nordic Colonies også kreve den addonen: si fra.

## Skript og test
- `tools/draw_buildings.py` tegnet førsteutkastene. Det skriver bare filer som ikke finnes. Vil du ha et utkast tegnet på nytt, slett fila først.
- `tools/pack.py <utmappe>` samler mappa til `structures.lua` og `plans.lua`, sjekker formatet og at innbyggerne finner veien ut av hvert bygg (et teppe rett innenfor døra stenger den). `structures/` leses bare.
- Med Nordic Biomes bytter `src/main.lua` basens bjørk og furu med Biomes sine.
- `TEST=nc_colony_test.gd bash tests/kjor_godot_test.sh <terranovix>` prøver kolonien i det ekte spillet: rådhus, et rådhus til som nektes, senger, innflytting, vinduet, natt og nedlegging.
- `TEST=nc_barn_test.gd` ser at dyrene blir i innhegningen i fjøs på nivå 1, 2 og 3.
- `TEST=nc_hands_test.gd` prøver smed, snekker, fjøsrøkter og fisker, og at alt byggene er laget av, har en oppskrift.
- `TEST=nc_town_test.gd` prøver en by med 200 innbyggere: større land, kokker, og tiden når spilleren har vært borte.
- `tests/kjor_godot_test.sh <terranovix>` setter alle byggene inn i Byggeverkstedet i det ekte spillet og sammenligner hver celle med fila.
