-- Bier: en bisverm i en bikube lager vokskaker av blomstene rundt. Kuba er en maskin der svermen må være i plassen `swarm`;
-- farten følger blomstene og været, og om vinteren står den. Svermer finnes når spilleren slår ned blomster eller løv.
local window = require("window")
local art = require("art")
local sky = require("sky")
local TEXT = window.TEXT
local HIVE, SWARM, COMB = "nordic_farming:beehive", "nordic_farming:bee_swarm", "nordic_farming:honeycomb"
local FLOWERS = "#nordic_farming:bee_flowers"
local MAX_COMBS, FULL_SPEED, SECONDS = 16, 12, 240
local CHANCE = 0.03
local LEAVES = { oak_leaves = true, birch_leaves = true, alder_leaves = true, aspen_leaves = true, rowan_leaves = true, willow_leaves = true }

if tnx.mods.is_loaded("nordic_biomes") then
  local list = {}
  for _, f in ipairs({ "heather", "bilberry", "oxeye_daisy", "harebell", "red_clover", "moss_campion", "dandelion", "cornflower", "buttercup",
    "rosebay_willowherb", "thistle", "wood_anemone", "lily_of_the_valley", "marsh_marigold", "yarrow" }) do
    list[#list + 1] = "nordic_biomes:" .. f
  end
  tnx.add_to_tag("nordic_farming:bee_flowers", list)
end

tnx.register_particle({ id = "nordic_farming:bee", amount = 1, lifetime = 2.5, speed = 0.6, spread = 180, gravity = 0, size = 0.16, area = 0.6 })
tnx.register_machine({
  id = HIVE, block = HIVE, screen = false,
  buffers = { [COMB] = { capacity = MAX_COMBS, port = "out" } },
  slots = { swarm = { accepts = { SWARM }, capacity = 1, port = "none" } },
  update = { away = 30, wake = true },
  fx = { working = { effect = "nordic_farming:bee", rate = 1.5, offset = { y = 0.3 }, sound = "nordic_farming:bees", range = 16 } },
})
tnx.register_machine_recipe({ id = "nordic_farming:make_honeycomb", machine = HIVE, time = SECONDS, needs = { swarm = 1 }, outputs = { [COMB] = 1 } })
tnx.register_update({ block = HIVE, near = 10, away = 60, wake = true })

local function count_flowers(p)
  local n = 0
  for _, c in pairs(tnx.world.scan(p.x - 5, p.y - 3, p.z - 5, p.x + 5, p.y + 3, p.z + 5, { blocks = { FLOWERS }, max = 1 }).counts) do n = n + c end
  return n
end

-- Setter farten etter blomster, vær og årstid. Gir antall blomster.
local function refresh(p, info)
  info = info or tnx.machines.info(p.x, p.y, p.z)
  if not info then return 0 end
  local flowers = count_flowers(p)
  local speed = math.min(1, flowers / FULL_SPEED)
  if sky.raining(p) then speed = speed / 2 end
  local on = speed > 0 and not sky.winter()
  if info.enabled ~= on or (on and math.abs(info.speed - speed) > 0.001) then
    tnx.machines.configure(p.x, p.y, p.z, { enabled = on, speed = on and speed or 1 })
  end
  return flowers
end

tnx.on("block_update", function(e)
  if e.block == HIVE and (e.frame or 0) == 0 then refresh(e) end
end)

local function has_swarm(info)
  return info.slots.swarm.item ~= nil
end

local function render(s, info)
  local w = {}
  local function add(t) w[#w + 1] = t end
  local alive, flowers = has_swarm(info), refresh(s, info)
  local combs = math.floor(info.buffers[COMB].amount)
  local percent = alive and math.floor((info.progress or 0) * 100 + 0.5) or 0
  local key = not alive and "empty" or combs >= MAX_COMBS and "full" or sky.winter() and "winter" or flowers == 0 and "no_flowers" or "working"
  add(art.hive(combs, MAX_COMBS, percent, key == "working"))
  add({ type = "label", id = "state", text = TEXT .. "hive." .. key, args = { percent = percent }, size = 19,
    color = key == "working" and "#e7b36a" or (key == "full" or key == "no_flowers") and "#ec957d" or "#dbc6a9" })
  add({ type = "label", id = "flowers", text = TEXT .. "hive.flowers", args = { n = math.min(flowers, FULL_SPEED), max = FULL_SPEED }, size = 16, color = "#9cc48a" })
  add({ type = "label", id = "hint", text = TEXT .. (alive and "hive.flowers_hint" or "hive.empty_hint"), size = 14, color = "#a99d8d" })
  add({ type = "button", id = "swarm", text = TEXT .. (alive and "hive.take" or "hive.put") })
  add({ type = "label", id = "lab_out", text = TEXT .. "hive.combs", size = 15, color = "#a99d8d" })
  add({ type = "slots", id = "output", size = 1, can_put = false, machine = { x = s.x, y = s.y, z = s.z, buffers = { COMB } } })
  return w
end

local function action(s, e)
  if e.button ~= "swarm" then return end
  if has_swarm(tnx.machines.info(s.x, s.y, s.z)) then
    tnx.machines.set_slot(s.x, s.y, s.z, "swarm", nil)
    tnx.inventory.give(e.player, SWARM, 1)
  elseif tnx.inventory.count(e.player, SWARM) > 0 then
    tnx.inventory.take(e.player, SWARM, 1)
    tnx.machines.set_slot(s.x, s.y, s.z, "swarm", SWARM, 1)
    refresh(s)
    tnx.players.message(e.player, TEXT .. "hive.moved_in")
  else
    tnx.players.message(e.player, TEXT .. "hive.no_swarm")
  end
end

window.define(HIVE, { window = "hive", width = 720, render = render, action = action })

tnx.on("block_changed", function(e)
  if (e.player or 0) == 0 or e.old == e.new then return end
  if not (LEAVES[e.old:match(":(.*)") or ""] or tnx.world.has_tag(e.old, FLOWERS)) then return end
  if math.random() >= CHANCE or sky.winter() then return end
  tnx.items.drop(SWARM, 1, e.x + 0.5, e.y + 0.3, e.z + 0.5)
  tnx.players.message(e.player, TEXT .. "swarm_found")
end, { player = true })
