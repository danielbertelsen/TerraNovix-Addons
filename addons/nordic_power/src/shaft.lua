local cable = require("cable")
local shaft_id = "nordic_power:test_shaft"
local visible_range = 16
local effect_limit = 20
local track_tag = "#nordic_power:tracks"
local directions = {
  { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 },
}
local active = {}

local function key(pos)
  return string.format("%d:%d:%d:%d", pos.frame or 0, pos.x, pos.y, pos.z)
end


local function neighbor_of(pos, dir)
  return { x = pos.x + dir[1], y = pos.y + dir[2], z = pos.z + dir[3], frame = pos.frame }
end

local function shaft_mask(entry, blocks)
  local old_mask = blocks[entry.pos.block].mask
  local mask = 0
  for i, dir in ipairs(directions) do
    local id = tnx.world.get_block(neighbor_of(entry.pos, dir))
    local config = blocks[id]
    local flag = 1 << (i - 1)
    if (config and (config.shaft or config.rpm)) or (not id and (old_mask & flag) ~= 0) then
      mask = mask | flag
    end
  end
  return mask
end

local horizontal = { 1, 2, 5, 6 }

local function track_variant(entry, blocks)
  local current = blocks[entry.pos.block]
  local mask = shaft_mask(entry, blocks)
  local id = mask == 0 and shaft_id or shaft_id .. "_" .. mask
  if mask == 4 or mask == 8 or mask == 12 then
    for _, i in ipairs(horizontal) do
      local neighbor = tnx.world.get_block(neighbor_of(entry.pos, directions[i]))
      if (neighbor and tnx.world.has_tag(neighbor, "#nordic_power:shaft_wall_supports"))
          or (not neighbor and current.wall == i) then
        return id .. "_wall_" .. i, mask
      end
    end
  end
  return id, mask
end

local function rotor_models(mask, rpm)
  local x, y, z = mask & 3, (mask >> 2) & 3, (mask >> 4) & 3
  local turning = (x ~= 0 and (y ~= 0 or z ~= 0)) or (y ~= 0 and z ~= 0)
  local count = 0
  for i = 0, 5 do count = count + ((mask >> i) & 1) end
  local suffix = turning and count == 2 and "_gear" or ""
  local models = {}
  for i, axis in ipairs({ "x", "y", "z" }) do
    local sides = (mask >> ((i - 1) * 2)) & 3
    if sides ~= 0 then
      models[#models + 1] = {
        id = string.format("nordic_power:shaft_rotor_%s_%d%s", axis, sides, suffix),
        texture = "nordic_power:workshop_metals",
        pivot = { x = .5, y = .43, z = .5 },
        spin = { axis = axis, rpm = rpm },
      }
    end
  end
  return models
end

local function nearby_tracks()
  local by_key = {}
  for _, player in ipairs(tnx.players.list()) do
    local x, y, z = math.floor(player.x), math.floor(player.y), math.floor(player.z)
    local frame = player.frame or 0
    local scan = tnx.world.scan(
      { x = x - visible_range, y = math.max(0, y - visible_range), z = z - visible_range, frame = frame },
      { x = x + visible_range, y = y + visible_range, z = z + visible_range, frame = frame },
      { blocks = { track_tag }, max = 4096 }
    )
    for _, pos in ipairs(scan.positions) do
      local dx, dy, dz = pos.x + .5 - player.x, pos.y + .43 - player.y, pos.z + .5 - player.z
      local distance = dx * dx + dy * dy + dz * dz
      if distance <= visible_range * visible_range then
        local id = key(pos)
        local previous = by_key[id]
        if not previous or distance < previous.distance then
          by_key[id] = { id = id, pos = pos, distance = distance }
        end
      end
    end
  end
  local result = {}
  for _, entry in pairs(by_key) do result[#result + 1] = entry end
  table.sort(result, function(a, b)
    if a.distance == b.distance then return a.id < b.id end
    return a.distance < b.distance
  end)
  return result
end

local function component_speed(start, known_speeds, blocks, budget)
  local component = { start }
  local visited = { [key(start)] = true }
  local rpm = 0
  local index = 1
  while component[index] and budget > 0 do
    local pos = component[index]
    index = index + 1
    budget = budget - 1
    for _, dir in ipairs(directions) do
      local neighbor = neighbor_of(pos, dir)
      local id = key(neighbor)
      if not visited[id] then
        visited[id] = true
        local block = tnx.world.get_block(neighbor)
        local config = blocks[block]
        if config and config.shaft then
          component[#component + 1] = neighbor
        else
          if config and config.family == "mechanical_generator" and config.enabled then
            rpm = rpm == 0 and config.rpm or math.min(rpm, config.rpm)
          end
        end
      end
    end
  end
  -- A partial search cannot establish the speed of the whole component.
  if component[index] then rpm = 0 end
  for _, pos in ipairs(component) do known_speeds[key(pos)] = rpm end
  return rpm, budget
end

local function refresh(blocks)
  local nearby = nearby_tracks()
  cable.sync(nearby, blocks)
  local desired = {}
  local speeds = {}
  local budget = 768
  local animated = {}
  local changed = 0
  for _, entry in ipairs(nearby) do
    if blocks[entry.pos.block].shaft then
      local id, mask = track_variant(entry, blocks)
      entry.mask = mask
      if changed < 128 and id ~= entry.pos.block then
        cable.swap(entry.pos, id, blocks)
        changed = changed + 1
      end
      if mask ~= 0 and #animated < effect_limit then
        local rpm = speeds[entry.id]
        if rpm == nil then rpm, budget = component_speed(entry.pos, speeds, blocks, budget) end
        desired[entry.id] = rpm
        animated[#animated + 1] = entry
      end
    end
  end

  local used = {}
  for id, effect in pairs(active) do
    if desired[id] == nil then
      tnx.fx.remove("shaft_" .. effect.slot)
      active[id] = nil
    else
      used[effect.slot] = true
    end
  end
  local next_slot = 1
  for _, entry in ipairs(animated) do
    local rpm = desired[entry.id]
    local old = active[entry.id]
    if not old or old.rpm ~= rpm or old.mask ~= entry.mask then
      while used[next_slot] do next_slot = next_slot + 1 end
      local slot = old and old.slot or next_slot
      local applied = tnx.fx.set("shaft_" .. slot, entry.pos, {
        range = visible_range,
        model = rotor_models(entry.mask, rpm),
      })
      if applied then
        active[entry.id] = { slot = slot, rpm = rpm, mask = entry.mask }
        used[slot] = true
      end
    end
  end
end

return function(blocks)
  tnx.on("world_started", function()
    active = {}
    tnx.timers.every(.5, "shaft_animation")
  end)
  tnx.on("timer", function(e)
    if e.name == "shaft_animation" then refresh(blocks) end
  end)
end

