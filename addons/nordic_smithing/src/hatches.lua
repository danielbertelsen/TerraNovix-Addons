-- The hatches of the smelter (core 326, API 1.167): wall blocks that hoppers, item networks and pipes use as if they
-- were the controller. Here the player uses them too: right-click with ore or fuel to put the stack in, and right-click
-- the liquid fuel hatch with a bucket of lava (or another fluid with properties.fuel) to pour it into the fuel tank.
-- The liquid fuel hatch also takes pipes and networks: the tank is a machine buffer (`#tnx:fuel`, core 339).
local smelter = require("smelter")
local liquid = require("liquid")
local tank = require("tank")

local P = "nordic_smithing:"
local TEXT = "nordic_smithing.smelter."
local KIND = { [smelter.ITEM_HATCH] = "item", [smelter.FUEL_HATCH] = "fuel", [smelter.LIQUID_HATCH] = "liquid" }

local H = {}

-- In creative nothing is used up (the stack or the bucket stays in the hand). The world rule `mode` decides; a player's own
-- `gamemode` command is not visible to Lua yet.
local function creative()
    local ok, mode = pcall(function() return tnx.rules.get("mode") end)
    return ok and mode == "creative"
end

-- The controller a hatch at (x, y, z) belongs to: { x, y, z } or nil when the smelter is not built.
function H.controller(x, y, z)
    for _, s in ipairs(tnx.multiblock.list(smelter.ID)) do
        local info = tnx.multiblock.info(s.x, s.y, s.z)
        for _, h in ipairs(info and info.hatches or {}) do
            if h.x == x and h.y == y and h.z == z then return { x = s.x, y = s.y, z = s.z } end
        end
    end
end

-- Puts the held stack into the machine (item hatch: only what the input takes; fuel hatch: only fuel).
local function put(player, c, kind, held)
    if not held or not held.item or held.item == "" then return "need_item" end
    if kind == "fuel" and not smelter.burns(held.item) then return "not_fuel" end
    local ok, r = pcall(tnx.machines.insert, c.x, c.y, c.z, held.item, held.count or 1) -- an item no buffer takes is an error
    local n = ok and tonumber(r) or 0
    if n <= 0 then return kind == "fuel" and "fuel_full" or "not_smeltable" end
    if not creative() then tnx.inventory.take(player, held.item, n) end
    return nil
end

-- Pours a filled bucket into the fuel tank when it holds a fuel and there is room (the tank is a machine buffer).
local function pour(player, c, held)
    local f = held and held.item and tnx.items.fluid(held.item)
    if not f then return "need_bucket" end
    if not liquid.burn(f.fluid) then return "not_fuel_fluid" end
    local did = liquid.add(c.x, c.y, c.z, f.fluid, f.amount)
    if did <= 0 then -- not in the tank's tag (no buffer for it), or no room at all
        local info = tnx.machines.info(c.x, c.y, c.z)
        return info and info.buffers and info.buffers[f.fluid] and "fuel_tank_full" or "not_fuel_fluid"
    end
    if did < f.amount - 1e-9 then liquid.take(c.x, c.y, c.z, f.fluid, did); return "fuel_tank_full" end
    if not creative() and not tnx.inventory.empty_held(player, f.fluid) then liquid.take(c.x, c.y, c.z, f.fluid, did); return "need_bucket" end
    return nil
end

-- A bucket of molten metal ("metal:<id>") pours tank.BUCKET units into the smelter's tank. Gives false when the item is
-- something else, else nil or why not.
local function pour_metal(player, c, held)
    local f = held and held.item and held.item ~= "" and tnx.items.fluid(held.item)
    local metal = f and f.fluid:match("^metal:(.+)$")
    local m = metal and smelter.metal(metal)
    if not (m and m.ingot) then return false end
    local info = tnx.multiblock.info(c.x, c.y, c.z)
    local units = math.floor(f.amount * tank.BUCKET + 0.5)
    if tank.total(c.x, c.y, c.z) + units > tank.capacity(info and info.volume) then return "tank_full" end
    if not creative() and not tnx.inventory.empty_held(player, f.fluid) then return "need_bucket" end
    tank.add(c.x, c.y, c.z, metal, units)
    smelter.mix(c.x, c.y, c.z)
    smelter.gate(c.x, c.y, c.z)
    return nil
end

tnx.on("block_used", function(e)
    local kind = KIND[e.block]
    if not kind or (e.frame or 0) ~= 0 then return end
    local c = H.controller(e.x, e.y, e.z)
    local why
    if not c then
        why = "hatch_unbuilt"
    else
        if kind ~= "fuel" then why = pour_metal(e.player, c, { item = e.item }) else why = false end
        if why == false then
            if kind == "liquid" then
                why = pour(e.player, c, { item = e.item })
            else
                why = put(e.player, c, kind, tnx.inventory.held(e.player))
            end
        end
    end
    if why then tnx.players.message(e.player, TEXT .. "hatch_" .. why) end
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 1 then return end
    elapsed = 0
    for _, s in ipairs(tnx.multiblock.list(smelter.ID)) do liquid.feed(s.x, s.y, s.z); smelter.mix(s.x, s.y, s.z) end -- coke put in later also makes steel
end)

tnx.on("world_stopping", function() elapsed = 0 end)

return H
