-- Chimneys and filters for every machine that pollutes, whichever addon it is from (docs/Forurensing.md in the game repo). Every ten seconds the
-- game tells what the machines let out (`pollution_sources`). A machine with a chimney by it gets its height, and a filter in it takes most of the
-- smoke and makes soot of it. The machines themselves know nothing about this.
local P = "nordic_machines:"
local CHIMNEY, FILTER, SOOT = P .. "chimney", P .. "chimney_filter", P .. "soot_pile"
local LETS = .2       -- the share that goes through a filter
local PER_PILE = 100  -- units of smoke in one pile
local TALLEST = 64

local function block(id, def)
    def.id, def.category, def.shape, def.textures = id, P .. "parts", "boxes", { all = id }
    def.hardness, def.tool, def.tier, def.sound = 1.5, "pickaxe", 0, "stone"
    tnx.register_block(def)
end
block(CHIMNEY, { color = "#7a4a3a", shape_full = "base:stone_bricks", boxes = {
    { .125, 0, .125, .875, 1, .25 }, { .125, 0, .75, .875, 1, .875 }, { .125, 0, .25, .25, 1, .75 }, { .75, 0, .25, .875, 1, .75 } } })
block(FILTER, { color = "#8a8f92", boxes = { { 0, .0625, 0, 1, .9375, 1 }, { .125, 0, .125, .875, 1, .875 } } })
tnx.register_item({ id = SOOT, category = P .. "parts", color = "#262422", texture = SOOT })
tnx.register_recipe({ id = CHIMNEY, type = "shaped", station = "base:workbench", pattern = { "B B", "B B", "B B" },
    key = { B = "base:stone_bricks" }, result = { item = CHIMNEY, count = 4 } })
tnx.register_recipe({ id = FILTER, type = "shaped", station = "base:workbench", pattern = { "IWI", "WCW", "IWI" },
    key = { I = "base:iron_ingot", W = "base:wool", C = CHIMNEY }, result = { item = FILTER } })
tnx.register_recipe({ id = P .. "coal_from_soot", type = "shapeless", ingredients = { { item = SOOT, count = 4 } }, result = { item = "base:coal", count = 1 } })
tnx.register_machine({ id = FILTER, block = FILTER, buffers = { [SOOT] = { capacity = 64, port = "out" } } })

-- The chimney of a machine: a column of chimney blocks that touches it or stands on it. Answers its height, its filter and its top.
local function chimney(m)
    local shape = tnx.multiblock.info(m)
    local lo, hi = { x = m.x, y = m.y, z = m.z }, { x = m.x, y = m.y, z = m.z }
    for _, b in ipairs(shape and shape.blocks or {}) do
        for k in pairs(lo) do lo[k], hi[k] = math.min(lo[k], b[k]), math.max(hi[k], b[k]) end
    end
    for k in pairs(lo) do
        if shape and shape.min then lo[k], hi[k] = math.min(lo[k], shape.min[k] - 1), math.max(hi[k], shape.max[k] + 1) end -- a frame tells its inside
        lo[k], hi[k] = lo[k] - 1, hi[k] + 1
    end
    lo.frame, hi.frame = m.frame, m.frame
    local foot
    for _, p in ipairs(tnx.world.scan(lo, hi, { blocks = { CHIMNEY, FILTER }, positions = true }).positions or {}) do
        if not foot or p.y < foot.y then foot = p end
    end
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

local rest = {} -- soot in a filter that is not a whole pile yet
-- Puts the soot in the filter, and answers what it lets through from now on: everything when it is full.
local function clean(filter, smoke)
    local info = tnx.machines.info(filter)
    if not info then return 1 end
    local key = filter.x .. "," .. filter.y .. "," .. filter.z .. "," .. (filter.frame or 0)
    local n = (rest[key] or 0) + smoke / PER_PILE
    rest[key] = n % 1
    local b = info.buffers[SOOT]
    if n >= 1 then tnx.machines.insert(filter, SOOT, math.floor(n)) end
    return b.amount + math.floor(n) >= b.capacity and 1 or LETS
end

tnx.on("pollution_sources", function(e)
    for _, s in ipairs(e.sources) do
        local set = tnx.pollution.block(s)
        if not set or set.addon == "nordic_machines" then
            local height, filter, top = chimney(s)
            local factor = filter and clean(filter, s.caught["tnx:smoke"] or 0) or 1
            if height == 0 then
                if set then tnx.pollution.set_block(s, nil) end
            elseif not set or set.height ~= height or set.factor ~= factor then
                tnx.pollution.set_block(s, { factor = factor, height = height })
            end
            local smoke = s.out["tnx:smoke"] or 0
            if top and smoke > .3 then
                tnx.fx.play(top, { effect = "smoke", amount = math.min(24, 4 + math.floor(smoke)), lifetime = 5, color = factor < 1 and "#b8b4ae" or "#3c3834",
                    speed = 1.2, spread = 12, size = .8 })
            end
        end
    end
end)

tnx.on("before_machine_remove", function(e)
    if e.machine ~= FILTER then return end
    rest[e.x .. "," .. e.y .. "," .. e.z .. "," .. (e.frame or 0)] = nil
    local n = math.floor(tnx.machines.drain(e).items[SOOT] or 0)
    if n >= 1 then tnx.items.drop(SOOT, n, e.x + .5, e.y + .5, e.z + .5) end
end)
