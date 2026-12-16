-- Tapping and casting (0.4.0): a tap in a side wall of the smelter draws molten metal out of the tank, and it runs down
-- into a casting basin with a mould. One ingot mould to start with: one unit of metal becomes one ingot.
--
--   - The tap (nordic_smithing:smelter_tap) is a wall block of the smelter (it counts as wall, like bricks and glass).
--     It works in a side wall, not in the floor or the roof.
--   - The basin (nordic_smithing:casting_basin) stands right outside the tap, at the same height or one block lower.
--   - Right-click the basin with a mould to put it in, with an empty hand to take an ingot that is ready (or the mould
--     when the basin is empty).
--   - An open tap pours by itself when the basin below has an empty mould and the tank has metal: the metal with the
--     most units first. Pouring takes POUR seconds, cooling COOL seconds. Right-click the tap to close or open it.
--
-- The basins live in tnx.data (saved with the world): "x,y,z" -> { mould, metal, left, ready }. The taps are found again
-- from the formed smelters (multiblock.info gives the inside), so breaking a wall or the controller stops them.
local smelter = require("smelter")
local tank = require("tank")

local C = { TAP = "nordic_smithing:smelter_tap", BASIN = "nordic_smithing:casting_basin", MOULD = "nordic_smithing:ingot_mould",
            POUR = 2, COOL = 3 }
local KEY, CLOSED_KEY = "basins", "taps_closed"
local basins, closed

local function key(x, y, z) return x .. "," .. y .. "," .. z end
local function all()
    if not basins then basins = tnx.data.get(KEY) or {} end
    return basins
end
local function shut()
    if not closed then closed = tnx.data.get(CLOSED_KEY) or {} end
    return closed
end
local function save() tnx.data.set(KEY, basins) end

-- The basin at a position (nil: none there or no mould).
function C.basin(x, y, z) return all()[key(x, y, z)] end

-- The way out of the box from a tap in a side wall of a smelter whose inside is lo..hi, or nil.
function C.outward(t, lo, hi)
    local inside_y = t.y >= lo.y and t.y <= hi.y
    local inside_x = t.x >= lo.x and t.x <= hi.x
    local inside_z = t.z >= lo.z and t.z <= hi.z
    if not inside_y then return nil end
    if inside_z and t.x == lo.x - 1 then return -1, 0 end
    if inside_z and t.x == hi.x + 1 then return 1, 0 end
    if inside_x and t.z == lo.z - 1 then return 0, -1 end
    if inside_x and t.z == hi.z + 1 then return 0, 1 end
    return nil
end

-- Every tap of every formed smelter: { x, y, z, dx, dz, ctrl = { x, y, z } }. The engine gives no part list for a frame,
-- so the four side walls are looked at (at most 36 cells for a 3x3x3 inside).
function C.taps()
    local out = {}
    for _, s in ipairs(tnx.multiblock.list(smelter.ID)) do
        local info = tnx.multiblock.info(s.x, s.y, s.z)
        local lo, hi = info and info.min, info and info.max
        if info and info.formed and lo and hi then
            local function look(x, y, z)
                if tnx.world.get_block(x, y, z) == C.TAP then
                    local p = { x = x, y = y, z = z }
                    local dx, dz = C.outward(p, lo, hi)
                    if dx then out[#out + 1] = { x = x, y = y, z = z, dx = dx, dz = dz, ctrl = { x = s.x, y = s.y, z = s.z } } end
                end
            end
            for y = lo.y, hi.y do
                for z = lo.z, hi.z do look(lo.x - 1, y, z); look(hi.x + 1, y, z) end
                for x = lo.x, hi.x do look(x, y, lo.z - 1); look(x, y, hi.z + 1) end
            end
        end
    end
    return out
end

-- Where the metal from a tap lands: the basin right outside it, or one block lower.
function C.target(t)
    local x, z = t.x + t.dx, t.z + t.dz
    for _, y in ipairs({ t.y, t.y - 1 }) do
        if tnx.world.get_block(x, y, z) == C.BASIN then return x, y, z end
    end
    return nil
end

-- The metal a tap draws: the one with the most units (by id when even).
function C.pick(contents)
    local best, n = nil, 0
    for metal, units in pairs(contents) do
        if units >= 1 and (units > n or (units == n and best and metal < best)) then best, n = metal, units end
    end
    return best
end

local function stream(t, x, y, z, color, on)
    local id = "nordic_smithing_pour_" .. key(x, y, z)
    if not on then tnx.fx.remove(id); return end
    tnx.fx.set(id, t.x + 0.5 + t.dx * 0.6, t.y + 0.3, t.z + 0.5 + t.dz * 0.6, {
        effect = "flame", amount = 6, color = color, end_color = "#7a2a10", lifetime = 0.5, speed = 0.2, spread = 0.05,
        gravity = 6, size = 0.12, light = { color = color, energy = 1.2, range = 3 } })
end

-- One step (every 0.5 s): open taps start pouring into ready basins, pouring and cooling metal moves on.
function C.step(dt)
    local b = all()
    local changed = false
    for _, t in ipairs(C.taps()) do
        local x, y, z = C.target(t)
        local basin = x and b[key(x, y, z)]
        if basin and basin.mould and not basin.metal and not shut()[key(t.x, t.y, t.z)] then
            local c = t.ctrl
            local metal = C.pick(tank.get(c.x, c.y, c.z))
            local m = metal and smelter.metal(metal)
            if m and m.ingot and tank.take(c.x, c.y, c.z, metal, 1) == 1 then
                basin.metal, basin.left, basin.pour = metal, C.POUR + C.COOL, C.POUR
                basin.tap = { x = t.x, y = t.y, z = t.z, dx = t.dx, dz = t.dz }
                stream(t, x, y, z, m.color or "#ff8a3a", true)
                tnx.play_sound("base:lava_bubble", t.x + 0.5, t.y + 0.5, t.z + 0.5, 0.5, 1.4)
                smelter.gate(c.x, c.y, c.z)
                changed = true
            end
        end
    end
    for k, basin in pairs(b) do
        if basin.metal and not basin.ready then
            local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
            x, y, z = tonumber(x), tonumber(y), tonumber(z)
            basin.left = basin.left - dt
            if basin.pour then
                basin.pour = basin.pour - dt
                if basin.pour <= 0 then
                    basin.pour = nil
                    if basin.tap then stream(basin.tap, x, y, z, nil, false) end
                end
            end
            if basin.left <= 0 then
                local m = smelter.metal(basin.metal)
                basin.ready = m and m.ingot or nil
                basin.left, basin.tap = nil, nil
                if not basin.ready then basin.metal = nil end
                tnx.play_sound("base:fire_extinguish", x + 0.5, y + 0.5, z + 0.5, 0.4, 1.0)
            end
            changed = true
        end
    end
    if changed then save() end
end

-- Takes what the basin holds back (breaking it): the mould and a ready ingot; metal still cooling is lost to the floor.
local function empty_out(x, y, z)
    local k = key(x, y, z)
    local basin = all()[k]
    if not basin then return {} end
    all()[k] = nil
    save()
    if basin.tap then stream(basin.tap, x, y, z, nil, false) end
    local out = {}
    if basin.mould then out[#out + 1] = C.MOULD end
    if basin.ready then out[#out + 1] = basin.ready end
    return out
end

-- The player uses a basin: put a mould in, take the ingot, or take the mould back. Gives what happened, for tests.
function C.use(player, x, y, z, item)
    local k = key(x, y, z)
    local b = all()
    local basin = b[k]
    if basin and basin.ready then
        tnx.inventory.give(player, basin.ready, 1)
        basin.ready, basin.metal = nil, nil
        save()
        return "took_ingot"
    end
    if (not basin or not basin.mould) and item == C.MOULD and (tnx.inventory.count(player, C.MOULD) or 0) > 0 then
        tnx.inventory.take(player, C.MOULD, 1)
        b[k] = { mould = "ingot" }
        save()
        return "mould_in"
    end
    if basin and basin.mould and not basin.metal and (item == nil or item == "") then
        b[k] = nil
        save()
        tnx.inventory.give(player, C.MOULD, 1)
        return "mould_out"
    end
    return "nothing"
end

-- The player uses a tap: open or close it.
function C.toggle(x, y, z)
    local k = key(x, y, z)
    shut()[k] = (not shut()[k]) or nil
    tnx.data.set(CLOSED_KEY, closed)
    return shut()[k] and "closed" or "open"
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 then return end
    if e.block == C.BASIN then C.use(e.player, e.x, e.y, e.z, e.item)
    elseif e.block == C.TAP then C.toggle(e.x, e.y, e.z) end
end)

tnx.on("block_changed", function(e)
    if e.old == C.BASIN and e.new ~= C.BASIN then
        for _, item in ipairs(empty_out(e.x, e.y, e.z)) do
            if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, 1) else tnx.items.drop(item, 1, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
        end
    elseif e.old == C.TAP and e.new ~= C.TAP and shut()[key(e.x, e.y, e.z)] then
        shut()[key(e.x, e.y, e.z)] = nil
        tnx.data.set(CLOSED_KEY, closed)
    end
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    C.step(elapsed)
    elapsed = 0
end)

-- A new world: read again.
tnx.on("world_stopping", function() basins, closed = nil, nil end)

return C
