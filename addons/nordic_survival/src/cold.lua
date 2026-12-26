-- Varmebehovet: 0 til 100. Synker når følt temperatur med klær er under 5 grader og stiger over 10. Regnes én gang i sekundet per spiller.
local WARMTH = "nordic_survival:warmth"
local CHILLED = "nordic_survival:chilled"
local COLD = "nordic_survival:cold"
local TEXT = "mod.nordic_survival."
local FREEZE, WARM = 5, 10
local SLOW = 30 -- under dette blir du treg
-- Minutter fra varm til 0 ved -10 grader, og helsa der skaden stopper (samme gulv som for sult).
local LEVEL = {
  easy = { minutes = 12, floor = 10 },
  normal = { minutes = 6, floor = 1 },
  hard = { minutes = 3, floor = 0 },
}
local HURT_EVERY = 4 -- sekunder mellom hver skade, som sult

tnx.register_need({ id = WARMTH, decay = 0, low = SLOW, name_key = TEXT .. "warmth" })
tnx.register_damage_type({ id = COLD, bypass_armor = true })
tnx.register_status_effect({ id = CHILLED, duration = 3, max_level = 2, stacking = "replace", modifiers = { speed = 0.8 } })

local on = false
local shown = {} -- spiller -> hva stolpene viser nå
local hurt = {} -- spiller -> sekunder på 0
local clock = 0

local function ref(id) return "player:" .. id end

local function hide(id)
  if not shown[id] then return end
  shown[id] = nil
  tnx.hud.remove(id, "warmth")
  tnx.hud.remove(id, "wetness")
  tnx.effects.remove({ player = id }, CHILLED)
end

-- Endringen i varme per sekund ved en følt temperatur.
local function change(felt, level)
  if felt < FREEZE then
    local full = 100 / (level.minutes * 60) -- ved -10; dobbelt så fort ved -25, høyst fire ganger
    return -full * math.min(4, (FREEZE - felt) / (FREEZE + 10))
  end
  if felt > WARM then return math.min(1, 0.1 + (felt - WARM) * 0.09) end -- 100 sekunder ved 20 grader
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
    tnx.hud.set(id, "wetness", { type = "bar", text = TEXT .. "hud.wetness", value = wet, max = 100, anchor = "bottom_left", order = 2, color = "#3f7fbf" })
  else
    tnx.hud.remove(id, "wetness")
  end
end

local function step(p)
  if not on or p.mode == "creative" or p.dead then return hide(p.id) end
  local f = tnx.climate.felt(ref(p.id))
  if not f then return end
  local level = LEVEL[tnx.rules.get("difficulty")] or LEVEL.normal
  local before = tnx.needs.get(ref(p.id), WARMTH) or 100
  local warmth = tnx.needs.set(ref(p.id), WARMTH, before + change(f.temperature, level))
  show(p.id, warmth, f)
  if warmth < SLOW then
    tnx.effects.apply({ player = p.id }, CHILLED, { level = warmth < SLOW / 3 and 2 or 1 })
  elseif before < SLOW then
    tnx.effects.remove({ player = p.id }, CHILLED)
  end
  if warmth > 0 then hurt[p.id] = nil return end
  hurt[p.id] = (hurt[p.id] or 0) + 1
  if hurt[p.id] < HURT_EVERY then return end
  hurt[p.id] = 0
  local health = tnx.entities.get(ref(p.id)).health
  if health and health > level.floor then tnx.players.damage(p.id, 1, COLD) end
end

local function start()
  on = tnx.settings.get("cold")
  if not on then return end
  tnx.rooms.enable({ detect = "building" })
  tnx.atmosphere.enable({ heat_capacity = 1.25 }) -- et rom på 5 x 5 x 3 med et ildsted er varmt etter noen minutter
end

tnx.on("world_started", start)
tnx.on("settings_changed", function(e) if e.scope == "settings" then start() end end)
tnx.on("tick", function(e)
  clock = clock + e.dt
  if clock < 1 then return end
  clock = clock - 1
  for _, p in ipairs(tnx.players.list()) do step(p) end
end)
tnx.on("player_left", function(e) shown[e.id], hurt[e.id] = nil, nil end)
tnx.on("player_respawned", function(e)
  hurt[e.player] = nil
  tnx.needs.set(ref(e.player), WARMTH, 100)
  tnx.climate.set_wetness(ref(e.player), 0)
end)
tnx.on("weather_warning", function(e)
  if not on then return end
  for _, p in ipairs(tnx.players.list()) do
    if p.mode ~= "creative" and (p.frame or 0) == (e.frame or 0) then
      tnx.hud.set(p.id, "storm", { text = TEXT .. (e.snow and "storm.snow" or "storm.wind"), anchor = "top", size = 22, color = "#cfe6ff", seconds = 10 })
    end
  end
end)
