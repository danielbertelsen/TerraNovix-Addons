local cable = require("cable")
local prefix = "nordic_power:"
local ui = "nordic_power.ui."
local voltages = { 12, 24, 48, 230 }
local speeds = { 60, 120, 180, 240, 300, 360, 420, 480, 540, 600 }
local blocks = {}
local sessions = {}

local category = prefix .. "power"
tnx.register_category({ id = category, order = 75, icon = prefix .. "mast_foot_132_wide" })

-- Voltage and speed are values that flow in the grid (punkt 433/434), so one cable type and one shaft type serve every variant.
local cable_node = prefix .. "cable_node"
tnx.register_grid_node_type({ id = cable_node, resource = "tnx:power", role = "conductor",
  max_current = 20, max_voltage = 1000, resistance = 0.005, segment_limit = true })
local shaft_node = prefix .. "shaft_node"
tnx.register_grid_node_type({ id = shaft_node, resource = "tnx:shaft", role = "conductor", max_torque = 4000 })

local function register(id, family, color, visible, config, node_type, node)
  config.name = "block.nordic_power." .. family
  config.family = family
  blocks[id] = config
  tnx.register_block({
    id = id, name_key = config.name, color = color, shape = "model",
    model = config.model or family, model_far = config.model or family, rotates = false,
    textures = { all = config.texture or "nordic_power:workshop_metals" },
    inventory = visible and "creative" or "none", category = visible and category or nil,
    hardness = 1, drops = not config.fields and { { item = prefix .. family } } or nil,
  })
  if node_type then
    config.node_type = node_type
    tnx.bind_grid_node({ block = id, node_type = node_type, ports = config.ports })
  elseif node then
    node.block = id
    tnx.register_grid_node(node)
  end
end

-- fields: { window widget, grid value }
local devices = {
  { id = "electric_generator", color = "#bf864f", electric = true, fields = { { "voltage", "voltage" }, { "amps", "max_current" } },
    node = { resource = "tnx:power", role = "source", voltage = 24, max_current = 5,
      ranges = { voltage = voltages, max_current = { min = 1, max = 10 } } } },
  { id = "electric_consumer", color = "#545fb1", electric = true, fields = { { "amps", "current" } },
    node = { resource = "tnx:power", role = "consumer", current = 5, accepts = { min = 10, max = 260 },
      ranges = { current = { min = 1, max = 10 } } } },
  { id = "mechanical_generator", color = "#708842", fields = { { "rpm", "rpm" }, { "torque", "max_torque" } },
    node = { resource = "tnx:shaft", role = "source", rpm = 120, max_torque = 5,
      ranges = { rpm = speeds, max_torque = { min = 1, max = 10 } } } },
  { id = "mechanical_consumer", color = "#9b5351", fields = { { "torque", "torque" } },
    node = { resource = "tnx:shaft", role = "consumer", torque = 5, accepts = { min = 20, max = 700 },
      ranges = { torque = { min = 1, max = 10 } } } },
}
local sliders = { amps = { 1, 10, 1 }, rpm = { 60, 600, 60 }, torque = { 1, 10, 1 } }

for _, device in ipairs(devices) do
  register(prefix .. device.id, device.id, device.color, true,
    { fields = device.fields, node = device.node, electric = device.electric, mechanical = not device.electric }, nil, device.node)
end

local voltage_options = {}
for _, voltage in ipairs(voltages) do
  voltage_options[#voltage_options + 1] = { id = "v" .. voltage, text = voltage .. " V" }
end
cable.register(register, cable_node)
register(prefix .. "test_shaft", "test_shaft", "#727981", true, { shaft = true, mask = 0 }, shaft_node)
for mask = 1, 63 do
  local model = "test_shaft_" .. mask
  register(prefix .. model, "test_shaft", "#727981", false, { shaft = true, model = model, mask = mask }, shaft_node)
end

for _, mask in ipairs({ 4, 8, 12 }) do
  for _, wall in ipairs({ 1, 2, 5, 6 }) do
    local model = "test_shaft_" .. mask .. "_wall_" .. wall
    register(prefix .. model, "test_shaft", "#727981", false,
      { shaft = true, model = model, mask = mask, wall = wall }, shaft_node)
  end
end

local function can_edit(player_id, pos)
  if tnx.rules.get("mode") ~= "creative" then return false end
  for _, player in ipairs(tnx.players.list()) do
    if player.id == player_id and not player.dead and (player.frame or 0) == pos.frame then
      local dx, dy, dz = player.x - pos.x - 0.5, player.y - pos.y - 0.5, player.z - pos.z - 0.5
      if dx * dx + dy * dy + dz * dz > 64 then return false end
      local actor = "player:" .. player_id
      return tnx.areas.can(actor, "use", pos).allowed and tnx.areas.can(actor, "build", pos).allowed
    end
  end
  return false
end

local function open_panel(player, pos, id)
  local config = blocks[id]
  local info = tnx.grid.info(pos) or {}
  local own = info.values or {}
  local widgets = {}
  for _, field in ipairs(config.fields) do
    local value = own[field[2]] or config.node[field[2]]
    if field[1] == "voltage" then
      widgets[#widgets + 1] = { type = "choice", id = "voltage", text = ui .. "voltage",
        options = voltage_options, value = "v" .. value }
    else
      local s = sliders[field[1]]
      widgets[#widgets + 1] = { type = "slider", id = field[1], text = ui .. field[1],
        min = s[1], max = s[2], step = s[3], value = value }
    end
  end
  widgets[#widgets + 1] = { type = "toggle", id = "enabled", text = ui .. "enabled", value = info.enabled ~= false }
  widgets[#widgets + 1] = info.flow
    and { type = "label", text = ui .. "flow", args = { watts = string.format("%.1f", math.abs(info.flow)) } }
    or { type = "label", text = ui .. "waiting" }
  if config.electric and info.current then
    widgets[#widgets + 1] = { type = "label", text = ui .. "actual_amps", args = { amps = string.format("%.2f", info.current) } }
  end
  widgets[#widgets + 1] = { type = "button", id = "apply", text = ui .. "apply", close = true }
  widgets[#widgets + 1] = { type = "button", id = "refresh", text = ui .. "refresh" }
  tnx.ui.open(player, "power_test", { title = config.name, widgets = widgets })
  sessions[player] = { pos = pos, block = id }
end

tnx.on("before_block_change", function(e)
  local config = blocks[e.new]
  if e.player <= 0 or not config then return end
  if config.fields and tnx.rules.get("mode") ~= "creative" then return false end
  return cable.mount_for_placement(e)
end)

tnx.on("block_used", function(e)
  local config = blocks[e.block]
  if not config or not config.fields then return end
  local pos = { x = e.x, y = e.y, z = e.z, frame = e.frame or 0 }
  if can_edit(e.player, pos) then open_panel(e.player, pos, e.block) end
end)

tnx.on("ui_action", function(e)
  if e.window ~= "power_test" then return end
  local session = sessions[e.player]
  if e.closed then sessions[e.player] = nil end
  if not session or (e.button ~= "apply" and e.button ~= "refresh") then return end
  local pos = session.pos
  local current = tnx.world.get_block(pos)
  if current ~= session.block or not can_edit(e.player, pos) then
    sessions[e.player] = nil
    tnx.ui.close(e.player, "power_test")
    return
  end
  if e.button == "refresh" then
    open_panel(e.player, pos, current)
    return
  end

  local config = blocks[current]
  local values, set = e.values, {}
  for _, field in ipairs(config.fields) do
    local v = values[field[1]]
    if field[1] == "voltage" then v = v and tonumber(v:match("^v(%d+)$")) end
    if v then set[field[2]] = v end
  end
  tnx.grid.set(pos, set)
  tnx.components.set_block(pos, "tnx:grid_node", { enabled = values.enabled == true })
end)

tnx.on("ui_closed", function(e)
  if e.window == "power_test" then sessions[e.player] = nil end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)


local install_shaft_animation = require("shaft")
install_shaft_animation(blocks)

local install_infrastructure = require("infrastructure")
install_infrastructure(blocks)

-- Blocks for the machines the player builds: cubes with their own texture, or a small model on the shared texture sheet.
local function machine_block(id, o)
  tnx.register_block({ id = id, name_key = "block." .. id:gsub(":", "."), color = "#8a7a62", hardness = 1.5,
    shape = o.model and "model" or "cube", model = o.model, model_far = o.model,
    textures = { all = prefix .. (o.texture or "machinery") }, rotates = o.rotates or false, place = o.rotates and "face_player" or nil,
    interact = o.interact, inventory = o.visible and "creative" or "none", category = category })
end
require("sources")(blocks, machine_block)
require("drive")(blocks, machine_block)
require("hydro")(blocks, machine_block)
require("generators")(blocks, machine_block)
require("motors")(blocks, machine_block)
require("recipes")
