-- Drawers and barrels (punkt 807): few kinds, a lot of each, with the thing and the number on the front (contents_view in the core).
-- Right-click puts in, a hit on the front takes out (the core never digs from there unless the player sneaks). Drawers that touch are one
-- storage: the network finds the one that has the kind (`gather`), and the drawer controller puts things in all of them.
local network = require("network")
local P = "nordic_logistics:"
local TEXT = "nordic_logistics.drawer."
local M = { CONTROLLER = P .. "drawer_controller", UPGRADE = P .. "storage_upgrade", MAX_SPILL = 40 }

-- Block without its turn -> kinds and room for each kind.
local STORES = {
    [P .. "drawer_1"] = { kinds = 1, each = 2048 },
    [P .. "drawer_2"] = { kinds = 2, each = 1024 },
    [P .. "drawer_4"] = { kinds = 4, each = 512 },
    [P .. "barrel"] = { kinds = 1, each = 8192 },
}
local TURNS = { "", "_rw", "_rn", "_re" }
-- Upgrades multiply the room; one in each block.
local LEVELS = { P .. "storage_upgrade_iron", P .. "storage_upgrade_steel", P .. "storage_upgrade_titanium" }
local FACTOR = { [0] = 1, 2, 4, 8 }
local LEVEL_OF = {}
for i, id in ipairs(LEVELS) do LEVEL_OF[id] = i end

-- Titanium comes from Nordic Ores. Without it diamonds take its place, so the largest chest and upgrade can still be made.
if not tnx.mods.is_loaded("nordic_ores") then
    for id, diamonds in pairs({ titanium_chest = 4, storage_upgrade_titanium = 2 }) do
        local from = id == "titanium_chest" and "steel_chest" or "storage_upgrade_steel"
        tnx.replace_recipe({ id = P .. id, type = "shapeless", station = "base:workbench", result = { item = P .. id, count = 1 },
                             ingredients = { { item = P .. from, count = 1 }, { item = "base:diamond", count = diamonds } } })
    end
end

tnx.register_component_type({ id = M.UPGRADE, fields = { level = { type = "integer", unit = "1", min = 0, max = #LEVELS, default = 0 } } })
local chests = { P .. "crate", P .. "storage_controller", P .. "steel_chest", P .. "titanium_chest" }
for id, s in pairs(STORES) do
    local room = s.kinds * s.each
    tnx.register_grid_node({ block = id, resource = "tnx:items", role = "storage", rate = 32, rotates = true, capacity = room, slots = s.kinds,
                             slot_capacity = s.each, gather = true, contents_view = true, ranges = { capacity = { min = room, max = room * FACTOR[#LEVELS] } } })
    for _, turn in ipairs(TURNS) do
        tnx.set_components(id .. turn, { components = { [M.UPGRADE] = {} } })
        chests[#chests + 1] = id .. turn
    end
end
-- One block that is a chest for every storage in its network (`access`). Not in tnx:chest: whoever counts chests would count twice.
tnx.register_grid_node({ block = M.CONTROLLER, resource = "tnx:items", role = "conductor", rate = 64, access = "network" })
tnx.add_to_tag("tnx:chest", chests) -- the NPCs of other addons fetch from these as from any chest

local function say(player, key, args) tnx.players.message(player, TEXT .. key, args) end
-- `quiet` for the repeats while a hit is held.
local function may(player, e, quiet)
    if (e.frame or 0) ~= 0 then return false end
    if quiet then return tnx.areas.can("player:" .. player, "use", { x = e.x, y = e.y, z = e.z }).allowed end
    return network.may_use(player, e)
end

local sizes = {} -- item -> how many in a stack
tnx.on("world_started", function()
    for _, i in ipairs(tnx.items.list({ max = 65536 })) do sizes[i.id] = i.stack end
end)
function M.stack(item) return math.max(1, sizes[item] or 64) end

-- Moves up to a whole slot of the player's bag into the storage at pos. Gives how many went in.
local function put_slot(player, pos, slot, s)
    local r = tnx.containers.insert(pos.x, pos.y, pos.z, s.item, s.count, { data = s.data, as = "player:" .. player })
    if not r.ok or r.moved < 1 then return 0 end
    return tnx.inventory.take_slot(player, slot, r.moved)
end

-- What a right-click does: the stack in the hand goes in, or with an empty hand everything in the bag the storage already has.
function M.put(player, pos)
    local bag = tnx.inventory.list(player)
    if not bag then return end
    local hand = bag.slots[bag.selected]
    if hand then
        if put_slot(player, pos, bag.selected, hand) == 0 then say(player, "full") end
        return
    end
    M.put_known(player, pos)
end
function M.put_known(player, pos)
    local bag = tnx.inventory.list(player)
    if not bag then return end
    local has = tnx.containers.list(pos.x, pos.y, pos.z).items or {}
    for i = 1, bag.size do
        local s = bag.slots[i]
        if s and not s.data and has[s.item] then put_slot(player, pos, i, s) end
    end
end

-- Takes up to n of a kind (its key) out to the player.
function M.take(player, pos, key, n)
    local got = tnx.transport.extract(pos.x, pos.y, pos.z, key, n)
    if got < 1 then return end
    local s = tnx.items.split_key(key)
    tnx.inventory.give(player, s.item, math.floor(got), s.data)
end

local function level(pos) return (tnx.components.get_block(pos.x, pos.y, pos.z, M.UPGRADE) or {}).level or 0 end

local function upgrade(player, pos, store, new)
    local old = level(pos)
    if new == old then return say(player, "has_upgrade") end
    if new < old then -- everything must still fit
        for _, s in ipairs((tnx.transport.contents(pos.x, pos.y, pos.z) or {}).stacks or {}) do
            if s.count > store.each * FACTOR[new] then return say(player, "too_full") end
        end
    end
    local bag = tnx.inventory.list(player)
    local hand = bag and bag.slots[bag.selected]
    if not hand or hand.item ~= LEVELS[new] or tnx.inventory.take_slot(player, bag.selected, 1) < 1 then return end
    tnx.grid.set(pos.x, pos.y, pos.z, { capacity = store.kinds * store.each * FACTOR[new] })
    tnx.components.set_block(pos.x, pos.y, pos.z, M.UPGRADE, { level = new })
    if old > 0 then tnx.inventory.give(player, LEVELS[old], 1) end
    say(player, "upgraded", { n = store.each * FACTOR[new] })
end

tnx.on("block_used", function(e)
    local store = STORES[network.base_id(e.block)]
    if not (store or e.block == M.CONTROLLER) or not may(e.player, e) then return end
    if store and LEVEL_OF[e.item] then upgrade(e.player, e, store, LEVEL_OF[e.item]) else M.put(e.player, e) end
end)

-- The place on the front that was hit: u from the left, v from the bottom. One, two (over each other) or four kinds.
local function place(kinds, u, v)
    local row = v >= 0.5 and 0 or 1
    return kinds == 1 and 0 or kinds == 2 and row or row * 2 + (u >= 0.5 and 1 or 0)
end
tnx.on("block_hit", function(e)
    local store = STORES[network.base_id(e.block)]
    if not store or not may(e.player, e, e.again) then return end
    local c = tnx.components.get_block(e.x, e.y, e.z, "tnx:grid_contents") or {}
    local key = c["i" .. place(store.kinds, e.u, e.v)]
    if key and key ~= "" then M.take(e.player, e, key, e.again and M.stack(tnx.items.split_key(key).item) or 1) end
end)

-- Breaking one: what is in it falls out, but never more stacks than can lie on the ground, and not while an order takes from it.
tnx.on("before_block_change", function(e)
    local base = network.base_id(e.old)
    if not (STORES[base] or base == P .. "crate") or network.base_id(e.new) == base or (e.frame or 0) ~= 0 then return end
    local c = tnx.transport.contents(e.x, e.y, e.z) or {}
    if next(c.reserved or {}) then return { cancel = true, reason = TEXT .. "in_use" } end
    local n = 0
    for _, s in ipairs(c.stacks or {}) do n = n + math.ceil(s.count / M.stack(s.item)) end
    if n > M.MAX_SPILL then return { cancel = true, reason = TEXT .. "too_much" } end
    local function drop(item, count, data) tnx.drops.spawn(item, count, e.x + 0.5, e.y + 0.5, e.z + 0.5, { data = data }) end
    for _, s in ipairs(c.stacks or {}) do
        local left = math.floor(tnx.transport.extract(e.x, e.y, e.z, s.key, s.count))
        while left > 0 do
            local k = math.min(left, M.stack(s.item))
            drop(s.item, k, s.data)
            left = left - k
        end
    end
    local up = STORES[base] and level(e) or 0
    if up > 0 then
        tnx.components.set_block(e.x, e.y, e.z, M.UPGRADE, { level = 0 }) -- never twice, should another addon stop the change
        drop(LEVELS[up], 1)
    end
end)

return M
