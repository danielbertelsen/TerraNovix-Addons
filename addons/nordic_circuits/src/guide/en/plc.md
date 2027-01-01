---
title: PLC
icon: nordic_circuits:plc_cpu
order: 4
---
{recipe nordic_circuits:plc_cpu}
{recipe nordic_circuits:plc_psu}
{recipe nordic_circuits:io_module}
{recipe nordic_circuits:io_port}

## Building

1. Place the power supply, and the CPU directly to its right, seen from the front.
2. Connect 230 V to the back of the power supply. Without Nordic Power the CPU runs without power.
3. Place I/O modules and ports on the bus: next to the CPU, or with bus cable.

{recipe nordic_circuits:bus_cable}
{recipe nordic_circuits:bus_connector}

## Programming

1. Right-click the CPU.
2. Choose **FBD** (blocks) or **Lua**.
3. In FBD: right-click to add a block, and drag from a port to connect.
4. Press **Download**. The program runs 5 times a second.

## Hatches on machines

{recipe nordic_circuits:signal_hatch}

Place a hatch against a machine, or in the wall of a multiblock instead of a wall block.

- **PLC hatch**: gives the machine to the PLC over the bus.
- **Signal hatch**: connects to bundled cable, without a PLC. Right-click it, choose a colour on the left and its job on the right.
- **In**: the signal runs the machine, for example start and stop.
- **Out**: the machine sends a signal, for example when a tank is above 90%.

## Names and signals

Ports and modules get a name when placed, and you change it with right-click. In Lua they are `inp.io.name` and `out.io.name`.

- **I/O module**: wire signal per side, and per colour in bundled cable.
- **PLC hatch**: everything the machine can do. `fill` is how full each tank is, from 0 to 1.

## Screen and radio

{recipe nordic_circuits:screen}
{recipe nordic_circuits:bus_radio}

The screen has 6 text lines, 2 bars, a graph and 4 buttons. The bus radio reaches 64 blocks. The same channel means the same bus, so give each PLC its own.
