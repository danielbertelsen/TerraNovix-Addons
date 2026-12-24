-- Strøm i skinnene: et mateskap ved sporet lades fra strømnettet (`tnx:power`) og gir strøm til alt spor som henger sammen
-- med det, RANGE blokker hver vei. Et tog med elmotor tar energien rett fra skapet det står nærmest.
local rails = require("rails")
local B = require("blocks")
local C = require("cars")
local L = {}
local NEAR, RANGE = 6, 250
local CAPACITY = 1e6       -- J i et fullt skap
local CHARGE = 5000        -- W inn fra nettet
local SCALE = 20           -- J fra skapet per kJ toget bruker: nettet i spillet er lite (et par kW), så togstrøm er skalert ned 50 ganger
local cabs = {}            -- nøkkel -> { x, y, z, level }: lagres, så et skap i ulastet land husker hva det har
local zones = {}           -- nøkkel -> { spor -> { { fra, til }, ... } }

tnx.register_grid_node({ block = B.CABINET, resource = "tnx:power", role = "storage", rate = CHARGE, discharge_rate = 0.001, capacity = CAPACITY })

local function key(e) return string.format("cab:%d:%d:%d", e.x, e.y, e.z) end

-- Sporet skapet når: utover fra punktet ved skapet, over alle skjøter og gjennom alle veksler uansett hvordan de står.
local function zone(k)
  if zones[k] then return zones[k] end
  local c, out = cabs[k], {}
  local at = rails.near(c.x + 0.5, c.y, c.z + 0.5, NEAR)[1]
  local queue, best, i = {}, {}, 1
  local function go(id, s, sign, left)
    local len = tnx.curves.get(id).length
    local stop = sign > 0 and len or 0
    local reach = math.min(left, math.abs(stop - s))
    out[id] = out[id] or {}
    table.insert(out[id], sign > 0 and { s, s + reach } or { s - reach, s })
    left = left - math.abs(stop - s)
    if left <= 0 then return end
    local p = tnx.curves.at(id, stop)
    for _, b in ipairs(tnx.curves.at_point(p.x, p.y, p.z)) do
      local from = b["end"] == "from"
      local e = b.id .. (from and "<" or ">")
      if b.profile == rails.PROFILE and left > (best[e] or 0) then
        best[e] = left
        queue[#queue + 1] = { b.id, from and 0 or tnx.curves.get(b.id).length, from and 1 or -1, left }
      end
    end
  end
  if at then
    go(at.id, at.distance, 1, RANGE)
    go(at.id, at.distance, -1, RANGE)
  end
  while queue[i] do
    go(table.unpack(queue[i]))
    i = i + 1
  end
  zones[k] = out
  return out
end

local function level(c)
  local n = tnx.grid.info(c.x, c.y, c.z)
  if n and n.level then c.level = n.level end
  return c.level, n ~= nil
end

-- Skapet med mest strøm som når punktet `s` på sporet: nøkkel, nivå (J).
function L.find(id, s)
  local found, most
  for k, c in pairs(cabs) do
    for _, part in ipairs(zone(k)[id] or {}) do
      if s >= part[1] - 0.5 and s <= part[2] + 0.5 then
        local has = level(c)
        if not most or has > most then found, most = k, has end
      end
    end
  end
  return found, most
end

-- Tar det toget bruker (kJ). False når skinnene er uten strøm.
function L.draw(loc, work)
  local k, has = L.find(loc.id, loc.s)
  local need = work * SCALE
  if not k or has < need then return false end
  local c = cabs[k]
  local _, here = level(c)
  c.level = has - need
  if here then tnx.components.set_block(c.x, c.y, c.z, "tnx:grid_node", { level = c.level }) end
  tnx.data.set(k, c)
  return true
end

-- Hvor fullt skapet er, i prosent.
function L.percent(loc)
  local _, has = L.find(loc.id, loc.s)
  return math.floor((has or 0) / CAPACITY * 100 + 0.5)
end

function L.changed() zones = {} end

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 or (e.new == B.CABINET) == (e.old == B.CABINET) then return end
  local k = key(e)
  zones[k] = nil
  if e.new ~= B.CABINET then
    cabs[k] = nil
    return tnx.data.remove(k)
  end
  cabs[k] = { x = e.x, y = e.y, z = e.z, level = 0 }
  tnx.data.set(k, cabs[k])
  if e.player ~= 0 and not rails.near(e.x + 0.5, e.y, e.z + 0.5, NEAR)[1] then C.say(e.player, "signal.none") end
end)

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    if k:sub(1, 4) == "cab:" then cabs[k] = tnx.data.get(k) end
  end
end)

return L
