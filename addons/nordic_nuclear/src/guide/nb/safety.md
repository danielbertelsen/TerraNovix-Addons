---
title: Sikkerhet
icon: nordic_nuclear:scram_button
order: 30
---
Normal temperatur er rundt 300 °C. Den stiger når varmen ikke kommer ut: pumpene mister strømmen, vannet tar slutt, eller damptanken blir full fordi turbinen står eller bruker mindre damp enn reaktoren lager. Følg med på dampen i vinduet: stiger den jevnt, senker du stavene litt.

- **400 °C:** Skallet blir mørkerødt
- **500 °C:** Skallet gløder rødt og lyser opp hallen
- **600 °C:** Skallet gløder oransje og lekker stråling
- **1200 °C:** Kjernen smelter

**Nødstoppen** slipper alle stavene på to sekunder. De blir nede til du tilbakestiller i vinduet. Kjernen gir likevel varme i rundt ti minutter etterpå, så den trenger vann. Trykk mens skallet er rødt, ikke oransje.

**Avblåsingsventilen** slipper ut damp når turbinen står. Den kjøler, men bruker opp vannet. Åpne den i vinduet eller med et signal.

## Bygg ditt eget sikkerhetssystem
- **Temperaturmåleren** sender et signal: 1 for hver 100 °C, altså 4 ved 400 °C.
- **Nødstoppen** og **avblåsingsventilen** tar imot signal.
- **Signalluka** fra Nordic Circuits kan stå i skallet i stedet for en veggblokk. Der velger du hva hver farge i en buntkabel gjør, for eksempel nødstopp på rød og et varsel på blå når det er over 400 °C.
- **PLS-luka** kan også stå i skallet. En programmerbar styring kan lese `temperature`, `heat`, `water` og `steam` på reaktorstyringen, og sette `rods`, `scram` og `vent`.
- Et nødaggregat, for eksempel en dieselmotor fra Nordic Oil med generator, holder pumpene i gang når strømmen går.

## Når den smelter
Kjernen blir til smeltet brensel som stråler til noen i drakt graver den bort. Står reaktoren i en **tett hall**, blir gassen inne, og tykke vegger holder strålingen tilbake. Åpner du døra, siver gassen ut. Står den i det fri, er området rundt farlig i 20 minutter. Når du lager verdenen, velger du om den kan smelte, og om den eksploderer. En reaktor smelter aldri når ingen er i nærheten.

{recipe nordic_nuclear:scram_button}
{recipe nordic_nuclear:relief_valve}
{recipe nordic_nuclear:gauge}
