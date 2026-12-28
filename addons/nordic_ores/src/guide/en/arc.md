---
title: The arc furnace
icon: nordic_ores:arc_controller
order: 28
---
The arc furnace melts crushed or washed ore into molten metal and mixes alloys. 9 ore and 1 graphite (the electrode) give 1 m³ of metal, which is 9 ingots.

## Building it
It is 5 × 4 × 5: the controller at the front of the second layer, hollow inside, and three electrode holders in a row in the middle of the roof. The rest is machine frames. Input hatches and metal valves can replace frames.

{recipe nordic_ores:arc_controller}
{recipe nordic_ores:electrode_holder}
{recipe nordic_ores:metal_inlet_valve}
{recipe nordic_ores:metal_outlet_valve}

## Power
The furnace draws about 200 kW at 22 kV. Connect the Nordic Power network next to the controller.

## Programs
- **Pure metals:** melts whatever you put in.
- **Bronze:** 3 parts copper and 1 part tin. **Brass:** 3 parts copper and 1 part zinc.
- **Steel:** 1 m³ iron and 4 coal. **Stainless steel:** 6 parts iron, 1 part chromium and 1 part nickel.

## Getting it out
The furnace only holds molten metal. Cast bars in a bar mould: put a tapping faucet against the outlet valve (sneak while placing it, or the right-click opens the window) and the mould right below it. Pick the metal in the furnace window, right-click the faucet, wait for the bar to cool and take it with an empty hand. Bronze, brass and steel only have bars with Nordic Smithing.

{recipe nordic_ores:metal_faucet}
{recipe nordic_ores:ingot_mould_basin}

The outlet valve also fills pipes and tanks, and the inlet valve draws molten metal from them, also from Nordic Smithing. A tank takes one metal at a time.
