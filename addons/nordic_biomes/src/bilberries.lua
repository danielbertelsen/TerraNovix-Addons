local ripe = "nordic_biomes:bilberry"
local picked = ripe .. "_picked"
local regrow_seconds = 90
local save_prefix = "bilberry_pending_"
local rows_per_page = 500

local pending, elapsed, next_check = {}, 0, 1

local function position_key(x, y, z)
  return x .. "," .. y .. "," .. z
end

local function track(x, y, z)
  local key = position_key(x, y, z)
  if pending[key] == nil then
    pending[key] = {x, y, z, elapsed + regrow_seconds}
  end
end

local function saved_pages()
  local keys = {}
  for _, key in ipairs(tnx.data.keys()) do
    if key:sub(1, #save_prefix) == save_prefix then
      keys[#keys + 1] = key
    end
  end
  return keys
end

tnx.on("world_started", function()
  pending, elapsed, next_check = {}, 0, 1
  for _, key in ipairs(saved_pages()) do
    for _, row in ipairs(tnx.data.get(key) or {}) do
      pending[position_key(row[1], row[2], row[3])] = row
    end
  end
end)

tnx.on("world_stopping", function()
  local pages = saved_pages()
  local rows = {}
  local page_index = 0
  local function save_page()
    page_index = page_index + 1
    local key = string.format("%s%03d", save_prefix, page_index)
    local result = tnx.data.set(key, rows)
    if not result.ok then
      tnx.log("warn", "Could not save bilberry regrowth: " .. result.reason)
    end
    rows = {}
    return result.ok
  end

  for _, bush in pairs(pending) do
    rows[#rows + 1] = {bush[1], bush[2], bush[3], math.max(0, bush[4] - elapsed)}
    if #rows == rows_per_page and not save_page() then return end
  end
  if #rows > 0 and not save_page() then return end
  for index = page_index + 1, #pages do
    tnx.data.remove(pages[index])
  end
end)

tnx.on("block_changed", function(e)
  if e.new == picked then
    track(e.x, e.y, e.z)
  elseif e.old == picked then
    pending[position_key(e.x, e.y, e.z)] = nil
  end
end)

tnx.on("item_used", function(e)
  if e.has_target and tnx.world.get_block(e.x, e.y, e.z) == picked then
    track(e.x, e.y, e.z)
  end
end)

tnx.on("tick", function(e)
  elapsed = elapsed + e.dt
  if elapsed < next_check then return end
  next_check = elapsed + 1

  for key, bush in pairs(pending) do
    if elapsed >= bush[4] then
      local x, y, z = bush[1], bush[2], bush[3]
      local current = tnx.world.get_block(x, y, z)
      -- Unloaded chunks keep their entry until the block can be checked.
      if current ~= nil then
        if current == picked then
          -- Keep the entry until block_changed confirms the replacement.
          tnx.world.set_block(x, y, z, ripe)
        else
          pending[key] = nil
        end
      end
    end
  end
end)
