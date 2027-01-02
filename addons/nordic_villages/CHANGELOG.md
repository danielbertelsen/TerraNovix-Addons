# Nordic Villages: endringer

## 0.11.1 (punkt 937)
- Lykta og den hengende lykta har fått ny form: svart jernramme med tak og hank, og glass med flamme. Lykter som alt står ute, får den nye formen.

## 0.11.0 (punkt 938)
- **Nytt torg:** brønn med tak og dragehoder, to markedsboder med skrå markiseduk, et gammelt tre med benker rundt, runestein ved bålplassen, lykter og brolegning. Gata og stiene er åpne på alle fire sidene.
- Markiseduk finnes også som halvblokk.
- Bare nye landsbyer får torget.

## 0.10.0 (punkt 784)
- **Ni nye hus i stedet for de gamle:** gjestgiveriet har to etasjer, svalgang, skjenkestue og gjesterom, smia har åpen hall med esse, og bakeriet har steinovn og salgsluke. Snekkerverkstedet, låven, vakttårnet, stua, steinhytta og bindingsverkshuset er også tegnet på nytt, med steinfot, tømmer, sammenbygde tak, dragehoder og piper.
- **Rettet:** grunnmuren fylte opp under takskjegget, så mange hus fikk en grå steinvegg utenpå langsidene, også de eldre husene.
- Bindingsverkshuset trenger ikke lenger Nordic Building Blocks.
- Bare nye landsbyer får husene. Landsbyer som alt er laget, er som før.

## 0.9.3 (punkt 924)
- Folk som snakker til deg, stopper og ser på deg i 20 sekunder, så du rekker å lese. Ikke under røverangrep.

## 0.9.2 (punkt 902 og 903)
- De som sover ligger samme vei som senga, med hodet på puta, også i senger som vender øst og vest eller som du har snudd.
- Er senga borte, legger de seg ikke på gulvet eller gresset: de holder seg hjemme om natta til senga er tilbake.

## 0.9.1 (punkt 881)
- Folk åpner dører og grinder og lukker dem etter seg, også fra andre addons (`opens_doors`). Før gikk de gjennom lukkede dører.
- Åkeren bak gårdshuset har fått en grind ut mot landet. Et gjerde stopper folk også, så de bruker grinda eller huset.

## 0.9.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Landsbyblokkene har oppskriftene sine her (flyttet fra Nordic Colonies), så de kan lages uten Colonies.

## 0.8.4
- Smeden selger Nordic Machines sin stålbarre når den er på, så den kan brukes i maskindeler.

## 0.8.3 (punkt 780)
- Lyd: folk hilser med stemme, mynter klirrer ved handel, og et horn lyder når røvere angriper.

## 0.8.2
- **Rettet (punkt 835):** tomta til et nabohus kunne grave en flere blokker dyp grøft foran døra, så beboeren sto ute og kom ikke inn. Terrenget går nå mykt over mellom tomtene. Bare nye landsbyer får rettelsen.

## 0.8.1
- Gryter, bål, skinnfeller og annet fra Nordic Depths kommer nå fra Nordic Ruins.

## 0.8.0
- **Røverangrep** (punkt 778, med Nordic Enemies 0.4.0): beboerne roper, løper hjem og holder seg inne til røverne er borte. Vaktene slåss. Hver spiller som felte røvere, får 3 kobberbarrer per røver og 10 for høvdingen når landsbyen er trygg, og beboerne takker til og med neste dag.
- Jegeren kjøper trollskinn, og smeden kjøper draugjern.

## 0.7.5
- **Navn over hodet (punkt 732):** beboerne viser navn og yrke.
- **Snakkebobler:** de hilser i en boble når du kommer nær, og svarer i en boble når du høyreklikker. Krever en core med `mobs.say`; ellers kommer replikken i chatten.

## 0.7.4
- Sider i guideboka (punkt 624).

## 0.7.3
- Smia bruker verktøybenken, rustningsbenken og reparasjonsbenken fra Nordic Smithing 0.15.1. Uten dette ble smia borte fra landsbyene.

## 0.7.2
- **Rettet:** stavkirken hadde to hull i det nedre taket (ved koret og ved inngangstaket), så den holdt ikke på varmen. Bare nye landsbyer får rettelsen.

## 0.7.1
- Sprossevinduet er tett mot luft (`seal`), så hus med vinduer holder på varmen.

## 0.7.0 (krever API 1.198, core 0.86.0)
- **Stor huspakke** (punkt 582): 12 nye hus i tillegg til de 9 gamle: høvdinghall, stavkirke, landhandel, bondegård med åker, langhus, vindmølle, rød stue, torvhytte, veverstue, stabbur, badstue og en forlatt hytte med gjemt kiste.
- **Alle hus er møblert**: senger, ovn eller ildsted, bord, hyller, tepper, lykter og arbeidsplass etter yrket. De gamle husene har også fått trappetak og sprossevinduer.
- **Loot** i kistene, 15 tabeller etter hvem som bor der (`loot.lua`).
- **Blokker fra andre addons** brukes når de er lastet (Building Blocks, Farming, Smithing, Depths, Logistics, Machines, Biomes), ellers egne eller basens. Med Nordic Biomes brukes bjørk og furu derfra.
- **Beboere** med 13 yrker (`villagers.lua`): høvding, prest, kjøpmann, bonde, landsbyboer, møller, jeger, vever, vertshusholder, smed, snekker, baker og vakt. Navn, egne klær, dagsrytme (jobb, torget midt på dagen og om kvelden, i senga om natta; vakta går om natta). Dør en, flytter en ny inn etter tre dager.
- **Handel** (`trade.lua`): høyreklikk åpner et vindu med kjøp og salg. Kobberbarrer er betalingen.
- **Større landsbyer**: rundt 15 bygg i `base:regions`. Høvdinghall, landhandel, vertshus, gård, smie og rød stue står først; resten er tilfeldig.
- 12 nye blokker: røde og okergule bord, tjæret kledning, torvtak, sprossevindu, langbord, vegghylle, teppe, hengende lykt, skigard, kornsekk og vevstol. Takstein har fått trapp og halvblokk.
- Husene tegnes av `tools/houses.py` (skriver `houses.lua`), klær og figur av `tools/skins.py`.
- Grenser: beboerne går gjennom dørene fra Building Blocks i stedet for å åpne dem. Spillet tåler 64 NPC-er, så de finnes bare når en spiller er nær.
- Test: `tests/kjor_tester.sh` (ekte generator) og `tests/kjor_godot_test.sh` (ekte spill). Ikke PC-testet.

## 0.6.0 (krever API 1.198, core 0.86.0)
- **Landsbyene har fått en gate** (punkt 462, `main.lua`, site-kroken fra API 1.190): torget i midten, en tre blokker bred grusgate gjennom landsbyen, hus på begge sider med døra mot gata og en sti til hver dør. Gata går langs åsen der landet er jevnest, og husene ligger på høyde med den.
- Hovedveiene møter landsbyen i enden av gata i stedet for midt på torget.
- Bare tomtene og gata jevnes ut; resten av landet rundt er natur som før.
- Gjelder `base:regions` (Vanlig verden). Andre verdenstyper bruker oppsettet i `worldgen.json` som før.
- Test: `tests/village_test.cpp` (hvert hus har gate til døra, ingen hus overlapper, to knutepunkt per landsby). Ikke spilltestet.

## 0.5.0 (krever API 1.198, core 0.86.0)
- **Tunnelportal på landeveien** (punkt 534): der veien går i tunnel, står det en torvportal ved hver ende (grov stein med mose, granraft, torvtak og vindskier i eik, fakler). Egen utgave for 45 grader. Tunneltypen heter `turf_tunnel` (5 høy, stein mot væske, fakler hver 12. blokk). Bare base-blokker.
- Portalen lages av `tools/portal.py` (kjør den etter endringer i designet).
- Veien svinger ikke inn mot portalen ennå (punkt 535 i core), så portalen kan stå opptil 22,5 grader skjevt på veien.

## 0.4.1
- Steinbru og viadukt har pilarer hver 10. blokk (før 16 og 14), etter PC-testen av bruene: for langt mellom føttene.

## 0.4.0 (krever API 1.192, core 0.80.0)
- **Ekte bruer på landeveien** (punkt 514, `bridges` i `worldgen.json`, docs/Bruer.md i core). Core velger typen etter hva brua krysser, lengde og høyde:
  - `culvert`: stikkrenne over bekker (høyst 32 lang og 10 høy), fylling med rør av steinmur og 2 blokker luft over vannet.
  - `timber_bridge`: trebru av granplanker med stokkrekkverk og stokkpilarer over bekker og elver (høyst 40 lang).
  - `stone_bridge`: steinbru med murrekkverk, buer og pilarer på tørt land over elver, innsjøer og lange bekkekryssinger.
  - `trestle`: trebukk med stokkpilarer hver 6. blokk over grunne senkninger (høyst 8 høy).
  - `viaduct`: viadukt av steinmur med pilarer hver 14. blokk og buer over dype daler (også stempelbrua i Alpedal).
- Bare base-blokker, så bruene virker uten andre addons. Pilarene står aldri i vannet, og vannet endres ikke.
- Testet i skyen (5 seeds med Nordic Biomes): 0 lekkasjer ved 100 bruer over vann, 3D-bilder av hver type. Ikke spilltestet.

## 0.3.0 (krever API 1.191, core 0.79.0)
- **Hovedveier mellom landsbyene** i `base:regions`-verdener (punkt 513): `country_road` er nå en hovedvei (`"network": true`) som core legger i verdenskartet mellom torgene. Grus, 5 bred med skulder og grøft, stein under, eikedekke over vann og dype senkninger, høyst 9 % stigning. Core velger ruta, skjærer og fyller i lia og bestiller bruer og tunneler (docs/Veier.md i core).
- **Torget får en flate** (punkt 512): `site` med størrelse M, høyst 10 graving og 8 fylling, 3 over flomhøyden og 600 blokker mellom landsbyene. Husene settes rundt som før.
- I andre verdenstyper enn `base:regions` blir det ingen landevei lenger (hovedveier finnes bare der). Stiene mellom husene er som før.
- Testet i skyen (2 seeds med Nordic Biomes og Building Blocks): 63–68 landsbyer, 2–6 av dem uten vei i bratt land, 0 hull i veien over vann, 0 lekkasjer ved 15 bruer. `tests/kjor_tester.sh` OK. Ikke spilltestet med denne addonen (veiene er PC-testet med en testaddon med de samme veitallene).

## 0.2.0 (krever API 1.159, core 0.20.0)
- **Nytt hus: `nordic_villages:timber_house`**, bygd og eksportert av Daniel med strukturverktøyet (punkt 304): tømmerhus av eik med dør, to senger, kiste, vinduer og flisetak. Det står som barn av torget (1–2 stk, radius 22–38) og blir med i landsbyene i nye chunker.
- Huset har `turn_blocks` (dører, senger og takfliser følger dreiningen), `requires: ["nordic_building_blocks"]`, en `entrance`-markør og en `path`-markør. Uten Nordic Building Blocks hopper generatoren over huset (advarsel i loggen), og resten av landsbyen bygges som før. Derfor er Building Blocks bare `optional_depends`.
- Kista har fortsatt innholdet fra testeksporten (64 eikedører, 64 sand, 63 granplankeheller). Bytt det mot landsbyloot før utgivelse.
- Ny test `tests/kjor_tester.sh`: den ekte `worldgen.json` i den ekte generatoren, med og uten Building Blocks.
- Ikke spilltestet.
