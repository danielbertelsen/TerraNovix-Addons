require("colors")
require("strip")
require("barn_gate")
require("crafts")
require("signs")

local window = "nordic_building_blocks:framed_window"
local muntin = "base:stick"
local sill = "base:spruce_planks_slab"

local upgrades = {
    [window] = {
        [muntin] = window .. "_muntins",
        [sill] = window .. "_sill",
    },
    [window .. "_muntins"] = { [sill] = window .. "_complete" },
    [window .. "_sill"] = { [muntin] = window .. "_complete" },
    [window .. "_complete"] = {},
}

local pendingCells = {}
local pendingPlayers = {}

local function cellKey(pos)
    return string.format("%d:%d:%d:%d", pos.frame or 0, pos.x, pos.y, pos.z)
end

tnx.on("before_item_use", function(event)
    if not event.has_target or (event.item ~= muntin and event.item ~= sill) then
        return
    end
    local pos = { x = event.x, y = event.y, z = event.z, frame = event.frame }
    local current = tnx.world.get_block(pos)
    if current == nil then
        return
    end
    -- Turned windows end in _rw, _rn or _re: look up the plain id and keep the turn.
    local turn = current:match("_r[wne]$") or ""
    local variants = upgrades[current:sub(1, #current - #turn)]
    if variants == nil then
        return
    end

    local nextWindow = variants[event.item] and variants[event.item] .. turn
    local key = cellKey(pos)
    if nextWindow == nil or pendingPlayers[event.player] or pendingCells[key] then
        return false
    end
    local player = "player:" .. event.player
    if not tnx.areas.can(player, "build", pos).allowed or not tnx.areas.can(player, "use", pos).allowed then
        return false
    end
    if tnx.inventory.count(event.player, event.item) < 1 then
        return false
    end

    if tnx.world.set_block(pos, nextWindow) then
        local timer = tnx.timers.after(0.6, "window_upgrade", { cell = key, player = event.player })
        pendingCells[key] = { old = current, new = nextWindow, player = event.player, item = event.item }
        pendingPlayers[event.player] = timer
    end
    return false
end)

tnx.on("before_block_change", function(event)
    local pending = pendingCells[cellKey(event)]
    if pending and event.player == 0 and event.new == pending.new then
        if event.old ~= pending.old or tnx.inventory.count(pending.player, pending.item) < 1 then
            return false
        end
    end
end)

tnx.on("block_changed", function(event)
    local key = cellKey(event)
    local pending = pendingCells[key]
    if pending and event.player == 0 and event.old == pending.old and event.new == pending.new then
        pendingCells[key] = nil
        tnx.inventory.take(pending.player, pending.item, 1)
    end
end, { blocks = { "nordic_building_blocks:*" } })

tnx.on("timer", function(event)
    if event.name == "window_upgrade" and pendingPlayers[event.data.player] == event.id then
        pendingPlayers[event.data.player] = nil
        local pending = pendingCells[event.data.cell]
        if pending and pending.player == event.data.player then
            pendingCells[event.data.cell] = nil
        end
    end
end)
