-- What hangs together with a block in tnx:items. The engine moves the things; the order terminal only needs to know which blocks
-- it can draw from and which ones the player can route to, and the API has no list of the blocks in a network, so this walks it.
local M = { MAX = 2048 } -- shortcut: a bigger network is only seen this far; needs a grid.members in the core to do better
local P = "nordic_logistics:"
local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
M.DIRS = DIRS

-- The way in to our one-way blocks, by the turn in the id (tnx:grid ports: in at the south side when it is not turned).
local ONE_WAY = { [P .. "belt"] = true, [P .. "belt_fast"] = true, [P .. "belt_rise"] = true, [P .. "sorter"] = true }
local IN = { [""] = { 0, 0, 1 }, _rn = { 0, 0, -1 }, _rw = { -1, 0, 0 }, _re = { 1, 0, 0 } }

function M.base_id(block) return (tostring(block):gsub("_r[nesw]$", "")) end

local function way(block)
    local base = M.base_id(block)
    if not ONE_WAY[base] then return nil end
    local i = IN[block:sub(#base + 1)]
    return { sorter = base == P .. "sorter", i = i, o = base == P .. "belt_rise" and { 0, 1, 0 } or { -i[1], -i[2], -i[3] } }
end

local function same(a, b, sign) return a[1] == sign * b[1] and a[2] == sign * b[2] and a[3] == sign * b[3] end

-- Can things go from the block with way b into the one with way a, when b stands in direction d from a?
local function flows(a, b, d)
    if b and not same(b.o, d, -1) then return false end
    if a and (a.sorter or not b) and not same(a.i, d, 1) then return false end -- a belt may join another from the side
    return true
end

-- The storages and valves around pos: { { x, y, z, block, role, priority } }. upstream = true: only those that can send to pos.
function M.scan(pos, upstream)
    local found, seen = {}, { [pos.x .. "," .. pos.y .. "," .. pos.z] = true }
    local queue, at = { { x = pos.x, y = pos.y, z = pos.z } }, 1
    while queue[at] and #queue < M.MAX do
        local a = queue[at]
        at = at + 1
        for _, d in ipairs(DIRS) do
            local x, y, z = a.x + d[1], a.y + d[2], a.z + d[3]
            local k = x .. "," .. y .. "," .. z
            local info = not seen[k] and tnx.grid.info(x, y, z)
            if info and info.resource == "tnx:items" then
                local block = tnx.world.get_block(x, y, z)
                local w = way(block)
                if not upstream or flows(a.way, w, d) then
                    seen[k] = true
                    local n = { x = x, y = y, z = z, block = block, role = info.role, priority = info.priority or 0, way = w }
                    queue[#queue + 1] = n
                    if info.role == "storage" or info.role == "valve" then found[#found + 1] = n end
                end
            end
        end
    end
    return found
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
