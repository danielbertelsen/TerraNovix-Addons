---
title: The data hall
icon: nordic_bifrost:panel
order: 11
---
The hall is a closed box with room for 16 × 6 × 16 blocks inside. The walls may be panels, floor, lamps, glass, power inlets, terminals, goods hatches, access points and strip curtains. Inside there may be racks, data cables and assemblers.

More halls, and terminals in other places, are joined with **data cable** from the wall. Then all of it is one storage.

## Tiers
- **I:** disk: 4096 things, 20 W. Processor: 1 job, speed 2, 50 W idle, 200 W at work.
- **II:** disk: 16,384 things, 100 W. Processor: 2 jobs, speed 4, 250 W idle, 1 kW at work.
- **III:** disk: 65,536 things, 600 W. Processor: 4 jobs, speed 8, 1.5 kW idle, 6 kW at work.
- **IV:** disk: 262,144 things, 4 kW. Processor: 8 jobs, speed 16, 10 kW idle, 40 kW at work.

A rack has four places, and a disk rack takes 64 kinds. Ports and the tablet get better with the tier too.

## Power
An ordinary **power inlet** takes 230 V to 1 kV. Tier III and IV need the **22 kV power inlet**. If the hall gets less than it needs when idle, the storage is locked until the power is back. Nothing is lost. If it gets enough to be on but too little for full work, the processors go slower.

{recipe nordic_bifrost:power_inlet}
{recipe nordic_bifrost:power_inlet_hv}
{recipe nordic_bifrost:data_cable}
