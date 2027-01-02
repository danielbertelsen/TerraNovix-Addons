# Nordic Recipes

## 0.8.0 (punkt 803)
- En oppskrift som hører til en alder i tech-treet, viser «Låst: krever Jernalderen» (punkt 803). Det gjelder også støping, som ikke er en vanlig oppskrift.
- Trenger core med tech-treet (`tech_tree`).

## 0.7.0
- Tasten I virker også med inventaret, en kiste, ovnen, en arbeidsbenk eller et maskinvindu åpent, og knappen «Gjenstander» over vinduet gjør det samme (punkt 890).
- Trenger core med punkt 890.

## 0.6.0
- En låst oppskrift (arbeidsbenken, ovnen eller en maskin) viser «Låst: krever …» i panelet, og har ikke «Legg inn» (punkt 816).
- Trenger core med punkt 816 (mod-API 1.268).

## 0.5.0
- «Tilbake» øverst i oppskriftspanelet går til forrige visning, på samme fane og side (punkt 793).
- Krever en blokk et verktøy for å slippe noe, står det i panelet: under gjenstanden du slår opp, og under drops fra blokka (for eksempel «Krever hakke av jern eller bedre»).

## 0.4.2
- R og U svarer raskere: det som slipper gjenstander, leses én gang mens spilleren kommer inn, ikke ved hvert trykk. Med alle Nordic-addonene brukte hvert trykk 30–55 ms i serveren, nå ca. 3 ms (punkt 696).

## 0.4.1
- Side i guideboka (punkt 624).

## 0.4.0
- Et klikk i kreativ på noe som bare stables til 1, gir én. Lista spillet ga addonen, stoppet på 4096 gjenstander, så ting fra de siste addonene fikk 64 (punkt 686).
- Oppskriftene står i et lite panel inntil inventaret, omtrent som i Not Enough Items: to per side, `<` og `>` øverst bytter mellom arbeidsbenken, ovnen, maskinene og det som slipper gjenstanden, og blaingen er nederst (punkt 688).
- Alt som lages i arbeidsbenken, vises i rutenettet på 3 x 3. Oppskrifter uten fast mønster har én ingrediens per rute og er merket «Uten fast mønster».
- Oppskrifter og drops fra alle addonene er med, også når det er flere enn 4096 gjenstander.
- Trenger core med punkt 688.

## 0.3.1
- Knappene over oppskriftene står på én linje også ved siden av inventaret: én knapp bytter mellom «Lages» og «Brukes», og «Lagret» står ved siden av. R og U virker som før.

## 0.3.0
- Favoritter: «Lagre» over en oppskrift, og knappen «Favoritter» viser dem i panelet til venstre. Lagres per spiller i verdenen.
- Legg inn: Shift-klikk på en oppskrift for rutenettet (eller knappen «Legg inn») legger ingrediensene i rutenettet fra inventaret ditt.
- Drops: det blokker (malm, løv, busker som høstes) og dyr slipper vises som oppskrifter, begge veier.
- Oppskrifter med avslåtte gjenstander vises ikke.
- «Brukes i» finner maskinoppskrifter som tar gjenstanden gjennom en merkelapp.
- Andre addons kan legge til egne oppskrifter (`nordic_recipes:recipes`) og maskinens eget oppsett (`nordic_recipes:machine_views`), se GPT-NOTAT.md.
- Tre oppskrifter per side, og blaingen står på én linje.
- Trenger core med punkt 630 og 631.

## 0.2.0
- Oppskrifter: R over en gjenstand (i lista, inventaret, en kiste eller en oppskrift) viser det som lager den, U det den brukes i. I overlevelse gjør venstre- og høyreklikk i lista det samme.
- Oppskriftene står i et panel til venstre for inventaret, tegnet slik benken, ovnen eller maskinen viser dem. Håndverk og ovn først, så maskinoppskrifter fra alle addoner. Seks per side, og panelet blar når de ikke får plass.
- Et klikk på en plass i en oppskrift går videre til den gjenstanden (høyreklikk: det den brukes i).
- Trenger core med punkt 627 og 629.

## 0.1.0
- Gjenstandslista: et sidepanel til høyre for inventaret, kister, ovnen, benken og alle addon-vinduer, som fyller siden. Alle gjenstandene i spillet med søk på navn, id, `@addon` og `#merkelapp`, og valg av addon og kategori.
- I kreativ modus gir venstreklikk én full stabel (et verktøy gir ett) og høyreklikk én.
- Tasten I viser eller skjuler lista (kan flyttes under Kontroller). Krysset skjuler den også.
- Rutene er 32 piksler, og størrelsen (24 til 64) velges under Addons i hovedmenyen (tannhjulet ved addonen).
- Trenger core med punkt 625 (katalog), 626 (sidepaneler) og 627.
