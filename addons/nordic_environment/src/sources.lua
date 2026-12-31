-- What lets out how much. Fires that always give the same have the block field `pollution`, which the core lets out by itself. The big machines of
-- the other addons burn by their size, load and fuel, so they are looked at every ten seconds, together with the chimney that stands by them.
-- A machine that is not in the table is clean. An addon can also give its own fires the field (Nordic Survival does).
local air = require("air")
local P = "nordic_environment:"
local CHIMNEY, FILTER, SOOT_ITEM = P .. "chimney", P .. "chimney_filter", P .. "soot_pile"
local EVERY = 10
local CLEANS = .8          -- the share a filter takes
local PER_PILE = 100       -- units of soot in one pile
local TALLEST = 64

local function fire(id, soot) tnx.modify_block(id, { pollution = { [air.SOOT] = soot } }) end
fire("base:furnace", 2)

-- Units a minute: soot, sour gas. nil: nothing now. m is from machines.list, info from machines.info.
local PER_KW = { coal = { .1, .02 }, logs = { .05, 0 }, fuel = { .04, .03 } }
local SOUR_METALS = { "copper", "zinc", "lead" }
local function working(soot, sour)
  return function(m) if m.state == "working" then return soot, sour end end
end
local function boiler(m, info)
  local f = m.state == "working" and PER_KW[(m.recipe or ""):match("_(%a+)$")]
  if f then return f[1] * info.speed * 25, f[2] * info.speed * 25 end  -- 25 kW per block of room
end
local function smelter(m, info)
  if m.state ~= "working" then return end
  local sour = 2
  for _, metal in ipairs(SOUR_METALS) do
    if (m.recipe or ""):find(metal, 1, true) and not m.recipe:find("ingot", 1, true) then sour = 10 end
  end
  return 8 * info.speed, sour * info.speed
end
-- The engines are not run by recipes: what the shaft gives says how hard they burn.
local function engine(fuel, shaft, watts, soot, sour)
  return function(_, info, shape)
    local tank = info.buffers[fuel]
    if info.manual == "off" or not tank or tank.amount <= 0 then return end
    for _, b in ipairs(shape and shape.blocks or {}) do
      if tnx.world.get_block(b) == shaft then
        local load = math.max(.05, math.min(1, math.abs((tnx.grid.info(b) or {}).flow or 0) / watts))
        return soot * load, sour * load
      end
    end
  end
end
local MACHINES = {
  nordic_power = { ["nordic_power:boiler"] = boiler },
  nordic_smithing = { ["nordic_smithing:smelter"] = smelter },
  nordic_oil = {
    ["nordic_oil:petrol_engine"] = engine("nordic_oil:petrol", "nordic_oil:petrol_engine_shaft", 25000, 2, 2),
    ["nordic_oil:diesel_engine"] = engine("nordic_oil:diesel", "nordic_oil:diesel_engine_shaft", 250000, 15, 12),
    ["nordic_oil:refinery"] = working(15, 15),
    ["nordic_oil:chemical_plant"] = working(2, 8),
  },
}

tnx.register_machine({ id = FILTER, block = FILTER, buffers = { [SOOT_ITEM] = { capacity = 64, port = "out" } } })

-- The chimney of a machine: a column of chimney blocks that touches it or stands on it. Answers its height, its filter and its top.
local function chimney(m, shape)
  local lo, hi = { x = m.x, y = m.y, z = m.z }, { x = m.x, y = m.y, z = m.z }
  for _, b in ipairs(shape and shape.blocks or {}) do
    for k in pairs(lo) do lo[k], hi[k] = math.min(lo[k], b[k]), math.max(hi[k], b[k]) end
  end
  for k in pairs(lo) do
    if shape and shape.min then lo[k], hi[k] = math.min(lo[k], shape.min[k] - 1), math.max(hi[k], shape.max[k] + 1) end  -- a frame tells its inside
    lo[k], hi[k] = lo[k] - 1, hi[k] + 1
  end
  lo.frame, hi.frame = m.frame, m.frame
  local found = tnx.world.scan(lo, hi, { blocks = { CHIMNEY, FILTER }, positions = true }).positions
  local foot
  for _, p in ipairs(found or {}) do if not foot or p.y < foot.y then foot = p end end
  if not foot then return 0 end
  local top, filter = 0, nil
  while top < TALLEST do
    local at = { x = foot.x, y = foot.y + top, z = foot.z, frame = m.frame }
    local id = tnx.world.get_block(at)
    if id == FILTER then filter = filter or at elseif id ~= CHIMNEY then break end
    top = top + 1
  end
  return top, filter, { x = foot.x + .5, y = foot.y + top + .2, z = foot.z + .5, frame = m.frame }
end

local rest = {}  -- soot in a filter that is not a whole pile yet
local function clean(filter, soot)
  local info = tnx.machines.info(filter)
  if not info then return 0 end
  local b = info.buffers[SOOT_ITEM]
  if b.amount >= b.capacity then return 0 end  -- full: it lets everything through
  local key = filter.x .. "," .. filter.y .. "," .. filter.z .. "," .. (filter.frame or 0)
  local n = (rest[key] or 0) + soot * CLEANS / PER_PILE
  if n >= 1 then tnx.machines.insert(filter, SOOT_ITEM, math.floor(n)) end
  rest[key] = n % 1
  return CLEANS
end

local function let_out(m, rate)
  local info = tnx.machines.info(m)
  local shape = tnx.multiblock.info(m)
  if not info then return end
  local soot, sour = rate(m, info, shape)
  if not soot then return end
  soot, sour = soot * EVERY / 60, sour * EVERY / 60
  local height, filter, top = chimney(m, shape)
  local left = filter and 1 - clean(filter, soot) or 1
  tnx.pollution.emit(air.SOOT, m, soot * left, height)
  tnx.pollution.emit(air.SOUR, m, sour * left, height)
  if top and soot * left > .3 then
    tnx.fx.play(top, { effect = "smoke", amount = math.min(24, 4 + math.floor(soot * left)), lifetime = 5, color = left < 1 and "#b8b4ae" or "#3c3834", speed = 1.2, spread = 12, size = .8 })
  end
end

tnx.on("world_started", function()
  rest = {}
  tnx.timers.every(EVERY, "sources")
end)
tnx.on("timer", function(e)
  if e.name ~= "sources" or not air.on() then return end
  for mod, machines in pairs(MACHINES) do
    if tnx.mods.is_loaded(mod) then
      for id, rate in pairs(machines) do
        for _, m in ipairs(tnx.machines.list(id)) do let_out(m, rate) end
      end
    end
  end
end)
tnx.on("before_machine_remove", function(e)
  if e.machine ~= FILTER then return end
  local n = math.floor(tnx.machines.drain(e).items[SOOT_ITEM] or 0)
  if n >= 1 then tnx.items.drop(SOOT_ITEM, n, e.x + .5, e.y + .5, e.z + .5) end
end)
