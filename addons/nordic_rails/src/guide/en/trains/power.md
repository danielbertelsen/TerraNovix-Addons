---
title: Electric trains
icon: nordic_rails:electric_motor
order: 50
---
Needs **Nordic Power**. The current runs in the rails, so there is no overhead wire.

## Feeder station
Build it by the track, at most 6 blocks away. It is 3 wide, 2 deep and 2 high: 11 station walls and one feeder cabinet in the middle of the top layer at the front. Put a 22 kV line terminal or bushing on top of the cabinet and attach the power line there.

Press {key:place} on the cabinet to see the building plan and what is missing, or how full the station is.

{recipe nordic_rails:feeder_cabinet}
{recipe nordic_rails:feeder_housing}

The station powers all connected track, 250 blocks each way. Build more of them on long lines.

## Electric motor
Build an electric motor anywhere on the train and the drive bogies run on electricity. With no power in the rails the train rolls to a stop, or switches to fuel if it has a fuel box.
{recipe nordic_rails:electric_motor}

A control hatch from Nordic Circuits in the cabinet of the feeder station switches it off and on, and reports how much power is stored.
