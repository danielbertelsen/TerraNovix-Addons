# Nordic Logistics: endringer

## 0.15.1 (punkt 944)
- Autocrafting på koloniens land virker: benken mater og tømmer ovnen ved siden av, og terminalen legger over i kistene, på vegne av den som eier landet.
- En gjest uten lov får beskjed om lov ved skuffer, tønner, terminal, benk, tank og stort lager, og kan ikke lenger ta ut av en skuff i kolonien.

## 0.15.0 (punkt 803)
- **Tech-treet (punkt 803):** kister, tønner og skuffer kommer tidlig, belter og rør i techalderen.

## 0.14.0 (punkt 775)
- Med Nordic Power på går **pumpa** (500 W) og **kompressoren** (1500 W) på strøm: legg en kabel inntil. Høyreklikk viser om de får strøm. Uten Nordic Power virker de som før.
- Gamle pumper i en verden med Nordic Power står stille til de får kabel.

## 0.13.4 (punkt 917)
- En gjest får beskjed når en skuff, terminal, benk, tank eller et stort lager er vernet.
- En ferdig bestilling i terminalen viser hvem som bestilte den.

## 0.13.3 (punkt 797)
- Ekte teksturer i stedet for plassholderne.

## 0.13.2 (punkt 912)
- Bestillingsterminalen viser hvem som bestilte (punkt 912).

## 0.13.1 (punkt 898)
- Nye teksturer.

## 0.13.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Skuffer: 7 og 6 planker. Tønne: 4 stokker og 2 jernplater.
- Uten Nordic Ores lages titankista og titanoppgraderingen med diamanter i stedet for titanplater.

## 0.12.0 (punkt 877)
- **Styringsluker** fra Nordic Circuits i veggen på den store tanken og det store lageret. Tanken melder hvor full den er, hvor mye og hvilken væske. Lageret melder hvor mye som ligger der, også per vare.

## 0.11.0 (punkt 875, krever API 1.284)
- **Autocrafting:** den nye **håndverksbenken** på rørnettet lærer opptil ni oppskrifter. Terminalen regner ut alle mellomleddene, viser hva som hentes, hva som lages på veien og hva som mangler, og lager det.
- En jobb fortsetter der den var når verdenen lagres og lastes igjen, uten at noe blir borte.
- **Ny terminal:** et større vindu med alt på lager og alt som kan lages i ett rutenett med søk. Klikk på en vare og velg hvor mange. Det som er på lager hentes, resten lages, og det som mangler vises før du bestiller.
- **Svært store lagre:** med over 1000 slag sier terminalen hvor mange som ikke får plass, og **Søk i hele lageret** finner alle. Det samme gjelder filteret under Ruter, over 200 slag.
- Er rørene fulle, samler benkene varene og sender dem sammen, i stedet for å stille stadig flere sendinger i kø.
- **Alt reiser synlig gjennom rørene:** ingredienser, mellomledd og ferdig vare går fra lager til benk til benk til terminal. Vanlige bestillinger og «Hold fylt» reiser på samme måte nå, så de kommer ikke lenger med en gang.
- **Ovner og maskiner på veien:** en benk inntil en ovn eller en maskin lærer det den lager, legger inn råvarene og tar ut det ferdige.
- **Hold fylt** kan lage varene når de ikke finnes på lager.
- Stoppes en jobb eller brytes en benk, går tingene tilbake til lageret eller til spilleren.
- Klarere glass i rørene, så små ting som pinner og hakker synes like godt som blokker.
- **Store nett:** terminalen henter det den viser én gang, ikke rør for rør, og bare jobber som har endret seg lagres. Det benkene gjør av og til, er spredt utover i stedet for å skje samtidig. Måles med `logistics_test <core> <repo> load [linjer] [lengde] [bestillinger]`.
- Plassholderteksturer på benken.

## 0.10.0 (punkt 807, krever API 1.283)
- **Skuffer** med ett, to eller fire slag og **lagertønne** med ett: varen og antallet vises på fronten. Høyreklikk legger inn, slag på fronten tar ut én, hold inne for en stabel.
- **Oppgraderinger** i jern, stål og titan gir to, fire og åtte ganger plassen.
- Skuffer inntil hverandre er ett lager, og rørene finner skuffa som har varen. **Skuffestyringen** legger inn i alle fra ett sted.
- **Stålkiste** (54 plasser) og **titankiste** (108 plasser).
- **Stort lager:** hul boks av lagervegger, 1 til 7 blokker inni hver vei, 64 slag og 4096 ting per blokk. Rør kobles til hvor som helst på veggen.
- Skuffer, tønner, lagerkassa, kistene og det store lageret er med i merkelappen `tnx:chest`, så NPC-er i andre addoner kan hente fra dem.
- **Lagerkassa** slipper innholdet når den brytes (det forsvant før), og samler samme vare i samme kasse.
- Plassholderteksturer på de nye blokkene.

## 0.9.1 (punkt 780)
- Lyd: båndene, pumpa og kompressoren høres når de fører noe. Krever en spillversjon med punkt 873.

## 0.9.0 (punkt 780)
- **Lyd:** stengeventilen skrus med et klunk, bestillinger fra terminalen gir et lite signal og en ferdig stor tank klinger. Pumper, kompressorer og bånd er ikke med ennå (spillet mangler en måte å sette lyd på dem).
- Lydene er CC0-opptak fra Freesound (`Inspirasjon.md`).

## 0.8.0 (krever API 1.271, punkt 848 og 850)
- **Se væsken i den store tanken:** bruk glass i veggene, så synes innholdet opp til nivået.
- **Uttrekkeren** fylles ikke lenger av nettet, så ferdige varer fra en maskin går ikke tilbake i den. Den holder høyst fire av hver ting (åtte slag), så barrer ingen vil ha ikke lenger stenger for kullet i samme kiste.
- **Bestillingsterminalen** spør motoren hvilke blokker som henger sammen, i stedet for å gå gjennom rørene selv. Den ser hele nettet, også store.

## 0.7.0 (punkt 796, krever API 1.267)
- **Bestillingsterminal:** viser alt i lagerkassene i rørnettet, og henter det du klikker på. Varene legges i kista inntil, eller venter i terminalen. Bygger på motorens `transport.order`.
- **Hold fylt:** terminalen holder opptil åtte slag på antallet du velger.
- **Ruter:** prioritet og filter for kassene, uttrekkerne, innsetterne og sortererne i nettet, uten å skrive koordinater.
- **Stor tank:** hul boks av tankvegger, 1 til 7 blokker inni hver vei, 64 m³ per blokk. Porter for rør, måler på styringen og hologram å bygge etter. Styringen kan ikke brytes så lenge det er noe i tanken.
- Væsken synes ikke inne i tanken, bare på måleren: core kan ikke tegne væske i en boks i fri størrelse ennå.
- Plassholderteksturer på de fem nye flatene. Ikke spilltestet.

## 0.6.3 (punkt 844)
- **Rørene synes igjen:** væskerøret og gassrøret var usynlige, fordi midten av teksturen var helt gjennomsiktig. De er nå farget glass, og innholdet synes fortsatt.

## 0.6.2
- **Sider i guideboka** (tast P): flytte gjenstander, transportbånd, væske og gass, på norsk og engelsk.

## 0.6.1
Ferdige teksturer for væskerør, gassrør og tank. Ingen annen endring.

## 0.6.0 (krever API 1.179, core 0.57.0)
Det som går gjennom synes nå (core-punkt 392–396).
- **Bånd viser de ekte gjenstandene** (`cargo = "item"`): ikonet eller kuben til det som går gjennom, med tetthet etter hvor mye som går, i stedet for fargede kasser.
- **Glassrør viser innholdet** (`pipe_view`): gjenstandene i vakuumrøret beveger seg langs røret i flytretningen, og i væske- og gassrør rennende væske med væskens tekstur og farge. Gassrøret er nå glass (gjennomsiktig) som væskerøret.
- **Tanken tegner væsken med sin egen tekstur og farge** (vann, lava, olje, addons' væsker), og bytter når innholdet bytter. Teksturene til væskerør, gassrør og tank er nå gjennomsiktige plassholdere (de var uten alfa, så glasset var ugjennomsiktig).
- **Stigende bånd** (`belt_rise`): inn bak, ut oppover, tegnet som en skråning på 45° som stiger en blokk, med steg-kollisjon som fører spilleren fremover og opp. Legg et bånd-knutepunkt oppå og fortsett med vanlige bånd derfra. Kan ikke ses fra siden som en jevn skråning (modellen er fra 0,05 til 1, tegningen fra 0,05 til 1,05).
- Ikke spilltestet visuelt; motortesten dekker nodene (`tests/kjor_tester.sh`).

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
