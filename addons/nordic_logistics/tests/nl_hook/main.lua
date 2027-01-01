-- Fills what nl_shoot.gd sets down, and keeps things going through the pipes (x, y and z of the crate and the barrel are in ends).
local L = "nordic_logistics:"
local THINGS = { "base:iron_ingot", "base:coal", "base:gold_ingot", "base:diamond", "base:oak_log", "base:stone", "base:bread", "base:stick",
  "nordic_machines:gear_iron", "nordic_machines:plate_iron", "nordic_machines:wire_copper", "base:glass", "base:grass", "base:apple", "base:leather", "base:copper_ingot" }
-- The line that makes picks (_craft_line in nl_shoot.gd): what each bench learns, in the order they are set down.
local LEARN = { { "base:iron_ingot", "base:oak_planks" }, { "base:stick" }, { "base:iron_pickaxe" } }
local benches, terminal, taught, full = {}, nil, false, {}
local function teach()
  for i, b in ipairs(benches) do
    local v = {}
    for k, item in ipairs(LEARN[i]) do
      for _, r in ipairs(tnx.recipes.for_item(item)) do
        if not v["r" .. k] and (item ~= "base:iron_ingot" or r.type == "smelting") then
          v["r" .. k], v["i" .. k], v["m" .. k] = r.id, item, r.type == "smelting" and "furnace" or ""
        end
      end
      print("nl_hook: bench " .. i .. " learns " .. tostring(v["r" .. k]))
    end
    tnx.components.set_block(b[1], b[2], b[3], L .. "bench_recipes", v)
  end
  local b, t = benches[1], terminal
  for i, item in ipairs({ "base:oak_log", "base:iron_ore", "base:iron_ingot", "base:oak_planks" }) do -- the four drawers
    local x, y = b[1] - 4 + (i - 1) % 2, b[2] + (i - 1) // 2
    for id, n in pairs(tnx.transport.contents(x, y, b[3]).items) do tnx.transport.extract(x, y, b[3], id, n) end
    tnx.transport.insert(x, y, b[3], item, ({ 200, 200, 40, 4 })[i])
  end
  print("nl_hook: fuel " .. tostring(tnx.containers.insert(b[1], b[2], b[3] + 1, "base:coal", 32, { slot = 2 }).ok))
  tnx.components.set_block(t[1], t[2], t[3], L .. "keep_stocked", { i1 = "base:iron_pickaxe", n1 = 40 })
end
local KINDS = { [L .. "drawer_1"] = 1, [L .. "drawer_2"] = 2, [L .. "drawer_4"] = 4, [L .. "barrel"] = 1 }
local todo, n, ends, store, filled = {}, 0, {}, nil, 0
tnx.on("block_changed", function(e)
  if e.new == "base:gravel" then tnx.players.teleport(tnx.players.list()[1].id, e.x + 0.5, e.y + 1.05, e.z + 0.5) end
  if e.new == L .. "crafting_bench" then benches[#benches + 1] = { e.x, e.y, e.z } end
  if taught and e.new == L .. "drawer_4" then full[#full + 1] = { e.x, e.y, e.z }
  elseif KINDS[e.new] then todo[#todo + 1] = { e.x, e.y, e.z, KINDS[e.new] } end
  if e.new == L .. "storage_controller" then store = { e.x, e.y, e.z } end
  if e.new == L .. "crate" then ends.from = { e.x, e.y, e.z } end
  if e.new == L .. "order_terminal" then
    if ends.to then terminal = { e.x, e.y, e.z } else ends.to = { e.x, e.y, e.z } end
  end
end)
tnx.on("world_started", function() tnx.timers.every(0.5, "nl_hook:go") end)
local turn = 0
tnx.on("timer", function(e)
  if e.name ~= "nl_hook:go" then return end
  for _, d in ipairs(todo) do
    for _ = 1, d[4] do
      local item
      repeat n = n + 1 item = THINGS[(n - 1) % #THINGS + 1] until tnx.items.exists(item)
      tnx.transport.insert(d[1], d[2], d[3], item, (n * 37) % 460 + 21)
    end
  end
  todo = {}
  if terminal and #benches == 3 and not taught then taught = true teach() end
  if #full > 0 then
    local list = {}
    for _, it in ipairs(tnx.items.list()) do
      if not it.id:find("missing") and #it.id % 4 == 0 then list[#list + 1] = it.id end
    end
    for i, d in ipairs(full) do
      for k = 1, 4 do
        local at = (i - 1) * 4 + k
        tnx.transport.insert(d[1], d[2], d[3], list[at * (#list // 100)] or list[at], at * at * 7 % 460 + 1)
      end
    end
    full = {}
  end
  if store and (filled or 0) < 20 then -- the big storage: only a whole one takes them
    filled = (filled or 0) + 1
    for i, id in ipairs(THINGS) do
      if tnx.items.exists(id) then tnx.transport.insert(store[1], store[2], store[3], id, 97 * i) end
    end
  end
  if ends.from and ends.to then
    turn = turn + 1
    local item = THINGS[turn // 6 % 4 + 1]
    tnx.transport.insert(ends.from[1], ends.from[2], ends.from[3], item, 8)
    local r = tnx.transport.send({ from = ends.from, to = ends.to, id = item, amount = 4 })
    if turn % 10 == 0 then print("nl_hook: " .. tostring(r.ok or r.reason)) end
    tnx.transport.extract(ends.to[1], ends.to[2], ends.to[3], item, 64)
  end
end)
