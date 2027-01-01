-- Shared by everything the player builds block by block: the window of a controller, the see-through build plan and "build it for me".
local M = { window = "station", CONTROL = "#tnx:control_hatch" } -- the control hatches of Nordic Circuits, when it is there
local L = "nordic_power.station."
local specs, sessions = {}, {}

-- spec: { title, plans = { { id = multiblock, text = key } }, status = function(pos, info) -> widgets }
-- A box of free size (`frame`) also has size = { { axis, min, max, start } }, size_text = key, and may change
-- the plan's cells in prepare(plan, pos).
function M.add(block, spec) specs[block] = spec end

-- Stopped by a control hatch or a PLC. The engine takes sources, converters and storages out of the net by itself.
function M.held(pos) return tnx.io.read(pos, "run") == false end

function M.may_use(player, pos)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and not p.dead and (p.frame or 0) == pos.frame then
      local x, y, z = p.x - pos.x - .5, p.y - pos.y - .5, p.z - pos.z - .5
      return x * x + y * y + z * z <= 64 and tnx.areas.can("player:" .. player, "use", pos).allowed, x, z
    end
  end
  return false
end

-- The pattern is written with the player on its south side (+z); each quarter turn takes (x, z) to (-z, x).
local function orientation_for(x, z)
  if math.abs(z) >= math.abs(x) then return z >= 0 and 0 or 2 end
  return x < 0 and 1 or 3
end

-- Which way the inside of a box lies when the player stands in front of the control, by orientation_for.
local inside = { [0] = "north", "east", "south", "west" }
local function plan_for(id, s)
  local options = s.size and { size = s.size, side = inside[orientation_for(s.x, s.z)] } or { orientation = orientation_for(s.x, s.z) }
  local plan = tnx.multiblock.plan(id, s.pos, options)
  if s.spec.prepare then s.spec.prepare(plan, s.pos) end
  return plan
end

-- Window rows of a converter. rows = { { label, side } }: a shaft side gives rpm, a cable side voltage. A shaft shows what it
-- really turns at (an overloaded one is slower than the converter would drive it).
function M.converter_status(rows, through)
  return function(pos)
    local c = tnx.grid.converter(pos) or {}
    local text = "nordic_power.drive."
    local function number(v) return string.format("%.0f", math.abs(v or 0)) end
    local widgets, slowed = {}, c.overloaded
    for _, row in ipairs(rows) do
      local side = c[row[2]] or {}
      local value = side.rpm or side.voltage
      if side.rpm and side.at then
        local info = tnx.grid.info(side.at) or {}
        value = info.rpm or value
        slowed = slowed or (info.network and (info.network.satisfaction or 1) < .99)
      end
      widgets[#widgets + 1] = { type = "label", text = text .. row[1], args = { value = number(value) } }
    end
    -- Without anything going in it is not overloaded, only without power.
    if slowed and (c.input or 0) > .5 then widgets[#widgets + 1] = { type = "label", text = text .. "overloaded" } end
    local input, output = c.input or 0, c.output or 0
    local function amount(v) return through == "through_kw" and string.format("%.1f", v / 1000) or number(v) end
    widgets[#widgets + 1] = { type = "label", text = text .. (through or "through"), args = { input = amount(input), output = amount(output) } }
    return widgets
  end
end

local function open(player, pos, spec, x, z, size)
  local info = tnx.multiblock.info(pos)
  local formed = #spec.plans == 0 or (info and info.formed)
  local widgets
  if formed then
    widgets = spec.status(pos, info)
    if M.held(pos) then table.insert(widgets, 1, { type = "label", text = L .. "held", color = "#ec957d" }) end
  else
    widgets = { { type = "label", text = L .. "unformed" } }
    if spec.size then
      if not size then
        size = {}
        for _, a in ipairs(spec.size) do size[a[1]] = a[4] end
      end
      for _, a in ipairs(spec.size) do
        widgets[#widgets + 1] = { type = "slider", id = a[1], text = L .. "size_" .. a[1], min = a[2], max = a[3], step = 1, value = size[a[1]] }
      end
      widgets[#widgets + 1] = { type = "label", text = spec.size_text }
    end
    for i, plan in ipairs(spec.plans) do
      if plan.text then widgets[#widgets + 1] = { type = "label", text = plan.text } end
      widgets[#widgets + 1] = { type = "button", id = "show" .. i, text = L .. "show", close = true }
      widgets[#widgets + 1] = { type = "button", id = "build" .. i, text = L .. "build", close = true, inline = true }
    end
  end
  widgets[#widgets + 1] = { type = "button", id = "refresh", text = L .. "refresh" }
  tnx.ui.open(player, M.window, { title = spec.title, width = 380, widgets = widgets })
  sessions[player] = { pos = pos, spec = spec, x = x, z = z, size = size, block = tnx.world.get_block(pos) }
end

local function build(player, pos, cells)
  if tnx.rules.get("mode", pos.frame) ~= "creative" then
    -- 256 is the most one call sets; the default 64 is less than the walls of a big boiler.
    return tnx.build.place(cells, { from = "player:" .. player, max = 256 }).done
  end
  local done = true
  for _, cell in ipairs(cells) do
    if cell.state == "missing" and tnx.areas.can("player:" .. player, "build", cell).allowed then
      tnx.world.set_block(cell, cell.block)
    elseif cell.state ~= "ok" then
      done = false
    end
  end
  return done
end

tnx.on("block_used", function(e)
  local spec = specs[e.block]
  if not spec then return end
  local pos = { x = e.x, y = e.y, z = e.z, frame = e.frame or 0 }
  local ok, x, z = M.may_use(e.player, pos)
  if ok then open(e.player, pos, spec, x, z) end
end)

tnx.on("ui_action", function(e)
  if e.window ~= M.window then return end
  local s = sessions[e.player]
  if e.closed then sessions[e.player] = nil end
  if not s then return end
  if tnx.world.get_block(s.pos) ~= s.block or not M.may_use(e.player, s.pos) then
    sessions[e.player] = nil
    tnx.ui.close(e.player, M.window)
    return
  end
  if s.size then
    for _, a in ipairs(s.spec.size) do
      local v = tonumber((e.values or {})[a[1]])
      if v then s.size[a[1]] = math.max(a[2], math.min(a[3], math.floor(v))) end
    end
  end
  if e.button == "refresh" then return open(e.player, s.pos, s.spec, s.x, s.z, s.size) end
  local action, i = (e.button or ""):match("^(%a+)(%d)$")
  local wanted = i and s.spec.plans[tonumber(i)]
  if not wanted then return end
  local plan = plan_for(wanted.id, s)
  if action == "build" and build(e.player, s.pos, plan.cells) then
    tnx.build.clear_preview(e.player, M.window)
    return
  end
  plan = plan_for(wanted.id, s)
  tnx.build.preview(e.player, M.window, plan.cells, { seconds = 90 })
  tnx.players.message(e.player, L .. "plan", { missing = plan.missing, blocked = plan.wrong })
end)
tnx.on("ui_closed", function(e)
  if e.window == M.window then sessions[e.player] = nil end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

return M
