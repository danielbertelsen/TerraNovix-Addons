-- The window of the town hall: the colony, who lives there, and the buildings (ordered from here when the builder comes).
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local S = {}
local BUILDINGS = { "townhall", "residence", "builder", "warehouse", "forester", "farm", "mine" }
local open = {} -- player -> colony id

function S.open(player, c, citizens)
  open[player] = c.id
  local now = tnx.calendar.get()
  local asleep = citizens.asleep(now.hour + (now.minute or 0) / 60)
  local people, buildings = {}, {}
  for i, who in ipairs(c.people) do
    local worst = needs.worst(who)
    people[i] = { id = tostring(who.n), text = M .. "row_citizen", args = { name = who.name }, note = M .. (worst and "row_" .. worst or asleep and "row_asleep" or "row_awake"), enabled = false }
  end
  for i, b in ipairs(BUILDINGS) do
    buildings[i] = { id = b, text = M .. "building." .. b, note = M .. "row_later", enabled = false }
  end
  local mine = c.owner == player
  tnx.ui.open(player, "townhall", { title = M .. "title", args = { name = c.name }, width = 560, widgets = {
    { type = "tabs", id = "page", tabs = { { id = "colony", text = M .. "tab_colony" }, { id = "people", text = M .. "tab_people" }, { id = "buildings", text = M .. "tab_buildings" } } },
    { type = "label", tab = "colony", text = M .. "summary", args = { people = #c.people, beds = #c.beds, max = tnx.settings.get("max_citizens") or 50 } },
    { type = "label", tab = "colony", text = M .. (#c.beds > #c.people and "hint_wait" or "hint_beds") },
    { type = "label", tab = "colony", text = M .. (needs.climate() and "climate_on" or "climate_off") },
    { type = "text", id = "name", tab = "colony", value = c.name, max_length = 40 },
    { type = "button", id = "rename", tab = "colony", text = M .. "rename", enabled = mine },
    { type = "list", id = "people", tab = "people", rows = people, height = 320, search = true },
    { type = "list", id = "buildings", tab = "buildings", rows = buildings, height = 320 },
  } })
end

tnx.on("ui_action", function(e)
  local c = e.window == "townhall" and colony.all()[open[e.player] or 0]
  if not c or e.button ~= "rename" or c.owner ~= e.player then return end
  c.name = tostring(e.values and e.values.name or ""):sub(1, 40)
  colony.save(c)
  tnx.players.message(e.player, M .. "renamed", { name = c.name })
end)
tnx.on("ui_closed", function(e) if e.window == "townhall" then open[e.player] = nil end end)

return S
