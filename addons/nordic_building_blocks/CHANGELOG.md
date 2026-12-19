# Nordic Building Blocks: endringer

## 0.3.0 (punkt 398 og 399)
Stein, tredeler og farger. Alt er vanlig addon-data og Lua, ingenting i core eller base er endret.
- **Stein (punkt 398):** 16 nye byggesteiner, hver med halvblokk, trapp og mur: kampestein, mosegrodd kampestein, polert stein, granitt, skifer og basalt, teglstein, mosegrodde, sprukne og meislede steinmurstein, granitt- og basaltmurstein, glatt, kuttet og meislet sandstein og skiferfliser. Én mur per bergart (stein, granitt, skifer, basalt, sandstein) lages av en mal. Teglstein (gjenstand) smeltes av leire; sprukne murstein og glatt sandstein smeltes i ovn; resten lages ved arbeidsbenken. Basen mangler halvblokk og trapp for basalt, så de finnes bare for byggestein-variantene her.
- **Tre (punkt 398):** falluke og grind (med den ferdige døra som grunnlag, høyde 1) og avbarket stokk og barkblokk, alle i hvert treslag (også treslag fra andre addons i `#base:planks` og `#base:logs`). Høyreklikk på en stokk med øks avbarker den (`strip.lua`).
- **Farger (punkt 399):** 16 farger av ull, teppe, farget glass, glassrute, terrakotta og betong (96 blokker). Fargene følger fargestoffene i `#nordic_farming:dyes` fra Nordic Farming. Uten Farming (valgfri avhengighet, `optional_depends`) finnes blokkene likevel, men oppskriftene for å farge dem registreres ikke (`colors.lua`). Hvit er utgangspunktet: ull av ullgjenstanden, glass av `base:glass`, terrakotta smeltes av leire, betong av sand og grus.
- Plassholdertekstur: 12 grå mønstre tegnet i kode (`tools/lag_data.py`), farget med `tint` per blokk. De ekte teksturene samles i artifacten «Missing textures» (liste i `tools/teksturbehov.json`).
- Ikke med (og hvorfor): knapp og trykkplate er signalinnganger og hører til Nordic Machines; skilt trenger tekst på blokk i kjernen. Begge er nevnt i oppgavelista.
- Valgfri avhengighet av `nordic_farming`, versjon 0.3.0.
- Tester: `bash tests/kjor_tester.sh <TerraNovix>` (ekte modmotor: laster uten advarsler, øks avbarker stokk) og `tests/bb_godot_test.gd` (Godot: materialvarianter, former, tint, farger og oppskrifter med og uten Farming).
