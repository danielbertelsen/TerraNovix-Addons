-- The smelter's tank of molten metal, kept by the addon (tnx.data, saved with the world).
--
-- Why not machine buffers: with Nordic Ores the smelter already has 53 buffers (raw ore, crushed ore and ingots for 16
-- metals, and fuel). One more per molten metal would pass the engine's 64. The smelting recipes therefore only take
-- inputs, and machine_done tells this module what came out (smelter.lua).
--
-- One unit = one ingot's worth of metal. The size of the box gives the capacity: PER_CELL units per cell inside.
-- One m3 of molten metal (a bucket, one source block in the world) is BUCKET units: the same as one block of ingots.
local T = { PER_CELL = 16, BUCKET = 9 }

local KEY = "tanks"
local tanks -- "x,y,z" -> { [metal id] = units }, read from tnx.data the first time

-- Pipes move fractions of a unit (m3 * BUCKET); snap away the float dust so 9 units stay 9 whole ingots.
local function snap(n) return math.abs(n - math.floor(n + 0.5)) < 1e-6 and math.floor(n + 0.5) or n end

local function all()
    if not tanks then tanks = tnx.data.get(KEY) or {} end
    return tanks
end
local function key(x, y, z) return x .. "," .. y .. "," .. z end
local function save() tnx.data.set(KEY, tanks) end

-- The contents { [metal] = units } (a copy: change it with add/take).
function T.get(x, y, z)
    local out = {}
    for m, n in pairs(all()[key(x, y, z)] or {}) do out[m] = n end
    return out
end

function T.total(x, y, z)
    local sum = 0
    for _, n in pairs(all()[key(x, y, z)] or {}) do sum = sum + n end
    return sum
end

function T.capacity(volume) return T.PER_CELL * math.max(0, volume or 0) end

function T.add(x, y, z, metal, units)
    if units <= 0 then return end
    local t = all()
    local k = key(x, y, z)
    t[k] = t[k] or {}
    t[k][metal] = snap((t[k][metal] or 0) + units)
    save()
end

local function take(x, y, z, metal, units, whole)
    local t = all()
    local k = key(x, y, z)
    local have = (t[k] and t[k][metal]) or 0
    local limit = math.min(have, units)
    local n = math.max(0, whole and math.floor(limit) or limit)
    if n <= 0 then return 0 end
    t[k][metal] = snap(have - n)
    if t[k][metal] <= 0 then t[k][metal] = nil end
    if next(t[k]) == nil then t[k] = nil end
    save()
    return n
end

-- Moulds and alloy recipes use whole ingot units; pipes can carry fractions.
function T.take(x, y, z, metal, units) return take(x, y, z, metal, units, true) end
function T.take_fluid(x, y, z, metal, units) return take(x, y, z, metal, units, false) end

-- Empties the tank and gives what was in it.
function T.clear(x, y, z)
    local t = all()
    local k = key(x, y, z)
    local was = t[k] or {}
    if t[k] then t[k] = nil; save() end
    return was
end

-- The metal the faucet pours when it can (the player picks it in the window); nil = the one there is most of.
local picks
local function all_picks()
    if not picks then picks = tnx.data.get("picks") or {} end
    return picks
end
function T.preferred(x, y, z) return all_picks()[key(x, y, z)] end
function T.prefer(x, y, z, metal)
    all_picks()[key(x, y, z)] = metal
    tnx.data.set("picks", picks)
end

-- A new world: read again.
function T.reset() tanks, picks = nil, nil end

return T
