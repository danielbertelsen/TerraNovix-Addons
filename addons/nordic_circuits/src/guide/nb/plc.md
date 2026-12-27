---
title: PLS
icon: nordic_circuits:plc_cpu
order: 4
---
{recipe nordic_circuits:plc_cpu}
{recipe nordic_circuits:plc_psu}
{recipe nordic_circuits:io_module}
{recipe nordic_circuits:io_port}

## Bygge

1. Sett strømforsyningen, og CPU-en rett til høyre for den, sett forfra.
2. Koble 230 V inn bak på strømforsyningen. Uten Nordic Power går CPU-en uten strøm.
3. Sett I/O-moduler og porter på bussen: inntil CPU-en, eller med busskabel.

{recipe nordic_circuits:bus_cable}
{recipe nordic_circuits:bus_connector}

## Programmere

1. Høyreklikk CPU-en.
2. Velg **FBD** (blokker) eller **Lua**.
3. I FBD: høyreklikk for å legge til en blokk, og dra fra en port for å koble.
4. Trykk **Last ned**. Programmet kjører 5 ganger i sekundet.

## Navn og signaler

Porter og moduler får et navn når de settes, og du endrer det med høyreklikk. I Lua heter de `inp.io.navn` og `out.io.navn`.

- **I/O-modul**: ledningssignal per side, og per farge i buntkabel.
- **I/O-port**: settes på en maskin eller i veggen på en multiblokk.

## Skjerm og radio

{recipe nordic_circuits:screen}
{recipe nordic_circuits:bus_radio}

Skjermen har 6 tekstlinjer, 2 søyler, en graf og 4 knapper. Bussradioen rekker 64 blokker. Lik kanal betyr samme buss, så gi hver PLS sin egen.
