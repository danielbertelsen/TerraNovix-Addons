---
title: Vannkraftverk
icon: nordic_power:water_turbine
order: 40
---
Et inntak i et vann eller en elv, et trykkrør ned bakken og en turbin. Jo mer vann og jo høyere fall, desto mer kraft: opptil 250 kW på akslingen. Vannet brukes ikke opp.

## Inntaket
Rista må stå mot vannet, med minst 60 blokker vann foran (full vannføring fra 300).
{recipe nordic_power:water_intake}
{recipe nordic_power:intake_wall}
{recipe nordic_power:intake_grate}

## Trykkrør
Legg rør fra koblingen under inntaket til koblingen bak på turbinen, høyst 400 blokker. Røret kan aldri gå høyere enn inntaket.
{recipe nordic_power:penstock}
{recipe nordic_power:penstock_port}

## Turbinen
Turbinen dreier i 600 omdreininger, så generatoren kobles rett på. Flere turbiner på samme inntak deler vannet.
{recipe nordic_power:water_turbine}
{recipe nordic_power:turbine_casing}
{recipe nordic_power:turbine_shaft}

## Generatorer
De to første tar 600 omdreininger. Den lille gir 1 kV rett til en kabel, den store gir 22 kV rett til en luftlinje. Den største, 132 kV og 1 MW, tar 3000 omdreininger fra dampturbinen på 1 MW.
{recipe nordic_power:generator_1000}
{recipe nordic_power:generator_22000}
{recipe nordic_power:generator_132000}
