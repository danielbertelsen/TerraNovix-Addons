-- Det kulde og tørst deler: hvem som kan fryse og tørste, tallene per vanskelighetsgrad, skaden på 0, og ett steg i sekundet per spiller.
local M = { hot = {}, steps = {} } -- hot: spiller -> sant når det er for varmt (heat.lua), da tørster du dobbelt så fort. steps: funksjoner (spiller, lever): lever er usant i kreativ og når spilleren er død
-- Helsa der skaden stopper: samme gulv som for sult. Tørst og røyk kan drepe på normal også (punkt 957).
local FLOOR = { easy = 10, normal = 1, hard = 0 }
local LETHAL = { ["nordic_survival:dehydration"] = true, ["nordic_survival:smoke_death"] = true }
local HURT_EVERY = 4 -- sekunder mellom hver skade, som sult
local clock = 0
local empty = {} -- "spiller årsak" -> sekunder på 0

function M.ref(id) return "player:" .. id end

-- Det spilleren føler. Core regner med luft, vind, væte og klær, ikke sola: i skyggen (tak, løv eller rom) kjennes varme over 30 grader opptil 8 grader kjøligere.
local SHADE, SHADE_FROM = 8, 30
local asked -- spiller -> svaret i dette steget, så kulde og hete deler ett oppslag i core
function M.felt(id)
  if asked and asked[id] then return asked[id] end
  local f = tnx.climate.felt(M.ref(id))
  if f and (f.sheltered or f.room) and f.temperature > SHADE_FROM then f.temperature = math.max(SHADE_FROM, f.temperature - SHADE) end
  if asked then asked[id] = f end
  return f
end

function M.level()
  local d = tnx.rules.get("difficulty")
  return FLOOR[d] and d or "normal"
end

-- Kalles hvert sekund med verdien til behovet: på 0 koster det helse.
function M.hurt(id, value, cause)
  local key = id .. " " .. cause
  if value > 0 then empty[key] = nil return end
  empty[key] = (empty[key] or 0) + 1
  if empty[key] < HURT_EVERY then return end
  empty[key] = 0
  local health = tnx.entities.get(M.ref(id)).health
  local floor = FLOOR[M.level()]
  if LETHAL[cause] and floor < 10 then floor = 0 end
  if health and health > floor then tnx.players.damage(id, 1, cause) end
end

tnx.on("tick", function(e)
  clock = clock + e.dt
  if clock < 1 then return end
  clock = clock - 1
  asked = {}
  for _, p in ipairs(tnx.players.list()) do
    local alive = p.mode ~= "creative" and not p.dead
    for _, step in ipairs(M.steps) do step(p, alive) end
  end
  asked = nil -- hendelser (søvn) spør på nytt
end)

return M
