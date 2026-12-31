---
title: Electric motors
icon: nordic_power:motor
order: 35
---
An electric motor turns electricity into mechanical power: a cable in, a shaft out at 60 rpm. Use it for machines that run on a shaft, such as the crusher and washer in Nordic Ores. Run the shaft from the motor to the machine's shaft inlet.

## Electric motor 230 V, 3 kW
One block. The cable connects on one side and the shaft on the opposite one.
{recipe nordic_power:motor}

## Electric motor 1 kV, 20 kW
3 × 2 × 2 blocks, built from the motor's control block, with a terminal for the cable and a slow shaft socket for the shaft.
{recipe nordic_power:motor_1000}

The speed follows the voltage: with too little the motor turns slower, and a 1 kV motor on 230 V is too slow to drive anything. More than 20 % above its rating stops it. When overloaded the shaft turns slower. Press {key:place} on the motor to see voltage and speed.

## Electric motor 22 kV, 250 kW
5 × 3 × 3 blocks, with a terminal on the roof straight to an overhead line and a fast shaft socket. It turns the shaft at 600 rpm, not 60: use a gearbox for slow machines.
{recipe nordic_power:motor_22000}
