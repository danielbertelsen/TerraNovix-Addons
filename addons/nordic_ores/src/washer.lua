-- The washer: 2 crushed ore + water -> 3 washed ore, for every metal in the catalog (1 ore -> 3 ingots after the crusher).
-- Its input is the crusher's output tag, so an ore another addon adds to it only needs a washed item in
-- #nordic_ores:washed_materials and a recipe on "nordic_ores:washer" (docs/Utvide-vaskeriet.md).
local base = require("machine_base")
local PREFIX = "nordic_ores:"
local FRAME = PREFIX .. "machine_frame"
local WATER_HATCH = PREFIX .. "water_inlet_hatch"
local WATER_PER_WASH = 0.25 -- m3: one bucket of water washes 8 crushed ore

local recipes = {}
for _, ore in ipairs(require("catalog").ores) do
    if ore.kind == "metal" then
        recipes[#recipes + 1] = { id = PREFIX .. "wash_" .. ore.id, time = 6,
            inputs = { [PREFIX .. "crushed_" .. ore.id] = 2, ["tnx:water"] = WATER_PER_WASH },
            outputs = { [PREFIX .. "washed_" .. ore.id] = 3 } }
    end
end

-- 3 x 3 x 3 with an open basin in the top middle; the shaft inlet (S) is directly below the front controller (C).
base.define({
    id = PREFIX .. "washer",
    window = "washer",
    text = "nordic_ores.washer.",
    controller = PREFIX .. "washer_controller",
    shaft_inlet = PREFIX .. "crusher_shaft_inlet",
    pattern = {
        { "FSF", "FFF", "FFF" },
        { "FCF", "FRF", "FFF" },
        { "FFF", "F F", "FFF" },
    },
    key = {
        C = PREFIX .. "washer_controller", S = PREFIX .. "crusher_shaft_inlet", R = FRAME,
        F = { FRAME, base.INPUT_HATCH, base.OUTPUT_HATCH, WATER_HATCH, base.CONTROL },
    },
    input_tag = "#nordic_ores:crushed_materials",
    output_tag = "#nordic_ores:washed_materials",
    water = { hatch = WATER_HATCH, capacity = 4, intake = 0.5 },
    recipes = recipes,
    shaft = { rpm = 60, torque = 100, min_rpm = 20 },
    fx = { working = { effect = "splash", amount = 3, color = "#9ac8e8", lifetime = 0.6, offset = { y = 2.2 }, sound = PREFIX .. "washer", range = 32 } },
})
