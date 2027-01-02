# Endringer

## 0.22.1 (punkt 803)
- **Smeden og snekkeren følger eieren (punkt 803):** de lager det eieren har låst opp i tech-treet, også når eieren er borte. Før hoppet de over alt som hørte til en alder, også etter at alderen var åpnet.
- Kokkene følger også eieren.
- Rådhuset og byggeplassen ligger i steinalderen.
- Trenger core med tech-treet (`tech_tree`).

## 0.22.0 (punkt 779)
- **Innbyggerne jobber ved maskinene:** budet fra lagerhuset mater knuseren (Nordic Ores) og smelteverket (Nordic Smithing) med det som ligger i kistene, og bærer det knuseren lager tilbake til lagerhuset. Smelteverket får også kull. Står det en knuser på landet, går råmalmen dit først.
- Barrer og stokker bæres ikke inn i maskinene.

## 0.21.1 (punkt 809)
- Innbyggerne spiser fisken fra Nordic Boats.

## 0.21.0 (punkt 909)
- **Venner i kolonien:** eieren kan i den nye fanen Venner i rådhuset gi andre spillere lov til å bygge og åpne kister på koloniens land, og ta lova tilbake. Vennen må være i verdenen når lova gis.
- Bare eieren kan ta ned rådhuset, bestille bygg og bruke knappene i rådhuset.

## 0.20.1 (punkt 881)
- Åkeren til gården har fått en grind foran, på alle tre nivåer. Åpningen som var der, vendte inn mot husveggen, så bonden måtte hoppe over gjerdet.
- Gårder som alt står, får grinda når de bygges ut. Til da kan spilleren sette en grind i gjerdet selv.
- `tools/pack.py` regner et gjerde som en vegg og sier fra om en innhegning uten port.

## 0.20.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Landsbyblokkene (17 oppskrifter) er flyttet til Nordic Villages, der blokkene hører hjemme. Rådhus: 6 planker og 3 stein.

## 0.19.1 (punkt 780)
- Lyd: klokke når kolonien grunnlegges og vokser, klang når noe er forsket ferdig, horn ved angrep, og innbyggerne hilser med stemme.

## 0.19.0
- **Skuffer og store lagre er kister (punkt 807):** innbyggerne henter mat, varer og materialer fra skuffer, tønner, kasser, større kister og det store lageret i Nordic Logistics 0.10, og legger fra seg der, som i en vanlig kiste. Det gjelder alle blokker en addon har lagt i merkelappen `tnx:chest`. En skuffestyring er ikke selv et lager; skuffene inntil er med hver for seg.

## 0.18.0
- **Evnene gir fart til alle yrkene (punkt 872):** en flink byggmester, skogshogger, bonde, gruvearbeider eller et flinkt bud går fortere og bruker kortere tid på hver blokk. En som passer dårlig, bruker lengre tid. Bedre verktøy fra universitetet virker også på dem.
- Krever et spill med punkt 872. I et eldre spill arbeider de som før.
- **Rettet:** senger, kister og arbeidsplasser som sto på landet før rådhuset ble satt, eller før landet vokste, regnes nå med i byen.
- **Rettet:** navnene i forskningslista kuttes ikke lenger, og fjøset på nivå 1 har en lykt.

## 0.17.0
- **Landet vokser med byen (punkt 863):** hvert ferdige bygg gir land 16 blokker ut fra seg, og et vakttårn eller murtårn 32, 40 og 48 blokker på nivå 1, 2 og 3. Bygg ved kanten for å utvide dit du vil, opptil 128 blokker fra rådhuset til hver side (257 blokker bredt). Rådhuset gir fortsatt land som før.
- Landet kan ikke vokse inn i en annen koloni, og en ny koloni kan ikke grunnlegges på land som er tatt.
- Fiender som angriper, kommer fra kanten av landet, også når det er stort.
- **Muren følger bakken:** neste del av bymuren står på bakken der den kommer, inntil tre blokker høyere eller fire lavere.
- **Dyrene blir i fjøset:** gjerdet er to blokker høyt, og døra står mellom stolper. Et fjøs som alt er bygd, får det nye gjerdet når det bygges til neste nivå.
- **Lysere hus:** lamper under takbjelkene på nivå 2 og 3 i rådhuset, smia, verkstedet, fjøset, fiskerhytta, skolen og universitetet, og mer innredning på nivå 3.
- **Rettet:** en innbygger som bytter yrke, forsvinner ikke et øyeblikk. Tekstene i forskningslista kuttes ikke. Steinhelle av brostein har fått oppskrift, så snekkeren kan lage den til bymuren.

## 0.16.0
- **Bymur (punkt 860):** mur, hjørne, port og murtårn i tre nivåer: palisade, steinmur og høy mur av murstein. Alle delene er sju blokker brede og passer sammen uansett hvordan de er snudd.
- **Bygg muren på rad:** trykk **Bygg her**, og neste del står klar ved siden av. Bytt til hjørne, port eller tårn underveis. Hjørnet svinger mot innsiden, og kan snus for å svinge utover.
- Porten har tre dører, som innbyggerne åpner selv. Tårnet har stige til taket, og fra nivå 2 en vei ut på muren. Vaktene holder ulv og bjørn unna rundt murtårn også.
- Rådhuset samler hele muren i én rad, og ett trykk bestiller neste nivå for alle delene.
- Nytt emne på skolen: Murverk, som låser opp bymuren.

## 0.15.0
- **Skole og universitet (punkt 859):** to nye bygg i tre nivåer, med lærere og lærde. I den nye fanen Forskning i rådhuset velger du hva de skal arbeide med, og betaler med noe fra kistene. Et emne tar omtrent 4 til 12 minutter for én innbygger, og kortere tid når flere eller flinkere arbeider med det.
- **Noen bygg må læres først:** skolen låser opp fjøset, smia og universitetet. Universitetet låser opp nivå 3 for alle bygg. Alt en ny koloni trenger, er åpent fra start.
- Universitetet kan også gi bedre verktøy, bedre læremåter og sterkere vakter.
- En skole med lærer gjør at alle innbyggerne lærer yrkene sine fortere.

## 0.14.0
- **Innbyggerne har evner (punkt 862):** styrke, håndlag, natur, matlaging, rask til beins og kløkt, fra 1 til 10. Hvert yrke bruker to av dem. Den som passer godt, arbeider opptil halvannen gang så fort, og den som passer dårlig, bruker litt lengre tid. De blir bedre av å arbeide.
- **Velg folk til jobber:** trykk på en innbygger i rådhuset, eller høyreklikk på dem ute, for å se evnene og velge yrke. Er alle plassene tatt, bytter du ut den som passer dårligst.
- Velger du ikke selv, gir kolonien hver jobb til den ledige som passer best.
- Evnene virker foreløpig ikke på farten til byggmester, skogshogger, bonde, gruvearbeider og bud. Det kommer når spillet kan endre farten til en innbygger (punkt 872).

## 0.13.0
- **Se bygget før du bestiller (punkt 861):** når du velger bygg på byggeplassen, står det gjennomsiktig i verden. Du kan flytte det, heve det, snu det og se hvor stort det blir på høyeste nivå. Rødt er blokker byggmesteren fjerner. Lukker du vinduet, blir bygget stående så du kan gå rundt det. Trykk **Bygg her** når det står rett.
- Et bygg kan ikke lenger bestilles oppå et annet. Før rev byggmesteren det som sto der.

## 0.12.0
Fire nye bygg i tre nivåer, med arbeid til like mange som nivået (punkt 858):
- **Verksted og snekker:** lager det byggmesteren mangler av det som ligger i kistene, også i flere steg (tømmer til planker til trapper).
- **Smie og smed:** smelter glass og annet byggmesteren mangler, gjør malm til barrer, og holder et sett jernverktøy, en saks og to bøtter på lager.
- **Fjøs og fjøsrøkter:** en innhegning med ku, sau og høne (3, 5 og 7 dyr). For hvete gir de kjøtt, melk, ull, lær, egg og fjær. Dør et dyr, kommer det et nytt etter fem minutter.
- **Fiskerhytte og fisker:** må stå ved vann. Gir fisk også om vinteren. Med Nordic Farming er det fiskene derfra, ellers har Colonies sin egen, som kan stekes.
- **Alle byggene kan nå bygges uten juks:** vindu, torvtak, lykt, bord, tønne og de andre blokkene fra Nordic Villages hadde ingen oppskrift. De lages nå på arbeidsbenken, og det gjør gress og pløyd jord også. Vannet i åkeren kommer av seg selv når gården er ferdig.

## 0.11.1
- **Store eksplosjoner graves mye fortere:** addonen hører bare om rådhus, senger, kister og arbeidsplasser, ikke om hver blokk et krater tar (punkt 766).

## 0.11.0
- **Plass til 200 innbyggere (punkt 789):** bygger du rådhuset med byggeplassen, vokser koloniens land: 81, 97 og 129 blokker bredt på nivå 1, 2 og 3 (65 fra start). Før var det ikke plass til boliger for flere enn omtrent 60 ved siden av arbeidsbyggene. To kolonier må ligge minst 129 blokker fra hverandre.
- **Kjøkken og kokk:** nytt bygg i tre nivåer. Kokkene lager mat av det som ligger i kistene (brød av hvete, stekt kjøtt, og det Nordic Farming har oppskrifter på i ovnen). De bruker ikke brensel.
- **Når du er borte:** er du langt unna, står kolonien stille, og tiden regnes ut når du kommer tilbake: avling, ved, matlaging og det innbyggerne har spist. Ingen dør eller flytter mens du er borte, og det kommer ikke noe angrep den første natta. Bygging og gruvedrift venter.
- Byggmesterhytta gir like mange byggmestere som nivået (før alltid én).
- Jevnere server i store byer: skogshoggerhytter, gårder og lagerhus ses over litt om gangen, ikke alle i samme øyeblikk.
- **Rådhuset stengte innbyggerne inne:** teppet rett innenfor døra gjorde at de ikke fant veien ut igjen, og byggmesteren kom aldri til neste bygg. Teppet er flyttet i alle tre nivåene, og `tools/pack.py` sjekker nå at det går an å komme ut av alle byggene.
- En byggmester som ikke finner veien til byggeplassen tre ganger på rad, flyttes til rådhuset og prøver derfra. Hjelper ikke det, får eieren beskjed.
- Bøndene sår flere ruter samtidig på større gårder.
- Innbyggerne er spredt foran byggene i stedet for at alle står ved rådhuset. Vaktene går ved vakttårnene.
- Beskjeden om sultne innbyggere kommer høyst én gang i minuttet.
- Grensen for innbyggere er 200 som standard (før 100).

## 0.10.0
- **Mat og vekster fra Nordic Farming (punkt 773):** med Farming (0.3.0) spiser innbyggerne maten derfra, og bonden dyrker potet, gulrot, rug og de andre vekstene. Bonden sår en blanding av de frøene og røttene som ligger i kistene.
- Innbyggerne tar den mest mettende maten i kista først. Har kolonien en gård, lar de åtte av hver matvare som også kan sås, ligge igjen i kista til bonden.
- Tomme boller og bøtter legges tilbake i kista når maten er spist.
- Nytt valgfritt felt for andre addons: `leftover` i `nordic_colonies:food`.

## 0.9.8
- **Snakkebobler (punkt 732):** en innbygger sier noe i en boble over hodet når du kommer nær eller høyreklikker: en hilsen, hva som plager dem, eller at materialer mangler. Krever en core med `mobs.say`; ellers kommer replikken i chatten ved høyreklikk.

## 0.9.7
- **Innbyggere som står fast (punkt 724):** har noen stått i vann, eller vært på vei til senga eller en kiste uten å komme fram, i ti minutter til sammen, settes de i senga si.

## 0.9.6
- **Jevnere server i store byer (punkt 669):** innbyggerne gjennomgås noen få om gangen i stedet for alle på én gang.
- Har koloniene til sammen over 50 innbyggere, ses hver innbygger på hvert fjerde sekund i stedet for hvert annet. Behov, sult og vakter går like fort som før, men det kan gå et par sekunder lenger før en innbygger reagerer.

## 0.9.5
- **Nye teksturer:** røveren, bueskytteren og trollet har fått egne drakter i stedet for jegerens, handelsmannens og smedens.

## 0.9.4
- Sider i guideboka (punkt 624).

## 0.9.3
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64. Rådhuset, byggeplassen, ullkofta og regnslaget har fått egne teksturer.

## 0.9.2
- Byggene med bjørketrapper finnes også med Nordic Biomes: Biomes slår av bjørka i basen, så byggene bruker da bjørka i Biomes. Før ble de utelatt med en advarsel ved start.

## 0.9.1
- Lange stopp i store kolonier er borte: hver innbygger som frøs eller var våt, lette etter klær i alle kistene hvert tiende sekund (200 innbyggere og 300 kister ga ett bilde på ett til to sekunder). Nå leses kistene høyst én gang per runde.
- Matletingen gjentas bare når en kiste går tom, ikke etter hver matbit.

## 0.9.0
- Store kolonier lagres: kolonien lagres for seg og innbyggerne i biter på 16, så 200 innbyggere får plass (før ble en koloni over ca. 120 innbyggere ikke lagret i det hele tatt).
- Går en lagring ikke, får eieren beskjed, og det står som ERROR i loggen.
- Flere kister enn en jobbtavle kan ha som lagre gir ikke lenger en feil. Kistene over grensen er vanlige kister som arbeiderne ikke henter fra.

## 0.8.0
- Rom: et hus med seng er et lukket rom spillet følger, så en ovn eller et ildsted varmer hele huset og det holder på varmen. Bare rom rundt senger letes opp.
- Krever egenskapen `atmosphere` i spillet.
- Etter lasting beholdes figurene spillet lagret, med sekk og arbeid som de var (før ble de laget på nytt, og det de hadde plukket opp i lagringsøyeblikket kunne bli borte).

## 0.4.0
- Yrker: skogshoggerhytta gir en skogshogger, gården en bonde, gruva en gruvearbeider og lagerhuset et bud, én per nivå. Ledige innbyggere tar yrkene selv.
- Skogshoggeren feller trær (stammer med løv på toppen) innen 16 blokker fra hytta. Bonden skjærer moden hvete og sår på nytt med frø fra kistene. Gruvearbeideren driver en gang fra bunnen av sjakta. Alt de får, legger de i nærmeste kiste.
- Budet tømmer kistene i arbeidshyttene inn i lagerhuset, og betjener maskiner fra andre addons (registeret `nordic_colonies:workplace`): bærer inn det maskinen tar, og henter det den lager.
- Navn og status over hodet på innbyggerne (yrke, sulten, fryser, mangler materialer) når spillet har egenskapen `mob_labels`.
- Krever egenskapene `job_carry`, `job_dig` og `job_machine_stores` i spillet.

## 0.3.0
- Byggeplass (ny blokk): sett den der døra skal være, høyreklikk og velg bygg. Bygget reiser seg bort fra deg.
- Én innbygger blir byggmester (én til for hver byggmesterhytte). Byggmesteren rydder tomta, legger grunnmur der bakken mangler, henter materialene fra kistene på koloniens land og bærer overskuddet tilbake.
- Rådhuset viser byggene med nivå og hva byggmesteren mangler. Et trykk på et bygg bestiller neste nivå, og bare forskjellen bygges.
- Bygg fra andre addons (registeret `nordic_colonies:building`) kan bestilles på samme måte.
- Gårdene har ikke lenger ferdig hvete i åkeren (bonden sår selv).
- Krever egenskapene `npc_build_options` og `job_build_fetch` i spillet.

## 0.2.0
- Innbyggerne har behov: sult og søvn alltid, og kulde, varme og væte når verdensvalget «Klima påvirker innbyggerne» er på (standard på).
- Sultne innbyggere går til ei kiste på koloniens land og spiser (brød, kjøtt, epler, bær, melk, og mat andre addons har lagt i registeret `nordic_colonies:food`). Finner de ingenting på ti minutter, forlater de kolonien.
- De som fryser eller er for varme, går hjem. De som er gjennomvåte, fryser dobbelt så fort. Trøtte innbyggere hviler i senga.
- Rådhuset og et høyreklikk på innbyggeren viser hva som plager dem.

## 0.1.0
- Rådhus som grunnlegger en koloni med vernet land (65 × 65 blokker).
- Innbyggere flytter inn, én per seng på koloniens land, og går til senga om kvelden.
- Vinduet til rådhuset: kolonien, innbyggerne og byggene som kommer.
- Byggene i `structures/` følger med som strukturer (`nordic_colonies:townhall_1` osv.).
- Registre andre addons kan legge arbeidsplasser, bygg, mat og klær i.
