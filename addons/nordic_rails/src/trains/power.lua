-- Vekt, trekkraft og brensel. Masse i tonn, kraft i kN, så kraft / masse er blokker/s².
local B = require("trains/blocks")
local C = require("trains/cars")
local P = {}
local GRIP, POWER = 200, 1600   -- per drivboggi: det hjulene får tak til, og motoren (kN x blokker/s). Over 8 blokker/s er det motoren som setter grensen
local BOGIE = 5                 -- tonn per boggi
local BRAKES = 250              -- bremsekraft per vogn
local BRAKE_MIN, BRAKE_MAX, PULL_MAX = 0.8, 2.5, 2
local ITEM = 0.005               -- tonn per ting med vekt 1 (`weight` på gjenstanden, det vanlige): en full lasteluke (54 stabler à 64) er da ca. 17 tonn
local GRAVITY, DRAG = 9.81, 0.02
local IDLE = 5                  -- kW en elmotor bruker så lenge den har pådrag
local BURN = 0.5                -- sekunder ovnsbrensel per sekund, per trinn og drivboggi: en kull går 320 blokker med to drivboggier i toppfart
local FUEL = { { "base:coal", 80 }, { "#base:logs", 15 }, { "#base:planks", 15 }, { "base:stick", 5 } } -- som i ovnen
-- Fulle jerrykanner fra Nordic Oil: { vare, sekunder, tom kanne }. Én kanne varer lenger enn en full stabel kull.
if tnx.mods.is_loaded("nordic_oil") then
  local can = "nordic_oil:jerry_can"
  FUEL[#FUEL + 1] = { can .. "_nordic_oil_diesel", 7200, can }
  FUEL[#FUEL + 1] = { can .. "_nordic_oil_petrol", 5400, can }
end
local fire = {}                 -- vogn med kasse (tekst) -> sekunder igjen. Lagres når en kanne åpnes og når verden lukkes
local function save() tnx.data.set("fire", fire) end
tnx.on("world_started", function() fire = tnx.data.get("fire") or {} end)
tnx.on("world_stopping", save)

local weights                   -- vare -> vekt, bare de som ikke veier 1 (items.list, core 849)
local function weight(id)
  if not weights then
    weights = {}
    for _, i in ipairs(tnx.items.list()) do if i.weight ~= 1 then weights[i.id] = i.weight end end
  end
  return weights[id] or 1
end

local holds = {}                -- blokk -> false når den ikke kan ha noe i seg

-- Tonn i en kiste, kasse, tank eller maskin om bord, eller nil når blokka ikke har plass til noe. Væske veier det den veier per m³.
local function cargo(at)
  local r = tnx.containers.list(at)
  local items = r.ok and (r.items or {})
  if not items then
    local c = tnx.transport.contents(at)
    items = c and c.items
  end
  if not items then return nil end
  local sum = 0
  for id, n in pairs(items) do
    local fluid = tnx.fluids.get(id)
    sum = sum + n * (fluid and (fluid.density or 0) / 1000 or ITEM * weight(id))
  end
  return sum
end

-- Leses når toget starter eller kobles om: { cars, mass, brake, boxes, electric }.
function P.weigh(train)
  local l = { cars = #train.cars, mass = 0, boxes = {} }
  for _, id in ipairs(train.cars) do
    local g = tnx.subgrids.get(id)
    local r = tnx.subgrids.body(id, { gravity = false }) -- bare for å få massen: slås av igjen med en gang
    tnx.subgrids.body(id, false)
    l.mass = l.mass + (r.mass or 0) / 1000 + BOGIE * #C.bogies(id)
    local s = tnx.world.scan({ x = 0, y = 0, z = 0, frame = id }, { x = g.size.x - 1, y = g.size.y + 3, z = g.size.z - 1, frame = id }, { positions = true, max = 4096 })
    for _, p in ipairs(s.positions or {}) do
      local at = { x = p.x, y = p.y, z = p.z, frame = id }
      if p.block == B.ELECTRIC then l.electric = true elseif p.block == B.FUEL then l.boxes[#l.boxes + 1] = at end
      if holds[p.block] ~= false then
        local tons = cargo(at)
        holds[p.block] = tons ~= nil
        l.mass = l.mass + (tons or 0)
      end
    end
  end
  l.brake = math.max(BRAKE_MIN, math.min(BRAKE_MAX, BRAKES * l.cars / l.mass))
  return l
end

-- Høyeste fart toget klarer i denne bakken (0: for tungt), og hvor fort farten øker eller synker.
function P.pull(w, drives, v, grade)
  local against = w.mass * (GRAVITY * grade + DRAG)
  local a = (math.min(drives * GRIP, drives * POWER / math.max(v, 0.1)) - against) / w.mass
  local most = against <= 0 and math.huge or against >= drives * GRIP and 0 or drives * POWER / against
  return most, math.max(0.05, math.min(PULL_MAX, math.abs(a)))
end

-- Arbeidet (kJ) motorene gjør på `seconds` sekunder: vekta opp i fart, opp bakken og mot friksjonen.
function P.work(w, drives, v, gain, grade, seconds)
  local force = w.mass * (math.max(0, gain) / seconds + GRAVITY * grade + DRAG)
  return math.max(IDLE, math.min(drives * POWER, force * v)) * seconds
end

-- Sekunder ovnsbrensel i kassene.
function P.fuel(w)
  local sum = 0
  for _, box in ipairs(w.boxes) do
    sum = sum + (fire[tostring(box.frame)] or 0)
    for _, f in ipairs(FUEL) do sum = sum + f[2] * (tnx.containers.count(box, f[1]).count or 0) end
  end
  return sum
end

-- Hvor mange minutter brenselet varer på fullt pådrag.
function P.minutes(w, drives, top) return math.floor(P.fuel(w) / (BURN * top * math.max(1, drives)) / 60) end

-- Brenner for `seconds` sekunder. False når alle kassene er tomme.
function P.burn(w, drives, notch, seconds)
  local need = BURN * drives * notch * seconds
  for _, box in ipairs(w.boxes) do
    local key = tostring(box.frame)
    local left, opened = fire[key] or 0, false
    for _, f in ipairs(FUEL) do
      while left < need do
        local r = tnx.containers.extract(box, f[1], 1)
        if not r.ok or (r.moved or 0) < 1 then break end
        left = left + f[2]
        if f[3] then
          tnx.containers.insert(box, f[3], 1)
          opened = true
        end
      end
    end
    fire[key] = left > need and left - need or nil
    if opened then save() end
    if left >= need then return true end
    need = need - left
  end
  return false
end

return P
