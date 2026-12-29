-- Ruta: ÉN bane per vogn, satt sammen av skinnene den står på og de den skal inn på. Kjernen bremser mot enden av en bane,
-- så fikk hver skinne sin egen, stoppet vogna nesten i hver skjøt. Banen lages på nytt under samme id lenge før den tar
-- slutt (kjernen beholder da farten), og den ender bare der skinnene ender.
local M = "nordic_minecarts:"
local PROFILE = M .. "rail"
local RIDE = 0.16          -- samme som `ride` i profilen
local STEP = 1             -- blokker mellom punktene i banen
local LOOK, KEEP = 64, 24  -- blokker fram; ny bane når KEEP står igjen (mer enn bremselengden på fortest: 20)
local Route = {}

local function junction_key(x, y, z) return string.format("sw:%d:%d:%d", math.floor(x), math.floor(y), math.floor(z)) end
Route.junction_key = junction_key

-- Skinna etter enden av `id` i retning `sign`: den som peker rettest fram, i en sporveksel den tilstanden velger.
local function follower(id, sign, length)
  local p = tnx.curves.at(id, sign > 0 and length or 0)
  local list = {}
  for _, b in ipairs(tnx.curves.at_point(p.x, p.y, p.z) or {}) do
    if b.id ~= id and b.profile == PROFILE then
      local l = math.sqrt(b.dx * b.dx + b.dy * b.dy + b.dz * b.dz)
      local dot = (b.dx * p.dx + b.dy * p.dy + b.dz * p.dz) * sign / math.max(l, 1e-6)
      if dot > 0.2 then list[#list + 1] = { id = b.id, sign = b["end"] == "to" and -1 or 1, dot = dot } end
    end
  end
  table.sort(list, function(a, b) return a.dot > b.dot end)
  if #list > 1 and tnx.data.get(junction_key(p.x, p.y, p.z)) == "branch" then return list[2] end
  return list[1]
end

-- Legger banen `path` fra `cur` = { id, s (avstand langs skinna), sign (+1 mot enden "to") }. Gir ruta, eller nil.
function Route.build(path, cur)
  local curve = tnx.curves.get(cur.id)
  if not curve then return nil end
  local pts, segs, names, gone = {}, {}, 0, 0
  local function add(id, s)
    local a = tnx.curves.at(id, s)
    local p, l = { x = a.x, y = a.y + RIDE, z = a.z }, pts[#pts]
    if l and (p.x - l.x) ^ 2 + (p.y - l.y) ^ 2 + (p.z - l.z) ^ 2 < 0.04 then return end
    pts[#pts + 1] = p
  end
  local function name(p)
    if not p.name then names = names + 1 p.name = "n" .. names end
    return p.name
  end
  -- Litt bak vogna også, til den bakre akselen.
  local back = math.max(0, math.min(1, cur.sign > 0 and cur.s or curve.length - cur.s))
  local id, sign, s, dead = cur.id, cur.sign, cur.s - cur.sign * back, false
  add(id, s)
  for _ = 1, 200 do
    local length = tnx.curves.get(id).length
    local take = math.min(sign > 0 and length - s or s, LOOK + back - gone)
    if take > 0.01 then
      segs[#segs + 1] = { node = name(pts[#pts]), id = id, sign = sign, s = s }
      local n = math.ceil(take / STEP)
      for i = 1, n do add(id, s + sign * take * i / n) end
      gone = gone + take
    end
    if gone >= LOOK + back - 0.01 then break end
    local nxt = follower(id, sign, length)
    if not nxt then dead = true break end
    id, sign = nxt.id, nxt.sign
    s = sign > 0 and 0 or tnx.curves.get(id).length
  end
  if #pts < 2 or #segs == 0 then return nil end
  local more
  if not dead then -- punktet der det er KEEP blokker igjen: der lages ruta videre
    local left = 0
    for i = #pts, 2, -1 do
      local a, b = pts[i], pts[i - 1]
      left = left + math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
      if left >= KEEP then more = name(b) break end
    end
  end
  if not tnx.paths.create(path, pts).ok then return nil end
  return { path = path, at = back, segs = segs, more = more, nodes = tnx.paths.get(path).nodes }
end

-- Hvor på skinnene vogna er når den står `at` blokker langs ruta: { id, s, sign }.
function Route.where(r, at)
  for i = #r.segs, 1, -1 do
    local seg = r.segs[i]
    local d = r.nodes[seg.node]
    if d and (at >= d or i == 1) then
      local curve = tnx.curves.get(seg.id)
      if not curve then return nil end
      return { id = seg.id, sign = seg.sign, s = math.max(0, math.min(curve.length, seg.s + seg.sign * (at - d))) }
    end
  end
end

return Route
