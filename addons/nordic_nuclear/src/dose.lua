-- Radiation on the player: a dose from 0 to 100 that rises with what the core measures where they stand, what they carry and the air they
-- breathe, and sinks by itself. Lead, distance and the suit are what helps. Stored as a need that runs from 100 (no dose) to 0.
local GAS = require("meltdown").GAS
local P, L = "nordic_nuclear:", "nordic_nuclear.dose."
local NEED, SICK, WEAK, CAUSE = P .. "resistance", P .. "sick", P .. "weak", P .. "radiation"
local SPENT, COOLED, CASE, GEIGER, TABLETS = P .. "spent_fuel_rod", P .. "cooled_fuel_rod", P .. "lead_case", P .. "geiger_counter", P .. "iodine_tablets"
local SUIT = { head = { P .. "suit_helmet", .2 }, chest = { P .. "suit_jacket", .35 }, legs = { P .. "suit_trousers", .25 }, feet = { P .. "suit_boots", .1 } }
tnx.set_components(P .. "suit_helmet", { components = { ["tnx:clothing"] = { air = .9 } } }) -- as good as a dust mask in dirty air (docs/Forurensing.md in the game repo)
local HEAL = 60                      -- points per hour the body gets rid of, so below 60 units per hour nothing happens
local PER_ROD, PER_COOLED, PER_CASE = 400, 40, 4  -- units per hour from a spent and a cooled rod in the bag, and the rods one case takes
local PER_KPA = 300                  -- units per hour in radioactive gas
local TABLET, TABLET_WAIT = 25, 60
local FLOOR = { easy = 10, normal = 1, hard = 0 }  -- the health the damage stops at, as for hunger
local HURT_EVERY = 5

tnx.register_need({ id = NEED, decay = 0, low = 50, name_key = L .. "need" })
tnx.register_damage_type({ id = CAUSE, bypass_armor = true })
tnx.register_status_effect({ id = SICK, duration = 3, stacking = "replace", modifiers = { speed = .85 } })
tnx.register_status_effect({ id = WEAK, duration = 3, stacking = "replace", modifiers = { health = .7 } })

local function shield(id, amount) tnx.modify_block(id, { shield = amount }) end
shield("nordic_ores:lead_block", .9)
if tnx.mods.is_loaded("nordic_building_blocks") then
  for _, c in ipairs({ "red", "orange", "yellow", "lime", "green", "cyan", "light_blue", "blue", "purple", "magenta", "pink", "brown", "black", "gray", "light_gray", "white" }) do
    shield("nordic_building_blocks:concrete_" .. c, .75)
  end
end
for _, rock in ipairs({ "stone", "deepstone", "granite", "slate", "basalt" }) do
  tnx.modify_block("nordic_ores:uranium_ore_" .. rock, { radiation = 25 })
  tnx.modify_block("nordic_ores:uranium_ore_" .. rock .. "_rich", { radiation = 50 })
end
tnx.modify_block("nordic_ores:uranium_block", { radiation = 150 })
tnx.modify_block("nordic_ores:raw_uranium_block", { radiation = 100 })

local clicking, shown, sick, hurt, tablets = {}, {}, {}, {}, {}
local function ref(id) return "player:" .. id end

local function hud(id, name, value)
  shown[id] = shown[id] or {}
  local now = value and value.key
  if shown[id][name] == now then return end
  shown[id][name] = now
  if value then tnx.hud.set(id, name, value.def) else tnx.hud.remove(id, name) end
end

local function radiation(p)
  local n = tnx.climate.radiation(p.x, p.y + 1, p.z) or 0  -- nil while the land there loads
  local air = tnx.atmosphere.of(ref(p.id))
  return n + (air and air.partial and air.partial[GAS] or 0) * PER_KPA
end

local function step(p)
  local id = p.id
  if (p.frame or 0) ~= 0 then return end
  local field = radiation(p)
  local has_geiger = tnx.inventory.count(id, GEIGER) > 0
  clicking[id] = has_geiger and field >= 5 and { p = math.min(.9, math.sqrt(field) / 30), x = p.x, y = p.y, z = p.z } or nil
  hud(id, "geiger", has_geiger and { key = math.floor(field), def = { text = L .. "geiger", args = { n = math.floor(field) }, anchor = "bottom_left", order = 6,
    color = field < HEAL and "#8fc27a" or field < 600 and "#e8c84a" or "#ec5a3a" } })
  if p.mode == "creative" or p.dead then return hud(id, "dose") end
  local spent, cased = tnx.inventory.count(id, SPENT), PER_CASE * tnx.inventory.count(id, CASE)
  local cooled = math.max(0, tnx.inventory.count(id, COOLED) - math.max(0, cased - spent))
  spent = math.max(0, spent - cased)
  local through = 1
  for slot, piece in pairs(SUIT) do
    local worn = (tnx.inventory.list(id).equipment or {})[slot]
    if worn and worn.item == piece[1] then through = through - piece[2] end
  end
  local total = math.min(10000, field + spent * PER_ROD + cooled * PER_COOLED) * through
  local before = tnx.needs.get(ref(id), NEED) or 100
  if total <= HEAL and before >= 100 then return hud(id, "dose") end
  local dose = 100 - tnx.needs.set(ref(id), NEED, before - (total - HEAL) / 3600)
  hud(id, "dose", dose >= .5 and { key = math.floor(dose + .5), def = { type = "bar", text = L .. "bar", value = math.floor(dose + .5), max = 100,
    anchor = "bottom_left", order = 7, color = dose > 50 and "#ec5a3a" or "#c8d24a" } })
  if dose > 25 then
    tnx.effects.apply({ player = id }, SICK)
    if not sick[id] then tnx.players.message(id, L .. "sick") end
  end
  sick[id] = dose > 20 and (sick[id] or dose > 25) or nil
  if dose > 50 then tnx.effects.apply({ player = id }, WEAK) end
  hurt[id] = dose > 80 and (hurt[id] or 0) + 1 or 0
  if hurt[id] >= HURT_EVERY then
    hurt[id] = 0
    local health = tnx.entities.get(ref(id)).health
    if health and health > (FLOOR[tnx.rules.get("difficulty")] or 1) then tnx.players.damage(id, 1, CAUSE) end
  end
end

tnx.on("world_started", function()
  clicking, shown, sick, hurt, tablets = {}, {}, {}, {}, {}
  tnx.timers.every(1, "dose")
  tnx.timers.every(.2, "geiger")
end)
tnx.on("timer", function(e)
  if e.name == "dose" then
    for id, n in pairs(tablets) do tablets[id] = n > 1 and n - 1 or nil end
    for _, p in ipairs(tnx.players.list()) do step(p) end
  elseif e.name == "geiger" then
    for _, c in pairs(clicking) do
      if math.random() < c.p then tnx.play_sound(P .. "geiger", c.x, c.y + 1, c.z) end
    end
  end
end)
tnx.on("item_used", function(e)
  if e.item ~= TABLETS then return end
  local before = tnx.needs.get(ref(e.player), NEED) or 100
  if before >= 99.5 then return tnx.players.message(e.player, L .. "tablet_none") end
  if tablets[e.player] then return tnx.players.message(e.player, L .. "tablet_wait") end
  tablets[e.player] = TABLET_WAIT
  tnx.inventory.take(e.player, TABLETS, 1)
  tnx.needs.set(ref(e.player), NEED, before + TABLET)
  tnx.players.message(e.player, L .. "tablet")
end)
tnx.on("player_respawned", function(e) tnx.needs.set(ref(e.player), NEED, 100) end)
tnx.on("player_left", function(e) clicking[e.id], shown[e.id], sick[e.id], hurt[e.id] = nil, nil, nil, nil end)
