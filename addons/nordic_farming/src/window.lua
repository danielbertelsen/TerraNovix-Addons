-- Felles for vinduene til kverna, kjelen, røykeovnen og bikuba: hvem som ser på hvilken blokk, og ny tegning hvert halve sekund.
-- Oppsettet (hva som står hvor) ligger i screens/windows/<vindu>.json. Tingene flytter motoren selv (`machine` i slots).
local M = { TEXT = "nordic_farming." }
local REACH2 = 36
local views = {}    -- blokk -> { window, render(s, info, player) -> widgets, action(s, e) }
local sessions = {} -- spiller -> { x, y, z, block, view }

function M.base(block) return (block:gsub("_r[wne]$", "")) end -- et dreid tørkestativ har samme vindu
function M.define(block, view) views[block] = view end

local function close(player)
  local s = sessions[player]
  sessions[player] = nil
  if s then tnx.ui.close(player, s.view.window) end
end

local function can_use(player, s)
  local now = tnx.world.get_block(s.x, s.y, s.z)
  if not now or M.base(now) ~= M.base(s.block) then return false end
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
  local widgets = s.view.render(s, info, player)
  widgets[#widgets + 1] = { type = "label", id = "lab_bag", text = M.TEXT .. "machine.bag", size = 15, color = "#a99d8d" }
  widgets[#widgets + 1] = { type = "slots", id = "bag", inventory = "all", columns = 9 }
  -- likt innhold sendes ikke på nytt av motoren
  tnx.ui.open(player, s.view.window, { title = "block." .. M.base(s.block):gsub(":", "."), width = s.view.width, widgets = widgets })
end

tnx.on("block_used", function(e)
  local view = views[M.base(e.block)]
  if not view or (e.frame or 0) ~= 0 then return end
  local s = { x = e.x, y = e.y, z = e.z, block = e.block, view = view }
  if not can_use(e.player, s) then return end
  close(e.player)
  sessions[e.player] = s
  render(e.player)
end)

tnx.on("ui_action", function(e)
  local s = sessions[e.player]
  if not s or e.window ~= s.view.window then return end
  if can_use(e.player, s) then s.view.action(s, e) end
  render(e.player)
end)

tnx.on("ui_move", function(e)
  local s = sessions[e.player]
  if s and e.window == s.view.window then render(e.player) end
end)

local elapsed = 0
tnx.on("tick", function(e)
  elapsed = elapsed + e.dt
  if elapsed < 0.5 then return end
  elapsed = 0
  for player in pairs(sessions) do render(player) end
end)

tnx.on("ui_closed", function(e)
  local s = sessions[e.player]
  if s and e.window == s.view.window then sessions[e.player] = nil end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)

-- Rives blokka, faller alt den hadde i seg (også det som var i arbeid) på bakken.
tnx.on("before_machine_remove", function(e)
  if not e.machine:match("^nordic_farming:") then return end
  for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
    tnx.items.drop(item, math.floor(n), e.x + 0.5, e.y + 0.5, e.z + 0.5)
  end
end)

return M
