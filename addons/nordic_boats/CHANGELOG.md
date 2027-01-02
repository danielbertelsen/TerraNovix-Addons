# Nordic Boats

## 0.10.1 (punkt 945 og 942)
- Logger den som ror eller styrer ut, kommer hen tilbake i setet. Serveren feiler ikke lenger med «no player with id».
- Fiskesnøret starter i stangtuppen, og «Du kaster snella» er skrevet om.

## 0.10.0 (punkt 803)
- **Tech-treet (punkt 803):** enkle båter ligger i steinalderen, resten i jernalderen og senere etter hva de lages av.

## 0.9.0 (punkt 927)
- **Fiske:** du ser at snøret kastes ut. Duppen flyr ut og legger seg på vannet, snøret henger fra stanga, og duppen går under når det napper. Alle spillere ser det.

## 0.8.0 (punkt 809)
- **Fiske:** fiskestang (3 pinner og 2 ull) med sild, torsk, laks, ørret, gjedde og abbor, fra land eller fra båt. Fisken stekes i ovnen. Flyttet hit fra Nordic Farming; gamle stenger og fisker i en verden forsvinner.

## 0.7.1 (punkt 898)
- Nye teksturer.

## 0.7.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Robåt: 3 stokker og 4 pinner. Motor og styrecomputer koster litt mindre jern. De fire båtsettene er for store for rutenettet og står fortsatt i lista ved benken.

## 0.6.5 (punkt 780)
- Lyd: seilet når det heises, fires og legges over, og lensepumpa.

## 0.6.4 (punkt 825)
- Båter har vanlig friksjon mot grunnen igjen. Omveien for at en kanalvegg bremset en skrå båt, er borte fordi core er rettet. Krever ny core.

## 0.6.3
- Skummet bak båtene har riktig størrelse etter at core tegner partikler så store som addonen ber om (punkt 847).
- **Store eksplosjoner graves mye fortere:** addonen hører bare om blokker på båter og andre kjøretøy, ikke om hver blokk et krater tar. Krever ny core for å merkes (punkt 766).

## 0.6.2 (punkt 833)
- **Penere skum bak båtene:** flate, hvite flekker i vannflata som sprer seg og blir borte, i stedet for røykskyer litt under vann.
- **Båt på rute stopper helt framme** også når en annen båt ligger tett forbi plassen.

## 0.6.1
- **Flere båter med lys, lyd og kjølvann samtidig:** 40 (før 10, og 12 med lanterner). Krever en ny core (punkt 819).

## 0.6.0
- **Seilbåt** (punkt 801): samme skrog som motorbåten, men uten motor og brensel. W og S heiser og firer seilene, mellomrom firer og bremser. Seilene stiller seg etter vinden selv.
- **Seil** kan settes på egne skrog. Vinden og hvor den kommer fra vises på skjermen. Rett mot vinden får du ingen fart, fra siden får du mest.
- En båt med både motor og seil bruker begge. Klikk på et seil for å heise eller fire det.
- **Styrecomputeren i trange kanaler:** båten følger veien slik du kjørte den, bremser før svingene, og snur ikke der det ikke er plass.
- **Slep på rute:** en båt som seiler selv, kan ha lekteren på slep. Den snur ikke med slep, så kjør veien begge veier først. Slepet ligger stille mens båten er ved kai.

## 0.5.5
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.5.4
- Brenselkassa tar **jerrykanner med diesel og bensin** fra Nordic Oil. Den tomme kanna blir liggende igjen i kassa.
- Resten av brenselet som brenner, huskes når verden lukkes.

## 0.5.3
- Sider i guideboka (punkt 624).

## 0.5.2
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.5.1
Båtene koster mindre for serveren. De oppfører seg som før.
- Spør om vannet én gang per tick i stedet for to, og hver femte tick når båten ligger stille.
- Vakta, styrecomputeren og tauene henter ikke de samme kjøretøyene flere ganger, og tog blir ikke hentet av vakta.
- Båtene som seiler selv, begynner i hver sin tick når verdenen åpnes.

## 0.5.0
Båter som seiler selv. Bruk en core med punkt 650, ellers kan en båt synke når verdenen åpnes.
- **Havneskilt:** sett det på kaia og gi havna et navn. Båten hører til havna når skroget ligger innen 8 blokker fra skiltet.
- **Styrecomputer** om bord: kjør båten én gang fra den ene havna til den andre, og stopp eller reis deg ved kaia. Da husker den veien, og finner veien tilbake selv.
- Høyreklikk computeren, velg havnene i rekkefølge og hvor lenge båten skal ligge i hver, og start. Den seiler om og om igjen, også når ingen er i nærheten og etter at verden er lukket.
- Båten bruker motoren og brenselet sitt som ellers. Den legger til slik du gjorde, også med last om bord og i strøm. Ved kai ligger den stille, så laste- og losseblokkene virker.
- Kommer båten ikke videre, får de om bord vite hvorfor: tom brenselkasse, for mye last, eller for sterk strøm. Det samme står i vinduet.
- Er en båt, noen som svømmer, eller land i veien, venter den til det er fritt.
- **Rettet:** en båt som dykker et øyeblikk, blir ikke lenger tung for godt. Den går ned først når ripa har vært under vann i halvannet sekund.
- **Rettet:** båtene veies på nytt når blokkene er lastet, så vekta og lyset fra lanternene stemmer når verdenen åpnes.

## 0.4.0
Lasting og lossing ved kai. Krever ingen ny core.
- **Lasteblokk** og **losseblokk** på kaia, og en **lasteluke** om bord. Når båten ligger stille med luka innen 4,5 blokker fra kaiblokka, flyttes varene av seg selv, 16 i sekundet. Fortøy gjerne båten.
- Kaiblokkene er vanlige kister med 54 plasser. Ut- og innmaterne i Nordic Logistics fyller og tømmer dem, og du kan gjøre det for hånd.
- **Last er luka og kistene som står inntil den**, og kistene inntil dem igjen (høyst 64). Andre kister om bord røres ikke.
- **Væske** (med Nordic Logistics): tilsvarende kaiblokker og en væskeluke med plass til 16 m³. Tanker om bord henger på luka med rør. 2 m³ i sekundet.
- **Rettet:** ved sjøsetting av egne skrog kom varselet om at kaia ble med, på feil sted. Nå kommer det når det som blir sjøsatt, henger fast i land, også når kaia er av planker.

## 0.3.0
Krever core med `water_current` og `connected_hull`.
- **Bygg din egen båt:** bygg et skrog av hvilke blokker du vil, i vannet eller rett over det, på den nye blokka **bedding** (bedding, jord og stein blir aldri med i båten). Sett et ratt om bord; baugen er dit rattet peker. Høyreklikk rattet: du får vite hvor stort og tungt skroget er, hvor dypt det blir liggende, og om det synker. Klikk en gang til for å sjøsette. Beddingen ryddes og du får den igjen.
- Med motor og brenselkasse om bord styres den som motorbåten. Flere motorer gir mer fart, og et langt skrog svinger tregere. Tau, lanterner, lensing, last og lekkasje virker som på de andre båtene. Tofter er for passasjerer.
- **Bygg om:** båtshaken gjør din egen båt til blokker igjen der den ligger. Bygg videre og sjøsett på nytt.
- **Elvestrøm:** en båt i en elv driver med strømmen, også mens du kjører. En fortøyd båt ligger stille.
- Rattet kan snus når du setter det.

## 0.2.1
Krever core med `steady_push` (API 1.223).
- Årer, motor og ror dytter nå med ekte krefter i kjernen (`subgrids.push`). Farten er den samme ved alle bildefrekvenser.
- Vann vises ikke lenger mellom et tynt skrog og en kiste som står inntil det, så du kan bygge med tynne skrogblokker.

## 0.2.0
Større ferdige skrog, lanterner og tau. Krever fortsatt core 0.108.0 (API 1.212).
- **Skøyte** (15 x 7): styrehus, maskinrom under dekk med to motorer, to brenselkasser og lensepumpe, og et åpent lasterom med stige. Et skott deler skroget, så hun flyter med hull i ett rom og synker med hull i begge.
- **Lekter** (13 x 7): to åpne lasterom, lensepumpe og ingen motor. Den slepes.
- **Lanterner:** hvit, rød og grønn. Høyreklikk en lanterne for å tenne eller slukke alle om bord. Den hvite lyser på vannet rundt båten (høyst 12 båter samtidig). Motorbåten har fått en i masta.
- **Tau:** høyreklikk båten med tauet, og så en blokk på land for å fortøye, eller en annen båt for å slepe. Tauet rekker 12 blokker. Høyreklikk samme båt to ganger med tau i hånda for å løse tauene. En fortøyd båt ligger i ro, men stiger og synker med lasten. Rives blokka på land, løsner den.
- Styrehusvegg og styrehusvindu er nye byggeblokker.

## 0.1.0
Første utgave: båter som flyter av seg selv. Krever core 0.108.0 (API 1.212).
- **Robåt** (5 x 3): hold den i hånda, pek på vannet og høyreklikk. Høyreklikk båten med tom hånd for å gå om bord, og rotofta for å ta årene. **W** og **S** ror, **A** og **D** svinger. En passasjer kan sitte på endetoftene. Snik for å reise deg.
- **Motorbåt** (9 x 5): et ferdig skrog du bygger på, med ratt, motor, brenselkasse, lensepumpe og mast. Høyreklikk rattet: **W** og **S** stiller pådraget i fire trinn (to bakover), **A** og **D** er roret, mellomrom stopper. Roret virker bare når båten har fart.
- Motoren går på kull, stokker, planker og kvist fra brenselkassa. En kull er 80 sekunder på fullt pådrag. I kreativ trengs ikke brensel. Flere motorer gir mer fart og bruker mer.
- **Last:** alt du bygger, veier. Båten ligger dypere, og HUD-en viser vekt og fribord. Motorbåten bærer ca. 40 vanlige byggeblokker. Du får beskjed når ripa kommer nær vannet, og kommer den under, går båten til bunns.
- **Hull:** vannet renner inn. Motorbåten synker om hullet ikke tettes, robåten flyter full av vann. Lens med lensepumpa eller en bøtte (1 m³ per klikk).
- **Båtshake:** tar opp en båt som er slik den kom, tom og uten folk om bord, også fra bunnen. Skrogblokkene kan lages på arbeidsbenken til reparasjoner.
