-- Who else may build and open chests on the land (punkt 909): the owner gives them the role "member" in the colony's area, and
-- takes it back. c.friends: { [id as text] = name }, so that a friend who is not in the world is still shown.
local M = "mod.nordic_colonies."
local colony = require("colony")
local F = {}
local MOST = 64 -- the members one area can have

-- The players in the world: id -> name.
local function online()
  local names = {}
  for _, p in ipairs(tnx.players.list()) do names[p.id] = p.name or tostring(p.id) end
  return names
end

-- The rows of the list in the town hall: every friend, and everyone else who is here.
function F.rows(c)
  local here, ids, friends = online(), {}, c.friends or {}
  for key in pairs(friends) do ids[#ids + 1] = tonumber(key) end
  for id in pairs(here) do
    if id ~= c.owner and not friends[tostring(id)] then ids[#ids + 1] = id end
  end
  table.sort(ids)
  local rows = {}
  for i, id in ipairs(ids) do
    local key = tostring(id)
    rows[i] = { id = key, text = M .. "friend", args = { name = here[id] or friends[key] }, note = M .. (friends[key] and "friend_yes" or "friend_no"), enabled = true }
  end
  return rows
end

-- The owner pressed a row: gives the leave, or takes it back.
function F.toggle(c, row)
  local id = math.tointeger(tonumber(row))
  if not id or id == c.owner then return end
  local friends, key, here = c.friends or {}, tostring(id), online()
  local give = not friends[key]
  if give then
    local count = 0
    for _ in pairs(friends) do count = count + 1 end
    if not here[id] or count >= MOST then return end
  end
  tnx.areas.set_role(c.area, "player:" .. id, give and "member" or nil)
  friends[key] = give and here[id] or nil
  c.friends = next(friends) and friends or nil
  colony.save(c)
  if here[id] then tnx.players.message(id, M .. (give and "friend_given" or "friend_taken"), { name = here[c.owner] or "?" }) end
end

return F
