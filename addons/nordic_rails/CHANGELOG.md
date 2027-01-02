# Nordic Rails

## 0.18.1 (punkt 945)
- Logger togføreren ut, feiler ikke serveren lenger med «no player with id».

## 0.18.0 (punkt 803)
- **Tech-treet (punkt 803):** skinner og vogner ligger i jernalderen, større tog og boremaskinen senere.

## 0.17.1 (punkt 898)
- Nye teksturer.

## 0.17.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Sporvekselnøkkelen har fått et eget mønster (to jern ved siden av to pinner), så den ikke krasjer med jernhakka fra Nordic Farming.
- Vognrammene bygges på hverandre (7, 11, 15). Tunnelboret koster 2 jern ved benken (resten bygges som før). Motor, boggi, togcomputer og matekabinett koster litt mindre.

## 0.16.0 (punkt 877)
- **Styringsluker** fra Nordic Circuits i skapet på matestasjonen: slå strømmen i skinnene av og på, og se hvor mye som er lagret.

## 0.15.0
- **Tunnelbor** (punkt 878): en ferdig vogn som graver en tunnel fra enden av et togspor, 5 bred og 7 høy, legger skinnene etter seg og fyller lastelukene i toget med stein og malm. Styreskapet har start og stopp, tre farter, sving på 45 grader og bakke på 1 per 10.
- Boren tetter vann og lava, støper sand og grus i taket og legger gulv over huler. Den venter når lukene er fulle eller brenselet eller skinnene tar slutt, og stopper ved grunnfjell, vernede områder, andre spor og vogner. Alt annet graver den gjennom, også maskiner og kister, og innholdet havner i lasten eller på bakken.
- Den graver bare når noen er om bord på den.

## 0.14.1 (punkt 780)
- Lyd: gruvevogner skramler mens de kjører, og sporveksel og kobling smeller.

## 0.14.0
- **Nordic Minecarts og Nordic Trains er slått sammen til Nordic Rails** (punkt 865). Alle id-er begynner med `nordic_rails:`. Gamle verdener mister skinner, vogner og tog fra de to gamle addonene.
- **Én sporvekselnøkkel** til begge slags spor: den tar den nærmeste sporvekselen. Den sier nå fra når det ikke er noen der, også på smale skinner.
- **Rettet:** en gruvevogn stanser når føreren reiser seg mens kjøretasten holdes. Før kjørte den videre til sporet tok slutt.
- Raskere å finne skinnene nær en gruvevogn: vognene bruker nå det samme oppslaget som togene.

# Før sammenslåingen: Nordic Trains

### 0.13.2
- Eksosen har riktig størrelse etter at core tegner partikler så store som addonen ber om (punkt 847).

### 0.13.1 (krever API 1.271, punkt 849)
- **Lasten veier det tingene veier:** en gjenstand med egen vekt teller med den. En vanlig ting er fortsatt 5 kg.

### 0.13.0
- **Tog uten fører kan snu mellom stasjoner:** må toget via en veksel det kommer gjennom bakfra, kjører det forbi, snur og tar det andre sporet. Sporet bak vekselen må være minst 5 blokker lengre enn toget. Toget tar heller en omvei på opptil 40 blokker enn å snu.
- **Lasten veier:** hver ting i kister, brenselkasser, luker og maskiner om bord veier 5 kg, og væske i tanker veier det den veier i virkeligheten (vann: 1 tonn per m³). En full lasteluke er ca. 17 tonn. Et lastet tog starter saktere, bremser lenger og bruker mer strøm, og kan trenge en drivboggi til i bakkene.
- **Rettet:** et tog som sto over en veksel, eller tett ved en, kunne vente på den for alltid.

### 0.12.4
- **Lange og mange tog:** opptil 96 boggier (før 24) og 24 eksosrør (før 8) har effekter. Skjermen viser fortsatt hjul som snurrer på de 24 nærmeste boggiene. Krever en ny core (punkt 819).

### 0.12.3
- **Skinneleggeren heter nå skinnetang for tog**, og har fått nytt ikon (punkt 765). Den legger spor, tar opp spor og tar opp vogner, akkurat som før.

### 0.12.2
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

### 0.12.1
- Brenselkassa tar **jerrykanner med diesel og bensin** fra Nordic Oil. Den tomme kanna blir liggende igjen i kassa.
- Resten av brenselet som brenner, huskes når verden lukkes.

### 0.12.0
- **Jernbanenøkkelen er fjernet.** Skinneleggeren gjør alt den gjorde: snik + høyreklikk tar opp spor, tomme vogner og løse boggier.

### 0.11.0
- **Guideboka** (tast P): oppdatert for skinneleggeren og kurvene, på norsk og engelsk.
- **Skinneleggeren fjerner også spor:** snik + høyreklikk på sporet, og du får skinnene tilbake. Jernbanenøkkelen virker som før.
- Krever en ny core (`curve_tool_sneak_use`).

### 0.10.2
- **Ny tekstur:** baksiden av lyssignalet.

### 0.10.1
- **Toghjelp i guideboka** (tast P): hvordan du lager ditt første tog, spor og sporveksler, vogner, kjøring, strøm, signaler og lasting, på norsk og engelsk.

### 0.10.0
- **Toget krasjer ikke lenger i ting du ikke ser:** strø på skogbunnen og småstein stopper det ikke, og vognene går klar av en kant på én blokk ved siden av sporet. Vognene stopper fortsatt i det som står på selve sporet, og i alt som er høyere.
- **Utsetting av vogner** følger samme regel, så planter og bakken ved sporet gir ikke lenger «ikke plass».
- **Tving vogna inn:** er det ikke plass, sier spillet hvor mange blokker som er i veien. Klikk en gang til innen 10 sekunder for å fjerne dem (tingene faller på bakken). Kister med innhold og vernede blokker fjernes ikke.
- Når toget stopper, får føreren vite hvor hindringen står.
- **Rettet:** vogner kom ikke ut i en tunnel nord–sør under høyt fjell, og en lang vogn i trappet skråning kunne komme ut med bare én boggi.
- Krever en ny core (`vehicle_clearance`).

### 0.9.5
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

### 0.9.4
- **Toget brøyter snø:** snølag og snøblokker tas bort foran toget, inntil 3 blokker fra midten av sporet og 2 blokker opp, så sporet ligger brøytet bak det. Blokkene tas litt om gangen, så det ikke gir hakk. Snøblokker du selv har satt der, forsvinner også.
- **Rettet:** dype snøfall stoppet toget, og snø på sporet hindret deg i å sette ned en vogn.

### 0.9.3
- Vognvinduene er tette mot luft (`seal`).

### 0.9.2
- **Rettet:** kjørecomputeren viste bare de 32 første stasjonene (etter navn), så i en stor verden kunne resten ikke legges inn i ruta. Stasjonene står nå i en liste med søkefelt, inntil 200. Klikk på en stasjon for å legge den til.

### 0.9.1
- **Rettet:** med eksosrør på mange tog kunne addonen slå seg av etter kort tid. Da sluttet togene å virke, og nye vogner kunne ikke settes ut. Årsaken var at røyken gikk over grensen på 32 effekter når den flyttet fra ett tog til et annet.

### 0.9.0
- **Strøm i skinnene (krever Nordic Power):** bygg en **matestasjon** ved sporet, høyst 6 blokker unna. Den er 3 bred, 2 dyp og 2 høy: 11 **stasjonsvegger** og ett **mateskap** midt i øverste lag på framsiden. Oppå mateskapet setter du en 22 kV linjeklemme eller gjennomføring fra Nordic Power, og fester kraftlinja der. Høyreklikk mateskapet for å se byggetegningen og hva som mangler, eller hvor full stasjonen er.
- Stasjonen gir strøm til alt spor som henger sammen, 250 blokker hver vei. Det gjelder også gjennom sporveksler, uansett hvordan de står. Bygg flere stasjoner på lange strekninger.
- **Elmotor** (ny blokk): bygg én hvor som helst på toget, så går drivboggiene på strøm i stedet for brensel. Strømbruken følger vekt, akselerasjon og bakker. HUD-en viser hvor full stasjonen er. Elektriske tog har ingen eksos eller motorlyd.
- Uten strøm ruller toget til det stopper, og HUD-en sier fra. Har toget også brenselkasse, tar den over.
- Stasjonen rommer 50 MJ og lades med inntil 440 kW. Å få et tog på 45 tonn opp i toppfart tar ca. 9 MJ, og i jevn fart på flatmark bruker det ca. 18 kW.
- Skinnene du har, virker som før, og du får ikke støt. I kreativ går toget uten strøm.
- Er du langt unna, bruker tog uten fører det stasjonen har lagret. Den lades først igjen når området rundt stasjonen og generatorene er lastet.
- **Rettet:** flerspiller virket ofte ikke (feil siden 0.6.0). Spillere ble avvist med «Blokklista er ikke lik serverens», fordi noen blokker ble registrert i ulik rekkefølge hos server og spiller.
- **Rettet:** når du tok opp et spor, ble ruter og signaler regnet med det gamle sporet til noe annet ble endret.

### 0.8.0
- **Togfløyte:** trykk J mens du sitter i førersetet (kan byttes i Innstillinger → Kontroller). Den høres 96 blokker unna. Tog uten fører blåser når de drar fra en stasjon.
- **Tynne vegger, hjørner, vinduer og dører** i rødt, grønt og kremgult, og et tynt tak. Veggen står i ytterkanten av blokka, på den siden du ser mot, så du får nesten hele bredden på 5 blokker inne i vogna. Hjørnet får plater foran deg og til høyre.
- Dørene er to blokker høye og åpnes med høyreklikk, også mens toget kjører. Sett døra mens du står utenfor, så flukter den med veggen. Åpningen over stigtrinnet på siden av understellet passer til en dør.

### 0.7.0
- **Stasjonsskilt** (ny blokk): sett det ved sporet og gi stasjonen et navn. Høyreklikk for å endre navnet. Tog uten fører stopper med fronten ved skiltet.
- **Kjørecomputer** (ny blokk): bygg den på en vogn og høyreklikk. Velg stasjonene i rekkefølge, hvor lenge toget skal stå på hver (5 til 120 sekunder), og start. Toget kjører ruta om og om igjen uten fører. Stopp det i det samme vinduet; så lenge det kjører selv, kan ingen ta førersetet.
- Toget finner korteste vei selv og stiller sporvekslene det trenger, men aldri en veksel det står en vogn i, eller en på en strekning et annet tog har fått grønt for. Det følger lyssignalene og stopper for vogner i sporet, akkurat som når du kjører.
- Toget snur bare på stasjoner. Må det snu underveis for å komme fram, legger du til en stasjon der det skal snu. Finner det ikke veien, venter det et halvt minutt og prøver neste stasjon.
- Sammen med lasterampene fra 0.6.0 blir dette en godsrute: sett rampa der luka står når toget holder på stasjonen.
- Det trenger brensel når det ble startet i survival. Startet i kreativ går det uten.
- Toget holder landet rundt seg lastet, så det kjører også når du er langt unna. Det er plass til omtrent to tog uten fører langt borte fra spillere samtidig (verdensregelen for addoner, 64 chunker).
- **Rettet:** oppskriftene med planker (skinner, understell, førersete, brenselkasse) kunne ikke lages, fordi de brukte en blokk som ikke finnes (feil siden 0.1.0). Nå virker alle slags planker.

### 0.6.0
- **Lyssignal** (ny blokk): sett det ved sporet mens du ser den veien toget skal kjøre. Det gjelder tog som kjører den veien, og hører til det nærmeste sporet, høyst 6 blokker unna. Det vokter strekningen fram til neste signal samme vei, eller til sporet slutter, slik vekslene står.
- Det er rødt når det står en vogn på strekningen, eller når et annet tog har fått lov til å kjøre inn på den. To tog slipper derfor ikke inn mot hverandre på enkeltspor når det står et signal i hver ende.
- Toget bremser av seg selv og stopper én blokk foran rødt. HUD-en sier «Rødt signal». Gi pådrag igjen når det blir grønt.
- **Lasterampe** og **losserampe** (nye blokker, 54 plasser hver) ved sporet, og **lasteluke** (54 plasser) som du bygger på vogna. Når toget står stille med luka inntil en rampe (høyst 1,8 blokker fra midte til midte), flyttes 16 gjenstander i sekundet av seg selv: lasterampa fyller luka, losserampa tømmer den. Bare luka røres. Alle andre kister om bord er førerens egne.
- **Væske, når Nordic Logistics er på:** to væskeramper (fyller eller tømmer toget) og en **væskeluke**. De tar 16 m³ hver og flytter 2 m³ i sekundet. Rør og tanker fra Logistics kobles rett på, både ved sporet og om bord, så en tankvogn er en luke med tanker bak.
- **Rettet:** når du tok opp en vogn med jernbanenøkkelen, ble understellet stående igjen på sporet som vanlige blokker (feil siden 0.1.0). Slike blokker må graves bort.

### 0.5.0
- **Vekt:** alt du bygger på vognene veier. Et tungt tog starter saktere og trenger lenger vei for å stoppe. Et tomt understell på 15 blokker veier ca. 30 tonn, og en vanlig blokk 1,5 tonn. Det som ligger i kister, veier ikke.
- **Trekkraft:** hver drivboggi drar likt, og over 29 km/t er det motoren som setter grensen. I bakker mister et tungt tog fart, og er det for tungt, stopper det og HUD-en sier fra. Én drivboggi klarer ca. 200 tonn i den bratteste bakken (1:10) og ca. 390 tonn i 1:20.
- **Brenselkasse** (ny blokk, 9 plasser): bygg den på en av vognene og legg i kull, stokker, planker eller kvist. En kull går ca. 320 blokker i toppfart med to drivboggier. Tomt for brensel: toget ruller til det står. I kreativ kjører toget uten brensel.
- HUD-en viser vekta, og hvor mange minutter brenselet varer på fullt pådrag.
- **Rettet:** beskjeden om hvorfor toget står (sporet slutter, noe i veien) forsvant etter et halvt sekund. Nå står den til du gir pådrag igjen.

### 0.4.0
- Krever core 0.95.0 (API 1.206).
- **Hjulene snurrer** etter farten, og den veien toget går. Høyst 24 boggier samtidig; de andre viser hjulene uten snurring.
- **Lyd:** dieselmotor fra drivboggien og hjul på skinner. Tonen stiger med farten.
- **Eksosrør** (ny blokk): bygg det på vogna. Det ryker svakt på tomgang og mer med pådraget.
- **Rettet:** toget koblet seg bare på en vogn når det fikk pådrag helt inntil den. Nå kobler det seg også når det ruller eller bremser det siste stykket.
- En ny vogn får alltid nesa dit du ser. Før fulgte den nesa på nærmeste vogn, som ikke trengs lenger.

### 0.3.0
- Krever core 0.93.0 (API 1.204). Tastene J og U er borte.
- **Høyreklikk om bord:** klikk på førersetet for å kjøre, og på koblingsbjelken i enden av vogna med tom hånd for å koble til eller fra. Drivboggien og jernbanenøkkelen virker nå på boggien eller vogna du klikker på, ikke bare på bakken ved siden av.
- **Førersetet snus:** det settes med pulten dit du ser, og W kjører den veien setet vender. Med et sete i hver ende har toget førerhus i begge. Et sete på tvers kjører mot nesa. Seter som alt står i en vogn, må settes på nytt.
- **Rettet:** på spor nord-sør ble boggiene til det 15 lange understellet stående ved siden av vogna, som da ikke kunne kjøre (feil i 0.2.0). Ta opp en slik vogn og de løse boggiene med jernbanenøkkelen, og sett den ut på nytt.
- Kister, dører og trapper på vogna virker og følger med toget (kjernen).

### 0.2.0
- Krever core 0.92.0 (API 1.203).
- **Kollisjon:** vognene stopper mot terreng, bygg og andre kjøretøy, også i svinger og bakker (core 543). Vogner i samme tog treffer ikke hverandre. HUD-en sier fra når noe står i veien.
- **Kobling av snudde vogner:** vogner som står hver sin vei, kan nå kobles og beholder retningen sin (core 549).

### 0.1.1
- **Rettet:** vogner på spor som går nord-sør, ble satt ut på tvers av sporet med løse boggier og kunne ikke kjøre. Vogner på spor mot vest fikk nesa feil vei. Nå settes vogna alltid rett på sporet, også i svinger, med nesa dit spilleren ser.

### 0.1.0
- **Spor** 3 blokker bredt (pukk, sviller, to skinner) som 3D-kurve. Skinneleggeren har buer med radius 24–160 (standard 32), høyst 128 blokker per legging, sporveksler og 1 skinne per 2 blokker. Sporet kan stige høyst 1:10, og spilleren får beskjed når noe står for nær sporet for en 5 bred vogn.
- **Understell** på 7, 11 og 15 blokker, 5 brede, med to løpeboggier, stigtrinn og runger. Spilleren bygger kasse, tak og innredning selv, opptil 4 blokker over dekket. **Drivboggi** settes inn i stedet for en løpeboggi.
- **Førersete** og kjøring: J setter deg i setet, W og S stiller pådraget (5 trinn fram, 2 bakover), mellomrom bremser. Flere drivboggier per vogn gir raskere akselerasjon. Toppfart 72 km/t. Toget bremser selv for enden av sporet og for vogner foran.
- **Kobling**: et tog som stopper mot en vogn, kobler seg på av seg selv. U kobler til eller fra. Hele toget følger samme rute over skjøter og sporveksler.
- **Sporvekselnøkkel** velger rett fram eller avgrening; den virker ikke mens en vogn står i vekselen. **Jernbanenøkkel** tar opp spor og tomme vogner.

# Før sammenslåingen: Nordic Minecarts

### 0.6.1
- Vekseldrevet virker også når det står 3 blokker fra sporvekselen, slik guiden sier (punkt 841). Før virket det bare opptil 2.

### 0.6.0
- **Signaler styrer sporet** (punkt 776): med Nordic Circuits slår signal drivskinna på og slipper bremseskinna, og når signalet går, går de tilbake.
- **Vekseldrev:** ny blokk ved en sporveksel. Signal gir avgrening, uten signal rett fram.

### 0.5.0
- **Drivskinner, bremseskinner og signalskinner** (punkt 799): plater du setter midt mellom skinnene. Drivskinna sender vogna 64 blokker videre uten fører, bremseskinna stanser den, og signalskinna gir signal til Nordic Circuits mens en vogn er på den. Driv- og bremseskinner slås av og på med høyreklikk, og en vogn som står der, kjører videre.
- **Koble vogner** med vognkroken. Kjør fra hvilken som helst vogn i rekka.
- **Gruvevogn med kiste** (27 plasser).
- **Ta opp vogner** med snik + høyreklikk med skinnetanga. En vogn som hogges i stykker, gir vogna tilbake.
- Sett deg i en vogn med høyreklikk og tom hånd. En ny vogn settes på sporet med nesa dit du ser, og inntil vogna som står der.
- **Skinneleggeren heter nå skinnetang**, og har fått nytt ikon (punkt 765).

### 0.4.0
- **Skinnenøkkelen er fjernet.** Ta bort skinner med snik + høyreklikk med skinneleggeren.

### 0.3.0
- **Guideboka** (tast P): egne sider om skinner, sporveksler og kjøring, på norsk og engelsk.
- **Skinneleggeren fjerner også skinner:** snik + høyreklikk på skinnen, og du får skinnene tilbake. Skinnenøkkelen virker som før.
- Krever en ny core (`curve_tool_sneak_use`).

### 0.2.4
- Vogna går jevnt over skinneskjøtene (punkt 735). Før bremset den nesten til stopp i hver skjøt, fordi hver skinne var en egen bane. Nå settes skinnene foran sammen til én rute, og vogna bremser bare der sporet tar slutt.
- Vogna snur ikke lenger om der to skinner er lagt hver sin vei.

### 0.2.3
- **Ny tekstur:** ikonet for sporvekselnøkkelen.

### 0.2.2
- Sider i guideboka (punkt 624).

### 0.2.1
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

### 0.2.0
- Bruker kurveverktøyet fra core 0.81 (punkt 523): skinneleggeren legger endene midt i blokka (`center`), musehjulet endrer buradius (`radius` 3–32, standard 8) og en ende midt på en skinne lager en sporveksel (`split`).
- Skjøter og sporveksler: i enden av en bane spør vogna core (`curves.at_point`) og fortsetter på skinnen som peker videre i kjøreretningen. Ved en sporveksel bestemmer sporvekselnøkkelen (ny) om den tar rett fram eller avgrening; valget lagres per blokk.

### 0.1.1
- Vogna kjører videre over skjøten til neste skinne (hver legging er sin egen bane; i enden hopper den over på en skinne som starter eller slutter innen 2 blokker).

### 0.1.0
- Skinner 1 blokk brede (to skinner + sviller) som en 3D-kurveprofil med ekte kurver og stigning. Skinnelegger (`rail_tool`: klikk start, klikk slutt, 1 skinne per 2 blokker), skinnenøkkel som tar skinnene bort, og en gruvevogn (subgrid på skinnebanen) som spilleren sitter i og styrer med W/S (Shift = fortere).
