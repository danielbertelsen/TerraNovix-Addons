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

local function cable_id(mount, mask)
  if mount == "f" and mask == 0 then return prefix end
  return string.format("%s_%s_%d", prefix, mount, mask)
end

local mount_order = { "e", "w", "s", "n" }
local mounts = { e = 1, w = 2, s = 5, n = 6 }
local faces = { "east", "west", "up", "down", "south", "north" }
local opposite = { 2, 1, 4, 3, 6, 5 }
local rise_limit = 12
local active_rises = {}

local function edge_id(mount)
  return string.format("%s_edge_%s", prefix, mount)
end

local function both_cables(a, b)
  return a and b and a.cable and b.cable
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

local function prepare(nearby, blocks, wanted_rises, unsettled)
  local pending = {}
  local writes, rises = 0, 0
  for _ in pairs(wanted_rises) do rises = rises + 1 end
  local players
  local function replace(pos, id)
    local k = key(pos)
    if writes < 64 and not pending[k] and cable.swap(pos, id, blocks) then
      pending[k] = true
      writes = writes + 1
    else
      unsettled[k] = true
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
        if not (both_cables(current, wall) and wall.mount == current.corner and both_cables(current, top) and top.mount == "f" and solid(support_id)) then
          replace(pos, "base:air")
        end
      else
        unsettled[key(pos)] = true
      end
    elseif current.cable and current.mount ~= "f" then
      local above = adjacent(pos, directions[3])
      local _, top, support = corner_neighbors(above, current.mount)
      local support_id = tnx.world.get_block(support)
      local top_cable = blocks[tnx.world.get_block(top)]
      if not support_id then unsettled[key(pos)] = true end
      if support_id and not solid(support_id) then
        replace(pos, cable_id("f", 0))
      elseif solid(support_id) and both_cables(current, top_cable) and top_cable.mount == "f"
          and tnx.world.get_block(above) == "base:air" then
        players = players or tnx.players.list()
        if can_build(above, players) then replace(above, edge_id(current.mount)) else unsettled[key(pos)] = true end
      end
    elseif current.cable then
      local below_id = tnx.world.get_block(adjacent(pos, directions[4]))
      local below = blocks[below_id]
      local above = blocks[tnx.world.get_block(adjacent(pos, directions[3]))]
      if not below_id then unsettled[key(pos)] = true end
      if below_id and not solid(below_id) and (both_cables(current, below) or both_cables(current, above)) then
        for _, mount in ipairs(mount_order) do
          if solid(tnx.world.get_block(adjacent(pos, directions[mounts[mount]]))) then
            replace(pos, cable_id(mount, 0))
            break
          end
        end
      end
      if not pending[key(pos)] and both_cables(current, above) and above.mount and above.mount ~= "f" and rises < rise_limit
          and solid(tnx.world.get_block(adjacent(pos, directions[mounts[above.mount]]))) then
        -- A copy: pos.rise points back here, and fx.set cannot take a table that refers to itself.
        wanted_rises[key(pos)] = { pos = { x = pos.x, y = pos.y, z = pos.z, frame = pos.frame }, mount = above.mount }
        pos.rise = wanted_rises[key(pos)]
        rises = rises + 1
      end
    end
  end
  return pending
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
    if old and old.mount == rise.mount then
      shown[id] = true
    else
      while used[slot] do slot = slot + 1 end
      local index = old and old.slot or slot
      local applied = tnx.fx.set("cable_rise_" .. index, rise.pos, {
        range = 16, model = { id = "nordic_power:cable_rise_" .. rise.mount,
          texture = "nordic_power:workshop_metals" },
      })
      if applied then
        active_rises[id] = { slot = index, mount = rise.mount }
        used[index], shown[id] = true, true
      end
    end
  end
  return shown
end

function cable.register(register, node_type)
  for _, mount in ipairs({ "f", "e", "w", "s", "n" }) do
    for mask = 0, (1 << #planes[mount]) - 1 do
      register(cable_id(mount, mask), "test_cable", "#a96846", mount == "f" and mask == 0,
        { cable = true, mount = mount, mask = mask, model = string.format("cable_%s_%d", mount, mask) }, node_type)
    end
  end
  for _, mount in ipairs(mount_order) do
    register(edge_id(mount), "test_cable", "#a96846", false,
      { cable = true, corner = mount, model = "cable_edge_" .. mount, ports = { down = "both", [faces[mounts[mount]]] = "both" } },
      node_type)
  end
end

function cable.mount_for_placement(event)
  if event.new ~= prefix then return end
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
      if mount then return { change = { new = cable_id(mount, 0) } } end
      return
    end
  end
end

local function shape_mask(pos, current, blocks, rise)
  local mask, incomplete = 0, false
  for bit, i in ipairs(planes[current.mount]) do
    local block = tnx.world.get_block(adjacent(pos, directions[i]))
    local neighbor = blocks[block]
    local flag = 1 << (bit - 1)
    local connected = neighbor and ((neighbor.cable and allows(neighbor, opposite[i]))
      or neighbor.cable_terminal or neighbor.electric or (neighbor.cable_ports and neighbor.cable_ports[opposite[i]]))
    if not block then incomplete = true end
    if not (rise and i == 3) and (connected or (not block and (current.mask & flag) ~= 0)) then
      mask = mask | flag
    end
  end
  return mask, incomplete
end

-- A cable that has settled is left alone until a block within two steps changes (shaft.lua clears `checked`, punkt 454).
function cable.sync(nearby, blocks)
  local todo, wanted_rises, unsettled = {}, {}, {}
  for _, entry in ipairs(nearby) do
    local pos = entry.pos
    local current = blocks[pos.block]
    if current and current.cable then
      if pos.checked then
        if pos.rise then wanted_rises[key(pos)] = pos.rise end
      else
        pos.rise = nil
        todo[#todo + 1] = entry
      end
    end
  end
  local pending = prepare(todo, blocks, wanted_rises, unsettled)
  local rises = show_rises(wanted_rises)
  local writes = 128
  for _, entry in ipairs(todo) do
    local pos = entry.pos
    local k = key(pos)
    local current = blocks[pos.block]
    if not pending[k] then
      local current_id = tnx.world.get_block(pos)
      local next_id, incomplete = nil, false
      if current.corner then
        next_id = edge_id(current.corner)
      else
        local mask
        mask, incomplete = shape_mask(pos, current, blocks, rises[k])
        next_id = cable_id(current.mount, mask)
      end
      if current_id and next_id ~= current_id then
        if writes > 0 then
          cable.swap(pos, next_id, blocks)
          writes = writes - 1
        end
      elseif current_id and not incomplete and not unsettled[k] then
        pos.checked = true
      end
    end
  end
end

return cable
