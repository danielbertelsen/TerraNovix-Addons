-- The crusher: 1 metal ore -> 2 crushed ore, for every metal in the catalog.
-- Its buffers are the tags #nordic_ores:crushable (in) and #nordic_ores:crushed_materials (out), so another addon can add
-- an ore: put the raw item in the first tag, the crushed item in the second, and register a recipe on
-- "nordic_ores:crusher" (see docs/Utvide-knuseren.md). The engine takes up to 64 buffers in all.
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

-- Layers bottom to top; P is the front panel, C the controller, F a frame block or an item hatch (any outer cell).
base.define({
    id = PREFIX .. "crusher",
    window = "crusher",
    text = "nordic_ores.crusher.",
    controller = PREFIX .. "crusher_controller",
    panel = PREFIX .. "crusher_panel",
    pattern = {
        { "FFF", "FFF", "FFF" },
        { "FPF", "FCF", "FFF" },
        { "FFF", "FFF", "FFF" },
    },
    key = {
        C = PREFIX .. "crusher_controller", P = PREFIX .. "crusher_panel",
        F = { FRAME, base.INPUT_HATCH, base.OUTPUT_HATCH },
    },
    input_tag = "#nordic_ores:crushable",
    output_tag = "#nordic_ores:crushed_materials",
    recipes = recipes,
    -- Shown instead of the 27 blocks when formed and near (API 1.101). A placeholder from tools/lag_knuser_modell.py;
    -- GPT makes the real model. Origin: bottom middle of the controller, the panel side is -z.
    formed_model = {
        id = PREFIX .. "crusher",
        hide = "all",
        clips = { working = "Run", idle = "Idle", formed = "Idle" },
    },
    shaft = { rpm = 60, torque = 100, min_rpm = 20 },
    electric = { rate = 630, voltage = 230 },
    fx = { working = { effect = "dust", amount = 5, color = "#ab7047", lifetime = 0.6, offset = { y = 1.8 } } },
})
