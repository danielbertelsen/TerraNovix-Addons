-- Nordic Maps: the big map (window "map") and the list beside it (window "side"): layers, waypoints and what can be done with a place.
-- The game draws, drags and zooms the map itself; here is only what the player presses.
local R = require("rules")
local K = require("markers")
local M, T = "nordic_maps:", "mod.nordic_maps."
local W = {}
local COLORS = { "#e0913a", "#e0493a", "#f0d048", "#5fc85a", "#4aa8ff", "#b070f0", "#f5f5f5" }
local COLOR_NAMES = { "orange", "red", "yellow", "green", "blue", "purple", "white" }
local MOST = 256

-- [player] = { center, radius, all, spot = { x, y, z }, marker = id }: only while the player is here
local state = {}

local function find(player)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player then return p end
  end
end

local function of(player)
  state[player] = state[player] or { radius = 256 }
  return state[player]
end

function W.is_open(player) return state[player] and state[player].open end
function W.forget(player) state[player] = nil end

-- The player's own waypoint `id` (not one that another addon made).
local function waypoint(player, id)
  local m = id and tnx.map.get(tonumber(id) or 0)
  return m and m.mod == "nordic_maps" and m.owner == "player:" .. player and m or nil
end

local function draw_map(player, snapshot)
  local p, s = find(player), of(player)
  if not p then return end
    tnx.ui.open(player, "map", { title = T .. "title", width = 940, widgets = {
    { type = "map", id = "map", terrain = true, press = true, fog = not s.all, frame = p.frame, center = s.center, radius = s.radius,
      width = 900, size = 640, curves = K.curves(player), markers = K.list(snapshot or K.snapshot(), p, MOST, nil, s.all) },
  } })
end

local function draw_side(player)
  local s, ref = of(player), "player:" .. player
  local w = {}
  local function add(e) w[#w + 1] = e end
  add({ type = "label", text = T .. "show", size = 18 })
  local n = 0
  local function toggle(id, text, value)
    add({ type = "toggle", id = id, text = text, value = value, notify = true, inline = n % 2 == 1 })
    n = n + 1
  end
  for _, l in ipairs(R.layers) do
    if R.allowed(l) then toggle("layer_" .. l.id, T .. "layer." .. l.id, tnx.map.layer_shown(ref, M .. l.id)) end
  end
  for i, l in ipairs(tnx.map.layers()) do -- the layers of other addons
    if l.mod ~= "nordic_maps" and n < 16 then toggle("other_" .. i, l.label_key ~= "" and l.label_key or l.label, tnx.map.layer_shown(ref, l.id)) end
  end
  if R.may_minimap() then toggle("minimap", T .. "minimap", tnx.map.layer_shown(ref, M .. "minimap")) end
  if R.may_show_all() then toggle("all", T .. "all", s.all == true) end

  local p = find(player)
  local rows = {}
  for _, m in ipairs(tnx.map.markers({ owner = ref, mod = "nordic_maps", limit = 256 })) do
    local far = p and (m.pos.frame or 0) == p.frame and math.floor(((m.pos.x - p.x) ^ 2 + (m.pos.z - p.z) ^ 2) ^ 0.5)
    rows[#rows + 1] = { id = tostring(m.id), text = m.label, color = m.color, note = far and far .. " m" or "" }
  end
  add({ type = "label", text = T .. "waypoints", size = 18 })
  add({ type = "list", id = "waypoints", rows = rows, height = 150, press = true, value = s.marker or "" })
  add({ type = "button", id = "mark_me", text = T .. "mark_me" })
  add({ type = "button", id = "find_me", text = T .. "find_me", inline = true })

  local m = waypoint(player, s.marker)
  local at = m and m.pos or s.spot
  if m then
    local options = {}
    for i, c in ipairs(COLORS) do options[i] = { id = c, text = T .. "color." .. COLOR_NAMES[i] } end
    add({ type = "text", id = "name", text = T .. "name", value = m.label, max_length = 32, notify = true })
    add({ type = "choice", id = "color", text = T .. "color", options = options, value = m.color, notify = true })
    add({ type = "button", id = "remove", text = T .. "remove" })
  elseif at then
    add({ type = "label", text = T .. "spot", args = { x = at.x, z = at.z } })
    add({ type = "button", id = "mark", text = T .. "mark" })
  else
    add({ type = "label", text = T .. "help", color = "#b8b8b8" })
  end
  if at and R.may_teleport() and (not m or p and (m.pos.frame or 0) == p.frame) then add({ type = "button", id = "teleport", text = T .. "teleport", inline = true }) end
  tnx.ui.open(player, "side", { title = T .. "layers", side = "right", width = 340, widgets = w })
end

function W.open(player)
  local p, s = find(player), of(player)
  if not p then return end
  s.center, s.open, s.spot, s.marker = { x = math.floor(p.x), z = math.floor(p.z) }, true, nil, nil
  draw_map(player)
  draw_side(player)
end

function W.close(player)
  if not W.is_open(player) then return end
  state[player].open = false
  tnx.ui.close(player, "map")
  tnx.ui.close(player, "side")
end

-- New marks on the open maps, once per round. When cheats go on or off the windows are made again, so nobody keeps what is no longer allowed.
local may
function W.refresh(snapshot)
  local now = tostring(R.may_show_all()) .. tostring(R.may_teleport())
  local changed = may and may ~= now
  may = now
  for _, p in ipairs(snapshot.players) do
    local s = state[p.id]
    if changed and s then s.all = s.all and R.may_show_all() end
    if s and s.open and changed then
      draw_map(p.id, snapshot)
      draw_side(p.id)
    elseif s and s.open then
      tnx.ui.live(p.id, "map", "map", { markers = K.list(snapshot, p, MOST, nil, s.all) })
    end
  end
end

local function mark(player, at)
  local p, s = find(player), of(player)
  local count = #tnx.map.markers({ owner = "player:" .. player, mod = "nordic_maps", limit = 256 })
  if not p then return end
  if count >= 128 then return tnx.players.message(player, T .. "full") end
  s.marker = tostring(K.add(player, at.x, at.y or math.floor(p.y), at.z, p.frame, "#" .. (count + 1), COLORS[count % #COLORS + 1]))
  s.spot = nil
  draw_map(player)
  draw_side(player)
end

local function mark_me(player)
  local p = find(player)
  if p then mark(player, { x = math.floor(p.x), y = math.floor(p.y), z = math.floor(p.z) }) end
end

local function teleport(player)
  local p, s = find(player), of(player)
  local m = waypoint(player, s.marker)
  local at = m and m.pos or s.spot
  if not p or p.dead or not at or not R.may_teleport() then return end
  if not at.y then return tnx.players.message(player, T .. "unknown") end
  tnx.players.teleport(player, { x = at.x + 0.5, y = math.max(1, math.min(at.y, 4096)) + 0.1, z = at.z + 0.5, frame = p.frame })
  W.close(player)
end

local function center_on(player, x, z)
  of(player).center = { x = x, z = z }
  draw_map(player)
end

tnx.on("ui_action", function(e)
  local player = e.player
  if e.window ~= "map" and e.window ~= "side" or not W.is_open(player) then return end
  local s = of(player)
  if e.button == "map" then
    s.marker = waypoint(player, e.marker) and e.marker or nil
    s.spot = { x = e.x, y = e.y, z = e.z }
    if e.right and not s.marker then return mark(player, s.spot) end
    draw_side(player)
  elseif e.button == "waypoints" then
    local m = waypoint(player, e.row)
    if not m then return end
    s.marker = e.row
    local p = find(player)
    if p and (m.pos.frame or 0) == p.frame then center_on(player, m.pos.x, m.pos.z) end
    draw_side(player)
  elseif e.button == "mark" and s.spot then
    mark(player, s.spot)
  elseif e.button == "mark_me" then
    mark_me(player)
  elseif e.button == "find_me" then
    local p = find(player)
    if p then center_on(player, math.floor(p.x), math.floor(p.z)) end
  elseif e.button == "remove" and waypoint(player, s.marker) then
    tnx.map.remove_marker(tonumber(s.marker))
    s.marker = nil
    draw_map(player)
    draw_side(player)
  elseif e.button == "teleport" then
    teleport(player)
  end
end)

tnx.on("ui_changed", function(e)
  local player = e.player
  if e.window ~= "side" or not W.is_open(player) then return end
  local s, id, value = of(player), e.field, e.value
  if id == "all" then
    s.all = value == true and R.may_show_all()
    draw_map(player)
  elseif id == "minimap" then
    tnx.map.set_layer("player:" .. player, M .. "minimap", value == true)
    W.minimap_changed(player)
  elseif id == "name" or id == "color" then
    if not waypoint(player, s.marker) then return end
    if id == "color" then
      tnx.map.update_marker(tonumber(s.marker), { color = value })
    elseif value ~= "" then
      tnx.map.update_marker(tonumber(s.marker), { label = value })
    end
    draw_map(player)
    draw_side(player)
  else
    local layer = id:match("^layer_(.+)$")
    local other = id:match("^other_(%d+)$")
    local full = layer and M .. layer or other and tnx.map.layers()[tonumber(other)].id
    if not full then return end
    tnx.map.set_layer("player:" .. player, full, value == true)
    draw_map(player)
    W.minimap_changed(player)
  end
end)

-- One of the two windows closed (Esc, the cross): the other goes with it.
tnx.on("ui_closed", function(e)
  if e.window == "map" or e.window == "side" then W.close(e.player) end
end)

return W
