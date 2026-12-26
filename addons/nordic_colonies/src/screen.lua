-- The window of the town hall: the colony, who lives there, and the buildings (ordered from here when the builder comes).
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local buildings = require("buildings")
local S = {}
local open = {} -- player -> colony id
local site = {} -- player -> { colony, x, y, z }: the building site whose window is open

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

-- The window of a building site: what shall stand here?
function S.site(player, c, x, y, z)
  site[player] = { colony = c.id, x = x, y = y, z = z }
  local rows = {}
  for i, k in ipairs(buildings.kinds()) do rows[i] = { id = k.id, text = k.name_key } end
  tnx.ui.open(player, "site", { title = M .. "site_title", width = 420, widgets = {
    { type = "label", text = M .. "site_hint" },
    { type = "list", id = "kind", rows = rows, height = 280, press = true },
  } })
end

tnx.on("ui_action", function(e)
  local s = e.window == "site" and site[e.player]
  local c = colony.all()[s and s.colony or open[e.player] or 0]
  if not c or c.owner ~= e.player then return end
  if s and e.button == "kind" then
    tnx.ui.close(e.player, "site")
    buildings.order(c, e.row, s.x, s.y, s.z, e.player)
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
  if e.window == "site" then site[e.player] = nil end
end)

return S
