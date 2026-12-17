# Nordic Animals: endringer

## 0.4.1
- Kategorien «Verden» (`category: world`) i Hent addons. Ingen endring i spillet.

## 0.4.0
- Bruker dyrefunksjonene fra API 1.105 (core punkt 186), så addonen krever nå API 1.105.
- Små unger: en nyfødt er halvparten så stor og vokser jevnt til full størrelse som voksen.
- Ungen følger mora med motorens `follow` (ingen Lua-styring lenger). Ungen kjennes igjen sikkert ved fødselen, med data på dyret, i stedet for etter art og sted.
- Valper jakter ikke, og elg- og isbjørnunger slår ikke tilbake før de er voksne (`mobs.set_behavior`).
- Mating med høyreklikk for geit, villrein, hund og katt (hvete eller eple til geit og rein, kjøtt til hund og katt). Mat gjør en voksen klar til å pare seg i 30 s, og to klare dyr av samme art innen 8 blokker får unger med en gang, uansett årstid. Mat til en unge gjør at den vokser fortere. Den som mater først, blir eier, og eieren slår «følg meg» av og på med tom hånd.
- Ny tillatelse: `players.items` (ta maten fra inventaret).
- Når Nordic Animals er på, gjør høyreklikk på et dyr ikke noe annet (du spiser ikke og bygger ikke mens du sikter på dyret). Slik virker `mob_used` i motoren.
- Ikke spilltestet på PC.

## 0.3.0
- Livsløp for 11 landdyr (rev, hare, hjort, geit, katt, hund, ekorn, villrein, ulv, isbjørn, elg): unge, voksen og gammel, og dyret dør av alderdom etter ca. 30 spilldøgn. Naturlig spawnede dyr er voksne.
- Avkom: to voksne av samme art innen 8 blokker, friske (minst 75 % helse) og uten ventetid, får unger i artens yngletid (vår for de fleste, vinter for isbjørn, hele året for katt og hund, og hele året i verdener uten årstider). Kullstørrelse per art, ca. 2 døgn mellom kullene, og ingen nye unger når det er mange av arten innen 32 blokker.
- Mor og unge: ungen fødes ved mora, får relasjonen `nordic_animals:mother` og holder seg ved henne til den er voksen. Kalver følger mora, ikke reinsdyrflokken.
- Ungen skadet: ulv, isbjørn og elg går til angrep på den som gjorde det (spiller eller dyr). Andre mødre flykter med ungene, og en reinkalv skremmer hele flokken.
- Elgen finnes også i biomer med merkelappene `#tundra` og `#swamp` (vidda og myr fra Nordic Biomes).
- Nye tillatelser: `entities.edit` (livssyklus og relasjoner) og `players.affect` (mora som forsvarer ungen).
- Ungene er like store som de voksne til core punkt 186 er ferdig.
- Prøvd i ekte spill i skyen (3 kull på 160 s, ungene holdt seg 1 til 4 blokker fra mora). Ikke spilltestet på PC.
