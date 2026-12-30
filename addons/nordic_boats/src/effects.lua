-- Årene, motorlyden, røyken og kjølvannet. Høyst to `fx.set` per båt, bare for båter noen styrer. Lanternene står i lights.lua.
local M = "nordic_boats:"
local E = {}
local BOATS = 40 -- en addon har 128 effekter (core 819): to per båt her, og lights.lua bruker 40
local shown = {} -- båt -> true
local count = 0

function E.show(id, t, v, g, kind)
  if not shown[id] then
    if count >= BOATS then return end
    shown[id], count = true, count + 1
  end
  if not t.motor then
    tnx.fx.set("a" .. id, t.seat, { range = 64, model = { id = M .. "oars", animation = "row", speed = t.rowing and 1 or 0 },
      sound = t.rowing and "base:water_swim" or nil, volume = t.rowing and 0.4 or nil })
    return
  end
  local part = math.min(1, math.floor(math.abs(v) * 2 + 0.5) / 20)
  local engine = t.engines[1]
  if engine then
    local gas = math.abs(t.notch)
    local def = { range = 80, effect = "smoke_thin", rate = 1 + 2 * gas, offset = { x = -0.4, y = 0.6 }, sound = M .. "engine", volume = 0.45 + 0.1 * gas }
    def.pitch = 0.75 + 0.12 * gas
    tnx.fx.set("a" .. id, engine, def)
  end
  if part > 0.1 then
    local c, s, x, z = math.cos(math.rad(kind.heading or 0)), math.sin(math.rad(kind.heading or 0)), g.size.x / 2, g.size.z / 2 -- midt på hekken
    tnx.fx.set("b" .. id, { x = math.floor(x - c * (x - 0.5)), y = math.floor(kind.draft), z = math.floor(z + s * (z - 0.5)), frame = id }, { range = 80, effect = "foam", rate = 2 + 6 * part, amount = 4 + math.floor(10 * part), offset = { x = -c, y = -0.1, z = s } })
  else
    tnx.fx.remove("b" .. id)
  end
end

function E.stop(id)
  if not shown[id] then return end
  shown[id], count = nil, count - 1
  tnx.fx.remove("a" .. id)
  tnx.fx.remove("b" .. id)
end

return E
