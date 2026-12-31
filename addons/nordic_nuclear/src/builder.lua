-- The window of a control block in a shell of any size: size and build plan until it stands, then what the owner of the block shows.
local rules = require("rules")
local may_use = require("slots").may_use
local M = {}
local L, WINDOW = "nordic_nuclear.reactor.", "reactor"
local kinds, sessions = {}, {}
M.BAD, M.GOOD = "#ec957d", "#8fc27a"

function M.label(name, args, color) return { type = "label", text = L .. name, args = args, color = color } end
function M.button(id, inline, close) return { type = "button", id = id, text = L .. id, inline = inline, close = close } end
local label, button = M.label, M.button

-- def = { size = { { "x", least, most, first }, .. }, core = true for a toggle about the ready-made inside,
--   dress = function(put, beside, s, plan) names the blocks that are not plain walls, inside = function(x, y, z, min) -> block or nil,
--   status = function(pos) -> widgets, or nil while it is not built, action = function(player, pos, button, values) }
function M.add(control, def) kinds[control] = def end

-- The inside lies on the other side of the control from the player.
local function side_for(x, z)
  if math.abs(z) >= math.abs(x) then return z >= 0 and "north" or "south" end
  return x < 0 and "east" or "west"
end

-- The roof in every other cell from the middle out, so the pipes on them stay apart.
function M.roof(plan)
  local a, b, cells = plan.min, plan.max, {}
  local cx, cz = (a.x + b.x) // 2, (a.z + b.z) // 2
  for x = a.x, b.x do
    for z = a.z, b.z do
      if (x - cx + z - cz) % 2 == 0 then cells[#cells + 1] = { x = x, y = b.y + 1, z = z, d = (x - cx) ^ 2 + (z - cz) ^ 2 } end
    end
  end
  table.sort(cells, function(p, q) return p.d < q.d or (p.d == q.d and (p.x < q.x or (p.x == q.x and p.z < q.z))) end)
  return cells
end

local function plan_for(s)
  local pos, def = s.pos, kinds[s.block]
  local plan = tnx.multiblock.plan(s.block, pos, { size = { x = s.size.x, y = s.size.y, z = s.size.z }, side = s.side })
  local a, b = plan.min, plan.max
  s.along = (s.side == "north" or s.side == "south") and { 1, 0 } or { 0, 1 }
  local wanted = {}
  local function put(x, y, z, block) wanted[rules.key(x, y, z)] = block end
  local function beside(n, up, block) put(pos.x + s.along[1] * n, pos.y + up, pos.z + s.along[2] * n, block) end
  def.dress(put, beside, s, plan)
  for _, c in ipairs(plan.cells) do
    local id = wanted[rules.key(c.x, c.y, c.z)]
    if id and c.state == "missing" then c.block = id end
  end
  if s.core then
    for x = a.x, b.x do
      for y = a.y, b.y do
        for z = a.z, b.z do
          if tnx.world.get_block(x, y, z) == "base:air" then
            plan.cells[#plan.cells + 1] = { x = x, y = y, z = z, block = def.inside(x, y, z, a), state = "missing" }
            plan.missing = plan.missing + 1
          end
        end
      end
    end
  end
  return plan
end

local function build(player, cells)
  if tnx.rules.get("mode") ~= "creative" then
    -- 256 is the most one call sets; press again for the rest of a big one
    return tnx.build.place(cells, { from = "player:" .. player, max = 256 }).done
  end
  local done = true
  for _, c in ipairs(cells) do
    if c.state == "missing" and tnx.areas.can("player:" .. player, "build", c).allowed then tnx.world.set_block({ x = c.x, y = c.y, z = c.z }, c.block)
    elseif c.state ~= "ok" then done = false end
  end
  return done
end

local function show(player, s)
  local def = kinds[s.block]
  local widgets = def.status(s.pos)
  s.live = widgets ~= nil
  if not widgets then
    widgets = { label("unformed") }
    for _, a in ipairs(def.size) do
      widgets[#widgets + 1] = { type = "slider", id = a[1], text = L .. "size_" .. a[1], min = a[2], max = a[3], step = 1, value = s.size[a[1]] }
    end
    widgets[#widgets + 1] = { type = "toggle", id = "core", text = L .. (def.core or "core"), value = s.core }
    widgets[#widgets + 1] = button("show", false, true)
    widgets[#widgets + 1] = button("build", true, true)
  end
  tnx.ui.open(player, WINDOW, { title = "block." .. s.block:gsub(":", "."), width = 460, widgets = widgets })
  sessions[player] = s
end

function M.refresh()
  for player, s in pairs(sessions) do
    if s.live then
      if tnx.world.get_block(s.pos) == s.block and may_use(player, s.pos) then show(player, s)
      else
        sessions[player] = nil
        tnx.ui.close(player, WINDOW)
      end
    end
  end
end

tnx.on("ui_action", function(e)
  local s = e.window == WINDOW and sessions[e.player]
  if not s then return end
  if e.closed then sessions[e.player] = nil end
  if tnx.world.get_block(s.pos) ~= s.block or not may_use(e.player, s.pos) then return end
  local v, def = e.values or {}, kinds[s.block]
  if not def.status(s.pos) then
    for _, a in ipairs(def.size) do
      local n = tonumber(v[a[1]])
      if n then s.size[a[1]] = math.max(a[2], math.min(a[3], math.floor(n))) end
    end
    if v.core ~= nil then s.core = v.core == true end
    if e.button ~= "show" and e.button ~= "build" then return end
    local plan = plan_for(s)
    if e.button == "build" and build(e.player, plan.cells) then return tnx.build.clear_preview(e.player, WINDOW) end
    if e.button == "build" then plan = plan_for(s) end
    tnx.build.preview(e.player, WINDOW, plan.cells, { seconds = 90 })
    return tnx.players.message(e.player, L .. "plan", { missing = plan.missing, wrong = plan.wrong })
  end
  if def.action then def.action(e.player, s.pos, e.button, v) end
  if not e.closed then show(e.player, s) end
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

tnx.on("block_used", function(e)
  local def = kinds[e.block]
  if (e.frame or 0) ~= 0 or not def then return end
  local pos = { x = e.x, y = e.y, z = e.z }
  local ok, x, z = may_use(e.player, pos)
  if not ok then return end
  local size = {}
  for _, a in ipairs(def.size) do size[a[1]] = a[4] end
  show(e.player, { pos = pos, block = e.block, side = side_for(x, z), size = size, core = true })
end)

return M
