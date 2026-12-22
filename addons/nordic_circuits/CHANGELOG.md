# Nordic Circuits: endringer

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
