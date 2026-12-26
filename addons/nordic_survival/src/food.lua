-- Variert mat: spillet husker de åtte siste måltidene. Samme mat om igjen metter mindre, og minst tre matgrupper blant dem gir raskere helbredelse.
-- Gruppene er merkelapper andre addons kan legge maten sin i. Mat uten merkelapp er sin egen gruppe.
local body = require("body")
local ref = body.ref
local TEXT = "mod.nordic_survival."
local MEAL = "nordic_survival:meal_" -- meal_1 er det siste måltidet
local MEALS = 8
local FLOOR = { easy = 1, normal = 0.5, hard = 0.3 } -- så lite kan samme mat mette
local REPEATS = 5 -- så mange ganger før gulvet er nådd
local GROUPS_NEEDED = 3
local HEAL_EVERY = 20 -- sekunder per helse i tillegg til den vanlige
local GROUPS = { "meat", "fish", "grain", "vegetables", "fruit", "dairy" }

local F = "nordic_farming:"
local MEMBERS = { -- merkelapp -> addon -> mat
  meat = { base = { "raw_meat", "cooked_meat" }, nordic_farming = { "smoked_meat" } },
  fish = { nordic_farming = { "fish_soup" } }, -- og fiskene under
  grain = { base = { "bread" }, nordic_farming = { "rye_bread", "barley_bread", "wheat_bread", "lefse", "porridge", "honey_cake" } },
  vegetables = { nordic_farming = { "potato", "baked_potato", "carrot", "turnip", "onion", "cabbage", "pea", "vegetable_stew", "fish_soup", "cabbage_soup", "pea_soup" },
    nordic_biomes = { "chanterelle_cap", "porcini_cap", "orange_bolete_cap" } },
  fruit = { base = { "apple", "berries" }, nordic_biomes = { "blueberry", "rowan_berry" } },
  dairy = { base = { "milk_bucket" }, nordic_animals = { "ptarmigan_egg" } },
  hot_food = { nordic_farming = { "porridge", "vegetable_stew", "fish_soup", "cabbage_soup", "pea_soup" } },
  drinks = { base = { "milk_bucket" } },
  juicy = { base = { "apple", "berries" }, nordic_farming = { "vegetable_stew", "fish_soup", "cabbage_soup", "pea_soup" }, nordic_biomes = { "blueberry" } },
}
for tag, addons in pairs(MEMBERS) do
  for addon, items in pairs(addons) do
    if addon == "base" or tnx.mods.is_loaded(addon) then
      local ids = {}
      for i, name in ipairs(items) do ids[i] = addon .. ":" .. name end
      tnx.add_to_tag("nordic_survival:" .. tag, ids)
    end
  end
end
if tnx.mods.is_loaded("nordic_farming") then
  local ids = {}
  for _, fish in ipairs({ "herring", "cod", "salmon", "trout", "pike", "perch" }) do
    for _, kind in ipairs({ "", "cooked_", "smoked_" }) do ids[#ids + 1] = F .. kind .. fish end
  end
  tnx.add_to_tag("nordic_survival:fish", ids)
end

local on = false
local varied = {} -- spiller -> om de siste måltidene er varierte (nil = ikke regnet ennå)
local waited = {} -- spiller -> sekunder siden forrige ekstra helse

local function meals(id)
  local list = {}
  for i = 1, MEALS do list[i] = tnx.memory.recall(ref(id), MEAL .. i) end
  return list
end

local function is_varied(id)
  local seen, n = {}, 0
  local function add(group)
    if not seen[group] then seen[group], n = true, n + 1 end
  end
  for _, item in ipairs(meals(id)) do
    local any = false
    for _, g in ipairs(GROUPS) do
      if tnx.world.has_tag(item, "#nordic_survival:" .. g) then
        add(g)
        any = true
      end
    end
    if not any then add(item) end
  end
  return n >= GROUPS_NEEDED
end

tnx.on("before_player_eat", function(e)
  if not on then return end
  local same = 0
  for _, item in ipairs(meals(e.player)) do if item == e.item then same = same + 1 end end
  local factor = 1 - (1 - FLOOR[body.level()]) * math.min(same, REPEATS) / REPEATS
  if factor >= 1 then return end
  tnx.hud.set(e.player, "bored", { text = TEXT .. "hud.bored", args = { percent = math.floor(factor * 100 + 0.5) }, anchor = "bottom_left", order = 4, color = "#e0b070", seconds = 5 })
  return { change = { food = e.food * factor } }
end)

tnx.on("item_eaten", function(e)
  if not on then return end
  local list = meals(e.player)
  table.insert(list, 1, e.item)
  for i = 1, math.min(#list, MEALS) do tnx.memory.remember(ref(e.player), MEAL .. i, list[i]) end
  varied[e.player] = nil
end)

body.steps[#body.steps + 1] = function(p, alive)
  if not on or not alive then return end
  if varied[p.id] == nil then varied[p.id] = is_varied(p.id) end
  waited[p.id] = (waited[p.id] or 0) + 1
  if not varied[p.id] or waited[p.id] < HEAL_EVERY then return end
  waited[p.id] = 0
  local me = tnx.entities.get(ref(p.id))
  if me.health and me.hunger and me.health < me.max_health and me.hunger >= me.max_hunger / 2 then tnx.players.heal(p.id, 1) end
end

local function start() on = tnx.settings.get("varied_food") end
tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("player_left", function(e) varied[e.id], waited[e.id] = nil, nil end)
