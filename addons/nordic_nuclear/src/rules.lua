-- The physics of the reactor, without the game around it: heat from the layout, afterheat, cooling and temperature.
local M = {
  STEAM_HEAT = 5e5,       -- J in 1 m3 of steam, as in Nordic Power
  WATER_PER_STEAM = .01,  -- m3
  ROD_HEAT = 2e9,         -- J in a fuel rod
  RED = 400, GLOW = 500, LEAK = 600, MELT = 1200,  -- degrees C
}
local ALONE, PER_GRAPHITE, PER_FUEL, MOST = 40e3, 15e3, 5e3, 100e3  -- W per fuel column
local CONTACT, PER_CHANNEL = 1e6, 4e5   -- W the water around the core and one channel can take
local PUMP, NATURAL = 1e6, 2e5          -- W the water carries off with a running pump, and by itself
local HELD = 5                          -- fuel columns one control rod holds
local MASS, LOSS = 3000, 2              -- J/K and W/K per block of room
local AFTERHEAT, AFTERHEAT_TIME = .2, 200
local TRAVEL, DROP = 20, 2              -- seconds for the rods to go all the way, and when they are dropped

-- kinds: { ["x,y,z"] = "fuel" | "graphite" | "rod" | "channel" }. Answers heat[n] = W with n fuel rods, the best places first.
function M.layout(kinds)
  local fuel, rods, channels = {}, 0, 0
  for k, kind in pairs(kinds) do
    if kind == "rod" then rods = rods + 1 elseif kind == "channel" then channels = channels + 1
    elseif kind == "fuel" then
      local x, y, z = k:match("(-?%d+),(-?%d+),(-?%d+)")
      local w = ALONE
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local n = kinds[M.key(x + d[1], y, z + d[2])]
        w = w + (n == "graphite" and PER_GRAPHITE or n == "fuel" and PER_FUEL or 0)
      end
      fuel[#fuel + 1] = math.min(MOST, w)
    end
  end
  table.sort(fuel, function(a, b) return a > b end)
  local heat = { [0] = 0 }
  for i, w in ipairs(fuel) do heat[i] = heat[i - 1] + w end
  return { heat = heat, fuel = #fuel, held = #fuel == 0 and 1 or math.min(1, rods * HELD / #fuel), contact = CONTACT + PER_CHANNEL * channels }
end

function M.key(x, y, z) return ("%d,%d,%d"):format(x, y, z) end

function M.cooling(layout, pumps) return math.min(layout.contact, NATURAL + PUMP * pumps) end

-- One step of dt seconds. s = { temperature, decay, position }; c = { layout, volume, fuel, rods (0-1), scram, cooling, water, room }.
-- Changes s and answers the heat made (W) and the steam boiled (m3).
function M.step(s, c, dt)
  local target = c.scram and 1 or c.rods
  local move = dt / (c.scram and DROP or TRAVEL)
  s.position = s.position + math.max(-move, math.min(move, target - s.position))
  local fission = c.layout.heat[math.min(c.fuel, c.layout.fuel)] * (1 - s.position * c.layout.held) * (1 - AFTERHEAT)
  s.decay = s.decay + (fission * AFTERHEAT / (1 - AFTERHEAT) - s.decay) * dt / AFTERHEAT_TIME
  if s.decay < 100 then s.decay = 0 end
  local heat = fission + s.decay
  local over = s.temperature - 100
  local steam = over <= 0 and 0 or math.max(0, math.min(c.cooling * over / 200 * dt / M.STEAM_HEAT, c.room, c.water / M.WATER_PER_STEAM))
  s.temperature = s.temperature + (heat * dt - steam * M.STEAM_HEAT - LOSS * c.volume * (s.temperature - 20) * dt) / (MASS * c.volume)
  return heat, steam
end

return M
