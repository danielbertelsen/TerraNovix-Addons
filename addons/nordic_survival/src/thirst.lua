-- Tørsten: 0 til 100, og på 0 tar du skade. Du drikker rett fra vannet (tasten) eller fra skinnflaska. Urent vann gir av og til vondt i magen.
local body = require("body")
local ref = body.ref
local THIRST = "nordic_survival:thirst"
local SICK = "nordic_survival:sick"
local DRY = "nordic_survival:dehydration"
local TEXT = "mod.nordic_survival."
local SKIN, RAW, BOILED, TEA = "nordic_survival:waterskin", "nordic_survival:waterskin_water", "nordic_survival:waterskin_boiled", "nordic_survival:herb_tea"
local COOLS = 15 -- det du drikker, tar litt av heten
local MINUTES = { easy = 40, normal = 20, hard = 40 / 3 } -- fra full til tom
local LOW = 25
local SKIN_DRINK = 60 -- en flaske
local SIP = 25 -- en slurk rett fra vannet
local SICK_CHANCE = 0.1
local REACH = 5

tnx.register_need({ id = THIRST, decay = 0, low = LOW, name_key = TEXT .. "thirst" })
tnx.register_damage_type({ id = DRY, bypass_armor = true })
tnx.register_status_effect({ id = SICK, duration = 60, modifiers = { speed = 0.85 } })
tnx.register_key({ id = "drink", key = "Z", text = TEXT .. "key.drink" })

local on = false
local shown = {}
local busy = {} -- drakk eller fylte dette sekundet: sekken leses bare noen ganger i sekundet, så to raske trykk ville brukt samme flaske to ganger

body.steps[#body.steps + 1] = function(p, alive)
  local id = p.id
  busy[id] = nil
  if not on or not alive then
    if shown[id] then tnx.hud.remove(id, "thirst") end
    shown[id] = nil
    return
  end
  local speed = tnx.effects.has({ player = id }, SICK) and 2 or 1 -- vondt i magen: dobbelt så tørst
  if body.hot[id] then speed = speed * 2 end
  local value = tnx.needs.set(ref(id), THIRST, (tnx.needs.get(ref(id), THIRST) or 100) - speed * 100 / (MINUTES[body.level()] * 60))
  local key = math.floor(value + 0.5)
  if shown[id] ~= key then
    shown[id] = key
    tnx.hud.set(id, "thirst", { type = "bar", text = TEXT .. "hud.thirst", value = value, max = 100, anchor = "bottom_left", order = 2, color = value < LOW and "#d0603c" or "#3f8fd0" })
  end
  body.hurt(id, value, DRY)
end

-- Nordic Environment (den krever selv en core med tnx.pollution): surt vann fra fabrikkene gjør deg alltid syk når det ikke er kokt.
local function sour_water(id)
  if not tnx.mods.is_loaded("nordic_environment") then return false end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == id then return tnx.pollution.at({ x = p.x, y = p.y, z = p.z, frame = p.frame }).ground["nordic_environment:sour_gas"] >= 60 end
  end
  return false
end

-- Gir usant når spilleren ikke er tørst (eller tørsten er av).
local function drink(id, amount, raw)
  if not on or busy[id] or (tnx.needs.get(ref(id), THIRST) or 100) > 98 then return false end
  busy[id] = true
  tnx.needs.add(ref(id), THIRST, amount)
  if body.hot[id] then tnx.needs.add(ref(id), "nordic_survival:cool", COOLS) end
  if raw and (math.random() < SICK_CHANCE or sour_water(id)) then
    tnx.effects.apply({ player = id }, SICK)
    tnx.players.message(id, TEXT .. "sick")
  end
  return true
end

local function aims_at_water(id)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == id and p.eye and p.look then
      local hit = tnx.world.raycast(p.eye, p.look, { max = REACH, fluids = true })
      return hit ~= nil and hit.block:sub(1, 10) == "base:water"
    end
  end
  return false
end

-- Drikker av en full flaske i sekken, og får den tomme igjen.
local function empty_skin(id, item)
  if tnx.inventory.count(id, item) < 1 or not drink(id, SKIN_DRINK, item == RAW) then return false end
  tnx.inventory.take(id, item, 1)
  tnx.inventory.give(id, SKIN, 1)
  return true
end

tnx.on("item_used", function(e)
  if e.item == RAW or e.item == BOILED then
    empty_skin(e.player, e.item)
  elseif e.item == TEA and not busy[e.player] and tnx.inventory.count(e.player, TEA) > 0 then -- virker også når tørsten er av
    if not drink(e.player, SKIN_DRINK) then busy[e.player] = true end
    tnx.needs.add(ref(e.player), "nordic_survival:warmth", 20)
    tnx.effects.remove({ player = e.player }, SICK)
    tnx.inventory.take(e.player, TEA, 1)
    tnx.inventory.give(e.player, SKIN, 1)
  elseif e.item == SKIN and not busy[e.player] and aims_at_water(e.player) then
    busy[e.player] = true
    tnx.inventory.take(e.player, SKIN, 1)
    tnx.inventory.give(e.player, RAW, 1)
  end
end)

tnx.on("key_pressed", function(e)
  if e.key ~= "drink" then return end
  if aims_at_water(e.player) then drink(e.player, SIP, true) return end
  if not empty_skin(e.player, BOILED) then empty_skin(e.player, RAW) end
end)

tnx.on("item_eaten", function(e)
  if not on then return end
  if tnx.world.has_tag(e.item, "#nordic_survival:drinks") then tnx.needs.add(ref(e.player), THIRST, 40)
  elseif tnx.world.has_tag(e.item, "#nordic_survival:juicy") then tnx.needs.add(ref(e.player), THIRST, 8) end
end)

local function start() on = tnx.settings.get("thirst") end
tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("player_left", function(e) shown[e.id], busy[e.id] = nil, nil end)
tnx.on("player_respawned", function(e)
  tnx.needs.set(ref(e.player), THIRST, 100)
  tnx.effects.remove({ player = e.player }, SICK)
end)
