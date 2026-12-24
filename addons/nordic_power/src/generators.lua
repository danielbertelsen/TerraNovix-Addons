-- The bigger generators: a 600 rpm shaft in, 1 kV straight to a cable or 22 kV straight to an overhead line.
local station = require("station")
local prefix = "nordic_power:"
local text = "nordic_power.drive."
local designs = {
  { id = "generator_1000", volts = 1000, rate = 20000, efficiency = .94, pattern = {
    { "SKO", "GCG" },
    { "GKG", "GKG" },
  } },
  { id = "generator_22000", volts = 22000, rate = 250000, efficiency = .97, pattern = {
    { "GGGGG", "SKKKG", "GGCGG" },
    { "GGGGG", "GKKKG", "GGGGG" },
    { "     ", " GGO ", "     " },
  } },
}

local function status(pos)
  local c = tnx.grid.converter(pos) or {}
  local function label(name, args) return { type = "label", text = text .. name, args = args } end
  local a, b = c.a or {}, c.b or {}
  return { label("rpm", { value = string.format("%.0f", math.abs(a.voltage or 0)) }),
    label("volts", { value = string.format("%.0f", b.voltage or 0) }),
    label("through_kw", { input = string.format("%.1f", (c.input or 0) / 1000), output = string.format("%.1f", (c.output or 0) / 1000) }) }
end

return function(_, block)
  for _, d in ipairs(designs) do
    local id = prefix .. d.id
    block(id, { texture = "generator_control", visible = true })
    local shaft, terminal = prefix .. "gear_socket_fast", prefix .. "line_terminal_" .. d.volts
    tnx.register_multiblock({ id = id, controller = id, mirror = false, pattern = d.pattern,
      key = { C = id, G = prefix .. "transformer_frame", K = prefix .. "transformer_core", S = shaft, O = terminal },
      formed_model = { id = id, texture = prefix .. "machinery", hide = { "C", "G", "K", "S" } } })
    tnx.register_grid_node({ id = id, multiblock = id, role = "converter", rate = d.rate, efficiency = d.efficiency, ratio = d.volts / 600,
      reversible = false, a = { block = shaft, resource = "tnx:shaft" }, b = { block = terminal, resource = "tnx:power" } })
    tnx.register_machine({ id = id, block = id, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
    station.add(id, { title = "block.nordic_power." .. d.id, plans = { { id = id } }, status = status })
  end
end
