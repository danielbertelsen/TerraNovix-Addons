---
title: Drilling rig
icon: nordic_ores:drill_controller_1
order: 35
---
A drilling rig bores a hole down to the bedrock and then brings up ore from the [ore field](fields) below. Find the field with the geological scanner first, because the rig must stand right above it.

## The three tiers
- **Tier 1:** a 1 × 1 hole. 1 ore every 4 seconds, only the main ore. 60 rpm and 100 Nm.
- **Tier 2:** a 2 × 2 hole. 1 ore every 2 seconds, also the side ore. 60 rpm and 400 Nm.
- **Tier 3:** a 3 × 3 hole. 1 ore every second, also the rare ore. 600 rpm and 200 Nm.

The rig needs time to get up to speed: one minute for tier 1, 20 seconds for tier 2 and 5 seconds for tier 3.

## Building it
Right-click the controller and choose **Show construction**. The drill heads are at the bottom in the middle, the shaft inlet right below the controller, and the rest is machine frames. The outline stays when you close the window, until the rig is built or you choose **Hide construction**. Replace at least one outer frame with an output hatch, and preferably one with a stone and mineral hatch.

With Nordic Machines, tier 2 and 3 need machine parts of tier III and IV.

{recipe nordic_ores:drill_controller_1}
{recipe nordic_ores:drill_head_1}
{recipe nordic_ores:drill_controller_2}
{recipe nordic_ores:drill_head_2}
{recipe nordic_ores:drill_controller_3}
{recipe nordic_ores:drill_head_3}
{recipe nordic_ores:crusher_shaft_inlet}
{recipe nordic_ores:item_output_hatch}
{recipe nordic_ores:stone_hatch}

## Running
A lot of stone comes up on the way down. Where it goes depends on the hatches:

- **Only an output hatch:** everything goes there. Put a chest next to it. A belt to the crusher stops here, because the crusher does not take stone.
- **Also a stone and mineral hatch:** metal ore goes to the output hatch, and stone, coal, quartz and other minerals to the other one. Then you can lead a belt or pipe from the output hatch straight to the crusher. Put a chest next to the stone hatch.

If a hatch is full, the rig waits. The hole is filled with drill pipe, so water and lava do not run in.

The rig stands still when nobody is near.
