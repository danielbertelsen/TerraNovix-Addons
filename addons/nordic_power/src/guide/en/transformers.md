---
title: Transformers
icon: nordic_power:transformer_1_22_station_control
order: 60
---
A transformer changes the voltage, both ways. High voltage loses little over long runs.

## 230 V and 1 kV
One block, up to 4.6 kW. The 230 V cable goes on the west side and 1 kV on the east side.
{recipe nordic_power:transformer_230_1}

## Transformer stations
Place the control cabinet, press {key:place} on it and pick **Show building blocks** to see what is missing. The station is built from frames, cores and two bushings (one for each voltage).

- 1 and 22 kV: 20 kW
- 22 and 132 kV: 250 kW
- 132 and 420 kV: 1 MW

{recipe nordic_power:transformer_1_22_station_control}
{recipe nordic_power:transformer_22_132_station_control}
{recipe nordic_power:transformer_132_420_station_control}
{recipe nordic_power:transformer_frame}
{recipe nordic_power:transformer_core}
{recipe nordic_power:bushing_1000}
{recipe nordic_power:bushing_22000}
{recipe nordic_power:bushing_132000}
{recipe nordic_power:bushing_420000}
