# Legge til et metall i smelteverket (for andre addoner)

Smelteverkets buffere er merkelappene `#nordic_smithing:smeltable` (inn) og `#nordic_smithing:ingots` (ut). Slik legger en annen addon til sitt metall (med `"optional_depends": ["nordic_smithing"]` eller `depends`):

```lua
if tnx.mods.is_loaded("nordic_smithing") then
    tnx.add_to_tag("nordic_smithing:smeltable", { "mymod:raw_mithril" })
    tnx.add_to_tag("nordic_smithing:raw_ore", { "mymod:raw_mithril" })
    tnx.add_to_tag("nordic_smithing:ingots", { "mymod:mithril_ingot" })
    tnx.register_machine_recipe({ id = "mymod:smelt_mithril", machine = "nordic_smithing:smelter", time = 8,
        inputs = { ["mymod:raw_mithril"] = 2 }, outputs = { ["mymod:mithril_ingot"] = 3 } })
    tnx.register_fluid({ id = "metal:mithril", shared = true, density = 5000, color = "#c8e0ff", temperature = 1700 })
end
```
- Rå malm gir 2 → 3 (1,5×). Har malmen allerede fått en bonus et annet sted (knust, vasket), bruk 1 → 1.
- Gjenstandene må finnes før merkelappen fylles.
- Motoren tar høyst 64 buffere per maskin. Med Nordic Ores bruker smelteverket 53, så det er plass til fem nye metaller med malm og barre.
- Nordic Ores' metaller legges inn av Smithing selv (fra registeret `nordic_ores:materials`).
