-- Liquid fuel in the smelter (core 339, API 1.168). The tank is a machine buffer: `#tnx:fuel` holds every fluid that has
-- the tag tnx:fuel (a fluid says it with `tags = { "tnx:fuel" }` in register_fluid; lava, a standard type, is added below).
-- Pipes, hatches and buckets fill it like any other buffer. The fuel drive only burns items, so feed() moves liquid into
-- one hidden buffer item (ITEM) a unit at a time: one unit burns UNIT seconds, so a fluid that burns 60 s per m3 gives 6.
local L = { PER_CELL = 2, UNIT = 10, LAVA = 60, KEEP = 4, TAG = "tnx:fuel", ITEM = "nordic_smithing:liquid_fuel" }
L.GROUP = "#" .. L.TAG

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

function L.capacity(volume) return L.PER_CELL * math.max(1, volume or 1) end

-- What is in the tank: { [fluid id] = m3 } from the machine's buffers, and the total.
function L.get(x, y, z, info)
    info = info or tnx.machines.info(x, y, z)
    local out, total = {}, 0
    for id, b in pairs(info and info.buffers or {}) do
        if b.group == L.GROUP and (b.amount or 0) > 1e-9 then out[id] = b.amount; total = total + b.amount end
    end
    return out, total
end

-- Pours m3 of a fluid into the tank; gives how much went in (0 when the fluid is no fuel of the tank or it is full).
function L.add(x, y, z, fluid, m3)
    local ok, r = pcall(tnx.machines.insert, x, y, z, fluid, m3)
    return ok and tonumber(r) or 0
end

-- Takes m3 back out (a bucket that could not be emptied).
function L.take(x, y, z, fluid, m3)
    local ok, r = pcall(tnx.machines.extract, x, y, z, fluid, m3)
    return ok and tonumber(r) or 0
end

-- Moves liquid into the hidden fuel buffer while it has less than KEEP units and the fuel group has room.
function L.feed(x, y, z)
    local info = tnx.machines.info(x, y, z)
    if not info or not info.formed then return end
    local held, total = L.get(x, y, z, info)
    if total <= 0 then return end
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
            local n = math.min(room, math.floor(held[f] * burn / L.UNIT + 1e-9))
            if n > 0 then
                local m3 = n * L.UNIT / burn
                local took = L.take(x, y, z, f, m3)
                local did = took > 0 and (tonumber(select(2, pcall(tnx.machines.insert, x, y, z, L.ITEM, n))) or 0) or 0
                if did < n and took > 0 then L.add(x, y, z, f, took * (n - did) / n) end -- what did not burn goes back
                room = room - did
            end
        end
    end
end

return L
