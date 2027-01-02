# Endringer i Nordic Machines base

## 0.6.0 (punkt 803)
- **Tech-treet (punkt 803):** enkle mekaniske deler ligger i jernalderen, elektriske deler i techalderen. Kretskort nivå 3 er en nøkkel til fremtiden.

## 0.5.2 (punkt 797)
- Ekte teksturer i stedet for plassholderne.
- Armert glass er gjennomsiktig i midten.

## 0.5.1 (punkt 898)
- Nye teksturer.

## 0.5.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Middels og stor motor, mikrobrikke, prosessor og gullspoleblokk koster litt mindre, så de får plass i ni ruter. Stor motor bygges av en middels.

## 0.4.0 (punkt 864, krever core med `pollution_kinds`)
- **Skorstein, skorsteinsfilter og sot** er flyttet hit fra Nordic Environment, som er borte. De virker nå på alle maskiner som slipper ut noe, uansett addon. Filteret begynner å virke innen 10 sekunder etter at det er satt opp.
- Tester: `tests/chimney_test.cpp` og `tests/kjor_godot_test.sh`.

## 0.3.0 (punkt 772 og 774)
- **Alle 78 delene kan lages** når Nordic Ores er med: den fyller merkelappene for aluminium, titan, wolfram, platina, litium og kvarts.
- **Plast:** ny merkelapp `nordic_machines:plastic` i kretskort, kondensator, battericelle og skjermpanel. Nordic Oil fyller den; uten den brukes glass.
- **Gummi** fra Nordic Oil virker i stedet for lær. Lær står fortsatt, for oljepumpa trenger pakninger før det finnes gummi.
- Rettet: linja i loggen om bestilte deler var tom.
- Test: `tests/parts_test.cpp` regner ut at alt i Machines, Ores, Power, Oil og Logistics kan lages, med og uten Nordic Ores.

## 0.2.1
- Side i guideboka (punkt 624).

## 0.2.0
- Krever API 1.106 (`item_orders`, `empty_tags`). Alle 78 deler er `on_demand`: bare det andre addoner bestiller
  (med `orders` i mod.json, `tnx.order` eller bruk i oppskrift/multiblokk), og det som trengs for å lage det, vises.
- Metall-merkelappene (`aluminium`, `titanium`, `tungsten`, `platinum`, `lithium`, `quartz`) finnes nå tomme.
- Stål brukes med id (`steel_ingot`) i stedet for `#nordic_machines:steel`, så en bestilt stålplate tar med barren.
- Registeret `nordic_machines:orders` og `orders.lua` er fjernet; `/nm_orders` leser `tnx.items.ordered`/`orders`.

## 0.1.0
- Første versjon: 78 felles maskindeler (17 blokker, 61 gjenstander) i fem tiers, med oppskrifter ved arbeidsbenken,
  kategori «Maskindeler», merkelapper for metaller og familier, og plassholderteksturer.
- Registrene `nordic_machines:parts` (tier/familie per del) og `nordic_machines:orders` (bestillinger fra andre addoner).
- `/nm_orders` (juks på) viser bestillingene. Alt vises i inventaret til spillet kan skjule delene som ikke er bestilt.
