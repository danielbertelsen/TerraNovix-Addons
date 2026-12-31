-- Stasjonsskilt ved sporet: her stopper tog uten fører, med fronten ved skiltet. Høyreklikk gir stasjonen et navn.
local rails = require("trains/track")
local B = require("trains/blocks")
local C = require("trains/cars")
local M = "nordic_rails:"
local NEAR = 6 -- så langt fra sporet skiltet kan stå
local T = { all = {} } -- nøkkel -> { x, y, z, name }
local open = {}        -- spiller -> nøkkelen til skiltet i vinduet

local function key(e) return string.format("st:%d:%d:%d", e.x, e.y, e.z) end

-- Der på sporet toget skal stoppe: { id, distance }, eller nil.
function T.track(k)
  local s = T.all[k]
  return s and rails.near(s.x + 0.5, s.y, s.z + 0.5, NEAR)[1]
end

-- Nøklene, sortert etter navn.
function T.sorted()
  local out = {}
  for k in pairs(T.all) do out[#out + 1] = k end
  table.sort(out, function(a, b) return T.all[a].name .. a < T.all[b].name .. b end)
  return out
end

local function window(player, k)
  open[player] = k
  tnx.ui.open(player, "station", { title = "nordic_rails.station.title", widgets = {
    { type = "text", id = "name", text = "nordic_rails.station.name", value = T.all[k].name, max_length = 32 },
    { type = "button", id = "ok", text = "nordic_rails.station.ok", close = true },
  } })
end

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 or (e.new == B.STATION) == (e.old == B.STATION) then return end
  local k = key(e)
  if e.new ~= B.STATION then
    T.all[k] = nil
    tnx.data.remove(k)
    return
  end
  local n = 1
  for _ in pairs(T.all) do n = n + 1 end
  T.all[k] = { x = e.x, y = e.y, z = e.z, name = "Station " .. n }
  tnx.data.set(k, T.all[k])
  if e.player == 0 then return end
  if not T.track(k) then C.say(e.player, "signal.none") end
  window(e.player, k)
end, { blocks = { "nordic_rails:*" } })

tnx.on("block_used", function(e)
  local k = e.block == B.STATION and (e.frame or 0) == 0 and key(e)
  if k and T.all[k] then window(e.player, k) end
end)

tnx.on("ui_action", function(e)
  local s = e.window == "station" and T.all[open[e.player]]
  local name = s and tostring(e.values.name or ""):match("^%s*(.-)%s*$")
  if not s or name == "" then return end
  s.name = name
  tnx.data.set(open[e.player], s)
end)

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    if k:sub(1, 3) == "st:" then T.all[k] = tnx.data.get(k) end
  end
end)

return T
