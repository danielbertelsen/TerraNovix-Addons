-- A network: the halls that hang together through panels and cables, and the terminals, ports and assemblers on them. Looked over every second.
-- All things lie in the disk racks (the engine keeps and saves them); here they are only counted, put in and taken out.
local rules = require("rules")
local racks = require("racks")
local hall = require("hall")
local M = { at = {}, all = {} } -- at[key of a block] = its network

-- net = { x, y, z (a controller), halls, ends = { [block] = { pos } }, racks = { pos }, on, jobs, speed, tier }
local function build(h)
    local net = { x = h.x, y = h.y, z = h.z, halls = {}, ends = {}, racks = {}, on = false, jobs = 0, speed = 0, tier = 0 }
    local function add(pos, block)
        local k = rules.key(pos)
        M.at[k] = net
        net.ends[block] = net.ends[block] or {}
        table.insert(net.ends[block], { x = pos.x, y = pos.y, z = pos.z })
        net.halls[#net.halls + 1] = block == hall.CTRL and hall.halls[k] or nil
    end
    add(h, hall.CTRL)
    for _, m in ipairs(tnx.grid.members(h.x, h.y, h.z, { role = "consumer", max = 16384 })) do
        if m.resource == rules.DATA then add(m, rules.base_id(m.block)) end
    end
    for _, m in ipairs(tnx.grid.members(h.x, h.y, h.z, { role = "storage", max = 16384 })) do net.racks[#net.racks + 1] = m end
    return net
end

-- What the halls give now: whether any of them runs, and the jobs, the speed and the best tier of those that do.
local function sum_up(net)
    net.on, net.jobs, net.speed, net.tier = false, 0, 0, 0
    for _, o in ipairs(net.halls) do
        if o.on then
            net.on, net.jobs, net.tier = true, net.jobs + o.jobs, math.max(net.tier, o.tier)
            net.speed = net.speed + o.speed * o.jobs * o.share
        end
    end
    net.speed = net.jobs > 0 and net.speed / net.jobs or 0
end

-- The way through a large hall is walked when something in it changed, or every fifth second (what was loaded meanwhile).
-- Twice after a change: the grid itself joins what is new a step later.
local age, again = 5, 0
local function changed() age, again = 5, 1 end
hall.changed[#hall.changed + 1] = changed
tnx.on("block_changed", function(e) if e.old:sub(1, #rules.P) == rules.P or e.new:sub(1, #rules.P) == rules.P then changed() end end)
function M.refresh(dt)
    age = age + dt
    if age < 5 then
        for _, net in ipairs(M.all) do sum_up(net) end
        return
    end
    age, again = again > 0 and 5 or 0, again - 1
    M.at, M.all = {}, {}
    local order = {}
    for k in pairs(hall.halls) do order[#order + 1] = k end
    table.sort(order)
    for _, k in ipairs(order) do
        if not M.at[k] then
            M.all[#M.all + 1] = build(hall.halls[k])
            sum_up(M.all[#M.all])
        end
    end
end
rules.every(1, M.refresh)
tnx.on("world_stopping", function() M.at, M.all, age = {}, {}, 5 end)

function M.of(pos) return M.at[rules.key(pos)] end

-- Everything in the racks that answer: { { key, item, data, count } } and the same by key. Asked rack by rack: seven times as fast as the list of the
-- whole network as one chest, when there are thousands of kinds.
function M.stock(net)
    local all, by = {}, {}
    for _, h in ipairs(net.on and net.halls or {}) do
        for _, d in ipairs(h.on and h.disks or {}) do
            for _, s in ipairs(d.on and racks.held(d) or {}) do
                local e = by[s.key]
                if not e then
                    e = { key = s.key, item = s.item, data = s.data, count = 0 }
                    by[s.key], all[#all + 1] = e, e
                end
                e.count = e.count + s.count
            end
        end
    end
    for _, e in ipairs(all) do e.count = math.floor(e.count + 0.0001) end
    return all, by
end

function M.has(net, key) return select(2, M.stock(net))[key] ~= nil end

-- Takes up to n of a kind (its key). Gives how many came out.
function M.take(net, key, n)
    local got = 0
    for _, r in ipairs(net.on and net.racks or {}) do
        if got >= n then break end
        got = got + math.floor(tnx.transport.extract(r.x, r.y, r.z, key, n - got) + 0.0001)
    end
    return got
end

-- Puts in up to n. Gives how many there was room for.
function M.put(net, item, n, data)
    local done = 0
    while net.on and done < n do
        local r = tnx.containers.insert(net.x, net.y, net.z, item, math.min(9999, n - done), { data = data, as = rules.land(net) })
        if not r.ok or r.moved < 1 then break end
        done = done + r.moved
    end
    return done
end

-- Moves what is in one rack to the others. Gives how many things were left.
function racks.move_out(pos)
    local net, left = nil, 0
    for _, n in ipairs(M.all) do for _, r in ipairs(n.racks) do if rules.same(r, pos) then net = n end end end
    local stacks, sum = racks.held(pos)
    if not net then return sum end
    for _, s in ipairs(stacks) do
        local todo = math.floor(s.count)
        for _, r in ipairs(net.racks) do
            if todo > 0 and not rules.same(r, pos) then
                local put = math.floor(tnx.transport.insert(r.x, r.y, r.z, s.key, todo))
                if put > 0 then tnx.transport.extract(pos.x, pos.y, pos.z, s.key, put) end
                todo = todo - put
            end
        end
        left = left + todo
    end
    return left
end

return M
