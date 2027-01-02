# Nordic Biomes: endringer

## 0.19.0
- **Mer liv på havbunnen (punkt 941):** sukkertareskog, sjøgresseng, skjellbanker, steinrev og rullesteiner, korallhager på dypet og groper med leirbunn.
- Nye ting: sukkertare, blæretang, øyekorall, dødningehånd, sjøanemone, svamp, kråkebolle, sjøstjerne og blåskjell.
- Krever core med `worldgen_seabed`. Gjelder land som lages etter oppdateringen.

## 0.18.0
- **Tre nye landformer (punkt 870):** isbre med isvegg og bresjø, vulkansk land med lavamark, askekjegler og lavakratre, og canyon med terrasser og elv.
- **Ny biom, urskog:** små skoger med svære trær, døde stammer og veltede stammer med mose. Kan slås av i Opprett verden.
- Landformene har egne biomer, som bare finnes der: isbre, breforland, lavamark, askekjegle, lavakrater og canyon.
- Svaberg og kalksteinskyst har nå store sammenhengende gressflekker mellom berget, og stup av samme stein.
- Krever core med `stamp_biome_map`. Gjelder land som lages etter oppdateringen.

## 0.17.0
- **Fjord med kystklipper (punkt 867):** en lang fjord inn fra havet, med stup, fire bekkefosser og ei elv innerst.
- **Skjærgård (punkt 868):** holmer og skjær i eget biom, «Svaberg»: bar gneis med gress og lyng i sprekkene.
- **Rauker, steinbuer og tafjell (punkt 869):** kalksteinskyst med rauker og tre steinbuer, og bratte platåfjell i innlandet.
- Krever core med `coast_stamps` og `stamp_biomes`. Gjelder land som lages etter oppdateringen.

## 0.16.1
- Vindlyden er tatt bort: spillet har nå egen vindlyd som følger været, og de to lå oppå hverandre.

## 0.16.0
- **Naturlyder (punkt 783):** fugler i skogen, gresshopper på enga, myrlyder, ugle om natta, vind på fjellet og vidda (og i skogen om vinteren) og drypp i huler. Stille når det regner eller snør. Styrken følger «Lydeffekter».
- **Ville bærbusker** på slåtteenga, seterbeitet, bjørkelia, eikelunden og furumoen. Med Nordic Farming 0.4.0 vokser det også ville urter, fargeplanter og korn der. Gjelder land som lages etter oppdateringen.

## 0.15.7
- 30 % færre blomster på myr enn i 0.15.6 (punkt 730). Gjelder land som lages etter oppdateringen.

## 0.15.6
- Myra har halvparten så mange blomster (punkt 730): soleihov, myrull og geitrams. Siv og gress er som før. Gjelder land som lages etter oppdateringen.

## 0.15.5
- Slåtteenga har halvparten så mange blomster (punkt 690). Gresset er som før. Gjelder land som lages etter oppdateringen.

## 0.15.4
- **Nye teksturer:** vinterkvistene til or, osp, rogn, vier, lerk og hassel.

## 0.15.3
- Side i guideboka (punkt 624).

## 0.15.2
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.15.1
- **Engtorva får kort gress nær spilleren (punkt 644 i core):** `nordic_biomes:meadow_turf` har `"cover": "nordic_biomes:meadow_grass"`, en ny plante med kort gress malt i engtorvas egen farge, så stråene ikke skiller seg fra bakken. De gjennomsiktige pikslene i teksturen har gressfargen, ellers blør de inn som tynne mørke streker når stråene ses på skrå (addon-teksturer går ikke gjennom Godots import). De andre biomene bruker basens gressblokk og får gresset derfra. I en core uten punkt 644 ser bakken ut som før.

## 0.15.0
- **Løvtrærne har egne kvister om vinteren (punkt 645 i core):** bjørk, or, osp, rogn, vier, lerk og hassel har hver sin kvisttekstur (`bare_texture`), og eika bruker basens. Teksturene er plassholdere. I en core uten punkt 645 ser trærne ut som før.

## 0.14.0
- **Hvert biom har sitt eget klima (punkt 641 i core):** temperatur, nedbør, fuktighet og hvor mye det blåser. Før hadde alle 15 grader. Vidda (rundt 8 grader om sommeren og -17 om vinteren) og høyfjellet er kalde og vindfulle, granskogen gir le, myra er fuktig, og furumoen er tørr. Regn, sludd, snø og snøfokk følger av dette og årstiden.
- Krever core med det nye været (`climate_precipitation`, `climate_wind`).

## 0.13.1
- Planker, heller og trapper har mønster i rutenettet (punkt 643 i core): planker er en stokk, heller tre på rad og trapper en trapp av seks. Samme ingredienser og antall som før. Oppskriftslista i inventaret blir fjernet i core.

## 0.13.0
- **Bergartene ligger i lag og soner (punkt 459, `rocks`, API 1.202):** kalkstein og tuff er lag som synes som bånd i fjellsider og hulevegger, gneis og gabbro er store kupler som når helt ned i dypsteinen. Før var de små klumper. Hver bergart har mer av noen malmer og mindre av andre.
- Gneis, gabbro, tuff og kalkstein teller som byggestein og kan brukes til steinverktøy (`#base:building_stone`, `#base:stone_tool_material`, `#base:rocks`).
- Ny plassholdertekstur for kalkstein (basens stein, lys): den gamle var stripete og lignet treplanker.
- I den gamle verdenstypen er de klumper i steinen som før.
- Gjelder bare nytt terreng. Krever core 0.91.0 / API 1.202.

## 0.12.1
- Vannliljene sto i en mørk kloss av vann over vannflata. De var merket `firm`, som kjernen også leser som «plante under vann».

## 0.12.0
- **Lys i hulene (punkt 538):** lyssopp og lysende lav i hulene under skog, eng og myr, og lyseblå krystaller (på gulv og i tak) i is-, fjell- og marmorhulene. De dypeste hallene har begge deler. `tools/lag_hulelys.py` lager dem; teksturene er plassholdere.
- **Mosegulvene er sammenhengende** i stedet for tilfeldige ruter av mose og stein.
- Gjelder bare nytt terreng. Ingen core-endring (API 1.199).

## 0.11.0
- **Hulene følger kjernens nye huler (punkt 459, `shape: "look"`, API 1.199).** Addonen hogger ikke lenger egne huler; den kler hulene kjernen lager etter biom og høyde: is i høyfjellet, bergsaler med grus, leire og torv under myra, røtter og hulemose nær overflaten i skog og eng, marmor og dryppstein lenger ned under skogen, og hulemose i dypet. De seks valgene i «Opprett verden» er de samme.
- Vannet i kildegrottene er borte (det kunne renne ut); kjernen lager innsjøhaller selv.
- Trollskatten og bjørnehiet settes midt i en hall i den nye generatoren.
- Krever core 0.87.0 / API 1.199.

## 0.10.0
- **Tre nye stempler (punkt 511):** «Myr» (03, med tre uregelmessige tjern), «V-dal med bekk» (04) og «Juv med foss og kulp» (05, sjeldnere). Bare landform og knutepunkter.
- `tools/lag_stempler_dal2.py` lager `myr.bin`, `vdal.bin`, `juv.bin` og innslagene i `worldgen.json`.
- Lekkasjer (skyen 22-12, 6 frø, alle stempler, 36 steder): 0.

## 0.9.0
- **To nye stempler (punkt 511):** «Bred U-dal med elv» (02A, kart 620 × 1750 blokker) og «Trang U-dal med elv» (02B, kart 340 × 1200, med urvifte i øst). Mål fra GPTs kart og snitt; fjellmassiv med skar og topper ut på sidene, dalen svinger, åpner seg mot lavland i nord og sør. Bare landform og knutepunkter (vann inn nord, ut sør).
- `tools/lag_stempler_dal.py` lager `src/stamps/dal_bred.bin`, `dal_trang.bin` og innslagene i `worldgen.json` (`--fjord` lager også et utkast til fjord 01, ikke med i utgivelsen).
- Lekkasjer (skyen 22-12, 6 frø, alle stempler): 0.
- Krever core 0.80.2 (zip-utpakkeren tok ikke med `.bin` før).

## 0.8.0
- **Første stempel: «Alpedal» (punkt 511, `register_stamp`, API 1.188).** Et ferdig landskap på 1536 × 1920 blokker (2 blokker per punkt) etter promobildet, med mål fra GPTs kart og snitt: et langt, ujevnt fjellvatn mellom spisse fjell, en foss på ca. 60 blokker, en elv i et juv gjennom dalen, en bekk på østsida, en flate til landsbyen i vest og en til industrien i øst.
- Bare landform og knutepunkter (`links`): vann inn (vatnet og bekken) og ut, to veier inn, bru og vei på en rampe på hver side av juvet, og sju husplasser. Bru, skinner, veier og hus kommer med punkt 512–514. Gress, stein, snø og trær kommer fra biomet.
- Dreies trinnløst; kjernen snur det så elva renner ut mot det laveste landet. Finn det med `/find stamp alpedal`.
- `src/stamps/alpedal.bin` lages av `tools/lag_stempel_alpedal.py`.
- Lekkasjer (målt i skyen 22-12, 8 frø, 27 steder): 0.
- Krever core 0.76.0 / API 1.188 (med 0.75.0 lekker elvebreddene, og vatnet kan tømmes).

## 0.7.3
- **Raskere skog (punkt 411).** Nær skogen er trekanttallet per chunk (full detalj, den dyreste delen i tegning og skygge) målt i skyen med `tests/trekant_test.cpp`: eikeskog 15 724 → 12 890 (−18 %), granskog 19 123 → 13 692 (−28 %), nivå 1 (−6 % og −14 %). Tre tiltak:
  - Alt løv og all bar har `edges: { sharp: ["horizontal"] }`: toppene og undersidene av løvblokkene er skarpe, de loddrette kantene er avrundet som før (omrisset sett fra siden er det samme). Størst del av gevinsten.
  - Eik og gran har egne løvblokker (`nordic_biomes:oak_leaves`, `nordic_biomes:spruce_needles`, samme utseende, tre og drops som basens) siden en addon ikke kan endre basens blokker. Strukturene og spirene bruker dem. Verdener laget med 0.7.2 beholder basens løv i de gamle trærne (de ser likt ut).
  - Ryddigere kroner: løv som henger fast med høyst to naboer fjernes og små hull fylles, så flatene kan slås sammen. Nye treslag gjør det i `tools/lag_data.py` (`tidy_cells`), de eldre (furu, gran, bjørk, eik, myrfuru, fjellbjørk) er rettet én gang med `tools/rydd_gamle_kroner.py`.
- Ny måling `tests/trekant_test.cpp`: trekanter per chunk (nivå 0–2) og tid for å lage land, i eikeskog, granskog og basens skog (se `tests/LES_MEG.md`).
- Landgenereringen (punkt 417) er målt: se PR-beskrivelsen. Ingen endring i hulene i denne versjonen (ytelsen deres ligger i kjernen).

## 0.7.2
- Retting (punkt 426): verdenslasting ga 12 advarsler fordi basens oppskrifter for furu- og bjørkeplanker (planker, halvblokk, trapp) ble stående etter at `disable.json` slo av blokkene. Oppskriftene fjernes nå med `tnx.remove_recipe` i `main.lua`. Ingen endring i core eller basen trengtes.

## 0.7.1
- Retting: sjøgress kom aldri på havbunnen, fordi vannflata og bunnen ligger i hver sin chunk ved havnivå. Kroken krever nå bare at blokkene den setter ligger i chunken.

## 0.7.0
- **Flora, bergarter og treslag** (punkt 397). Bruker API 1.175 som før. Alt nytt innhold lages av `tools/lag_data.py` (rediger der, ikke i de genererte delene).
- **Seks nye treslag:** or, osp, rogn, pil, einer og lerk, hver med stokk, løv eller bar, planker (med trapp og halvblokk), spire og frø/kongle/bær. To former per art i `worldgen.json`, og spirene vokser til samme tre (`trees_gen.lua`). Rogn gir rognebær (mat). Lerk skifter farge om høsten. Plassert i skog, lyngmo, myr, bjørkeli og vidde; or og pil i myr.
- **Furu og bjørk fra Biomes erstatter basens** (`disable.json` slår av `base:pine_*` og `base:birch_*`). Biomes' furu- og bjørkeplanker har nå trapp og halvblokk, med oppskrifter.
- **Sopp:** kantarell, steinsopp, rødskrubb og fluesopp i skog og lyngmo. De spiselige gir mat og kan plantes.
- **Ville blomster:** løvetann, kornblomst, soleie, geitrams, tistel, hvitveis, liljekonvall, soleihov, myrull og ryllik, fordelt på eng, bjørkeli, eikelund, myr og vidde.
- **Vannplanter:** nøkkerose på ferskvann og sjøgress på grunn bunn i innsjøer og hav (generatorkrok, grunn: ti prøver per chunk, bare der vannflata ligger). Valget «Vannplanter» slår den av.
- **Eføy** (stigeplate som kan klatres, lages av to bregner).
- **Bergarter og jord:** gneis, gabbro, tuff, kalkstein (alle med trapp og halvblokk, og mur når Nordic Building Blocks er på), grov jord, pakket is og blåis. Bergartene ligger som store bergkropper under jorda og som flekker i overflata i høyfjell, vidde, lyngmo og beite.
- Biomene hentet ut av `worldgen.json`: planter (opptil 255 per256 per biom, sjekket av skriptet), trær, flekker og malmårer er utvidet. `optional_depends`: nordic_building_blocks (bergartsmurene).
- Plassholdertekstur (16×16, tegnet i kode) for alt nytt; behovet står i artifacten «Missing textures».
- Testet: validator `--streng`, `generator_test` (ny del «flora, bergarter og treslag»: alle nye blokker og trær finnes i riktige biomer, nøkkerose og sjøgress finnes, og valget av gir ingen) og Godot-testen `tests/nb_godot_test.gd` (basens furu og bjørk er av, alt lastes uten feil sammen med Building Blocks og Power, former og stige finnes). Ikke spilltestet.

## 0.6.0
- Bruker API 1.175. Krever spill med API 1.175 (årstidsfarger og biomfarger fra addoner).
- **Vidda finnes også med årstider på.** Med årstider lager generatoren ingen tundra, så vidda (som tok over tundraen) falt fra ca. 21 % til 1 % av landet. Nå har vidda egen sjeldenhet (0,85) og `priority` 5: ca. 17 % med årstider, 22 % uten (snitt av tre verdener).
- **Frøplanter og blåbær vokser av motorens klokke** (`register_update`): motoren finner blokkene selv og regner med tiden mens chunken var ulastet eller spilleren sov. Egen tikk, kø og lagring i `tnx.data` er fjernet, og tillatelsen `data.store` trengs ikke lenger.
- **Årstidsfarger** på bjørkeløv og hassel (løvtre), furubar (eviggrønn), lyng, blåbær, plukket blåbærlyng og lavt enggress (gress), og toppen av mosegulv og engtorv.
- **Biomfarger** (`colors.lua`): gress og løv får egen tone i hvert addonbiom (gulere på vidda og furumoa, friskere i bjørkelia og på enga, gråere i høyfjellet).
- Testet med den ekte generatoren (også med årstider på) og motorsjekken på core main (API 1.176), ikke spilltestet.

## 0.5.0
- Bruker API 1.108 (huler og biomer fra addoner). Krever spill med API 1.108 og rettelsen av core-bug 203 (TerraNovix PR 368; huler med biomliste ble nesten borte og ulike etter chunk-rekkefølge).
- **Hulepynten er data** i stedet for Lua-krok: gulv, tak og pynt står i `caves` i `worldgen.json`. Verden lages raskere (kroken kostet ca. 1,45x), og pynten følger hulene:
  - Isgrotter: istak med istapper.
  - Marmorgrotter: marmorgulv og -tak med dryppstein opp og ned.
  - Kildegrotter: **underjordiske tjern** (vann opp til y 112, luft over), torvtak og hengende røtter.
  - Jotunsaler: hulemose på gulvet, småstein og litt dryppstein.
  - Bergsaler: grus og småstein på gulvet, en og annen istapp.
- **Ny hule: rotgrotter** (valg «Rotgrotter under skog og eng», på): smale ganger nær overflaten under skog, myr og eng, med jordtak, hengende røtter og hulemose. Tar over røttene og mosen som kroken satte i grunnspillets huler.
- **Strukturer i hulene:** trollskatt (kiste med gull, jern, kobber, kull og av og til diamant, lootabell `nordic_biomes:troll_hoard`) i bergsalene, og bjørnehi (mosebed med kvister og bregner) i hulene under skogen.
- **`priority` på biomene** i stedet for rekkefølgen i lista: engene, fjellplatået, bjørkelia og eikelunden vinner der de passer. Snitt av tre verdener: slåtteeng 2,8 %, setervoll 3,0 %, fjellplatå 4,2 %, bjørkeli 4,4 %, eikelund 4,4 % av landet (før 2,0 / 1,6 / 2,4 / 3,7 / 3,6).
- Testet med den ekte generatoren (`tests/generator_test.cpp`) på core main 7850887 (med PR 368), ikke spilltestet.

## 0.4.0
- **Ny Vidde** (`vidda`): kald, åpen slette med lav, lyng, fjellsmelle, små tjern og lave fjellbjørker. Tar over grunnspillets tundra (valget «Vidde (i stedet for tundra)», på som standard).
- **Furumo i stedet for ørken** (valg, på som standard): ingen ørken i nordisk verden; furumoen tar over landet.
- **Justerte andeler** (snitt av seks verdener): bjørkeli fra 1,2 til ca. 3,7 % av landet, eikelund fra 1,0 til 3,6 %, slåtteeng fra 0,4 til 2,0 %, setervoll fra 0,3 til 1,6 %, furumo fra 2,4 til ca. 12 % (med ørkenvalget). Myra tar nå også grunnspillets myr nær fjellfoten.
- **Fjellplatå** er ikke lenger en kopi av høyfjellet: snaufjell med gress, lavmatter, ur, lyng og spredte fjellbjørker.
- Høyfjellet har overheng under klippekantene, og bjørkelia litt.
- **Fem huletyper** (hver sitt valg i «Opprett verden», alle på):
  - Bergsaler: store haller inne i fjellet (høyfjell, fjellplatå, fjelltopper), y 135-300.
  - Isgrotter: ganger med isvegger høyt oppe i høyfjellet, y 200-420.
  - Marmorgrotter: ganger med marmorvegger under skogene, y 60-135.
  - Kildegrotter: små vannfylte grotter med leirvegger under myra, y 96-126.
  - Jotunsaler: sjeldne, svært store haller dypt under addonens biomer, y 50-118.
- **Hulepynt** mens verden lages: istapper under istak, dryppstein i marmorgrottene, hengende røtter fra taket nær overflaten og hulemose på gulvet under skog, myr og eng, småstein dypere nede.
- Nye blokker (plassholdertekstur): marmor, hulemose, hengende røtter, istapp, dryppstein. Ny struktur: fjellbjørk.
- Rettet tekster: «Lavt enggress», beskrivelsen av addonen.
- Krever spill med API 1.45 (`requires: worldgen_caves`).
- Testet med den ekte generatoren (`tests/generator_test.cpp`), ikke spilltestet.
