---
title: Vannreaktoren
icon: nordic_nuclear:water_reactor_control
order: 25
---
Vannreaktoren er tryggere og gir mer enn grafittreaktoren: en kjerne på 5 × 3 × 5 gir rundt 3 MW varme, nok til dampturbinen på 1 MW. Den trenger anriket uran og en egen dampgenerator.

**Hvorfor tryggere?** Vannet både kjøler og holder reaksjonen i gang. Blir det for varmt eller for lite vann, avtar reaksjonen av seg selv, og over 450 °C er den borte. Ettervarmen blir likevel igjen, så den trenger kjøling. Uten kjøling kan skallet gløde og en stor, tett kjerne lekke stråling.

## Anriket uran
**Sentrifugen** gjør 4 uranbarrer til 1 anriket uran på ett minutt. Den trenger 230 V og 3 kW. Sett flere ved siden av hverandre for å få mer. To anrikede uran blir en **anriket brenselsstav**, som varer tre ganger så lenge som en vanlig.

## Kjernen
Bygg som [grafittreaktoren](core), men med vannkanaler i stedet for grafitt:

- **Brenselssøyle:** 40 kW, 38 kW til for hver vannkanal ved siden av og 5 kW for hver brenselssøyle, høyst 160 kW.
- Styrestaver, pumper, nødstopp, avblåsing og måler virker som før. Grafitt gjør ingen nytte her.

## To kretser
Vannet fra kjernen går i en lukket krets og blander seg aldri med dampen:

1. **Varmtvannsluka** på reaktoren til varmtvannsluka på dampgeneratoren.
2. **Returvannsluka** på dampgeneratoren tilbake til returvannsluka på reaktoren.
3. **Damprør** fra dampluka på dampgeneratoren til turbinen (1 MW per rør).
4. **Vannrør** fra turbinen tilbake til vannluka på dampgeneratoren.

Rørene til de to vannslagene må ikke røre hverandre. Fyll reaktoren med vann i vannluka si, og hell et par bøtter i dampgeneratoren før du starter. Ett varmtvannsrør holder til den største reaktoren.

**Dampgeneratoren** bygger du i den størrelsen du vil, fra 1 × 2 × 1 til 5 × 5 × 5 inni. Hver **rørbunt** tar 125 kW, så 24 stykker holder til 3 MW.

{recipe nordic_nuclear:centrifuge}
{recipe nordic_nuclear:enriched_fuel_rod}
{recipe nordic_nuclear:water_reactor_control}
{recipe nordic_nuclear:hot_port}
{recipe nordic_nuclear:return_port}
{recipe nordic_nuclear:steam_generator}
{recipe nordic_nuclear:tube_bundle}
