-- Støvmaska og luftmåleren. Lungene, varslene og hosten i skitten luft er i core (docs/Forurensing.md i spillrepoet); maska er bare et plagg med `air`.
local prefix, TEXT = "nordic_survival:", "mod.nordic_survival."
local MASK, METER = prefix .. "mask", prefix .. "air_meter"

tnx.register_item({ id = MASK, category = prefix .. "survival", color = "#5b6b58", texture = MASK, stack = 1, equip = "head", worn = { color = "#5b6b58" } })
tnx.set_components(MASK, { components = { ["tnx:clothing"] = { air = 0.9 } } }) -- slipper en tidel gjennom
tnx.register_item({ id = METER, category = prefix .. "survival", color = "#c08a3a", texture = METER, stack = 1 })
tnx.register_recipe({ id = MASK, type = "shaped", station = "base:workbench", pattern = { "LLL", "WGW", " C " },
  key = { L = "base:leather", W = "base:wool", G = "base:glass", C = "base:coal" }, result = { item = MASK } })
tnx.register_recipe({ id = METER, type = "shaped", station = "base:workbench", pattern = { " G ", "IWI", " C " },
  key = { G = "base:glass", I = "base:iron_ingot", W = "base:wool", C = "base:copper_ingot" }, result = { item = METER } })

tnx.on("item_used", function(e)
  if e.item ~= METER then return end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == e.player then
      local here = tnx.pollution.at({ x = p.x, y = p.y + 1, z = p.z, frame = p.frame })
      tnx.players.message(p.id, TEXT .. "meter", { level = "pollution.level" .. here.level, smoke = math.floor(here.air["tnx:smoke"]), sour = math.floor(here.air["tnx:sour_gas"]),
        ground = math.floor(here.ground["tnx:sour_gas"]), water = TEXT .. (here.bad_water and "water_bad" or "water_good") })
    end
  end
end)
