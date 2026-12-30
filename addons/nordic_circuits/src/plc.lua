-- PLS (docs/PLS.md og docs/IO-og-buss.md i spillet): CPU, strømforsyning, busskabel, busskobling, bussradio, I/O-port og I/O-modul.
-- Skjermen er en enhet på den samme bussen (screen.lua).
-- Programmet, bussen og signalene går i C++ i kjernen; editoren ligger i plc_window.lua.
-- Fra venstre mot høyre, sett forfra: strømforsyning, CPU, I/O-moduler. Bussen går gjennom alle sider på CPU, moduler og porter.
local U = require("util")
local M = U.M
local C = M .. "plc"
local CPU, PSU = M .. "plc_cpu", M .. "plc_psu"
local DC = M .. "dc" -- 24 V til CPU-en: eget nett, så den ikke kan stå rett på en kabel med nettspenning

local function block(name, def)
  def.id, def.category, def.hardness, def.sound, def.tool = M .. name, C, 1.5, "metal", "pickaxe"
  tnx.register_block(def)
end
local SIDE = M .. "plc_side"
block("plc_cpu", { rotates = true, interact = "mod", textures = { all = SIDE, front = M .. "plc_cpu_front" } })
block("plc_psu", { rotates = true, textures = { all = SIDE, front = M .. "plc_psu_front", back = M .. "plc_psu_back" } })
block("io_module", { interact = "mod", textures = { all = M .. "io_module" } })
block("io_port", { interact = "mod", textures = { all = M .. "io_port" } })
block("bus_connector", { textures = { all = M .. "bus_connector" } })
block("bus_radio", { interact = "mod", textures = { all = M .. "bus_radio" } })
block("bus_cable", { shape = "boxes", textures = { all = M .. "bus_cable" },
  connects = { sides = 6, to = { "self", "#" .. M .. "bus" }, post = { 0.375, 0.375, 0.375, 0.625, 0.625, 0.625 }, arm = { 0.40625, 0.40625, 0, 0.59375, 0.59375, 0.5 } } })

local bus = { M .. "io_module", M .. "io_port", M .. "bus_connector", M .. "bus_radio" }
for _, suffix in ipairs(U.SUFFIX) do bus[#bus + 1] = CPU .. suffix; bus[#bus + 1] = M .. "screen" .. suffix end
tnx.add_to_tag(M .. "bus", bus)

-- Uten Nordic Power finnes det ingen strøm å koble til, og da går CPU-en uten.
local powered = tnx.mods.is_loaded("nordic_power")
tnx.register_resource({ id = DC, unit = "W" })
tnx.register_grid_node({ block = PSU, role = "converter", rotates = true, rate = 120, efficiency = 0.9, ratio = 24 / 230, reversible = false,
  a = { face = "north", resource = "tnx:power" }, b = { face = "east", resource = DC } })
tnx.register_grid_node({ block = CPU, resource = DC, role = "consumer", rate = 20, accepts = { min = 20, max = 28 }, rotates = true })
tnx.register_plc({ block = CPU, period = 0.2, steps = 20000, memory = 131072, max_source = 16000, power = powered })

tnx.register_bus_node({ block = M .. "bus_cable", role = "cable" })
tnx.register_bus_node({ block = M .. "bus_connector", role = "cable" })
tnx.register_bus_node({ block = M .. "bus_radio", role = "cable" })
tnx.register_wireless_node({ block = M .. "bus_radio", role = "transceiver", channel = "plc", range = 64 }) -- kanalen stilles i plc_window.lua
tnx.register_bus_node({ block = M .. "io_port", role = "port" })
tnx.register_bus_node({ block = M .. "io_module", role = "device" })
local channels = {}
for c in U.sorted(WIRE_COLORS) do channels[#channels + 1] = M .. c end -- wires.lua
tnx.register_signal_node({ block = M .. "io_module", role = "io", bundle = channels })

-- En ny port eller modul får et ledig navn med en gang (port1, module2, screen1), så den kan brukes før spilleren har gitt den et eget.
local PREFIX = { [M .. "io_port"] = "port", [M .. "io_module"] = "module", [M .. "screen"] = "screen" }
tnx.on("block_changed", function(e)
  local prefix = PREFIX[U.split(e.new or "")]
  if not prefix or U.split(e.old or "") == U.split(e.new) or (e.frame or 0) ~= 0 then return end
  local n = (tnx.data.get(prefix) or 0) + 1
  tnx.data.set(prefix, n)
  tnx.bus.set_name(e.x, e.y, e.z, prefix .. n)
end, { blocks = { "nordic_circuits:*" } })

require("plc_window")
