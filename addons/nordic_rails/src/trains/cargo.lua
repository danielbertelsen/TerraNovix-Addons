-- Lasting: ramper ved sporet og luker på vogna. Når et tog står stille med en luke inntil en rampe, flyttes varene av seg selv.
-- Bare luka lastes og losses; alle andre kister om bord er i fred. Med Nordic Logistics finnes det samme for væske.
local C = require("trains/cars")
local M = "nordic_rails:"
local REACH = 1.8            -- blokker fra midten av rampa til midten av luka: toget må stå ca. én blokk riktig
local ITEMS, LITRES = 16, 2  -- per sekund: gjenstander, og m³ væske
local F = "tnx:grid_node"

local function block(id, extra)
  local d = { id = M .. id, hardness = 1.5, density = 250, sound = "metal", color = "#5c6068", category = M .. "trains", textures = { all = M .. id } }
  for k, v in pairs(extra) do d[k] = v end
  tnx.register_block(d)
end
local RAMPS = {} -- blokk -> { hatch, load, fluid }

for _, id in ipairs({ "loading_ramp", "unloading_ramp" }) do
  local load = id == "loading_ramp"
  block(id, { storage = { slots = 54 } })
  RAMPS[M .. id] = { hatch = M .. "cargo_hatch", load = load }
end
block("cargo_hatch", { storage = { slots = 54 } })

-- Luka og rampene er små tanker i væskenettet. Den som skal tømmes, har lav prioritet, så rør og tanker trekker fra den.
if tnx.mods.is_loaded("nordic_logistics") then
  local function tank(id, priority)
    block(id, {})
    tnx.register_grid_node({ block = M .. id, resource = "tnx:fluid", role = "storage", rate = 4, capacity = 16, priority = priority })
  end
  tank("fluid_loader", 50)
  tank("fluid_unloader", -50)
  tank("fluid_hatch", 0)
  RAMPS[M .. "fluid_loader"] = { hatch = M .. "fluid_hatch", load = true, fluid = true }
  RAMPS[M .. "fluid_unloader"] = { hatch = M .. "fluid_hatch", load = false, fluid = true }
end

local ramps = {} -- nøkkel -> { x, y, z, block }

local function move_items(from, to)
  local left = ITEMS
  for item, n in pairs(tnx.containers.list(from).items or {}) do
    if left <= 0 then return end
    left = left - (tnx.containers.move(from, to, item, math.min(n, left)).moved or 0)
  end
end

local function move_fluid(from, to, hatch, load)
  -- Under lasting trekker tankene om bord fra luka, under lossing trekker luka fra dem.
  local priority = load and -50 or 50
  if (tnx.components.get_block(hatch, F) or {}).priority ~= priority then tnx.components.set_block(hatch, F, { priority = priority }) end
  local c = tnx.transport.contents(from)
  local id = c and next(c.items)
  if not id then return end
  local got = tnx.transport.extract(from, id, LITRES)
  local rest = got > 0 and got - tnx.transport.insert(to, id, got) or 0
  if rest > 0 then tnx.transport.insert(from, id, rest) end
end

-- Den nærmeste luka av riktig slag på en vogn som står stille ved rampa.
local function hatch_at(ramp, want, cars)
  local best, bd
  for id, g in pairs(cars) do
    if (g.x - ramp.x) ^ 2 + (g.z - ramp.z) ^ 2 < 144 and C.speed(id) < 0.05 then
      local p = tnx.subgrids.to_local(id, ramp.x + 0.5, ramp.y + 0.5, ramp.z + 0.5)
      for x = math.floor(p.x - REACH), math.floor(p.x + REACH) do
        for y = math.floor(p.y - REACH), math.floor(p.y + REACH) do
          for z = math.floor(p.z - REACH), math.floor(p.z + REACH) do
            local d = (x + 0.5 - p.x) ^ 2 + (y + 0.5 - p.y) ^ 2 + (z + 0.5 - p.z) ^ 2
            local at = { x = x, y = y, z = z, frame = id }
            if d <= REACH * REACH and (not bd or d < bd) and tnx.world.get_block(at) == want then best, bd = at, d end
          end
        end
      end
    end
  end
  return best
end

local function start()
  tnx.timers.cancel("cargo")
  if next(ramps) then tnx.timers.every(1, "cargo") end
end

tnx.on("timer", function(e)
  if e.name ~= "cargo" then return end
  local cars = C.all()
  for _, ramp in pairs(ramps) do
    local kind = RAMPS[ramp.block]
    local hatch = tnx.world.get_block(ramp.x, ramp.y, ramp.z) == ramp.block and hatch_at(ramp, kind.hatch, cars)
    if hatch then
      local here = { x = ramp.x, y = ramp.y, z = ramp.z }
      local from, to = kind.load and here or hatch, kind.load and hatch or here
      if kind.fluid then move_fluid(from, to, hatch, kind.load) else move_items(from, to) end
    end
  end
end)

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 or not (RAMPS[e.new] or RAMPS[e.old]) then return end
  local k = string.format("ramp:%d:%d:%d", e.x, e.y, e.z)
  ramps[k] = RAMPS[e.new] and { x = e.x, y = e.y, z = e.z, block = e.new } or nil
  tnx.data.set(k, ramps[k] and e.new or nil)
  start()
end, { blocks = { "nordic_rails:*" } })

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    local x, y, z = k:match("^ramp:(-?%d+):(-?%d+):(-?%d+)$")
    local b = x and tnx.data.get(k)
    if b and RAMPS[b] then ramps[k] = { x = tonumber(x), y = tonumber(y), z = tonumber(z), block = b } end
  end
  start()
end)
