-- The test sets down a block, and the citizens get a need: glass = hungry once, sand = cold for as long as it lies there,
-- obsidian = hungry and cold for as long as it lies there.
local cold, hungry = false, false
local function each(need, value)
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, 16) == "nordic_colonies:" then tnx.needs.set("npc:" .. n.id, "nordic_colonies:" .. need, value) end
  end
end
tnx.on("block_changed", function(e)
  if e.new == "base:glass" then each("hunger", 10) end
  if e.new == "base:sand" then cold = true elseif e.old == "base:sand" then cold = false end
  if e.new == "base:obsidian" then cold, hungry = true, true elseif e.old == "base:obsidian" then cold, hungry = false, false end
  if e.new == "base:coal_ore" then tnx.weather.set("base:storm") elseif e.old == "base:coal_ore" then tnx.weather.set("base:clear") end
end)
tnx.on("world_started", function() tnx.timers.every(1, "nc_hook:cold") end)
tnx.on("timer", function(e)
  if e.name ~= "nc_hook:cold" then return end
  if cold then each("cold", 5) end
  if hungry then each("hunger", 5) end
end)
local workers = {} -- those who have taken a job stay rested and fed: the tests are about the work
tnx.on("timer", function(e)
  if e.name ~= "nc_hook:cold" then return end
  for ref in pairs(workers) do
    if tnx.npcs.get(ref:sub(5)) then
      for _, need in ipairs({ "rest", "hunger" }) do tnx.needs.set(ref, "nordic_colonies:" .. need, 100) end
    end
  end
end)
-- The build test: what the builder lacks is put in the chests that were set down, so that it must fetch it there.
local chests = {}
tnx.on("block_changed", function(e) if e.new:sub(1, 10) == "base:chest" and e.player ~= 0 then chests[#chests + 1] = { e.x, e.y, e.z } end end)
tnx.on("npc_needs_material", function(e)
  local as = { as = "player:" .. tnx.players.list()[1].id }
  for item, n in pairs(e.missing or {}) do
    local lack = n
    for _, c in ipairs(chests) do lack = lack - (tnx.containers.count(c[1], c[2], c[3], item).count or 0) end
    for _, c in ipairs(chests) do
      if lack > 0 then lack = tnx.containers.insert(c[1], c[2], c[3], item, lack, as).left or 0 end
    end
    print("nc_hook: needs " .. tostring(e.item) .. " missing " .. item .. "=" .. n .. (lack > 0 and " NO ROOM for " .. lack or ""))
  end
end)
tnx.on("job_posted", function(e) print("nc_hook: job " .. tostring(e.job) .. " " .. tostring(e.board) .. " " .. tostring(e.kind)) end)
tnx.on("job_claimed", function(e)
  print("nc_hook: claimed " .. tostring(e.job) .. " " .. tostring(e.worker))
  -- three levels in one go is more than a day's work: the tests are about the building, so the worker starts each job rested and fed
  workers[e.worker] = true
end)
tnx.on("job_released", function(e)
  local s = ""
  for k, v in pairs(tnx.needs.list(e.worker) or {}) do s = s .. " " .. k:sub(17) .. "=" .. math.floor(v) end
  print("nc_hook: released " .. tostring(e.job) .. " " .. tostring(e.reason) .. s .. " hour=" .. tostring(tnx.calendar.get().hour))
end)
-- The mine test: clay set down while a build is going on turns to gold when the order is done.
local built
tnx.on("block_changed", function(e) if e.new == "base:clay" then built = { e.x, e.y, e.z } end end)
tnx.on("job_done", function() if built then tnx.world.set_block(built[1], built[2], built[3], "base:gold_ore") end end)
-- A diamond ore set down turns to gold when a room the game follows is sealed.
tnx.on("block_changed", function(e)
  if e.new ~= "base:diamond_ore" then return end
  local sealed, rooms = 0, tnx.rooms.list() or {}
  for _, r in ipairs(rooms) do if r.sealed then sealed = sealed + 1 end end
  print("nc_hook: rooms " .. #rooms .. " sealed " .. sealed)
  if sealed > 0 then tnx.world.set_block(e.x, e.y, e.z, "base:gold_ore") end
end)
tnx.on("job_done", function(e) print("nc_hook: done " .. tostring(e.job) .. " left " .. tostring(e.left)) end)
-- The machine test: a crusher of "another addon", named as a workplace so that the courier of the colony serves it.
tnx.register_block({ id = "nc_hook:crusher", shape = "cube", hardness = 1.0, color = "#7a6a9a" })
tnx.register_machine({ id = "nc_hook:crusher", block = "nc_hook:crusher",
  buffers = { ["base:stone"] = { capacity = 8, port = "in" }, ["base:sand"] = { capacity = 8, port = "out" } } })
tnx.register_machine_recipe({ id = "nc_hook:crush", machine = "nc_hook:crusher", time = 1, inputs = { ["base:stone"] = 1 }, outputs = { ["base:sand"] = 1 } })
print("nc_hook: workplace " .. tostring(tnx.extend("nordic_colonies:workplace", "nc_hook:crusher", { block = "nc_hook:crusher", input = { "base:stone" }, output = "base:sand" })))
tnx.on("npc_step_failed", function(e)
  local s = ""
  for k, v in pairs(e) do s = s .. " " .. tostring(k) .. "=" .. tostring(v) end
  print("nc_hook: step failed" .. s)
end)
for _, ev in ipairs({ "npc_arrived", "npc_stuck", "npc_waiting", "npc_build_started", "npc_build_done" }) do
  tnx.on(ev, function(e)
    local n = tnx.npcs.get and tnx.npcs.get(e.id) or {}
    print("nc_hook: " .. ev .. " " .. tostring(e.id) .. " " .. tostring(e.reason or "") .. " at " .. math.floor(n.x or 0) .. "," .. math.floor(n.y or 0) .. "," .. math.floor(n.z or 0)
      .. " phase " .. tostring(((tnx.goals.get("npc:" .. e.id) or {}).act or {}).phase))
  end)
end
tnx.on("npc_step_failed", function(e)
  for _, n in ipairs(tnx.npcs.list()) do print("nc_hook:   who " .. n.id .. " " .. n.x .. "," .. n.y .. "," .. n.z .. " " .. tostring(n.state)) end
end)
-- The guard test: iron ore set down brings a robber of a raid on colony 1 (the block turns to copper ore when he stands there,
-- and to gold ore when he is struck down).
local mark
tnx.on("block_changed", function(e)
  if e.new ~= "base:iron_ore" then return end
  mark = { e.x, e.y, e.z }
  tnx.mobs.spawn("nordic_colonies:robber", e.x + 0.5, e.y + 1, e.z + 0.5, { data = { raid = 1 } })
end)
tnx.on("mob_spawned", function(e)
  if e.id == "nordic_colonies:robber" and mark then tnx.world.set_block(mark[1], mark[2], mark[3], "base:copper_ore") end
end)
tnx.on("mob_killed", function(e)
  print("nc_hook: killed " .. tostring(e.id) .. " by " .. tostring(e.attacker_id))
  if e.id == "nordic_colonies:robber" and mark then tnx.world.set_block(mark[1], mark[2], mark[3], "base:gold_ore") end
end)
tnx.on("mob_attack_ended", function(e) print("nc_hook: attack ended " .. tostring(e.id) .. " " .. tostring(e.target) .. " " .. tostring(e.reason)) end)
-- The storage test: a drawer from Nordic Logistics gets bread in it.
tnx.on("block_changed", function(e)
  if e.new ~= "nordic_logistics:drawer_1" then return end
  local r = tnx.containers.insert(e.x, e.y, e.z, "base:bread", 3, { as = "player:" .. tnx.players.list()[1].id })
  print("nc_hook: bread in the drawer " .. tostring(r.moved or r.reason))
end)
