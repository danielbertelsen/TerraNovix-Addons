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
