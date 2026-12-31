-- The window of a one-block machine with item slots (rack, cask, centrifuge): what the machine has to say, its slots and the player's bag.
local M = {}
local WINDOW = "slots"
local kinds, sessions = {}, {}

-- def = { accepts = items, view = function(pos, info, label, slots) -> widgets, says }. `says` tells whether the window has something new to show.
function M.add(block, def) kinds[block] = def end

function M.may_use(player, pos)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and not p.dead and (p.frame or 0) == 0 then
      local x, y, z = p.x - pos.x - .5, p.y - pos.y - .5, p.z - pos.z - .5
      return x * x + y * y + z * z <= 64 and tnx.areas.can("player:" .. player, "use", pos).allowed, x, z
    end
  end
  return false
end

-- `again`: only when what it says has changed, so nothing is taken out of the hand of a player who is moving items.
local function show(player, s, again)
  local pos, def = s.pos, kinds[s.block]
  local function label(name, args, color) return { type = "label", text = "nordic_nuclear." .. name, args = args, color = color } end
  local function slots(id, buffer, put) return { type = "slots", id = id, size = 1, can_put = put, machine = { x = pos.x, y = pos.y, z = pos.z, buffers = { buffer } } } end
  local widgets, says = def.view(pos, tnx.machines.info(pos.x, pos.y, pos.z), label, slots)
  if again and says == s.says then return end
  s.says = says
  widgets[#widgets + 1] = { type = "slots", id = "bag", size = 9, inventory = true, accepts = def.accepts }
  tnx.ui.open(player, WINDOW, { title = "block." .. s.block:gsub(":", "."), width = 420, widgets = widgets })
  sessions[player] = s
end

tnx.on("block_used", function(e)
  if (e.frame or 0) ~= 0 or not kinds[e.block] then return end
  local pos = { x = e.x, y = e.y, z = e.z }
  if M.may_use(e.player, pos) then show(e.player, { pos = pos, block = e.block }) end
end)
tnx.on("ui_action", function(e) if e.window == WINDOW and e.closed then sessions[e.player] = nil end end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

tnx.on("before_machine_remove", function(e)
  if not kinds[e.machine] then return end
  for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
    if n >= 1 then tnx.items.drop(item, math.floor(n), e.x + .5, e.y + .5, e.z + .5) end
  end
end)

tnx.on("world_started", function()
  sessions = {}
  tnx.timers.every(2, "slots")
end)
tnx.on("timer", function(e)
  if e.name ~= "slots" then return end
  for player, s in pairs(sessions) do
    if tnx.world.get_block(s.pos) == s.block and M.may_use(player, s.pos) then show(player, s, true)
    else
      sessions[player] = nil
      tnx.ui.close(player, WINDOW)
    end
  end
end)

return M
