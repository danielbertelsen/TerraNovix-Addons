-- Build help for the smelter: ghost blocks (build.preview, API 1.57) of the brick box for a chosen size, and "build it
-- for me" from the player's inventory (build.place). multiblock.plan does not work for a frame multiblock (there is no
-- single pattern), so the cells are worked out here.
--
-- The box goes behind the controller as seen from the player: n cells deep, centred sideways, with the controller in the
-- bottom row of the inside. The engine accepts any box from 1x1x1 to 3x3x3 inside with the controller in a face.
local B = {}

local BRICKS = "nordic_smithing:smelter_bricks"
local GHOST = "smelter"

B.shown = {} -- player -> { x, y, z, n, ax, az }

-- Direction away from the player along the larger horizontal axis.
function B.direction(ctrl, px, pz)
    local dx, dz = ctrl.x + 0.5 - px, ctrl.z + 0.5 - pz
    if math.abs(dx) >= math.abs(dz) then return dx >= 0 and 1 or -1, 0 end
    return 0, dz >= 0 and 1 or -1
end

-- The inside corners of the box for size n.
function B.inside(ctrl, n, ax, az)
    local lo = { y = ctrl.y }
    local hi = { y = ctrl.y + n - 1 }
    local side = -math.floor((n - 1) / 2)
    if ax ~= 0 then
        lo.x, hi.x = math.min(ctrl.x + ax, ctrl.x + ax * n), math.max(ctrl.x + ax, ctrl.x + ax * n)
        lo.z, hi.z = ctrl.z + side, ctrl.z + side + n - 1
    else
        lo.z, hi.z = math.min(ctrl.z + az, ctrl.z + az * n), math.max(ctrl.z + az, ctrl.z + az * n)
        lo.x, hi.x = ctrl.x + side, ctrl.x + side + n - 1
    end
    return lo, hi
end

-- Every brick of the shell (not the controller, and no roof: the smelter is open at the top), as build.preview /
-- build.place cells.
function B.cells(ctrl, n, ax, az)
    local lo, hi = B.inside(ctrl, n, ax, az)
    local cells = {}
    for x = lo.x - 1, hi.x + 1 do
        for y = lo.y - 1, hi.y do
            for z = lo.z - 1, hi.z + 1 do
                local shell = x < lo.x or x > hi.x or y < lo.y or y > hi.y or z < lo.z or z > hi.z
                if shell and not (x == ctrl.x and y == ctrl.y and z == ctrl.z) then
                    cells[#cells + 1] = { x = x, y = y, z = z, block = BRICKS }
                end
            end
        end
    end
    return cells
end

-- How many bricks are still missing (glass counts as a wall, but not in a corner or edge, where only bricks do).
function B.missing(cells)
    local n = 0
    for _, c in ipairs(cells) do
        if tnx.world.get_block(c) ~= BRICKS then n = n + 1 end
    end
    return n
end

local function player_pos(player)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player then return p end
    end
end

-- Shows the box of size n at the controller for the player. Keeps the direction it had, unless the size is new.
function B.show(player, ctrl, n)
    local was = B.shown[player]
    local ax, az
    if was and was.x == ctrl.x and was.y == ctrl.y and was.z == ctrl.z then
        ax, az = was.ax, was.az
    else
        local p = player_pos(player)
        if not p then return end
        ax, az = B.direction(ctrl, p.x, p.z)
    end
    B.shown[player] = { x = ctrl.x, y = ctrl.y, z = ctrl.z, n = n, ax = ax, az = az }
    tnx.build.preview(player, GHOST, B.cells(ctrl, n, ax, az))
end

function B.hide(player)
    if B.shown[player] then
        B.shown[player] = nil
        tnx.build.clear_preview(player, GHOST)
    end
end

-- The cells of the box the player sees now at this controller, or nil.
function B.current(player, ctrl)
    local s = B.shown[player]
    if not s or s.x ~= ctrl.x or s.y ~= ctrl.y or s.z ~= ctrl.z then return nil end
    return B.cells(ctrl, s.n, s.ax, s.az), s.n
end

-- Places the missing bricks of the box the player sees, from the player's inventory. Gives build.place's answer or nil.
function B.build(player, ctrl)
    local cells = B.current(player, ctrl)
    if not cells then return nil end
    return tnx.build.place(cells, { from = "player:" .. player, max = 128 })
end

-- A finished box: the ghost has done its job.
function B.formed(ctrl)
    for player, s in pairs(B.shown) do
        if s.x == ctrl.x and s.y == ctrl.y and s.z == ctrl.z then B.hide(player) end
    end
end

-- A ghost whose controller is gone (broken, replaced): hide it. Called twice a second from the window's tick.
function B.prune()
    for player, s in pairs(B.shown) do
        if tnx.world.get_block(s) ~= "nordic_smithing:smelter_controller" then B.hide(player) end
    end
end

function B.reset() B.shown = {} end

return B
