-- Punkt 806: måltider med varig virkning. Gryter, supper, grøt og mjød gir en effekt en stund etter at du har spist.
-- Ett måltid om gangen (det nye tar over for det forrige); mjøden kommer i tillegg.
local data = require("data")
local P = "nordic_farming:"

local MEALS = {
  porridge = { duration = 300, modifiers = { dig = 1.15 } },
  stew = { duration = 480, modifiers = { health = 1.25 } },
  fish_soup = { duration = 180, heal_per_second = 0.05 },
  cabbage_soup = { duration = 300, modifiers = { speed = 1.08 } },
  pea_soup = { duration = 300, modifiers = { jump = 1.15 } },
}
local DRINKS = { mead = { duration = 180, modifiers = { attack = 1.25 } } }

for _, set in ipairs({ MEALS, DRINKS }) do
  for name, e in pairs(set) do
    e.id = P .. name
    tnx.register_status_effect(e)
  end
end

local effect_of = {}
for _, f in ipairs(data.food) do effect_of[f.id] = f.effect end

tnx.on("item_eaten", function(e)
  local name = effect_of[e.item]
  if not name then return end
  local target = { player = e.player }
  if MEALS[name] then
    for other in pairs(MEALS) do
      if other ~= name then tnx.effects.remove(target, P .. other) end
    end
  end
  if tnx.effects.apply(target, P .. name) then tnx.players.message(e.player, "nordic_farming.meal." .. name) end
end)
