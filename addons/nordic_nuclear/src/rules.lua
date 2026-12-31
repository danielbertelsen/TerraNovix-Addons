-- The physics of the reactor, without the game around it: heat from the layout, afterheat, cooling and temperature.
local M = {
  STEAM_HEAT = 5e5,       -- J in 1 m3 of steam, as in Nordic Power
  WATER_PER_STEAM = .01,  -- m3
  HOT_HEAT = 5e7,         -- J that 1 m3 of hot pressurised water gives off in a steam generator
  RED = 400, GLOW = 500, LEAK = 600, MELT = 1200,  -- degrees C
}
-- W per fuel column: alone, for each neighbour that slows the neutrons down, for each fuel column beside it, and at most
local GRAPHITE = { moderator = "graphite", alone = 40e3, per = 15e3, fuel = 5e3, most = 100e3 }
local LIGHT_WATER = { moderator = "channel", alone = 40e3, per = 38e3, fuel = 5e3, most = 160e3 }
local CONTACT, PER_CHANNEL = 1e6, 4e5   -- W the water around the core and one channel can take
local PUMP, NATURAL = 1e6, 2e5          -- W the water carries off with a running pump, and by itself
local HELD = 5                          -- fuel columns one control rod holds
local MASS, LOSS = 3000, 2              -- J/K and W/K per block of room; a core full of water under pressure holds two and a half times as much
local HOT, DEAD = 300, 450              -- degrees where the water starts to slow the neutrons down less, and where it no longer does
local AFTERHEAT, AFTERHEAT_TIME = .2, 200
local TRAVEL, DROP = 20, 2              -- seconds for the rods to go all the way, and when they are dropped

-- kinds: { ["x,y,z"] = "fuel" | "graphite" | "rod" | "channel" }. Answers heat[n] = W with n fuel rods, the best places first.
function M.layout(kinds, water)
  local by = water and LIGHT_WATER or GRAPHITE
  local fuel, rods, channels = {}, 0, 0
  for k, kind in pairs(kinds) do
    if kind == "rod" then rods = rods + 1 elseif kind == "channel" then channels = channels + 1
    elseif kind == "fuel" then
      local x, y, z = k:match("(-?%d+),(-?%d+),(-?%d+)")
      local w = by.alone
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local n = kinds[M.key(x + d[1], y, z + d[2])]
        w = w + (n == by.moderator and by.per or n == "fuel" and by.fuel or 0)
      end
      fuel[#fuel + 1] = math.min(by.most, w)
    end
  end
  table.sort(fuel, function(a, b) return a > b end)
  local heat = { [0] = 0 }
  for i, w in ipairs(fuel) do heat[i] = heat[i - 1] + w end
  return { heat = heat, fuel = #fuel, held = #fuel == 0 and 1 or math.min(1, rods * HELD / #fuel), contact = CONTACT + PER_CHANNEL * channels, light_water = water }
end

function M.key(x, y, z) return ("%d,%d,%d"):format(x, y, z) end

function M.cooling(layout, pumps) return math.min(layout.contact, NATURAL + PUMP * pumps) end

-- One step of dt seconds. s = { temperature, decay, position }; c = { layout, volume, fuel, rods (0-1), scram, cooling, water, room }.
-- room and the answer are in m3 of steam, or of hot water from a water reactor (layout.light_water). That one cools and slows down its own
-- core with the same water: too hot or too dry and the chain reaction fades, but the afterheat stays.
-- Changes s and answers the heat made (W) and the steam or hot water made (m3).
function M.step(s, c, dt)
  local target = c.scram and 1 or c.rods
  local move = dt / (c.scram and DROP or TRAVEL)
  s.position = s.position + math.max(-move, math.min(move, target - s.position))
  local fission = c.layout.heat[math.min(c.fuel, c.layout.fuel)] * (1 - s.position * c.layout.held) * (1 - AFTERHEAT)
  local mass, per_m3, water_per_m3 = MASS, M.STEAM_HEAT, M.WATER_PER_STEAM
  if c.layout.light_water then
    mass, per_m3, water_per_m3 = MASS * 2.5, M.HOT_HEAT, 1
    fission = c.water < 1 and 0 or fission * math.max(0, math.min(1, (DEAD - s.temperature) / (DEAD - HOT)))
  end
  s.decay = s.decay + (fission * AFTERHEAT / (1 - AFTERHEAT) - s.decay) * dt / AFTERHEAT_TIME
  if s.decay < 100 then s.decay = 0 end
  local heat = fission + s.decay
  local over = s.temperature - 100
  local made = over <= 0 and 0 or math.max(0, math.min(c.cooling * over / 200 * dt / per_m3, c.room, c.water / water_per_m3))
  s.temperature = s.temperature + (heat * dt - made * per_m3 - LOSS * c.volume * (s.temperature - 20) * dt) / (mass * c.volume)
  return heat, made
end

return M
