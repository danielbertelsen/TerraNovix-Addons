-- What hangs together with a block in tnx:items. The engine moves the things; the order terminal only needs to know which blocks
-- it can draw from and which ones the player can route to (grid.members, core 848).
local M = { DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } }
local P = "nordic_logistics:"

function M.base_id(block) return (tostring(block):gsub("_r[nesw]$", "")) end

-- The storages and valves around pos: { { x, y, z, block, role, priority } }. upstream = true: only those that can send to pos.
function M.scan(pos, upstream)
    local found = {}
    for _, n in ipairs(tnx.grid.members(pos.x, pos.y, pos.z, { reach = upstream and "upstream" or "connected", max = 16384 })) do
        if n.resource == "tnx:items" and (n.role == "storage" or n.role == "valve") then found[#found + 1] = n end
    end
    return found
end

-- Whether a machine at x, y, z stands next to a pipe that can send to pos.
function M.neighbours(pos)
    local pipes = {}
    for _, n in ipairs(tnx.grid.members(pos.x, pos.y, pos.z, { reach = "upstream", max = 16384 })) do
        if n.resource == "tnx:items" then pipes[n.x .. "," .. n.y .. "," .. n.z] = true end
    end
    return function(x, y, z)
        for _, d in ipairs(M.DIRS) do
            if pipes[(x + d[1]) .. "," .. (y + d[2]) .. "," .. (z + d[3])] then return true end
        end
        return false
    end
end

-- What the storages hold that is free to order: { { key, item, data, count, from = { { x, y, z, n } } } }, by item id.
-- An inserter is left out: what it holds is on its way into a chest.
function M.stock(nodes)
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
    return list, by
end

return M
