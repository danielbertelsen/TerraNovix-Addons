local cable = require("cable")
local prefix = "nordic_power:"
local ui = "nordic_power.ui."
local voltages = { 12, 24, 48, 230 }
local speeds = { 60, 120, 180, 240, 300, 360, 420, 480, 540, 600 }
local blocks = {}
local sessions = {}
local node_types = {}

local category = prefix .. "power"
tnx.register_category({ id = category, order = 75, icon = prefix .. "mast_foot_132_wide" })

local function device_id(family, first, second, enabled)
  return string.format("%s%s_%d_%d%s", prefix, family, first, second, enabled and "" or "_off")
end

local function register(id, family, color, visible, config, resource, role, watts)
  config.name = "block.nordic_power." .. family
  config.family = family
  config.watts = watts
  blocks[id] = config
  tnx.register_block({
    id = id, name_key = config.name, color = color, shape = "model",
    model = config.model or family, model_far = config.model or family, rotates = false,
    textures = { all = config.texture or "nordic_power:workshop_metals" },
    inventory = visible and "creative" or "none", category = visible and category or nil,
  })
  if config.enabled ~= false and not config.no_node then
    if config.cable or config.shaft then
      local type_id = config.cable and (prefix .. "cable_node_" .. config.voltage) or (prefix .. "shaft_node")
      if not node_types[type_id] then
        tnx.register_grid_node_type({
          id = type_id, resource = resource, role = role, rate = watts, voltage = config.voltage,
          segment_limit = config.cable and true or nil,
        })
        node_types[type_id] = true
      end
      config.node_type = type_id
      tnx.bind_grid_node({ block = id, node_type = type_id, ports = config.ports })
    else
      tnx.register_grid_node({ block = id, resource = resource, role = role, rate = watts, voltage = config.voltage })
    end
  end
end

local devices = {
  { id = "electric_generator", color = "#bf864f", electric = true, role = "source" },
  { id = "electric_consumer", color = "#545fb1", electric = true, role = "consumer" },
  { id = "mechanical_generator", color = "#708842", role = "source" },
  { id = "mechanical_consumer", color = "#9b5351", role = "consumer" },
}

for _, device in ipairs(devices) do
  local resource = device.electric and "tnx:power" or "tnx:shaft"
  local first_values = device.electric and voltages or speeds
  local default_first = device.electric and 24 or 120
  for _, first in ipairs(first_values) do
    for second = 1, 10 do
      for _, enabled in ipairs({ true, false }) do
        local config = { enabled = enabled }
        local watts = first * second
        if device.electric then
          config.voltage = first
          config.amps = second
        else
          config.rpm = first
          config.torque = second
          watts = watts * 2 * math.pi / 60
        end
        local visible = enabled and first == default_first and second == 5
        register(device_id(device.id, first, second, enabled), device.id, device.color, visible,
          config, resource, device.role, watts)
      end
    end
  end
end

local voltage_options = {}
for _, voltage in ipairs(voltages) do
  voltage_options[#voltage_options + 1] = { id = "v" .. voltage, text = voltage .. " V" }
end
cable.register(register, voltages)
register(prefix .. "test_shaft", "test_shaft", "#727981", true,
  { shaft = true, mask = 0 }, "tnx:shaft", "conductor", 1000)
for mask = 1, 63 do
  local model = "test_shaft_" .. mask
  register(prefix .. model, "test_shaft", "#727981", false,
    { shaft = true, model = model, mask = mask }, "tnx:shaft", "conductor", 1000)
end

for _, mask in ipairs({ 4, 8, 12 }) do
  for _, wall in ipairs({ 1, 2, 5, 6 }) do
    local model = "test_shaft_" .. mask .. "_wall_" .. wall
    register(prefix .. model, "test_shaft", "#727981", false,
      { shaft = true, model = model, mask = mask, wall = wall }, "tnx:shaft", "conductor", 1000)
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
  local widgets = {}
  if config.voltage then
    widgets[#widgets + 1] = { type = "choice", id = "voltage", text = ui .. "voltage",
      options = voltage_options, value = "v" .. config.voltage }
  end
  if config.amps then
    widgets[#widgets + 1] = { type = "slider", id = "amps", text = ui .. "amps",
      min = 1, max = 10, step = 1, value = config.amps }
  end
  if config.rpm then
    widgets[#widgets + 1] = { type = "slider", id = "rpm", text = ui .. "rpm",
      min = 60, max = 600, step = 60, value = config.rpm }
    widgets[#widgets + 1] = { type = "slider", id = "torque", text = ui .. "torque",
      min = 1, max = 10, step = 1, value = config.torque }
  end
  if config.enabled ~= nil then
    widgets[#widgets + 1] = { type = "toggle", id = "enabled", text = ui .. "enabled",
      value = config.enabled }
  end

  local grid = config.enabled ~= false and tnx.grid.info(pos) or nil
  local watts = grid and math.abs(grid.flow) or nil
  if config.enabled == false then watts = 0 end
  widgets[#widgets + 1] = { type = "label",
    text = ui .. "capacity",
    args = { watts = string.format("%.1f", config.watts) } }
  widgets[#widgets + 1] = watts and
    { type = "label", text = ui .. "flow", args = { watts = string.format("%.1f", watts) } }
    or { type = "label", text = ui .. "waiting" }
  if config.voltage and watts then
    widgets[#widgets + 1] = { type = "label", text = ui .. "actual_amps",
      args = { amps = string.format("%.2f", watts / config.voltage) } }
  end
  widgets[#widgets + 1] = { type = "button", id = "apply", text = ui .. "apply", close = true }
  widgets[#widgets + 1] = { type = "button", id = "refresh", text = ui .. "refresh" }
  tnx.ui.open(player, "power_test", { title = config.name, widgets = widgets })
  sessions[player] = { pos = pos, block = id }
end

tnx.on("before_block_change", function(e)
  local config = blocks[e.new]
  if e.player <= 0 or not config or config.manual_build then return end
  if tnx.rules.get("mode") ~= "creative" then return false end
  local voltage = cable.placement_voltage(e.new)
  if voltage ~= nil then return cable.mount_for_placement(e, voltage) end
end)

tnx.on("block_used", function(e)
  local config = blocks[e.block]
  if not config or config.enabled == nil then return end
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
  local values = e.values
  local voltage = values.voltage and tonumber(values.voltage:match("^v(%d+)$"))
  local next_id
  if config.amps and voltage and values.amps then
    next_id = device_id(config.family, voltage, values.amps, values.enabled == true)
  elseif config.rpm and values.rpm and values.torque then
    next_id = device_id(config.family, values.rpm, values.torque, values.enabled == true)
  end
  if next_id and next_id ~= current and blocks[next_id] then
    tnx.world.set_block(pos, next_id)
  end
end)

tnx.on("ui_closed", function(e)
  if e.window == "power_test" then sessions[e.player] = nil end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)


local install_shaft_animation = require("shaft")
install_shaft_animation(blocks)

local install_infrastructure = require("infrastructure")
install_infrastructure(blocks)
