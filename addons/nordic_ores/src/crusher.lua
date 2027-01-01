-- The crusher: 1 metal ore -> 2 crushed ore, for every metal in the catalog.
-- Its buffers are the tags #nordic_ores:crushable (in) and #nordic_ores:crushed_materials (out), so another addon can add
-- an ore: put the raw item in the first tag, the crushed item in the second, and register a recipe on
-- "nordic_ores:crusher". The engine takes up to 64 buffers in all.
local base = require("machine_base")
local PREFIX = "nordic_ores:"
local FRAME = PREFIX .. "machine_frame"

local recipes = {}
for _, ore in ipairs(require("catalog").ores) do
    if ore.kind == "metal" then
        local crushed = PREFIX .. "crushed_" .. ore.id
        recipes[#recipes + 1] = { id = PREFIX .. "crush_" .. ore.id, time = 4,
            inputs = { [ore.raw] = 1 }, outputs = { [crushed] = 2 } }
    end
end

-- Layers bottom to top: the shaft inlet (S) is directly below the front controller (C).
base.define({
    id = PREFIX .. "crusher",
    window = "crusher",
    text = "nordic_ores.crusher.",
    controller = PREFIX .. "crusher_controller",
    shaft_inlet = PREFIX .. "crusher_shaft_inlet",
    pattern = {
        { "FSF", "FFF", "FFF" },
        { "FCF", "FRF", "FFF" },
        { "FFF", "FFF", "FFF" },
    },
    key = {
        C = PREFIX .. "crusher_controller", S = PREFIX .. "crusher_shaft_inlet", R = FRAME,
        F = { FRAME, base.INPUT_HATCH, base.OUTPUT_HATCH, base.CONTROL },
    },
    input_tag = "#nordic_ores:crushable",
    output_tag = "#nordic_ores:crushed_materials",
    recipes = recipes,
    -- Shown instead of the 27 blocks when formed and near (API 1.101). A placeholder from tools/lag_knuser_modell.py;
    -- The model predates the front-mounted controller; shift its origin one cell towards the centre.
    formed_model = {
        id = PREFIX .. "crusher",
        offset = { x = 0, y = 0, z = 1 },
        hide = { "F", "R" },
        clips = { working = "Run", idle = "Idle", formed = "Idle" },
    },
    shaft = { rpm = 60, torque = 100, min_rpm = 20 },
    fx = { working = { effect = "dust", amount = 5, color = "#ab7047", lifetime = 0.6, offset = { y = 1.8 }, sound = PREFIX .. "crusher", range = 32 } },
})
