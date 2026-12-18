-- Filters. Sorter: right-click with an item in hand to let only that item through, with an empty hand to clear.
-- Other blocks (extractor, inserter, crate) keep right-click for their block screen; set their filter with
-- /nl_filter x y z [item]. A proper filter window comes later; transport.set_filter is the call it will use.
local TEXT = "nordic_logistics."
local FILTERED = {
    ["nordic_logistics:sorter"] = true,
    ["nordic_logistics:extractor"] = true,
    ["nordic_logistics:inserter"] = true,
    ["nordic_logistics:crate"] = true,
}

local function set(player, x, y, z, item)
    if item and item ~= "" then
        tnx.transport.set_filter(x, y, z, { allow = { item } })
        tnx.players.message(player, TEXT .. "filter_set", { item = item })
    else
        tnx.transport.set_filter(x, y, z, nil)
        tnx.players.message(player, TEXT .. "filter_cleared")
    end
end

-- A turned block has a suffix (sorter_rw): compare the base id.
local function base_id(block) return (tostring(block):gsub("_r[nesw]$", "")) end

tnx.on("block_used", function(e)
    if base_id(e.block) ~= "nordic_logistics:sorter" then return end
    set(e.player, e.x, e.y, e.z, e.item)
end)

tnx.register_command({ name = "nl_filter", usage = "x y z [item]", description = "Nordic Logistics: filter on a sorter, extractor, inserter or crate" })
tnx.on("command", function(e)
    if e.name ~= "nl_filter" then return end
    local a = e.args or {}
    local x, y, z = tonumber(a[1]), tonumber(a[2]), tonumber(a[3])
    if not (x and y and z) then return tnx.players.message(e.player, TEXT .. "filter_usage") end
    local block = tnx.world.get_block(x, y, z)
    if not FILTERED[base_id(block)] then return tnx.players.message(e.player, TEXT .. "no_filter_here") end
    set(e.player, x, y, z, a[4])
end)
