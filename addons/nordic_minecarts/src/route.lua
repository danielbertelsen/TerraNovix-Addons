-- Ruta: ÉN bane per vogn, satt sammen av skinnene den står på og de den skal inn på. Kjernen bremser mot enden av en bane,
-- så fikk hver skinne sin egen, stoppet vogna nesten i hver skjøt. Banen lages på nytt under samme id lenge før den tar
-- slutt (kjernen beholder da farten), og den ender bare der skinnene ender.
local P = require("plates")
local M = "nordic_minecarts:"
local PROFILE = M .. "rail"
local RIDE = 0.16          -- samme som `ride` i profilen
local STEP = 1             -- blokker mellom punktene i banen
local LOOK, KEEP = 64, 24  -- blokker fram; ny bane når KEEP står igjen (mer enn bremselengden på fortest: 20)
local Route = {}

local junction_key = require("rails").junction_key

-- Skinna etter enden av `id` i retning `sign`: den som peker rettest fram, i en sporveksel den tilstanden velger. Med `members`
-- (punkter der vognene bak alt står) den grenen de står på.
local function follower(id, sign, length, members)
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
  if #list > 1 and members then
    for _, b in ipairs(list) do
      b.off = 0
      for _, m in ipairs(members) do b.off = b.off + tnx.curves.nearest(b.id, m.x, m.y, m.z).off end
    end
    table.sort(list, function(a, b) return a.off < b.off end)
    return list[1]
  end
  if #list > 1 and tnx.data.get(junction_key(p.x, p.y, p.z)) == "branch" then return list[2] end
  return list[1]
end

-- Legger banen `path` fra `cur` = { id, s (avstand langs skinna), sign (+1 mot enden "to") }, der den første vogna står. `tail`:
-- så langt vognene bak rekker, `members`: der de står. Gir ruta, eller nil. `plates` er driv- og bremseplatene foran vogna:
-- { kind, d = avstand langs ruta, node }, og `ahead` hvor langt ruta går foran den.
function Route.build(path, cur, tail, members)
  local curve = tnx.curves.get(cur.id)
  if not curve then return nil end
  local pts, segs, plates, names, gone = {}, {}, {}, 0, 0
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
  -- Bak vogna også: til den bakre akselen, og til vognene den drar.
  local legs = { { id = cur.id, sign = cur.sign, s = cur.s } }
  local back, need = 0, tail or 1
  while true do
    local leg = legs[1]
    local take = math.max(0, math.min(need - back, leg.sign > 0 and leg.s or tnx.curves.get(leg.id).length - leg.s))
    leg.s, back = leg.s - leg.sign * take, back + take
    if not members or back >= need - 0.01 then break end
    local prev = follower(leg.id, -leg.sign, tnx.curves.get(leg.id).length, members)
    if not prev then break end
    table.insert(legs, 1, { id = prev.id, sign = -prev.sign, s = prev.sign > 0 and 0 or tnx.curves.get(prev.id).length })
  end
  -- Platene mellom `s` og `s + sign * take` på skinna.
  local seen
  local function scan(id, sign, s, take)
    for d = 0, take, 0.5 do
      if gone + d > back then
        local a = tnx.curves.at(id, s + sign * d)
        local cell = math.floor(a.x) .. " " .. math.floor(a.y) .. " " .. math.floor(a.z)
        if cell ~= seen then
          seen = cell
          local kind, x, y, z = P.at(a.x, a.y, a.z)
          if kind then
            local mid = tnx.curves.nearest(id, x + 0.5, a.y, z + 0.5).distance
            plates[#plates + 1] = { kind = kind, d = gone + (mid - s) * sign }
          end
        end
      end
    end
  end
  local dead = false
  add(legs[1].id, legs[1].s)
  local id, sign, s
  for i = 1, 200 do
    if legs[i] then id, sign, s = legs[i].id, legs[i].sign, legs[i].s end
    local length = tnx.curves.get(id).length
    local take = math.min(sign > 0 and length - s or s, LOOK + back - gone)
    if take > 0.01 then
      segs[#segs + 1] = { node = name(pts[#pts]), id = id, sign = sign, s = s }
      local n = math.ceil(take / STEP)
      for k = 1, n do add(id, s + sign * take * k / n) end
      scan(id, sign, s, take)
      gone = gone + take
    end
    if gone >= LOOK + back - 0.01 then break end
    if not legs[i + 1] then
      local nxt = follower(id, sign, length)
      if not nxt then dead = true break end
      id, sign = nxt.id, nxt.sign
      s = sign > 0 and 0 or tnx.curves.get(id).length
    end
  end
  if #pts < 2 or #segs == 0 then return nil end
  -- Drivplatene får en node, så kjernen melder når vogna kjører over dem. Punktene ligger høyst én blokk fra hverandre.
  local far, i = 0, 1
  for _, p in ipairs(plates) do
    while p.kind == "power" and i < #pts and far < p.d do
      local a, b = pts[i], pts[i + 1]
      far, i = far + math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2), i + 1
    end
    if p.kind == "power" then p.node = name(pts[i]) end
  end
  local more
  if not dead then -- punktet der det er KEEP blokker igjen: der lages ruta videre
    local left = 0
    for k = #pts, 2, -1 do
      local a, b = pts[k], pts[k - 1]
      left = left + math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
      if left >= KEEP then more = name(b) break end
    end
  end
  if not tnx.paths.create(path, pts).ok then return nil end
  return { path = path, at = back, segs = segs, more = more, plates = plates, ahead = gone - back, dead = dead, nodes = tnx.paths.get(path).nodes }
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
