# Nordic Logistics: endringer

## 0.5.0 (krever API 1.171)
Steg 3 (væsker) og steg 4 (gass), mens core-punktene for synlig flyt venter. Alt går på de felles ressursene `tnx:fluid` og `tnx:gas`, så rørene fyller også andre addons' tanker og maskintanker.
- **Væsker:** glassrør (2 m3/s, kobler på seks sider), pumpe (enveis, inn bak og ut foran, snur med blokka, fyller til 300 kPa), inntak (tar kildeblokker fra verden under seg), utløp (setter væske ut i verden under seg), tank (16 m3, glass med fyllnivå) og stengeventil (høyreklikk åpner og stenger).
- **Gass:** gassrør (tåler 1200 kPa), kompressor (enveis, fyller til 600 kPa) og gasstank (8 m3, full ved 1000 kPa).
- Pumper og kompressorer trenger ikke strøm ennå: ingen addon lager `tnx:power` i dag. Kommer det en strømaddon, legges `power` på dem.
- Fyllnivået i tanken har én fast farge til core-punkt 396 (væskens tekstur) er bygget. Væske som synes inne i glassrøret venter på core-punkt 394.
- Motortesten dekker pumperetning, stengeventil, tanktyper og kompressortrykk. Ikke spilltestet.

## 0.4.0 (krever API 1.171)
Mer som BuildCraft og Create (Daniels ønske 2026-12-19).
- **Bånd er halvblokker** (modellen `belt.glb`/`belt_fast.glb` fra `tools/lag_modeller.py`): ramme, sidekanter og båndflate i halv høyde, kollisjon og treff i halv høyde. Den rullende flaten (`belt_view`) tegnes nå på båndflaten, så du ser hvilken vei båndet går. Spillere, dyr og gjenstander står på halvblokka og flyttes som før.
- **Vakuumrør er glass** (`transparent = blend`, tekstur med alfa), så det som går gjennom kan vises inni når spillet kan tegne det.
- Ikke med ennå (trenger core): de virkelige gjenstandene synlige på båndet og i røret (i dag tegnes små kasser på båndet, ingenting i røret). Foreslått som core-punkt.

## 0.3.0 (krever API 1.171, core 0.36.0)
Steg 0–2 i én utgivelse.
- **Steg 0, oppsett:** addonen bruker de felles standardressursene `tnx:items` (API 1.169), så rør og bånd kobles til andre addons' maskiner, kister og tanker uten avhengighet. Avhenger av `base` og `nordic_machines` (rørdeler, tannhjul og plater bestilles derfra). Data genereres av `tools/lag_data.py`. Test: `tests/kjor_tester.sh <terranovix-checkout>` (ekte motor, ingen Godot).
- **Steg 1, vakuumrør:** vakuumrør (kobler på seks sider og mot alle noder med port, 32 gjenstander/s), uttrekker (tar fra kister og ovner ved siden av), innsetter (legger i kister og ovner), sorterer (enveis, snur med blokka; høyreklikk med en gjenstand i hånden slipper bare den gjennom, tom hånd fjerner filteret) og lagerkasse (512 i 8 slag). `/nl_filter x y z [gjenstand]` setter filter på de andre blokkene. Tingene går umiddelbart (ingen «på vei»).
- **Steg 2, bånd:** transportbånd (8/s, 1,5 blokker/s) og raskt bånd (16/s, 3 blokker/s): rettede ledere som fører fra det som står bak til det som står foran, i rad uten forsinkelse, kan stå side om side uten å blande seg, svinger ved at ett peker inn i siden av neste, og flytter spillere, dyr og gjenstander som står oppå. Rullende overflate og kasser tegnes av spillet (`belt_view`). Knutepunkt (`belt_junction`) deler ett bånd i flere eller slår flere sammen. Ikke med ennå: stigende bånd (bånd er vannrette), sving som egen blokk.
- Ikke spilltestet visuelt (seks-siders rørtilkobling og båndtegning kjører i Godot); motortesten dekker nett, filter og retning.
