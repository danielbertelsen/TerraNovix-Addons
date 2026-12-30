---
title: Powered, brake and detector rails
icon: nordic_minecarts:powered_rail
order: 30
---
These are plates you put **on the ground in the middle between the rails** of a track you have already laid. On a slope they work when the plate is right under the track, but they look best where it is flat.

## Powered rail
A cart that runs over it gets full speed and rolls 64 blocks on, also without a driver. Put another one within 64 blocks to keep it going.
{recipe nordic_minecarts:powered_rail}

## Brake rail
The cart brakes softly and stops in the middle of the plate. The driver goes on with a new press of the key.
{recipe nordic_minecarts:brake_rail}

## Switching on and off
Press {key:place} on the plate with an empty hand. A cart that stands there leaves when you switch the brake rail **off** or the powered rail **on**. Where the track ends, it goes back.

## Detector rail
Gives a signal while a cart stands on it or runs over it. With Nordic Circuits you can run a wire from it to a lamp, a door or a PLC.
{recipe nordic_minecarts:detector_rail}

## Control with signals
Run wire (Nordic Circuits) up to the plate. **A signal means go:**
- The powered rail switches on, and off again when the signal ends.
- The brake rail lets go, and brakes again when the signal ends. That is a station: the cart waits until you press a button.
- A plate without a signal is still switched by hand.

A detector rail right next to a powered or brake plate controls it too.

## Switch motor
Place it at most 3 blocks from a switch. A signal picks the branch, no signal goes straight ahead. The switch key works until the signal next changes.
{recipe nordic_minecarts:switch_motor}
