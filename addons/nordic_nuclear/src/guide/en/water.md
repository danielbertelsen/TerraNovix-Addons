---
title: The water reactor
icon: nordic_nuclear:water_reactor_control
order: 25
---
The water reactor is safer and gives more than the graphite reactor: a core of 5 × 3 × 5 makes about 3 MW of heat, enough for the 1 MW steam turbine. It needs enriched uranium and a steam generator of its own.

**Why safer?** The water both cools the core and keeps the reaction going. When it gets too hot or there is too little water, the reaction fades by itself, and above 450 °C it is gone. The afterheat stays, so it still needs cooling. Without it the shell can glow, and a large, dense core can leak radiation.

## Enriched uranium
The **centrifuge** turns 4 uranium ingots into 1 enriched uranium in a minute. It needs 230 V and 3 kW. Put several side by side to get more. Two enriched uranium make an **enriched fuel rod**, which lasts three times as long as an ordinary one.

## The core
Build it like the [graphite reactor](core), but with water channels instead of graphite:

- **Fuel column:** 40 kW, 38 kW more for each water channel beside it and 5 kW for each fuel column, at most 160 kW.
- Control rods, pumps, scram, relief valve and gauge work as before. Graphite does nothing here.

## Two loops
The water from the core goes round in a closed loop and never mixes with the steam:

1. **Hot water port** on the reactor to the hot water port on the steam generator.
2. **Return water port** on the steam generator back to the return water port on the reactor.
3. **Steam pipes** from the steam ports of the steam generator to the turbine (1 MW per pipe).
4. **Water pipe** from the turbine back to the water port of the steam generator.

The pipes of the two kinds of water must not touch each other. Fill the reactor with water in its water port, and pour a couple of buckets into the steam generator before you start. One hot water pipe is enough for the largest reactor.

You build the **steam generator** in the size you like, from 1 × 2 × 1 to 5 × 5 × 5 inside. Each **tube bundle** takes 125 kW, so 24 of them are enough for 3 MW.

{recipe nordic_nuclear:centrifuge}
{recipe nordic_nuclear:enriched_fuel_rod}
{recipe nordic_nuclear:water_reactor_control}
{recipe nordic_nuclear:hot_port}
{recipe nordic_nuclear:return_port}
{recipe nordic_nuclear:steam_generator}
{recipe nordic_nuclear:tube_bundle}
