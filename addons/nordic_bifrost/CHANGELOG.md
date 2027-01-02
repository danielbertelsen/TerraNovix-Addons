# Nordic Bifrost: endringer

## 0.3.1 (punkt 944)
- Sammensetting med ovn, porter og varelem virker på koloniens land (på vegne av den som eier landet).
- En gjest uten lov får beskjed og kan ikke åpne vinduene.

## 0.3.0 (punkt 803)
- **Tech-treet (punkt 803):** Bifrost ligger i fremtiden. Nøkkelen er kretskort nivå 3 (med Nordic Ores også råuran), og kretskort nivå 2 uten Nordic Ores.

## 0.2.2 (punkt 912)
- Terminalen viser hvem som bestilte hver jobb (punkt 912).

## 0.2.1 (punkt 898)
- Nye teksturer.

## 0.2.0 (punkt 880 og 889)
- **Alt lages i rutenettet (punkt 889):** oppskriftene for hånd og arbeidsbenk har fått mønster eller kan legges fritt i rutene, så de trenger ikke oppskriftslista ved benken.
- Uten Nordic Ores: noen deler koster litt mindre, så de får plass i ni ruter.

## 0.1.0 (punkt 876, krever `multiblock_variants` i core)
- **Datahallen:** en lukket boks av hallpaneler, gulv, lamper og glass, fra 1 til 16 blokker hver vei og 6 høy, med gangvei av stripeforheng. Inni står **diskskap** og **regneskap** i rader, som du vil.
- **Lager:** disker i fire nivåer (4k, 16k, 64k og 256k ting), fire i hvert skap og 64 slag per skap. Et skap med ting i kan ikke brytes.
- **Terminal:** alt på lager og alt som kan lages i ett rutenett med søk. Klikk på en ting og velg hvor mange: det som finnes, tas ut, resten lages, og det som mangler, vises først. Sekken din står under, et klikk legger tingen inn.
- **Nettbrett** og tilgangspunkt: det samme vinduet på avstand.
- **Autocrafting:** monteringsenheter med oppskriftskort. Prosessorer i fire nivåer sier hvor mange jobber som går samtidig og hvor fort. En monteringsenhet inntil en ovn eller maskin bruker den. Ingenting vises på veien.
- **Inn og ut:** inntaksport og uttaksport for kister, ovner og maskiner, og rørkobling til rørene i Nordic Logistics.
- **Vareluke:** er en kiste for alle andre, så innbyggerne i Nordic Colonies kan hente og levere.
- **Strøm:** hallen bruker strøm hele tida og mye mer når den arbeider. Uten strøm er alt trygt, men låst. Nivå 3 og 4 trenger 22 kV. Finnes det ingen strøm i spillet, går hallen uten.
- Oppskriftene på nivå 3 og 4 bruker metaller og deler fra Nordic Ores når den er med, ellers gull, diamant og kretskort.
- Plassholderteksturer, laget av `tools/lag_teksturer.py`.
