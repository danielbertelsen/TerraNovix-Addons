-- What a core at 1200 degrees leaves behind, by the world option: only lost fuel, a molten core in a poisoned hall, or that and a crater.
local reactor = require("reactor")
local P = "nordic_nuclear:"
local CORIUM, GAS = P .. "corium", P .. "fallout"
local M = { GAS = GAS }

tnx.register_fluid({ id = GAS, phase = "gas", density = 2.4, color = "#9ab04a" })
-- The gas that leaks out of the hall drifts with the wind. 1 unit is 1 unit of radiation an hour.
tnx.register_pollutant({ id = P .. "dust", air_minutes = 20, ground_minutes = 180, gas = GAS, per_nm3 = 25, radiation = 1 })

-- The same reactor always breaks the same way.
local function part(p, share) return (p.x * 73 + p.y * 179 + p.z * 283) % 100 < share * 100 end

-- A closed hall around the shell keeps the gas in, and its walls hold back the radiation. In the open it spreads over the land.
local function hall(r)
  local x, y, z = (r.min.x + r.max.x) // 2, r.min.y + 1, (r.min.z + r.max.z) // 2
  for _, c in ipairs({ { r.min.x - 2, y, z }, { r.max.x + 2, y, z }, { x, y, r.min.z - 2 }, { x, y, r.max.z + 2 }, { x, r.max.y + 2, z } }) do
    local room = tnx.rooms.at(c[1], c[2], c[3])
    if room and room.sealed then return { x = c[1], y = c[2], z = c[3] } end
  end
end

local function zone(p)
  local id = ("zone_%d_%d_%d"):format(p.x, p.y, p.z):gsub("-", "m")
  tnx.climate.add_source(id, p.x + .5, p.y + .5, p.z + .5, { radiation = 500, radius = 32, flat = true, seconds = 1200, save = true })
end

local function rubble(r)
  local a, b = r.min, r.max
  for x = a.x - 1, b.x + 1 do
    for y = a.y - 1, b.y + 1 do
      for z = a.z - 1, b.z + 1 do
        local p = { x = x, y = y, z = z }
        local id = tnx.world.get_block(p)
        local kind = reactor.KINDS[id]
        if kind then tnx.world.set_block(p, (kind == "fuel" and y <= a.y + 1 or y == a.y) and CORIUM or "base:air")
        elseif reactor.TYPES[id] then tnx.world.set_block(p, CORIUM)
        elseif id and id:find(P, 1, true) == 1 and id ~= CORIUM then
          if y > a.y - 1 and part(p, .4) then tnx.world.set_block(p, "base:air")
          elseif id ~= reactor.WALLS[0] and id:find("reactor_wall", 1, true) then tnx.world.set_block(p, reactor.WALLS[0]) end
        end
      end
    end
  end
end

reactor.on_melt = function(r, s)
  local how = tnx.settings.get("meltdown")
  tnx.machines.drain(r.pos)
  if how == "none" then
    s.temperature, s.decay, s.scram, s.burned = 500, 0, true, 0
    tnx.components.set_block(r.pos, reactor.STATE, s)
    return
  end
  reactor.tell(r, "melted")
  reactor.sound(r, "alarm")
  reactor.forget(r)
  local mid = { x = (r.min.x + r.max.x) // 2, y = (r.min.y + r.max.y) // 2, z = (r.min.z + r.max.z) // 2 }
  local inside = how == "reactor" and hall(r)
  if inside then
    tnx.timers.after(1, "gas", inside)  -- the holes in the shell make one new room of the hall and the core
  else
    zone(mid)
  end
  rubble(r)
  tnx.fx.play(mid, { effect = "smoke", amount = 64, color = "#5a5a48", speed = 6, spread = 60, size = 1.5 })
  if how == "explosion" then
    tnx.world.explode(mid, math.max(8, r.max.x - r.min.x + 5), { tag = "meltdown" })
    tnx.timers.after(5, "corium", mid)
  end
end

-- The blast empties the crater, so what is left of the core lies on its floor.
tnx.on("timer", function(e)
  if e.name == "gas" then
    tnx.rooms.rescan(e.data.x, e.data.y, e.data.z)
    tnx.timers.after(1, "gas_in", e.data)  -- a new room has no air of its own until the next step
  elseif e.name == "gas_in" then
    local room = tnx.rooms.at(e.data.x, e.data.y, e.data.z)
    if room then tnx.atmosphere.add(room.id, GAS, room.volume * .05) else zone(e.data) end  -- about 5 kPa
  end
  if e.name ~= "corium" then return end
  local c = e.data
  for i = 0, 11 do
    local x, z = c.x + (i * 5) % 7 - 3, c.z + (i * 3) % 8 - 4
    local hit = tnx.world.raycast(x + .5, c.y + .5, z + .5, 0, -1, 0, { max = 32 })
    if hit then tnx.world.set_block({ x = x, y = hit.y + 1, z = z }, CORIUM) end
  end
end)

local function start()
  if tnx.settings.get("meltdown") ~= "reactor" then return end
  tnx.rooms.enable({ detect = "building" })
  tnx.atmosphere.enable({ heat_capacity = .7 })  -- the same as Nordic Survival asks for
end
tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)

return M
