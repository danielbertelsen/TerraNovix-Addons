-- Punkt 791: pollinering, kompost som gjødsel, vanningsanlegg og innhøster. Veksten selv går i motoren (crops.json); her
-- skjer bare det sjeldne: et hugg, et klikk, eller en blokk som får sin oppdatering hvert tiende sekund.
local data = require("data")
local sky = require("sky")
local window = require("window")
local P = "nordic_farming:"
local HARVESTER, SPRINKLER, COMPOST, HIVE = P .. "harvester", P .. "sprinkler", P .. "compost", P .. "beehive"
local REACH = 4
local BOOST = 480 -- snittsekunder til vanningsanlegget gir en plante ett trinn ekstra
local LAMP_BOOST = 120 -- det samme for vekstlampa: den koster strøm, så den skal merkes (punkt 942)

-- blokk -> neste trinn, og moden blokk -> det den gir
local NEXT, RIPE = {}, {}
local function crop(base, item, seed, min, max)
  NEXT[base .. "_1"], NEXT[base .. "_2"] = base .. "_2", base .. "_3"
  RIPE[base .. "_3"] = { sow = base .. "_1", item = item, seed = seed, min = min, max = max }
end
for _, c in ipairs(data.crops) do crop(P .. c.id, P .. c.id, c.seed, c.min, c.max) end
crop("base:wheat", "base:wheat", "base:wheat_seeds", 1, 2)

local function list(map)
  local t = {}
  for k in pairs(map) do t[#t + 1] = k end
  table.sort(t)
  return t
end
local YOUNG, MATURE = list(NEXT), list(RIPE)

local function around(p, reach, dy, blocks)
  return tnx.world.scan(p.x - reach, p.y - dy, p.z - reach, p.x + reach, p.y + dy, p.z + reach, { blocks = blocks, max = 256 }).positions
end

-- Pollinering: en bikube med sverm inntil 6 blokker unna gir halvparten av plantene én ekstra.
local function bonus(p)
  if math.random() < 0.5 then return 0 end
  for _, h in ipairs(around(p, 6, 3, { HIVE })) do
    local info = tnx.machines.info(h.x, h.y, h.z)
    if info and info.slots.swarm.item then return 1 end
  end
  return 0
end

tnx.on("block_changed", function(e)
  local r = RIPE[e.old]
  if not r or (e.player or 0) == 0 or (e.frame or 0) ~= 0 or (e.new ~= "air" and e.new ~= "base:air") then return end
  if bonus(e) > 0 then tnx.items.drop(r.item, 1, e.x + 0.5, e.y + 0.3, e.z + 0.5) end
end, { player = true })

-- Kompost på en umoden plante gir ett trinn med en gang.
tnx.on("item_used", function(e)
  if e.item ~= COMPOST or not e.has_target or (e.frame or 0) ~= 0 then return end
  local to = NEXT[tnx.world.get_block(e.x, e.y, e.z)]
  if not to or tnx.inventory.count(e.player, COMPOST) < 1 then return end
  if not tnx.areas.can("player:" .. e.player, "use", { x = e.x, y = e.y, z = e.z }).allowed then return end
  tnx.inventory.take(e.player, COMPOST, 1)
  tnx.world.set_block(e.x, e.y, e.z, to)
end)

-- Vanningsanlegget trenger vann inntil seg (ved siden av eller under).
local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 0, -1, 0 } }
local function wet(p)
  for _, d in ipairs(SIDES) do
    if tnx.world.get_block(p.x + d[1], p.y + d[2], p.z + d[3]):match("^base:water") then return true end
  end
  return false
end

-- Maskinene rører bare planter i samme område som de selv står i, så ingen høster inn på en annens tomt utenfra.
local function area_of(p)
  local a = tnx.areas.at({ x = p.x, y = p.y, z = p.z })[1]
  return a and a.id
end

-- Med Nordic Power på går vanningsanlegget på strøm, og vekstlampa finnes (punkt 775).
local POWERED = tnx.mods.is_loaded("nordic_power")
local SPRINKLER_W, LAMP_W = 100, 200
local LAMP, LAMP_ON = P .. "grow_lamp", P .. "grow_lamp_on"

local function fed(p, watts)
  local i = tnx.grid.info(p.x, p.y, p.z)
  return i and math.abs(i.flow or 0) >= watts / 2
end

-- Gir umodne planter rundt `p` en sjanse til ett trinn til.
local function boost(p, dt, seconds)
  local chance, own = 1 - math.exp(-dt / seconds), area_of(p)
  for _, q in ipairs(around(p, REACH, 1, YOUNG)) do
    if math.random() < chance and area_of(q) == own then tnx.world.set_block(q.x, q.y, q.z, NEXT[q.block]) end
  end
end

local function water(p, dt)
  if sky.winter() or not wet(p) then return end
  if POWERED and not fed(p, SPRINKLER_W) then return end
  boost(p, dt, BOOST)
end

if POWERED then
  tnx.register_grid_node({ block = SPRINKLER, resource = "tnx:power", role = "consumer", rate = SPRINKLER_W, accepts = { min = 200, max = 260 } })
  -- Vekstlampa: to blokker med samme strømnode, mørk uten strøm og lysende med. Den driver plantene også om vinteren.
  local NODE = P .. "grow_lamp_node"
  tnx.register_grid_node_type({ id = NODE, resource = "tnx:power", role = "consumer", rate = LAMP_W, accepts = { min = 200, max = 260 } })
  for _, b in ipairs({ { LAMP, "#5d5566" }, { LAMP_ON, "#f3c9ff", light = 14, light_color = "#e9b8ff", placeable = false, drops = LAMP } }) do
    tnx.register_block({ id = b[1], category = P .. "farming", shape = "cube", hardness = 0.6, sound = "glass", color = b[2],
      textures = { all = b[1] }, light = b.light, light_color = b.light_color, placeable = b.placeable, drops = b.drops })
    tnx.bind_grid_node({ block = b[1], node_type = NODE })
    tnx.register_update({ block = b[1], near = 2, away = 60 })
  end
  tnx.register_recipe({ id = LAMP, type = "shapeless", station = "base:workbench",
    ingredients = { { item = "base:glass", count = 3 }, { item = "base:iron_ingot", count = 2 }, { item = "base:copper_ingot", count = 1 } },
    result = { item = LAMP, count = 1 } })
end

-- `dt` er tiden siden sist; lampa bytter utseende når strømmen kommer eller går.
local function lamp(e)
  local on = fed(e, LAMP_W)
  if on then boost(e, e.dt, LAMP_BOOST) end
  local want = on and LAMP_ON or LAMP
  if want ~= e.block and tnx.grid.info(e.x, e.y, e.z) then tnx.grid.set_variant(e.x, e.y, e.z, want) end
end

-- Innhøster: høster og sår på nytt. Ett frø (eller én rot) går med til såingen.
local function harvest(p)
  local own = area_of(p)
  for _, q in ipairs(around(p, REACH, 1, MATURE)) do
    local r = RIPE[q.block]
    if area_of(q) == own then
      local out = { [r.item] = math.random(r.min, r.max) + bonus(q) }
      if r.seed == r.item then
        out[r.item] = out[r.item] + (math.random() < 0.5 and 1 or 0) - 1
      else
        out[r.seed] = math.random(1, 2) - 1
      end
      local info, fits = tnx.machines.info(p.x, p.y, p.z), true
      if not info then return end
      for item, n in pairs(out) do fits = fits and info.buffers[item].amount + n <= info.buffers[item].capacity end
      if fits then
        for item, n in pairs(out) do if n > 0 then tnx.machines.insert(p.x, p.y, p.z, item, n) end end
        tnx.world.set_block(q.x, q.y, q.z, r.sow)
      end
    end
  end
end

local buffers, stored = {}, {}
for _, r in pairs(RIPE) do
  for _, item in ipairs({ r.item, r.seed }) do
    if not buffers[item] then
      buffers[item] = { capacity = 64, port = "out" }
      stored[#stored + 1] = item
    end
  end
end
table.sort(stored)
tnx.register_machine({ id = HARVESTER, block = HARVESTER, screen = false, buffers = buffers })
tnx.register_update({ block = HARVESTER, near = 10, away = 60, wake = true })
tnx.register_update({ block = SPRINKLER, near = 10, away = 60, wake = true })

tnx.on("block_update", function(e)
  if (e.frame or 0) ~= 0 then return end
  if e.block == HARVESTER then
    if tnx.io.read(e.x, e.y, e.z, "run") ~= false then harvest(e) end -- en styringsluke eller PLS kan stoppe den
  elseif e.block == SPRINKLER then water(e, e.dt)
  elseif e.block == LAMP or e.block == LAMP_ON then lamp(e) end
end)

window.define(HARVESTER, { window = "harvester", width = 560, action = function() end, render = function(s)
  return {
    { type = "label", id = "hint", text = window.TEXT .. "harvester.hint", size = 14, color = "#a99d8d" },
    { type = "label", id = "lab_out", text = window.TEXT .. "harvester.store", size = 15, color = "#a99d8d" },
    { type = "slots", id = "output", size = 32, columns = 8, can_put = false, machine = { x = s.x, y = s.y, z = s.z, buffers = stored } },
  }
end })
