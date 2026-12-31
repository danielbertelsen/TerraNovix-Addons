-- Det som synes og høres av et tog i drift: hjul som snurrer, motor, skinnelyd og eksos. Alt er `fx.set` på kjøretøyene, så
-- spillet flytter og tegner det selv; her velges bare hva som skal gå, to ganger i sekundet mens et tog kjører.
local B = require("trains/blocks")
local C = require("trains/cars")
local M = "nordic_rails:"
local E = {}
-- En addon har 128 effekter (core 819). Resten av boggiene viser hjulene som blokker, uten snurring.
local BOGIES, SMOKES = 96, 24
local PER_CAR = 2
local wheels, count = {}, 0 -- boggi -> { rpm, seen }
local smoking = {}          -- effekt-id -> true
local now = 0

local function set_wheels(b, sound)
  local g = tnx.subgrids.get(b)
  local w = wheels[b]
  if not g then return E.forget(b) end
  local yaw = math.rad(g.yaw)
  local v = g.velocity.x * math.cos(yaw) - g.velocity.z * math.sin(yaw) -- langs boggiens egen +x
  -- 0,4 blokker radius. Runde tall, så et tog i jevn fart ikke sender noe nytt.
  w.rpm = math.abs(v) < 0.05 and 0 or -48 * (v > 0 and 1 or -1) * math.max(0.5, math.floor(math.abs(v) / 2 + 0.5))
  local def = { range = 64, model = {} }
  for i, x in ipairs({ -1, 1 }) do
    def.model[i] = { id = M .. "wheelset", texture = M .. "wheel", offset = { x = x }, pivot = { x = 0.5, y = 0.4, z = 0.5 },
      spin = { axis = "z", rpm = w.rpm } }
  end
  if sound == "engine" or (sound == "rolling" and w.rpm ~= 0) then
    local part = math.min(1, math.abs(w.rpm) / 480)
    def.sound, def.volume, def.pitch = M .. sound, 0.4 + 0.5 * part, (sound == "engine" and 0.8 or 0.6) + 0.7 * part
  end
  tnx.fx.set("w" .. b, { x = 1, y = 0, z = 1, frame = b }, def)
end

-- Plass til en boggi til: den som har stått stille lengst, gir fra seg plassen.
local function room()
  if count < BOGIES then return true end
  local old
  for b, w in pairs(wheels) do
    if w.rpm == 0 and w.seen < now and (not old or w.seen < wheels[old].seen) then old = b end
  end
  if old then E.forget(old) end
  return old ~= nil
end

-- Kjøretøyet er tatt opp.
function E.forget(b)
  if not wheels[b] then return end
  tnx.fx.remove("w" .. b)
  wheels[b], count = nil, count - 1
end

C.gone = E.forget

local function exhausts(cars)
  local out = {}
  for _, id in ipairs(cars) do
    local g = tnx.subgrids.get(id)
    local s = g and tnx.world.scan({ x = 0, y = 0, z = 0, frame = id }, { x = g.size.x - 1, y = g.size.y + 3, z = g.size.z - 1, frame = id }, { blocks = { B.EXHAUST } })
    for i = 1, math.min(PER_CAR, s and #s.positions or 0) do
      local p = s.positions[i]
      out[#out + 1] = { id = "s" .. id .. "_" .. i, at = { x = p.x, y = p.y, z = p.z, frame = id } }
    end
  end
  return out
end

-- Viser alle togene i drift. `trains` er tabellen i drive.lua; `cars` og `drives` settes av `run` der.
function E.show(trains)
  now = now + 1
  local sound, smoke, pipes = {}, {}, {}
  for _, t in pairs(trains) do
    local engine = t.drives and t.drives > 0 and not t.live -- på strøm høres og ryker det ikke
    for _, car in ipairs(t.cars or {}) do
      for i, b in ipairs(C.bogies(car)) do
        if wheels[b] or room() then
          if not wheels[b] then wheels[b], count = { rpm = 0 }, count + 1 end
          wheels[b].seen = now
          if engine and C.driven(b) then sound[b], engine = "engine", false elseif i == 1 then sound[b] = "rolling" end
        end
      end
    end
    if t.drives and t.drives > 0 and not t.live then
      if not t.pipes or now % 10 == 0 or t.pipes_of ~= #t.cars then t.pipes, t.pipes_of = exhausts(t.cars), #t.cars end
      for _, p in ipairs(t.pipes) do
        if #pipes < SMOKES then
          local pull = math.abs(t.notch)
          pipes[#pipes + 1], smoke[p.id] = p, true
          p.def = { effect = pull > 0 and "smoke" or "smoke_thin", rate = 1 + pull * 1.5, offset = { y = 0.5 }, range = 96, size = pull > 0 and 1 or 0.6 }
        end
      end
    end
  end
  for id in pairs(smoking) do
    if not smoke[id] then tnx.fx.remove(id) end
  end
  smoking = smoke
  -- Satt ut etter at de gamle er fjernet: en ny effekt over grensen er en feil, og etter 25 feil slås hele addonen av.
  for _, p in ipairs(pipes) do tnx.fx.set(p.id, p.at, p.def) end
  for b in pairs(wheels) do set_wheels(b, sound[b]) end
end

return E
