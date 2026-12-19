local prefix = "nordic_power:"
local orientations = { "", "_rw", "_rn", "_re" }
local axes = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
local tiers = {
  [22] = { height = 6, legacy_left = 0, legacy_right = 1, reach = 1 },
  [132] = { height = 10, legacy_left = -1, legacy_right = 1, reach = 2 },
  [420] = { height = 14, legacy_left = -1, legacy_right = 2, reach = 3 },
}

-- Boxes are laid out with the mast models, from the center of the foot.
-- Split them across cell bounds so the towers can have open space between their legs.
local function collision_cells(kv, top)
  local cells = {}
  local function box(x0, y0, z0, x1, y1, z1)
    for y = math.floor(y0), math.ceil(y1) - 1 do
      cells[y] = cells[y] or {}
      for x = math.floor(x0 + .5), math.ceil(x1 + .5) - 1 do
        local parts = cells[y][x] or {}
        parts[#parts + 1] = {
          math.max(0, x0 - x + .5), math.max(0, y0 - y), z0 + .5,
          math.min(1, x1 - x + .5), math.min(1, y1 - y), z1 + .5,
        }
        cells[y][x] = parts
      end
    end
  end
  local function post(x, y, h, w)
    box(x - w, y, -w, x + w, y + h, w)
  end
  if kv == 22 then
    for y = 0, top do post(0, y, y == top and .72 or 1, .172 - y * .009) end
    box(-1.5, top + .48, -.155, 1.5, top + .62, .155)
    for _, x in ipairs({ -1.24, 0, 1.24 }) do post(x, top + .62, .34, .108) end
  elseif kv == 132 then
    for _, x in ipairs({ -1.03, 1.03 }) do
      post(x, 0, .13, .28)
      for y = 0, top - 1 do post(x, y, 1, .21 - y * .007) end
      post(x, top, 1.8, .147)
    end
    for _, y in ipairs({ 2, 6 }) do
      box(-1.20, y + .455, .12, 1.20, y + .535, .20)
      for i = -1, 1 do
        local bottom = i == 0 and .29 or .055
        local upper = i == 0 and .72 or .945
        box(i - .46, y + bottom, -.19, i + .46, y + upper, -.106)
      end
    end
    box(-2.5, top + 1.53, -.18, 2.5, top + 1.71, .18)
    for _, x in ipairs({ -2.20, 0, 2.20 }) do post(x, top + 1.08, .49, .137) end
    post(0, top + .91, .19, .08)
  else
    for _, x in ipairs({ -2, 2 }) do
      post(x, 0, .20, .485)
      for y = 0, top - 1 do
        local half = .40 - .017 * y
        for _, z in ipairs({ -half, half }) do
          box(x - half - .04, y, z - .045, x + half + .04, y + 1, z + .045)
        end
        box(x - half - .041, y, -half, x - half + .041, y + 1, half)
        box(x + half - .041, y, -half, x + half + .041, y + 1, half)
      end
      post(x, top, 1.86, .22)
    end
    for y = top - 4, top - 1 do
      local x = top - y - 2
      box(x - .08, y, -.15, x + 1.08, y+1, -.05)
      box(-x - 1.08, y, -.15, -x + .08, y+1, -.05)
    end
    box(-3.5, top + 1.67, -.245, 3.5, top + 1.87, .245)
    for _, x in ipairs({ -3.16, 0, 3.16 }) do post(x, top + 1.08, .62, .137) end
    post(0, top + .91, .19, .08)
  end
  if kv ~= 22 then
    -- Core tests the entire voxel for wire obstructions. Leave the approach
    -- under the hanging insulators free where a diagonal span enters.
    cells[top] = { [0] = cells[top][0] }
  end
  return cells
end

local function cells_of(foot, pos)
  local cells = {}
  for _, part in ipairs(foot.parts) do
    cells[#cells + 1] = {
      x = pos.x + part.x, y = pos.y + part.y, z = pos.z + part.z, frame = pos.frame, block = part.id,
    }
  end
  return cells
end

local function clear_for(foot, pos, player, cells)
  local actor = "player:" .. player
  for _, cell in ipairs(cells) do
    local old = tnx.world.get_block(cell)
    if (old ~= "base:air" and old ~= cell.block) or not tnx.areas.can(actor, "build", cell).allowed then
      return false
    end
  end
  if foot.legacy then
    for step = foot.left, foot.right do
      if step ~= 0 then
        local clear = { x = pos.x + step * foot.axis[1], y = pos.y + foot.top, z = pos.z + step * foot.axis[2], frame = pos.frame }
        if tnx.world.get_block(clear) ~= "base:air" then return false end
      end
    end
  end
  return true
end

local function base_of(part, pos)
  return { x = pos.x - part.x, y = pos.y - part.y, z = pos.z - part.z, frame = pos.frame }
end

return function(block, register_head, register_head_part, line_specs)
  local feet, parts = {}, {}
  for _, spec in ipairs(line_specs) do
    local kv = spec.kv
    local tier = tiers[kv]
    local top = tier.height - 1
    local shape = collision_cells(kv, top)
    for _, wide in ipairs({ false, true }) do
      local revision = wide and "_wide" or ""
      local ids = {}
      for y = 0, top do
        local name = y == 0 and "mast_foot_" .. kv or (y == top and "mast_head_" .. kv or "mast_body_" .. kv .. "_" .. y)
        local id = prefix .. name .. revision
        ids[y] = { [0] = id }
        local hit
        if wide then hit = shape[y] and shape[y][0] or {} end
        if y == top then
          register_head(spec, id, wide, orientations, hit)
        else
          block(id, spec.color, name .. revision, { rotates = true, hidden = y > 0 or not wide, hit = hit })
        end
      end
      if wide then
        for y = 0, top + 1 do
          ids[y] = ids[y] or {}
          for x = -tier.reach, tier.reach do
            local hit = shape[y] and shape[y][x]
            if hit and (x ~= 0 or y > top) then
              local id = prefix .. ("mast_box_%d_%d_%d"):format(kv, y, x + tier.reach)
              block(id, spec.color, "mast_collision", {
                rotates = true, hidden = true, hit = hit, transparent = "blend", texture = "mast_collision",
                name_key = "block.nordic_power.mast_head_" .. kv,
              })
              if y >= top then register_head_part(spec, id, x, y - top) end
              ids[y][x] = id
            end
          end
        end
      end
      for i, suffix in ipairs(orientations) do
        local foot = { id = ids[0][0] .. suffix, parts = {}, axis = axes[i], top = top,
          legacy = not wide, left = tier.legacy_left, right = tier.legacy_right }
        feet[foot.id] = foot
        parts[foot.id] = { foot = foot, x = 0, y = 0, z = 0 }
        for y = 0, wide and top + 1 or top do
          for x = -tier.reach, tier.reach do
            local id = ids[y][x]
            if id and (x ~= 0 or y ~= 0) then
              local part = { id = id .. suffix, x = x * foot.axis[1], y = y, z = x * foot.axis[2], foot = foot }
              foot.parts[#foot.parts + 1] = part
              parts[part.id] = part
            end
          end
        end
      end
    end
  end

  local function place(foot, pos, player)
    local cells = cells_of(foot, pos)
    if not clear_for(foot, pos, player, cells) then
      tnx.build.preview(player, "nordic_mast", cells, { seconds = 30 })
      tnx.players.message(player, "nordic_power.mast.blocked")
      return
    end
    for _, cell in ipairs(cells) do
      if tnx.world.get_block(cell) == "base:air" then tnx.world.set_block(cell, cell.block) end
    end
  end

  local function take_down(part, pos)
    local foot = part.foot
    local base = base_of(part, pos)
    if part.id then
      if tnx.world.get_block(base) ~= foot.id then return end
      tnx.world.set_block(base, "base:air")
    end
    for _, cell in ipairs(cells_of(foot, base)) do
      if tnx.world.get_block(cell) == cell.block then tnx.world.set_block(cell, "base:air") end
    end
  end

  local function creative(e)
    return tnx.rules.get("mode", e.frame or 0) == "creative"
  end

  tnx.on("block_changed", function(e)
    local old_part = parts[e.old]
    if old_part and e.old ~= e.new and not e.variant then take_down(old_part, e) end
    local foot = feet[e.new]
    if foot and e.player > 0 and creative(e) then place(foot, e, e.player) end
  end)

  tnx.on("block_used", function(e)
    local part = parts[e.block]
    if not part then return end
    local foot = part.foot
    local base = base_of(part, e)
    if tnx.world.get_block(base) ~= foot.id then return end
    if creative(e) then
      place(foot, base, e.player)
    else
      tnx.build.preview(e.player, "nordic_mast", cells_of(foot, base), { seconds = 45 })
    end
  end)

  tnx.on("before_block_change", function(e)
    local foot = feet[e.new]
    if foot and e.player > 0 and creative(e) and not clear_for(foot, e, e.player, cells_of(foot, e)) then
      tnx.players.message(e.player, "nordic_power.mast.blocked")
      return false
    end
  end)
end