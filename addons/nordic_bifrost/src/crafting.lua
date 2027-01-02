-- Autocrafting. The core works out every step (tnx.recipes.plan); a job takes what it needs out of the racks at once, keeps it in a bag of its
-- own while the assemblers work, and puts the result back. Nothing travels. The processors say how many jobs run at once and how fast.
--
-- A job is saved with the world until its bag is empty: { id, x, y, z (the hall it was asked from), item, count, player, have, steps, over }.
-- A step that needs a machine belongs to the assembler beside it: feed = taken for the machine and not in it yet, await = still to come out.
local rules = require("rules")
local hall = require("hall")
local nets = require("net")
local assembler = require("assembler")
local M = { MAX_JOBS = 64, STEP = 0.5, MIN_TIME = 0.5, MAX_ROUNDS = 512, done = {} }

-- One key per job ("job12"), because a saved value has a size limit.
local jobs, last, touched
local function all()
    if jobs then return jobs end
    jobs, last, touched = {}, 0, {}
    for _, k in ipairs(tnx.data.keys()) do if k:match("^job%d+$") then jobs[#jobs + 1] = tnx.data.get(k) end end
    table.sort(jobs, function(a, b) return a.id < b.id end)
    for _, j in ipairs(jobs) do last = math.max(last, j.id) end
    return jobs
end
tnx.on("world_stopping", function() jobs = nil end)
local function save()
    for j in pairs(touched) do tnx.data.set("job" .. j.id, j) end
    touched = {}
end
local function add(bag, item, n) -- a bag is { [id] = amount } without zeroes
    local left = (bag[item] or 0) + n
    bag[item] = left > 0.0001 and left or nil
end

-- What it takes to make `count` of an item, or nil when no assembler knows how. `taken`: how many of the item itself are fetched from the
-- racks at the same time, so they are not used to make it.
function M.plan(net, item, count, taken)
    local by, makes = assembler.recipes(net)
    if not makes[item] then return end
    local known, stock = {}, {}
    for id in pairs(by) do known[#known + 1] = id end
    for _, e in ipairs((nets.stock(net))) do if not e.data then stock[e.key] = e.count end end
    stock[item] = math.max(0, (stock[item] or 0) - (taken or 0))
    return tnx.recipes.plan({ item = item, count = count, stock = stock, recipes = known }), by
end

-- Starts a job. Gives false and why when it cannot; then nothing has been taken.
function M.start(net, item, count, player, taken)
    if #all() >= M.MAX_JOBS or net.jobs < 1 then return false, net.jobs < 1 and "no_processor" or "busy" end
    local plan, by = M.plan(net, item, count, taken)
    if not plan or not plan.ok or #plan.steps == 0 then return false, "plan_missing" end
    local job = { id = last + 1, x = net.x, y = net.y, z = net.z, item = item, count = count, player = player, have = {}, steps = {} }
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and p.name ~= "" then job.by = p.name end -- punkt 912: the terminal says who asked
    end
    local load = {}
    for _, j in ipairs(jobs) do for _, s in ipairs(j.steps) do if s.x then load[rules.key(s)] = (load[rules.key(s)] or 0) + s.left end end end
    for i, p in ipairs(plan.steps) do
        local s = { recipe = p.recipe, runs = p.runs, left = p.runs, time = math.max(M.MIN_TIME, p.time or 0), work = 0, parts = p.parts, gives = p.gives }
        local at -- the one beside a machine with the least to do; recipes without a machine go to whoever is free
        for _, b in ipairs(by[p.recipe]) do
            if b.machine ~= "" and (not at or (load[rules.key(b)] or 0) < (load[rules.key(at)] or 0)) then at = b end
        end
        if at then
            s.x, s.y, s.z, s.machine, s.feed, s.await = at.x, at.y, at.z, at.machine, {}, {}
            for id, n in pairs(p.gives) do s.await[id] = n end
            load[rules.key(at)] = (load[rules.key(at)] or 0) + p.runs
        end
        job.steps[i] = s
    end
    for id, n in pairs(plan.used) do job.have[id] = math.ceil(n) end
    if not tnx.data.set("job" .. job.id, job).ok then return false, "too_big" end
    for id, n in pairs(job.have) do job.have[id] = nets.take(net, id, n) end -- all of it is there: it was counted just now
    last, jobs[#jobs + 1], touched[job] = job.id, job, true
    save()
    return true
end

function M.jobs(net)
    local mine, home = {}, {}
    for _, h in ipairs(net.halls) do home[rules.key(h)] = true end
    for _, j in ipairs(all()) do if home[rules.key(j)] then mine[#mine + 1] = j end end
    return mine
end

-- Stops a job. What it has goes back to the racks (as soon as there is room).
function M.cancel(id)
    for _, j in ipairs(all()) do
        if j.id == id then
            for _, s in ipairs(j.steps) do for item, n in pairs(s.feed or {}) do add(j.have, item, n) end end
            j.steps, j.over, j.lacks, touched[j] = {}, true, nil, true
            save()
        end
    end
end

-- ---- The work ------------------------------------------------------------------------------------------------------------------

-- Takes the ingredients of one round out of the job's bag (or, with `look`, only says whether they are there).
local function take_round(job, s, look)
    if s.left == 0 then return false end
    local took, by = {}, {}
    for _, p in ipairs(s.parts) do
        local need = p.count
        for item, left in pairs(p.items) do
            local n = math.min(need, left, (job.have[item] or 0) - (by[item] or 0))
            if n > 0 then
                need, by[item] = need - n, (by[item] or 0) + n
                took[#took + 1] = { p, item, n }
            end
        end
        if need > 0.0001 then return false end
    end
    if look then return true end
    for _, t in ipairs(took) do
        add(t[1].items, t[2], -t[3])
        add(job.have, t[2], -t[3])
        if s.feed then add(s.feed, t[2], t[3]) end
    end
    s.left, touched[job] = s.left - 1, true
    return true
end

-- `time`: seconds of work the assemblers on this step have done since last time.
local function work(job, s, time)
    s.work = s.work + time
    local rounds = 0
    while s.work >= s.time and rounds < M.MAX_ROUNDS and take_round(job, s) do
        s.work, rounds = s.work - s.time, rounds + 1
        for item, n in pairs(s.gives) do add(job.have, item, n / s.runs) end
    end
    if s.left == 0 or s.work >= s.time then s.work = 0 end -- nothing is saved up while it waits for an earlier step
end

-- The machine beside the assembler does the work: hand over the ingredients and take what it has finished.
local function work_by_machine(job, s)
    local m
    for _, x in ipairs(assembler.beside(s)) do if x.machine == s.machine then m = x end end
    if not m then job.lacks = s.machine; return end
    local furnace, as = s.machine == assembler.FURNACE, rules.land(s)
    for _ = 1, 16 do
        if not next(s.feed) and not take_round(job, s) then break end
        for item, n in pairs(s.feed) do
            local put = furnace and tnx.containers.insert(m.x, m.y, m.z, item, n, { slot = 1, as = as }).moved or not furnace and tnx.machines.insert(m.x, m.y, m.z, item, n) or 0
            if put > 0 then
                add(s.feed, item, -put)
                touched[job] = true
            end
        end
        if next(s.feed) then break end
    end
    if s.left == s.runs then return end -- nothing of ours in it yet
    for item, n in pairs(s.await) do
        local got = furnace and tnx.containers.extract(m.x, m.y, m.z, item, n, { slot = 3, as = as }).moved or not furnace and tnx.machines.extract(m.x, m.y, m.z, item, n) or 0
        if got > 0 then
            add(s.await, item, -got)
            add(job.have, item, got)
            touched[job] = true
        end
    end
end

local function is_done(job)
    for _, s in ipairs(job.steps) do
        if s.left > 0 or next(s.feed or {}) or next(s.await or {}) then return false end
    end
    return true
end

-- Empties the bag into the racks. True when the job is over and nothing is left of it.
local function finish(net, job)
    if not job.over then
        job.over, touched[job] = true, true
        for _, fn in ipairs(M.done) do fn(net, job) end -- may take the result for the player
    end
    for item, n in pairs(job.have) do
        n = math.floor(n + 0.0001)
        local put = n > 0 and nets.put(net, item, n) or 0
        if put > 0 then touched[job] = true end
        job.have[item] = put < n and n - put or nil
    end
    job.lacks = next(job.have) and "room" or nil
    if job.lacks then return false end
    tnx.data.remove("job" .. job.id)
    touched[job] = nil
    return true
end

local function run(net, dt)
    local mine = M.jobs(net)
    for _, h in ipairs(net.halls) do h.busy, h.running = #mine > 0 and h.on, math.min(#mine, h.jobs) end
    if #mine == 0 or not net.on then return end
    local by = assembler.recipes(net)
    local steps, idle, share = {}, {}, {}
    for i, job in ipairs(mine) do
        job.waits = i > net.jobs and not job.over -- more jobs than the processors can take on
        if not job.waits and not job.over then
            job.lacks = nil
            for _, s in ipairs(job.steps) do
                if s.machine then work_by_machine(job, s)
                elseif not by[s.recipe] then if s.left > 0 then job.lacks = s.recipe end
                elseif take_round(job, s, true) then steps[#steps + 1] = { job, s } end
            end
        end
    end
    for _, b in ipairs(net.ends[assembler.BLOCK] or {}) do idle[rules.key(b)] = true end
    local given = true
    while given do -- one free assembler to each step in turn, until nobody can use another
        given = false
        for _, t in ipairs(steps) do
            for _, b in ipairs(by[t[2].recipe]) do
                if b.machine == "" and idle[rules.key(b)] then
                    idle[rules.key(b)], share[t], given = nil, (share[t] or 0) + 1, true
                    break
                end
            end
        end
    end
    for _, t in ipairs(steps) do if share[t] then work(t[1], t[2], dt * net.speed * share[t]) end end
    for _, job in ipairs(mine) do
        if job.over or not job.waits and is_done(job) then
            if finish(net, job) then
                for i = #jobs, 1, -1 do if jobs[i] == job then table.remove(jobs, i) end end
            end
        end
    end
end
rules.every(M.STEP, function(dt)
    if not next(nets.all) then return end
    all()
    for _, net in ipairs(nets.all) do run(net, dt) end
    save()
end)

-- The jobs of a hall live with its controller: stop them first.
tnx.on("before_block_change", function(e)
    if e.old ~= hall.CTRL or e.new == hall.CTRL or (e.frame or 0) ~= 0 then return end
    for _, j in ipairs(all()) do if rules.same(j, e) then return { cancel = true, reason = rules.L .. "hall.has_jobs" } end end
end)

return M
