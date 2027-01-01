-- The window of the town hall: the colony, who lives there, and the buildings (ordered from here when the builder comes).
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local buildings = require("buildings")
local preview = require("preview")
local skills = require("skills")
local research = require("research")
local friends = require("friends")
local S = {}
local open = {} -- player -> colony id
-- player -> { colony, x, y, z, kind, at (where the door will be), rot, ahead (the way the player looked), top }: the building site
-- they are at. Kept when the window is closed, so that they can walk around the preview and come back to it.
local site = {}

local person = {} -- player -> { colony, n }: the citizen whose window is open

function S.open(player, c)
  local citizens = S.citizens -- main.lua
  open[player] = c.id
  local now = tnx.calendar.get()
  local asleep = citizens.asleep(now.hour + (now.minute or 0) / 60)
  local people, built, missing, lacking = {}, {}, {}, false
  for i, who in ipairs(c.people) do
    local worst = needs.worst(who)
    people[i] = { id = tostring(who.n), text = M .. (who.job and "person_" .. who.job or "row_citizen"), args = { name = who.name },
      note = M .. (worst and "row_" .. worst or asleep and "row_asleep" or "row_awake"), enabled = c.owner == player }
  end
  local happy = citizens.happiness(c)
  local mine = c.owner == player
  local pieces, raise, low, wip, wall_topic = 0, false, 9, false, nil
  for i, b in ipairs(c.buildings) do
    local k = buildings.kind(b.kind)
    local topic = k and not b.job and not b.lacks and b.level < #k.levels and research.lock(c, b.kind, b.level + 1)
    local more = k and not b.job and not topic and (b.level < #k.levels or b.lacks)
    built[i] = { id = tostring(i), text = k and k.name_key or b.kind, count = b.level, enabled = mine and more or false,
      note = M .. (b.job and (b.missing and "row_missing" or "row_building") or b.lacks and "row_lacking" or topic and "locked_" .. topic or more and "row_upgrade" or "row_done") }
    if buildings.is_wall(b.kind) then -- the pieces of the wall share a row
      built[i], pieces = nil, pieces + 1
      raise = raise or mine and more
      low, wip = math.min(low, b.level), wip or b.job ~= nil
      wall_topic = wall_topic or topic
    end
    lacking = lacking or (b.lacks ~= nil and not b.missing)
    for item, n in pairs(b.missing or b.lacks or {}) do missing[#missing + 1] = { id = i .. item, item = item, count = n, enabled = false } end
  end
  local rows = {} -- without the gaps where the walls were
  for i = 1, #c.buildings do rows[#rows + 1] = built[i] end
  if pieces > 0 then
    rows[#rows + 1] = { id = "walls", text = M .. "row_walls", args = { pieces = pieces }, count = low, enabled = raise,
      note = M .. (raise and "row_upgrade" or wip and "row_building" or wall_topic and "locked_" .. wall_topic or "row_done") }
  end
  local widgets = {
    { type = "tabs", id = "page", tabs = { { id = "colony", text = M .. "tab_colony" }, { id = "people", text = M .. "tab_people" }, { id = "buildings", text = M .. "tab_buildings" }, { id = "research", text = M .. "tab_research" } } },
    { type = "label", tab = "colony", text = M .. "summary", args = { people = #c.people, beds = #c.beds, max = tnx.settings.get("max_citizens") or 50 } },
    { type = "label", tab = "colony", text = M .. "happiness", args = { value = happy } },
    { type = "label", tab = "colony", text = M .. (happy < 50 and "hint_unhappy" or #c.beds > #c.people and "hint_wait" or "hint_beds") },
    { type = "label", tab = "colony", text = M .. (needs.climate() and "climate_on" or "climate_off") },
    { type = "text", id = "name", tab = "colony", value = c.name, max_length = 40 },
    { type = "button", id = "rename", tab = "colony", text = M .. "rename", enabled = mine },
    { type = "label", tab = "people", text = M .. "hint_people" },
    { type = "list", id = "people", tab = "people", rows = people, height = 300, search = true, press = true },
    { type = "label", tab = "buildings", text = M .. "hint_site" },
    { type = "list", id = "buildings", tab = "buildings", rows = rows, height = #missing > 0 and 160 or 280, press = true },
  }
  if #missing > 0 then
    widgets[#widgets + 1] = { type = "label", tab = "buildings", text = M .. (lacking and "lacking" or "missing") }
    widgets[#widgets + 1] = { type = "list", id = "missing", tab = "buildings", rows = missing, height = 120 }
  end
  local topics = {}
  for i, t in ipairs(research.ALL) do
    local state, percent = research.state(c, t.id)
    topics[i] = { id = t.id, text = M .. "topic_" .. t.id, item = t.item, count = t.count, enabled = mine and state == "ready", args = { percent = percent, level = t.level },
      note = M .. "topic_" .. (state == "house" and t.where or state == "after" and "after_" .. t.after or state) }
  end
  widgets[#widgets + 1] = { type = "label", tab = "research", text = M .. "hint_research" }
  widgets[#widgets + 1] = { type = "list", id = "topics", tab = "research", rows = topics, height = 300, press = true }
  if mine then -- who may build and open chests here
    table.insert(widgets[1].tabs, { id = "friends", text = M .. "tab_friends" })
    local rows = friends.rows(c)
    widgets[#widgets + 1] = { type = "label", tab = "friends", text = M .. (#rows > 0 and "hint_friends" or "no_friends") }
    widgets[#widgets + 1] = { type = "list", id = "friends", tab = "friends", rows = rows, height = 300, press = true }
  end
  tnx.ui.open(player, "townhall", { title = M .. "title", args = { name = c.name }, width = 780, widgets = widgets })
end

-- The window of a citizen: what they are good at, and which trade they shall have.
function S.citizen(player, c, who)
  person[player] = { colony = c.id, n = who.n }
  local widgets = { { type = "label", text = who.job and M .. "job_" .. who.job or M .. "no_job", size = 20 } }
  for i, s in ipairs(skills.ALL) do
    widgets[#widgets + 1] = { type = "label", text = M .. "skill_" .. s, args = { n = skills.of(who)[i] }, inline = i % 3 ~= 1 }
  end
  local held, rows = {}, {}
  for _, o in ipairs(c.people) do
    if o.job and o.chosen and o ~= who then held[o.job] = (held[o.job] or 0) + 1 end
  end
  for trade, places in pairs(S.citizens.places(c)) do
    if places > 0 then
      local n, full = skills.suits(who, trade), (held[trade] or 0) >= places
      rows[#rows + 1] = { id = trade, text = M .. "job_" .. trade, count = math.floor(n + 0.5), enabled = not full and not (who.job == trade and who.chosen),
        note = M .. (who.job == trade and "suits_now" or full and "suits_full" or n >= 7 and "suits_best" or n >= 5 and "suits_well" or n >= 3 and "suits_fair" or "suits_badly") }
    end
  end
  table.sort(rows, function(a, b) return a.count > b.count or a.count == b.count and a.id < b.id end)
  widgets[#widgets + 1] = { type = "label", text = M .. (who.chosen and "hint_chosen" or "hint_auto") }
  widgets[#widgets + 1] = { type = "list", id = "trade", rows = rows, height = 240, press = true }
  widgets[#widgets + 1] = { type = "button", id = "auto", text = M .. "auto", enabled = who.chosen == true }
  tnx.ui.open(player, "citizen", { title = who.name, width = 460, widgets = widgets })
end

local function by_number(c, n)
  for _, who in ipairs(c and c.people or {}) do
    if who.n == n then return who end
  end
end

-- Where a building of this kind begins: at the site, or for a piece of a wall after the last one.
local function begin(player, s, kind)
  s.kind, s.at, s.rot = kind, { s.x, s.y, s.z }, buildings.facing(player, s.x, s.z)
  local n = s.next
  if n and buildings.is_wall(kind) then
    for r = 0, 3 do -- turned so that its right side is the way the wall goes: the insides then all face the same way
      local dx, _, dz = buildings.world({ x = 0, y = 0, z = 0, rot = r }, 1, 0, 0)
      if dx == n.dx and dz == n.dz then s.rot = r end
    end
    local b = buildings.new(kind, n.x, n.y, n.z, s.rot) -- as far behind n as the door is in front of the anchor
    s.at = { 2 * n.x - b.x, n.y, 2 * n.z - b.z }
  end
end

-- The window beside the preview: move it, turn it and order it.
local function place(player, c, s)
  local b = buildings.new(s.kind, s.at[1], s.at[2], s.at[3], s.rot)
  local k = buildings.kind(s.kind)
  local no = buildings.refused(c, b, s.at[1], s.at[2], s.at[3])
  preview.show(player, b, s.top and #k.levels or 1, s)
  local function button(id, inline) return { type = "button", id = id, text = M .. "place_" .. id, inline = inline } end
  tnx.ui.open(player, "site", { title = k.name_key, side = "right", width = 340, widgets = {
    { type = "label", text = M .. (buildings.is_wall(s.kind) and "place_wall" or "place_hint") },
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
  site[player] = { colony = c.id, x = x, y = y, z = z, next = s and s.x == x and s.y == y and s.z == z and s.next or nil }
  local rows = {}
  for i, k in ipairs(buildings.kinds()) do
    local topic = research.lock(c, k.id, 1)
    rows[i] = { id = k.id, text = k.name_key, enabled = not topic, note = topic and M .. "locked_" .. topic or nil }
  end
  tnx.ui.open(player, "site", { title = M .. "site_title", width = 420, widgets = {
    { type = "label", text = M .. "site_hint" },
    { type = "list", id = "kind", rows = rows, height = 280, press = true },
  } })
end

local MOVES = { ahead = { 0, 0, -1 }, back = { 0, 0, 1 }, left = { -1, 0, 0 }, right = { 1, 0, 0 }, up = { 0, 1, 0 }, down = { 0, -1, 0 } }

-- A button in the window of a building site.
local function pressed(c, s, e)
  local move = MOVES[e.button]
  if e.button == "kind" and buildings.kind(e.row) and not research.lock(c, e.row, 1) then
    s.ahead = buildings.facing(e.player, s.x, s.z)
    begin(e.player, s, e.row)
  elseif not s.kind then return
  elseif move then
    local x, y, z = buildings.world({ x = s.at[1], y = s.at[2], z = s.at[3], rot = s.ahead }, move[1], move[2], move[3])
    if colony.at(x, y, z) == c then s.at = { x, y, z } end
  elseif e.button == "turn" then
    s.rot = (s.rot + 1) % 4
  elseif e.button == "build" then
    local b = buildings.new(s.kind, s.at[1], s.at[2], s.at[3], s.rot)
    if buildings.refused(c, b, s.at[1], s.at[2], s.at[3]) then return place(e.player, c, s) end
    if buildings.is_wall(s.kind) then -- the site stays, and the next piece is shown beside this one
      buildings.order(c, b, e.player)
      local dx, _, dz = buildings.world({ x = 0, y = 0, z = 0, rot = s.rot }, 1, 0, 0)
      if s.next then dx, dz = s.next.dx, s.next.dz end
      s.next = buildings.after(b, dx, dz)
      begin(e.player, s, s.kind)
      return place(e.player, c, s)
    end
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
    s.kind = nil
    if e.button == "other" then return S.site(e.player, c, s.x, s.y, s.z) end
    site[e.player] = nil
    return tnx.ui.close(e.player, "site")
  end
  place(e.player, c, s)
end

tnx.on("ui_action", function(e)
  local s = e.window == "site" and site[e.player] or e.window == "citizen" and person[e.player] or nil
  local c = colony.all()[s and s.colony or open[e.player] or 0]
  if not c or c.owner ~= e.player then return end
  if e.window == "citizen" then
    local who = s and by_number(c, s.n)
    if not who then return end
    if e.button == "auto" then S.citizens.employ(c, who, nil)
    elseif e.button == "trade" and skills.TRADES[e.row] then S.citizens.employ(c, who, e.row) end
    S.citizen(e.player, c, who)
  elseif s then
    pressed(c, s, e)
  elseif e.window == "townhall" and e.button == "people" then
    local who = by_number(c, tonumber(e.row))
    if who then
      tnx.ui.close(e.player, "townhall")
      S.citizen(e.player, c, who)
    end
  elseif e.window == "townhall" and e.button == "buildings" then
    if e.row == "walls" then buildings.upgrade_walls(c, e.player) else buildings.upgrade(c, tonumber(e.row), e.player) end
    tnx.ui.close(e.player, "townhall")
  elseif e.window == "townhall" and e.button == "friends" then
    friends.toggle(c, e.row)
    S.open(e.player, c)
  elseif e.window == "townhall" and e.button == "topics" then
    research.start(c, e.row)
    S.open(e.player, c)
  elseif e.window == "townhall" and e.button == "rename" then
    c.name = tostring(e.values and e.values.name or ""):sub(1, 40)
    colony.save(c)
    tnx.players.message(e.player, M .. "renamed", { name = c.name })
  end
end)
tnx.on("ui_closed", function(e)
  if e.window == "townhall" then open[e.player] = nil end
  if e.window == "citizen" then person[e.player] = nil end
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
