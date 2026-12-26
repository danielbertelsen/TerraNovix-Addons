# Nordic Survival: endringer

## 0.1.0 (krever core med punkt 637, 638, 640 og 641)
Første versjon: kulde og varme.
- **Varme fra 0 til 100**, med en stolpe nederst til venstre som også sier hva det føles som. Den synker når følt temperatur (luft, vind, væte og klær) er under 5 grader og stiger over 10. Under 30 blir du treg, under 10 enda tregere, og på 0 tar du skade.
- **Vanskelighetsgrad:** fra varm til 0 ved −10 grader tar 12, 6 eller 3 minutter på Lett, Normal og Vanskelig. Skaden stopper ved 10 helse, ved 1 helse, eller kan drepe.
- **Væte:** regn og vann gjør deg våt, og da fryser du mer. Du tørker fortere i varmen. En egen stolpe vises når du er våt.
- **Klær** til hode, bryst, bein og føtter ved arbeidsbenken: skinn (8 grader, godt mot regn), ull (13 grader, litt) og pels (20 grader, middels, når Nordic Animals er på).
- **Bål** (for hånd: 2 pinner og 2 tømmer) og **ildsted av stein** (arbeidsbenk: 8 steinmurstein). Legg i tømmer, planker, pinner eller kull. Ildstedet brenner dobbelt så lenge på samme ved.
- **Hus holder på varmen:** rom og romvarme er slått på. Tømmer, planker, jord og snø isolerer bedre enn stein, og ull fra Nordic Building Blocks best. En åpen dør slipper varmen ut.
- **Varsel** på skjermen omtrent ett minutt før en storm.
- Kulden kan slås av når du lager verdenen, og er av i kreativ.
- Andre addons gir plaggene sine varme med komponenten `tnx:clothing` i core. De trenger ikke Nordic Survival.
- Teksturene er lånt fra basen eller bare en farge. Tallene er første forslag.
- Tester: `tests/survival_test.cpp` og `tests/kjor_godot_test.sh` (vinternatt, hus, bål og snøstorm i det ekte spillet). Ikke PC-testet.
