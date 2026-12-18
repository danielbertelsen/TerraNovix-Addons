-- The smelter window: built or not (and ghost blocks to build by), state, a drawing of the tank and the temperature,
-- one input slot, one fuel slot, what the player carries that fits, casting and the on/off switch.
local smelter = require("smelter")
local metals = require("metals")
local build = require("smelter_build")
local tank = require("tank")
local alloys = require("alloys")
local casting = require("casting")
local liquid = require("liquid")

local TEXT = "nordic_smithing.smelter."
local WINDOW = "nordic_smithing_smelter"
local REACH2 = 36
local ID, CTRL = smelter.ID, smelter.CTRL

local W = { WINDOW = WINDOW }
local sessions = {} -- player -> { x, y, z, signature }

local function can_use(player, s)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            if dx * dx + dy * dy + dz * dz > REACH2 then return false end
            return tnx.world.get_block(s) == CTRL and tnx.areas.can("player:" .. player, "use", s).allowed
        end
    end
    return false
end

local function close(player)
    if sessions[player] then tnx.ui.close(player, WINDOW) end
    sessions[player] = nil
end

local function ids_with(info, group)
    local list = {}
    for id, b in pairs(info.buffers or {}) do
        if b.group == group then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end

-- Why it stands still, as a text key.
function W.reason_key(info, x, y, z)
    if info.manual == "off" then return "manual_off" end
    if not info.formed then return "unformed" end
    if smelter.tank_full(x, y, z) then return "tank_full" end
    local reason = info.reason or ""
    if info.state == "working" then return "working" end
    if reason == "no_fuel" or reason == "cold" or reason == "no_input" then return reason end
    return info.state or "idle"
end

-- The tank (layers of molten metal, bottom up, each a shape to click) and a thermometer.
local function drawing(contents, capacity, temp, fuels, fuel_cap)
    local shapes = {}
    local TX, TY, TW, TH = 54, 12, 110, 176
    shapes[#shapes + 1] = { kind = "rect", x = TX, y = TY, w = TW, h = TH, fill = "#1a1410", color = "#6b5a48", width = 2,
        tip = TEXT .. "tip_room", tip_args = { capacity = capacity } } -- free room is filled in below
    local list = {}
    for metal, units in pairs(contents) do list[#list + 1] = { metal = metal, units = units } end
    table.sort(list, function(a, b) return a.metal < b.metal end)
    local y = TY + TH
    local cap = math.max(capacity, 1)
    for i, l in ipairs(list) do
        local m = smelter.metal(l.metal) or {}
        local h = math.max(3, math.floor(TH * math.min(l.units, cap) / cap + 0.5))
        y = math.max(TY, y - h)
        -- API 1.164: hover shows what and how much (the metal's own text, or the name another addon gave it)
        local pct = math.floor(100 * l.units / cap + 0.5)
        local own = metals.by_id[l.metal] ~= nil
        shapes[#shapes + 1] = { kind = "rect", id = "m_" .. l.metal, x = TX + 2, y = y, w = TW - 4, h = h, fill = m.color or "#ff9040", width = 0,
            tip = TEXT .. (own and ("tip_" .. l.metal) or "tip_other"),
            tip_args = { units = math.floor(l.units), percent = pct, name = m.name or l.metal } }
        local ty = 14 + (i - 1) * 18
        shapes[#shapes + 1] = { kind = "text", x = TX + TW + 10, y = ty, size = 14, color = m.color or "#ff9040",
            text = m.name or ("block.nordic_smithing.metal_" .. l.metal) }
        shapes[#shapes + 1] = { kind = "text", x = TX + TW + 125, y = ty, size = 14, color = "#dbc6a9", text = tostring(math.floor(l.units)) }
    end
    if #list == 0 then
        shapes[#shapes + 1] = { kind = "text", x = TX + TW + 10, y = 14, size = 14, color = "#a99d8d", text = TEXT .. "tank_empty" }
    end
    local total = 0
    for _, l in ipairs(list) do total = total + l.units end
    shapes[1].tip_args.free = math.max(0, math.floor(capacity - total))
    shapes[#shapes + 1] = { kind = "text", x = TX, y = TY + TH + 4, size = 13, color = "#a99d8d",
        text = TEXT .. "tank_amount", args = { units = math.floor(total), capacity = capacity } }
    -- the small tank of liquid fuel at the left (API 1.167 hatch): layers by fluid, hover says what and how much
    local FX, FW = 12, 30
    shapes[#shapes + 1] = { kind = "rect", x = FX, y = TY, w = FW, h = TH, fill = "#1a1410", color = "#6b5a48", width = 2,
        tip = TEXT .. "tip_fuel_room", tip_args = { capacity = fuel_cap, free = 0 } }
    local flist, ftotal = {}, 0
    for f, m3 in pairs(fuels) do flist[#flist + 1] = f; ftotal = ftotal + m3 end
    table.sort(flist)
    local fy, fcap = TY + TH, math.max(fuel_cap, 1)
    for _, f in ipairs(flist) do
        local h = math.max(3, math.floor(TH * math.min(fuels[f], fcap) / fcap + 0.5))
        fy = math.max(TY, fy - h)
        local info = tnx.fluids and tnx.fluids.get(f)
        -- a shape id is 1-32 of a-z, 0-9 and _, so "tnx:lava" becomes f_tnx_lava (the colon of a fluid id is not allowed; bug 343)
        local fid = ("f_" .. f:lower():gsub("[^a-z0-9_]", "_")):sub(1, 32)
        shapes[#shapes + 1] = { kind = "rect", id = fid, x = FX + 2, y = fy, w = FW - 4, h = h, width = 0,
            fill = (info and info.color) or "#ff6a1a",
            tip = TEXT .. "tip_fuel", tip_args = { name = f:match(":(.*)") or f, amount = string.format("%.1f", fuels[f]), capacity = fuel_cap } }
    end
    shapes[#shapes - #flist].tip_args.free = string.format("%.1f", math.max(0, fuel_cap - ftotal))
    shapes[#shapes + 1] = { kind = "text", x = FX, y = TY + TH + 22, size = 13, color = #flist > 0 and "#e7b36a" or "#a99d8d",
        text = TEXT .. (#flist > 0 and "fuel_tank_amount" or "fuel_tank_empty"),
        args = { amount = string.format("%.1f", ftotal), capacity = fuel_cap } }
    -- thermometer at the right: red up to the temperature, marks at "melts" and "full speed"
    local HX, HY, HW, HH = 380, 12, 22, 176
    local function at(t) return HY + HH - math.floor(HH * math.max(0, math.min(t, smelter.MAX_TEMP)) / smelter.MAX_TEMP + 0.5) end
    shapes[#shapes + 1] = { kind = "rect", x = HX, y = HY, w = HW, h = HH, fill = "#1a1410", color = "#6b5a48", width = 2 }
    shapes[#shapes + 1] = { kind = "rect", x = HX + 2, y = at(temp), w = HW - 4, h = HY + HH - at(temp), fill = "#e0602a", width = 0 }
    for _, t in ipairs({ smelter.MIN_TEMP, smelter.FULL_TEMP }) do
        shapes[#shapes + 1] = { kind = "line", points = { HX - 6, at(t), HX + HW + 6, at(t) }, color = "#e7b36a", width = 2 }
    end
    shapes[#shapes + 1] = { kind = "text", x = HX - 92, y = at(smelter.MIN_TEMP) - 8, size = 12, color = "#e7b36a", text = TEXT .. "mark_melt" }
    shapes[#shapes + 1] = { kind = "text", x = HX - 92, y = at(smelter.FULL_TEMP) - 8, size = 12, color = "#e7b36a", text = TEXT .. "mark_full" }
    shapes[#shapes + 1] = { kind = "text", x = HX - 18, y = HY + HH + 4, size = 13, color = "#e0602a", text = temp .. " °C" }
    return { type = "canvas", id = "tank", width = 420, height = 232, background = "#231e1a", press = true, shapes = shapes }
end

function W.render(player, force)
    local s = sessions[player]
    if not s then return end
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= ID then close(player); return end
    local structure = tnx.multiblock.info(s.x, s.y, s.z) or {}
    local formed = structure.formed == true
    local temp = math.floor(((info.drive or {}).temperature or 20) + 0.5)
    local key = W.reason_key(info, s.x, s.y, s.z)
    local progress = math.floor((info.progress or 0) * 100 + 0.5)
    local contents = tank.get(s.x, s.y, s.z)
    local capacity = smelter.capacity(s.x, s.y, s.z)
    local lfuel = liquid.get(s.x, s.y, s.z, info)
    local fuel_cap = liquid.capacity(structure.volume)
    local inputs, fuels = ids_with(info, smelter.IN), ids_with(info, smelter.FUEL)
    local ghost, ghost_n = build.current(player, s)
    local missing = ghost and build.missing(ghost) or 0

    local picked = tank.preferred(s.x, s.y, s.z)
    local coke = info.buffers and info.buffers[alloys.COKE] and math.floor(info.buffers[alloys.COKE].amount) or 0
    local parts = { tostring(picked), coke, key, temp, progress, tostring(formed), structure.volume or 0, info.manual or "", capacity, ghost_n or 0, missing }
    for metal, units in pairs(contents) do parts[#parts + 1] = metal .. "=" .. units end
    for f, m3 in pairs(lfuel) do parts[#parts + 1] = f .. "=" .. string.format("%.2f", m3) end
    for _, id in ipairs(inputs) do parts[#parts + 1] = math.floor(info.buffers[id].amount) end
    for _, id in ipairs(fuels) do parts[#parts + 1] = math.floor(info.buffers[id].amount) end
    local signature = table.concat(parts, "/")
    if not force and signature == s.signature then return end
    s.signature = signature

    local widgets = {}
    if formed and structure.size then
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "built", color = "#9cc48a", size = 20,
            args = { x = structure.size.x, y = structure.size.y, z = structure.size.z,
                     speed = string.format("%.1f", smelter.speed_for(structure.volume)), capacity = capacity } }
    else
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "not_built", color = "#ec957d", size = 20 }
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "how_to_build", color = "#dbc6a9" }
        if ghost then
            widgets[#widgets + 1] = { type = "label", text = TEXT .. "ghost_missing", color = "#e7b36a", args = { n = ghost_n, missing = missing } }
        end
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "show", size = 14, color = "#a99d8d" }
        for n = 1, 3 do
            widgets[#widgets + 1] = { type = "button", id = "show_" .. n, text = TEXT .. "size_" .. n, inline = n > 1, enabled = ghost_n ~= n }
        end
        widgets[#widgets + 1] = { type = "button", id = "hide", text = TEXT .. "hide", inline = true, enabled = ghost ~= nil }
        widgets[#widgets + 1] = { type = "button", id = "build", text = TEXT .. "build", enabled = ghost ~= nil and missing > 0 }
    end

    local tone = key == "working" and "#e7b36a" or (key == "no_fuel" or key == "tank_full" or key == "unformed") and "#ec957d" or "#dbc6a9"
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "state." .. key, color = tone, size = 17 }
    if key == "working" then
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "progress", args = { percent = progress }, color = "#a99d8d", size = 14 }
    end
    widgets[#widgets + 1] = drawing(contents, capacity, temp, lfuel, fuel_cap)
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "alloys", size = 13, color = "#a99d8d" }
    -- the faucet pours the metal picked by a click on its layer (else the one there is most of)
    if next(contents) then
        local pour = casting.pick(contents, picked)
        local pm = pour and smelter.metal(pour)
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "pour_pick", size = 14, color = "#a99d8d",
            args = { name = pm and (pm.name or pm.id) or "-" } }
    end
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "input", size = 15, color = "#a99d8d" }
    widgets[#widgets + 1] = { type = "slots", id = "input", size = 1, inline = true,
        machine = { x = s.x, y = s.y, z = s.z, buffers = { smelter.IN } } }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "fuel", size = 15, color = "#a99d8d", inline = true }
    widgets[#widgets + 1] = { type = "slots", id = "fuel", size = 1, inline = true,
        machine = { x = s.x, y = s.y, z = s.z, buffers = smelter.FUEL_IDS } }
    -- the player's hotbar and bag as in the inventory (API 1.158); the engine keeps it up to date
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "inventory", size = 15, color = "#a99d8d" }
    widgets[#widgets + 1] = { type = "slots", id = "bag", inventory = "all", columns = 9 }
    widgets[#widgets + 1] = { type = "button", id = "cast_all", text = TEXT .. "cast_all", enabled = next(contents) ~= nil }
    widgets[#widgets + 1] = { type = "button", id = "auto", text = TEXT .. "auto", inline = true, enabled = info.manual == "off" }
    widgets[#widgets + 1] = { type = "button", id = "off", text = TEXT .. "off", inline = true, enabled = info.manual ~= "off" }
    tnx.ui.open(player, WINDOW, { title = TEXT .. "title", width = 460, block_menu = true, widgets = widgets }) -- API 1.166: «Blokker»-knappen
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 or e.block ~= CTRL then return end
    local s = { x = e.x, y = e.y, z = e.z }
    if not can_use(e.player, s) then return end
    close(e.player)
    sessions[e.player] = s
    -- Not built yet: show the smallest box at once, so the player sees where the bricks go.
    local st = tnx.multiblock.info(s.x, s.y, s.z)
    if not (st and st.formed) and not build.current(e.player, s) then build.show(e.player, s, 1) end
    W.render(e.player, true)
end)

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then close(e.player); return end
    local b = e.button or ""
    if b == "off" or b == "auto" then
        tnx.machines.configure(s.x, s.y, s.z, { manual = b })
    elseif b:match("^show_%d$") then
        build.show(e.player, s, tonumber(b:sub(6)))
    elseif b == "hide" then
        build.hide(e.player)
    elseif b == "build" then
        local r = build.build(e.player, s)
        if r and r.placed == 0 and next(r.missing or {}) then tnx.players.message(e.player, TEXT .. "no_bricks") end
    elseif b == "tank" and (e.shape or ""):match("^m_") then
        tank.prefer(s.x, s.y, s.z, e.shape:sub(3)) -- a click on a layer picks what the faucet pours (casting nothing)
    elseif b == "cast_all" then
        for metal, units in pairs(tank.get(s.x, s.y, s.z)) do smelter.cast(e.player, s.x, s.y, s.z, metal, units) end
    end
    W.render(e.player, true)
end)

tnx.on("ui_move", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if can_use(e.player, s) then W.render(e.player, true) else close(e.player) end
end)

local function refresh_at(x, y, z)
    for player, s in pairs(sessions) do
        if s.x == x and s.y == y and s.z == z then W.render(player, true) end
    end
end

tnx.on("multiblock_formed", function(e)
    if e.multiblock ~= ID then return end
    smelter.apply_size(e.x, e.y, e.z)
    build.formed(e)
    refresh_at(e.x, e.y, e.z)
end)
tnx.on("multiblock_resized", function(e) if e.multiblock == ID then smelter.apply_size(e.x, e.y, e.z); refresh_at(e.x, e.y, e.z) end end)
-- The controller goes: its ghost goes with it at once (B.prune also catches what this event does not see).
tnx.on("before_machine_remove", function(e) if e.machine == ID then build.formed(e) end end)
tnx.on("multiblock_broken", function(e) if e.multiblock == ID then refresh_at(e.x, e.y, e.z) end end)

local sized, elapsed = false, 0
tnx.on("tick", function(e)
    if not sized then sized = true; smelter.size_all() end
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    build.prune()
    for player, s in pairs(sessions) do
        if can_use(player, s) then W.render(player) else close(player) end
    end
end)

tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil; build.shown[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {}; sized = false; build.reset(); tank.reset() end)

return W
