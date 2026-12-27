---
title: Trafoer
icon: nordic_power:transformer_1_22_station_control
order: 60
---
En trafo endrer spenningen, begge veier. Høy spenning gir lite tap over lange strekk.

## 230 V og 1 kV
Én blokk, opptil 4,6 kW. Kabelen med 230 V kobles på vestsiden og 1 kV på østsiden.
{recipe nordic_power:transformer_230_1}

## Trafostasjonene
Sett styreskapet, trykk {key:place} på det og velg **Vis byggeblokker** for å se hva som mangler. Stasjonen bygges av stativ, kjerner og to gjennomføringer (en for hver spenning).

- 1 og 22 kV: 20 kW
- 22 og 132 kV: 250 kW
- 132 og 420 kV: 1 MW

{recipe nordic_power:transformer_1_22_station_control}
{recipe nordic_power:transformer_22_132_station_control}
{recipe nordic_power:transformer_132_420_station_control}
{recipe nordic_power:transformer_frame}
{recipe nordic_power:transformer_core}
{recipe nordic_power:bushing_1000}
{recipe nordic_power:bushing_22000}
{recipe nordic_power:bushing_132000}
{recipe nordic_power:bushing_420000}
