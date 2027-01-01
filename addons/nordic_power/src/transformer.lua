local station = require("station")
local prefix = "nordic_power:"
local cabinet_box = { .10, .30, .10, .90, .99, .90 }
local designs = {
  { id = "transformer_1_22", low = 1000, high = 22000, rate = 20000, efficiency = .98, pattern = {
    { "LCF", "FFF" },
    { "FRH", " R " },
  } },
  { id = "transformer_22_132", low = 22000, high = 132000, rate = 250000, efficiency = .99, pattern = {
    { "FFCFF", "FFFFF" },
    { "FFRFF", "FRRRF" },
    { "L   H", "     " },
  } },
  { id = "transformer_132_420", low = 132000, high = 420000, rate = 1000000, efficiency = .99, pattern = {
    { "FFCFF", "FFFFF", "FFFFF" },
    { "FFRFF", "FRRRF", "FFFFF" },
    { "FFRFF", "FRRRF", " FFF " },
    { "L   H", "     ", "     " },
  } },
}
local roof_stations = {
  transformer_1_22 = {
    { "FFFFF", "FFCFF", "FFFFF" },
    { "     ", " RRR ", "     " },
    { "     ", " L H ", "     " },
  },
  transformer_22_132 = {
    { "FFFFFFF", "FFFFFFF", "FFFCFFF", "FFFFFFF", "FFFFFFF" },
    { "       ", " RRRRR ", " RRRRR ", " RRRRR ", "       " },
    { "       ", "   R   ", " R R R ", "   R   ", "       " },
    { "       ", "       ", " L   H ", "       ", "       " },
  },
  transformer_132_420 = {
    { "FFFFFFFFFFF", "FFFFFFFFFFF", "FFFFFFFFFFF", "FFFFFCFFFFF", "FFFFFFFFFFF", "FFFFFFFFFFF", "FFFFFFFFFFF" },
    { "           ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", "           " },
    { "           ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", "           " },
    { "           ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", " RRRRRRRRR ", "           " },
    { "           ", "     R     ", "     R     ", " R   R   R ", "     R     ", "     R     ", "           " },
    { "           ", "           ", "           ", " L       H ", "           ", "           ", "           " },
  },
}
local function with_side_cabinet(pattern)
  local base = {}
  local old_z
  for z, row in ipairs(pattern[1]) do
    if row:find("C", 1, true) then old_z = z end
    base[z] = row:gsub("C", "F")
  end
  local middle = (#base[1] + 1) // 2
  base[1] = base[1]:sub(1, middle - 1) .. "C" .. base[1]:sub(middle + 1)
  local updated = { base }
  for y = 2, #pattern do updated[y] = pattern[y] end
  return updated, { x = 0, y = 0, z = old_z - 1 }
end

local window = "transformer"
local lang = "nordic_power.transformer."
local directions = { "", "_rw", "_rn", "_re" }
local installed = { "", "_west", "_north", "_east" }

local function terminal(voltage)
  return prefix .. "line_terminal_" .. voltage
end

local function check_plan(plan, player)
  if not plan or plan.wrong > 0 or plan.unloaded > 0 then return false end
  local actor = "player:" .. player
  for _, cell in ipairs(plan.cells) do
    if cell.state == "missing" and (cell.found ~= "base:air" or not tnx.areas.can(actor, "build", cell).allowed) then
      return false
    end
  end
  return true
end

return function(block)
  local cabinets, placement, sessions = {}, {}, {}

  local function register(spec, id, pattern, model, options)
    local official_id = prefix .. id
    local title = "block.nordic_power." .. (options.name or id)
    block(official_id, "#385861", options.cabinet and "transformer_cabinet" or nil,
      { hidden = not options.visible, hit = options.cabinet and { cabinet_box } or nil,
        rotates = options.visible, place = "face_player", name_key = title,
        drops = options.rotation and options.rotation > 0 and prefix .. options.name or nil })
    local low, high = terminal(spec.low), terminal(spec.high)
    local key = { C = official_id, F = { prefix .. "transformer_frame", station.CONTROL }, R = prefix .. "transformer_core", L = low, H = high }
    if options.rotation then
      local suffix = installed[options.rotation + 1]
      low, high = prefix .. "bushing_" .. spec.low .. suffix, prefix .. "bushing_" .. spec.high .. suffix
      key.L, key.H = low, high
    end
    tnx.register_multiblock({
      id = official_id, controller = official_id, pattern = pattern, rotate = true, mirror = false, key = key,
      formed_model = { id = prefix .. model, offset = options.offset,
        hide = options.cabinet and { "F", "R" } or { "C", "F", "R" } },
    })
    tnx.register_grid_node({
      id = official_id, role = "converter", multiblock = official_id, rate = spec.rate, efficiency = spec.efficiency,
      ratio = spec.high / spec.low, reversible = true, a = { block = low }, b = { block = high },
    })
    if options.cabinet then
      -- This machine definition only provides the core's right-click override.
      tnx.register_machine({ id = official_id, block = official_id, screen = false,
        buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
    end
    local cabinet = { id = official_id, orientation = options.rotation, title = title }
    cabinets[official_id] = cabinet
    return cabinet
  end

  for _, spec in ipairs(designs) do
    local roof = spec.id .. "_station"
    register(spec, spec.id, spec.pattern, spec.id .. "_formed", { cabinet = true })
    register(spec, roof, roof_stations[spec.id], roof .. "_formed", {})
    local pattern, offset = with_side_cabinet(roof_stations[spec.id])
    register(spec, roof .. "_cabinet", pattern, roof .. "_formed", { cabinet = true, offset = offset })
    local name = roof .. "_control"
    for i, suffix in ipairs(directions) do
      local cabinet = register(spec, name .. installed[i], pattern, roof .. "_tank", {
        rotation = i - 1, cabinet = true, visible = i == 1, offset = offset, name = name,
      })
      placement[prefix .. name .. suffix] = cabinet
      placement[cabinet.id] = cabinet
    end
  end

  local function plan_for(cabinet, position)
    local built = tnx.multiblock.info(position)
    local orientation = built and built.formed and built.orientation or cabinet.orientation
    return tnx.multiblock.plan(cabinet.id, position, orientation and { orientation = orientation } or nil)
  end

  tnx.on("before_block_change", function(e)
    local cabinet = placement[e.new]
    if not cabinet or e.player <= 0 then return end
    if tnx.rules.get("mode", e.frame or 0) == "creative" then
      local plan = tnx.multiblock.plan(cabinet.id, e, { orientation = cabinet.orientation })
      if not check_plan(plan, e.player) then
        tnx.players.message(e.player, lang .. "blocked")
        return false
      end
    end
    if e.new ~= cabinet.id then return { change = { new = cabinet.id } } end
  end)

  tnx.on("block_changed", function(e)
    local cabinet = placement[e.new]
    if not cabinet or e.player <= 0 or tnx.rules.get("mode", e.frame or 0) ~= "creative" then return end
    local plan = tnx.multiblock.plan(cabinet.id, e, { orientation = cabinet.orientation })
    if not check_plan(plan, e.player) then return end
    for _, cell in ipairs(plan.cells) do
      if not cell.controller and cell.state == "missing" and tnx.world.get_block(cell) == "base:air" then
        tnx.world.set_block(cell, cell.block)
      end
    end
  end, { blocks = { "nordic_power:*" } })

  local function show(player, pos, cabinet)
    local readings = tnx.grid.converter(pos)
    local info = tnx.multiblock.info(pos)
    local function side(reading)
      local network = reading and reading.at and tnx.grid.info(reading.at)
      local current = reading and math.abs(reading.current or 0) or 0
      local energized = current > 0 or (network and network.network and (network.network.supply or 0) > 0)
      return { v = string.format("%.0f", energized and reading.voltage or 0), a = string.format("%.3f", current) }, energized
    end
    local low, low_live = side(readings and readings.a)
    local high, high_live = side(readings and readings.b)
    local state = "unformed"
    if info and info.formed then
      state = readings and (readings.input or 0) > 0 and "flowing" or ((low_live or high_live) and "idle" or "unpowered")
    end
    tnx.ui.open(player, window, { title = cabinet.title, width = 350, widgets = {
      { type = "label", text = station.held(pos) and "nordic_power.station.held" or lang .. state },
      { type = "label", text = lang .. "low_side", args = low },
      { type = "label", text = lang .. "high_side", args = high },
      { type = "button", id = "show_blocks", text = lang .. "show_blocks", close = true },
      { type = "button", id = "refresh", text = lang .. "refresh", inline = true },
    } })
  end

  local function allowed(player, pos)
    for _, p in ipairs(tnx.players.list()) do
      if p.id == player and not p.dead and (p.frame or 0) == pos.frame then
        local x, y, z = p.x - pos.x - .5, p.y - pos.y - .5, p.z - pos.z - .5
        return x*x + y*y + z*z <= 64 and tnx.areas.can("player:" .. player, "use", pos).allowed
      end
    end
    return false
  end

  tnx.on("block_used", function(e)
    local cabinet = cabinets[e.block]
    if not cabinet then return end
    local pos = { x = e.x, y = e.y, z = e.z, frame = e.frame or 0 }
    if not allowed(e.player, pos) then return end
    sessions[e.player] = { pos = pos, cabinet = cabinet }
    show(e.player, pos, cabinet)
  end)

  tnx.on("ui_action", function(e)
    if e.window ~= window then return end
    local session = sessions[e.player]
    if e.closed then sessions[e.player] = nil end
    if not session then return end
    local pos, cabinet = session.pos, session.cabinet
    if tnx.world.get_block(pos) ~= cabinet.id or not allowed(e.player, pos) then
      sessions[e.player] = nil
      tnx.ui.close(e.player, window)
    elseif e.button == "refresh" then
      show(e.player, pos, cabinet)
    elseif e.button == "show_blocks" then
      local plan = plan_for(cabinet, pos)
      tnx.build.preview(e.player, window, plan.cells, { seconds = 45 })
      tnx.players.message(e.player, lang .. "plan", { missing = plan.missing, blocked = plan.wrong })
    end
  end)
  tnx.on("ui_closed", function(e)
    if e.window == window then sessions[e.player] = nil end
  end)
  tnx.on("player_left", function(e) sessions[e.id] = nil end)
end
