-- The registers other addons can add to without requiring this one (optional_depends nordic_enemies + tnx.extend), and the
-- readers of them. See the guide and CHANGELOG.
local P = "nordic_enemies:"
local R = {}

tnx.register_extension_point({ id = P .. "place", description = "Who lives where a structure has a lair marker with this name",
  fields = { marker = "string", enemies = "table", mod = "string?", count = "table?", night = "boolean?", days = "number?", chance = "number?" } })
tnx.register_extension_point({ id = P .. "wild", description = "An enemy that comes by itself in the wild (habitat alone needs no entry)",
  fields = { mob = "string", biomes = "table?", time = "string?", underground = "boolean?", min_distance = "number?",
    weather = "string?", season = "string?", weight = "number?" } })
tnx.register_extension_point({ id = P .. "horde", description = "An enemy that can take part in the hordes",
  fields = { mob = "string", from_day = "number?", weight = "number?", damage = "number?", range = "number?", cooldown = "number?" } })
tnx.register_extension_point({ id = P .. "hordes", description = "Turns the hordes on (world option hordes = auto): days between two hordes",
  fields = { every = "number" } })
tnx.register_extension_point({ id = P .. "raid", description = "A village the robbers can raid: the structure in its middle, and how the ids of its NPCs start",
  fields = { structure = "string", people = "string" } })

local function list(point)
  local out = {}
  for _, e in ipairs(tnx.extensions.list(P .. point)) do out[#out + 1] = e.data end
  return out
end

R.places = function() return list("place") end
R.wild = function() return list("wild") end
R.horde = function() return list("horde") end
R.raid = function() return list("raid") end

-- The days between hordes, or nil = no hordes. The world option wins; `auto` is off until an addon turns them on.
function R.every()
  local how = tnx.settings.get("hordes") or "auto"
  if how == "never" then return nil end
  if how == "rare" then return 8 end
  if how == "often" then return 3 end
  local best
  for _, h in ipairs(list("hordes")) do
    if h.every >= 1 and (not best or h.every < best) then best = math.floor(h.every) end
  end
  return best
end

return R
