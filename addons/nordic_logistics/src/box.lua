-- What the big tank and the big storage share: who stands at a controller, which way it faces, and the hologram to build by.
local M = { REACH2 = 36 }

function M.player_at(player, s)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            if dx * dx + dy * dy + dz * dz <= M.REACH2 then return p end
        end
    end
end
function M.can_use(player, s, block)
    return tnx.world.get_block(s.x, s.y, s.z) == block and M.player_at(player, s) ~= nil
        and tnx.areas.can("player:" .. player, "use", { x = s.x, y = s.y, z = s.z }).allowed
end

-- The side of the box the controller c shows out from.
function M.outside(c, info)
    local lo, hi = info.min, info.max
    if c.x < lo.x then return "west" elseif c.x > hi.x then return "east" elseif c.z < lo.z then return "north" elseif c.z > hi.z then return "south" end
    return c.y > hi.y and "up" or "down"
end
function M.gauge_id(prefix, c) return (prefix .. c.x .. "_" .. c.y .. "_" .. c.z):gsub("-", "m") .. "" end

function M.preview(player, s, multiblock, ghost)
    local p = M.player_at(player, s)
    local dx, dz = s.x + 0.5 - p.x, s.z + 0.5 - p.z -- the box goes behind the controller, seen from the player
    local side = math.abs(dx) >= math.abs(dz) and (dx >= 0 and "east" or "west") or (dz >= 0 and "south" or "north")
    local plan = tnx.multiblock.plan(multiblock, s.x, s.y, s.z, { size = { x = s.size, y = s.size, z = s.size }, side = side })
    tnx.build.preview(player, ghost, plan.cells, { seconds = 600 })
end

return M
