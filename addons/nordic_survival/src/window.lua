-- Vinduet til bålet og ildstedet (punkt 929): bygget opp som ovnen, med vann og ved til venstre, en pil og kokt vann til høyre, og et bilde av ilden.
-- Oppsettet ligger i screens/windows/fire.json. Tingene flytter motoren selv (`machine` i slots).
local art = require("art")
local P = "nordic_survival:"
local TEXT = "mod.nordic_survival.fire."
local RAW, BOILED = P .. "waterskin_water", P .. "waterskin_boiled"
local WOOD = { "#base:logs", "#base:planks", "base:stick", "base:coal" }
local FIRES = { [P .. "campfire"] = true, [P .. "hearth"] = true }
local REACH2 = 36

local M = {}
local sessions = {} -- spiller -> { x, y, z, block }

local function close(player)
  if not sessions[player] then return end
  sessions[player] = nil
  tnx.ui.close(player, "fire")
end

local function can_use(player, s)
  if tnx.world.get_block(s.x, s.y, s.z) ~= s.block then return false end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and (p.frame or 0) == 0 then
      local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
      return dx * dx + dy * dy + dz * dz <= REACH2 and tnx.areas.can("player:" .. player, "use", { x = s.x, y = s.y, z = s.z }).allowed
    end
  end
  return false
end

local function render(player)
  local s = sessions[player]
  if not s then return end
  local info = can_use(player, s) and tnx.machines.info(s.x, s.y, s.z)
  if not info then close(player); return end
  local burning = info.state == "working"
  local boiling = burning and (info.recipe or ""):find("_boil_", 1, true) ~= nil
  local percent = burning and math.floor((info.progress or 0) * 100 + 0.5) or 0
  local at = { x = s.x, y = s.y, z = s.z }
  local function slots(id, buffers, extra)
    local w = { type = "slots", id = id, size = #buffers, columns = #buffers, machine = { x = at.x, y = at.y, z = at.z, buffers = buffers } }
    for k, v in pairs(extra or {}) do w[k] = v end
    return w
  end
  local function label(id, key, color, size, args)
    return { type = "label", id = id, text = TEXT .. key, args = args, size = size or 15, color = color or "#a99d8d" }
  end
  tnx.ui.open(player, "fire", { title = "block." .. s.block:gsub(":", "."), width = 580, widgets = {
    art.fire(s.block == P .. "hearth", burning, boiling, percent),
    label("state", boiling and "boiling" or burning and "burning" or "cold", burning and "#e7b36a" or "#dbc6a9", 18, { percent = percent }),
    label("lab_water", "water"), slots("water", { RAW }),
    label("lab_wood", "wood"), slots("wood", WOOD),
    art.arrow(boiling and percent or 0),
    label("lab_out", "boiled"), slots("out", { BOILED }, { can_put = false }),
    label("lab_bag", "bag"),
    { type = "slots", id = "bag", inventory = "all", columns = 9 },
  } })
end

function M.open(player, x, y, z, block)
  local s = { x = x, y = y, z = z, block = block }
  if not can_use(player, s) then return end
  close(player)
  sessions[player] = s
  render(player)
end

tnx.on("block_used", function(e)
  if FIRES[e.block] and (e.frame or 0) == 0 then M.open(e.player, e.x, e.y, e.z, e.block) end
end)

local function refresh(e)
  if e.window == "fire" then render(e.player) end
end
tnx.on("ui_move", refresh)
tnx.on("ui_action", refresh) -- vinduet har ingen knapper i dag

local elapsed = 0
tnx.on("tick", function(e)
  elapsed = elapsed + e.dt
  if elapsed < 0.5 then return end
  elapsed = 0
  for player in pairs(sessions) do render(player) end
end)

tnx.on("ui_closed", function(e)
  if e.window == "fire" then sessions[e.player] = nil end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)

-- Rives bålet, faller veden og flaskene ned på bakken.
tnx.on("before_machine_remove", function(e)
  if not FIRES[e.machine] then return end
  for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
    tnx.items.drop(item, math.floor(n), e.x + 0.5, e.y + 0.5, e.z + 0.5)
  end
end)

return M
