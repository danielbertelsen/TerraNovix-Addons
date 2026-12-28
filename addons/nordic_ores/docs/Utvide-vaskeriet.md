# Utvide vaskeriet fra en annen addon

Vaskeriet (`nordic_ores:washer`) gjør 2 knuste og 0,25 m³ vann til 3 rensede. Inngangen er knuserens utgang, `#nordic_ores:crushed_materials`, og utgangen er `#nordic_ores:washed_materials`.

```lua
tnx.add_to_tag("nordic_ores:washed_materials", { "mymod:washed_bismuth" })
tnx.register_machine_recipe({ id = "mymod:wash_bismuth", machine = "nordic_ores:washer", time = 6,
    inputs = { ["mymod:crushed_bismuth"] = 2, ["tnx:water"] = 0.25 }, outputs = { ["mymod:washed_bismuth"] = 3 } })
```

Addonen må ha `"depends": ["nordic_ores"]`, og malmen må alt stå i knuserens merkelapper ([[Utvide-knuseren]]). Vaskeriet bruker 33 av 64 buffere, så det er plass til 15 nye malmer.
