-- Crude is the engine's own tnx:oil (nordic_oil:crude is what it looks like in the world). The refined fluids carry the tag
-- tnx:fuel and say how many seconds one m3 burns in a furnace, so Nordic Smithing's liquid fuel hatch takes them as they are.
-- With fluid_type the look must be given, or it is drawn as lava.
tnx.register_fluid({ id = "nordic_oil:crude", fluid_type = "tnx:oil", color = "#1b1612", fluid_slow = 3,
    look = { color = "#34353a", color2 = "#6a6e78", mix = 0.55, glow = 0, roughness = 0.08, specular = 1, scale = 0.3, speed = 0.1 } })
tnx.register_fluid({ id = "nordic_oil:diesel", density = 840, color = "#c9a03c", tags = { "tnx:fuel" }, properties = { fuel = 600 } })
tnx.register_fluid({ id = "nordic_oil:petrol", density = 740, color = "#e8d870", tags = { "tnx:fuel" }, properties = { fuel = 400 } })
tnx.register_fluid({ id = "nordic_oil:heavy_oil", density = 950, color = "#4a2e1a", viscosity = 4, tags = { "tnx:fuel" }, properties = { fuel = 500 } })
