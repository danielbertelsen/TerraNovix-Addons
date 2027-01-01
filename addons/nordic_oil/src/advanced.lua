-- With Nordic Ores the metals for the higher tiers of Nordic Machines can be had, so the biggest machines here need those parts.
-- Without it the recipes in recipes.json stand.
if not tnx.mods.is_loaded("nordic_ores") then return end
local P, M = "nordic_oil:", "nordic_machines:"
local function build(id, ingredients)
    local list = {}
    for _, i in ipairs(ingredients) do list[#list + 1] = { item = i[1], count = i[2] } end
    tnx.replace_recipe({ id = P .. id, type = "shapeless", station = "base:workbench", ingredients = list,
        result = { item = P .. id, count = 1 } })
end
build("rig_large_controller", { { P .. "rig_small_controller", 1 }, { M .. "machine_casing_t3", 1 },
    { M .. "electric_motor_large", 1 }, { M .. "drill_bit_diamond", 1 }, { M .. "antenna", 1 }, { M .. "plate_steel", 3 },
    { M .. "bearing", 1 } })
build("diesel_engine_controller", { { P .. "engine_casing", 4 }, { M .. "piston", 3 }, { M .. "gear_titanium", 1 },
    { M .. "circuit_board_t3", 1 } })
build("chemical_controller", { { P .. "refinery_casing", 1 }, { M .. "machine_frame_t3", 2 }, { M .. "electric_motor_medium", 1 },
    { M .. "heating_element", 2 }, { M .. "display_panel", 1 } })
