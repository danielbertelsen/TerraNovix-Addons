-- What the turning shaft drives: the gearbox (60 to 600 rpm), the dynamo (shaft to 230 V) and the battery bank.
local station = require("station")
local prefix = "nordic_power:"
local text = "nordic_power.drive."
local GEARBOX, DYNAMO, BATTERY = prefix .. "gearbox", prefix .. "dynamo", prefix .. "battery_bank"
local SLOW, FAST = prefix .. "gear_socket_slow", prefix .. "gear_socket_fast"
local CAPACITY = 18e6  -- J (5 kWh)

local function number(v) return string.format("%.0f", math.abs(v or 0)) end

local function converter_status(rows)
  return function(pos)
    local c = tnx.grid.converter(pos) or {}
    local widgets = {}
    for _, row in ipairs(rows) do
      local side = c[row[2]] or {}
      widgets[#widgets + 1] = { type = "label", text = text .. row[1], args = { value = number(side.voltage) } }
    end
    widgets[#widgets + 1] = { type = "label", text = text .. "through", args = { input = number(c.input), output = number(c.output) } }
    return widgets
  end
end

return function(blocks, block)
  -- Shaft in on one side, cable out on the opposite one. The index is a direction in shaft.lua and cable.lua.
  block(DYNAMO, { model = "dynamo", visible = true, rotates = true, interact = "mod" })
  tnx.register_grid_node({ block = DYNAMO, role = "converter", rotates = true, rate = 3000, efficiency = .92, ratio = 230 / 60, reversible = false,
    a = { face = "west", resource = "tnx:shaft" }, b = { face = "east", resource = "tnx:power" } })
  for _, turn in ipairs({ { "", 2, 1 }, { "_rw", 6, 5 }, { "_rn", 1, 2 }, { "_re", 5, 6 } }) do
    blocks[DYNAMO .. turn[1]] = { shaft_ports = { [turn[2]] = true }, cable_ports = { [turn[3]] = true } }
    station.add(DYNAMO .. turn[1], { title = "block.nordic_power.dynamo", plans = {},
      status = converter_status({ { "rpm", "a" }, { "volts", "b" } }) })
  end

  for _, id in ipairs({ SLOW, FAST }) do
    block(id, { model = id:sub(#prefix + 1), visible = true })
    blocks[id] = { mechanical = true }
    tnx.register_grid_node({ block = id, resource = "tnx:shaft", role = "conductor", rate = 1e9 })
  end
  block(GEARBOX, { texture = "gearbox_control", visible = true })
  tnx.register_multiblock({ id = GEARBOX, controller = GEARBOX, mirror = true,
    pattern = { { "GGG", "LKH", "GCG" }, { "GGG", "GGG", "GGG" } },
    key = { C = GEARBOX, G = "nordic_machines:machine_casing_t1", K = "nordic_machines:gearbox_casing", L = SLOW, H = FAST },
    formed_model = { id = prefix .. "gearbox", texture = prefix .. "machinery" } })
  tnx.register_grid_node({ id = GEARBOX, multiblock = GEARBOX, role = "converter", resource = "tnx:shaft", rate = 250000, efficiency = .97, ratio = 10,
    a = { block = SLOW }, b = { block = FAST } })
  station.add(GEARBOX, { title = "block.nordic_power.gearbox", plans = { { id = GEARBOX } },
    status = converter_status({ { "slow", "a" }, { "fast", "b" } }) })

  block(prefix .. "battery_cell", { texture = "battery_cell", visible = true })
  block(BATTERY, { texture = "battery_bank", visible = true })
  blocks[BATTERY] = { electric = true }
  tnx.register_grid_node({ block = BATTERY, resource = "tnx:power", role = "storage", voltage = 230, rate = 3000, capacity = CAPACITY })
  tnx.register_multiblock({ id = BATTERY, controller = BATTERY, mirror = false, key = { B = prefix .. "battery_cell", C = BATTERY },
    pattern = { { "BBB", "BCB" }, { "BBB", "BBB" } },
    formed_model = { id = prefix .. "battery_bank", texture = prefix .. "machinery" } })
  station.add(BATTERY, { title = "block.nordic_power.battery_bank", plans = { { id = BATTERY } }, status = function(pos)
    local info = tnx.grid.info(pos) or {}
    local stored = info.level or 0
    local flow = info.flow or 0
    return {
      { type = "label", text = text .. "stored", args = { kwh = string.format("%.2f", stored / 3.6e6), percent = number(stored / CAPACITY * 100) } },
      { type = "label", text = text .. (flow > .5 and "charging" or flow < -.5 and "draining" or "resting"), args = { watts = number(flow) } },
    }
  end })
  for _, id in ipairs({ GEARBOX, BATTERY }) do
    -- Only for the click: our own window, and no block placed against it.
    tnx.register_machine({ id = id, block = id, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  end

  local function enable(e, on) tnx.grid.set({ x = e.x, y = e.y, z = e.z, frame = e.frame }, { enabled = on }) end
  tnx.on("block_changed", function(e) if e.new == BATTERY and e.old ~= BATTERY then enable(e, false) end end)
  tnx.on("multiblock_formed", function(e) if e.multiblock == BATTERY then enable(e, true) end end)
  tnx.on("multiblock_broken", function(e) if e.multiblock == BATTERY and e.reason == "changed" then enable(e, false) end end)
end
