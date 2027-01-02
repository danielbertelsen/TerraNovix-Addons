# Nordic Circuits: endringer

## 0.11.0 (punkt 803)
- **Tech-treet (punkt 803):** enkle brytere og ledninger ligger i steinalderen, styringene i techalderen.

## 0.10.2 (punkt 911)
- Signalluka: det en annen spiller endrer, vises med en gang i vinduet du har oppe (punkt 911).

## 0.10.1 (punkt 898)
- Nye teksturer.

## 0.10.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- PLS-strømforsyning: 3 kobber.

## 0.9.1 (punkt 877)
- Forklaring på `power`, `voltage_b` og `rpm_b` i vinduene til lukene og PLS-en.

## 0.9.0 (punkt 877)
- **Signalluke:** en luke du setter på en maskin eller i veggen på en multiblokk, og kobler til buntkabel. Høyreklikk den og velg hva hver av de 16 fargene gjør: styre maskinen (start og stopp, fart, eller maskinens egne valg) eller melde fra om den (temperatur, fart, hvor full en tank er). Ingen PLS trengs.
- **PLS-luke** er det nye navnet på I/O-porten. Den er den samme blokka, og går nå også i veggen på reaktorene i Nordic Nuclear.
- PLS-en kan lese **hvor full** hver tank og hvert lager i en maskin er (`fill`, 0 til 1), både i Lua og FBD.
- Teksturen på signalluka er en plassholder.

## 0.8.1 (punkt 780)
- Lyd: klikk på spak, knapp, trykkplate og dispenser, og hvesing fra stempelet.

## 0.8.0
- **Porter på vegger** (punkt 798): OG, ELLER, IKKE, RS-lås og forsinker kan settes på en vegg. Klikk på veggen, og sikt mot kanten utgangen skal peke mot (opp, ned, venstre eller høyre).
- **Spak på gulv og i tak**, ikke bare på vegg. Spak og knapp havner alltid på veggen du sikter på, også når du står på skrå.

## 0.7.4
- Raskere når mange blokker endres på en gang (punkt 756): addonen får bare beskjed om sine egne blokker.

## 0.7.3
- Tegnet på OG-, ELLER- og IKKE-portene peker nå mot utgangen.
- RS-låsen: S og R står på riktig side.
- Treknapp og treplate har tretekstur (var hvite og grå).

## 0.7.2
- Sider i guideboka (punkt 624).

## 0.7.1
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64. Portene har dreide kopier av toppteksturen, så inngangene og utgangen stemmer i alle fire retninger.

## 0.7.0 (krever punkt 593 og 594: skjermer med tegning og trykk, trådløs buss)
- **Skjerm:** en enhet på bussen med seks linjer tekst, to stolper, en graf over det siste minuttet og fire knapper. Programmet styrer den som alt annet: `out.io.screen1.line1 = "Trykk 4 bar"`. Det som ikke er satt, tar ingen plass.
- **Knappene** trykkes med høyreklikk i verdenen. `on1` bytter mellom av og på for hvert trykk, og `press1` teller trykkene.
- **Bussradio:** fører bussen videre uten kabel, innen 64 blokker. Høyreklikk stiller kanalen. Radioer på samme kanal er på samme buss, så gi hver PLS sin egen.
- **To nye blokker i FBD:** «Vis tekst» (tekst, verdi og enhet på en linje eller knapp) og «Knapp på skjerm» (på i én kjøring per trykk).

## 0.6.0 (krever punkt 592: nodeeditor i vinduer)
- **FBD i editoren:** fanen FBD er et skjema med blokker og ledninger. Høyreklikk setter ut en blokk, dra fra en utgang til en inngang kobler dem, og «Last ned» legger programmet i CPU-en. En tom CPU åpnes på FBD.
- **25 blokker:** inn og ut til alt på bussen (valgt fra en liste), OG, ELLER, IKKE, RS-lås, kant, timer på (TON), timer av (TOF), teller, sammenligning, regning, skalering, PID og en Lua-blokk.
- **Verdiene nå** vises på utgangene mens programmet går, og en feil står på blokka den gjelder. Skjemaet lagres mens du bygger.
- Fanen Lua viser programmet skjemaet ble til. Et skjema kan bli til Lua, men Lua kan ikke bli til et skjema igjen.

## 0.5.0 (krever API 1.217: databuss, I/O-funksjoner og signal per side)
- **PLS:** CPU som kjører Lua fem ganger i sekundet. Høyreklikk åpner editoren med linjenummer, feil med linje, og en liste over alt på bussen med verdiene nå. Et klikk i lista legger funksjonen i programmet. En tekst som ikke er lastet ned, ligger som kladd i CPU-en.
- **Strømforsyning:** 230 V inn bak, 24 V ut på høyre side. CPU-en står rett til høyre for den. Uten strøm stopper programmet. Er ikke Nordic Power på, går CPU-en uten.
- **Buss:** busskabel med armer, busskobling (hel blokk, til vegger), I/O-port (står ved en maskin eller i veggen på en multiblokk) og I/O-modul (eget nivå på hver side, og på hver farge i en buntkabel). Porter og moduler får et navn når de settes; høyreklikk for å endre det.

## 0.4.2
- **Rettet:** flerspiller virket ikke. Spillere ble avvist med «Blokklista er ikke lik serverens», fordi isolerte ledninger, lamper, porter, trykkplater og snubletråd ble registrert i ulik rekkefølge hos server og spiller.

## 0.4.1
- Høyreklikk på spak, knapp og forsinker med en blokk i hånda setter ikke lenger blokken oppå (snik + høyreklikk bygger som før).

## 0.4.0 (krever API 1.197: ledninger som lyser)
- Rød ledning heter nå bar ledning, og den lyser mens den fører signal.
- Forsinkeren går 0,2, 0,4, 0,6, 0,8 og 1,0 s (høyreklikk), og en pinne på plata viser tiden.

## 0.3.0 (krever API 1.196: blokkdreining opp/ned og eget lager i addonblokker)
- Knapper, stempel og dispenser kan vende opp og ned (klikk på gulv eller tak). Spak og knapper sitter riktig på alle fire vegger, og stempelhodet følger retningen til stempelet.
- Dispenseren har eget lager med 9 plasser (høyreklikk, trakt eller bånd) i stedet for å ta fra kista bak seg.

## 0.2.0 (krever API 1.195: porter og buntkabel i kjernen)
- Portene (OG, ELLER, IKKE, RS-lås, forsinker) regnes av kjernen i C++ i stedet for en PLS per port: ingen grense på 512 porter, ingen Lua per port. Samme blokker og samme oppførsel; utgangen kommer 0,2 s etter inngangene.
- Isolerte ledninger i 16 farger: hver farge er sin egen kanal, så to farger ved siden av hverandre kobles ikke. De kobles til rød ledning, porter, lamper og innganger.
- Buntkabel som fører alle 16 fargene side om side.
- Oppskrifter: 4 rød ledning + ull gir 4 hvite isolerte (farges med fargestoff fra Nordic Farming), 6 isolerte + ull gir buntkabel.
- Plassholderteksturer `insulated` og `bundled`.

## 0.1.0 (krever API 1.187: flateledninger, signaler, PLS, kontaktblokker)
- Rød ledning som festes til flaten du klikker, går opp vegger og rundt hjørner og gir full styrke i hver rute.
- Spak, steinknapp (1 s), treknapp (1,5 s), trykkplater av stein (spillere og dyr) og tre (også gjenstander), snubletråd.
- OG-, ELLER- og IKKE-port, RS-lås og forsinker (0,2–0,8 s, høyreklikk). Inngang venstre, høyre og bak, utgang foran.
- Lamper i 16 farger (farges med fargestoff fra Nordic Farming hvis den er på).
- Stempel som skyver opptil 12 blokker, og dispenser som tar fra kista bak seg.
- Plassholderteksturer (`tools/lag_teksturer.py`).
