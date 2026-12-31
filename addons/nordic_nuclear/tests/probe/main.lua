-- Hjelperen til nuclear_spill_test.gd: fyller reaktoren og setter tilstanden.
local STATE = "nordic_nuclear:reactor"
tnx.on("command", function(e)
  if e.name ~= "probe" then return end
  local pos = { x = tonumber(e.args[1]), y = tonumber(e.args[2]), z = tonumber(e.args[3]) }
  local what, n = e.args[4], tonumber(e.args[5])
  if what == "fill" then
    local rod = tnx.world.get_block(pos) == "nordic_nuclear:reactor_control" and "fuel_rod" or "enriched_fuel_rod"
    if tnx.machines.info(pos).buffers["nordic_nuclear:" .. rod] then tnx.machines.insert(pos, "nordic_nuclear:" .. rod, 200) end
    tnx.machines.insert(pos, "tnx:water", 200)
    return
  end
  if what == "pipe" then return tnx.world.set_block(pos, "nordic_logistics:fluid_pipe") end  -- through the addon, so it joins the next one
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
