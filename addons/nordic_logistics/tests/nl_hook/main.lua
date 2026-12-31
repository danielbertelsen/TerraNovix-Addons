-- Fills what nl_shoot.gd sets down, and keeps things going through the pipes (x, y and z of the crate and the barrel are in ends).
local L = "nordic_logistics:"
local THINGS = { "base:iron_ingot", "base:coal", "base:gold_ingot", "base:diamond", "base:oak_log", "base:stone", "base:bread", "base:stick",
  "nordic_machines:gear_iron", "nordic_machines:plate_iron", "nordic_machines:wire_copper", "base:glass", "base:grass", "base:apple", "base:leather", "base:copper_ingot" }
local KINDS = { [L .. "drawer_1"] = 1, [L .. "drawer_2"] = 2, [L .. "drawer_4"] = 4, [L .. "barrel"] = 1 }
local todo, n, ends, store, filled = {}, 0, {}, nil, 0
tnx.on("block_changed", function(e)
  if KINDS[e.new] then todo[#todo + 1] = { e.x, e.y, e.z, KINDS[e.new] } end
  if e.new == L .. "storage_controller" then store = { e.x, e.y, e.z } end
  if e.new == L .. "crate" then ends.from = { e.x, e.y, e.z } end
  if e.new == L .. "order_terminal" then ends.to = { e.x, e.y, e.z } end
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
