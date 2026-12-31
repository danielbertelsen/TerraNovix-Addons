-- Røyk: bålet slipper røyk ut i rommet mens det brenner (`emits` i blocks.json), og den går ut gjennom dører og hull. Ildstedet av stein leder røyken ut.
-- Core regner lufta per rom; her står bare hva den gjør med spilleren. «Luft» går fra 100 til 0 i røyken, og fylles fort igjen i frisk luft.
local body = require("body")
local ref = body.ref
local SMOKE = "nordic_survival:smoke"
local AIR = "nordic_survival:air"
local COUGH = "nordic_survival:coughing"
local CHOKED = "nordic_survival:smoke_death"
local TEXT = "mod.nordic_survival."
local THICK = 1 -- kPa røyk før det merkes: et bål i et rom med åpen dør blir liggende på rundt 0,5
local WORST = 3 -- kPa der det går fortest
local LOW = 50 -- under dette hoster du og går saktere
local MINUTES = { easy = 4, normal = 2, hard = 1 } -- fra frisk til 0 i tykk røyk
local RECOVER = 5 -- per sekund i frisk luft

tnx.register_fluid({ id = SMOKE, phase = "gas", density = 1.3, color = "#8a8580" })
tnx.register_need({ id = AIR, decay = 0, low = LOW, name_key = TEXT .. "air" })
tnx.register_damage_type({ id = CHOKED, bypass_armor = true })
tnx.register_status_effect({ id = COUGH, duration = 3, stacking = "replace", modifiers = { speed = 0.85 } })

local on = false
local shown, warned = {}, {}

local function hide(id)
  if not shown[id] then return end
  shown[id] = nil
  tnx.hud.remove(id, "smoke")
  tnx.effects.remove({ player = id }, COUGH)
end

body.steps[#body.steps + 1] = function(p, alive)
  local id = p.id
  if not on or not alive then return hide(id) end
  local a = tnx.atmosphere.of(ref(id))
  local smoke = a and a.partial and a.partial[SMOKE] or 0
  local before = tnx.needs.get(ref(id), AIR) or 100
  local thick = smoke >= THICK
  if not thick and before >= 100 then
    warned[id] = nil
    return hide(id)
  end
  local change = thick and -100 / (MINUTES[body.level()] * 60) * math.min(1, smoke / WORST) or RECOVER
  local air = tnx.needs.set(ref(id), AIR, before + change)
  if thick and not warned[id] then
    warned[id] = true
    tnx.players.message(id, TEXT .. "smoky")
  end
  local key = math.floor(air + 0.5) .. (thick and " smoke" or "")
  if shown[id] ~= key then
    shown[id] = key
    tnx.hud.set(id, "smoke", { type = "bar", text = TEXT .. (thick and "hud.smoke" or "hud.air"), value = air, max = 100, anchor = "bottom_left", order = 5, color = "#9a938c" })
  end
  if air < LOW then tnx.effects.apply({ player = id }, COUGH) end
  body.hurt(id, air, CHOKED)
end

local function start()
  on = tnx.settings.get("smoke")
  if not on then return end
  tnx.rooms.enable({ detect = "building" })
  tnx.atmosphere.enable({ heat_capacity = 0.7 }) -- samme som kulda ber om
end

tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("player_left", function(e) shown[e.id], warned[e.id] = nil, nil end)
tnx.on("player_respawned", function(e) tnx.needs.set(ref(e.player), AIR, 100) end)
