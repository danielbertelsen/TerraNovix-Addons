-- Bandasje og urter: helbreder litt etter litt, og urtete tar vondt i magen. Urtene er en merkelapp andre addons kan legge planter i.
local prefix = "nordic_survival:"
local HERBS = prefix .. "herbs"
local BANDAGES = { [prefix .. "bandage"] = prefix .. "bandaged", [prefix .. "herb_bandage"] = prefix .. "herb_bandaged" }

tnx.add_to_tag(HERBS, { "base:fern" })
if tnx.mods.is_loaded("nordic_biomes") then
  local ids = {}
  for i, name in ipairs({ "dandelion", "red_clover", "rosebay_willowherb", "oxeye_daisy", "juniper_berry" }) do ids[i] = "nordic_biomes:" .. name end
  tnx.add_to_tag(HERBS, ids)
else
  tnx.add_to_tag(HERBS, { "base:berries" }) -- alone: the fern gives nothing when it is broken, so berries stand in
end
tnx.register_recipe({ id = prefix .. "bandage", type = "shaped", pattern = { "WW" }, key = { W = "base:wool" }, result = { item = prefix .. "bandage", count = 2 } })
tnx.register_recipe({ id = prefix .. "herb_bandage", type = "shapeless", ingredients = { prefix .. "bandage", "#" .. HERBS }, result = { item = prefix .. "herb_bandage" } })
tnx.register_recipe({ id = prefix .. "herb_tea", type = "shapeless", ingredients = { prefix .. "waterskin_boiled", "#" .. HERBS }, result = { item = prefix .. "herb_tea" } })

-- En ny bandasje virker først når den forrige er ferdig, så to raske trykk koster bare én.
tnx.register_status_effect({ id = prefix .. "bandaged", duration = 10, heal_per_second = 0.4, stacking = "ignore" }) -- 4 helse
tnx.register_status_effect({ id = prefix .. "herb_bandaged", duration = 16, heal_per_second = 0.5, stacking = "ignore" }) -- 8 helse

tnx.on("item_used", function(e)
  local effect = BANDAGES[e.item]
  if not effect or tnx.inventory.count(e.player, e.item) < 1 then return end
  local who = { player = e.player }
  for _, other in pairs(BANDAGES) do if tnx.effects.has(who, other) then return end end
  local me = tnx.entities.get("player:" .. e.player)
  if not me.health or me.health >= me.max_health then return end
  if tnx.effects.apply(who, effect) then
    tnx.inventory.take(e.player, e.item, 1)
    tnx.play_sound(prefix .. "bandage", me.x, me.y + 1, me.z)
  end
end)
