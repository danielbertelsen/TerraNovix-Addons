-- Båtene: sette ut på vannet, gå om bord, veie, lense og ta opp.
local B = require("blocks")
local M = "nordic_boats:"
local S = {}
-- Vann i skroget trekker ned mer enn sin egen vekt. Uten dette ble et skrog lettere enn vann liggende fullt i flata; nå synker
-- motorbåten når hullet ikke tettes, mens robåten flyter med ripa i vannskorpa.
local SOAK = 3
local SUNK = 1200              -- kg per blokk når ripa har vært under vann: treverket trekker vann, og båten går til bunns
local KEEL, KEEL_ACROSS = { x = 0.3, y = 1, z = 3 }, { x = 3, y = 1, z = 0.3 } -- den andre når baugen er langs z
-- Kjernen tar en kanalvegg ved siden av en båt på skrå for grunn under den, og bremset den til den sto. Motor og årer virker ikke på land uansett.
local SLIP = { x = 0.02, z = 0.02 }
local SCRAP = 0.2              -- sekunder til blokkene som ble satt til luft, er borte

local setups = {}              -- subgrid-id -> { x, y, z, yaw } mens båten settes ut, eller true mens den tas bort
local known = {}               -- båt -> { base = kg uten vann, water = m3 da den ble veid, low, player }

local function say(player, key, args) tnx.players.message(player, "nordic_boats." .. key, args) end
S.say = say

S.docked = {} -- båter styrecomputeren har lagt til kai (auto.lua)
S.own = {} -- båt -> samme slags tall som i B.KINDS, for skrogene spillerne har bygd selv (own.lua)
function S.setup(id) setups[id] = { own = true } end

-- Båten med denne id-en og hva slags det er, eller nil.
function S.get(id)
  local g = id and id ~= 0 and not setups[id] and tnx.subgrids.get(id)
  local kind = g and g.mod == "nordic_boats" and (S.own[id] or B.KINDS[g.tag])
  if kind then return g, kind end
end

-- Retningen baugen peker i verdenen, i radianer. Malene har den mot lokal +x.
function S.bow(g) return math.rad(g.yaw + (S.own[g.id] and S.own[g.id].heading or 0)) end

function S.player(id)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == id then return p end
  end
end

-- Alle blokkene om bord, også de over boksen: { counts, positions }.
function S.scan(g, options)
  return tnx.world.scan({ x = 0, y = 0, z = 0, frame = g.id }, { x = g.size.x - 1, y = g.size.y + 7, z = g.size.z - 1, frame = g.id }, options)
end

-- Farten forover (negativ: bakover).
function S.speed(g)
  local yaw = S.bow(g)
  return g.velocity.x * math.cos(yaw) - g.velocity.z * math.sin(yaw)
end

function S.aboard(g, p)
  if (p.frame or 0) ~= g.id and (p.frame or 0) ~= (g.frame or 0) then return false end
  local l = p.frame == g.id and p or tnx.subgrids.to_local(g.id, p.x, p.y, p.z)
  return l.x >= 0 and l.x <= g.size.x and l.z >= 0 and l.z <= g.size.z and l.y > 0.5 and l.y < g.size.y + 3
end

-- Hvor langt ripa er over vannet. `s`: svaret fra `physics.submerged` når den som spør, har det fra før.
function S.freeboard(id, kind, s)
  s = s or tnx.physics.submerged(id)
  return kind.rim - (s and s.depth or 0)
end

-- Gjør båten til en kropp, eller gir den ny vekt. Strømmen i ei elv tar den med seg når den ikke er fortøyd.
local function body(id, mass)
  local own = S.own[id]
  return tnx.subgrids.body(id, { drag = own and own.heading % 180 ~= 0 and KEEL_ACROSS or KEEL, angular_drag = 2, friction = SLIP, mass = mass, current = not S.moored(id) })
end

-- Er blokkene i begge ender av båten lastet? Når verdenen åpnes, kommer de litt etter addonen.
local function here(g)
  return tnx.physics.sample({ x = 0, y = 0, z = 0, frame = g.id }) and tnx.physics.sample({ x = g.size.x - 1, y = g.size.y - 1, z = g.size.z - 1, frame = g.id })
end

-- Veier blokkene om bord på nytt. Vannet i skroget legger kjernen til selv; her kommer det ekstra (SOAK).
function S.weigh(id)
  local r = body(id)
  if not r.ok then return end
  local k = known[id] or {}
  local g, kind = S.get(id)
  known[id], k.base, k.water, k.under = k, r.mass + (kind and kind.ballast or 0), -1, nil
  S.soak(id)
  k.early = g and not here(g)
  if g then S.weighed(id, g) end
  return k
end

function S.soak(id, g)
  g = g or tnx.subgrids.get(id)
  local k = known[id]
  if not g or k.under or math.abs(g.water - k.water) < 0.05 then return end
  k.water = g.water
  body(id, k.base + g.water * 1000 * (SOAK - 1))
end

local function sink(g, k)
  local n = 0
  for _, count in pairs(S.scan(g).counts) do n = n + count end
  k.under = true
  body(g.id, math.max(k.base, n * SUNK) + g.water * 1000)
end

function S.weighed() end -- lights.lua
function S.moored() end -- ropes.lua: sant når båten ligger fortøyd
function S.roped() end -- ropes.lua: sant når det sitter tau i båten
function S.load(id) return known[id] or S.weigh(id) end

local function is_water(x, y, z)
  local s = tnx.physics.sample(x, y, z)
  return s and s.medium == "fluid" and s.density < 2000
end

S.is_water = is_water

-- Er det vann under hele båten, og luft over? Båten kan ligge skrått, så punktene følger yaw.
local function fits(x, y, z, yaw, kind)
  local l, w = #kind.layers[1][1], #kind.layers[1]
  local c, s = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
  for i = 0, l do
    for j = 0, w do
      local a, b = (i - l / 2) * 0.98, (j - w / 2) * 0.98
      local px, pz = x + a * c + b * s, z - a * s + b * c
      if not (is_water(px, y - 0.5, pz) and is_water(px, y - math.ceil(kind.draft) + 0.4, pz)) then return "place.shallow" end
      for h = 0, #kind.layers - 2 do
        local over = tnx.physics.sample(px, y + h + 0.5, pz)
        if not over or over.medium == "solid" then return "place.blocked" end
      end
    end
  end
end

local function place(e, name)
  local p, kind = S.player(e.player), B.KINDS[name]
  if not (p and p.eye and p.look) then return end
  local eye = { x = p.eye.x, y = p.eye.y, z = p.eye.z, frame = p.frame }
  local hit = tnx.world.raycast(eye, p.look, { max = 10, fluids = true })
  if not hit or not is_water(hit.x + 0.5, hit.y + 0.5, hit.z + 0.5) then return say(e.player, "place.water") end
  local y = hit.y + 1
  while is_water(hit.x + 0.5, y + 0.5, hit.z + 0.5) do y = y + 1 end
  -- Baugen peker dit spilleren ser, og båten ligger foran punktet hen peker på: litt lenger ut når den ellers ville tatt borti land.
  local yaw = math.deg(math.atan(-p.look.z, p.look.x))
  local x, z, why
  for out = 0, 3 do
    local ahead = #kind.layers[1][1] / 2 - 0.5 + out
    x, z = hit.point.x + math.cos(math.rad(yaw)) * ahead, hit.point.z - math.sin(math.rad(yaw)) * ahead
    why = fits(x, y, z, yaw, kind)
    if not why then break end
  end
  if why then return say(e.player, why) end
  for _, g in ipairs(tnx.subgrids.list()) do
    if (g.x - x) ^ 2 + (g.z - z) ^ 2 < ((math.max(g.size.x, g.size.z) + #kind.layers[1][1]) / 2) ^ 2 and math.abs(g.y - y) < 8 then return say(e.player, "place.blocked") end
  end
  -- `spawn` dreier blokkene i malen og ikke båten, og baugen må være lokal +x: den settes ut med yaw 0 der det er luft og flyttes i neste steg.
  local r
  for up = 1, 25, 6 do
    r = tnx.subgrids.spawn(M .. name, { x = math.floor(x), y = y + up, z = math.floor(z), frame = p.frame }, 0, name)
    if r.ok then break end
  end
  if not r.ok then return say(e.player, "place.blocked") end
  setups[r.id] = { x = x, y = y - kind.draft, z = z, yaw = yaw }
  if p.mode ~= "creative" then tnx.inventory.take(e.player, e.item, 1) end
end

tnx.on("subgrid_assembled", function(e)
  local at = setups[e.id]
  if type(at) ~= "table" then return end
  setups[e.id] = nil
  if not at.own then tnx.subgrids.teleport(e.id, { x = at.x, y = at.y, z = at.z, yaw = at.yaw, pitch = 0, roll = 0 }) end
  S.weigh(e.id)
end)

-- Blokker om bord er satt eller tatt: vei på nytt, én gang for alle endringene i samme øyeblikk.
tnx.on("block_changed", function(e)
  local k = known[e.frame or 0]
  if not k or k.stale or setups[e.frame] or B.sail(e.old or "") and B.sail(e.new or "") then return end -- et seil veier det samme oppe og nede
  k.stale = true
  tnx.timers.after(0.2, "weigh", { id = e.frame })
end, { subgrid = true })

-- En ledig plass å stå på om bord: den faste, ellers den første med gulv og to blokker luft.
local function standing(g, kind)
  local function free(x, y, z)
    local function air(h) return tnx.world.get_block({ x = x, y = y + h, z = z, frame = g.id }) == "base:air" end
    return air(0) and air(1) and not air(-1)
  end
  local s = kind.spot
  if free(math.floor(s[1]), s[2], math.floor(s[3])) then return s end
  for y = 1, g.size.y do
    for x = 0, g.size.x - 1 do
      for z = 0, g.size.z - 1 do
        if free(x, y, z) then return { x + 0.5, y, z + 0.5 } end
      end
    end
  end
end

function S.board(player, g, kind)
  local s = standing(g, kind)
  if not s then return say(player, "board.full") end
  local at = tnx.subgrids.to_world(g.id, s[1], s[2] + 0.1, s[3])
  tnx.players.teleport(player, { x = at.x, y = at.y, z = at.z, frame = g.frame })
end

local function bail(player, g)
  if (tnx.subgrids.pump(g.id, -1).moved or 0) == 0 then return say(player, "bail.dry") end
  S.soak(g.id)
  say(player, "bail.left", { water = string.format("%.1f", tnx.subgrids.get(g.id).water) })
end

-- Et subgrid har ingen «slett»: blokkene settes til luft, og når de er borte, løses det tomme rutenettet opp.
local function remove(id, g)
  setups[id], known[id] = true, nil
  for x = 0, g.size.x - 1 do
    for y = 0, g.size.y - 1 do
      for z = 0, g.size.z - 1 do
        local at = { x = x, y = y, z = z, frame = id }
        if tnx.world.get_block(at) ~= "base:air" then tnx.world.set_block(at, "base:air") end
      end
    end
  end
  tnx.timers.after(SCRAP, "scrap", { id = id })
end

-- Båtshaken tar opp en båt som er slik den kom, tom og uten folk.
local function pick_up(player, g, kind)
  if math.sqrt(g.velocity.x ^ 2 + g.velocity.z ^ 2) > 0.5 then return say(player, "pick.moving") end
  for _, p in ipairs(tnx.players.list()) do
    if S.aboard(g, p) then return say(player, "pick.people") end
  end
  if S.roped(g.id) then return say(player, "pick.roped") end
  if kind.own then return S.land(player, g) end
  local have = {}
  for id, n in pairs(S.scan(g).counts) do have[B.plain(id)] = (have[B.plain(id)] or 0) + n end
  for id, n in pairs(kind.count) do
    if have[id] ~= n then return say(player, "pick.changed") end
  end
  for id in pairs(have) do
    if not kind.count[id] then return say(player, "pick.changed") end
  end
  for _, at in ipairs(S.scan(g, { blocks = { B.FUEL } }).positions or {}) do
    if at.block == B.FUEL then
      local box = tnx.containers.list({ x = at.x, y = at.y, z = at.z, frame = g.id })
      if box.ok and next(box.items or {}) then return say(player, "pick.cargo") end
    end
  end
  remove(g.id, g)
  tnx.inventory.give(player, M .. g.tag, 1)
end

function S.sit() end -- drive.lua: true når klikket var på et sete
function S.rope() end -- ropes.lua
function S.helm() end -- own.lua
function S.land() end -- own.lua
function S.sail() end -- drive.lua: true når klikket var på et seil
function S.lamp() end -- lights.lua: true når klikket var på en lanterne
tnx.on("block_used", function(e)
  local g, kind = S.get(e.frame)
  if e.item == M .. "rope" then return S.rope(e, g) end
  if S.lamp(e, g) or S.sail(e, g) then return end
  if not g and B.turned(e.block) == B.HELM and (e.frame or 0) < 1000000 then return S.helm(e) end
  if not g then return end
  if e.block == B.PUMP then return bail(e.player, g) end
  if S.sit(e, g, kind) or e.item ~= "" then return end
  local p = S.player(e.player)
  if p and not S.aboard(g, p) then S.board(e.player, g, kind) end
end)

tnx.on("item_used", function(e)
  local g, kind = S.get(e.frame)
  if g and e.item == M .. "boat_hook" then return pick_up(e.player, g, kind) end
  if g and e.item == "base:bucket" then return bail(e.player, g) end
  for _, name in ipairs(B.NAMES) do
    if e.item == M .. name then return place(e, name) end
  end
end)

-- To ganger i sekundet: vann som trekker ned, og beskjed når ripa kommer nær vannet.
local function watch()
  for _, h in ipairs(tnx.subgrids.list()) do
    local g, kind
    if h.mod == "nordic_boats" then g, kind = S.get(h.id) end -- tog og vogner er ikke vaktas sak
    local k = g and S.load(g.id)
    if k then
      if k.early and here(g) then S.weigh(g.id) end -- lanternene fantes ikke da den ble veid
      S.soak(g.id, g)
      k.free = S.freeboard(g.id, kind)
      S.moored(g.id, g)
      -- Først når ripa har vært under i halvannet sekund: et dykk gjør ikke båten tung for godt.
      k.wet = k.free < (kind.awash or -0.2) and (k.wet or 0) + 1 or 0
      if k.wet >= 3 and not k.under then sink(g, k) end
      local low = k.free < kind.warn
      if low and not k.low then S.tell(g, "warn.low") end
      k.low = low or k.low and k.free < kind.warn + 0.1
    else
      known[h.id] = nil
    end
  end
end

function S.tell(g, key)
  for _, p in ipairs(tnx.players.list()) do
    if S.aboard(g, p) then say(p.id, key) end
  end
end

tnx.on("subgrid_flooding", function(e)
  local g = S.get(e.id)
  if g then S.tell(g, "warn.flood") end
end)

tnx.on("timer", function(e)
  if e.name == "watch" then return watch() end
  local id = e.data and e.data.id
  if e.name == "weigh" then
    if S.get(id) then S.weigh(id).stale = nil end
  elseif e.name == "scrap" then
    local g = tnx.subgrids.get(id)
    setups[id] = nil
    if not g then return end
    tnx.subgrids.body(id, false)
    tnx.subgrids.teleport(id, { x = g.x, y = g.y, z = g.z, yaw = 0, pitch = 0, roll = 0 })
    tnx.subgrids.disassemble(id)
  end
end)

tnx.on("world_started", function() tnx.timers.every(0.5, "watch") end)

return S
