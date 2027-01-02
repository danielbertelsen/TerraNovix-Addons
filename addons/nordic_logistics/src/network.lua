-- What hangs together with a block in tnx:items. The engine moves the things; the order terminal only needs to know which blocks
-- it can draw from and which ones the player can route to (grid.members, core 848).
local M = { DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } }
local P = "nordic_logistics:"

function M.base_id(block) return (tostring(block):gsub("_r[nesw]$", "")) end

-- The right an area keeps from this player here, or nil. Both are asked: a colony guards `open`, not `use` (punkt 944).
function M.denied(player, pos)
    for _, right in ipairs({ "use", "open" }) do
        if not tnx.areas.can("player:" .. player, right, { x = pos.x, y = pos.y, z = pos.z }).allowed then return right end
    end
end

-- May this player use the block here? When an area says no, the player is told why (punkt 917).
function M.may_use(player, pos)
    local right = M.denied(player, pos)
    if right then tnx.players.message(player, "area.denied." .. right) end
    return not right
end

-- What a machine puts into or takes out of a chest or furnace, it does for whoever owns the land it stands on: an area shuts out
-- what has no name (punkt 944).
function M.land(pos)
    local area = tnx.areas.at({ x = pos.x, y = pos.y, z = pos.z })[1]
    return area and area.owner
end

-- Nothing moves between two ticks, so what was found in this one is found only once, however many windows and jobs ask.
local now, seen = 0, {}
local function once(kind, pos, find)
    local k = kind .. pos.x .. "," .. pos.y .. "," .. pos.z
    if not seen[k] then seen[k] = find() end
    return seen[k]
end
function M.forget() now, seen = now + 1, {} end
tnx.on("tick", M.forget)

-- The storages and valves around pos: { { x, y, z, block, role, priority } }. upstream = true: only those that can send to pos.
function M.scan(pos, upstream)
    local reach = upstream and "upstream" or "connected"
    return once(reach, pos, function()
        local found = {}
        for _, role in ipairs({ "storage", "valve" }) do
            for _, n in ipairs(tnx.grid.members(pos.x, pos.y, pos.z, { reach = reach, resource = "tnx:items", role = role, max = 16384 })) do found[#found + 1] = n end
        end
        return found
    end)
end

-- The machines of a type that stand next to a pipe that can send to pos: { { x, y, z } }.
function M.machines(pos, id)
    return once(id, pos, function()
        return tnx.grid.members(pos.x, pos.y, pos.z, { reach = "upstream", resource = "tnx:items", machines = id, max = 16384 })
    end)
end

-- What the storages hold that is free to order: { { key, item, data, count, from = { { x, y, z, n } } } }, by item id.
-- An inserter is left out: what it holds is on its way into a chest.
function M.stock(nodes)
    if nodes.at == now then return nodes.list, nodes.by end
    local by, list = {}, {}
    for _, n in ipairs(nodes) do
        local c = n.role == "storage" and M.base_id(n.block) ~= P .. "inserter" and tnx.transport.contents(n.x, n.y, n.z)
        for _, s in ipairs(c and c.stacks or {}) do
            local free = math.floor(s.count - (c.reserved[s.key] or 0))
            if free > 0 then
                local e = by[s.key]
                if not e then
                    e = { key = s.key, item = s.item or s.key, data = s.data, count = 0, from = {} }
                    by[s.key] = e
                    list[#list + 1] = e
                end
                e.count = e.count + free
                e.from[#e.from + 1] = { x = n.x, y = n.y, z = n.z, n = free }
            end
        end
    end
    for _, e in ipairs(list) do table.sort(e.from, function(a, b) return a.n > b.n end) end
    table.sort(list, function(a, b) return a.key < b.key end)
    nodes.at, nodes.list, nodes.by = now, list, by
    return list, by
end

return M
