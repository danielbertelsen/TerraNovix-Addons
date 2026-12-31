-- Burial places: a gate, narrow ways with niches for the dead, chambers, and the grave of someone who mattered furthest in.
require("depths.place").kind({
  name = "grave", drawn = require("depths.drawn_grave"), looks = require("depths.looks").graves, size = { 8, 18 }, y_min = 24, y_max = 220,
  fronts = { "gate", "descent", "porch" }, greats = { "king", "ship", "throne", "well" }, ends = { "shut1", "shut2" }, anchor = { 1, 0, 0 },
  parts = { -- name, weight, the most of it
    { "niches_short", 4 }, { "niches_long", 2 }, { "way", 2 }, { "ribs", 2 }, { "bend", 3 }, { "fork", 4, 3 }, { "cross", 3, 2 }, { "fallen", 3, 2 }, { "stair", 4, 3 },
    { "stair_long", 3, 1 }, { "winding", 3, 1 }, { "crypt", 2, 2 }, { "urns", 4, 2 }, { "dome", 4, 1 }, { "pillars", 4, 1 }, { "bones", 4, 1 }, { "altar", 4, 1 },
  },
})
