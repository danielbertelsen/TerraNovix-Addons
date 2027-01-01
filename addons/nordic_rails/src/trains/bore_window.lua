-- Styreskapet på tunnelboren: start og stopp, fart, sving og bakke.
local B = require("trains/blocks")
local C = require("trains/cars")
local D = require("trains/bore")
local open = {} -- spiller -> { id, shown }
local T = "nordic_rails.bore."

local function window(player, id)
  local s = D.status(id)
  local key = table.concat({ tostring(s.on), s.reason or "", s.speed, s.grade, s.turn }, ",")
  if open[player] and open[player].id == id and open[player].shown == key then return end
  open[player] = { id = id, shown = key }
  local function button(name, inline) return { type = "button", id = name, text = T .. name, inline = inline } end
  tnx.ui.open(player, "bore", { title = "nordic_rails.bore.title", widgets = {
    { type = "label", text = T .. (s.reason or s.on and "on" or "off"), color = s.reason and "#ec957d" or nil },
    { type = "label", text = T .. "dug", args = { count = s.dug } },
    { type = "choice", id = "speed", text = T .. "speed", notify = true, value = "s" .. s.speed,
      options = { { id = "s1", text = T .. "slow" }, { id = "s2", text = T .. "normal" }, { id = "s3", text = T .. "fast" } } },
    { type = "choice", id = "grade", text = T .. "grade", notify = true, value = "g" .. s.grade + 1,
      options = { { id = "g1", text = T .. "flat" }, { id = "g2", text = T .. "up" }, { id = "g0", text = T .. "down" } } },
    { type = "label", text = T .. "turn", args = { degrees = math.abs(s.turn) * 45, way = T .. (s.turn < 0 and "way_left" or s.turn > 0 and "way_right" or "way_none") } },
    button("left"), button("right", true),
    button(s.on and "stop" or "start"),
    { type = "button", id = "close", text = "nordic_rails.auto.close", close = true, inline = true },
  } })
end

function D.changed(id)
  for player, o in pairs(open) do
    if o.id == id then window(player, id) end
  end
end

tnx.on("block_used", function(e)
  if e.block ~= B.CONTROL or not C.clicked(e) or not D.is(e.frame) then return end
  open[e.player] = nil
  window(e.player, e.frame)
end)

local function current(e)
  local o = e.window == "bore" and open[e.player]
  return o and tnx.subgrids.get(o.id) and o.id
end

tnx.on("ui_changed", function(e)
  local id = current(e)
  if not id then return end
  local n = tonumber(tostring(e.value):sub(2))
  if e.field == "speed" then D.set(id, { speed = n }) elseif e.field == "grade" and n then D.set(id, { grade = n - 1 }) end
  open[e.player].shown = nil
  window(e.player, id)
end)

tnx.on("ui_action", function(e)
  local id = current(e)
  if not id then return end
  if e.button == "close" then
    open[e.player] = nil
    return
  end
  if e.button == "start" then
    local why = D.start(id, e.player)
    if why then C.say(e.player, why) end
  elseif e.button == "stop" then
    D.stop(id)
  elseif e.button == "left" or e.button == "right" then
    D.turn(id, e.button == "left" and -1 or 1)
  end
  window(e.player, id)
end)

tnx.on("ui_closed", function(e)
  if e.window == "bore" then open[e.player] = nil end
end)
