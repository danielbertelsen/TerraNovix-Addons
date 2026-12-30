-- Ville frø og røtter: å slå ned høyt gress eller bregne gir av og til et frø eller en rot (ingen endring i basen eller
-- terrenggeneratoren: addonen lytter på block_changed).
local data = require("data")
local CHANCE = 0.06
local sources = { ["base:tall_grass"] = true, ["base:fern"] = true }

tnx.on("block_changed", function(e)
  if (e.player or 0) == 0 or not sources[e.old] then return end
  if math.random() >= CHANCE then return end
  local id = data.wild[math.random(1, #data.wild)]
  tnx.items.drop(id, 1, e.x + 0.5, e.y + 0.3, e.z + 0.5)
end, { player = true })
