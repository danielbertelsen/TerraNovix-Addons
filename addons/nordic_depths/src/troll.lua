-- Where trolls live: one great hall with fire, and the holes round it.
require("place").kind({
  name = "troll", drawn = require("drawn_troll"), looks = require("looks").trolls, size = { 5, 11 }, y_min = 28, y_max = 200,
  fronts = { "hearth", "feast", "pillars", "throne" }, greats = { "hoard", "nest", "shrine" }, ends = { "shut1", "shut1_b" }, anchor = { 2, 0, 0 },
  parts = {
    { "tunnel", 2 }, { "tunnel_long", 2 }, { "bend", 2 }, { "fork", 3, 2 }, { "climb", 3, 4 }, { "den", 3, 2 }, { "larder", 5, 1 }, { "pit", 5, 1 }, { "cage", 5, 1 }, { "garden", 5, 1 },
  },
})
