-- Det gruvevognene og togene har felles om spor: finne spor nær et punkt, ta dem opp, og stillingen til en sporveksel.
local T = { MOD = "nordic_rails" }

-- Boksen rundt hvert av våre spor, så `near` slipper å måle mot alle. Et spor som deles, beholder id-en og blir bare kortere: boksen
-- dekker det ennå. Spor en annen addon har lagt, kan den legge om under samme id, så de leses hver gang.
local boxes = {}
local function box(id)
  if boxes[id] then return boxes[id] end
  local c = tnx.curves.get(id)
  if c.mod ~= T.MOD then return { profile = c.profile, x1 = -math.huge, x2 = math.huge, z1 = -math.huge, z2 = math.huge } end
  local b = { profile = c.profile, x1 = math.huge, x2 = -math.huge, z1 = math.huge, z2 = -math.huge }
  for i = 0, math.ceil(c.length / 4) do
    local p = tnx.curves.at(id, math.min(c.length, i * 4))
    b.x1, b.x2, b.z1, b.z2 = math.min(b.x1, p.x - 2), math.max(b.x2, p.x + 2), math.min(b.z1, p.z - 2), math.max(b.z2, p.z + 2)
  end
  boxes[id] = b
  return b
end

-- Sporene med profilen `profile` innen `range` blokker fra punktet: { id, off, distance }, nærmeste først. `mod`: bare dem den
-- addonen har lagt (en verden kan ha tusenvis av andre kurver).
function T.near(profile, x, y, z, range, mod)
  local out = {}
  for _, id in ipairs(tnx.curves.list(mod)) do
    local b = box(id)
    local n = b.profile == profile and x > b.x1 - range and x < b.x2 + range and z > b.z1 - range and z < b.z2 + range
      and tnx.curves.nearest(id, x, y, z)
    if n and n.off <= range then out[#out + 1] = { id = id, off = n.off, distance = n.distance } end
  end
  table.sort(out, function(a, b) return a.off < b.off end)
  return out
end

-- Et spor som er lagt om under samme id.
function T.forget(id) boxes[id] = nil end

-- Tar opp sporet og gir skinnene tilbake (1 per 2 blokker, som `cost` i skinnetengene). False når det ikke gikk.
function T.lift(player, id, item)
  local length = tnx.curves.get(id).length
  if not tnx.curves.remove(id).ok then return false end
  boxes[id] = nil
  tnx.inventory.give(player, item, math.ceil(length * 0.5))
  return true
end

-- Sporvekselen i punktet `p` ({ x, y, z }): går den til avgreningen?
local function key(p) return string.format("sw:%d:%d:%d", math.floor(p.x), math.floor(p.y), math.floor(p.z)) end
function T.branch(p) return tnx.data.get(key(p)) == "branch" end
function T.set_branch(p, on) tnx.data.set(key(p), on and "branch" or "straight") end

-- Koblingene til et kjøretøy etter navn (front, rear, b1, ...).
function T.links(id)
  local out = {}
  for _, c in ipairs(tnx.subgrids.couplers(id) or {}) do out[c.name] = c end
  return out
end

return T
