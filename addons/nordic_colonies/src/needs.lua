-- What the citizens need: food and rest always; warmth, cool and dry clothes when the world option `climate` is on.
-- The game keeps the numbers (tnx.needs, 0 to 100, 100 is well); here is what moves them and what a citizen does about it.
local P = "nordic_colonies:"
local N = {}
N.HUNGER, N.REST, N.COLD, N.HEAT, N.WET = P .. "hunger", P .. "rest", P .. "cold", P .. "heat", P .. "wet"
N.ALL = { N.HUNGER, N.REST, N.COLD, N.HEAT, N.WET }
local LOW = 30
local FREEZING, MILD, HOT, COOL = 5, 10, 28, 24 -- degrees they feel: colder than the first chills, warmer than the second warms again; the same for heat

tnx.register_need({ id = N.HUNGER, decay = 0.06, low = LOW, name_key = "mod.nordic_colonies.need.hunger" }) -- hungry after about twenty minutes
tnx.register_need({ id = N.REST, decay = 0.04, low = LOW, name_key = "mod.nordic_colonies.need.rest" })
for _, id in ipairs({ N.COLD, N.HEAT, N.WET }) do -- moved by the weather (below), not by time
  tnx.register_need({ id = id, decay = 0, low = LOW, name_key = "mod.nordic_colonies.need." .. id:sub(#P + 1) })
end

-- What they eat, how much it fills and what is left of it (the empty bucket): these, the food of Nordic Farming, and what
-- other addons put in the register nordic_colonies:food. Item -> { food, leftover }.
local FOOD = { ["base:bread"] = { food = 45 }, ["base:cooked_meat"] = { food = 60 }, ["base:apple"] = { food = 25 }, ["base:berries"] = { food = 20 },
  ["base:milk_bucket"] = { food = 25, leftover = "base:bucket" }, ["base:raw_meat"] = { food = 15 },
  [P .. "cooked_fish"] = { food = 45 }, [P .. "raw_fish"] = { food = 15 } }
for _, f in ipairs({ "herring", "cod", "salmon", "trout", "pike", "perch" }) do -- fisken fra Nordic Boats (punkt 809), om den er på
  FOOD["nordic_boats:" .. f], FOOD["nordic_boats:cooked_" .. f] = { food = 15 }, { food = 45 }
end
local FILLS, LEAST = 7.5, 15 -- from the hunger food stills for a player to ours, as above: bread 6 -> 45, raw meat 2 -> 15
function N.food()
  local out = {}
  for item, f in pairs(FOOD) do out[item] = f end
  for _, e in ipairs(tnx.extensions.list("nordic_farming:food")) do
    out[e.data.item] = { food = math.max(LEAST, e.data.food * FILLS), leftover = e.data.leftover }
  end
  for _, e in ipairs(tnx.extensions.list("nordic_colonies:food")) do out[e.data.item] = e.data end
  return out
end

function N.climate() return tnx.settings.get("climate") ~= false end

-- The needs of a figure that is made (again): what they were when it was taken away.
function N.give(ref, who)
  for _, id in ipairs(N.ALL) do tnx.needs.set(ref, id, who.needs and who.needs[id] or 100) end
end

function N.keep(ref, who) who.needs = tnx.needs.list(ref) end

function N.low(ref, id) return (tnx.needs.get(ref, id) or 100) <= LOW end

-- The worst need of someone kept in the colony (for the list of the town hall), or nil when all is well.
function N.worst(who)
  local worst, at = nil, LOW
  for _, id in ipairs(N.ALL) do
    local v = who.needs and who.needs[id]
    if v and v <= at and (N.climate() or id == N.HUNGER or id == N.REST) then worst, at = id, v end
  end
  return worst and worst:sub(#P + 1)
end

-- Whether someone kept in the colony is hungry, and whether they lack anything else (each on its own: one who starves and
-- freezes lacks both).
function N.lacks(who)
  local hungry, other = false, false
  for _, id in ipairs(N.ALL) do
    local v = who.needs and who.needs[id]
    if v and v <= LOW then
      if id == N.HUNGER then hungry = true elseif id == N.REST or N.climate() then other = true end
    end
  end
  return hungry, other
end

-- A storm is on its way or blows now: everyone goes home (the game warns about a minute before).
local warned = false
tnx.on("weather_warning", function() warned = true end)
function N.storm()
  local w = tnx.weather.get()
  local on = w and w.type == "base:storm"
  if on then warned = false end
  return on or warned
end

-- One tick (`dt` seconds) of weather and sleep for a figure. `in_bed`: at the bed at night. `wearing`: the clothes they have on.
-- The game knows what they feel (climate.felt): the air where they stand (also in a room), the wind, how wet they are, their clothes.
function N.step(ref, dt, in_bed, wearing)
  if in_bed then tnx.needs.add(ref, N.REST, 0.5 * dt) end
  if not N.climate() then return end
  local f = tnx.climate.felt(ref, { wearing = wearing })
  if not f then return end
  local t = f.temperature
  tnx.needs.set(ref, N.WET, 100 - 100 * (f.wetness or 0))
  tnx.needs.add(ref, N.COLD, t < FREEZING and -(FREEZING - t) * 0.08 * dt or t >= MILD and 1.5 * dt or 0)
  tnx.needs.add(ref, N.HEAT, t > HOT and -(t - HOT) * 0.1 * dt or t <= COOL and 1.5 * dt or 0)
end

-- Freezing, too warm, or a storm: they want to be under their own roof. Clothes keep them out longer. Rain alone sends nobody
-- home (they would get nothing done in a wet week): being wet makes them colder, and the cold does.
function N.wants_home(ref)
  return N.climate() and (N.low(ref, N.COLD) or N.low(ref, N.HEAT) or N.storm())
end

return N
