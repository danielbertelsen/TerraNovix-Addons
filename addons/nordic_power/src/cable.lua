local cable = {}
local prefix = "nordic_power:test_cable"
local directions = {
  { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 },
}
local planes = {
  f = { 1, 2, 3, 4, 5, 6 }, e = { 3, 4, 5, 6 }, w = { 3, 4, 5, 6 },
  s = { 1, 2, 3, 4 }, n = { 1, 2, 3, 4 },
}

local function key(pos)
  return string.format("%d:%d:%d:%d", pos.frame or 0, pos.x, pos.y, pos.z)
end

local function adjacent(pos, dir)
  return { x = pos.x + dir[1], y = pos.y + dir[2], z = pos.z + dir[3], frame = pos.frame }
end

local function cable_id(voltage, mount, mask)
  if voltage == 0 and mount == "f" and mask == 0 then return prefix end
  return string.format("%s_%d_%s_%d", prefix, voltage, mount, mask)
end

local mount_order = { "e", "w", "s", "n" }
local mounts = { e = 1, w = 2, s = 5, n = 6 }
local faces = { "east", "west", "up", "down", "south", "north" }
local opposite = { 2, 1, 4, 3, 6, 5 }
local rise_limit = 12
local active_rises = {}

local function edge_id(voltage, mount)
  return string.format("%s_%d_edge_%s", prefix, voltage, mount)
end

local function same_rating(a, b)
  return a and b and a.cable and b.cable and a.fixed_voltage == b.fixed_voltage
end

local function solid(id)
  return id and tnx.world.has_tag(id, "#nordic_power:shaft_wall_supports")
end

local function allows(config, i)
  return not config.corner or i == 4 or i == mounts[config.corner]
end

local function corner_neighbors(pos, mount)
  local inward = directions[mounts[mount]]
  local wall_cable = adjacent(pos, directions[4])
  return wall_cable, adjacent(pos, inward), adjacent(wall_cable, inward)
end

local function can_build(pos, players)
  for _, player in ipairs(players) do
    if not player.dead and (player.frame or 0) == (pos.frame or 0) then
      local x, y, z = player.x - pos.x - .5, player.y - pos.y - .5, player.z - pos.z - .5
      if x*x + y*y + z*z <= 256 and tnx.areas.can("player:" .. player.id, "build", pos).allowed then return true end
    end
  end
  return false
end

function cable.swap(pos, id, blocks)
  local current, next_block = blocks[tnx.world.get_block(pos)], blocks[id]
  if current and next_block and current.node_type and current.node_type == next_block.node_type then
    return tnx.grid.set_variant(pos, id).ok
  end
  return tnx.world.set_block(pos, id)
end

local function prepare(nearby, blocks)
  local pending, wanted_rises = {}, {}
  local writes, rises = 0, 0
  local players
  local function replace(pos, id)
    local k = key(pos)
    if writes < 64 and not pending[k] and cable.swap(pos, id, blocks) then
      pending[k] = true
      writes = writes + 1
    end
  end
  for _, entry in ipairs(nearby) do
    local pos = entry.pos
    local current = blocks[pos.block]
    if current.corner then
      local a, b, support = corner_neighbors(pos, current.corner)
      local a_id, b_id, support_id = tnx.world.get_block(a), tnx.world.get_block(b), tnx.world.get_block(support)
      if a_id and b_id and support_id then
        local wall, top = blocks[a_id], blocks[b_id]
        if not (same_rating(current, wall) and wall.mount == current.corner and same_rating(current, top) and top.mount == "f" and solid(support_id)) then
          replace(pos, "base:air")
        end
      end
    elseif current.cable and current.mount ~= "f" then
      local above = adjacent(pos, directions[3])
      local _, top, support = corner_neighbors(above, current.mount)
      local support_id = tnx.world.get_block(support)
      local top_cable = blocks[tnx.world.get_block(top)]
      if support_id and not solid(support_id) then
        replace(pos, cable_id(current.voltage, "f", 0))
      elseif solid(support_id) and same_rating(current, top_cable) and top_cable.mount == "f"
          and tnx.world.get_block(above) == "base:air" then
        players = players or tnx.players.list()
        if can_build(above, players) then replace(above, edge_id(current.fixed_voltage or 0, current.mount)) end
      end
    elseif current.cable then
      local below_id = tnx.world.get_block(adjacent(pos, directions[4]))
      local below = blocks[below_id]
      local above = blocks[tnx.world.get_block(adjacent(pos, directions[3]))]
      if below_id and not solid(below_id) and (same_rating(current, below) or same_rating(current, above)) then
        for _, mount in ipairs(mount_order) do
          if solid(tnx.world.get_block(adjacent(pos, directions[mounts[mount]]))) then
            replace(pos, cable_id(current.voltage, mount, 0))
            break
          end
        end
      end
      if not pending[key(pos)] and same_rating(current, above) and above.mount and above.mount ~= "f" and rises < rise_limit
          and solid(tnx.world.get_block(adjacent(pos, directions[mounts[above.mount]]))) then
        wanted_rises[key(pos)] = { pos = pos, mount = above.mount, fixed_voltage = current.fixed_voltage }
        rises = rises + 1
      end
    end
  end
  return pending, wanted_rises
end

local function show_rises(wanted)
  local used, shown = {}, {}
  for id, rise in pairs(active_rises) do
    if not wanted[id] then
      tnx.fx.remove("cable_rise_" .. rise.slot)
      active_rises[id] = nil
    else
      used[rise.slot] = true
    end
  end
  local slot = 1
  for id, rise in pairs(wanted) do
    local old = active_rises[id]
    if old and old.mount == rise.mount and old.fixed_voltage == rise.fixed_voltage then
      shown[id] = true
    else
      while used[slot] do slot = slot + 1 end
      local index = old and old.slot or slot
      local applied = tnx.fx.set("cable_rise_" .. index, rise.pos, {
        range = 16, model = { id = "nordic_power:cable_rise_" .. rise.mount,
          texture = rise.fixed_voltage and "nordic_power:cable_1kv" or "nordic_power:workshop_metals" },
      })
      if applied then
        active_rises[id] = { slot = index, mount = rise.mount, fixed_voltage = rise.fixed_voltage }
        used[index], shown[id] = true, true
      end
    end
  end
  return shown
end

function cable.register(register, voltages)
  local voltage_options = { 0, 1000 }
  for _, voltage in ipairs(voltages) do voltage_options[#voltage_options + 1] = voltage end
  for _, voltage in ipairs(voltage_options) do
    local fixed_voltage = voltage == 1000 and voltage or nil
    local family = fixed_voltage and "test_cable_1kv" or "test_cable"
    for _, mount in ipairs({ "f", "e", "w", "s", "n" }) do
      for mask = 0, (1 << #planes[mount]) - 1 do
        local id = cable_id(voltage, mount, mask)
        register(id, family, "#a96846", mount == "f" and mask == 0 and (voltage == 0 or fixed_voltage ~= nil),
          { cable = true, voltage = voltage, mount = mount, mask = mask, fixed_voltage = fixed_voltage, texture = fixed_voltage and "nordic_power:cable_1kv", no_node = voltage == 0,
            model = string.format("cable_%s_%d", mount, mask) },
          "tnx:power", "conductor", voltage * (voltage >= 230 and 20 or 10))
      end
    end
  end
  for _, voltage in ipairs(voltage_options) do
    local fixed_voltage = voltage == 1000 and voltage or nil
    local family = fixed_voltage and "test_cable_1kv" or "test_cable"
    for _, mount in ipairs(mount_order) do
      register(edge_id(voltage, mount), family, "#a96846", false,
        { cable = true, corner = mount, voltage = voltage, fixed_voltage = fixed_voltage, texture = fixed_voltage and "nordic_power:cable_1kv", no_node = voltage == 0,
          model = "cable_edge_" .. mount, ports = { down = "both", [faces[mounts[mount]]] = "both" } },
        "tnx:power", "conductor", voltage * (voltage >= 230 and 20 or 10))
    end
  end
  -- Prior save IDs are converted by the first cable update.
  for _, voltage in ipairs(voltages) do
    for mask = 0, 15 do
      local id = prefix .. "_" .. voltage .. (mask == 0 and "" or "_m" .. mask)
      local floor_mask = (mask & 3) | ((mask & 12) << 2)
      register(id, "test_cable", "#a96846", false,
        { cable = true, voltage = voltage, mount = "f", mask = floor_mask,
          model = "cable_f_" .. floor_mask, no_node = true },
        "tnx:power", "conductor", 0)
    end
  end
end

function cable.placement_voltage(id)
  if id == prefix then return 0 end
  if id == cable_id(1000, "f", 0) then return 1000 end
end

function cable.mount_for_placement(event, voltage)
  for _, player in ipairs(tnx.players.list()) do
    if player.id == event.player and (player.frame or 0) == (event.frame or 0) and player.eye and player.look then
      local frame = event.frame or 0
      local eye = { x = player.eye.x, y = player.eye.y, z = player.eye.z, frame = frame }
      local hit = tnx.world.raycast(eye, player.look, { max = 8 })
      if not hit or not hit.face then return end
      local f = hit.face
      if f.y ~= 0 or hit.x + f.x ~= event.x or hit.y ~= event.y or hit.z + f.z ~= event.z then return end
      if not tnx.world.has_tag(hit.block, "#nordic_power:shaft_wall_supports") then return end
      local mount = f.x == 1 and "w" or f.x == -1 and "e" or f.z == 1 and "n" or f.z == -1 and "s"
      if mount then return { change = { new = cable_id(voltage, mount, 0) } } end
      return
    end
  end
end

local function discover(start, blocks, visited, budget)
  local queue = { start }
  visited[key(start)] = true
  local source_voltage, conflict, transformer_voltage = 0, false, nil
  local index = 1
  while queue[index] and budget > 0 do
    local pos = queue[index]
    budget = budget - 1
    index = index + 1
    local current = blocks[tnx.world.get_block(pos)]
    for i, direction in ipairs(directions) do
      local neighbor = adjacent(pos, direction)
      local id = key(neighbor)
      if allows(current, i) and not visited[id] then
        local config = blocks[tnx.world.get_block(neighbor)]
        if same_rating(current, config) and allows(config, opposite[i]) then
          visited[id] = true
          queue[#queue + 1] = neighbor
        elseif not current.fixed_voltage and config and config.family == "electric_generator" and config.enabled then
          if source_voltage ~= 0 and source_voltage ~= config.voltage then conflict = true end
          source_voltage = config.voltage
        elseif not current.fixed_voltage and config and config.cable_ports then
          local port = config.cable_ports[opposite[i]]
          if port == 230 then transformer_voltage = port end
        end
      end
    end
  end
  if queue[index] then return {}, 0, budget end
  local initial = blocks[tnx.world.get_block(start)]
  local voltage = source_voltage ~= 0 and source_voltage or transformer_voltage or 0
  if conflict then voltage = 0 end
  return queue, initial.fixed_voltage or voltage, budget
end

local function shape_mask(pos, current, voltage, blocks, rise)
  local mask = 0
  for bit, i in ipairs(planes[current.mount]) do
    local block = tnx.world.get_block(adjacent(pos, directions[i]))
    local neighbor = blocks[block]
    local flag = 1 << (bit - 1)
    local terminal = neighbor and (neighbor.cable_terminal or (neighbor.cable_ports and neighbor.cable_ports[opposite[i]]))
    local connected = (same_rating(current, neighbor) and allows(neighbor, opposite[i]))
      or (terminal and (current.fixed_voltage or (voltage == 0 and 230 or voltage)) == terminal)
      or (neighbor and not current.fixed_voltage and not neighbor.cable
        and neighbor.voltage and (voltage == 0 or neighbor.voltage == voltage))
    if not (rise and i == 3) and (connected or (not block and (current.mask & flag) ~= 0)) then
      mask = mask | flag
    end
  end
  return mask
end

function cable.sync(nearby, blocks)
  local pending, wanted_rises = prepare(nearby, blocks)
  local rises = show_rises(wanted_rises)
  local visited = {}
  local budget = 2048
  local writes = 128
  for _, entry in ipairs(nearby) do
    local start = entry.pos
    if budget == 0 or writes == 0 then return end
    if blocks[start.block].cable and not visited[key(start)] then
      local nodes, voltage
      nodes, voltage, budget = discover(start, blocks, visited, budget)
      for _, pos in ipairs(nodes) do
        local current_id = tnx.world.get_block(pos)
        local current = blocks[current_id]
        if current and current.cable and not pending[key(pos)] then
          local next_id = current.corner and edge_id(voltage, current.corner)
            or cable_id(voltage, current.mount, shape_mask(pos, current, voltage, blocks, rises[key(pos)]))
          if next_id ~= current_id then
            cable.swap(pos, next_id, blocks)
            writes = writes - 1
            if writes == 0 then return end
          end
        end
      end
    end
  end
end

return cable

