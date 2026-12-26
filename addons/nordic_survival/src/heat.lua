-- Heteslag: 100 er kjølig nok, og på 0 tar du skade. Synker når det føles varmere enn 36 grader, og varme klær teller med. Vann på kroppen kjøler.
local body = require("body")
local ref = body.ref
local COOL = "nordic_survival:cool"
local HOT = "nordic_survival:heatstroke"
local DIZZY = "nordic_survival:dizzy"
local TEXT = "mod.nordic_survival."
local TOO_HOT = 36
local WET_COOLS = 12 -- grader når du er gjennomvåt
local LOW = 40 -- under dette blir du treg
local MINUTES = { easy = 12, normal = 6, hard = 3 } -- fra kjølig til 0 når det føles som 46 grader
local RECOVER = 1 -- per sekund i skyggen

tnx.register_need({ id = COOL, decay = 0, low = LOW, name_key = TEXT .. "cool" })
tnx.register_damage_type({ id = HOT, bypass_armor = true })
tnx.register_status_effect({ id = DIZZY, duration = 3, stacking = "replace", modifiers = { speed = 0.8 } })

local on = false
local shown = {}

local function hide(id)
  body.hot[id] = nil
  if not shown[id] then return end
  shown[id] = nil
  tnx.hud.remove(id, "heat")
  tnx.effects.remove({ player = id }, DIZZY)
end

body.steps[#body.steps + 1] = function(p, alive)
  local id = p.id
  if not on or not alive then return hide(id) end
  local f = tnx.climate.felt(ref(id))
  if not f then return end
  local over = f.temperature - WET_COOLS * f.wetness - TOO_HOT
  local before = tnx.needs.get(ref(id), COOL) or 100
  if over <= 0 and before >= 100 then return hide(id) end
  local change = over > 0 and -100 / (MINUTES[body.level()] * 60) * math.min(4, over / 10) or RECOVER
  local cool = tnx.needs.set(ref(id), COOL, before + change)
  body.hot[id] = over > 0 or nil
  local key = math.floor(cool + 0.5)
  if shown[id] ~= key then
    shown[id] = key
    tnx.hud.set(id, "heat", { type = "bar", text = TEXT .. "hud.heat", value = 100 - cool, max = 100, anchor = "bottom_left", order = 4, color = "#d8432f" })
  end
  if cool < LOW then tnx.effects.apply({ player = id }, DIZZY) end
  body.hurt(id, cool, HOT)
end

local function start() on = tnx.settings.get("heat") end
tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("player_left", function(e) shown[e.id], body.hot[e.id] = nil, nil end)
tnx.on("player_respawned", function(e) tnx.needs.set(ref(e.player), COOL, 100) end)
