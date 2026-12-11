-- The crusher: 1 metal ore -> 2 crushed ore, for every metal in the catalog.
-- 16 inputs + 16 outputs = the engine's 32-buffer limit. Ores from other addons wait for core item 182 (#tags in recipes).
local base = require("machine_base")
local PREFIX = "nordic_ores:"
local FRAME = PREFIX .. "machine_frame"

local inputs, outputs, recipes = {}, {}, {}
for _, ore in ipairs(require("catalog").ores) do
    if ore.kind == "metal" then
        local crushed = PREFIX .. "crushed_" .. ore.id
        inputs[#inputs + 1] = ore.raw
        outputs[#outputs + 1] = crushed
        recipes[#recipes + 1] = { id = PREFIX .. "crush_" .. ore.id, time = 4,
            inputs = { [ore.raw] = 1 }, outputs = { [crushed] = 2 } }
    end
end

-- Layers bottom to top; P is the front panel, C the controller, H a frame or an item hatch (the five other face centres).
base.define({
    id = PREFIX .. "crusher",
    window = "crusher",
    text = "nordic_ores.crusher.",
    controller = PREFIX .. "crusher_controller",
    panel = PREFIX .. "crusher_panel",
    pattern = {
        { "FFF", "FHF", "FFF" },
        { "FPF", "HCH", "FHF" },
        { "FFF", "FHF", "FFF" },
    },
    key = {
        C = PREFIX .. "crusher_controller", P = PREFIX .. "crusher_panel", F = FRAME,
        H = { FRAME, base.INPUT_HATCH, base.OUTPUT_HATCH },
    },
    inputs = inputs,
    outputs = outputs,
    input_tag = "#nordic_ores:crushable",
    output_tag = "#nordic_ores:crushed_materials",
    recipes = recipes,
    shaft = { rpm = 60, torque = 100, min_rpm = 20 },
    electric = { rate = 630, voltage = 230 },
    fx = { working = { effect = "dust", amount = 5, color = "#ab7047", lifetime = 0.6, offset = { y = 1.8 } } },
})
