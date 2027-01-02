-- Tapping and casting (0.5.0, Daniel 17-12): the drain in a side wall of the smelter only gives access to the tank. A
-- faucet hangs on the outside of the drain and pours into the casting basin right below it when the player right-clicks it.
-- An ingot takes one unit of metal; a tool head or sword blade as many as the tool costs at the bench (cast_parts.lua).
--
--   - The drain (nordic_smithing:smelter_tap, the id from 0.4.0) is a wall block of the smelter (it counts as wall, like
--     bricks and glass), in a side wall.
--   - The faucet (nordic_smithing:faucet, a model block that turns to face the player) stands right outside a drain.
--   - The basin (nordic_smithing:casting_basin, a model block with a hollow top) stands right below the faucet.
--   - Right-click the basin with a mould to put it in (it shows on top), with an empty hand to take an ingot that is ready
--     (or the mould when the basin is empty).
--   - Right-click the faucet: it pours the metal the tank has most of into the mould below. The stream shows while it
--     pours, the metal rises in the mould for POUR seconds, cools for COOL seconds and then shows as an ingot.
--   - The smelter has no roof (frame open_top, API 1.163): the molten metal shows inside it as a surface that rises with
--     the tank.
--
-- The basins live in tnx.data (saved with the world): "x,y,z" -> { mould, metal, pour, left, ready, faucet }. What shows
-- (effect models, API 1.55) is set again from that after a load.
local smelter = require("smelter")
local tank = require("tank")
local parts = require("cast_parts")

local P = "nordic_smithing:"
local C = { DRAIN = P .. "smelter_tap", FAUCET = P .. "faucet", BASIN = P .. "casting_basin",
            POUR = 3, COOL = 3, STEP = 0.25 }
local KEY = "basins"
local basins
local shown = {}    -- fx id -> the description last set (so an unchanged one is not sent again)
local surfaces = {} -- fx id -> true for the smelter surfaces shown now

-- Metals with their own textures (tools/lag_modeller.py); others use the default colour.
local TEXTURED = { iron = true, copper = true, gold = true, tin = true, zinc = true, lead = true, silver = true,
                   aluminium = true, nickel = true, titanium = true, tungsten = true, uranium = true, lithium = true,
                   cobalt = true, platinum = true, chromium = true, bronze = true, brass = true, steel = true }
local function molten(metal) return P .. "molten_" .. (TEXTURED[metal] and metal or "default") end
local function solid(metal) return P .. "solid_" .. (TEXTURED[metal] and metal or "default") end

local function key(x, y, z) return x .. "," .. y .. "," .. z end
local function enc(n) return n < 0 and ("m" .. -n) or tostring(n) end
local function fx_id(kind, x, y, z) return kind .. "_" .. enc(x) .. "_" .. enc(y) .. "_" .. enc(z) end
local function all()
    if not basins then basins = tnx.data.get(KEY) or {} end
    return basins
end
local function save() tnx.data.set(KEY, basins) end

-- A stable text for a description (sorted keys), to see whether it changed.
local function text(v)
    if type(v) ~= "table" then return tostring(v) end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. text(v[k] == nil and v[tonumber(k)] or v[k]) end
    return "{" .. table.concat(out, ",") .. "}"
end

local function show(id, x, y, z, def)
    if not def then
        if shown[id] then tnx.fx.remove(id); shown[id] = nil end
        return
    end
    local s = x .. "," .. y .. "," .. z .. text(def)
    if shown[id] == s then return end
    tnx.fx.set(id, x, y, z, def)
    shown[id] = s
end

-- The basin at a position (nil: none there or no mould).
function C.basin(x, y, z) return all()[key(x, y, z)] end

-- Is this block a faucet (any of its four turns)? Gives the quarter turns (0 = the spout points south, +z).
local TURNS = { [""] = 0, _rw = 1, _rn = 2, _re = 3 }
function C.faucet_turn(id)
    if type(id) ~= "string" or id:sub(1, #C.FAUCET) ~= C.FAUCET then return nil end
    return TURNS[id:sub(#C.FAUCET + 1)]
end

-- The way out of the box from a drain in a side wall of a smelter whose inside is lo..hi, or nil.
function C.outward(t, lo, hi)
    local inside_y = t.y >= lo.y and t.y <= hi.y
    local inside_x = t.x >= lo.x and t.x <= hi.x
    local inside_z = t.z >= lo.z and t.z <= hi.z
    if not inside_y then return nil end
    if inside_z and t.x == lo.x - 1 then return -1, 0 end
    if inside_z and t.x == hi.x + 1 then return 1, 0 end
    if inside_x and t.z == lo.z - 1 then return 0, -1 end
    if inside_x and t.z == hi.z + 1 then return 0, 1 end
    return nil
end

-- The smelter (its controller) a faucet at x, y, z draws from: a drain right next to it, in a side wall of a formed
-- smelter, with the faucet on its outside. Gives the controller { x, y, z } or nil.
function C.source(x, y, z)
    local near = {}
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        if tnx.world.get_block(x + d[1], y, z + d[2]) == C.DRAIN then near[#near + 1] = { x = x + d[1], y = y, z = z + d[2], dx = -d[1], dz = -d[2] } end
    end
    if #near == 0 then return nil end
    for _, s in ipairs(tnx.multiblock.list(smelter.ID)) do
        local info = tnx.multiblock.info(s.x, s.y, s.z)
        if info and info.formed and info.min and info.max then
            for _, t in ipairs(near) do
                local dx, dz = C.outward(t, info.min, info.max)
                if dx == t.dx and dz == t.dz then return { x = s.x, y = s.y, z = s.z } end
            end
        end
    end
    return nil
end

-- The metal a faucet draws: the one the player picked in the window when the tank has it, else the one with the most units (by id when even).
function C.pick(contents, preferred, minimum, accepts)
    minimum = minimum or 1
    if preferred and (contents[preferred] or 0) >= minimum and (not accepts or accepts(preferred)) then return preferred end
    local best, n = nil, 0
    for metal, units in pairs(contents) do
        if units >= minimum and (not accepts or accepts(metal)) and (units > n or (units == n and best and metal < best)) then best, n = metal, units end
    end
    return best
end

-- What a basin shows: the mould on top, the metal rising in it while it pours and cools, the ingot when it is ready.
function C.look(basin)
    if not basin or not basin.mould then return nil end
    local mould = parts.by_kind[basin.mould]
    if not mould then return nil end
    local visuals = { { id = mould.item, texture = P .. "smithing_atlas", offset = { y = 0.75 } } }
    if basin.ready then
        visuals[2] = { id = P .. "cast_" .. basin.mould, texture = solid(basin.metal), offset = { y = 0.797 } }
    elseif basin.metal then
        local fill = math.max(0.02, math.min(1, basin.pour and (1 - basin.pour / C.POUR) or 1))
        visuals[2] = { id = P .. "fill_" .. basin.mould, texture = molten(basin.metal), offset = { y = 0.797 + fill * 0.083 } }
    end
    return { model = visuals, range = 48 }
end

local function show_basin(x, y, z)
    show(fx_id("b", x, y, z), x, y, z, C.look(all()[key(x, y, z)]))
end

-- The stream from a faucet's spout down into the mould, with a little glow.
local function stream(f, metal, on)
    local id = fx_id("f", f.x, f.y, f.z)
    if not on then show(id, f.x, f.y, f.z, nil); return end
    local m = smelter.metal(metal)
    show(id, f.x, f.y, f.z, { model = { id = P .. "metal_stream", texture = molten(metal), turn = f.turn or 0 },
        light = { color = (m and m.color) or "#ff8a3a", energy = 1.2, range = 3 }, range = 48 })
end

-- The player right-clicks a faucet: pour the mould's complete charge of one metal.
function C.pour(x, y, z, turn, player)
    local b = all()
    local k = key(x, y - 1, z)
    local basin = b[k]
    if tnx.world.get_block(x, y - 1, z) ~= C.BASIN then return "no_basin" end
    if not basin or not basin.mould then return "no_mould" end
    if basin.metal or basin.ready then return "busy" end
    local c = C.source(x, y, z)
    if not c then return "no_smelter" end
    local mould = parts.by_kind[basin.mould]
    if not mould then return "no_mould" end
    local contents = tank.get(c.x, c.y, c.z)
    local preferred = tank.preferred(c.x, c.y, c.z)
    local function output(metal)
        local definition = smelter.metal(metal)
        return definition and parts.result(mould, definition)
    end
    local metal
    if mould.outputs and preferred then
        if not output(preferred) then return "unsupported_metal" end
        if (contents[preferred] or 0) < mould.units then return "need_metal" end
        metal = preferred
    else
        metal = C.pick(contents, preferred, mould.units, output)
    end
    if not metal then return mould.outputs and "need_metal" or "empty" end
    if player and tnx.tech.missing(player, smelter.metal(metal).ingot) then return "locked" end -- the age of the bar holds for tool heads too
    if tank.take(c.x, c.y, c.z, metal, mould.units) ~= mould.units then return "empty" end
    basin.output = output(metal)
    basin.metal, basin.pour, basin.left = metal, C.POUR, C.POUR + C.COOL
    basin.faucet = { x = x, y = y, z = z, turn = turn or 0 }
    save()
    stream(basin.faucet, metal, true)
    show_basin(x, y - 1, z)
    tnx.play_sound("nordic_smithing:pour", x + 0.5, y + 0.5, z + 0.5, 0.7, 1.0)
    smelter.gate(c.x, c.y, c.z)
    return "pouring"
end

-- The molten metal inside each formed smelter: as wide as the inside, as high as the tank is full, with sides.
local function show_surfaces()
    local now = {}
    for _, s in ipairs(tnx.multiblock.list(smelter.ID)) do
        local info = tnx.multiblock.info(s.x, s.y, s.z)
        local id = fx_id("s", s.x, s.y, s.z)
        local total = tank.total(s.x, s.y, s.z)
        if info and info.formed and info.min and info.size and total > 0 then
            local cap = tank.capacity(info.volume)
            local fill = cap > 0 and math.min(1, total / cap) or 0
            local sx, sz = math.min(3, info.size.x), math.min(3, info.size.z)
            local metal = C.pick(tank.get(s.x, s.y, s.z)) or "default"
            -- Blocks of metal one high, as wide as the inside: the top one is moved down so its top is where the metal
            -- stands (what pokes below the floor is hidden in the bricks), full ones fill below it. The sides show
            -- through windows. At most three parts (the inside is at most 3 high).
            local level = math.max(0.03, fill * info.size.y)
            local body = { id = P .. "metal_body_" .. sx .. "x" .. sz, texture = molten(metal) }
            local parts = {}
            for k = 0, math.ceil(level) - 2 do parts[#parts + 1] = { id = body.id, texture = body.texture, offset = { y = k } } end
            parts[#parts + 1] = { id = body.id, texture = body.texture, offset = { y = level - 1 } }
            local def = { model = parts,
                          light = { color = "#ff8a3a", energy = 0.8 + fill, range = 4 }, range = 48 }
            show(id, info.min.x, info.min.y, info.min.z, def)
            now[id] = true
        end
    end
    for id in pairs(surfaces) do
        if not now[id] then show(id, 0, 0, 0, nil) end
    end
    surfaces = now
end
C.show_surfaces = show_surfaces

-- One step (every STEP seconds): pouring metal rises, cooling metal turns into an ingot.
local first = true
function C.step(dt)
    local b = all()
    local changed = false
    for k, basin in pairs(b) do
        local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if basin.metal and not basin.ready then
            if first and basin.pour and basin.faucet then stream(basin.faucet, basin.metal, true) end
            basin.left = (basin.left or 0) - dt
            if basin.pour then
                basin.pour = basin.pour - dt
                if basin.pour <= 0 then
                    basin.pour = nil
                    if basin.faucet then stream(basin.faucet, nil, false) end
                    basin.faucet = nil
                end
            end
            if basin.left <= 0 then
                local metal = smelter.metal(basin.metal)
                local mould = parts.by_kind[basin.mould]
                basin.ready = basin.output or (metal and mould and parts.result(mould, metal)) or nil
                basin.output = nil
                basin.left, basin.pour = nil, nil
                if not basin.ready then basin.metal = nil end
                tnx.play_sound("base:fire_extinguish", x + 0.5, y + 0.5, z + 0.5, 0.4, 1.0)
            end
            changed = true
            show_basin(x, y, z)
        elseif first then
            show_basin(x, y, z) -- after a load: show what the basin holds
        end
    end
    first = false
    show_surfaces()
    if changed then save() end
end

-- Takes what the basin holds back (breaking it): the mould and a ready ingot; metal still cooling is lost to the floor.
local function empty_out(x, y, z)
    local k = key(x, y, z)
    local basin = all()[k]
    if not basin then return {} end
    all()[k] = nil
    save()
    if basin.faucet then stream(basin.faucet, nil, false) end
    show_basin(x, y, z)
    local out = {}
    local mould = parts.by_kind[basin.mould]
    if mould then out[#out + 1] = mould.item end
    if basin.ready then out[#out + 1] = basin.ready end
    return out
end

-- An empty bucket on the faucet takes tank.BUCKET units of one metal: the preferred one when there is enough of it, else
-- the one there is most of. Gives what happened, for tests.
function C.fill(player, x, y, z)
    local c = C.source(x, y, z)
    if not c then return "no_smelter" end
    local have = tank.get(c.x, c.y, c.z)
    local preferred = tank.preferred(c.x, c.y, c.z)
    local metal = C.pick(have, preferred)
    if (have[metal] or 0) < tank.BUCKET then metal = C.pick(have) end
    if not metal or have[metal] < tank.BUCKET then return "bucket_low" end
    local m3 = tnx.inventory.fill_held(player, "metal:" .. metal, have[metal] / tank.BUCKET)
    if m3 <= 0 then return "bucket_low" end
    tank.take(c.x, c.y, c.z, metal, math.floor(m3 * tank.BUCKET + 0.5))
    smelter.gate(c.x, c.y, c.z)
    return "filled"
end

-- The player uses a basin: put a mould in, take the ingot, or take the mould back. Gives what happened, for tests.
function C.use(player, x, y, z, item)
    local k = key(x, y, z)
    local b = all()
    local basin = b[k]
    local result = "nothing"
    local incoming = parts.by_mould[item]
    if basin and basin.ready then
        tnx.inventory.give(player, basin.ready, 1)
        basin.ready, basin.metal = nil, nil
        result = "took_ingot"
    elseif (not basin or not basin.mould) and incoming and (tnx.inventory.count(player, item) or 0) > 0 then
        tnx.inventory.take(player, item, 1)
        b[k] = { mould = incoming }
        result = "mould_in"
    elseif basin and basin.mould and not basin.metal and (item == nil or item == "") then
        b[k] = nil
        local mould = parts.by_kind[basin.mould]
        if mould then tnx.inventory.give(player, mould.item, 1) end
        result = "mould_out"
    end
    if result ~= "nothing" then
        save()
        show_basin(x, y, z)
    end
    return result
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 then return end
    if e.block == C.BASIN then
        C.use(e.player, e.x, e.y, e.z, e.item)
    else
        local turn = C.faucet_turn(e.block)
        if not turn then return end
        -- an empty bucket is anything the game can fill with water
        if e.item and e.item ~= "" and not tnx.items.fluid(e.item) and tnx.items.filled(e.item, "tnx:water") then
            if C.fill(e.player, e.x, e.y, e.z) == "bucket_low" then tnx.players.message(e.player, "nordic_smithing.smelter.bucket_low") end
        else
            local result = C.pour(e.x, e.y, e.z, turn, e.player)
            if result == "locked" or result == "need_metal" or result == "unsupported_metal" then
                tnx.players.message(e.player, "nordic_smithing.casting." .. result)
            end
        end
    end
end)

tnx.on("block_changed", function(e)
    if e.old == C.BASIN and e.new ~= C.BASIN then
        for _, item in ipairs(empty_out(e.x, e.y, e.z)) do
            if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, 1) else tnx.items.drop(item, 1, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
        end
    elseif C.faucet_turn(e.old) and not C.faucet_turn(e.new) then
        stream({ x = e.x, y = e.y, z = e.z }, nil, false)
    end
end, { blocks = { "nordic_smithing:*" } })

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < C.STEP then return end
    C.step(elapsed)
    elapsed = 0
end)

-- A new world: read again and show everything again.
tnx.on("world_stopping", function() basins, shown, surfaces, first = nil, {}, {}, true end)

return C
