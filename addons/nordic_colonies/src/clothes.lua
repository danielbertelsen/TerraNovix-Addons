-- Clothes. A piece of clothing is any item with the component tnx:clothing { warmth, rain } (also those of other addons).
-- A citizen wears at most one warm piece and one against rain, taken from the chests of the colony when they freeze or are soaked.
local P = "nordic_colonies:"
local L = {}

tnx.set_components(P .. "wool_coat", { components = { ["tnx:clothing"] = { warmth = 8, rain = 0.2 } } })
tnx.set_components(P .. "rain_cape", { components = { ["tnx:clothing"] = { warmth = 2, rain = 0.8 } } })

function L.of(item)
  local k = tnx.components.get(item)
  return k and k.components and k.components["tnx:clothing"]
end

-- What a citizen has on, as the list climate.felt takes.
function L.wearing(who)
  local out = {}
  for _, item in pairs(who.clothes or {}) do out[#out + 1] = item end
  return out
end

-- The best piece of a kind ("warmth" or "rain") in the chests: { x, y, z, item, from }, or nil. `than`: only one better than this
-- item. A chest is read once and kept in its entry (`items`): the caller hands the same list to everyone in one look, or 200
-- who freeze read 300 chests each.
function L.find(chests, kind, than)
  local best, most = nil, than and (L.of(than) or {})[kind] or 0
  for _, at in ipairs(chests) do
    if not at.items then
      local got = tnx.containers.list(at.x, at.y, at.z)
      at.items = got and got.items or {}
    end
    for item in pairs(at.items) do
      local k = L.of(item)
      if k and (k[kind] or 0) > most then best, most = { x = at.x, y = at.y, z = at.z, item = item, from = at }, k[kind] end
    end
  end
  return best
end

-- Dresses `who` in the best piece of the kind the colony has, as the owner (the land is guarded). True when something was put on.
-- shortcut: the piece comes to them from the chest; they do not walk there
function L.dress(who, kind, chests, owner)
  who.clothes = who.clothes or {}
  local at = L.find(chests, kind, who.clothes[kind])
  if not at then return false end
  local got = tnx.containers.extract(at.x, at.y, at.z, at.item, 1, { as = "player:" .. owner })
  at.from.items[at.item] = (at.from.items[at.item] or 1) > 1 and at.from.items[at.item] - 1 or nil -- what we read of the chest follows
  if not (got and got.ok and got.moved == 1) then return false end
  if who.clothes[kind] then
    tnx.containers.insert(at.x, at.y, at.z, who.clothes[kind], 1, { as = "player:" .. owner })
    at.from.items[who.clothes[kind]] = (at.from.items[who.clothes[kind]] or 0) + 1
  end
  who.clothes[kind] = at.item
  return true
end

return L
