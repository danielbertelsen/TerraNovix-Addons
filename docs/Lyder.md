# Lydene som trengs (punkt 780)

Alle lydene er **foreløpige**, laget av `tools/lag_lyder.py`. Bytt en lyd ved å legge en ogg-fil (mono) med samme navn i
`addons/<id>/src/sounds/` og sette byggeren til `None` i skriptet. Ingen kode må endres. Løkker må være uten klikk i skjøten.
«Viktig» er lydene der et ekte opptak betyr mest.

| Addon | Fil (.ogg) | Løkke | Når | Viktig |
|---|---|---|---|---|
| power | water_wheel | ja | vannhjulet går | ja |
| power | windmill | ja | vindmølla går | ja |
| power | wind_turbine | ja | stor vindturbin går | |
| power | water_turbine | ja | vannturbinen går | |
| power | steam_engine | ja | dampmaskinen går | ja |
| power | steam_turbine | ja | dampturbinen går | |
| power | boiler_fire | ja | kjelen fyrer | |
| power | hum | ja | motor, generator eller dynamo leverer | |
| power | transformer | ja | transformator leverer | |
| power | gears | ja | girkassa leverer | |
| smithing | trip_hammer | ja | hammerverket arbeider | ja |
| smithing | smelter_fire | ja | smelteverket smelter | |
| smithing | anvil | nei | reparasjonsbenken | ja |
| smithing | pour | nei | støping | ja |
| logistics | valve | nei | stengeventilen skrus | |
| logistics | order | nei | bestilling fra terminalen | |
| logistics | tank_clank | nei | stor tank ferdig bygget | |
| oil | pumpjack | ja | pumpejakken pumper | ja |
| oil | drill | ja | borerigg borer | |
| oil | petrol_engine | ja | bensinmotoren går | ja |
| oil | diesel_engine | ja | dieselmotoren går | ja |
| oil | refinery | ja | raffineriet arbeider | |
| oil | chemical_plant | ja | kjemiverket arbeider | |
| enemies | viper_idle, viper_hurt | nei | hoggorm | |
| enemies | lynx_idle, lynx_hurt | nei | gaupe | ja |
| enemies | draug_idle, draug_hurt | nei | draug | ja |
| enemies | barrow_dweller_idle, barrow_dweller_hurt | nei | haugbonde | ja |
| enemies | nokken_idle, nokken_hurt | nei | nøkk | ja |
| enemies | robber_idle, robber_hurt | nei | røver, bueskytter, høvding | ja |

**Grense for like maskiner:** spillet spiller høyst 8 løkker samtidig (de nærmeste), og høres innen 24–32 blokker.
Summingen i Nordic Power settes på høyst 24 omformere.

**Ikke med:** pumper, kompressorer og bånd i Logistics. De er nettblokker uten maskintilstand, og mod-API-et kan ikke
liste dem. Det trengs en lyd på nettblokken (i core) før de kan få lyd.
