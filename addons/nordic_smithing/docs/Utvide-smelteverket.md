# Legge til et metall i smelteverket (for andre addoner)

Smelteverket smelter alt til en tank. Inngangen er merkelappen `#nordic_smithing:smeltable`. Oppskriftene har bare `inputs`; hva de gir i tanken, står i registeret `nordic_smithing:melts`. Slik legger en annen addon til sitt metall (med `"optional_depends": ["nordic_smithing"]`, så Smithing lastes først):

```lua
if tnx.mods.is_loaded("nordic_smithing") then
    tnx.add_to_tag("nordic_smithing:smeltable", { "mymod:raw_mithril", "mymod:mithril_ingot" })
    tnx.add_to_tag("nordic_smithing:raw_ore", { "mymod:raw_mithril" })
    tnx.add_to_tag("nordic_smithing:ingots", { "mymod:mithril_ingot" })
    tnx.register_machine_recipe({ id = "mymod:smelt_mithril", machine = "nordic_smithing:smelter", time = 8,
        inputs = { ["mymod:raw_mithril"] = 2 } })
    tnx.register_machine_recipe({ id = "mymod:smelt_mithril_ingot", machine = "nordic_smithing:smelter", time = 3,
        inputs = { ["mymod:mithril_ingot"] = 1 } })
    local m = { metal = "mithril", ingot = "mymod:mithril_ingot", color = "#c8e0ff", name = "Flytende mithril" }
    tnx.extend("nordic_smithing:melts", "mymod:smelt_mithril", { metal = m.metal, units = 3, ingot = m.ingot, color = m.color, name = m.name })
    tnx.extend("nordic_smithing:melts", "mymod:smelt_mithril_ingot", { metal = m.metal, units = 1, ingot = m.ingot, color = m.color, name = m.name })
    tnx.register_fluid({ id = "metal:mithril", shared = true, density = 5000, color = "#c8e0ff", temperature = 1700 })
end
```
- `units`: hvor mange barrer metallet blir til i tanken. Rå malm gir 2 → 3 (1,5×). Har malmen allerede fått en bonus et annet sted (knust, vasket), bruk 1 → 1. En barre er alltid 1 → 1.
- `ingot` er det spilleren får når metallet støpes fra tanken; `color` farger laget i tanken; `name` er teksten ved laget (språknøkkel eller tekst).
- Gjenstandene må finnes før merkelappen fylles.
- Motoren tar høyst 64 buffere per maskin. Med Nordic Ores bruker smelteverket 55 (den skjulte bufferen og tanken for flytende brensel er to av dem, og hver væske med `tnx:fuel` blir en til), så det er plass til tre nye metaller med malm og barre.
- Nordic Ores' metaller legges inn av Smithing selv (fra registeret `nordic_ores:materials`).

## Eget flytende brensel
Smelteverket brenner lava og enhver væske som har merkelappen `tnx:fuel` (core 0.30.0, væsketanker). Tanken er en maskinbuffer, så rør, varenett og bøtter i luka for flytende brensel fyller den.
```lua
tnx.register_fluid({ id = "mymod:petrol", tags = { "tnx:fuel" }, properties = { fuel = 120 } }) -- sekunder smelteverket brenner per m3 (true = som lava, 60)
```
`tags` gjør væsken til en del av tanken (uten den når ikke rør og luke den), og `properties.fuel` sier hvor lenge den brenner (uten den regnes den ikke som brensel). Bøtta spillet lager for væsken (`base:bucket_mymod_petrol`) tas imot av luka uten mer. Mating til ovnen skjer i enheter på 10 sekunder.

## Legeringer
Smithing blander bronse, messing og stål av seg selv når tanken har delene (`src/alloys.lua`): `parts` er enheter av de smeltede metallene i tanken, `units` det som kommer ut, `item` en gjenstand fra inngangen som brukes opp (koks til stål). Metallene som trengs må finnes i tanken (tinn og sink kommer fra Nordic Ores). Barrene til legeringene smelter tilbake 1:1. En annen addon som vil ha en ny legering, registrerer metallet som vanlig (se over) og kan be om en plass i `alloys.lua` i en PR.
