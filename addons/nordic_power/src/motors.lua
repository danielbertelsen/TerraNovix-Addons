-- Electric motors: a cable in, a 60 rpm shaft out, for mechanical machines such as the crusher and washer in Nordic Ores.
-- The speed follows the voltage (60 rpm at the rated one, 600 for the 22 kV motor), so a motor fed less than its rating turns slower. More than 20 %
-- over the rating stops it: its ratio is turned down to next to nothing (switching it off would hide the voltage from us).
local station = require("station")
local prefix = "nordic_power:"
local MOTOR, BIG, HUGE = prefix .. "motor", prefix .. "motor_1000", prefix .. "motor_22000"
local rows = station.converter_status({ { "volts", "a" }, { "rpm", "b" } })
local STOPPED = 1e-5
local RATED = { [MOTOR] = 230, [BIG] = 1000, [HUGE] = 22000 }
-- 250 kW is more than a shaft carries at 60 rpm (4000 N·m), so the 22 kV motor turns fast, like the big generator.
local SPEED = { [MOTOR] = 60, [BIG] = 60, [HUGE] = 600 }

local function too_high(c) return ((c.a or {}).voltage or 0) > RATED[c.id] * 1.2 end

local function status(pos)
  local widgets = rows(pos)
  local c = tnx.grid.converter(pos)
  if c and RATED[c.id] and too_high(c) then
    widgets[#widgets + 1] = { type = "label", text = "nordic_power.drive.too_high", args = { max = math.floor(RATED[c.id] * 1.2) } }
  end
  return widgets
end

local function guard()
  for id, volts in pairs(RATED) do
    for _, c in ipairs(tnx.grid.converters(id)) do
      local stop = too_high(c)
      if stop ~= (c.ratio < 2 * STOPPED) then
        tnx.grid.set({ x = c.x, y = c.y, z = c.z, frame = c.frame }, { ratio = stop and STOPPED or SPEED[id] / volts })
      end
    end
  end
end

return function(blocks, block)
  -- One block, laid out as the dynamo: shaft on one side, cable on the opposite one.
  block(MOTOR, { model = "motor", visible = true, rotates = true, interact = "mod" })
  tnx.register_grid_node({ block = MOTOR, role = "converter", rotates = true, rate = 3000, efficiency = .92, ratio = 60 / 230, reversible = false,
    ranges = { ratio = { min = STOPPED, max = 1 } },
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
    key = { C = BIG, G = { prefix .. "transformer_frame", station.CONTROL }, K = prefix .. "transformer_core", S = shaft, O = terminal },
    formed_model = { id = BIG, texture = prefix .. "machinery", hide = { "C", "G", "K", "S" } } })
  tnx.register_grid_node({ id = BIG, multiblock = BIG, role = "converter", rate = 20000, efficiency = .94, ratio = 60 / 1000,
    reversible = false, ranges = { ratio = { min = STOPPED, max = 1 } }, a = { block = terminal, resource = "tnx:power" }, b = { block = shaft, resource = "tnx:shaft" } })
  tnx.register_machine({ id = BIG, block = BIG, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  station.add(BIG, { title = "block.nordic_power.motor_1000", plans = { { id = BIG } }, status = status })

  -- The 22 kV motor: laid out as the 22 kV generator, the other way round.
  block(HUGE, { texture = "motor_control", visible = true })
  local fast, line = prefix .. "gear_socket_fast", prefix .. "line_terminal_22000"
  tnx.register_multiblock({ id = HUGE, controller = HUGE, mirror = false,
    pattern = { { "GGGGG", "SKKKG", "GGCGG" }, { "GGGGG", "GKKKG", "GGGGG" }, { "     ", " GGO ", "     " } },
    key = { C = HUGE, G = { prefix .. "transformer_frame", station.CONTROL }, K = prefix .. "transformer_core", S = fast, O = line },
    formed_model = { id = HUGE, texture = prefix .. "machinery", hide = { "C", "G", "K", "S" } } })
  tnx.register_grid_node({ id = HUGE, multiblock = HUGE, role = "converter", rate = 250000, efficiency = .96, ratio = 600 / 22000,
    reversible = false, ranges = { ratio = { min = STOPPED, max = 1 } }, a = { block = line, resource = "tnx:power" }, b = { block = fast, resource = "tnx:shaft" } })
  tnx.register_machine({ id = HUGE, block = HUGE, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  station.add(HUGE, { title = "block.nordic_power.motor_22000", plans = { { id = HUGE } }, status = status })

  tnx.on("world_started", function() tnx.timers.every(.5, "motor_guard") end)
  tnx.on("timer", function(e) if e.name == "motor_guard" then guard() end end)
end
