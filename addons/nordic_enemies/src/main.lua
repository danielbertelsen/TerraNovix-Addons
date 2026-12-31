-- Nordic Enemies: more things that go for you. The wild animals (mobs.json) dwell in their biomes like the ones of the base
-- game, and follow its switch for hostile animals. The robbers, trolls and the draug come from the director (director.lua).
require("people")
require("ranged")
require("registry")
require("director")
require("barrow")
require("nokken")

-- The models of the ones in mobs.json (made by tools/build.py). mobs.json is read before the models, so they are added here.
for _, name in ipairs({ "boar", "wolverine", "lynx", "muskox", "viper", "forest_troll", "mountain_troll", "draug", "werewolf", "barrow_dweller", "nokken" }) do
  local id = "nordic_enemies:" .. name
  tnx.modify_mob(id, { model = { id = id, animations = { idle = "Idle", walk = "Walk", run = "Run", attack = "Attack", hurt = "Hit", death = "Death",
    swim = name == "nokken" and "Swim" or nil } } })
end

-- The adder's bite.
tnx.register_damage_type({ id = "nordic_enemies:venom", bypass_armor = true })
tnx.register_status_effect({ id = "nordic_enemies:venom", duration = 8, damage_per_second = 0.5, damage_type = "nordic_enemies:venom",
  modifiers = { speed = 0.8 } })
tnx.on("before_player_damage", function(e)
  if e.cause == "mob" and e.attacker_id == "nordic_enemies:viper" then
    tnx.effects.apply({ player = e.player }, "nordic_enemies:venom")
  end
end)

-- Nordic Colonies: our worst can come with the raids on a colony.
tnx.extend("nordic_colonies:enemy", "nordic_enemies:chief", { mob = "nordic_enemies:chief", damage = 5, range = 1.5, cooldown = 1.3, min_people = 30 })
tnx.extend("nordic_colonies:enemy", "nordic_enemies:forest_troll", { mob = "nordic_enemies:forest_troll", damage = 8, range = 2.0, cooldown = 2.2, min_people = 40 })
