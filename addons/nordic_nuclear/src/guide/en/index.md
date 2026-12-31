---
title: Nordic Nuclear
icon: nordic_nuclear:reactor_control
---
A reactor makes steam for the turbines in Nordic Power without coal. A core of 5 × 3 × 5 gives about 2 MW of heat, and a third of that becomes shaft power.

**Nothing stops the reactor for you.** It has a scram button, but somebody has to press it. If you want something to keep watch, you build it yourself.

## Getting started
1. Find uranium and lead. A Geiger counter crackles near uranium ore.
2. Place the **reactor control** one block above the ground, so there is room for the floor. Right-click it, choose the size and press **Show build guide** or **Build**. Leave "Include a ready-made core" on for a core that works.
3. Run **steam pipes** from the steam port to the turbine (a gas pipe carries 1 MW, so big reactors have several ports), and **water pipes** from the turbine back to the water port.
4. Give each **coolant pump** electricity: 230 V, 2 kW.
5. Fill it with water, put fuel rods in the fuel port, and raise the control rods a little at a time in the window.

Read more about [the core](core), [the water reactor](water), [safety](safety), [spent rods](waste) and [radiation](radiation).

Without pumps some water moves around by itself. That is enough to start at low power and make the electricity for the pumps.

{recipe nordic_nuclear:reactor_control}
{recipe nordic_nuclear:reactor_wall}
{recipe nordic_nuclear:reactor_glass}
{recipe nordic_nuclear:steam_port}
{recipe nordic_nuclear:water_port}
{recipe nordic_nuclear:fuel_port}
{recipe nordic_nuclear:coolant_pump}
