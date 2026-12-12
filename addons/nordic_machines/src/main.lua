-- Nordic Machines base: shared machine parts (casings in tiers 1-5, circuit boards, gears, motors, ...) that other
-- addons use in their recipes and multiblocks. The parts themselves are data (blocks.json, items.json, recipes.json,
-- made by tools/lag_data.py). This file opens two registers:
--   nordic_machines:parts   every part with tier and family, so an addon can ask "the casing for tier 3".
--   nordic_machines:orders  what other addons order. Until the core can hide unordered items (proposal in
--                           docs/API-forslag.md), everything is shown; /nm_orders shows what would be hidden.
local catalog = require("catalog")
local orders = require("orders")
local PREFIX = "nordic_machines:"

tnx.register_extension_point({
    id = PREFIX .. "parts",
    description = "Machine parts in Nordic Machines base: tier (1-5), family and kind (block/item)",
    fields = { tier = "integer", family = "string", kind = "string" },
})
for _, part in ipairs(catalog.parts) do
    tnx.extend(PREFIX .. "parts", part.id, { tier = part.tier, family = part.family, kind = part.kind })
end

-- Another addon orders parts with (optional_depends or depends on nordic_machines in its mod.json):
--   tnx.extend("nordic_machines:orders", "<its id>:parts", { items = { "nordic_machines:machine_casing_t1" } })
tnx.register_extension_point({
    id = PREFIX .. "orders",
    description = "Parts another addon needs: items = list of nordic_machines ids. Parts in their recipes come along.",
    fields = { items = "table", note = "string?" },
})

local function collect()
    local list = {}
    for _, entry in ipairs(tnx.extensions.list(PREFIX .. "orders")) do
        list[#list + 1] = { mod = entry.mod, items = entry.data.items or {} }
    end
    return list
end

local function report()
    local wanted = collect()
    local result = orders.resolve(catalog.parts, wanted)
    for _, bad in ipairs(result.unknown) do
        tnx.log("nordic_machines: " .. bad.mod .. " orders " .. tostring(bad.item) .. ", which is not a part")
    end
    return wanted, result
end

tnx.on("world_started", function()
    local wanted, result = report()
    local mods = {}
    for _, order in ipairs(wanted) do mods[#mods + 1] = order.mod end
    tnx.log(string.format("nordic_machines: %d of %d parts ordered by %s", result.count, result.total,
        #mods > 0 and table.concat(mods, ", ") or "nobody"))
end)

tnx.register_command({ name = "nm_orders", usage = "", description = "nordic_machines.cmd.orders" })
tnx.on("command", function(e)
    if e.name ~= "nm_orders" then return end
    local wanted, result = report()
    if #wanted == 0 then
        tnx.players.message(e.player, "nordic_machines.orders.none", { total = result.total })
        return
    end
    local mods = {}
    for _, order in ipairs(wanted) do mods[#mods + 1] = order.mod end
    tnx.players.message(e.player, "nordic_machines.orders.summary", {
        ordered = result.count, total = result.total, addons = table.concat(mods, ", "),
        hidden = result.total - result.count,
    })
    for _, part in ipairs(catalog.parts) do
        local by = result.by[part.id]
        if by then
            tnx.players.message(e.player, "nordic_machines.orders.line", { part = part.id, by = table.concat(by, ", ") })
        end
    end
end)
