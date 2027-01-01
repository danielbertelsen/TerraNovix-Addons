-- The bigger generators: a 600 rpm shaft in, 1 kV straight to a cable or 22 kV straight to an overhead line. The biggest takes 3000 rpm and
-- gives 132 kV: a line carries 20 A, and that is only 440 kW at 22 kV.
local station = require("station")
local prefix = "nordic_power:"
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
  { id = "generator_132000", volts = 132000, rpm = 3000, rate = 1e6, efficiency = .98, pattern = {
    { "GGGGGGG", "SKKKKKG", "GGGCGGG" },
    { "GGGGGGG", "GKKKKKG", "GGGGGGG" },
    { "       ", " GGGGO ", "       " },
  } },
}

local status = station.converter_status({ { "rpm", "a" }, { "volts", "b" } }, "through_kw")

return function(_, block)
  for _, d in ipairs(designs) do
    local id = prefix .. d.id
    block(id, { texture = "generator_control", visible = true })
    local shaft, terminal = prefix .. "gear_socket_fast", prefix .. "line_terminal_" .. d.volts
    tnx.register_multiblock({ id = id, controller = id, mirror = false, pattern = d.pattern,
      key = { C = id, G = { prefix .. "transformer_frame", station.CONTROL }, K = prefix .. "transformer_core", S = shaft, O = terminal },
      formed_model = { id = id, texture = prefix .. "machinery", hide = { "C", "G", "K", "S" } } })
    tnx.register_grid_node({ id = id, multiblock = id, role = "converter", rate = d.rate, efficiency = d.efficiency, ratio = d.volts / (d.rpm or 600),
      reversible = false, a = { block = shaft, resource = "tnx:shaft" }, b = { block = terminal, resource = "tnx:power" } })
    tnx.register_machine({ id = id, block = id, screen = false, buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
    station.add(id, { title = "block.nordic_power." .. d.id, plans = { { id = id } }, status = status })
  end
end
