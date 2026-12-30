# Nordic Enemies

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
