-- Sier hvor de nærmeste landsbyene ligger, så benchmarken kan sette en spiller i hver (scener.py «server»).
local said
tnx.on("world_started", function() tnx.timers.every(3, "bench_hook:find") end)
tnx.on("timer", function(e)
  if e.name ~= "bench_hook:find" or said then return end
  said = true
  for _, v in ipairs(tnx.structures.find(0, 0, 4096, { id = "nordic_villages:well_square", limit = 16, pieces = false })) do
    print("BENCH_VILLAGE " .. v.x .. " " .. v.y .. " " .. v.z)
  end
end)

-- En strømkilde uten brensel, så benchmarken kan måle nettet og ikke mating av generatorer.
tnx.register_block({ id = "bench_hook:source", color = "#ffdd33" })
tnx.register_grid_node({ block = "bench_hook:source", resource = "tnx:power", role = "source", voltage = 230, rate = 1000000 })
