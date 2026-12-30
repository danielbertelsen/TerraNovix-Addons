-- Where and how the director puts something out: a free spot on the ground, not in a safe zone or near a torch, one at a time.
local S = {}

local AIR = { ["base:air"] = true, [""] = true }
S.AIR = AIR

-- A free place on the ground at (x, z), looked for round height y (`up` above it, default 16), or nil (not loaded, water,
-- leaves, a roof).
function S.ground(x, z, y, up)
  x, z, y = math.floor(x), math.floor(z), math.floor(y)
  for at = y + (up or 16), y - 16, -1 do
    local b = tnx.world.get_block(x, at, z)
    if b and not AIR[b] then
      if b:find("water") or b:find("lava") or b:find("leaves") then return nil end
      local free = true
      for n = 1, 3 do free = free and AIR[tnx.world.get_block(x, at + n, z) or "?"] or false end
      if free then return { x = x + 0.5, y = at + 1, z = z + 0.5 } end
      if not up then return nil end -- under open sky the first ground is the only one
    end
  end
end

function S.around(p, near, far)
  for _ = 1, 6 do
    local a, d = math.random() * 2 * math.pi, near + math.random() * (far - near)
    local at = S.ground(p.x + math.cos(a) * d, p.z + math.sin(a) * d, p.y)
    if at then return at end
  end
end

-- A place in still water near the player for something that lies with its eyes above the surface, `under` blocks of it below: the water
-- must be three deep.
function S.in_water(p, near, far, under)
  for _ = 1, 10 do
    local a, d = math.random() * 2 * math.pi, near + math.random() * (far - near)
    local x, z = math.floor(p.x + math.cos(a) * d), math.floor(p.z + math.sin(a) * d)
    for y = math.floor(p.y) + 8, math.floor(p.y) - 16, -1 do
      local b = tnx.world.get_block(x, y, z)
      if not b then break end
      if not AIR[b] then
        local deep = true
        for n = 0, 2 do deep = deep and (tnx.world.get_block(x, y - n, z) or ""):find("^base:water") ~= nil end
        if deep then return { x = x + 0.5, y = y + 0.9 - under, z = z + 0.5 } end
        break
      end
    end
  end
end

-- An area that guards `hostile_spawn` is a safe zone (see core docs/Omrader.md).
function S.safe(at)
  for _, a in ipairs(tnx.areas.at(at)) do
    for _, r in ipairs(a.protect or {}) do
      if r == "hostile_spawn" then return true end
    end
  end
  return false
end

-- Light keeps enemies away (punkt 828): a torch within TORCH blocks (UP above or below), or any other lamp or fire that
-- lights the spot itself. Daylight does not count. The scan is made only for an enemy that is about to stand there.
local TORCH, UP, LIT = 30, 8, 7
local torch -- the last torch found: most spots asked about next are by the same one, and one block is cheaper than a scan
function S.lit(at)
  local x, y, z = math.floor(at.x), math.floor(at.y), math.floor(at.z)
  if torch and math.abs(torch.x - x) <= TORCH and math.abs(torch.y - y) <= UP and math.abs(torch.z - z) <= TORCH
    and tnx.world.get_block(torch.x, torch.y, torch.z) == "base:torch" then return true end
  local r = tnx.world.scan(x - TORCH, y - UP, z - TORCH, x + TORCH, y + UP, z + TORCH, { blocks = { "base:torch" }, max = 1 })
  torch = r and r.positions[1]
  if torch then return true end
  local l = tnx.world.light(x, y, z) -- costs the most, so last
  return l ~= nil and l.block > LIT
end

-- Put out one by one (STEP seconds apart), so the game does not have to make them all in the same frame.
local STEP = 0.25
local queue, wait = {}, 0
function S.spawn(id, at, data, anywhere) -- anywhere: the cheat command ignores safe zones and light
  -- the ones who live in a camp have their own fires: light does not keep them out of their own place
  if not at or (not anywhere and (S.safe(at) or (not (data and data.nordic_enemies_camp) and S.lit(at)))) then return false end
  queue[#queue + 1] = { id = id, at = at, data = data }
  return true
end

-- How many wait in the queue with data[key] == value.
function S.queued(key, value)
  local n = 0
  for _, q in ipairs(queue) do
    if q.data and q.data[key] == value then n = n + 1 end
  end
  return n
end

tnx.on("tick", function(e)
  wait = wait - e.dt
  local q = wait <= 0 and table.remove(queue, 1)
  if q then
    wait = STEP
    tnx.mobs.spawn(q.id, q.at.x, q.at.y, q.at.z, { data = q.data })
  end
end)

-- The game puts out the wild ones (habitat) itself, and no habitat field says "not near a torch": take them away again.
tnx.on("mob_spawned", function(e)
  if e.mod or (e.data and e.data.nordic_enemies_camp) or not e.id:find("^nordic_enemies:") then return end
  if S.lit(e) then tnx.mobs.remove(e.uid) end
end)

return S
