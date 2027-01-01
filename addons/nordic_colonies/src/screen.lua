-- The window of the town hall: the colony, who lives there, and the buildings (ordered from here when the builder comes).
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local buildings = require("buildings")
local preview = require("preview")
local S = {}
local open = {} -- player -> colony id
-- player -> { colony, x, y, z, kind, at (where the door will be), rot, ahead (the way the player looked), top }: the building site
-- they are at. Kept when the window is closed, so that they can walk around the preview and come back to it.
local site = {}

function S.open(player, c, citizens)
  open[player] = c.id
  local now = tnx.calendar.get()
  local asleep = citizens.asleep(now.hour + (now.minute or 0) / 60)
  local people, built, missing, lacking = {}, {}, {}, false
  for i, who in ipairs(c.people) do
    local worst = needs.worst(who)
    people[i] = { id = tostring(who.n), text = M .. (who.job and "person_" .. who.job or "row_citizen"), args = { name = who.name },
      note = M .. (worst and "row_" .. worst or asleep and "row_asleep" or "row_awake"), enabled = false }
  end
  local happy = citizens.happiness(c)
  local mine = c.owner == player
  for i, b in ipairs(c.buildings) do
    local k = buildings.kind(b.kind)
    local more = k and not b.job and (b.level < #k.levels or b.lacks)
    built[i] = { id = tostring(i), text = k and k.name_key or b.kind, count = b.level, enabled = mine and more or false,
      note = M .. (b.job and (b.missing and "row_missing" or "row_building") or b.lacks and "row_lacking" or more and "row_upgrade" or "row_done") }
    lacking = lacking or (b.lacks ~= nil and not b.missing)
    for item, n in pairs(b.missing or b.lacks or {}) do missing[#missing + 1] = { id = i .. item, item = item, count = n, enabled = false } end
  end
  local widgets = {
    { type = "tabs", id = "page", tabs = { { id = "colony", text = M .. "tab_colony" }, { id = "people", text = M .. "tab_people" }, { id = "buildings", text = M .. "tab_buildings" } } },
    { type = "label", tab = "colony", text = M .. "summary", args = { people = #c.people, beds = #c.beds, max = tnx.settings.get("max_citizens") or 50 } },
    { type = "label", tab = "colony", text = M .. "happiness", args = { value = happy } },
    { type = "label", tab = "colony", text = M .. (happy < 50 and "hint_unhappy" or #c.beds > #c.people and "hint_wait" or "hint_beds") },
    { type = "label", tab = "colony", text = M .. (needs.climate() and "climate_on" or "climate_off") },
    { type = "text", id = "name", tab = "colony", value = c.name, max_length = 40 },
    { type = "button", id = "rename", tab = "colony", text = M .. "rename", enabled = mine },
    { type = "list", id = "people", tab = "people", rows = people, height = 320, search = true },
    { type = "label", tab = "buildings", text = M .. "hint_site" },
    { type = "list", id = "buildings", tab = "buildings", rows = built, height = #missing > 0 and 160 or 280, press = true },
  }
  if #missing > 0 then
    widgets[#widgets + 1] = { type = "label", tab = "buildings", text = M .. (lacking and "lacking" or "missing") }
    widgets[#widgets + 1] = { type = "list", id = "missing", tab = "buildings", rows = missing, height = 120 }
  end
  tnx.ui.open(player, "townhall", { title = M .. "title", args = { name = c.name }, width = 560, widgets = widgets })
end

-- The window beside the preview: move it, turn it and order it.
local function place(player, c, s)
  local b = buildings.new(s.kind, s.at[1], s.at[2], s.at[3], s.rot)
  local k = buildings.kind(s.kind)
  local no = buildings.refused(c, b, s.at[1], s.at[2], s.at[3])
  preview.show(player, b, s.top and #k.levels or 1, s)
  local function button(id, inline) return { type = "button", id = id, text = M .. "place_" .. id, inline = inline } end
  tnx.ui.open(player, "site", { title = k.name_key, side = "right", width = 340, widgets = {
    { type = "label", text = M .. "place_hint" },
    button("turn"), button("up", true), button("down", true),
    button("ahead"), button("back", true), button("left", true), button("right", true),
    { type = "toggle", id = "top", text = M .. "place_top", value = s.top or false, notify = true },
    { type = "label", text = M .. (no or "place_ok"), color = no and "#ec957d" or "#8fd18f" },
    { type = "button", id = "build", text = M .. "place_build", enabled = not no },
    button("other", true), button("cancel", true),
  } })
end

-- The window of a building site: what shall stand here?
function S.site(player, c, x, y, z)
  local s = site[player]
  if s and s.kind and s.x == x and s.y == y and s.z == z then return place(player, c, s) end
  site[player] = { colony = c.id, x = x, y = y, z = z }
  local rows = {}
  for i, k in ipairs(buildings.kinds()) do rows[i] = { id = k.id, text = k.name_key } end
  tnx.ui.open(player, "site", { title = M .. "site_title", width = 420, widgets = {
    { type = "label", text = M .. "site_hint" },
    { type = "list", id = "kind", rows = rows, height = 280, press = true },
  } })
end

local MOVES = { ahead = { 0, 0, -1 }, back = { 0, 0, 1 }, left = { -1, 0, 0 }, right = { 1, 0, 0 }, up = { 0, 1, 0 }, down = { 0, -1, 0 } }

-- A button in the window of a building site.
local function pressed(c, s, e)
  local move = MOVES[e.button]
  if e.button == "kind" and buildings.kind(e.row) then
    s.kind, s.at, s.rot = e.row, { s.x, s.y, s.z }, buildings.facing(e.player, s.x, s.z)
    s.ahead = s.rot
  elseif not s.kind then return
  elseif move then
    local x, y, z = buildings.world({ x = s.at[1], y = s.at[2], z = s.at[3], rot = s.ahead }, move[1], move[2], move[3])
    if colony.at(x, y, z) == c then s.at = { x, y, z } end
  elseif e.button == "turn" then
    s.rot = (s.rot + 1) % 4
  elseif e.button == "build" then
    local b = buildings.new(s.kind, s.at[1], s.at[2], s.at[3], s.rot)
    if buildings.refused(c, b, s.at[1], s.at[2], s.at[3]) then return place(e.player, c, s) end
    preview.clear(e.player)
    tnx.ui.close(e.player, "site")
    site[e.player] = nil
    if s.at[1] ~= s.x or s.at[2] ~= s.y or s.at[3] ~= s.z then -- the site goes along to where the door will be
      if tnx.world.get_block(s.x, s.y, s.z) == buildings.SITE then tnx.world.set_block(s.x, s.y, s.z, "base:air") end
      if (tnx.world.get_block(s.at[1], s.at[2], s.at[3]) or "base:air") == "base:air" then tnx.world.set_block(s.at[1], s.at[2], s.at[3], buildings.SITE) end
    end
    return buildings.order(c, b, e.player)
  elseif e.button == "other" or e.button == "cancel" then
    preview.clear(e.player)
    site[e.player] = nil
    if e.button == "other" then return S.site(e.player, c, s.x, s.y, s.z) end
    return tnx.ui.close(e.player, "site")
  end
  place(e.player, c, s)
end

tnx.on("ui_action", function(e)
  local s = e.window == "site" and site[e.player]
  local c = colony.all()[s and s.colony or open[e.player] or 0]
  if not c or c.owner ~= e.player then return end
  if s then
    pressed(c, s, e)
  elseif e.window == "townhall" and e.button == "buildings" then
    buildings.upgrade(c, tonumber(e.row), e.player)
    tnx.ui.close(e.player, "townhall")
  elseif e.window == "townhall" and e.button == "rename" then
    c.name = tostring(e.values and e.values.name or ""):sub(1, 40)
    colony.save(c)
    tnx.players.message(e.player, M .. "renamed", { name = c.name })
  end
end)
tnx.on("ui_closed", function(e)
  if e.window == "townhall" then open[e.player] = nil end
end)
tnx.on("ui_changed", function(e)
  local s = e.window == "site" and e.field == "top" and site[e.player]
  local c = s and s.kind and colony.all()[s.colony]
  if not c or c.owner ~= e.player then return end
  s.top = e.value == true
  place(e.player, c, s)
end)
tnx.on("player_left", function(e) site[e.id] = nil end)

return S
