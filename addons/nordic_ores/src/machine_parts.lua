-- With Nordic Machines: the metals fill its material tags, so all its parts can be made, and the big machines here are built
-- from them. Without it the recipes in recipes.json stand.
if not tnx.mods.is_loaded("nordic_machines") then return end
local P, M = "nordic_ores:", "nordic_machines:"

for _, metal in ipairs({ "aluminium", "titanium", "tungsten", "platinum", "lithium" }) do
    tnx.add_to_tag(M .. metal, { P .. metal .. "_ingot" })
end
tnx.add_to_tag(M .. "quartz", { P .. "quartz" })

local function build(recipe, result, ingredients)
    local list = {}
    for _, i in ipairs(ingredients) do list[#list + 1] = { item = i[1], count = i[2] } end
    tnx.replace_recipe({ id = P .. recipe, type = "shapeless", station = "base:workbench", ingredients = list,
        result = { item = P .. result, count = 1 } })
end
build("craft_arc_controller", "arc_controller", { { P .. "machine_frame", 1 }, { M .. "machine_casing_t3", 1 },
    { M .. "circuit_board_t3", 1 }, { M .. "coil_block_gold", 1 }, { P .. "graphite", 2 } })
build("drill_controller_2", "drill_controller_2", { { P .. "drill_controller_1", 1 }, { M .. "machine_casing_t3", 1 },
    { M .. "circuit_board_t3", 1 }, { M .. "gear_steel", 3 }, { P .. "nickel_ingot", 3 } })
build("drill_head_1", "drill_head_1", { { M .. "drill_bit_iron", 1 }, { "base:iron_ingot", 2 } })
build("drill_head_2", "drill_head_2", { { M .. "drill_bit_steel", 1 }, { P .. "chromium_ingot", 2 } })
build("drill_controller_3", "drill_controller_3", { { P .. "drill_controller_2", 1 }, { M .. "machine_casing_t4", 1 },
    { M .. "circuit_board_t4", 1 }, { M .. "gear_titanium", 3 }, { P .. "cobalt_ingot", 3 } })
build("drill_head_3", "drill_head_3", { { M .. "drill_bit_tungsten", 1 } })
