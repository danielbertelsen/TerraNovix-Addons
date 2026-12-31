---
title: Dampkraft
icon: nordic_power:boiler
order: 45
---
En kjel brenner kull, stokker eller flytende brensel og koker vann til damp. Dampen går i rør til en dampmaskin eller turbin, som dreier en aksling. Vannet kommer tilbake og brukes om igjen.

Rørene er fra Nordic Logistics: gassrør til dampen, væskerør til vannet.

## Kjelen
Kjelen er en boks i den størrelsen du vil ha. Sett styringen én blokk over bakken (kjelen har gulv), velg størrelsen i vinduet og bygg. Hver blokk plass inni gir 25 kW varme. Den trenger en brenselluke, en vannkobling og en dampkobling i veggene.
{recipe nordic_power:boiler}
{recipe nordic_power:boiler_wall}
{recipe nordic_power:fuel_port}
{recipe nordic_power:water_port}
{recipe nordic_power:steam_port}

## Fyr opp
Klikk på luka med kull eller stokker i hånda, og på vannkoblingen med en bøtte vann. Bånd, rør og vannrør virker også. Kjelen bruker et minutt på å bli varm.

## Dampmaskin og turbiner
- **Dampmaskin:** 12 kW, 60 omdreininger, trenger en kjel på 60 kW.
- **Dampturbin:** 100 kW, 600 omdreininger, trenger 300 kW.
- **Stor dampturbin:** 250 kW, 600 omdreininger, trenger 750 kW.
- **Dampturbin 1 MW:** 3000 omdreininger, trenger 3 MW. Et gassrør tar 1 MW varme, så legg ett rør til hver av tre eller fire dampkoblinger. Generatoren på 132 kV passer rett på.

De bruker bare så mye damp som akslingen trenger. Er kjelen for liten, går de med mindre kraft.
{recipe nordic_power:steam_engine}
{recipe nordic_power:steam_turbine}
{recipe nordic_power:steam_turbine_large}
{recipe nordic_power:steam_turbine_huge}
{recipe nordic_power:turbine_casing}

## Vannet tilbake
Legg væskerør fra vannkoblingen på turbinen til vannkoblingen på kjelen. Uten det blir turbinen full av vann og stopper.
