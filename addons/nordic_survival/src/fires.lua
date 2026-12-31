-- Bålet og ildstedet: maskiner som brenner ved, og koker vann når det er ei flaske der. Motoren gir varmen (`heat` i blocks.json) og lyset mens de arbeider, og brenner videre mens du er borte.
local prefix = "nordic_survival:"
local RAW, BOILED = prefix .. "waterskin_water", prefix .. "waterskin_boiled"
-- Koking først, så ei flaske kokes før veden bare brennes: { ved, antall, sekunder }.
local BOIL = { { "base:stick", 3, 30 }, { "#base:planks", 1, 45 }, { "#base:logs", 1, 90 } }
local FUEL = { { "#base:logs", 90 }, { "#base:planks", 45 }, { "base:stick", 10 }, { "base:coal", 240 } } -- sekunder i et bål

local function fire(name, times, capacity, height, size)
  local id, buffers = prefix .. name, {}
  for _, f in ipairs(FUEL) do buffers[f[1]] = { capacity = capacity, port = "in" } end
  buffers[RAW] = { capacity = 4, port = "in" }
  buffers[BOILED] = { capacity = 4, port = "out" }
  tnx.register_machine({
    id = id, block = id, buffers = buffers,
    fx = { working = { effect = "flame", rate = 10, size = size, offset = { y = height }, light = { color = "#ffc48a", energy = 4, range = 12, flicker = 0.3 } } },
  })
  for _, b in ipairs(BOIL) do
    tnx.register_machine_recipe({ id = id .. "_boil_" .. b[1]:gsub("^#?base:", ""), machine = id, time = b[3], inputs = { [RAW] = 1, [b[1]] = b[2] }, outputs = { [BOILED] = 1 } })
  end
  for _, f in ipairs(FUEL) do
    tnx.register_machine_recipe({ id = id .. "_" .. f[1]:gsub("^#?base:", ""), machine = id, time = f[2] * times, inputs = { [f[1]] = 1 } })
  end
end

fire("campfire", 1, 8, -0.25, 0.7)
fire("hearth", 2, 16, -0.25, 0.45) -- steinen holder på varmen: dobbelt så lenge på samme ved

-- Nordic Environment: litt sot ute mens de brenner (enheter i minuttet).
if tnx.mods.is_loaded("nordic_environment") then
  for _, id in ipairs({ "nordic_survival:campfire", "nordic_survival:hearth" }) do tnx.modify_block(id, { pollution = { ["nordic_environment:soot"] = 1 } }) end
end
