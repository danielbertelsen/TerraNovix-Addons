-- The pollutants, and how bad a place is. With the strength 1 a source of 100 a minute gives about 130 next to it in ordinary wind and 40 sixty
-- blocks away, less in a forest, twice as much in still weather.
local P = "nordic_environment:"
local M = { SOOT = P .. "soot", SOUR = P .. "sour_gas", DUST = P .. "dust" }
local STRENGTH = { off = 0, mild = .5, normal = 1, strict = 2 }
M.LEVELS = { 20, 60, 120, 240 }  -- soot and sour gas in the air together: noticed, dirty, unhealthy, toxic
M.BAD_WATER = 60                 -- sour gas in the ground from here: the water cannot be drunk raw

-- Plants and new animals: slower from the second level, nothing at the fourth. Nothing that grows is taken away.
local range = { from = M.LEVELS[2], stop = M.LEVELS[4] }
-- What it looks like: a little haze from the first level, plants from the second, and the water where it is bad.
local function look(from, color) return { from = from, full = M.LEVELS[4], color = color } end
tnx.register_pollutant({ id = M.SOOT, air_minutes = 10, ground_minutes = 20, growth = range, spawn = range,
  look = { haze = look(M.LEVELS[1], "#6a6258"), plants = look(M.LEVELS[2], "#7d6038") } })
tnx.register_pollutant({ id = M.SOUR, air_minutes = 10, ground_minutes = 40, growth = range, spawn = range,
  look = { haze = look(M.LEVELS[1], "#8c8a50"), plants = look(M.LEVELS[2], "#9a8238"), water = look(M.BAD_WATER, "#7f8a2c") } })
M.kinds = { M.SOOT, M.SOUR }
if tnx.mods.is_loaded("nordic_nuclear") then
  -- The gas of a meltdown in a hall leaks out through doors and holes, and drifts with the wind. 1 unit is 1 unit of radiation an hour.
  tnx.register_pollutant({ id = M.DUST, air_minutes = 20, ground_minutes = 180, gas = "nordic_nuclear:fallout", per_nm3 = 25 })
  M.kinds[3] = M.DUST
end

function M.dirt(there) return there.air[M.SOOT] + there.air[M.SOUR] end
function M.level(there)
  local n = M.dirt(there)
  for i = #M.LEVELS, 1, -1 do if n >= M.LEVELS[i] then return i end end
  return 0
end

function M.on() return M.strength > 0 end
M.strength = 0
local function start()
  M.strength = STRENGTH[tnx.settings.get("strength")] or STRENGTH.mild
  for _, id in ipairs(M.kinds) do tnx.pollution.configure(id, { strength = M.strength }) end
  if M.on() then tnx.rooms.enable({ detect = "building" }) end  -- a tight house keeps the air clean
end
tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)

return M
