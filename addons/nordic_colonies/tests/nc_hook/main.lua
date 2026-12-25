-- The test sets down a block, and the citizens get a need: glass = hungry once, sand = cold for as long as it lies there.
local cold = false
local function each(need, value)
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, 16) == "nordic_colonies:" then tnx.needs.set("npc:" .. n.id, "nordic_colonies:" .. need, value) end
  end
end
tnx.on("block_changed", function(e)
  if e.new == "base:glass" then each("hunger", 10) end
  if e.new == "base:sand" then cold = true elseif e.old == "base:sand" then cold = false end
end)
tnx.on("world_started", function() tnx.timers.every(1, "nc_hook:cold") end)
tnx.on("timer", function(e) if e.name == "nc_hook:cold" and cold then each("cold", 5) end end)
-- The build test: what the builder lacks is put in the last chest that was set down, so that it must fetch it there.
local chest
tnx.on("block_changed", function(e) if e.new:sub(1, 10) == "base:chest" then chest = { e.x, e.y, e.z } end end)
tnx.on("npc_needs_material", function(e)
  if not chest then return end
  for item, n in pairs(e.missing or {}) do
    local have = tnx.containers.count(chest[1], chest[2], chest[3], item)
    if (have.count or 0) < n then
      local r = tnx.containers.insert(chest[1], chest[2], chest[3], item, n - (have.count or 0), { as = "player:" .. tnx.players.list()[1].id })
      print("nc_hook: " .. item .. " x" .. n .. " ok=" .. tostring(r.ok) .. " left=" .. tostring(r.left))
    end
  end
end)
tnx.on("job_posted", function(e) print("nc_hook: job " .. tostring(e.job) .. " " .. tostring(e.board) .. " " .. tostring(e.kind)) end)
tnx.on("job_claimed", function(e) print("nc_hook: claimed " .. tostring(e.job) .. " " .. tostring(e.worker)) end)
tnx.on("job_released", function(e) print("nc_hook: released " .. tostring(e.job) .. " " .. tostring(e.reason)) end)
tnx.on("job_done", function(e) print("nc_hook: done " .. tostring(e.job) .. " left " .. tostring(e.left)) end)
