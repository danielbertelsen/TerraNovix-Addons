-- Nordic Recipes: gjenstandslista ved siden av inventaret og alle andre menyer (punkt 623 i TerraNovix).
-- Spillet fyller, søker i og tegner lista selv (elementet «catalog» i et sidepanel). Lua er bare lim: åpne panelet når
-- spilleren kommer inn, skjule og vise det med en tast, og gi gjenstanden i kreativ modus.
local hidden = {} -- spiller -> true: spilleren har skjult lista (gjelder til spilleren kommer inn igjen)

local function show(player)
  tnx.ui.open(player, "items", { title = "nordic_recipes.title", side = "right", dock = true,
    widgets = { { type = "catalog", id = "items", rows = 0 } } })
end

local function creative(player)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player then return p.mode == "creative" end
  end
  return false
end

tnx.register_key({ id = "toggle", key = "O", text = "nordic_recipes.key.toggle" })

tnx.on("player_joined", function(e)
  hidden[e.id] = nil
  show(e.id)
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

-- Klikk i lista: i kreativ gir venstre en stabel og høyre én. I overlevelse skjer ingenting ennå (oppskrifter kommer i 0.2).
tnx.on("ui_action", function(e)
  if e.window ~= "items" or e.button ~= "items" or not creative(e.player) then return end
  tnx.inventory.give(e.player, e.item, e.right and 1 or 64)
end)
