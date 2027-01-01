---
title: Safety
icon: nordic_nuclear:scram_button
order: 30
---
The normal temperature is about 300 °C. It rises when the heat cannot get out: the pumps lose power, the water runs out, or the steam tank fills up because the turbine stands still or uses less steam than the reactor makes. Watch the steam in the window: if it keeps rising, lower the rods a little.

- **400 °C:** The shell turns dark red
- **500 °C:** The shell glows red and lights the hall
- **600 °C:** The shell glows orange and leaks radiation
- **1200 °C:** The core melts

The **scram button** drops all the rods in two seconds. They stay down until you reset it in the window. The core still gives heat for about ten minutes, so it needs water. Press it while the shell is red, not orange.

The **relief valve** lets steam out when the turbine stands still. It cools, but uses up the water. Open it in the window or with a signal.

## Build your own safety system
- The **temperature gauge** sends a signal: 1 for every 100 °C, so 4 at 400 °C.
- The **scram button** and the **relief valve** take a signal.
- The **signal hatch** from Nordic Circuits can stand in the shell instead of a wall block. There you choose what each colour of a bundled cable does, for example the scram on red and a warning on blue above 400 °C.
- The **PLC hatch** can stand in the shell too. A programmable controller can read `temperature`, `heat`, `water` and `steam` on the reactor control, and set `rods`, `scram` and `vent`.
- A backup generator, such as a diesel engine from Nordic Oil with a generator, keeps the pumps going when the power fails.

## When it melts
The core turns into molten fuel that radiates until somebody in a suit digs it out. If the reactor stands in a **closed hall**, the gas stays inside and thick walls hold back the radiation. Open the door and the gas leaks out. In the open, the area around it is dangerous for 20 minutes. When you create the world you choose whether it can melt, and whether it explodes. A reactor never melts when nobody is near.

{recipe nordic_nuclear:scram_button}
{recipe nordic_nuclear:relief_valve}
{recipe nordic_nuclear:gauge}
