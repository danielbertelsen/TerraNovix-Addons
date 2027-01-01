-- Nordic Maps (punkt 853): a minimap in the HUD and a big map on a key. rules.lua: what the world allows, markers.lua: what the maps show,
-- window.lua: the big map. The land, the fog and the rails are drawn by the game (`terrain` on the map element, docs/Kart.md in TerraNovix).
local R = require("rules")
local K = require("markers")
local W = require("window")
local M, T = "nordic_maps:", "mod.nordic_maps."
local HUD_MARKS = 32
local EVERY = 1 -- seconds between new marks

tnx.register_key({ id = "map", key = "M", text = T .. "key.map" })

local function minimap(p, snapshot)
  if not R.may_minimap() or not tnx.map.layer_shown("player:" .. p.id, M .. "minimap") then return tnx.hud.remove(p.id, "minimap") end
  local radius, all = tnx.settings.get("minimap_radius", p.id), R.shows_all(p.id)
  tnx.hud.set(p.id, "minimap", { type = "map", terrain = true, fog = not all, radius = radius, width = tnx.settings.get("minimap_width", p.id),
    anchor = tnx.settings.get("minimap_corner", p.id), order = -100, curves = K.curves(p.id), markers = K.list(snapshot, p, HUD_MARKS, radius, all) })
end

local SEEN, STEP = 128, 32 -- blocks: how far around a player the land is explored (the game's own 48 is less than you see), and how often
local been = {} -- [player] = where that was done last
local function explore(p)
  local at = been[p.id]
  if at and at.frame == p.frame and math.abs(p.x - at.x) + math.abs(p.z - at.z) < STEP then return end
  been[p.id] = { x = p.x, z = p.z, frame = p.frame }
  tnx.map.reveal("player:" .. p.id, { x = p.x, z = p.z, radius = SEEN, frame = p.frame })
end

local function round()
  local s = K.snapshot()
  for _, p in ipairs(s.players) do
    explore(p)
    minimap(p, s)
  end
  W.refresh(s)
end

function W.minimap_changed() round() end

tnx.on("world_started", function() tnx.timers.every(EVERY, M .. "round") end)
tnx.on("timer", function(e)
  if e.name ~= M .. "round" then return end
  round()
end)

tnx.on("key_pressed", function(e)
  if e.key == "map" then
    if W.is_open(e.player) then W.close(e.player) else W.open(e.player) end
  end
end)

tnx.on("player_left", function(e)
  been[e.id] = nil
  W.forget(e.id)
  K.forget(e.id)
end)
