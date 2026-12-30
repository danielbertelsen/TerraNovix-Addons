-- Naturlyder (punkt 783): én bakgrunnslyd per spiller etter biom, døgn, årstid og vær, bare i Nordic Biomes sine egne
-- biomer og i huler. Sjekkes hvert annet sekund, og sound.ambient kalles bare når lyden skal byttes.
local B, S = "nordic_biomes:", "nordic_biomes:ambient_"
local EVERY, TIMER, FADE = 2, B .. "soundscape", 4

local DAY = {
  [B .. "pine_heath"] = "forest", [B .. "bilberry_spruce_forest"] = "forest", [B .. "birch_hillside"] = "forest",
  [B .. "oak_grove"] = "forest", [B .. "hay_meadow"] = "meadow", [B .. "hill_pasture"] = "meadow",
  [B .. "bog"] = "bog", [B .. "highlands"] = "wind", [B .. "mountain_plateau"] = "wind", [B .. "vidda"] = "wind",
}

local function pick(c)
  if not c then return nil end
  if c.underground and c.sheltered then return "cave" end
  local kind = DAY[c.biome]
  -- Regn og snø har sine egne lyder i værsystemet.
  if not kind or (c.precipitation or "") ~= "" then return nil end
  if kind == "wind" or c.season == "winter" then return "wind" end
  if c.hour < 5 or c.hour >= 21 then return "night" end
  return kind
end

local playing = {} -- spiller-id -> lyden vi har bedt om

tnx.on("world_started", function()
  playing = {}
  tnx.timers.every(EVERY, TIMER)
end)

tnx.on("player_left", function(e) playing[e.id] = nil end)

tnx.on("timer", function(e)
  if e.name ~= TIMER then return end
  for _, p in ipairs(tnx.players.list()) do
    local kind = pick(tnx.climate.at(p.x, p.y, p.z))
    if playing[p.id] ~= kind then
      playing[p.id] = kind
      tnx.sound.ambient(p.id, kind and S .. kind or nil, { fade = FADE })
    end
  end
end)
