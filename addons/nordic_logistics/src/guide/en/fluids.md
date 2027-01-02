---
title: Fluids and gas
icon: nordic_logistics:tank
order: 30
---
## Fluids
An **intake** takes fluid from the world below it, a **pump** pushes it forward, and an **outlet** places it again. The **shutoff valve** opens and closes with {key:place}.
{recipe nordic_logistics:fluid_intake}
{recipe nordic_logistics:pump}
{recipe nordic_logistics:fluid_pipe}
{recipe nordic_logistics:tank}
{recipe nordic_logistics:shutoff_valve}
{recipe nordic_logistics:fluid_outlet}

With **Nordic Power** on, the pump needs electricity (500 W): lay a cable against one of its sides.

## Large tank
Build a hollow box of **tank walls** with one **controller** in one of the sides. The room inside can be 1 to 7 blocks each way, and every block holds 64 m³. Press {key:place} on the controller to choose a size and see where the walls go.

Swap some walls for **tank ports** and connect pipes to them. Liquid goes both in and out through the ports. The tank holds one liquid at a time.

Use **glass** in some of the walls to see the liquid inside.
{recipe nordic_logistics:tank_controller}
{recipe nordic_logistics:tank_wall}
{recipe nordic_logistics:tank_port}

## Gas
Gas needs its own pipes and tanks, and a **compressor** instead of a pump.
{recipe nordic_logistics:gas_pipe}
{recipe nordic_logistics:compressor}
{recipe nordic_logistics:gas_tank}

With **Nordic Power** on, the compressor needs electricity (1500 W).

A control hatch from Nordic Circuits in the wall of the big tank reports how full it is and what is in it.
