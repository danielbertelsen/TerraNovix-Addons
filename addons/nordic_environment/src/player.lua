-- What the player notices: a line on the screen and one message for each step up, a cough and slower steps in unhealthy air, harm in the end.
-- The lungs go from 100 to 0, so there are always minutes between the first warning and any harm, and they heal in clean air.
local air = require("air")
local P, L = "nordic_environment:", "mod.nordic_environment."
local LUNGS, COUGH, CAUSE, ACID = P .. "lungs", P .. "cough", P .. "bad_air", P .. "acid_water"
local MASK, METER = P .. "mask", P .. "air_meter"
local COLORS = { "#c9c2b4", "#d9b860", "#e08a3c", "#ec5a3a" }
local MINUTES = { [3] = 10, [4] = 3 }                    -- from fresh to 0
local PACE = { easy = .5, normal = 1, hard = 2 }
local FLOOR = { easy = 10, normal = 1, hard = 0 }        -- the health the harm stops at, as for hunger
local MASK_LETS, HEAL, LOW, HURT_EVERY = .1, 1, 50, 5

tnx.register_need({ id = LUNGS, decay = 0, low = LOW, name_key = L .. "lungs" })
tnx.register_damage_type({ id = CAUSE, bypass_armor = true })
tnx.register_damage_type({ id = ACID, bypass_armor = true })
tnx.register_status_effect({ id = COUGH, duration = 3, stacking = "replace", modifiers = { speed = .85 } })

local shown, told, hurt = {}, {}, {}
local function ref(id) return "player:" .. id end
local function difficulty()
  local d = tnx.rules.get("difficulty")
  return FLOOR[d] and d or "normal"
end

local function hud(id, name, key, def)
  shown[id] = shown[id] or {}
  if shown[id][name] == key then return end
  shown[id][name] = key
  if key then tnx.hud.set(id, name, def) else tnx.hud.remove(id, name) end
end

local function harm(id, name, now, cause)
  local key = id .. name
  hurt[key] = now and (hurt[key] or 0) + 1 or nil
  if (hurt[key] or 0) < HURT_EVERY then return end
  hurt[key] = 0
  local health = tnx.entities.get(ref(id)).health
  if health and health > FLOOR[difficulty()] then tnx.players.damage(id, 1, cause) end
end

local function step(p)
  local id, there = p.id, tnx.pollution.at(p.x, p.y + 1, p.z)
  if (p.frame or 0) ~= 0 then there = tnx.pollution.at({ x = p.x, y = p.y + 1, z = p.z, frame = p.frame }) end
  local level = air.level(there)
  hud(id, "air", level > 0 and level or nil, { text = L .. "level" .. level, anchor = "bottom_left", order = 8, color = COLORS[level] })
  if level > (told[id] or 0) then tnx.players.message(id, L .. "told" .. level) end
  told[id] = level > 0 and math.max(level, told[id] or 0) or nil
  local dust = there.air[air.DUST] and there.air[air.DUST] + there.ground[air.DUST] or 0
  if dust >= 1 then  -- the dose and the Geiger counter of Nordic Nuclear read this
    tnx.climate.add_source("dust_" .. tostring(id):lower():gsub("[^a-z0-9_]", "_"), { x = p.x, y = p.y + 1, z = p.z, frame = p.frame },
      { radiation = math.min(10000, dust), radius = 1, flat = true, seconds = 3 })
  end
  local alive = p.mode ~= "creative" and not p.dead
  local wet = alive and there.ground[air.SOUR] >= air.BAD_WATER and (tnx.world.get_block({ x = math.floor(p.x), y = math.floor(p.y + .2), z = math.floor(p.z), frame = p.frame }) or ""):sub(1, 10) == "base:water"
  if wet and not told[id .. "water"] then tnx.players.message(id, L .. "acid") end
  told[id .. "water"] = wet or nil
  harm(id, "water", wet, ACID)

  local before = tnx.needs.get(ref(id), LUNGS) or 100
  if not alive or (level < 3 and before >= 100) then
    harm(id, "air", false)
    return hud(id, "lungs")
  end
  local change = HEAL
  if level >= 3 then
    local worn = (tnx.inventory.list(id).equipment or {}).head
    change = -100 / (MINUTES[level] * 60) * PACE[difficulty()] * (worn and worn.item == MASK and MASK_LETS or 1)
  end
  local lungs = tnx.needs.set(ref(id), LUNGS, before + change)
  hud(id, "lungs", math.floor(lungs + .5), { type = "bar", text = L .. "lungs", value = math.floor(lungs + .5), max = 100, anchor = "bottom_left", order = 9, color = "#a8a29a" })
  if lungs < LOW then tnx.effects.apply({ player = id }, COUGH) end
  harm(id, "air", lungs <= 0, CAUSE)
end

tnx.on("world_started", function()
  shown, told, hurt = {}, {}, {}
  tnx.timers.every(1, "breathe")
end)
tnx.on("timer", function(e)
  if e.name ~= "breathe" then return end
  for _, p in ipairs(tnx.players.list()) do
    if air.on() then step(p) else hud(p.id, "air") hud(p.id, "lungs") end
  end
end)

tnx.on("item_used", function(e)
  if e.item ~= METER then return end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == e.player then
      local there = tnx.pollution.at({ x = p.x, y = p.y + 1, z = p.z, frame = p.frame })
      tnx.players.message(p.id, L .. "meter", { soot = math.floor(there.air[air.SOOT]), sour = math.floor(there.air[air.SOUR]), ground = math.floor(there.ground[air.SOUR]),
        level = L .. "level" .. air.level(there), water = L .. (there.ground[air.SOUR] >= air.BAD_WATER and "water_bad" or "water_good") })
    end
  end
end)
tnx.on("player_respawned", function(e) tnx.needs.set(ref(e.player), LUNGS, 100) end)
tnx.on("player_left", function(e) shown[e.id], told[e.id], told[e.id .. "water"], hurt[e.id .. "air"], hurt[e.id .. "water"] = nil, nil, nil, nil, nil end)
