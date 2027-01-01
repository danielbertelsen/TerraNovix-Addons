-- Nordic Recipes: gjenstandslista ved siden av inventaret og alle andre menyer (punkt 623 i TerraNovix).
-- Spillet fyller, søker i og tegner lista selv (elementet «catalog» i et sidepanel). Lua er bare lim: åpne panelet når
-- spilleren kommer inn, skjule og vise det med en tast, og gi gjenstanden i kreativ modus.
local recipes = require("recipes")
local sources = require("sources")
local hidden = {} -- spiller -> true: spilleren har skjult lista (gjelder til spilleren kommer inn igjen)

local stacks -- id -> største stabel, lest fra spillet første gang noen klikker

local function show(player)
  tnx.ui.open(player, "items", { title = "nordic_recipes.title", side = "right", dock = true,
    widgets = { { type = "catalog", id = "items", rows = 0, cell = tnx.settings.get("cell", player) or 32 } } })
end

local function stack_of(item)
  if not stacks then
    stacks = {}
    for _, it in ipairs(tnx.items.list({ max = sources.ALL })) do stacks[it.id] = it.stack end
  end
  return stacks[item] or 1 -- ukjent: heller én enn et fullt inventar (punkt 686)
end

local function creative(player)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player then return p.mode == "creative" end
  end
  return false
end

-- Punkt 890: tasten virker også med inventaret, ovnen, benken og maskinvinduene åpne, og knappen står over de vinduene.
tnx.register_key({ id = "toggle", key = "I", text = "nordic_recipes.key.toggle", context = "any", button = "nordic_recipes.button" })

tnx.on("player_joined", function(e)
  hidden[e.id] = nil
  show(e.id)
  sources.load() -- listene leses mens spilleren kommer inn, ikke ved første R eller U (punkt 696)
end)

tnx.on("ui_closed", function(e)
  if e.window == "items" then hidden[e.player] = true end
end)

tnx.on("key_pressed", function(e)
  if e.key ~= "toggle" then return end
  if hidden[e.player] then
    hidden[e.player] = nil
    show(e.player)
  else
    hidden[e.player] = true
    tnx.ui.close(e.player, "items")
  end
end)

-- Klikk i lista: i kreativ gir venstre én full stabel (etter gjenstandens egen grense) og høyre én. I overlevelse viser venstre
-- det som lager gjenstanden og høyre det den brukes i (i kreativ: tastene R og U over gjenstanden).
tnx.on("ui_action", function(e)
  if e.window ~= "items" or e.button ~= "items" then return end
  if creative(e.player) then
    tnx.inventory.give(e.player, e.item, e.right and 1 or stack_of(e.item))
  else
    recipes.open(e.player, e.item, e.right and "uses" or "makes")
  end
end)

-- Spilleren endret rutestørrelsen: lista bygges på nytt for dem som ser den.
tnx.on("settings_changed", function(e)
  if e.scope ~= "settings" then return end
  for _, p in ipairs(tnx.players.list()) do
    if not hidden[p.id] then show(p.id) end
  end
end)
