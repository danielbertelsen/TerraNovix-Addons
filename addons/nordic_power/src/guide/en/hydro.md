---
title: Hydro power plant
icon: nordic_power:water_turbine
order: 40
---
An intake in a lake or river, a penstock down the hill and a turbine. More water and a higher drop give more power: up to 250 kW on the shaft. The water is not used up.

## The intake
The grate must face the water, with at least 60 blocks of water in front (full flow from 300).
{recipe nordic_power:water_intake}
{recipe nordic_power:intake_wall}
{recipe nordic_power:intake_grate}

## Penstock
Lay pipe from the port under the intake to the port at the back of the turbine, at most 400 blocks. The pipe may never go higher than the intake.
{recipe nordic_power:penstock}
{recipe nordic_power:penstock_port}

## The turbine
The turbine turns at 600 rpm, so a generator connects straight to it. Several turbines on one intake share the water.
{recipe nordic_power:water_turbine}
{recipe nordic_power:turbine_casing}
{recipe nordic_power:turbine_shaft}

## Generators
The first two take 600 rpm. The small one gives 1 kV straight to a cable, the large one gives 22 kV straight to an overhead line. The biggest, 132 kV and 1 MW, takes 3000 rpm from the 1 MW steam turbine.
{recipe nordic_power:generator_1000}
{recipe nordic_power:generator_22000}
{recipe nordic_power:generator_132000}
