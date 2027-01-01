-- What the colony learns at the school and the university. The owner picks a topic in the town hall and pays for it from the
-- chests, and the teachers (school) or the scholars (university) work at it, one topic at a time in each house. A topic opens
-- buildings or makes everyone better at something. What a new colony needs first is never locked.
local M = "mod.nordic_colonies."
local colony = require("colony")
local R = {}
-- where: the house and the level it must have. minutes: for one of middling skill. after: a topic that must be known before.
R.ALL = {
  { id = "husbandry", where = "school", level = 1, minutes = 4, item = "base:wheat", count = 16, opens = "barn" },
  { id = "smithing", where = "school", level = 1, minutes = 5, item = "base:iron_ore", count = 8, opens = "smithy" },
  { id = "masonry", where = "school", level = 1, minutes = 5, item = "nordic_building_blocks:cobblestone", count = 32, opens = "wall" }, -- and the other pieces of it
  { id = "learning", where = "school", level = 2, minutes = 8, item = "base:iron_ingot", count = 8, after = "smithing", opens = "university" },
  { id = "architecture", where = "university", level = 1, minutes = 12, item = "base:glass", count = 16 }, -- the third level of every building
  { id = "tools", where = "university", level = 1, minutes = 10, item = "base:iron_ingot", count = 16 }, -- everyone works faster
  { id = "schooling", where = "university", level = 2, minutes = 10, item = "base:leather", count = 8 }, -- everyone learns faster
  { id = "training", where = "university", level = 2, minutes = 10, item = "base:iron_ingot", count = 24 }, -- the guards hit harder
}
R.PLACE = { teacher = "school", scholar = "university" } -- trade -> where they work
local TOP = 3 -- the level that wants "architecture"
local by_id, opens = {}, {}
for _, t in ipairs(R.ALL) do
  by_id[t.id] = t
  if t.opens then opens[t.opens] = t.id end
end

function R.known(c, id) return (c.known or {})[id] == true end

-- The topic that building this kind to this level waits for, or nil.
function R.lock(c, kind, level)
  local t = opens[kind:match("^wall") or kind]
  if t and level <= 1 and not R.known(c, t) then return t end
  if level >= TOP and not R.known(c, "architecture") then return "architecture" end
end

local function level(c, kind)
  local n = 0
  for _, b in ipairs(c.buildings) do
    if b.kind == kind then n = math.max(n, b.level) end
  end
  return n
end

-- How a topic stands (the key of a text), and how far it has come in percent: "known", "underway", "house" (the house is lacking
-- or too low), "after" (another topic first), "busy" (the house has another topic) or "ready".
function R.state(c, id)
  local t = by_id[id]
  local s = (c.study or {})[t.where]
  if R.known(c, id) then return "known", 100 end
  if s and s.id == id then return "underway", math.floor(100 * s.done / (t.minutes * 60)) end
  if level(c, t.where) < t.level then return "house", 0 end
  if t.after and not R.known(c, t.after) then return "after", 0 end
  return s and "busy" or "ready", 0
end

-- The owner starts a topic: it is paid for from the chests.
function R.start(c, id)
  local t = by_id[id]
  if not t or R.state(c, id) ~= "ready" then return end
  local as, left, take = { as = "player:" .. c.owner, all = true }, t.count, {}
  for _, key in ipairs(c.chests) do
    local x, y, z = colony.cell(key)
    local got = tnx.containers.list(x, y, z)
    local n = math.min(got and got.items and got.items[t.item] or 0, left)
    if n > 0 then take[#take + 1], left = { x, y, z, n }, left - n end
  end
  if left > 0 then return tnx.players.message(c.owner, M .. "topic_lacks") end
  for _, s in ipairs(take) do tnx.containers.extract(s[1], s[2], s[3], t.item, s[4], as) end
  c.study = c.study or {}
  c.study[t.where] = { id = id, done = 0 }
  colony.save(c)
end

-- `dt` seconds of work by a teacher or a scholar.
function R.work(c, trade, dt)
  local where = R.PLACE[trade]
  local s = (c.study or {})[where]
  if not s then return end
  s.done = s.done + dt
  if s.done < by_id[s.id].minutes * 60 then return end
  c.known, c.study[where] = c.known or {}, nil
  c.known[s.id] = true
  colony.save(c)
  tnx.play_sound("nordic_colonies:learned", c.x, c.y + 2, c.z)
  tnx.players.message(c.owner, M .. "learned_" .. s.id)
end

-- How much faster everyone learns: a quarter for each level of a school with a teacher, and half as much again with "schooling".
function R.teaching(c)
  local taught = false
  for _, who in ipairs(c.people) do taught = taught or who.job == "teacher" end
  return (1 + (taught and 0.25 * level(c, "school") or 0)) * (R.known(c, "schooling") and 1.5 or 1)
end

-- How much faster everyone works.
function R.tools(c) return R.known(c, "tools") and 1.1 or 1 end

return R
