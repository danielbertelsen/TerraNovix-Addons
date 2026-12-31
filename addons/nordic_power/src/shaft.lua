local cable = require("cable")
local shaft_id = "nordic_power:test_shaft"
local visible_range = 16
local effect_limit = 20
local track_tag = "#nordic_power:tracks"
local directions = {
  { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 },
}
local active = {}
-- grid.info builds the whole network report, so the speed is read for a few shafts per refresh and kept on the entry (punkt 449).
local rpm_polls_per_refresh = 4
local rpm_max_age = 6  -- refreshes (0.5 s each)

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
    if (config and (config.shaft or config.mechanical or (config.shaft_ports and config.shaft_ports[((i - 1) ~ 1) + 1]))) or (not id and (old_mask & flag) ~= 0) then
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
  rpm = math.max(-600, math.min(600, rpm))  -- the fx limit; an overdriven shaft just looks as fast as it can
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

-- Where the track blocks (shafts and cables) are is remembered per 16 x 16 x 16 cell. A cell is scanned once when a player comes
-- near, kept up to date from block_changed, and scanned again now and then (a chunk that loaded late, a subgrid that moved). Before
-- this, the whole 33 x 33 x 33 box around every player was scanned twice a second (punkt 409).
local cell_size = 16
local rescan_after = 40   -- refreshes (0.5 s each): every cell is checked again after 20 s
local forget_after = 240  -- a cell nobody was near for 2 minutes is dropped
local new_cells_per_refresh = 9
local stale_cells_per_refresh = 2
local cells = {}
local now = 0
local tracked = {}

local function is_track(id)
  local known = tracked[id]
  if known == nil then
    known = id ~= "base:air" and tnx.world.has_tag(id, track_tag) or false
    tracked[id] = known
  end
  return known
end

local function cell_key(frame, cx, cy, cz)
  return string.format("%d:%d:%d:%d", frame, cx, cy, cz)
end

local function scan_cell(cell)
  local x, y, z = cell.cx * cell_size, cell.cy * cell_size, cell.cz * cell_size
  local scan = tnx.world.scan(
    { x = x, y = y, z = z, frame = cell.frame },
    { x = x + cell_size - 1, y = y + cell_size - 1, z = z + cell_size - 1, frame = cell.frame },
    { blocks = { track_tag }, max = cell_size * cell_size * cell_size }
  )
  local tracks = {}
  local old = cell.tracks or {}
  for _, pos in ipairs(scan.positions) do
    -- Keep what is already known (settled cables, shaft speed) when the block is the same.
    local k = key(pos)
    local before = old[k]
    tracks[k] = before and before.block == pos.block and before or pos
    tracks[k].checked = nil -- the blocks around it may have changed without a word (an explosion)
  end
  cell.tracks = tracks
  -- Chunks that are not loaded yet: look again soon, not after 20 s.
  cell.scanned = scan.unloaded > 0 and now - rescan_after + 4 or now
end

-- Is there any track in the cells that the 5 x 5 x 5 box around the position touches?
local function tracks_near(frame, x, y, z)
  for cx = math.floor((x - 2) / cell_size), math.floor((x + 2) / cell_size) do
    for cy = math.floor((y - 2) / cell_size), math.floor((y + 2) / cell_size) do
      for cz = math.floor((z - 2) / cell_size), math.floor((z + 2) / cell_size) do
        local cell = cells[cell_key(frame, cx, cy, cz)]
        if cell and next(cell.tracks) then return true end
      end
    end
  end
  return false
end

local function note_block_change(e)
  local frame = e.frame or 0
  local cell = cells[cell_key(frame, math.floor(e.x / cell_size), math.floor(e.y / cell_size), math.floor(e.z / cell_size))]
  if not cell then return end
  local pos = { x = e.x, y = e.y, z = e.z, frame = frame, block = e.new }
  cell.tracks[key(pos)] = is_track(e.new) and pos or nil
  if not tracks_near(frame, e.x, e.y, e.z) then return end -- an explosion comes here for every block it removes
  -- The shafts next to it have to look at their connections again.
  -- Cables look two blocks away (corners, rises), so everything within two steps is looked at again.
  for dx = -2, 2 do
    for dy = -2, 2 do
      for dz = -2, 2 do
        local near = { x = pos.x + dx, y = pos.y + dy, z = pos.z + dz, frame = frame }
        local other = cells[cell_key(frame, math.floor(near.x / cell_size), math.floor(near.y / cell_size), math.floor(near.z / cell_size))]
        local entry = other and other.tracks[key(near)]
        if entry then entry.checked = nil end
      end
    end
  end
end

local function nearby_tracks()
  now = now + 1
  local wanted = {}
  local fresh, stale = new_cells_per_refresh, stale_cells_per_refresh
  local players = tnx.players.list()
  for _, player in ipairs(players) do
    local frame = player.frame or 0
    local x0 = math.floor((player.x - visible_range) / cell_size)
    local x1 = math.floor((player.x + visible_range) / cell_size)
    local y0 = math.max(0, math.floor((player.y - visible_range) / cell_size))
    local y1 = math.floor((player.y + visible_range) / cell_size)
    local z0 = math.floor((player.z - visible_range) / cell_size)
    local z1 = math.floor((player.z + visible_range) / cell_size)
    for cx = x0, x1 do
      for cy = y0, y1 do
        for cz = z0, z1 do
          local k = cell_key(frame, cx, cy, cz)
          if not wanted[k] then
            local cell = cells[k]
            if not cell then
              if fresh > 0 then
                fresh = fresh - 1
                cell = { frame = frame, cx = cx, cy = cy, cz = cz, tracks = {}, scanned = now }
                cells[k] = cell
                scan_cell(cell)
              end
            elseif now - cell.scanned >= rescan_after and stale > 0 then
              stale = stale - 1
              scan_cell(cell)
            end
            if cell then
              cell.used = now
              wanted[k] = cell
            end
          end
        end
      end
    end
  end
  for k, cell in pairs(cells) do
    if now - (cell.used or 0) > forget_after then cells[k] = nil end
  end

  local by_key = {}
  local limit = visible_range * visible_range
  for _, player in ipairs(players) do
    local frame = player.frame or 0
    for _, cell in pairs(wanted) do
      if cell.frame == frame then
        for id, pos in pairs(cell.tracks) do
          local dx, dy, dz = pos.x + .5 - player.x, pos.y + .43 - player.y, pos.z + .5 - player.z
          local distance = dx * dx + dy * dy + dz * dz
          if distance <= limit then
            local previous = by_key[id]
            if not previous or distance < previous.distance then
              by_key[id] = { id = id, pos = pos, distance = distance }
            end
          end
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

local function refresh(blocks)
  local nearby = nearby_tracks()
  cable.sync(nearby, blocks)
  local desired = {}
  local animated = {}
  local changed = 0
  local polls = rpm_polls_per_refresh
  for _, entry in ipairs(nearby) do
    if blocks[entry.pos.block].shaft then
      -- Only a shaft whose neighbours changed (or that was just found) works out its variant again.
      local pos = entry.pos
      if not pos.checked then
        local id, mask = track_variant(entry, blocks)
        pos.mask = mask
        if id == pos.block then
          pos.checked = true
        elseif changed < 128 then
          cable.swap(pos, id, blocks)
          changed = changed + 1
        end
      end
      entry.mask = pos.mask or 0
      local mask = entry.mask
      if mask ~= 0 and #animated < effect_limit then
        -- The grid knows the speed of the whole shaft network (punkt 434).
        if polls > 0 and (not pos.rpm_at or now - pos.rpm_at >= rpm_max_age) then
          polls = polls - 1
          local info = tnx.grid.info(pos)
          pos.rpm = info and info.rpm or 0
          pos.rpm_at = now
        end
        desired[entry.id] = pos.rpm or 0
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
    cells = {}
    tnx.timers.every(.5, "shaft_animation")
  end)
  -- Our own blocks, and whatever a player does next to a shaft or cable (a wall that held it). The rest, like an explosion that takes the
  -- wall, is seen when the cell is scanned again: hearing about every block of a crater took a second and more.
  tnx.on("block_changed", note_block_change, { blocks = { "nordic_power:*" } })
  tnx.on("block_changed", note_block_change, { player = true })
  -- Blocks that move with a subgrid or a region give no block_changed: forget what we knew.
  tnx.on("region_moved", function() cells = {} end)
  tnx.on("timer", function(e)
    if e.name == "shaft_animation" then refresh(blocks) end
  end)
end

