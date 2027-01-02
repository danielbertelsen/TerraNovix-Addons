-- The smelter: a box of smelter bricks (inspection windows and glass allowed) of any size from 1x1x1 to 3x3x3 inside (API 1.124), open
-- at the top (no roof, API 1.163: the molten metal shows inside, casting.lua), with
-- the controller in one of the walls. Coal or logs heat it (fuel drive, API 1.125); below 700 C it waits, from 1100 C it
-- works at full speed. A bigger box holds more molten metal and works faster.
--
-- Everything melts into the tank (tank.lua): raw ore 2 -> 3 units (1.5x), Nordic Ores' crushed ore 1 -> 1 (it got its
-- bonus in the crusher), an ingot 1 -> 1. One unit is one ingot's worth. The player casts ingots from the tank in the
-- window; the casting table (step 2) will also cast tool heads.
--
-- The input buffer is a #tag (API 1.98), so another addon adds a metal with tnx.add_to_tag, a recipe with only inputs,
-- and an entry in the extension point nordic_smithing:melts (docs/Utvide-smelteverket.md).
local metals = require("metals")
local tank = require("tank")
local liquid = require("liquid")
local alloys = require("alloys")
local ports = require("port_defs")

local P = "nordic_smithing:"
local ID = P .. "smelter"
local CTRL = P .. "smelter_controller"
local BRICKS = P .. "smelter_bricks"
local IN, FUEL = "#" .. P .. "smeltable", P .. "fuel"
local MELTS = P .. "melts"

local M = { ID = ID, CTRL = CTRL, BRICKS = BRICKS, IN = IN, FUEL_GROUP = FUEL,
            ITEM_HATCH = P .. "item_hatch", FUEL_HATCH = P .. "fuel_hatch", LIQUID_HATCH = P .. "liquid_fuel_hatch",
            MIN_TEMP = 700, FULL_TEMP = 1100, MAX_TEMP = 1300, MAX_SPEED = 3, MAX_UNITS = 3 }

-- Seconds one unit burns. Coal is the real fuel; a log only keeps the fire going. Any log will do, also from other addons (the
-- #tag gives one buffer for each, core 820 and 842).
local LOGS = "#base:logs"
M.FUEL = { ["base:coal"] = 40, [LOGS] = 8 }
M.FUEL_IDS = { "base:coal", LOGS } -- as a filter takes them
function M.burns(id) return M.FUEL[id] ~= nil or tnx.world.has_tag(id, LOGS) end
-- The machine's fuel buffers, for a slot in a window (not the hidden one).
function M.fuel_buffers(info, group)
    local list = {}
    for id, b in pairs(info.buffers or {}) do
        if b.group == group and id ~= liquid.ITEM then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end

local buffers = { [IN] = { capacity = 16, port = "in" } } -- a small smelter; bigger ones get 32 or 64 (M.input_for)
for _, id in ipairs(M.FUEL_IDS) do buffers[id] = { capacity = 16, group = FUEL, port = "in" } end
-- Liquid fuel burns through one hidden item (liquid.lua feeds it from the fuel tank); no slot, hopper or hatch touches it.
buffers[liquid.ITEM] = { capacity = 16, group = FUEL, port = "none" }
-- The tank for liquid fuel: every fluid with the tag tnx:fuel shares this capacity (liquid.PER_CELL m3 per cell inside).
buffers[liquid.GROUP] = { capacity = liquid.capacity(1), port = "in" }
-- Lava is a standard type, so the tag is added here; other fluids say tags = { "tnx:fuel" } in register_fluid.
tnx.add_to_tag(liquid.TAG, { "tnx:lava" })
local BURN = { [liquid.ITEM] = liquid.UNIT }
for id, secs in pairs(M.FUEL) do BURN[id] = secs end

-- Bellows in a wall raise the level of the smelter: the fire gets more air and it melts faster. Only the best one counts.
M.BELLOWS = { [P .. "bellows"] = { level = 2, speed = 1.5 }, [P .. "steel_blower"] = { level = 3, speed = 2 } }

M.WALLS = { BRICKS, "base:glass", P .. "smelter_window", P .. "smelter_tap", M.ITEM_HATCH, M.FUEL_HATCH, M.LIQUID_HATCH, ports.FLUID, ports.ITEM,
            P .. "bellows", P .. "steel_blower" }

tnx.register_multiblock({
    id = ID, controller = CTRL,
    frame = { walls = M.WALLS, corners = BRICKS, inside = { "base:air" }, open_top = true,
              min = { x = 1, y = 1, z = 1 }, max = { x = 3, y = 3, z = 3 } },
    -- API 1.167: hoppers and networks that touch a hatch fill the controller's machine (only these buffers, only inwards)
    hatches = {
        { block = M.ITEM_HATCH, buffers = { IN }, mode = "in" },
        { block = M.FUEL_HATCH, buffers = { FUEL }, mode = "in" },
        { block = M.LIQUID_HATCH, buffers = { liquid.GROUP }, mode = "in" },
        -- Configurable valves expose their own endpoint before hatch routing.
        -- These entries let the multiblock track which controller owns each valve.
        { block = ports.FLUID, buffers = { liquid.GROUP }, mode = "both" },
        { block = ports.ITEM, buffers = { IN }, mode = "both" },
    },
})

local drives = { { id = "fire", kind = "fuel", group = FUEL, fuel = BURN,
                   min_temp = M.MIN_TEMP, full_temp = M.FULL_TEMP, max_temp = M.MAX_TEMP,
                   heat_time = 20, cool_time = 90, power = 20000 } }
-- With Nordic Power on, a cable against the controller heats the smelter when there is no fuel (the electric smelter).
M.WATTS = 10000
if tnx.mods.is_loaded("nordic_power") then
    tnx.register_grid_node({ block = CTRL, resource = "tnx:power", role = "consumer", rate = M.WATTS, accepts = { min = 200, max = 1100 } })
    drives[2] = { id = "electric", kind = "grid", resource = "tnx:power" } -- last: the engine always counts a grid as able to give
end

tnx.register_machine({
    id = ID, block = CTRL, multiblock = ID, screen = false, -- our own window, not the game's block screen (API 1.158)
    buffers = buffers,
    groups = { [FUEL] = 16 },
    drives = drives,
    fx = { working = { effect = "flame", amount = 3, color = "#ff8a3a", lifetime = 0.6, offset = { y = 0.9 }, sound = "nordic_smithing:smelter_fire" } },
})

-- Other addons' metals: tnx.extend("nordic_smithing:melts", "<their recipe id>", { metal, units, ingot, color }).
tnx.register_extension_point({ id = MELTS,
    description = "A smelter recipe of another addon: what it puts in the tank. data = { metal = 'mithril', units = 3, ingot = 'mymod:mithril_ingot', color = '#c8e0ff', name = 'Molten mithril' }" })

M.melts = {} -- recipe id -> { metal, units }
local SOUR = { copper = true, zinc = true, lead = true } -- their ore holds sulphur
local function melt(id, time, inputs, metal, units, ore)
    M.melts[id] = { metal = metal, units = units }
    -- 8 smoke a minute, and 2 sour gas, or 10 from sour ore
    tnx.register_machine_recipe({ id = id, machine = ID, time = time, inputs = inputs,
        pollution = { ["tnx:smoke"] = 8 * time / 60, ["tnx:sour_gas"] = (ore and SOUR[metal] and 10 or 2) * time / 60 } })
end
for _, m in ipairs(metals.list) do
    if m.raw then melt(P .. "smelt_" .. m.id, 8, { [m.raw] = 2 }, m.id, 3, true) end
    if m.crushed then melt(P .. "smelt_crushed_" .. m.id, 4, { [m.crushed] = 1 }, m.id, 1, true) end
    melt(P .. "smelt_ingot_" .. m.id, 3, { [m.ingot] = 1 }, m.id, 1)
end

-- The metals of other addons, read once everything is loaded.
local extra
local function extras()
    if extra then return extra end
    extra = {}
    for _, e in ipairs(tnx.extensions.list(MELTS)) do
        local d = e.data or {}
        if type(d.metal) == "string" and type(d.units) == "number" then
            M.melts[e.id] = M.melts[e.id] or { metal = d.metal, units = d.units }
            if not metals.by_id[d.metal] and type(d.ingot) == "string" then
                extra[d.metal] = { id = d.metal, ingot = d.ingot, color = d.color or "#ff9040", name = d.name }
            end
        end
    end
    return extra
end

-- A metal by id: { id, ingot, color }.
function M.metal(id) return metals.by_id[id] or extras()[id] end

-- Speed from the size of the box: 1 cell inside = 1, 27 cells = 3.
function M.speed_for(volume)
    volume = math.max(1, math.min(volume or 1, 27))
    return 1 + (M.MAX_SPEED - 1) * (volume - 1) / 26
end

-- The level of a built smelter (1 to 3) and what it does to the speed, from the best bellows in its walls.
function M.level(s)
    local best = { level = 1, speed = 1 }
    local lo, hi = s.min, s.max
    if not lo or not hi then return best end
    for x = lo.x - 1, hi.x + 1 do
        for y = lo.y - 1, hi.y do
            for z = lo.z - 1, hi.z + 1 do
                if x < lo.x or x > hi.x or y < lo.y or z < lo.z or z > hi.z then
                    local b = M.BELLOWS[tnx.world.get_block(x, y, z)]
                    if b and b.level > best.level then best = b end
                end
            end
        end
    end
    return best
end

-- Capacity of the tank (0 when the box is not built).
function M.capacity(x, y, z)
    local s = tnx.multiblock.info(x, y, z)
    return (s and s.formed) and tank.capacity(s.volume) or 0
end

-- True when the tank cannot take one more melt.
function M.tank_full(x, y, z)
    local cap = M.capacity(x, y, z)
    return cap > 0 and cap - tank.total(x, y, z) < M.MAX_UNITS
end

-- The machine runs only while the tank has room (a melt is never lost; one that started may fill it a little over).
function M.gate(x, y, z)
    tnx.machines.configure(x, y, z, { enabled = not M.tank_full(x, y, z) })
end

-- Room in the input from the size of the box (Daniel 16-12): a small smelter 16 (also before it is built), a middle one (8 cells or more inside,
-- 2x2x2) 32, a 3x3x3 64. The machine's own capacity (API 1.162).
function M.input_for(volume)
    volume = volume or 1
    return volume >= 27 and 64 or volume >= 8 and 32 or 16
end

local function apply_size(x, y, z)
    local s = tnx.multiblock.info(x, y, z)
    if s and s.formed and s.volume then
        tnx.machines.configure(x, y, z, { speed = M.speed_for(s.volume) * M.level(s).speed, capacity = { [IN] = M.input_for(s.volume), [liquid.GROUP] = liquid.capacity(s.volume) } })
    end
    M.gate(x, y, z)
end
M.apply_size = apply_size

tnx.on("machine_done", function(e)
    if e.machine ~= ID then return end
    extras()
    local r = M.melts[e.recipe]
    if not r then return end
    tank.add(e.x, e.y, e.z, r.metal, r.units * (e.count or 1))
    M.mix(e.x, e.y, e.z)
    M.gate(e.x, e.y, e.z)
end)

-- Mixes alloys in the tank by themselves: as long as the tank holds the parts of an alloy (and the coke it needs is in the
-- input), the parts become the alloy. Gives how many mixes were made.
function M.mix(x, y, z)
    local made = 0
    for _ = 1, 16 do
        local did = false
        for _, a in ipairs(alloys.list) do
            local have = tank.get(x, y, z)
            local ok = true
            for metal, n in pairs(a.parts) do
                if (have[metal] or 0) < n then ok = false end
            end
            if ok and a.item then
                local info = tnx.machines.info(x, y, z)
                local b = info and info.buffers and info.buffers[a.item]
                if not b or b.amount < 1 then ok = false end
            end
            if ok then
                for metal, n in pairs(a.parts) do tank.take(x, y, z, metal, n) end
                if a.item then tnx.machines.extract(x, y, z, a.item, 1) end
                tank.add(x, y, z, a.id, a.units)
                did = true
                made = made + 1
            end
        end
        if not did then break end
    end
    if made > 0 then M.gate(x, y, z) end
    return made
end

-- Structures already in a world that was loaded give no formed event: size them once the world is running.
function M.size_all()
    for _, s in ipairs(tnx.multiblock.list(ID)) do
        local info = tnx.machines.info(s.x, s.y, s.z)
        if info and info.manual == "off" then
            tnx.machines.configure(s.x, s.y, s.z, { manual = "auto" })
        end
        apply_size(s.x, s.y, s.z)
    end
end

-- Breaking the controller gives back what was inside: the buffers, and the tank as ingots.
tnx.on("before_machine_remove", function(e)
    if e.machine ~= ID then return end
    local out = {}
    for item, amount in pairs(tnx.machines.drain(e.x, e.y, e.z).items or {}) do
        if liquid.burn(item) then -- liquid fuel comes back as filled buckets
            local full = tnx.items.filled and tnx.items.filled("base:bucket", item)
            if full then out[full] = (out[full] or 0) + math.floor(amount) end
        elseif item ~= liquid.ITEM then
            out[item] = (out[item] or 0) + math.floor(amount)
        end
    end
    for metal, units in pairs(tank.clear(e.x, e.y, e.z)) do
        local m = M.metal(metal)
        if m and m.ingot then out[m.ingot] = (out[m.ingot] or 0) + math.floor(units) end
    end
    for item, n in pairs(out) do
        if n > 0 then
            if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, n) else tnx.items.drop(item, n, e.x + 0.5, e.y + 1.5, e.z + 0.5) end
        end
    end
end)

return M
