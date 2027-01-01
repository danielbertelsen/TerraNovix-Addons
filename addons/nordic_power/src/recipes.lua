-- Everything a player can place is made at the workbench, mostly from Nordic Machines parts (naming them here orders them there).
local P, M = "nordic_power:", "nordic_machines:"
local register = tnx.register_recipe
local function r(id, ing, count, pattern)
  local d = { id = P .. id, station = "base:workbench", result = { item = P .. id, count = count or 1 } }
  if pattern then -- the letters follow the ingredients: A is the first
    d.type, d.pattern, d.key = "shaped", pattern, {}
    for n, i in ipairs(ing) do d.key[string.char(64 + n)] = i[1] end
  else -- laid anywhere in the grid
    d.type, d.ingredients = "shapeless", {}
    for _, i in ipairs(ing) do d.ingredients[#d.ingredients + 1] = { item = i[1], count = i[2] } end
  end
  register(d)
end
local planks = "#base:planks"

-- Shaft and cable
r("test_shaft", { { M .. "rod_iron", 2 }, { M .. "bearing", 1 } }, 8)
r("test_cable", { { M .. "cable_insulated", 2 } }, 8)

-- Water wheels and windmill
r("water_wheel_hub", { { planks, 4 }, { M .. "rod_iron", 2 }, { M .. "bearing", 2 } })
r("water_wheel_paddle", { { planks, 3 }, { M .. "bolts", 2 } }, 4)
r("water_wheel_spoke", { { planks, 1 }, { "base:stick", 2 } }, 4, { "B", "A", "B" })
r("windmill_base", { { planks, 3 }, { M .. "gear_iron", 2 }, { M .. "rod_iron", 2 }, { M .. "bearing", 2 } })
r("windmill_wall", { { planks, 2 }, { "base:clay", 1 } }, 4)
r("windmill_cap", { { planks, 3 } }, 4, { "A ", " A", "A " })
r("windmill_sail", { { "base:wool", 1 }, { "base:stick", 4 } }, 2)
r("windmill_hub", { { planks, 2 }, { M .. "gear_iron", 1 }, { M .. "bolts", 4 } })

r("wind_turbine", { { M .. "machine_casing_t1", 1 }, { M .. "gear_steel", 4 }, { M .. "bearing", 3 }, { M .. "circuit_board_t1", 1 } })
r("wind_tower", { { M .. "plate_steel", 2 }, { M .. "bolts", 2 } }, 8)
r("wind_blade", { { M .. "plate_iron", 1 }, { "base:wool", 1 }, { M .. "rod_steel", 1 } }, 4)

-- Gearbox, dynamo and battery
r("gearbox", { { M .. "machine_casing_t1", 1 }, { M .. "gear_steel", 2 } })
r("gear_socket_slow", { { M .. "machine_casing_t1", 1 }, { M .. "bearing", 1 }, { M .. "gear_steel", 1 } })
r("gear_socket_fast", { { M .. "machine_casing_t1", 1 }, { M .. "bearing", 1 }, { M .. "gear_iron", 1 } })
r("dynamo", { { M .. "machine_casing_t1", 1 }, { M .. "coil_copper", 2 }, { M .. "magnet", 2 }, { M .. "bearing", 1 } })
r("battery_cell", { { M .. "plate_iron", 1 }, { M .. "plate_copper", 2 }, { "base:glass", 1 } })
r("battery_bank", { { P .. "battery_cell", 1 }, { M .. "circuit_board_t1", 1 }, { M .. "cable_insulated", 2 } })

-- Hydro power and the bigger generators
r("penstock", { { M .. "pipe_segment", 2 }, { M .. "bolts", 2 } }, 4)
r("penstock_port", { { M .. "pipe_segment", 2 }, { M .. "valve", 1 }, { M .. "bolts", 4 } })
r("intake_wall", { { "base:stone", 2 }, { M .. "rod_iron", 1 } }, 4)
r("intake_grate", { { M .. "rod_iron", 4 } }, 2)
r("water_intake", { { P .. "intake_wall", 1 }, { M .. "pressure_gauge", 1 }, { M .. "valve", 1 } })
r("turbine_casing", { { M .. "plate_steel", 1 }, { M .. "bolts", 2 } }, 2)
r("turbine_shaft", { { M .. "machine_casing_t1", 1 }, { M .. "rod_steel", 2 }, { M .. "bearing", 2 } })
r("water_turbine", { { P .. "turbine_casing", 1 }, { M .. "pump_impeller", 2 }, { M .. "pressure_gauge", 2 }, { M .. "circuit_board_t1", 1 } })
-- a bigger one is built around the one below it, so every recipe fits the 3 x 3 grid
r("generator_1000", { { M .. "machine_casing_t1", 1 }, { M .. "magnet", 4 }, { M .. "circuit_board_t1", 1 }, { M .. "pressure_gauge", 1 } })
r("generator_22000", { { P .. "generator_1000", 1 }, { M .. "machine_casing_t1", 1 }, { M .. "magnet", 4 }, { M .. "circuit_board_t1", 1 } })
r("generator_132000", { { P .. "generator_22000", 1 }, { M .. "magnet", 6 }, { M .. "circuit_board_t1", 2 } })

-- Steam power
r("boiler_wall", { { "base:stone", 2 }, { M .. "plate_iron", 1 }, { M .. "bolts", 2 } }, 4)
r("boiler", { { P .. "boiler_wall", 1 }, { M .. "pressure_gauge", 1 }, { M .. "valve", 1 } })
r("fuel_port", { { P .. "boiler_wall", 1 }, { M .. "plate_iron", 1 } })
r("water_port", { { M .. "plate_iron", 1 }, { M .. "pipe_segment", 1 }, { M .. "seal", 1 } })
r("steam_port", { { M .. "plate_iron", 1 }, { M .. "pipe_segment", 1 }, { M .. "valve", 1 } })
r("steam_engine", { { M .. "machine_casing_t1", 1 }, { M .. "piston", 2 }, { M .. "gear_iron", 2 }, { M .. "pressure_gauge", 1 } })
r("steam_turbine", { { M .. "machine_casing_t1", 1 }, { M .. "pump_impeller", 4 }, { M .. "rod_steel", 2 }, { M .. "circuit_board_t1", 1 } })
r("steam_turbine_large", { { P .. "steam_turbine", 1 }, { M .. "machine_casing_t1", 1 }, { M .. "pump_impeller", 4 }, { M .. "rod_steel", 2 }, { M .. "circuit_board_t1", 1 } })
r("steam_turbine_huge", { { P .. "steam_turbine_large", 1 }, { M .. "machine_casing_t1", 1 }, { M .. "pump_impeller", 6 }, { M .. "circuit_board_t1", 1 } })

-- Electric motors
r("motor", { { M .. "machine_casing_t1", 1 }, { M .. "coil_copper", 2 }, { M .. "magnet", 2 }, { M .. "gear_steel", 1 } })
r("motor_1000", { { M .. "machine_casing_t1", 1 }, { M .. "coil_copper", 3 }, { M .. "magnet", 4 }, { M .. "circuit_board_t1", 1 } })

r("motor_22000", { { P .. "motor_1000", 1 }, { M .. "machine_casing_t1", 1 }, { M .. "coil_copper", 3 }, { M .. "magnet", 3 }, { M .. "circuit_board_t1", 1 } })

-- Transformers
r("transformer_230_1", { { M .. "machine_casing_t1", 1 }, { M .. "coil_copper", 2 } })
r("transformer_frame", { { M .. "machine_casing_t1", 1 }, { M .. "plate_iron", 1 } }, 2)
r("transformer_core", { { M .. "coil_copper", 2 }, { M .. "plate_steel", 1 } }, 2)
for i, kv in ipairs({ "1_22", "22_132", "132_420" }) do
  r("transformer_" .. kv .. "_station_control", { { M .. "machine_casing_t1", i }, { M .. "circuit_board_t1", i }, { M .. "pressure_gauge", i } })
end
for i, volts in ipairs({ 1000, 22000, 132000, 420000 }) do
  r("line_terminal_" .. volts, { { "base:clay", i }, { M .. "plate_copper", 1 }, { M .. "bolts", 2 } })
  r("bushing_" .. volts, { { "base:clay", i }, { M .. "plate_copper", 2 }, { M .. "bolts", 2 } })
end

-- Pylons (one foot is the whole mast) and overhead lines
r("mast_foot_22_wide", { { "#base:logs", 4 }, { M .. "plate_iron", 2 }, { "base:clay", 2 }, { M .. "bolts", 1 } })
r("mast_foot_132_wide", { { M .. "rod_steel", 6 }, { "base:clay", 3 } })
r("mast_foot_420_wide", { { P .. "mast_foot_132_wide", 2 }, { "base:clay", 3 }, { M .. "bolts", 4 } })
r("air_line_22", { { M .. "wire_copper", 8 }, { M .. "rod_steel", 1 } })
r("air_line_132", { { P .. "air_line_22", 2 } })
r("air_line_420", { { P .. "air_line_22", 3 } })
r("pylon_section", { { M .. "rod_iron", 4 }, { M .. "bolts", 1 } }, 2, { "A A", " B ", "A A" })

-- With Nordic Ores the metals for tier 3 to 5 parts can be had, so the biggest machines need them. Without it the recipes above stand.
if tnx.mods.is_loaded("nordic_ores") then
  register = tnx.replace_recipe
  r("battery_cell", { { M .. "battery_cell", 2 }, { M .. "plate_copper", 1 } })
  r("motor_1000", { { M .. "machine_casing_t1", 1 }, { M .. "electric_motor_medium", 2 }, { M .. "circuit_board_t1", 1 } })
  r("motor_22000", { { M .. "machine_casing_t3", 1 }, { M .. "electric_motor_large", 2 }, { M .. "circuit_board_t3", 1 } })
  r("wind_turbine", { { M .. "machine_casing_t3", 1 }, { M .. "gear_steel", 4 }, { M .. "bearing", 3 }, { M .. "circuit_board_t3", 1 } })
  r("generator_22000", { { P .. "generator_1000", 1 }, { M .. "machine_casing_t3", 1 }, { M .. "magnet", 4 }, { M .. "circuit_board_t3", 1 } })
  r("steam_turbine_large", { { P .. "steam_turbine", 1 }, { M .. "machine_casing_t3", 1 }, { M .. "pump_impeller", 4 }, { M .. "rod_steel", 2 }, { M .. "circuit_board_t3", 1 } })
  r("steam_turbine_huge", { { P .. "steam_turbine_large", 1 }, { M .. "machine_casing_t4", 1 }, { M .. "pump_impeller", 6 }, { M .. "circuit_board_t4", 1 } })
  r("generator_132000", { { P .. "generator_22000", 1 }, { M .. "machine_casing_t4", 1 }, { M .. "magnet", 6 }, { M .. "circuit_board_t4", 1 } })
  r("transformer_22_132_station_control", { { M .. "machine_casing_t4", 1 }, { M .. "circuit_board_t4", 1 },
    { M .. "coil_block_gold", 1 }, { M .. "pressure_gauge", 2 } })
  r("transformer_132_420_station_control", { { M .. "machine_casing_t5", 1 }, { M .. "circuit_board_t5", 1 },
    { M .. "coil_block_aurora", 1 }, { M .. "display_panel", 1 }, { M .. "pressure_gauge", 3 } })
end
