-- The steam generator of the water reactor: hot pressurised water goes through tubes and boils the water of the turbines. The two never mix.
-- The more tubes inside, the more it takes. The engine runs it (a machine recipe); Lua counts the tubes and sets the speed.
local rules = require("rules")
local builder = require("builder")
local P = "nordic_nuclear:"
local ID, TUBES, WALL = P .. "steam_generator", P .. "tube_bundle", P .. "reactor_wall"
local HOT_PORT, RETURN_PORT, WATER_PORT, STEAM_PORT = P .. "hot_port", P .. "return_port", P .. "water_port", P .. "steam_port"
local HOT, COOLED, WATER, STEAM = P .. "hot_water", P .. "cooled_water", "tnx:water", "tnx:steam"
local PER_TUBE = 125e3  -- W
local BATCH = 4         -- m3 of steam per cycle: the biggest makes eight cycles in a second
local label, BAD = builder.label, builder.BAD

tnx.register_multiblock({ id = ID, controller = ID,
  frame = { walls = { WALL, P .. "reactor_glass", HOT_PORT, RETURN_PORT, WATER_PORT, STEAM_PORT, "#tnx:control_hatch" }, inside = { "base:air", TUBES },
    min = { x = 1, y = 2, z = 1 }, max = { x = 5, y = 5, z = 5 } },
  hatches = { { block = HOT_PORT, buffers = { HOT }, mode = "in" }, { block = RETURN_PORT, buffers = { COOLED }, mode = "out" },
    { block = WATER_PORT, buffers = { WATER }, mode = "in" }, { block = STEAM_PORT, buffers = { STEAM }, mode = "out" } } })
tnx.register_machine({ id = ID, block = ID, multiblock = ID, screen = false, fx = { working = { sound = P .. "boiling", range = 32 } },
  buffers = { [HOT] = { capacity = 1, port = "in" }, [COOLED] = { capacity = 1, port = "out" }, [WATER] = { capacity = 8, port = "in" },
    [STEAM] = { capacity = 32, port = "out" } } })
local HOT_PER_BATCH = BATCH * rules.STEAM_HEAT / rules.HOT_HEAT
tnx.register_machine_recipe({ id = P .. "boil", machine = ID, time = BATCH * rules.STEAM_HEAT / 1e6,  -- 1 MW at speed 1
  inputs = { [HOT] = HOT_PER_BATCH, [WATER] = BATCH * rules.WATER_PER_STEAM }, outputs = { [COOLED] = HOT_PER_BATCH, [STEAM] = BATCH } })

local tubes = {}  -- key -> number of tubes, counted when it forms and when a tube comes or goes
local function count(pos)
  local k = rules.key(pos.x, pos.y, pos.z)
  if tubes[k] then return tubes[k] end
  local shape = tnx.multiblock.info(pos)
  if not (shape and shape.formed) then return end
  local a, b = shape.min, shape.max
  local n = tnx.world.scan(a.x, a.y, a.z, b.x, b.y, b.z, { blocks = { TUBES } }).counts[TUBES] or 0
  tubes[k] = n
  tnx.machines.configure(pos, { enabled = n > 0, speed = math.max(.1, n * PER_TUBE / 1e6) })
  return n
end

local function forget(e) if e.multiblock == ID then tubes[rules.key(e.x, e.y, e.z)] = nil end end
tnx.on("multiblock_broken", forget)
tnx.on("multiblock_resized", forget)
tnx.on("multiblock_formed", forget)
tnx.on("block_changed", function(e) if (e.frame or 0) == 0 then tubes = {} end end, { blocks = { TUBES } })
tnx.on("world_started", function()
  tubes = {}
  tnx.timers.every(2, "steam_generators")
end)
tnx.on("timer", function(e)
  if e.name ~= "steam_generators" then return end
  for _, m in ipairs(tnx.machines.list(ID)) do
    if m.state ~= "unformed" and (m.frame or 0) == 0 then count({ x = m.x, y = m.y, z = m.z }) end
  end
end)

builder.add(ID, { core = "tubes", size = { { "x", 1, 5, 3 }, { "y", 2, 5, 3 }, { "z", 1, 5, 3 } },
  inside = function() return TUBES end,
  dress = function(put, beside, s, plan)
    beside(-1, 0, HOT_PORT)
    beside(-1, 2, RETURN_PORT)
    beside(1, 0, WATER_PORT)
    beside(0, 1, P .. "reactor_glass")
    local roof = builder.roof(plan)
    for i = 1, math.min(#roof, math.ceil(s.size.x * s.size.y * s.size.z * PER_TUBE / 1e6)) do put(roof[i].x, roof[i].y, roof[i].z, STEAM_PORT) end
  end,
  status = function(pos)
    local n = count(pos)
    if not n then return end
    local info = tnx.machines.info(pos)
    local b = info.buffers
    local state = info.state == "working" and "working" or n == 0 and "no_tubes" or info.state == "blocked" and "full" or b[WATER].amount < .1 and "no_water" or "no_heat"
    local w = { label("boil." .. state, nil, state == "working" and builder.GOOD or state ~= "no_heat" and BAD or nil),
      label("boil.size", { tubes = n, kw = ("%.0f"):format(n * PER_TUBE / 1000) }),
      label("hot", { n = ("%.2f"):format(b[HOT].amount), max = ("%.1f"):format(b[HOT].capacity) }),
      label("water", { n = ("%.1f"):format(b[WATER].amount), max = ("%.0f"):format(b[WATER].capacity) }),
      label("steam", { n = ("%.1f"):format(b[STEAM].amount), max = ("%.0f"):format(b[STEAM].capacity) }) }
    local has = {}
    for _, h in ipairs((tnx.multiblock.info(pos) or {}).hatches or {}) do has[h.block] = true end
    for _, port in ipairs({ "hot_port", "return_port", "water_port", "steam_port" }) do
      if not has[P .. port] then w[#w + 1] = label("no_" .. port, nil, BAD) end
    end
    return w
  end })

-- A bucket of water in the water port, to start the loop of the turbine.
return { fill = function(player, pos, amount)
  for _, m in ipairs(tnx.multiblock.list(ID)) do
    local at = { x = m.x, y = m.y, z = m.z }
    for _, h in ipairs((m.frame or 0) == 0 and (tnx.multiblock.info(at) or {}).hatches or {}) do
      if h.x == pos.x and h.y == pos.y and h.z == pos.z then
        if not amount then return "need_water" end
        local b = tnx.machines.info(at).buffers[WATER]
        if b.capacity - b.amount < amount then return "full" end
        local got = tnx.inventory.empty_held(player, WATER)
        if got then tnx.machines.insert(at, WATER, got.amount) end
        return "done"
      end
    end
  end
end }
