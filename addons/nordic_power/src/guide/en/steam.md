---
title: Steam power
icon: nordic_power:boiler
order: 45
---
A boiler burns coal, logs or liquid fuel and turns water into steam. The steam goes through pipes to a steam engine or a turbine, which turns a shaft. The water comes back and is used again.

The pipes are from Nordic Logistics: gas pipes for the steam, fluid pipes for the water.

## The boiler
The boiler is a box of the size you want. Place the control one block above the ground (the boiler has a floor), choose the size in the window and build. Each block of room inside gives 25 kW of heat. It needs a fuel port, a water port and a steam port in its walls.
{recipe nordic_power:boiler}
{recipe nordic_power:boiler_wall}
{recipe nordic_power:fuel_port}
{recipe nordic_power:water_port}
{recipe nordic_power:steam_port}

## Light it
Click the fuel port with coal or logs in your hand, and the water port with a bucket of water. Belts, item pipes and fluid pipes work too. The boiler needs a minute to get hot.

## Steam engine and turbines
- **Steam engine:** 12 kW, 60 rpm, needs a boiler of 60 kW.
- **Steam turbine:** 100 kW, 600 rpm, needs 300 kW.
- **Large steam turbine:** 250 kW, 600 rpm, needs 750 kW.
- **Steam turbine 1 MW:** 3000 rpm, needs 3 MW. A gas pipe carries 1 MW of heat, so lay one pipe to each of three or four steam ports. The 132 kV generator fits straight on it.

They use only as much steam as the shaft needs. With a boiler that is too small they run with less power.
{recipe nordic_power:steam_engine}
{recipe nordic_power:steam_turbine}
{recipe nordic_power:steam_turbine_large}
{recipe nordic_power:steam_turbine_huge}
{recipe nordic_power:turbine_casing}

## The water back
Lay fluid pipe from the water port of the turbine to the water port of the boiler. Without it the turbine fills with water and stops.
