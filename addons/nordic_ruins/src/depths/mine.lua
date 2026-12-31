-- Abandoned mines: long timbered ways after the ore, shafts, worked-out rooms, and the great vein furthest in.
require("depths.place").kind({
  name = "mine", drawn = require("depths.drawn_mine"), looks = require("depths.looks").mines, size = { 12, 30 }, y_min = 20, y_max = 200,
  fronts = { "adit", "head", "lift" }, greats = { "vein", "office", "pit" }, ends = { "shut1", "shut2", "shut3" }, anchor = { 1, 0, 0 },
  parts = {
    { "drift", 4 }, { "drift_long", 3 }, { "drift_bare", 2 }, { "crawl", 2 }, { "bend", 3 }, { "fork", 5, 4 }, { "cross", 3, 3 }, { "ramp", 5, 4 }, { "ramp_long", 3, 2 },
    { "shaft", 4, 2 }, { "stope", 3, 2 }, { "stope_high", 4, 1 }, { "camp", 4, 1 }, { "store", 4, 1 }, { "yard", 4, 1 }, { "fallen", 4, 2 },
  },
})
