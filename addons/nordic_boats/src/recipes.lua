local M = "nordic_boats:"
local function r(id, ing, count, pattern)
  local d = { id = M .. id, station = "base:workbench", result = { item = M .. id, count = count or 1 } }
  if pattern then -- the letters follow the ingredients: A is the first
    d.type, d.pattern, d.key = "shaped", pattern, {}
    for n, i in ipairs(ing) do d.key[string.char(64 + n)] = i[1] end
  else -- laid anywhere in the grid
    d.type, d.ingredients = "shapeless", {}
    for _, i in ipairs(ing) do d.ingredients[#d.ingredients + 1] = { item = i[1], count = i[2] } end
  end
  tnx.register_recipe(d)
end
-- A whole boat takes far more than the nine cells of the grid: these stay in the list at the workbench.
local function kit(id, ing)
  local t = {}
  for _, i in ipairs(ing) do t[#t + 1] = { item = i[1], count = i[2] } end
  tnx.register_recipe({ id = M .. id, type = "process", station = "base:workbench", ingredients = t, result = { item = M .. id, count = 1 } })
end
r("rowboat", { { "#base:logs", 3 }, { "base:stick", 4 } })
r("boat_hook", { { "base:iron_ingot", 1 }, { "base:stick", 3 } })
r("sail", { { "base:wool", 2 }, { "base:stick", 1 } }, 2)
kit("sailboat", { { "#base:planks", 48 }, { M .. "sail", 27 }, { "base:iron_ingot", 6 }, { M .. "helm", 1 }, { M .. "bilge_pump", 1 } })
kit("motorboat", { { "#base:planks", 48 }, { "base:iron_ingot", 16 }, { M .. "engine", 1 }, { M .. "fuel_box", 1 }, { M .. "helm", 1 }, { M .. "bilge_pump", 1 } })
kit("cutter", { { M .. "hull", 64 }, { "#base:planks", 48 }, { "base:iron_ingot", 16 }, { M .. "engine", 2 }, { M .. "fuel_box", 2 }, { M .. "helm", 1 }, { M .. "bilge_pump", 1 }, { M .. "cabin_window", 9 } })
kit("barge", { { M .. "hull", 64 }, { "#base:planks", 16 }, { "base:iron_ingot", 8 }, { M .. "bilge_pump", 1 } })
r("rope", { { "base:wool", 2 } }, 2, { "A", "A" })
r("lantern", { { "base:glass", 1 }, { "base:torch", 1 }, { "base:iron_ingot", 1 } })
r("lantern_red", { { M .. "lantern", 1 } }, 2, { "AA" })
r("lantern_green", { { M .. "lantern", 1 } }, 1, { "A" })
r("cabin", { { "#base:planks", 4 }, { "base:iron_ingot", 1 } }, 4, { " A ", "ABA", " A " })
r("cabin_window", { { "base:glass", 1 }, { M .. "cabin", 1 } }, 2)
r("engine", { { "base:iron_ingot", 5 }, { "base:copper_ingot", 4 } }, 1, { "AAA", "AAB", "BBB" })
r("fuel_box", { { "base:iron_ingot", 4 }, { "#base:planks", 4 } }, 1, { "AAA", "ABB", "BB " })
r("helm", { { "base:iron_ingot", 2 }, { "#base:planks", 4 }, { "base:copper_ingot", 1 } })
r("bilge_pump", { { "base:iron_ingot", 3 }, { "base:copper_ingot", 1 } })
r("slip", { { "#base:planks", 2 }, { "base:stick", 2 } }, 8, { "BB", "AA" })
r("harbor_sign", { { "base:iron_ingot", 1 }, { "#base:planks", 2 } }, 1, { "BB", "A " })
r("steering_computer", { { "base:iron_ingot", 3 }, { "base:copper_ingot", 4 }, { "base:glass", 1 }, { "base:gold_ingot", 1 } }, 1, { "AAA", "BBB", "BCD" })
r("cargo_hatch", { { "#base:planks", 4 }, { "base:chest", 2 } })
r("dock_loader", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:copper_ingot", 1 } }, 1, { "AAA", "ABB", "C  " })
r("dock_unloader", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:gold_ingot", 1 } }, 1, { "AAA", "ABB", "C  " })
if tnx.mods.is_loaded("nordic_logistics") then
  r("fluid_hatch", { { "base:iron_ingot", 6 }, { "base:glass", 2 } }, 1, { "AAA", "AAA", "BB " })
  r("dock_fluid_loader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:copper_ingot", 1 } }, 1, { "AAA", "AAA", "BBC" })
  r("dock_fluid_unloader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:gold_ingot", 1 } }, 1, { "AAA", "AAA", "BBC" })
end
-- Til reparasjoner, påbygg og egne skrog.
r("hull", { { "#base:planks", 4 }, { "base:iron_ingot", 1 } }, 4, { "ABA", "A A" })
r("hull_corner", { { M .. "hull", 1 } })
r("rail", { { "base:stick", 4 }, { "base:iron_ingot", 1 } }, 6)
r("rail_end", { { M .. "rail", 1 } }, 2, { "AA" })
r("rail_bow", { { M .. "rail", 1 } }, 1, { "A" })
r("mast", { { "#base:planks", 2 } }, 4, { "AAA", "A  " })
r("row_floor", { { "#base:planks", 1 } }, 3, { "A", "A", "A" })
r("row_side", { { "#base:planks", 1 } }, 6, { "AA", "A " })
r("row_corner", { { "#base:planks", 1 } }, 1, { "A" })
r("row_end", { { "#base:planks", 1 } }, 2, { "A ", " A" })
r("thwart", { { "#base:planks", 1 } }, 6, { "A ", "AA" })
r("thwart_side", { { "#base:planks", 1 } }, 3, { "AA ", "  A" })
-- Fiske. Koblingene til andre addoner står her, ikke hos dem: de har valgfrie avhengigheter i ring, så de kan ikke vente på
-- Boats. Merkelapper er bare navn og virker uansett hvilke som er på: snøret er ull, lintråd (Farming) eller snor (Animals),
-- og fisken teller hos Farming (tørking, suppe, røyking) og Survival (fisk i kostholdet).
local FISH = { "herring", "cod", "salmon", "trout", "pike", "perch" }
tnx.add_to_tag("nordic_boats:line", { "base:wool", "nordic_farming:linen_thread", "nordic_animals:string" })
r("fishing_rod", { { "base:stick", 3 }, { "#nordic_boats:line", 2 } })
for _, f in ipairs(FISH) do
  tnx.register_recipe({ id = M .. "cook_" .. f, type = "smelting", input = M .. f, time = 8, result = { item = M .. "cooked_" .. f } })
  tnx.add_to_tag("nordic_farming:raw_fish", { M .. f })
  tnx.add_to_tag("nordic_farming:smoke_" .. f, { M .. f })
  tnx.add_to_tag("nordic_farming:cooked_fish", { M .. "cooked_" .. f })
  tnx.add_to_tag("nordic_survival:fish", { M .. f, M .. "cooked_" .. f })
end
-- Sild, torsk og laks i havet (Nordic Animals) gir samme fisken som stanga, ellers kjøtt.
if tnx.mods.is_loaded("nordic_animals") then
  for _, f in ipairs({ "herring", "cod", "salmon" }) do
    tnx.modify_mob("nordic_animals:" .. f, { drops = { { item = M .. f, chance = 1.0, min = 1, max = 1 } } })
  end
end
