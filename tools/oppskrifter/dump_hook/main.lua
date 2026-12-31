-- Logs everything the recipe overview needs, one record per line: "NXD <kind> <json>" (a table logged is JSON).
local function out(kind, list)
  -- 200 records a line: the game keeps at most 2000 log lines
  for i = 1, #list, 200 do
    local part = {}
    for j = i, math.min(i + 199, #list) do part[#part + 1] = list[j] end
    tnx.log("info", { nxd = kind, v = part })
  end
  tnx.log("info", { nxd = "count", v = { kind = kind, n = #list } })
end
local ALL = { max = 65536 }
tnx.on("world_started", function() tnx.timers.after(3, "nx_dump:go") end)
tnx.on("timer", function(e)
  if e.name ~= "nx_dump:go" then return end
  out("item", tnx.items.list(ALL))
  out("block", tnx.blocks.list(ALL))
  out("mob", tnx.mobs.types())
  out("machine", tnx.machines.types())
  out("machine_recipe", tnx.production.recipes())
  local seen, recipes = {}, {}
  local mods = {}
  for _, i in ipairs(tnx.items.list(ALL)) do mods[i.mod] = true end
  mods.base = true
  for mod in pairs(mods) do
    for _, r in ipairs(tnx.recipes.list({ mod = mod, max = 2000 })) do
      if not seen[r.id] then seen[r.id] = true; recipes[#recipes + 1] = tnx.recipes.get(r.id) end
    end
  end
  out("recipe", recipes)
  local loot = {}
  for _, id in ipairs(tnx.loot.tables()) do loot[#loot + 1] = tnx.loot.get(id) end
  out("loot", loot)
  local views = {}
  if tnx.mods.is_loaded("nordic_recipes") then
    for _, x in ipairs(tnx.extensions.list("nordic_recipes:recipes")) do views[#views + 1] = { id = x.id, data = x.data } end
  end
  out("script_recipe", views)
  tnx.log("info", "NXD_DONE")
end)
