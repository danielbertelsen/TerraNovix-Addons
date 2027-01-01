# Nordic Enemies

## 0.6.1 (punkt 898)
- Nye teksturer.

## 0.6.0 (punkt 780)
- **Lyd:** gaupe, hoggorm, draug, haugbonde, nøkk og røvere var stumme og har nå lyd.
- Lydene er CC0-opptak fra Freesound (`Inspirasjon.md`).

## 0.5.3
- Trollhallene og gravene hentes fra Nordic Ruins, som Nordic Depths er slått inn i.

## 0.5.2
- Støvet når troll blir til stein og når steiner treffer, har riktig størrelse etter at core tegner partikler så store som addonen ber om (punkt 847).

## 0.5.1
- Jerven og gaupa jager også haren i vinterpels (punkt 837).

## 0.5.0
- **Nye modeller** (punkt 788): alle dyrene, trollene og draugen er formede figurer med ledd i stedet for bokser, med egne bevegelser for å stå, gå, løpe, slå, bli skadet og dø. Føttene står fast på bakken når de går. Røverne har fått et hugg når de slår. Figurene lages av `tools/build.py` (`sculpt.py`, `beasts.py`, `folk.py`); hver er én mesh på et skjelett med ett materiale.
- **Varulv**: i skogen når det er fullmåne (hver åttende natt).
- **Nøkken**: i innsjøer og tjern om natta, med øynene over vannet. Drar deg uti og under når han får tak.
- **Haugbonde**: i storkamrene i gravene fra Nordic Depths. Rolig til noen åpner en kiste der eller slår ham.
- De tre følger verdensvalget for troll og draug, som nå heter Troll, draug og vetter. `/enemy werewolf`, `/enemy nokken` og `/enemy barrow_dweller` prøver dem.

## 0.4.0
- **Råvarer** (punkt 777): trollene slipper trollskinn i stedet for lær, og draugen slipper draugjern i stedet for jernbarrer. Nordic Smithing 0.17.0 lager våpen og rustning av dem.
- **Røvere angriper landsbyer** (punkt 778, med Nordic Villages 0.8.0): tidlig på natta, mens en spiller er i landsbyen. Følger verdensvalget Røvere: Sjelden (15 % per landsby og natt), Ofte (50 %) eller Av. Tre til sju røvere, flere jo eldre verdenen er, og høvdingen er med fra dag 8.
- Regelen om lys gjelder også her: røverne samler seg aldri innen 30 blokker fra en fakkel. De samler seg i mørket utenfor og går inn. Fakler hele veien rundt landsbyen holder dem borte.
- Røverne går bare etter dem som er ute. Ved daggry drar de. Ingen horde mens en landsby angripes.
- Register for andre addons med landsbyer: `nordic_enemies:raid` `{ structure, people }` (strukturen midt i landsbyen, og hva id-ene til NPC-ene starter med).
- `/enemy raid` prøver et angrep med en gang.

## 0.3.0
- Lys holder fiendene unna: ingen dukker opp innen 30 blokker fra en fakkel (8 over eller under), eller der en annen lampe eller et bål lyser opp stedet. Dagslys teller ikke, så ville dyr finnes fortsatt ute om dagen. Gjelder ville dyr, natteslag, røverbander, fiender fra andre addons og horder (hordene kommer utenfor lyset og går inn). De som bor i leirer, ruiner og trollhaller kommer som før, og `/enemy` virker overalt.

## 0.2.0
- Horder: av til en annen addon slår dem på. Verdensvalg Horder: Auto, Sjelden (hver 8. dag), Ofte (hver 3. dag) eller Aldri (tvinger dem helt av). Varsel i skumringen, tre bølger samme natt fra samme kant, borte ved daggry. Ingen horde natta en koloni angripes.
- Registre andre addons kan bli med i uten å kreve Enemies (`optional_depends` + `tnx.extend`):
  - `nordic_enemies:place` `{ marker, enemies, mod?, count?, night?, days?, chance? }`: hvem som bor der en struktur har en `lair`-markør med navnet `marker`.
  - `nordic_enemies:wild` `{ mob, biomes?, time?, underground?, min_distance?, weather?, season?, weight? }`: fiender som dukker opp ute. `underground` betyr mens spilleren er under bakken.
  - `nordic_enemies:horde` `{ mob, from_day?, weight?, damage?, range?, cooldown? }`: flere deltakere i hordene.
  - `nordic_enemies:hordes` `{ every }`: slår hordene på (dager mellom hver) når verdensvalget står på Auto.
- Trollhallene i Nordic Depths kan ha troll.
- Ingenting settes ut i områder som vokter `hostile_spawn` (trygge soner).

## 0.1.0
- Ville dyr som angriper: villsvin, jerv, gaupe, moskus og huggorm (bittet gir gift).
- Røvere, bueskyttere med piler og røverhøvding: følger om natta og leirer i ruinene fra Nordic Ruins.
- Skogtroll og bergtroll (kaster stein) som blir til stein i dagslys, og draugen ved sjøen.
- Verdensvalg: røvere (av, sjelden, ofte) og troll og draug (av/på).
- Nordic Colonies: høvdingen og skogtrollet kan komme med angrepene på store kolonier.
