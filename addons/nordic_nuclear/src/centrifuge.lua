-- Enrichment: a centrifuge turns natural uranium into enriched uranium for the rods of the water reactor. Many side by side go faster.
local slots = require("slots")
local P = "nordic_nuclear:"
local CENTRIFUGE, URANIUM, ENRICHED = P .. "centrifuge", "nordic_ores:uranium_ingot", P .. "enriched_uranium"
local WATTS, SECONDS, PER = 3000, 60, 4

tnx.register_grid_node({ block = CENTRIFUGE, resource = "tnx:power", role = "consumer", rate = WATTS, accepts = { min = 200, max = 260 } })
tnx.register_machine({ id = CENTRIFUGE, block = CENTRIFUGE, screen = false, power = { resource = "tnx:power" },
  buffers = { [URANIUM] = { capacity = 64, port = "in" }, [ENRICHED] = { capacity = 16, port = "out" } },
  fx = { working = { light = { color = "#8fe07a", energy = .8, range = 4 }, sound = P .. "centrifuge", range = 24 } } })
tnx.register_machine_recipe({ id = P .. "enrich", machine = CENTRIFUGE, time = SECONDS, inputs = { [URANIUM] = PER }, outputs = { [ENRICHED] = 1 } })

slots.add(CENTRIFUGE, { accepts = { URANIUM, ENRICHED }, view = function(_, info, label, slot)
  local state = info.state == "working" and "working" or info.state == "unpowered" and "no_power" or info.state == "blocked" and "full" or "empty"
  return { label("centrifuge." .. state, { n = PER, seconds = SECONDS }, state == "working" and "#8fc27a" or state ~= "empty" and "#ec957d" or nil),
    label("centrifuge.uranium"), slot("uranium", URANIUM), label("centrifuge.enriched"), slot("enriched", ENRICHED, false) }, state
end })
