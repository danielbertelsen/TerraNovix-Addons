-- With Nordic Ores the parts of the higher tiers in Nordic Machines can be made, and the cards of tier 3 and 4 are built from them. Without it
-- the recipes in recipes.json stand, with gold, diamonds and boards of the second tier instead.
if not tnx.mods.is_loaded("nordic_ores") then
    tnx.add_to_tag("tnx:future_age_key", { "nordic_machines:circuit_board_t2" }) -- the board of tier 3 needs quartz, so the future would never open
    return
end
local P, M = require("rules").P, "nordic_machines:"
local function build(result, ingredients)
    local list = {}
    for _, i in ipairs(ingredients) do list[#list + 1] = { item = i[1], count = i[2] } end
    tnx.replace_recipe({ id = P .. result, type = "shapeless", station = "base:workbench", ingredients = list, result = { item = P .. result, count = 1 } })
end
build("disk_3", { { P .. "disk_2", 2 }, { M .. "circuit_board_t3", 1 }, { M .. "microchip", 2 }, { M .. "plate_aluminium", 2 } })
build("disk_4", { { P .. "disk_3", 2 }, { M .. "circuit_board_t4", 1 }, { M .. "processor", 1 }, { M .. "plate_titanium", 2 } })
build("processor_3", { { P .. "processor_2", 2 }, { M .. "circuit_board_t3", 1 }, { M .. "microchip", 4 }, { M .. "heat_sink", 1 } })
build("processor_4", { { P .. "processor_3", 2 }, { M .. "circuit_board_t4", 1 }, { M .. "processor", 2 }, { M .. "heat_sink", 2 } })
