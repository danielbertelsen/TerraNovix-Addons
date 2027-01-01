---
title: Datahallen
icon: nordic_bifrost:panel
order: 11
---
Hallen er en lukket boks med plass til 16 × 6 × 16 blokker inni. Veggene kan være paneler, gulv, lamper, glass, strøminntak, terminaler, vareluker, tilgangspunkter og stripeforheng. Inni kan det stå skap, datakabler og monteringsenheter.

Flere haller og terminaler andre steder kobles sammen med **datakabel** fra veggen. Da er alt ett lager.

## Nivåer
- **I:** disk: 4096 ting, 20 W. Prosessor: 1 jobb, fart 2, 50 W i ro, 200 W i arbeid.
- **II:** disk: 16 384 ting, 100 W. Prosessor: 2 jobber, fart 4, 250 W i ro, 1 kW i arbeid.
- **III:** disk: 65 536 ting, 600 W. Prosessor: 4 jobber, fart 8, 1,5 kW i ro, 6 kW i arbeid.
- **IV:** disk: 262 144 ting, 4 kW. Prosessor: 8 jobber, fart 16, 10 kW i ro, 40 kW i arbeid.

Et skap har fire plasser, og et diskskap tar 64 slag. Porter og nettbrett blir også bedre av høyere nivå.

## Strøm
Et vanlig **strøminntak** tar 230 V til 1 kV. Nivå III og IV trenger **strøminntaket for 22 kV**. Får hallen mindre enn den trenger i ro, låses lageret til strømmen er tilbake. Ingenting forsvinner. Får den nok til å være på, men for lite til fullt arbeid, går prosessorene saktere.

{recipe nordic_bifrost:power_inlet}
{recipe nordic_bifrost:power_inlet_hv}
{recipe nordic_bifrost:data_cable}
