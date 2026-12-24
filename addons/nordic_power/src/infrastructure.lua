local prefix = "nordic_power:"
local category = prefix .. "power"
local phases = { "a", "b", "c" }
local turns = { "", "_rw", "_rn", "_re" }
local installed_turns = { "", "_west", "_north", "_east" }
local axes = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
local overhead = {
  { kv = 22, voltage = 22000, span = 40, sag = 1.25, radius = .034, spacing = .62, anchor_x = 1, old_pitch = .758621, pitch = 1.24, anchor_y = .94, color = "#8c7763" },
  { kv = 132, voltage = 132000, span = 64, sag = 2.25, radius = .043, spacing = .93, anchor_x = .5, old_pitch = 1.137931, pitch = 2.20, anchor_y = 1.10, color = "#666d7d" },
  { kv = 420, voltage = 420000, span = 96, sag = 3.8, radius = .051, spacing = 1.24, anchor_x = 1, old_pitch = 1.517241, pitch = 3.16, anchor_y = 1.10, color = "#444c55" },
}

local function terminal_id(voltage)
  return prefix .. "line_terminal_" .. voltage
end

local function block(id, color, model, options)
  options = options or {}
  tnx.register_block({
    id = id, name_key = options.name_key or "block." .. id:gsub(":", "."), color = color, hardness = 2.0,
    shape = model and "model" or "cube", model = model, model_far = model,
    rotates = options.rotates or false, place = options.rotates and (options.place or "face_away") or nil,
    inventory = options.hidden and "none" or "creative", category = not options.hidden and category or nil,
    hit = options.hit, collision = options.collision or options.hit, textures = model and { all = prefix .. (options.texture or "workshop_metals") } or nil,
    transparent = options.transparent, drops = options.drops and { { item = options.drops } } or nil,
  })
end

local function terminal_type(voltage)
  return prefix .. "terminal_node_" .. voltage
end

local function register_terminal_node(voltage)
  tnx.register_grid_node_type({
    id = terminal_type(voltage), resource = "tnx:power",
    role = "conductor", max_voltage = voltage * 1.1, rate = 1e9,
  })
  tnx.bind_grid_node({ block = terminal_id(voltage), node_type = terminal_type(voltage) })
end

local function line_profile(spec, wide)
  return prefix .. "overhead_" .. spec.kv .. (wide and "_three_phase" or "")
end

local function points_for(spec, wide)
  local profile = line_profile(spec, true)
  local points = {}
  for i, phase in ipairs(phases) do
    points[phase] = {
      x = wide and .5 + (i - 2) * spec.pitch or spec.anchor_x + (i - 2) * spec.old_pitch,
      y = wide and spec.anchor_y or (i == 2 and .86 or .975),
      z = .5, profiles = { profile },
    }
  end
  if not wide then
    points.midpoint = { x = spec.anchor_x, y = .98, z = .5, profiles = { line_profile(spec, false) } }
  end
  return points
end

return function(blocks)
  local line_profiles = {}
  local line_endpoints = {}

  local function register_endpoint(spec, id, wide, points)
    line_endpoints[id] = spec.voltage
    tnx.register_attach_points({ block = id, points = points or points_for(spec, wide) })
  end

  local bushing_placements = {}
  local function register_bushings(voltage, color, spec)
    local name = "bushing_" .. voltage
    for i, suffix in ipairs(installed_turns) do
      local id = prefix .. name .. suffix
      block(id, color, name .. suffix, { rotates = i == 1, hidden = i ~= 1, drops = i ~= 1 and prefix .. name or nil,
        name_key = "block.nordic_power." .. name })
      tnx.bind_grid_node({ block = id, node_type = terminal_type(voltage) })
      bushing_placements[prefix .. name .. turns[i]] = id
      if spec then
        local points = {}
        local y = ({ [22] = .91, [132] = 1.18, [420] = 1.62 })[spec.kv]
        for phase_index, phase in ipairs(phases) do
          local offset = (phase_index - 2) * .31
          points[phase] = { x = .5 + offset * axes[i][1], y = y, z = .5 + offset * axes[i][2],
            profiles = { line_profile(spec, true) } }
        end
        register_endpoint(spec, id, false, points)
      else
        blocks[id] = { cable_terminal = voltage, manual_build = true }
      end
    end
  end

  tnx.on("before_block_change", function(e)
    local id = bushing_placements[e.new]
    if id and id ~= e.new then return { change = { new = id } } end
  end)

  local small = prefix .. "transformer_230_1"
  block(small, "#5b6b70", "transformer_230_1")
  blocks[small] = { cable_ports = { [1] = true, [2] = true } }
  tnx.register_grid_node({
    id = small, block = small, role = "converter", rate = 4600, efficiency = .97, ratio = 1000 / 230, reversible = true,
    a = { face = "west" }, b = { face = "east" },
  })
  block(prefix .. "pylon_section", "#77818b", "pylon_section")
  block(prefix .. "transformer_frame", "#49545e")
  block(prefix .. "transformer_core", "#4d6670")
  block(terminal_id(1000), "#6a858c", "terminal_1000")
  blocks[terminal_id(1000)] = { cable_terminal = 1000 }
  register_terminal_node(1000)
  register_bushings(1000, "#6a858c")

  for _, spec in ipairs(overhead) do
    block(terminal_id(spec.voltage), spec.color, "terminal_" .. spec.voltage)
    register_terminal_node(spec.voltage)
    register_endpoint(spec, terminal_id(spec.voltage), false)
    register_bushings(spec.voltage, spec.color, spec)

    -- Keep the original offset profile so spans saved in 0.2.2 retain their appearance.
    local legacy_shapes = {}
    for phase = -1, 1 do
      legacy_shapes[#legacy_shapes + 1] = {
        circle = { radius = spec.radius, sides = 6, u = phase * spec.spacing },
        color = spec.color, metallic = .65, roughness = .48,
      }
    end
    local width = spec.spacing + spec.radius + .025
    tnx.register_curve_profile({
      id = line_profile(spec, false), collision = "hit", keep_up = true, shapes = legacy_shapes,
      hitbox = { -width, -.10, width, .10 },
    })

    local profile = line_profile(spec, true)
    line_profiles[profile] = spec
    local hit = spec.radius + .045
    tnx.register_curve_profile({
      id = profile, collision = "hit", keep_up = true,
      shapes = { { circle = { radius = spec.radius, sides = 6 },
        color = spec.color, metallic = .65, roughness = .48 } },
      hitbox = { -hit, -hit, hit, hit },
    })
    tnx.register_item({
      id = prefix .. "air_line_" .. spec.kv, color = spec.color, stack = 1, inventory = "creative",
      category = category, curve_tool = { profile = profile, max_length = spec.span, sag = spec.sag, group = phases },
    })
  end

  local install_masts = require("mast")
  install_masts(block, function(spec, id, wide, orientations, hit, drops)
    block(id, spec.color, id:sub(#prefix + 1), { rotates = true, hidden = true, hit = hit, drops = drops })
    tnx.bind_grid_node({ block = id, node_type = terminal_type(spec.voltage), rotates = true })
    register_endpoint(spec, id, wide)
    for _, suffix in ipairs(orientations) do line_endpoints[id .. suffix] = spec.voltage end
  end, function(spec, id, dx, dy)
    local points = points_for(spec, true)
    for _, point in pairs(points) do
      point.x, point.y = point.x - dx, point.y - dy
      point.on = { x = -dx, y = -dy, z = 0 }
    end
    tnx.register_attach_points({ block = id, points = points })
  end, overhead)

  require("transformer")(block)

  local function matching_terminal(endpoint, voltage)
    return endpoint and line_endpoints[endpoint.block] == voltage
      and endpoint.grid and endpoint.grid.resource == "tnx:power"
  end

  tnx.on("before_curve_place", function(e)
    local spec = line_profiles[e.profile]
    if e.mod ~= "nordic_power" or not spec then return end
    local a, b = e.from_block, e.to_block
    if not e.group or not matching_terminal(a, spec.voltage) or not matching_terminal(b, spec.voltage)
        or (a.x == b.x and a.y == b.y and a.z == b.z and a.frame == b.frame) then
      return { cancel = true, reason = "nordic_power.air_line.matching_terminals" }
    end
    local actor = "player:" .. e.player
    if not tnx.areas.can(actor, "build", a).allowed or not tnx.areas.can(actor, "build", b).allowed then
      return { cancel = true, reason = "nordic_power.air_line.protected" }
    end
  end)

  tnx.on("curve_placed", function(e)
    local spec = line_profiles[e.profile]
    if e.mod ~= "nordic_power" or not spec then return end
    local result = tnx.grid.link(e.id, {
      curve = e.id, from = e.from_block, to = e.to_block, player = e.player, max_current = 20,
      max_voltage = spec.voltage * 1.1,
    })
    if not result.ok then
      tnx.curves.remove(e.id)
      tnx.players.message(e.player, "nordic_power.air_line.link_failed", { reason = result.reason })
    end
  end)

end
