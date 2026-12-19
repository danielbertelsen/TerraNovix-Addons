-- Øks mot en stokk (høyreklikk) lager en avbarket stokk. Navnet på varianten følger materialet: base:oak_log -> stripped_log_oak.
local function stripped_of(id)
    local ns, name = id:match("^([%w_]+):([%w_]+)_log$")
    if not ns then return nil end
    local candidate = "nordic_building_blocks:stripped_log_" .. (ns == "base" and name or (ns .. "_" .. name))
    if tnx.world.block_exists(candidate) then return candidate end
    return nil
end

tnx.on("item_used", function(e)
    if not e.has_target or not e.item or not e.item:match("_axe$") then return end
    local b = tnx.world.get_block(e.x, e.y, e.z)
    local stripped = stripped_of(b)
    if not stripped then return end
    tnx.world.set_block(e.x, e.y, e.z, stripped)
    tnx.play_sound("base:block_break_wood", e.x + 0.5, e.y + 0.5, e.z + 0.5)
end)
