-- Fills what nb_shoot.gd sets down: cards in the racks, things in the storage, recipes in the assemblers, and a power plant in one block.
local P = "nordic_bifrost:"
tnx.register_block({ id = "nb_hook:plant", color = "#886633" })
tnx.register_grid_node({ block = "nb_hook:plant", resource = "tnx:power", role = "source", voltage = 22000, rate = 5e6 })
local LEARN = { "base:iron_pickaxe", "base:stick", "base:oak_planks", "base:chest", "nordic_machines:plate_iron", "nordic_machines:gear_iron", "nordic_machines:bolts", "base:iron_axe", "base:crafting_table" }
local racks, benches, hatch, wait = {}, {}, nil, 0
local function set(at, comp, values) tnx.components.set_block(at[1], at[2], at[3], P .. comp, values) end
tnx.on("block_changed", function(e)
  local at, block = { e.x, e.y, e.z }, e.new:gsub("_r[nwe]$", "")
  if block == "base:gravel" then tnx.players.teleport(tnx.players.list()[1].id, e.x + 0.5, e.y + 1.05, e.z + 0.5) end
  if block == P .. "disk_rack" or block == P .. "compute_rack" then racks[#racks + 1] = { at, block == P .. "disk_rack" } end
  if block == P .. "assembler" then benches[#benches + 1] = at end
  if block == P .. "goods_hatch" then hatch, wait = at, 0 end
end)
tnx.on("world_started", function() tnx.timers.every(0.5, "nb_hook:go") end)
tnx.on("timer", function(e)
  if e.name ~= "nb_hook:go" then return end
  for _, r in ipairs(racks) do
    local c = P .. (r[2] and "disk_3" or "processor_3")
    set(r[1], "cards", { c1 = c, c2 = c, c3 = c, c4 = c })
    if r[2] then tnx.grid.set(r[1][1], r[1][2], r[1][3], { capacity = 262144 }) end
  end
  racks = {}
  for _, b in ipairs(benches) do
    local v, k = {}, 0
    for _, item in ipairs(LEARN) do
      for _, r in ipairs(tnx.recipes.for_item(item)) do
        if r.type ~= "smelting" and v["i" .. k] ~= item then k = k + 1 v["r" .. k], v["i" .. k] = r.id, item end
      end
    end
    set(b, "recipes", v)
  end
  benches = {}
  wait = wait + 1
  if hatch and wait == 12 then
    local n, done = 0, tnx.containers.insert(hatch[1], hatch[2], hatch[3], "base:oak_log", 6000)
    print("nb_hook: " .. tostring(done.ok) .. " " .. tostring(done.reason))
    for i, it in ipairs(tnx.items.list()) do
      if i % 5 == 0 and not it.id:find("missing") then n = n + 1 tnx.containers.insert(hatch[1], hatch[2], hatch[3], it.id, n * n * 7 % 9000 + 3) end
    end
    tnx.containers.insert(hatch[1], hatch[2], hatch[3], "base:iron_ingot", 2500)
  end
end)
