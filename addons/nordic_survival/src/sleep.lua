-- Søvn: legger du deg der det føles kaldere enn 10 grader, våkner du kald og trøtt. Klær teller med, og et varmt rom er best.
local body = require("body")
local WARMTH = "nordic_survival:warmth"
local TIRED = "nordic_survival:tired"
local COLD_BED = 10
local LOST = { easy = 15, normal = 30, hard = 45 } -- varme natta koster
local KEEPS = 5 -- så mye varme har du alltid igjen: du våkner, men må inn i varmen
local NEAR = 6 -- så langt fra senga du kan stå og fortsatt ha sovet i den (blokker)

tnx.register_status_effect({ id = TIRED, duration = 300, modifiers = { speed = 0.9 } })

local beds = {} -- spiller -> { x, y, z, felt } der de la seg i natt

tnx.on("sleep_started", function(e)
  local f = tnx.settings.get("cold") and tnx.climate.felt(body.ref(e.player))
  beds[e.player] = f and { x = e.x, y = e.y, z = e.z, felt = f.temperature } or nil
end)

tnx.on("night_skipped", function()
  for _, p in ipairs(tnx.players.list()) do
    local bed = beds[p.id]
    if bed and bed.felt < COLD_BED and p.mode ~= "creative" and not p.dead
      and math.abs(p.x - bed.x) + math.abs(p.y - bed.y) + math.abs(p.z - bed.z) <= NEAR then
      local ref = body.ref(p.id)
      local before = tnx.needs.get(ref, WARMTH) or 100
      tnx.needs.set(ref, WARMTH, math.max(math.min(before, KEEPS), before - LOST[body.level()]))
      tnx.effects.apply({ player = p.id }, TIRED)
      tnx.players.message(p.id, "mod.nordic_survival.slept_cold")
    end
  end
  beds = {}
end)
tnx.on("player_left", function(e) beds[e.id] = nil end)
