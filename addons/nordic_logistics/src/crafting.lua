-- Autocrafting: the terminal asks for a thing, the core works out every step on the way (tnx.recipes.plan), and the benches on the network
-- make them. Nothing jumps: ingredients, half-made things and the result travel through the pipes, storage to bench to bench to terminal.
--
-- A job is saved with the world until all of it has come out. Its steps each have a bench, and keep count of the things themselves:
--   expect = on the way to the bench, have = lying at the bench, made = comes later from an earlier step, out = made and not sent yet.
-- The places of the bench are only a doorstep, emptied twice a second, so a big order never fills them and two orders never block each other.
local network = require("network")
local orders = require("orders")
local bench = require("bench")
local M = { MAX_JOBS = 64, STEP = 0.5, FETCH_EVERY = 6, RETURN_EVERY = 8, MIN_TIME = 0.5 }

-- Saved as "crafting" = { next, back } and one key per job ("job12"), because a value has a size limit.
local state
local function data()
    if not state then
        state = tnx.data.get("crafting") or {}
        state.next, state.back, state.jobs = state.next or 1, state.back or {}, {}
        for _, k in ipairs(tnx.data.keys()) do
            if k:match("^job%d+$") then table.insert(state.jobs, tnx.data.get(k)) end
        end
        table.sort(state.jobs, function(a, b) return a.id < b.id end)
    end
    return state
end

-- What has changed since the last save: the jobs, and HEAD for the rest. `at_work` is the job that things are moved for right now.
local HEAD = {}
local changed, at_work = {}, HEAD
local function put(bag, item, n) -- a bag is { [id] = amount } without zeroes
    if n == 0 then return end
    local left = (bag[item] or 0) + n
    bag[item], changed[at_work] = left > 0.0001 and left or nil, true
end
local function save()
    if changed[HEAD] then tnx.data.set("crafting", { next = state.next, back = state.back }) end
    for _, j in ipairs(state.jobs) do if changed[j] then tnx.data.set("job" .. j.id, j) end end
    changed, at_work = {}, HEAD
end
local function key(p) return p.x .. "," .. p.y .. "," .. p.z end
local function same(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
local function order_name(job, i) return "craft " .. job.id .. "." .. i end

-- ---- Asking for things ---------------------------------------------------------------------------------------------------------

-- The benches that can send to the terminal, by what they know: { [recipe] = { { x, y, z, machine } } }, and the things they make.
function M.recipes(t)
    local benches = network.machines(t, bench.BLOCK)
    if benches.by then return benches.by, benches.makes end
    local by, makes = {}, {}
    for _, b in ipairs(benches) do
        for _, k in ipairs(bench.learned(b)) do
            by[k.recipe] = by[k.recipe] or {}
            table.insert(by[k.recipe], { x = b.x, y = b.y, z = b.z, machine = k.machine })
            makes[k.item] = true
        end
    end
    benches.by, benches.makes = by, makes
    return by, makes
end

-- What the storages have that no order has asked for already (an order holds only what it sends right now).
local function stock_of(t)
    local _, by = network.stock(network.scan(t, true))
    local stock, sending = {}, {}
    for k, e in pairs(by) do if not e.data then stock[k] = e.count end end
    for _, tr in ipairs(tnx.transport.transfers()) do sending[tr.id] = tr.amount - tr.moved end
    for _, o in ipairs(tnx.transport.orders()) do
        for item, n in pairs(o.items) do
            local left = n - (o.moved[item] or 0)
            for _, id in ipairs(o.transfers) do left = left - (sending[id] or 0) end
            if stock[item] and left > 0 then stock[item] = math.max(0, stock[item] - left) end
        end
    end
    return stock
end

-- What it takes to make `count` of an item: the plan from the core, or nil when no bench knows how. Also gives the benches by recipe.
-- `taken`: how many of the item itself the same order fetches from the storages, so they are not used to make it.
function M.plan(t, item, count, taken)
    local by, makes = M.recipes(t)
    if not makes[item] then return end
    local list = {}
    for id in pairs(by) do list[#list + 1] = id end
    local stock = stock_of(t)
    stock[item] = math.max(0, (stock[item] or 0) - (taken or 0))
    return tnx.recipes.plan({ item = item, count = count, stock = stock, recipes = list }), by
end

-- Starts making things for a terminal. Gives false when something is missing.
function M.start(t, item, count, name, taken, who)
    local d = data()
    if #d.jobs >= M.MAX_JOBS then return false end
    local plan, by = M.plan(t, item, count, taken)
    if not plan or not plan.ok or #plan.steps == 0 then return false end
    local busy = {}
    for _, j in ipairs(d.jobs) do
        for _, s in ipairs(j.steps) do busy[key(s)] = (busy[key(s)] or 0) + s.left end
    end
    local job = { id = d.next, x = t.x, y = t.y, z = t.z, item = item, count = count, due = count, name = name, by = who, steps = {} }
    local stock = plan.used
    for i, p in ipairs(plan.steps) do
        local b
        for _, o in ipairs(by[p.recipe]) do -- the bench with the least to do
            if not b or (busy[key(o)] or 0) < (busy[key(b)] or 0) then b = o end
        end
        busy[key(b)] = (busy[key(b)] or 0) + p.runs
        local s = { recipe = p.recipe, x = b.x, y = b.y, z = b.z, runs = p.runs, left = p.runs, time = math.max(M.MIN_TIME, p.time or 0), work = 0,
                    parts = p.parts, gives = p.gives, expect = {}, have = {}, made = {}, out = {} }
        if b.machine ~= "" then s.machine, s.await, s.feed = b.machine, {}, {} end
        for id, n in pairs(p.gives) do if s.await then s.await[id] = n end end
        for _, part in ipairs(p.parts) do
            for id, n in pairs(part.items) do -- from the storages first, the rest from the steps before this one
                local own = math.min(n, stock[id] or 0)
                stock[id] = (stock[id] or 0) - own
                put(s.expect, id, own)
                put(s.made, id, n - own)
            end
        end
        job.steps[i] = s
    end
    if not tnx.data.set("job" .. job.id, job).ok then return false end -- too big to be saved
    d.next = d.next + 1
    d.jobs[#d.jobs + 1] = job
    changed[HEAD], changed[job] = true, true
    M.fetch(job)
    save()
    return true
end

function M.jobs(t)
    local list = {}
    for _, j in ipairs(data().jobs) do if same(j, t) then list[#list + 1] = j end end
    return list
end

-- What the terminal waits for from the benches: { [item] = amount }.
function orders.being_made(t)
    local coming = {}
    for _, j in ipairs(M.jobs(t)) do put(coming, j.item, j.due) end
    for _, tr in ipairs(tnx.transport.transfers()) do
        if same(tr.to, t) and tnx.world.get_block(tr.from.x, tr.from.y, tr.from.z) == bench.BLOCK then put(coming, tr.item, tr.amount - tr.moved) end
    end
    return coming
end
function orders.make(t, item, count) return M.start(t, item, count, "keep") end

-- ---- The work ------------------------------------------------------------------------------------------------------------------

-- Orders from the storages what a job waits for and nothing is bringing: at the start, and again if something was lost or used by others.
function M.fetch(job, live)
    job.lacks = nil
    local by
    for i, s in ipairs(job.steps) do
        for item, n in pairs(s.expect) do
            if not (live and (live[order_name(job, i) .. item] or live[key(s) .. item])) then
                by = by or select(2, network.stock(network.scan(job, true)))
                if orders.order(s, by[item], math.floor(n), order_name(job, i)) == 0 then job.lacks = item end
            end
        end
    end
end

-- Whether it is this one's turn in a round: what is done now and then is spread over the rounds, so no single tick does it for everyone.
local round = 0
local function turn(i, every) return (round + i) % every == 0 end

-- What is under way now: orders by name and item, other transfers by where they go and item. Orders that found nothing are taken away
-- when it is their job's turn to fetch.
local function under_way()
    local live, of_order = {}, {}
    for _, o in ipairs(tnx.transport.orders()) do
        local id = tonumber((o.name or ""):match("^craft (%d+)%."))
        if id then
            if turn(id, M.FETCH_EVERY) and o.state == "waiting" and o.reason == "no_stock" then tnx.transport.cancel_order(o.id)
            else live[o.name .. next(o.items)] = true end
        end
        for _, id in ipairs(o.transfers) do of_order[id] = true end
    end
    for _, tr in ipairs(tnx.transport.transfers()) do if not of_order[tr.id] then live[key(tr.to) .. tr.item] = true end end
    return live
end

-- The pipes carry only so much a second. While one load of a thing waits for its turn between two blocks, the next ones are kept in the
-- books and go together later: else a full network gets a longer queue every second.
local queue -- what waits, found once a round; nil = not looked yet
local function way(from, to, item) return key(from) .. ">" .. key(to) .. item end
local function waits(from, to, item)
    if not queue then
        queue = {}
        for _, tr in ipairs(tnx.transport.transfers()) do
            if (tr.sent or tr.moved) < tr.amount then queue[way(tr.from, tr.to, tr.item)] = true end
        end
    end
    return queue[way(from, to, item)]
end

-- Sends things that lie at a bench through the pipes. Gives how many went.
local function send(from, to, item, n)
    if n <= 0 or waits(from, to, item) then return 0 end
    local at = tnx.machines.insert(from.x, from.y, from.z, item, n)
    if at <= 0 then return 0 end
    local r = tnx.transport.send({ from = { from.x, from.y, from.z }, to = { to.x, to.y, to.z }, id = item, amount = at, travel = orders.TRAVEL })
    if r.ok then return at end
    tnx.machines.extract(from.x, from.y, from.z, item, at)
    return 0
end

local function leave(p, item, n) -- nobody needs this any more: it goes back to a storage
    if n <= 0 then return end
    table.insert(data().back, { x = p.x, y = p.y, z = p.z, item = item, n = n })
    changed[HEAD] = true
end

-- Takes in what has come to a bench, for the steps that wait for it.
local function receive(b, steps, job_of)
    local c = tnx.transport.contents(b.x, b.y, b.z)
    for _, st in ipairs(c and c.stacks or {}) do
        local n = math.floor(st.count - (c.reserved[st.key] or 0))
        if n > 0 then n = tnx.transport.extract(b.x, b.y, b.z, st.key, n) end
        for _, s in ipairs(n > 0 and steps or {}) do
            local k = math.min(n, s.expect[st.key] or 0)
            at_work = job_of[s]
            put(s.expect, st.key, -k)
            put(s.have, st.key, k)
            n = n - k
        end
        leave(b, st.key, n)
    end
end

-- Takes the ingredients of one round (or, with `look`, only says whether they are there).
local function take_round(s, look)
    if s.left == 0 then return false end
    local took, by = {}, {}
    for _, p in ipairs(s.parts) do
        local need = p.count
        for item, left in pairs(p.items) do
            local n = math.min(need, left, (s.have[item] or 0) - (by[item] or 0))
            if n > 0 then
                need, by[item] = need - n, (by[item] or 0) + n
                took[#took + 1] = { p, item, n }
            end
        end
        if need > 0.0001 then return false end
    end
    if look then return true end
    for _, x in ipairs(took) do
        put(x[1].items, x[2], -x[3])
        put(s.have, x[2], -x[3])
        if s.feed then put(s.feed, x[2], x[3]) end
    end
    s.left = s.left - 1
    return true
end

local function work_by_hand(s, dt)
    s.work = s.work + dt
    while s.work >= s.time and take_round(s) do
        s.work = s.work - s.time
        for item, n in pairs(s.gives) do put(s.out, item, n / s.runs) end
    end
    if s.left == 0 then s.work = 0 end
end

-- The machine beside the bench does the work: hand over the ingredients and take what it has finished.
local function work_by_machine(job, s)
    local m
    for _, x in ipairs(bench.beside(s)) do if x.machine == s.machine then m = x end end
    if not m then job.lacks = s.machine; return end
    local furnace, as = s.machine == bench.FURNACE, network.land(s)
    for _ = 1, 16 do
        if not next(s.feed) and not take_round(s) then break end
        for item, n in pairs(s.feed) do
            put(s.feed, item, -(furnace and tnx.containers.insert(m.x, m.y, m.z, item, n, { slot = 1, as = as }).moved or not furnace and tnx.machines.insert(m.x, m.y, m.z, item, n) or 0))
        end
        if next(s.feed) then break end
    end
    if s.left == s.runs then return end -- nothing of ours in it yet
    for item, n in pairs(s.await) do
        local got = furnace and tnx.containers.extract(m.x, m.y, m.z, item, n, { slot = 3, as = as }).moved or not furnace and tnx.machines.extract(m.x, m.y, m.z, item, n) or 0
        put(s.await, item, -got)
        put(s.out, item, got)
    end
end

-- Sends what a step has made: to the later steps that need it, then to the terminal; the rest goes back to a storage.
local function ship(job, s)
    for item, n in pairs(s.out) do
        n = math.floor(n + 0.0001)
        local wanted = false
        for _, l in ipairs(job.steps) do
            local k = math.min(n, l.made[item] or 0)
            if k > 0 then
                if same(l, s) then put(l.have, item, k)
                else
                    k = send(s, l, item, k)
                    put(l.expect, item, k)
                end
                put(l.made, item, -k)
                put(s.out, item, -k)
                n = n - k
            end
            wanted = wanted or l.made[item] ~= nil
        end
        if item == job.item and job.due > 0 and n > 0 and not wanted then
            local k = send(s, job, item, math.min(n, job.due))
            job.due = job.due - k
            put(s.out, item, -k)
            n = n - k
        end
        if n > 0 and not wanted and (item ~= job.item or job.due == 0) then
            leave(s, item, n)
            put(s.out, item, -n)
        end
    end
end

local function is_done(job)
    if job.due > 0 then return false end
    for _, s in ipairs(job.steps) do
        if s.left > 0 or next(s.expect) or next(s.out) or next(s.feed or {}) or next(s.await or {}) then return false end
    end
    return true
end

local function remove(job)
    local d = data()
    for i = #d.jobs, 1, -1 do if d.jobs[i] == job then table.remove(d.jobs, i) end end
    tnx.data.remove("job" .. job.id)
    changed[HEAD] = true
    for _, s in ipairs(job.steps) do
        for _, bag in ipairs({ s.have, s.out, s.feed or {} }) do
            for item, n in pairs(bag) do leave(s, item, math.floor(n + 0.0001)) end
        end
    end
end

-- Stops a job. What has been made or fetched goes back to a storage.
function M.cancel(id)
    for _, job in ipairs(data().jobs) do
        if job.id == id then
            for _, o in ipairs(tnx.transport.orders()) do
                if (o.name or ""):find("craft " .. id .. ".", 1, true) == 1 then tnx.transport.cancel_order(o.id) end
            end
            remove(job)
            save()
            return
        end
    end
end

-- Things nobody needs: to a storage on the network with room for them. They wait at the bench until there is one.
local function bring_back()
    local d, nodes, left = data(), {}, {}
    for _, b in ipairs(d.back) do
        nodes[key(b)] = nodes[key(b)] or network.scan(b)
        for _, n in ipairs(nodes[key(b)]) do
            local id = network.base_id(n.block)
            if b.n > 0 and n.role == "storage" and id ~= "nordic_logistics:inserter" and id ~= "nordic_logistics:extractor" then b.n = b.n - send(b, n, b.item, b.n) end
        end
        if b.n > 0 then left[#left + 1] = b end
    end
    if #d.back > 0 then d.back, changed[HEAD] = left, true end
end

local elapsed = M.STEP / 2 -- between two steps of the network, so the two never land in the same tick
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < M.STEP then return end
    local dt, d = elapsed, data()
    elapsed, round, queue = 0, round + 1, nil
    local at, job_of = {}, {} -- the steps by bench, and the job of each
    for _, job in ipairs(d.jobs) do
        for _, s in ipairs(job.steps) do
            at[key(s)] = at[key(s)] or {}
            table.insert(at[key(s)], s)
            job_of[s] = job
        end
    end
    local here = {}
    for i, b in ipairs(tnx.machines.list(bench.BLOCK)) do
        here[key(b)] = true
        local steps, waits = at[key(b)] or {}, turn(i, M.RETURN_EVERY) -- what nobody waits for is found now and then
        for _, s in ipairs(steps) do waits = waits or next(s.expect) ~= nil end
        if waits then receive(b, steps, job_of) end
    end
    if #d.jobs == 0 and #d.back == 0 then return end
    local live
    for _, job in ipairs(d.jobs) do
        if turn(job.id, M.FETCH_EVERY) then
            live = live or under_way()
            M.fetch(job, live)
        end
    end
    local busy, done = {}, {}
    for _, job in ipairs(d.jobs) do
        at_work = job
        for _, s in ipairs(job.steps) do
            if here[key(s)] then
                if s.machine then work_by_machine(job, s)
                elseif not busy[key(s)] and take_round(s, true) then -- one thing at a time on a bench
                    busy[key(s)] = true
                    work_by_hand(s, dt)
                end
                ship(job, s)
            end
        end
        if is_done(job) then done[#done + 1] = job end
    end
    for _, job in ipairs(done) do remove(job) end
    if round % M.RETURN_EVERY == 0 then bring_back() end
    save()
end)

-- Without its bench or its terminal a job cannot go on. The things at the bench come out with it, the rest goes back to a storage.
tnx.on("before_machine_remove", function(e)
    if e.machine ~= bench.BLOCK and e.machine ~= orders.BLOCK then return end
    local d, stop = data(), {}
    for _, job in ipairs(d.jobs) do
        local hit = same(job, e)
        for _, s in ipairs(job.steps) do hit = hit or same(s, e) end
        if hit then stop[#stop + 1] = job.id end
    end
    for _, id in ipairs(stop) do M.cancel(id) end
    if e.machine ~= bench.BLOCK then return end
    local c = tnx.transport.contents(e.x, e.y, e.z)
    for _, s in ipairs(c and c.stacks or {}) do orders.give_back(e, s.item, tnx.machines.extract(e.x, e.y, e.z, s.key, s.count), s.data) end
    local left = {}
    for _, b in ipairs(d.back) do
        local t = tnx.items.split_key(b.item)
        if same(b, e) then orders.give_back(e, t.item, b.n, t.data) else left[#left + 1] = b end
    end
    d.back, changed[HEAD] = left, true
    save()
end)
tnx.on("world_stopping", function() state = nil end)

return M
