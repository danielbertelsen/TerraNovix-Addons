-- Electric motors: a cable in, a 60 rpm shaft out, for mechanical machines such as the crusher and washer in Nordic Ores.
-- The speed follows the voltage (60 rpm at the rated one), so a motor fed less than its rating turns slower.
local station = require("station")
local prefix = "nordic_power:"
local MOTOR, BIG = prefix .. "motor", prefix .. "motor_1000"
local status = station.converter_status({ { "volts", "a" }, { "rpm", "b" } })

return function(blocks, block)
  -- One block, laid out as the dynamo: shaft on one side, cable on the opposite one.
  block(MOTOR, { model = "motor", visible = true, rotates = true, interact = "mod" })
  tnx.register_grid_node({ block = MOTOR, role = "converter", rotates = true, rate = 3000, efficiency = .92, ratio = 60 / 230, reversible = false,
    a = { face = "east", resource = "tnx:power" }, b = { face = "west", resource = "tnx:shaft" } })
  for _, turn in ipairs({ { "", 2, 1 }, { "_rw", 6, 5 }, { "_rn", 1, 2 }, { "_re", 5, 6 } }) do
    blocks[MOTOR .. turn[1]] = { shaft_ports = { [turn[2]] = true }, cable_ports = { [turn[3]] = true } }
    station.add(MOTOR .. turn[1], { title = "block.nordic_power.motor", plans = {}, status = status })
  end

  -- The 1 kV motor is built like the 1 kV generator, with a slow shaft socket.
  block(BIG, { texture = "motor_control", visible = true })
  local shaft, terminal = prefix .. "gear_socket_slow", prefix .. "line_terminal_1000"
  tnx.register_multiblock({ id = BIG, controller = BIG, mirror = false,
    pattern = { { "SKO", "GCG" }, { "GKG", "GKG" } },
    key = { C = BIG, G = prefix .. "transformer_frame", K = prefix .. "transformer_core", S = shaft, O = terminal },
    formed_model = { id = BIG, texture = prefix .. "machinery", hide = { "C", "G", "K", "S" } } })
  tnx.register_grid_node({ id = BIG, multiblock = BIG, role = "converter", rate = 20000, efficiency = .94, ratio = 60 / 1000,
    reversible = false, a = { block = terminal, resource = "tnx:power" }, b = { block = shaft, resource = "tnx:shaft" } })
  tnx.register_machine({ id = BIG, block = BIG, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  station.add(BIG, { title = "block.nordic_power.motor_1000", plans = { { id = BIG } }, status = status })
end
