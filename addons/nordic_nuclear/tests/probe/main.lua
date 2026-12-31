-- Hjelperen til nuclear_spill_test.gd: fyller reaktoren og setter tilstanden.
local STATE = "nordic_nuclear:reactor"
tnx.on("command", function(e)
  if e.name ~= "probe" then return end
  local pos = { x = tonumber(e.args[1]), y = tonumber(e.args[2]), z = tonumber(e.args[3]) }
  local what, n = e.args[4], tonumber(e.args[5])
  if what == "fill" then
    tnx.machines.insert(pos, "nordic_nuclear:fuel_rod", 200)
    tnx.machines.insert(pos, "tnx:water", 200)
    return
  end
  if what == "spent" then return tnx.machines.insert(pos, "nordic_nuclear:spent_fuel_rod", n) end
  if what == "chest" then return tnx.containers.insert(pos, "nordic_nuclear:spent_fuel_rod", n) end
  if what:find("stråler") then
    local now = tnx.climate.radiation(pos.x, pos.y + 1, pos.z)
    local ok = what == "stråler over" and now > n or what == "stråler under" and now < n
    return tnx.log("info", ("  %s %s %d: %.0f"):format(ok and "ok  " or "FEIL", what, n, now))
  end
  local s = tnx.components.get_block(pos, STATE)
  s[what] = n
  tnx.components.set_block(pos, STATE, s)
end)
