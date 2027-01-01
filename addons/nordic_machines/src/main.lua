-- Nordic Machines base: shared machine parts (casings in tiers 1-5, circuit boards, gears, motors, ...) that other
-- addons use in their recipes and multiblocks. The parts are data (blocks.json, items.json, recipes.json, made by
-- tools/lag_data.py), all marked on_demand: the game only shows a part when another addon orders it (API 1.106,
-- docs/Bestilte-deler.md in the game repo). An addon orders with "orders" in its mod.json, tnx.order(id) while it
-- loads, or simply by using the part by id in a recipe, machine or multiblock. A part that is ordered also orders
-- the parts it is made from.
--
-- This file opens the register nordic_machines:parts (tier, family and kind of every part), so another addon can ask
-- for "the casing for tier 3" without hard-coding ids, and adds /nm_orders (cheats on) to show what is ordered.
--
-- chimneys.lua holds the chimney and its filter, which are always there.
local catalog = require("catalog")
require("chimneys")
local PREFIX = "nordic_machines:"

tnx.register_extension_point({
    id = PREFIX .. "parts",
    description = "Machine parts in Nordic Machines base: tier (1-5), family and kind (block/item)",
    fields = { tier = "integer", family = "string", kind = "string" },
})
for _, part in ipairs(catalog.parts) do
    tnx.extend(PREFIX .. "parts", part.id, { tier = part.tier, family = part.family, kind = part.kind })
end

-- What the game decided: { ordered = n, hidden = n, mods = { "a", ... }, by = { [id] = { mod, ... } } }.
local function status()
    local out = { ordered = 0, hidden = 0, mods = {}, by = {} }
    local seen = {}
    for _, part in ipairs(catalog.parts) do
        if tnx.items.ordered(part.id) then
            out.ordered = out.ordered + 1
            local by = tnx.items.orders(part.id) or {}
            out.by[part.id] = by
            for _, mod in ipairs(by) do
                if not seen[mod] then
                    seen[mod] = true
                    out.mods[#out.mods + 1] = mod
                end
            end
        else
            out.hidden = out.hidden + 1
        end
    end
    return out
end

tnx.on("world_started", function()
    local s = status()
    tnx.log("info", string.format("nordic_machines: %d of %d parts ordered by %s", s.ordered, #catalog.parts,
        #s.mods > 0 and table.concat(s.mods, ", ") or "nobody"))
end)

tnx.register_command({ name = "nm_orders", usage = "", description = "nordic_machines.cmd.orders" })
tnx.on("command", function(e)
    if e.name ~= "nm_orders" then return end
    local s = status()
    if s.ordered == 0 then
        tnx.players.message(e.player, "nordic_machines.orders.none", { total = #catalog.parts })
        return
    end
    tnx.players.message(e.player, "nordic_machines.orders.summary", {
        ordered = s.ordered, total = #catalog.parts, hidden = s.hidden })
    for _, part in ipairs(catalog.parts) do
        local by = s.by[part.id]
        if by then
            tnx.players.message(e.player, "nordic_machines.orders.line", { part = part.id, by = table.concat(by, ", ") })
        end
    end
end)
