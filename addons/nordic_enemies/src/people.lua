-- The robbers: the figure of the player (models/outlaw.glb, as in Nordic Villages) with their own clothes.
local P = "nordic_enemies:"
local OURS = {
  { name = "robber", health = 20, scale = 1, speed = 1.9, damage = 3, drops = { { item = "base:iron_ingot", chance = 0.3, min = 1, max = 2 }, { item = "base:bread", chance = 0.6, min = 1, max = 2 } } },
  { name = "archer", health = 14, scale = 1, speed = 1.8, damage = 2, shoots = "arrow", drops = { { item = "base:feather", chance = 0.8, min = 1, max = 4 }, { item = "base:stick", chance = 0.8, min = 2, max = 5 } } },
  { name = "chief", health = 45, scale = 1.15, speed = 1.9, damage = 5, drops = { { item = "base:gold_ingot", chance = 1, min = 1, max = 4 }, { item = "base:diamond", chance = 0.2, min = 1, max = 1 } } },
}
for _, e in ipairs(OURS) do
  local behaviors = { { ["do"] = "attack_melee", when = "provoked", damage = e.damage, range = 1.5, cooldown = 1.3, chase_range = 24, give_up = 20 } }
  if e.shoots then
    behaviors[#behaviors + 1] = { ["do"] = P .. "shoot", kind = e.shoots }
  else
    behaviors[#behaviors + 1] = { ["do"] = "hunt", prey = { "player" }, damage = e.damage, range = 1.5, cooldown = 1.3, chase_range = 14 }
  end
  behaviors[#behaviors + 1] = { ["do"] = "wander", idle = { 2, 7 }, radius = 6 }
  tnx.register_mob({ id = P .. e.name, type = "hostile", health = e.health, width = 0.6 * e.scale, height = 1.8 * e.scale, speed = e.speed, chase_speed = e.speed * 2,
    habitat = { biomes = {} }, drops = e.drops, pass_through = { "nordic_building_blocks:door_*" }, behaviors = behaviors,
    model = { id = P .. "outlaw", texture = P .. e.name, scale = e.scale, walk_speed = 4,
      animations = { idle = "Idle", walk = "Walk", run = "Sprint", attack = "Attack", hurt = "Hit", death = "Death" } } })
end
