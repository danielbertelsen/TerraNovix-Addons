-- The hum of motors, generators, transformers and gearboxes (punkt 780). They are converters without a machine state, so one
-- looped effect each follows what goes through them. The game plays only the nearest loops; we keep at most MAX effects.
local MAX = 24
local GEARBOX = "nordic_power:gearbox"
local playing = {} -- position -> slot

local function refresh()
  local wanted, count = {}, 0
  for _, c in ipairs(tnx.grid.converters({ mod = "nordic_power" })) do
    if count < MAX and math.max(c.input or 0, c.output or 0) > 1 then
      wanted[c.x .. "," .. c.y .. "," .. c.z .. "," .. (c.frame or 0)] = c
      count = count + 1
    end
  end
  local used = {}
  for key, slot in pairs(playing) do
    if wanted[key] then used[slot] = true else tnx.fx.remove("hum_" .. slot); playing[key] = nil end
  end
  local slot = 1
  for key, c in pairs(wanted) do
    if not playing[key] then
      while used[slot] do slot = slot + 1 end
      local sound = c.id == GEARBOX and "gears" or c.id:find("transformer", 1, true) and "transformer" or "hum"
      local applied = tnx.fx.set("hum_" .. slot, { x = c.x, y = c.y, z = c.z, frame = c.frame },
        { sound = "nordic_power:" .. sound, range = 24 })
      if applied then playing[key], used[slot] = slot, true end
    end
  end
end

tnx.on("world_started", function()
  playing = {}
  tnx.timers.every(1, "hum")
end)
tnx.on("timer", function(e) if e.name == "hum" then refresh() end end)
