-- Hjelperen til survival_spill_test.gd: legger ved på bålet og setter varmebehovet.
tnx.on("command", function(e)
  local n = {}
  for i, a in ipairs(e.args) do n[i] = tonumber(a) end
  if e.name == "probe_fuel" then
    tnx.log("info", "la på " .. tnx.machines.insert(n[1], n[2], n[3], e.args[4], n[5]))
  elseif e.name == "probe_air" then
    local a, m = tnx.atmosphere.at(n[1], n[2], n[3]), tnx.machines.info(n[4], n[5], n[6])
    tnx.log("info", string.format("luft: rom %s volum %s %.1f grader, ute %s, varme %s kW, tap %s, ildsted %s", tostring(a.room), tostring(a.volume), a.temperature, tostring(a.outdoor_temperature), tostring(a.heat), tostring(a.loss), m and m.state or "nei"))
    local f = tnx.climate.felt("player:1")
    local p = tnx.entities.get("player:1")
    tnx.log("info", string.format("spilleren: føles %.1f, luft %.1f, vind %.1f, våt %.2f, rom %s, står %.1f %.1f %.1f", f.temperature, f.air, f.wind_speed, f.wetness, tostring(f.room), p.x, p.y, p.z))
  elseif e.name == "probe_thirst" then
    tnx.needs.set("player:1", "nordic_survival:thirst", n[1])
  elseif e.name == "probe_cool" then
    tnx.needs.set("player:1", "nordic_survival:cool", n[1])
  elseif e.name == "probe_warmth" then
    tnx.needs.set("player:1", "nordic_survival:warmth", n[1])
  end
end)
