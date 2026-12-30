-- Lamper i 16 farger: mottakere som bytter mellom av- og på-blokk når nivået inn går over eller under 0.
-- På-blokka lyser (light) og gløder (emissive). Etter et bytte sjekkes nivået én gang til, siden den nye blokka starter på 0.
local U = require("util")
local M = U.M

local COLORS = {
  white = "#f2f2f2", light_gray = "#b4b4b4", gray = "#6e6e6e", black = "#3a3a3a", brown = "#8a5a32", red = "#e03a2e",
  orange = "#f08a24", yellow = "#f5d63a", lime = "#8fdc3c", green = "#3f9b3a", cyan = "#2fb6b6", light_blue = "#6cc4f0",
  blue = "#3a5ae0", purple = "#8a42c8", magenta = "#d24ac4", pink = "#f29ac0",
}
local function dim(hex)
  local r, g, b = tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
  return string.format("#%02x%02x%02x", r // 3, g // 3, b // 3)
end

local OFF, ON = {}, {}
for c, hex in U.sorted(COLORS) do
  local off, on = M .. "lamp_" .. c, M .. "lamp_" .. c .. "_on"
  tnx.register_block({ id = off, hardness = 0.5, sound = "glass", category = M .. "lamps", tint = dim(hex), textures = { all = M .. "lamp" } })
  tnx.register_block({ id = on, hardness = 0.5, sound = "glass", category = M .. "lamps", tint = hex, light = 15, emissive = 3,
    placeable = false, drops = { { item = off } }, textures = { all = M .. "lamp" } })
  tnx.register_signal_node({ block = off, role = "receiver", channel = "*", max = 15 })
  tnx.register_signal_node({ block = on, role = "receiver", channel = "*", max = 15 })
  OFF[off], ON[on] = on, off
end
LAMP_COLORS = COLORS -- recipes.lua

local function check(x, y, z)
  local id = U.block(x, y, z)
  local i = tnx.signal.info(x, y, z)
  local lit = i and (i.input or 0) > 0
  if OFF[id] and lit then tnx.world.set_block(x, y, z, OFF[id])
  elseif ON[id] and not lit then tnx.world.set_block(x, y, z, ON[id]) end
end

tnx.on("signal_changed", function(e)
  local id = U.block(e.x, e.y, e.z)
  if e.to > 0 and OFF[id] then tnx.world.set_block(e.x, e.y, e.z, OFF[id])
  elseif e.to == 0 and ON[id] then tnx.world.set_block(e.x, e.y, e.z, ON[id]) end
end)

tnx.on("block_changed", function(e)
  if OFF[e.new or ""] or ON[e.new or ""] then tnx.timers.after(0.5, "nc_lamp", { x = e.x, y = e.y, z = e.z }) end
end, { blocks = { "nordic_circuits:*" } })

tnx.on("timer", function(e)
  if e.name == "nc_lamp" then check(e.data.x, e.data.y, e.data.z) end
end)
