-- Casting bars (Nordic Smithing's way, with a mould that is built in): a faucet on the outside of the arc furnace's
-- outlet valve pours one bar of metal into the casting basin right below it (right-click the faucet). It cools, and an
-- empty hand takes the bar. Which metal: the one picked in the furnace window, else the one there is most of.
local furnace = require("arc_furnace")
local metals = require("metals")

local P = "nordic_ores:"
local FAUCET, BASIN = P .. "metal_faucet", P .. "ingot_mould_basin"
local POUR, COOL, STEP = 3, 3, 0.25
local TURNS = { [""] = 0, _rw = 1, _rn = 2, _re = 3 }
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local C = {}

local basins -- "x,y,z" -> { metal, item, left, turn }, saved with the world
local function all()
    basins = basins or tnx.data.get("basins") or {}
    return basins
end
local function save() tnx.data.set("basins", basins) end
local function key(x, y, z) return x .. "," .. y .. "," .. z end

local function turn_of(id)
    if type(id) ~= "string" or id:sub(1, #FAUCET) ~= FAUCET then return nil end
    return TURNS[id:sub(#FAUCET + 1)]
end

-- The bar of a metal: our own, or Nordic Smithing's for the alloys we have no bar of. Steel is Nordic Machines' bar when it
-- is on (as in the smelter), so that there is one steel bar.
local function bar(m)
    if m.ingot then return m.ingot end
    if m.id == "steel" and tnx.mods.is_loaded("nordic_machines") then return "nordic_machines:steel_ingot" end
    return tnx.mods.is_loaded("nordic_smithing") and ("nordic_smithing:" .. m.id .. "_ingot") or nil
end

-- What shows: the mould with the metal rising in it, then the bar; and the stream while it pours.
local shown = {}
local function show(x, y, z)
    local b = all()[key(x, y, z)]
    local id = ("basin_%d_%d_%d"):format(x, y, z):gsub("-", "m")
    local stream = id .. "_s"
    if not b then
        if shown[id] then tnx.fx.remove(id); tnx.fx.remove(stream); shown[id] = nil end
        return
    end
    shown[id] = true
    local look = b.metal == "stainless_steel" and "steel" or b.metal
    local pouring = b.left and b.left > COOL
    local fill = pouring and math.max(0.02, (POUR + COOL - b.left) / POUR) or 1
    local metal = b.left and { id = P .. "fill_ingot", texture = P .. "molten_" .. look, offset = { y = 0.797 + fill * 0.083 } }
        or { id = P .. "cast_ingot", texture = P .. "solid_" .. look, offset = { y = 0.797 } }
    tnx.fx.set(id, x, y, z, { range = 48,
        model = { { id = P .. "ingot_mould", texture = P .. "casting_atlas", offset = { y = 0.75 } }, metal } })
    if pouring then
        tnx.fx.set(stream, x, y + 1, z, { range = 48, light = { color = metals.by_id[b.metal].color, energy = 1.2, range = 3 },
            model = { id = P .. "metal_stream", texture = P .. "molten_" .. look, turn = b.turn or 0 } })
    else
        tnx.fx.remove(stream)
    end
end

-- Right-click on a faucet. Gives what happened.
function C.pour(x, y, z, turn, player)
    if tnx.world.get_block(x, y - 1, z) ~= BASIN then return "no_basin" end
    if all()[key(x, y - 1, z)] then return "busy" end
    local c
    for _, d in ipairs(SIDES) do
        c = c or furnace.source(x + d[1], y, z + d[2])
    end
    if not c then return "no_furnace" end
    local info = tnx.machines.info(c.x, c.y, c.z)
    local function bars(m) return info.buffers[m.fluid].amount * metals.BARS end
    -- A picked metal is the only one poured; without a pick, the one there is most of that has a bar.
    local function enough(m) return bars(m) >= 1 - 1e-6 end
    local best = metals.by_id[furnace.picked(c) or ""]
    if best then
        if not enough(best) then return "need_metal" end
        if not bar(best) then return "no_bar" end
    else
        local molten
        for _, m in ipairs(metals.list) do
            if enough(m) then
                molten = true
                if bar(m) and (not best or bars(m) > bars(best)) then best = m end
            end
        end
        if not best then return molten and "no_bar" or "need_metal" end
    end
    if player and tnx.tech.missing(player, bar(best)) then return "locked" end
    if (tnx.machines.extract(c.x, c.y, c.z, best.fluid, 1 / metals.BARS) or 0) <= 0 then return "need_metal" end
    all()[key(x, y - 1, z)] = { metal = best.id, item = bar(best), left = POUR + COOL, turn = turn }
    save()
    show(x, y - 1, z)
    tnx.play_sound("base:lava_bubble", x + 0.5, y + 0.5, z + 0.5, 0.5, 1.4)
    return "pouring"
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 then return end
    if e.block == BASIN then
        local k = key(e.x, e.y, e.z)
        local b = all()[k]
        if not b or b.left then return end
        all()[k] = nil
        save()
        show(e.x, e.y, e.z)
        tnx.inventory.give(e.player, b.item, 1)
    elseif turn_of(e.block) then
        local result = C.pour(e.x, e.y, e.z, turn_of(e.block), e.player)
        if result ~= "pouring" then tnx.players.message(e.player, "nordic_ores.casting." .. result) end
    end
end)

-- Breaking the basin gives the bar back; molten metal is finished first.
tnx.on("block_changed", function(e)
    if e.old ~= BASIN or e.new == BASIN then return end
    local k = key(e.x, e.y, e.z)
    local b = all()[k]
    if not b then return end
    all()[k] = nil
    save()
    show(e.x, e.y, e.z)
    if (e.player or 0) > 0 then tnx.inventory.give(e.player, b.item, 1)
    else tnx.items.drop(b.item, 1, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
end, { blocks = { "nordic_ores:*" } })

local elapsed, first = 0, true
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < STEP then return end
    local changed = false
    for k, b in pairs(all()) do
        local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
        if b.left then
            b.left = b.left - elapsed
            if b.left <= 0 then
                b.left = nil
                tnx.play_sound("base:fire_extinguish", x + 0.5, y + 0.5, z + 0.5, 0.4, 1.0)
            end
            changed = true
        end
        if b.left or changed or first then show(tonumber(x), tonumber(y), tonumber(z)) end
    end
    elapsed, first = 0, false
    if changed then save() end
end)

tnx.on("world_stopping", function() basins, shown, first = nil, {}, true end)

return C
