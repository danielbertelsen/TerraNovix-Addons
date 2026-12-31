-- What the villagers buy and sell, paid in copper ingots. { item, count, copper }. Things of other addons only when they are loaded.
local P = "nordic_villages:"
local loaded = require("loaded")
local COIN = "base:copper_ingot"

local SELLS = {
  chief = { { "gold_ingot", 1, 9 }, { "iron_sword", 1, 14 }, { "diamond", 1, 48 }, { "nordic_ores:silver_ingot", 2, 9 } },
  priest = { { "torch", 8, 1 }, { "painting", 1, 3 }, { "nordic_farming:beeswax_candle", 4, 2 }, { "nordic_farming:honey", 1, 2 } },
  trader = { { "bucket", 1, 6 }, { "shears", 1, 6 }, { "lighter", 1, 5 }, { "glass", 8, 3 }, { "ladder", 8, 2 }, { "arrow", 8, 2 }, { "nordic_animals:saddle", 1, 12 }, { "nordic_animals:string", 4, 2 } },
  farmer = { { "wheat_seeds", 8, 1 }, { "apple", 6, 1 }, { "egg", 6, 1 }, { "milk_bucket", 1, 8 }, { "nordic_farming:potato", 6, 1 }, { "nordic_farming:carrot", 6, 1 }, { "nordic_farming:cabbage_seeds", 4, 1 }, { "nordic_farming:flax_seeds", 4, 1 } },
  miller = { { "dough", 4, 1 }, { "nordic_farming:wheat_flour", 6, 1 }, { "nordic_farming:rye_flour", 6, 1 }, { "nordic_farming:barley_flour", 6, 1 } },
  hunter = { { "leather", 3, 2 }, { "cooked_meat", 4, 2 }, { "bow", 1, 6 }, { "arrow", 12, 2 }, { "nordic_animals:fur", 2, 3 }, { "nordic_farming:smoked_meat", 4, 3 } },
  weaver = { { "wool", 4, 2 }, { P .. "rug", 4, 2 }, { "nordic_farming:linen_thread", 4, 2 }, { "nordic_farming:dye_red", 2, 1 }, { "nordic_farming:dye_blue", 2, 1 }, { "nordic_farming:dye_yellow", 2, 1 } },
  innkeeper = { { "bread", 3, 1 }, { "cooked_meat", 4, 2 }, { "bed", 1, 5 }, { "nordic_farming:vegetable_stew", 1, 1 }, { "nordic_farming:fish_soup", 1, 1 }, { "nordic_farming:smoked_salmon", 2, 2 } },
  smith = { { "iron_ingot", 1, 3 }, { "iron_pickaxe", 1, 10 }, { "iron_axe", 1, 10 }, { "iron_shovel", 1, 5 }, { "nordic_smithing:bronze_ingot", 2, 5 }, { "nordic_smithing:steel_ingot", 1, 7 } },
  carpenter = { { "oak_planks", 16, 2 }, { "ladder", 8, 2 }, { "chest", 1, 2 }, { P .. "window", 4, 2 }, { P .. "table", 2, 1 }, { P .. "fence", 8, 1 } },
  baker = { { "bread", 4, 1 }, { "dough", 6, 1 }, { "nordic_farming:rye_bread", 3, 1 }, { "nordic_farming:lefse", 4, 1 }, { "nordic_farming:honey_cake", 1, 2 } },
}
local BUYS = {
  chief = { { "gold_ingot", 1, 5 }, { "diamond", 1, 24 } },
  priest = { { "wool", 8, 1 }, { "nordic_farming:beeswax", 4, 1 } },
  trader = { { "leather", 4, 1 }, { "coal", 10, 1 }, { "feather", 10, 1 }, { "nordic_farming:honey", 3, 2 } },
  farmer = { { "bucket", 1, 2 }, { "shears", 1, 2 } },
  miller = { { "wheat", 16, 1 }, { "nordic_farming:rye", 16, 1 }, { "nordic_farming:barley", 16, 1 } },
  hunter = { { "raw_meat", 8, 1 }, { "feather", 10, 1 }, { "nordic_animals:sinew", 6, 1 }, { "nordic_enemies:troll_hide", 1, 3 } },
  weaver = { { "wool", 8, 1 }, { "nordic_farming:flax", 10, 1 } },
  innkeeper = { { "wheat", 16, 1 }, { "berries", 16, 1 }, { "raw_meat", 8, 1 }, { "nordic_farming:potato", 12, 1 } },
  smith = { { "coal", 8, 1 }, { "iron_ingot", 2, 2 }, { "nordic_ores:tin_ingot", 2, 2 }, { "nordic_enemies:draug_iron", 1, 4 } },
  carpenter = { { "oak_log", 16, 1 }, { "spruce_log", 16, 1 } },
  baker = { { "egg", 12, 1 }, { "wheat", 16, 1 }, { "nordic_farming:wheat_flour", 12, 1 } },
}

local function keep(all)
  for job, list in pairs(all) do
    local out = {}
    for _, t in ipairs(list) do
      if not t[1]:find(":", 1, true) then t[1] = "base:" .. t[1] end
      t[1] = loaded(t[1])
      if t[1] then out[#out + 1] = t end
    end
    all[job] = out
  end
end
keep(SELLS)
keep(BUYS)

local T = {}
local open = {} -- player -> { id, job } of the villager whose window is open

local function rows(list, note)
  local out = {}
  for i, t in ipairs(list) do out[i] = { id = tostring(i), item = t[1], count = t[2], note = "mod.nordic_villages.trade." .. note, args = { n = t[3] } } end
  return out
end

function T.has(job) return SELLS[job] ~= nil end

-- The window of a villager. `line`: what they say (a language key).
function T.open(player, id, name, job, line)
  open[player] = { id = id, job = job }
  tnx.ui.open(player, "trade", { title = "mod.nordic_villages.trade.title." .. job, args = { name = name }, width = 600, widgets = {
    { type = "label", text = line, args = { name = name } },
    { type = "tabs", id = "page", tabs = { { id = "sells", text = "mod.nordic_villages.trade.sells" }, { id = "buys", text = "mod.nordic_villages.trade.buys" } } },
    { type = "list", id = "sells", tab = "sells", rows = rows(SELLS[job], "price"), press = true },
    { type = "list", id = "buys", tab = "buys", rows = rows(BUYS[job], "pays"), press = true },
  } })
end

tnx.on("ui_action", function(e)
  local who = e.window == "trade" and open[e.player]
  local t = who and e.row and (e.button == "sells" and SELLS or e.button == "buys" and BUYS or {})[who.job]
  t = t and t[tonumber(e.row)]
  if not t then return end
  local thing, coins = { items = { [t[1]] = t[2] } }, { items = { [COIN] = t[3] } }
  local sells = e.button == "sells"
  tnx.trade.request("player:" .. e.player, "npc:" .. who.id, { give = sells and coins or thing, get = sells and thing or coins }, "villager")
end)

tnx.on("trade_done", function(e)
  local player = e.reason == "villager" and tonumber(e.a:match("^player:(%d+)$"))
  for _, p in ipairs(player and tnx.players.list() or {}) do
    if p.id == player then tnx.play_sound("nordic_villages:coins", p.x, p.y + 1, p.z) end
  end
end)

tnx.on("trade_failed", function(e)
  local player = e.reason == "villager" and tonumber(e.a:match("^player:(%d+)$"))
  if player then tnx.players.message(player, "mod.nordic_villages.trade." .. (e.error == "no_items" and "too_little" or "failed")) end
end)
tnx.on("ui_closed", function(e) if e.window == "trade" then open[e.player] = nil end end)

return T
