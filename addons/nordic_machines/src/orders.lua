-- Orders: which parts other addons ask for, and what that pulls in.
-- Pure logic (no tnx calls), so it can be tested on its own. The same rules are proposed for the core
-- (docs/API-forslag.md): an ordered part also orders every part in its recipe, all the way down.
local M = {}

-- parts: catalog.parts. orders: list of { mod = "nordic_ores", items = { "nordic_machines:machine_casing_t1", ... } }.
-- Returns { ordered = { [id] = true }, by = { [id] = { mod, ... } }, unknown = { { mod, item } }, count, total }.
function M.resolve(parts, orders)
    local index = {}
    for _, part in ipairs(parts) do index[part.id] = part end
    local ordered, by, unknown = {}, {}, {}

    local function add(id, mod)
        local list = by[id]
        if not list then
            list = {}
            by[id] = list
        end
        for _, m in ipairs(list) do
            if m == mod then return false end
        end
        list[#list + 1] = mod
        return true
    end

    local function pull(id, mod)
        if not add(id, mod) then return end
        ordered[id] = true
        local inputs = {}
        for input in pairs(index[id].inputs) do
            if index[input] then inputs[#inputs + 1] = input end
        end
        table.sort(inputs) -- stable order, so `by` lists come out the same every time
        for _, input in ipairs(inputs) do pull(input, mod) end
    end

    for _, order in ipairs(orders) do
        for _, id in ipairs(order.items or {}) do
            if index[id] then
                pull(id, order.mod)
            else
                unknown[#unknown + 1] = { mod = order.mod, item = id }
            end
        end
    end
    local count = 0
    for _ in pairs(ordered) do count = count + 1 end
    return { ordered = ordered, by = by, unknown = unknown, count = count, total = #parts }
end

-- The parts that would be hidden: in the catalog, but nobody ordered them.
function M.hidden(parts, result)
    local out = {}
    for _, part in ipairs(parts) do
        if not result.ordered[part.id] then out[#out + 1] = part.id end
    end
    return out
end

return M
