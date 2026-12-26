-- Varmebehovet: 0 til 100. Synker når følt temperatur med klær er under 5 grader og stiger over 10. Regnes én gang i sekundet per spiller.
local body = require("body")
local ref = body.ref
local WARMTH = "nordic_survival:warmth"
local CHILLED = "nordic_survival:chilled"
local COLD = "nordic_survival:cold"
local TEXT = "mod.nordic_survival."
local FREEZE, WARM = 5, 10
local SLOW = 30 -- under dette blir du treg
local MINUTES = { easy = 12, normal = 6, hard = 3 } -- fra varm til 0 ved -10 grader

tnx.register_need({ id = WARMTH, decay = 0, low = SLOW, name_key = TEXT .. "warmth" })
tnx.register_damage_type({ id = COLD, bypass_armor = true })
tnx.register_status_effect({ id = CHILLED, duration = 3, max_level = 2, stacking = "replace", modifiers = { speed = 0.8 } })

local on = false
local shown = {} -- spiller -> hva stolpene viser nå

local function hide(id)
  if not shown[id] then return end
  shown[id] = nil
  tnx.hud.remove(id, "warmth")
  tnx.hud.remove(id, "wetness")
  tnx.effects.remove({ player = id }, CHILLED)
end

-- Endringen i varme per sekund ved en følt temperatur.
local function change(felt)
  if felt < FREEZE then
    local full = 100 / (MINUTES[body.level()] * 60) -- ved -10; dobbelt så fort ved -25, høyst fire ganger
    return -full * math.min(4, (FREEZE - felt) / (FREEZE + 10))
  end
  if felt > WARM then return math.min(1.5, 0.2 + (felt - WARM) * 0.1) end -- 0 til 100 på 83 sekunder ved 20 grader
  return 0
end

local function show(id, warmth, f)
  local wet = math.floor(f.wetness * 20 + 0.5) * 5
  local degrees = math.floor(f.temperature + 0.5)
  local key = math.floor(warmth + 0.5) .. " " .. degrees .. " " .. wet
  if shown[id] == key then return end
  shown[id] = key
  tnx.hud.set(id, "warmth", { type = "bar", text = TEXT .. "hud.warmth", args = { degrees = degrees }, value = warmth, max = 100, anchor = "bottom_left", order = 1,
    color = warmth < SLOW and "#5aa9e6" or "#e08a3c" })
  if wet >= 5 then
    tnx.hud.set(id, "wetness", { type = "bar", text = TEXT .. "hud.wetness", value = wet, max = 100, anchor = "bottom_left", order = 3, color = "#7d93a6" })
  else
    tnx.hud.remove(id, "wetness")
  end
end

body.steps[#body.steps + 1] = function(p, alive)
  if not on or not alive then return hide(p.id) end
  local f = tnx.climate.felt(ref(p.id))
  if not f then return end
  local before = tnx.needs.get(ref(p.id), WARMTH) or 100
  local warmth = tnx.needs.set(ref(p.id), WARMTH, before + change(f.temperature))
  show(p.id, warmth, f)
  if warmth < SLOW then
    tnx.effects.apply({ player = p.id }, CHILLED, { level = warmth < SLOW / 3 and 2 or 1 })
  elseif before < SLOW then
    tnx.effects.remove({ player = p.id }, CHILLED)
  end
  body.hurt(p.id, warmth, COLD)
end

local function start()
  on = tnx.settings.get("cold")
  if not on then return end
  tnx.rooms.enable({ detect = "building" })
  tnx.atmosphere.enable({ heat_capacity = 0.7 }) -- et rom på 5 x 5 x 3 med et ildsted er varmt på rundt to minutter
end

tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("player_left", function(e) shown[e.id] = nil end)
tnx.on("player_respawned", function(e)
  tnx.needs.set(ref(e.player), WARMTH, 100)
  tnx.climate.set_wetness(ref(e.player), 0)
end)
-- Varm mat varmer litt.
tnx.on("item_eaten", function(e)
  if on and tnx.world.has_tag(e.item, "#nordic_survival:hot_food") then tnx.needs.add(ref(e.player), WARMTH, 15) end
end)
tnx.on("weather_warning", function(e)
  if not on then return end
  for _, p in ipairs(tnx.players.list()) do
    if p.mode ~= "creative" and (p.frame or 0) == (e.frame or 0) then
      tnx.hud.set(p.id, "storm", { text = TEXT .. (e.snow and "storm.snow" or "storm.wind"), anchor = "top", size = 22, color = "#cfe6ff", seconds = 10 })
    end
  end
end)
