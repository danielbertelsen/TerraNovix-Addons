-- The data hall: a closed box of panels, glass and lamps with a controller in a wall and racks inside, in rows with aisles between, as the
-- player likes. The hall works when it gets the watts its racks need when idle. What it gets above that decides how fast the processors go.
local rules = require("rules")
local racks = require("racks")
local P, L = rules.P, rules.L .. "hall."
local M = { ID = P .. "data_hall", CTRL = P .. "hall_controller", halls = {}, changed = {}, MAX = { x = 16, y = 6, z = 16 } }
local LV, HV, GHOST = P .. "power_inlet", P .. "power_inlet_hv", "data_hall"

for _, id in ipairs({ "panel", "floor_tile", "ceiling_lamp", "hall_glass", "data_cable" }) do
    tnx.register_grid_node({ block = P .. id, resource = rules.DATA, role = "conductor", rate = racks.NO_FLOW })
end
-- What one comes to the network through: `consumer` so grid.members can find them among thousands of panels, and a filter nothing passes.
-- `access`: to containers.* and NPCs each of them is every disk rack in the network.
function M.endpoint(block, rotates)
    tnx.register_grid_node({ block = block, resource = rules.DATA, role = "consumer", rate = racks.NO_FLOW, rotates = rotates, access = "network",
                             filter = { P .. "nothing" } })
end
M.endpoint(M.CTRL)
local function inlet(block, volts)
    tnx.register_grid_node({ block = block, resource = "tnx:power", role = "consumer", rate = rules.HALL_WATTS, accepts = volts, ranges = { rate = { min = 1, max = 1e8 } } })
end
inlet(LV, { min = 200, max = 1100 })
-- 22 kV comes from Nordic Power. Without it the big inlet takes what there is.
inlet(HV, tnx.mods.is_loaded("nordic_power") and { min = 20000, max = 24000 } or { min = 200, max = 24000 })

tnx.register_multiblock({ id = M.ID, controller = M.CTRL, frame = {
    walls = { P .. "panel", P .. "floor_tile", P .. "ceiling_lamp", P .. "hall_glass", LV, HV, P .. "goods_hatch", P .. "access_point",
                 P .. "strip_curtain", P .. "terminal" },
    inside = { "base:air", P .. "data_cable", P .. "assembler", racks.DISK, racks.CPU },
    min = { x = 1, y = 1, z = 1 }, max = M.MAX } })

-- Is there anything in this game that makes electricity? If not, the halls run without, so the addon works alone.
local free
tnx.on("world_started", function()
    free = true
    for _, t in ipairs(tnx.grid.node_types().list) do
        if t.resource == "tnx:power" and (t.role == "source" or t.role == "converter") then free = false end
    end
end)

-- ---- What is in a hall ---------------------------------------------------------------------------------------------------------
-- hall = { x, y, z, min, max, volume, disks = { pos }, cpus = n, inlets = { [block] = pos }, idle, work, jobs, speed, tier, size,
--          on, share (0 to 1: how fast the processors go), busy, why (why it is off) }

local function scan(h)
    local lo, hi = h.min, h.max
    h.disks, h.cpus, h.inlets, h.idle, h.work, h.jobs, h.speed, h.tier, h.size = {}, 0, {}, rules.HALL_WATTS, 0, 0, 0, 0, 0
    for x = lo.x - 1, hi.x + 1 do
        for y = lo.y - 1, hi.y + 1 do
            for z = lo.z - 1, hi.z + 1 do
                local block = tnx.world.get_block(x, y, z)
                if not block then return false end -- not loaded yet: later
                block = rules.base_id(block)
                local pos = { x = x, y = y, z = z }
                if block == LV or block == HV then
                    h.inlets[block] = h.inlets[block] or {}
                    table.insert(h.inlets[block], pos)
                elseif block == racks.DISK then
                    h.disks[#h.disks + 1] = pos
                    for _, id in pairs(racks.cards(pos)) do
                        local d = rules.DISKS[id]
                        h.idle, h.size, h.tier = h.idle + d.watts, h.size + d.size, math.max(h.tier, d.tier)
                        pos.room = true
                    end
                elseif block == racks.CPU then
                    h.cpus = h.cpus + 1
                    for _, id in pairs(racks.cards(pos)) do
                        local c = rules.CPUS[id]
                        h.idle, h.work, h.jobs, h.tier = h.idle + c.watts, h.work + c.work, h.jobs + c.jobs, math.max(h.tier, c.tier)
                        h.speed = h.speed + c.speed * c.jobs
                    end
                end
            end
        end
    end
    h.speed = h.jobs > 0 and h.speed / h.jobs or 0 -- the average of all the jobs it can do at once
    h.dirty = nil
    return true
end

local function set_rate(pos, watts)
    if pos.watts == watts then return end
    if tnx.grid.set(pos.x, pos.y, pos.z, watts and { enabled = true, rate = watts } or { enabled = false }).ok then pos.watts = watts end
end

local function power(h)
    if free then h.on, h.share, h.why = true, 1, nil; return end
    local use = h.tier < rules.HV_TIER and h.inlets[LV] or h.inlets[HV]
    for _, group in pairs(h.inlets) do
        for i, pos in ipairs(group) do set_rate(pos, group == use and i == 1 and h.idle + (h.busy and h.work or 0) or false) end
    end
    if not use then h.on, h.share, h.got, h.why = false, 0, 0, next(h.inlets) and "needs_hv" or "no_inlet"; return end
    local info = tnx.grid.info(use[1].x, use[1].y, use[1].z)
    h.got = info and info.flow or 0
    h.on = h.got >= h.idle * 0.95
    h.share = h.on and h.busy and h.work > 0 and math.max(0, math.min(1, (h.got - h.idle) / h.work)) or h.on and 1 or 0
    local live = info and info.network and (info.network.voltage or 0) > 0 -- a dead network is no power, not the wrong voltage
    h.why = not h.on and (live and (info.status == "under" or info.status == "over") and "bad_voltage" or "no_power") or nil
end

-- The disk racks answer only while their hall is whole and has power.
local function switch(h, on)
    for _, d in ipairs(h.disks or {}) do
        local want = on and d.room or false
        if d.on ~= want and tnx.grid.set(d.x, d.y, d.z, { enabled = want }).ok then d.on = want end
    end
end

-- The side of the box the controller shows out from.
local function outside(h)
    if h.x < h.min.x then return "west" elseif h.x > h.max.x then return "east" elseif h.z < h.min.z then return "north" elseif h.z > h.max.z then return "south" end
    return h.y > h.max.y and "up" or "down"
end
local function gauge_id(h) return ("hall_" .. h.x .. "_" .. h.y .. "_" .. h.z):gsub("-", "m") .. "" end
local function used(h)
    local sum, kinds = 0, 0
    for _, d in ipairs(h.disks) do
        local stacks, n = racks.held(d)
        sum, kinds = sum + n, kinds + #stacks
    end
    return sum, kinds
end
local function held(h) -- only how many things: the engine has counted them
    local sum = 0
    for _, d in ipairs(h.disks) do sum = sum + ((tnx.grid.info(d.x, d.y, d.z) or {}).level or 0) end
    return sum
end
local function kw(w) return w >= 1e6 and string.format("%.2f MW", w / 1e6) or string.format("%.1f kW", w / 1000) end
local function show(h)
    local shapes = { { kind = "rect", x = 0, y = 0, w = 230, h = 12, width = 0, fill = h.on and "#48c9a5" or "#d9634c" } }
    local function line(y, size, text, args) shapes[#shapes + 1] = { kind = "text", x = 14, y = y, size = size, text = L .. text, args = args } end
    if h.on then
        line(30, 44, "gauge_used", { percent = h.size > 0 and math.floor(100 * held(h) / h.size) or 0 })
        line(100, 24, "gauge_jobs", { n = h.running or 0, max = h.jobs })
        line(140, 24, "gauge_power", { watts = free and "-" or kw(h.got) })
    else line(50, 26, h.why) end
    tnx.fx.set(gauge_id(h), h.x, h.y, h.z, { screen = { face = outside(h), width = 0.9, height = 0.75, shapes = shapes } })
end

local function tell() for _, fn in ipairs(M.changed) do fn() end end -- a hall has come or gone
local function drop(k)
    local h = M.halls[k]
    if not h then return end
    switch(h, false)
    tnx.fx.remove(gauge_id(h))
    M.halls[k] = nil
    tell()
end

local function step()
    local now = {}
    for _, c in ipairs(tnx.multiblock.list(M.ID)) do
        local info, k = tnx.multiblock.info(c.x, c.y, c.z), rules.key(c)
        if info and info.formed and info.min then
            local h = M.halls[k]
            now[k] = true
            if not h or h.volume ~= info.volume or not rules.same(h.min, info.min) then
                if h then switch(h, false) end
                h = { x = c.x, y = c.y, z = c.z, min = info.min, max = info.max, volume = info.volume, dirty = true }
                M.halls[k] = h
                tell()
            end
            if not h.dirty or scan(h) then
                power(h)
                switch(h, h.on)
                h.drawn = (h.drawn or 4) % 4 + 1 -- what is in the racks is counted every other second
                if h.drawn == 1 or h.on ~= h.was then h.was = h.on show(h) end
            else h.on, h.why = false, "loading" end
        end
    end
    for k in pairs(M.halls) do if not now[k] then drop(k) end end
end
rules.every(0.5, step)
tnx.on("world_stopping", function() M.halls = {} end)

local function touch(e)
    for _, h in pairs(M.halls) do
        if e.x >= h.min.x - 1 and e.x <= h.max.x + 1 and e.y >= h.min.y - 1 and e.y <= h.max.y + 1 and e.z >= h.min.z - 1 and e.z <= h.max.z + 1 then h.dirty = true end
    end
end
racks.changed[1] = touch
tnx.on("block_changed", function(e)
    if (e.frame or 0) ~= 0 then return end
    touch(e)
    if rules.base_id(e.new) == racks.DISK and rules.base_id(e.old) ~= racks.DISK then tnx.grid.set(e.x, e.y, e.z, { enabled = false }) end
end)
tnx.on("multiblock_broken", function(e) if e.multiblock == M.ID then drop(rules.key(e)) end end)

-- ---- The window ----------------------------------------------------------------------------------------------------------------
local window = rules.window("hall", {
    ok = function(player, s) return rules.can_use(player, s, M.CTRL) end,
    draw = function(_, s)
        local h, widgets = M.halls[rules.key(s)], {}
        local function label(text, args, color) widgets[#widgets + 1] = { type = "label", text = L .. text, args = args, color = color } end
        if h and h.disks then
            label(h.on and "online" or h.why or "loading", nil, h.on and rules.GREEN or rules.WARN)
            if free then label("free") else label("power", { got = kw(h.got or 0), idle = kw(h.idle), most = kw(h.idle + h.work) }) end
            if h.tier >= rules.HV_TIER and not free then label("hv_note") end
            local sum, kinds = used(h)
            label("storage", { racks = #h.disks, n = sum, max = h.size, kinds = kinds, most = #h.disks * rules.KINDS })
            label("computing", { racks = h.cpus, n = h.running or 0, jobs = h.jobs, speed = string.format("%.1f", h.speed * (h.on and h.share or 1)) })
            if h.on and h.share < 0.95 then label("slow", nil, rules.WARN) end
        else
            label("unformed", nil, rules.WARN)
            for _, a in ipairs({ "x", "y", "z" }) do
                widgets[#widgets + 1] = { type = "slider", id = a, text = L .. "size_" .. a, min = a == "y" and 2 or 3, max = M.MAX[a], step = 1, value = s.size[a], notify = true }
            end
            widgets[#widgets + 1] = { type = "button", id = "preview", text = L .. "preview" }
            label("build_help")
        end
        return { title = "block.nordic_bifrost.hall_controller", width = 520, widgets = widgets }
    end,
    change = function(_, s, e) if s.size[e.field] then s.size[e.field] = math.floor(e.value) end end,
    press = function(player, s, e)
        if e.button ~= "preview" then return end
        local p = rules.player_at(player, s)
        local dx, dz = s.x + 0.5 - p.x, s.z + 0.5 - p.z -- the hall goes behind the controller, seen from the player
        local side = math.abs(dx) >= math.abs(dz) and (dx >= 0 and "east" or "west") or (dz >= 0 and "south" or "north")
        local plan = tnx.multiblock.plan(M.ID, s.x, s.y, s.z, { size = s.size, side = side })
        local lo, hi = plan.min, plan.max
        for _, c in ipairs(plan.cells) do -- what it looks best with: tiles to walk on, lamps in rows, the power in beside the controller
            if c.state == "missing" then
                if c.y < lo.y then c.block = P .. "floor_tile"
                elseif c.y > hi.y and (c.x - lo.x) % 3 == 1 and (c.z - lo.z) % 3 == 1 and c.x <= hi.x and c.z <= hi.z then c.block = P .. "ceiling_lamp" end
            end
        end
        tnx.build.preview(player, GHOST, plan.cells, { seconds = 600 })
    end,
})
tnx.on("block_used", function(e)
    if e.block == M.CTRL and (e.frame or 0) == 0 then window.open(e.player, { x = e.x, y = e.y, z = e.z, size = { x = 5, y = 3, z = 5 } }) end
end)

return M
