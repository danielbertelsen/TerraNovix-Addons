-- The smelter's tank of liquid fuel (lava, and the fluids of other addons that have properties.fuel), kept by the addon
-- (tnx.data, saved with the world). Like the metal tank (tank.lua) it is not a machine buffer: a fluid cannot be one.
-- The fuel drive only burns items, so feed() moves the liquid into one hidden buffer item (ITEM) a unit at a time.
-- One unit of that item burns UNIT seconds, so a fluid with a burn time of 60 s per m3 (a bucket) gives 6 units.
local L = { PER_CELL = 2, UNIT = 10, LAVA = 60, KEEP = 4, ITEM = "nordic_smithing:liquid_fuel" }

local KEY = "fueltanks"
local tanks -- "x,y,z" -> { [fluid id] = m3 }

local function all()
    if not tanks then tanks = tnx.data.get(KEY) or {} end
    return tanks
end
local function key(x, y, z) return x .. "," .. y .. "," .. z end
local function save() tnx.data.set(KEY, tanks) end

-- Seconds one m3 of the fluid burns, or nil when it is not a fuel. Lava always is; others say it in properties.fuel
-- (a number of seconds per m3, or true for the lava value).
function L.burn(fluid)
    if fluid == "tnx:lava" then return L.LAVA end
    local f = tnx.fluids and tnx.fluids.get(fluid)
    local p = f and f.properties
    local v = p and p.fuel
    if type(v) == "number" and v > 0 then return v end
    if v == true then return L.LAVA end
    return nil
end

function L.get(x, y, z)
    local out = {}
    for f, n in pairs(all()[key(x, y, z)] or {}) do out[f] = n end
    return out
end

function L.total(x, y, z)
    local sum = 0
    for _, n in pairs(all()[key(x, y, z)] or {}) do sum = sum + n end
    return sum
end

function L.capacity(volume) return L.PER_CELL * math.max(0, volume or 0) end

function L.add(x, y, z, fluid, m3)
    if m3 <= 0 then return end
    local t = all()
    local k = key(x, y, z)
    t[k] = t[k] or {}
    t[k][fluid] = (t[k][fluid] or 0) + m3
    save()
end

local function remove(x, y, z, fluid, m3)
    local t = all()
    local k = key(x, y, z)
    if not (t[k] and t[k][fluid]) then return end
    t[k][fluid] = t[k][fluid] - m3
    if t[k][fluid] <= 1e-6 then t[k][fluid] = nil end
    if next(t[k]) == nil then t[k] = nil end
    save()
end

function L.clear(x, y, z)
    local t = all()
    local k = key(x, y, z)
    local was = t[k] or {}
    if t[k] then t[k] = nil; save() end
    return was
end

-- Moves liquid into the hidden fuel buffer while it has less than KEEP units and the fuel group has room.
function L.feed(x, y, z)
    local held = all()[key(x, y, z)]
    if not held then return end
    local info = tnx.machines.info(x, y, z)
    if not info or not info.formed then return end
    local have = info.buffers and info.buffers[L.ITEM] and info.buffers[L.ITEM].amount or 0
    local room = L.KEEP - have
    local g = info.groups and info.groups["nordic_smithing:fuel"]
    if g then room = math.min(room, g.capacity - g.amount) end
    room = math.floor(room)
    if room < 1 then return end
    local ids = {}
    for f in pairs(held) do ids[#ids + 1] = f end
    table.sort(ids)
    for _, f in ipairs(ids) do
        local burn = L.burn(f)
        if burn and room > 0 then
            local n = math.min(room, math.floor((held[f] or 0) * burn / L.UNIT + 1e-9))
            if n > 0 then
                local did = tonumber(tnx.machines.insert(x, y, z, L.ITEM, n)) or 0
                if did > 0 then
                    remove(x, y, z, f, did * L.UNIT / burn)
                    room = room - did
                end
            end
        end
    end
end

function L.reset() tanks = nil end

return L
