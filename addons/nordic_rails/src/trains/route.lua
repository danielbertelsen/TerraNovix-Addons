-- Ruta: ÉN bane per tog, satt sammen av sporene toget står på og de det skal inn på. Når toget nærmer seg enden, lages den
-- på nytt under samme id, og kjernen beholder da fart og avstander mellom vognene. (En ny id ville stablet vognene oppå hverandre.)
local rails = require("trains/track")
local tracks = require("tracks")
local STEP = 2      -- blokker mellom punktene i banen
local LOOK = 8      -- hvor langt inn i et spor vi ser for å finne hvilken gren som går rettest fram
local SWITCH_ROOM = 3 -- så nær en veksel kan ingen vogn stå når den stilles (auto.lua)
local TURN = 40     -- blokker omvei toget heller tar enn å snu underveis
local Route = { SWITCH_ROOM = SWITCH_ROOM }

-- Punktene langs vogna der den står på sporet: bak, midt, foran. Nesa er +x.
function Route.points(id, g)
  local out = {}
  for _, x in ipairs({ 0, g.size.x / 2, g.size.x }) do out[#out + 1] = tnx.subgrids.to_world(id, x, 0, g.size.z / 2) end
  return out
end

local function unit(dx, dz)
  local l = math.sqrt(dx * dx + dz * dz)
  if l < 1e-6 then return 0, 0 end
  return dx / l, dz / l
end

local function off(curve, p)
  local n = tnx.curves.nearest(curve, p.x, p.y, p.z)
  return n and n.off or 99
end

-- Sporet vogna står på: { id, s, sign } med sign = 1 når nesa peker mot enden "to".
function Route.locate(id, g)
  local pts = Route.points(id, g)
  local nx, nz = unit(pts[3].x - pts[1].x, pts[3].z - pts[1].z)
  local best, score
  for _, c in ipairs(rails.near(pts[2].x, pts[2].y, pts[2].z, 2.5)) do
    local a = tnx.curves.at(c.id, c.distance)
    local ax, az = unit(a.dx, a.dz)
    local dot = ax * nx + az * nz
    local s = c.off * 3 + off(c.id, pts[1]) + off(c.id, pts[3])
    if math.abs(dot) > 0.8 and (not score or s < score) then
      best, score = { id = c.id, s = c.distance, sign = dot > 0 and 1 or -1 }, s
    end
  end
  return best
end

-- Sporene som går videre fra enden av `curve`, det retteste først: { id, sign, s }.
function Route.branches(curve, sign)
  local len = tnx.curves.get(curve).length
  local s = sign > 0 and len or 0
  local p = tnx.curves.at(curve, s)
  local tx, tz = unit(p.dx * sign, p.dz * sign)
  local list = {}
  for _, b in ipairs(tnx.curves.at_point(p.x, p.y, p.z)) do
    if b.id ~= curve and b.profile == rails.PROFILE then
      local dx, dz = unit(b.dx, b.dz)
      if dx * tx + dz * tz > 0.7 then
        local blen = tnx.curves.get(b.id).length
        local from = b["end"] == "from"
        local q = tnx.curves.at(b.id, from and math.min(LOOK, blen) or math.max(blen - LOOK, 0))
        local qx, qz = unit(q.x - p.x, q.z - p.z)
        list[#list + 1] = { id = b.id, sign = from and 1 or -1, s = from and 0 or blen, straight = qx * tx + qz * tz }
      end
    end
  end
  table.sort(list, function(a, b) return a.straight > b.straight end)
  return list, p
end

-- Grenen toget allerede står på når det er midt i en sporveksel, ellers den vekselen er satt til.
local function pick(list, p, members)
  if #list < 2 then return list[1] end
  if members then
    local sums = {}
    for i, b in ipairs(list) do
      sums[i] = 0
      for _, m in ipairs(members) do sums[i] = sums[i] + off(b.id, m) end
    end
    if math.abs(sums[1] - sums[2]) > 0.3 then return sums[1] < sums[2] and list[1] or list[2] end
  end
  return tracks.branch(p) and list[2] or list[1]
end

-- Sporet som kommer etter enden av `curve` slik vekselen står nå, eller nil: { id, sign, s }.
function Route.next(curve, sign) return pick(Route.branches(curve, sign)) end

-- Veivalgene videre fra enden av sporet `n`. En veksel toget står over eller for nær til å stille, gir bare den veien den ligger.
local function onward(n, ext)
  local list, p = Route.branches(n.id, n.sign)
  local cost = n.cost + math.abs(n.stop - n.s)
  local only = not n.turn and #list > 1 and cost < ext.ahead + SWITCH_ROOM and pick(list, p, ext.points)
  local out = {}
  for i = 1, math.min(2, #list) do
    local b = list[i]
    if not only or b == only then
      out[#out + 1] = { id = b.id, sign = b.sign, s = b.s, cost = cost, prev = n, p = p, turn = n.turn, flip = n.flip,
        stop = b.sign > 0 and tnx.curves.get(b.id).length or 0, want = #list > 1 and (i == 2 and "branch" or "straight") or nil }
    end
  end
  return out
end

-- Veien `left` blokker videre fra `n`, uten å bruke et spor i `used`: sporene etter `n`, og punktet den slutter i.
local function room(n, left, ext, used)
  local d = math.abs(n.stop - n.s)
  if d >= left then return {}, n.s + n.sign * left end
  used[n.id] = true
  for _, b in ipairs(onward(n, ext)) do
    if not used[b.id] then
      local way, goal = room(b, left - d, ext, used)
      if way then
        table.insert(way, 1, b)
        return way, goal
      end
    end
  end
  used[n.id] = nil
end

local function chain(n)
  local out = {}
  while n do table.insert(out, 1, n) n = n.prev end
  return out
end

-- Vekslene toget kan snu bak: { list, p, cost, from }. Er `n` starten, er det de toget står over eller nettopp har passert.
local function behind(n, ext)
  local out = {}
  if n.prev then
    out[1] = { id = n.id, sign = -n.sign, cost = n.cost, from = n.prev.id }
  elseif not n.turn then
    local cur, cost, used = { id = n.id, sign = -n.sign, s = n.s }, 0, {}
    while cur and not used[cur.id] do
      used[cur.id] = true
      cost = cost - math.abs((cur.sign > 0 and tnx.curves.get(cur.id).length or 0) - cur.s)
      if cost < -(ext.behind + SWITCH_ROOM) then break end
      local list, p = Route.branches(cur.id, cur.sign)
      local on = pick(list, p, ext.points)
      out[#out + 1] = { id = cur.id, sign = cur.sign, cost = cost, from = on and on.id }
      cur = on
    end
    out.used = used
  end
  for _, b in ipairs(out) do b.list, b.p = Route.branches(b.id, b.sign) end
  return out
end

-- Korteste vei fra (curve, s) i retning `sign` til punktet `goal_s` på sporet `goal`, minst `least` blokker unna. `ext`: hvor langt
-- toget rekker foran og bak (ahead, behind), og punktene det står på (points). Toget kan snu underveis: det kjører til hele toget er
-- forbi en veksel det kom gjennom bakfra, og tilbake den andre veien. Gir en liste
-- { id, sign, s = der toget kommer inn, want = stillingen til vekselen foran, p = vekselen } med `length` og `goal`, eller nil.
-- Må toget snu, er lista bare veien dit (`turn` = true, og `goal` er der fronten skal stå); resten finnes når det står der.
function Route.plan(curve, s, sign, goal, goal_s, least, ext)
  local len = tnx.curves.get(curve).length
  local total = ext.ahead + ext.behind + SWITCH_ROOM + 2
  local queue, seen = { { id = curve, sign = sign, s = s, cost = 0, flip = 1, stop = sign > 0 and len or 0 } }, {}
  while #queue > 0 do
    local bi = 1
    for i, n in ipairs(queue) do
      if n.cost < queue[bi].cost then bi = i end
    end
    local n = table.remove(queue, bi)
    if n.done then
      local out = n.done.turn or chain(n.done)
      out.length, out.goal = n.cost, out.goal or goal_s
      return out
    end
    local k = n.id .. "/" .. n.sign .. "/" .. n.flip
    if not seen[k] then
      seen[k] = n.prev ~= nil or n.turn ~= nil -- det første sporet kan nås igjen rundt en sløyfe
      local d = (goal_s - n.s) * n.sign
      if n.id == goal and d >= 0 and (n.turn or n.cost + d >= least) then
        queue[#queue + 1] = { cost = n.cost + d, done = n }
      else
        for _, b in ipairs(onward(n, ext)) do queue[#queue + 1] = b end
      end
      local back = behind(n, ext)
      for _, b in ipairs(back) do
        local used = {}
        for id in pairs(back.used or {}) do used[id] = true end
        for _, c in ipairs(chain(n)) do used[c.id] = true end
        local way, stop
        if #b.list > 1 then way, stop = room(n, total + b.cost - n.cost, ext, used) end
        if way then
          local turn = n.turn
          if not turn then
            turn = chain(n)
            for _, c in ipairs(way) do turn[#turn + 1] = c end
            turn.turn, turn.goal = true, stop
          end
          -- Midten av vogna kjører forbi vekselen og tilbake til den.
          local past = (n.flip > 0 and ext.behind or ext.ahead) + SWITCH_ROOM + 2
          for i = 1, 2 do
            local c = b.list[i]
            if c.id ~= b.from then
              queue[#queue + 1] = { id = c.id, sign = c.sign, s = c.s, cost = b.cost + 2 * past + TURN, flip = -n.flip, turn = turn,
                stop = c.sign > 0 and tnx.curves.get(c.id).length or 0 }
            end
          end
        end
      end
    end
  end
end

-- Går `want` blokker langs sporene fra (curve, s). `occupied`: så langt toget selv rekker. `used`: spor som alt er med.
local function walk(start, sign, want, occupied, members, used)
  local out, gone = {}, 0
  local cur = { id = start.id, s = start.s, sign = sign }
  while true do
    local len = tnx.curves.get(cur.id).length
    local left = cur.sign > 0 and len - cur.s or cur.s
    local take = math.min(left, want - gone)
    local n = math.max(1, math.ceil(take / STEP))
    for i = 1, n do
      if take > 0.01 then
        local a = tnx.curves.at(cur.id, cur.s + cur.sign * take * i / n)
        out[#out + 1] = { x = a.x, y = a.y + rails.RIDE, z = a.z }
      end
    end
    gone = gone + take
    if gone >= want - 0.01 then return out, false end
    local list, p = Route.branches(cur.id, cur.sign)
    local nxt = pick(list, p, gone < occupied + 2 and members or nil)
    if not nxt then return out, true end          -- sporet slutter
    if used[nxt.id] then return out, false end    -- rundt i en sløyfe
    used[nxt.id] = true
    cur = nxt
  end
end

-- Lager banen til toget. `dir` = 1 framover (nesa), -1 bakover. `ahead`/`behind`: hvor langt toget rekker fra midten av
-- vogna som drar. `extra`: punkter (som på sporet) banen går videre over der sporet slutter. Gir { path, at, length, dead } der `dead` er sant når sporet slutter i enden vi kjører mot.
function Route.build(id, g, dir, ext, members, look, extra)
  local start = Route.locate(id, g)
  if not start then return nil end
  local used = { [start.id] = true }
  local back = walk(start, -dir * start.sign, ext.behind + 4, ext.behind, members, used)
  local front, dead = walk(start, dir * start.sign, ext.ahead + look, ext.ahead, members, used)
  for _, p in ipairs(dead and extra or {}) do front[#front + 1] = { x = p.x, y = p.y + rails.RIDE, z = p.z } end
  local a = tnx.curves.at(start.id, start.s)
  local here = { x = a.x, y = a.y + rails.RIDE, z = a.z }
  local first, last = back, front
  if dir < 0 then first, last = front, back end
  local pts = {}
  for i = #first, 1, -1 do pts[#pts + 1] = first[i] end
  pts[#pts + 1] = here
  for _, p in ipairs(last) do pts[#pts + 1] = p end
  if #pts < 2 then return nil end
  local path = "nordic_rails:r" .. id
  local r = tnx.paths.create(path, pts)
  if not r.ok then return nil end
  return { path = path, at = tnx.paths.nearest(path, here.x, here.y, here.z).distance, length = tnx.paths.get(path).length, dead = dead }
end

return Route
