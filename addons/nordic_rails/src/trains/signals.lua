-- Lyssignaler. Et signal gjelder tog som kjører mot forsiden av det, og vokter strekningen fram til neste signal samme vei
-- (eller til sporet slutter). Rødt: det står en vogn der, eller et annet tog har fått lov til å kjøre inn på den samme strekningen.
local rails = require("trains/track")
local Route = require("trains/route")
local C = require("trains/cars")
local M = "nordic_rails:"
local S = {}
local GREEN, RED = M .. "signal", M .. "signal_red"
local NEAR = 6         -- så langt fra sporet et signal kan stå
local LONGEST = 2000   -- blokker en strekning kan være
local STOP = 1         -- toget stopper så langt foran signalet

-- Fast rekkefølge (ipairs): server og klient må registrere blokkene likt, ellers får ingen koblet seg til.
for _, s in ipairs({ { GREEN, "signal_green" }, { RED, "signal_red" } }) do
  local id, tex = s[1], s[2]
  tnx.register_block({ id = id, hardness = 1.5, density = 250, sound = "metal", color = "#3a3e44", rotates = true, light = 5, emissive = 3, -- mørke flater forblir mørke, så bare lampa lyser
   
    category = id == GREEN and M .. "trains" or nil, inventory = id == RED and "none" or nil, drops = { { item = GREEN } },
    shape = "boxes", boxes = { { 0.42, 0, 0.42, 0.58, 0.3, 0.58 }, { 0.25, 0.3, 0.35, 0.75, 1, 0.65 } },
    textures = { all = M .. "signal_back", front = M .. tex } })
end
-- Dreiningen av blokka -> veien togene den gjelder for, kjører (x, z): mot forsiden.
local WAY = { [""] = { 0, -1 }, _rw = { 1, 0 }, _rn = { 0, 1 }, _re = { -1, 0 } }
local function read(block)
  for turn in pairs(WAY) do
    if block == GREEN .. turn or block == RED .. turn then return turn end
  end
end

local signals = {} -- nøkkel -> { x, y, z, turn, track = { id, s, sign, x, y, z, dx, dz } eller false, parts }
local occupied = {} -- spor -> { { from, to, car eller train } }
local claims = {}  -- tog -> { nøkkel -> true }: strekningene det kjører på eller har fått lov til å kjøre inn på

local function key(e) return string.format("sig:%d:%d:%d", e.x, e.y, e.z) end

-- Sporet signalet står ved, eller false.
local function track(s)
  if s.track == nil then
    s.track = false
    local w = WAY[s.turn]
    for _, c in ipairs(rails.near(s.x + 0.5, s.y, s.z + 0.5, NEAR)) do
      local a = tnx.curves.at(c.id, c.distance)
      local dot = a.dx * w[1] + a.dz * w[2]
      if math.abs(dot) > 0.5 then
        local sign = dot > 0 and 1 or -1
        s.track = { id = c.id, s = c.distance, sign = sign, x = a.x, y = a.y, z = a.z, dx = a.dx * sign, dz = a.dz * sign }
        break
      end
    end
  end
  return s.track
end

-- Strekningen signalet vokter: { { id, from, to } }. Huskes til spor, veksler eller signaler endres.
local function parts(s)
  if s.parts then return s.parts end
  local on = {} -- spor -> signalene langs det
  for _, o in pairs(signals) do
    local t = track(o)
    if t then
      on[t.id] = on[t.id] or {}
      table.insert(on[t.id], t)
    end
  end
  local out, used, gone = {}, {}, 0
  local at = track(s)
  local cur = { id = at.id, s = at.s, sign = at.sign }
  while cur and gone < LONGEST and not used[cur.id .. cur.sign] do
    if #out > 0 then used[cur.id .. cur.sign] = true end -- i en sløyfe slutter strekningen ved signalet selv
    local stop = cur.sign > 0 and tnx.curves.get(cur.id).length or 0
    local ends = true
    for _, t in ipairs(on[cur.id] or {}) do
      if t.sign == cur.sign and (t.s - cur.s) * cur.sign > 0.5 and (stop - t.s) * cur.sign >= 0 then stop, ends = t.s, false end
    end
    out[#out + 1] = { id = cur.id, from = math.min(cur.s, stop), to = math.max(cur.s, stop) }
    gone = gone + math.abs(stop - cur.s)
    cur = ends and Route.next(cur.id, cur.sign) or nil
  end
  s.parts = out
  return out
end

-- Er strekningen fri for togene som ikke er med i `has`? `train` er toget som spør, eller nil.
local function free(s, has, train)
  for _, p in ipairs(parts(s)) do
    for _, o in ipairs(occupied[p.id] or {}) do
      if not has[o.car] and o.s >= p.from and o.s <= p.to then return false end
    end
  end
  for other, list in pairs(claims) do
    if other ~= train then
      for k in pairs(list) do
        for _, a in ipairs(signals[k] and track(signals[k]) and parts(signals[k]) or {}) do
          for _, b in ipairs(parts(s)) do
            if a.id == b.id and math.min(a.to, b.to) - math.max(a.from, b.from) > 0.01 then return false end
          end
        end
      end
    end
  end
  return true
end

-- Leser hvor vognene står. Kalles før togene regnes, to ganger i sekundet mens et tog kjører.
function S.look()
  occupied = {}
  if not next(signals) then return end
  for id, g in pairs(C.all()) do
    for _, p in ipairs(Route.points(id, g)) do
      for _, c in ipairs(rails.near(p.x, p.y, p.z, 1.5)) do -- i en veksel: begge sporene
        occupied[c.id] = occupied[c.id] or {}
        table.insert(occupied[c.id], { s = c.distance, car = id })
      end
    end
  end
end

-- Gir fra seg strekningene toget ikke er på. Den det kjører på, holder det av i hele lengden, ellers kunne et tog kjøre inn mot
-- det fra den andre enden. `train` = nil: toget har ingen fører lenger.
function S.release(id, train)
  local keep
  for k in pairs(train and claims[id] or {}) do
    for _, p in ipairs(signals[k] and track(signals[k]) and parts(signals[k]) or {}) do
      for _, o in ipairs(occupied[p.id] or {}) do
        if train.has[o.car] and o.s >= p.from - 1 and o.s <= p.to + 1 then
          keep = keep or {}
          keep[k] = true
        end
      end
    end
  end
  claims[id] = keep
end

-- Hvor langt toget kan kjøre før det første røde signalet på ruta, eller nil. `need`: så langt fram må det være sikkert at
-- veien er fri (`ready`: still vekslene bak signalet først; false = vent); de grønne signalene innen det holdes av for toget, og blir røde for andre.
function S.limit(id, train, path, dir, front, need, ready)
  local ahead = {}
  local here = tnx.paths.at(path, front)
  for k, s in pairs(signals) do
    local t = track(s)
    if t and here and (t.x - here.x) ^ 2 + (t.z - here.z) ^ 2 < need * need then
      local n = tnx.paths.nearest(path, t.x, t.y, t.z)
      local d = n and n.off < 0.8 and dir * (n.distance - front) or -1
      if d > 0 then
        local a = tnx.paths.at(path, n.distance)
        if dir * (a.dx * t.dx + a.dz * t.dz) > 0.5 then ahead[#ahead + 1] = { d = d, k = k, s = s } end
      end
    end
  end
  table.sort(ahead, function(a, b) return a.d < b.d end)
  claims[id] = claims[id] or {}
  for _, a in ipairs(ahead) do
    if a.d > need then return nil end
    if ready and not ready(track(a.s)) or not free(a.s, train.has, id) then return a.d - STOP end
    claims[id][a.k] = true
  end
end

-- Har et annet tog holdt av en strekning gjennom vekselen `p`?
function S.held(p, train)
  local here = rails.near(p.x, p.y, p.z, 0.5)
  for other, list in pairs(claims) do
    for k in pairs(other ~= train and list or {}) do
      for _, part in ipairs(signals[k] and track(signals[k]) and parts(signals[k]) or {}) do
        for _, c in ipairs(here) do
          if part.id == c.id and c.distance >= part.from - 1 and c.distance <= part.to + 1 then return true end
        end
      end
    end
  end
  return false
end

-- Står det et signal langs sporet i retning `sign`, etter `from` (nil: hele sporet)?
function S.between(curve, sign, from)
  for _, o in pairs(signals) do
    local t = track(o)
    if t and t.id == curve and t.sign == sign and (not from or (t.s - from) * sign > 0.5) then return true end
  end
  return false
end

-- Tenner lampene etter det som er på strekningene nå.
function S.show()
  for k, s in pairs(signals) do
    if track(s) then
      local holder -- toget som har fått lov til å passere, ser grønt til det er forbi
      for id, list in pairs(claims) do holder = list[k] and id or holder end
      local want = (free(s, {}, holder) and GREEN or RED) .. s.turn
      local has = tnx.world.get_block(s.x, s.y, s.z)
      if has and has ~= want and read(has) then tnx.world.set_block(s.x, s.y, s.z, want) end
    end
  end
end

-- Spor, veksler eller signaler er endret.
function S.changed()
  for _, s in pairs(signals) do s.track, s.parts = nil, nil end
end

local function refresh()
  S.changed()
  S.look()
  S.show()
end

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 then return end
  local turn, k = read(e.new), key(e)
  if not turn and not signals[k] or turn and signals[k] and signals[k].turn == turn then return end -- lampen som skifter
  signals[k] = turn and { x = e.x, y = e.y, z = e.z, turn = turn } or nil
  tnx.data.set(k, turn)
  refresh()
  if turn and e.player ~= 0 then C.say(e.player, track(signals[k]) and "signal.on" or "signal.none") end
end, { blocks = { "nordic_rails:*" } })

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    local x, y, z = k:match("^sig:(-?%d+):(-?%d+):(-?%d+)$")
    if x then signals[k] = { x = tonumber(x), y = tonumber(y), z = tonumber(z), turn = tnx.data.get(k) } end
  end
end)

-- En vogn er satt ut (etter at cars.lua har hengt den sammen) eller tatt opp.
tnx.on("timer", function(e)
  if e.name == "hang" then S.look() S.show() end
end)
tnx.on("subgrid_disassembled", function() S.look() S.show() end)

return S
