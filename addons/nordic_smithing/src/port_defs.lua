local P = "nordic_smithing:"
local D = {
    FLUID = P .. "configurable_fluid_hatch",
    ITEM = P .. "configurable_item_hatch",
    STATE = P .. "hatch_settings",
}
D.kinds = {
    [D.FLUID] = { fluid = true, resource = "tnx:fluid", rate = 2, default = "liquid_fuel" },
    [D.ITEM] = { fluid = false, resource = "tnx:items", rate = 8, default = "charge" },
}

tnx.register_component_type({
    id = D.STATE,
    fields = {
        direction = { type = "enum", values = { "in", "out" }, default = "in" },
        target = { type = "enum", values = { "liquid_fuel", "metal", "charge", "solid_fuel" }, default = "charge" },
        filter = { type = "string", default = "" },
    },
})

for _, id in ipairs({ D.FLUID, D.ITEM }) do
    local kind = D.kinds[id]
    tnx.register_grid_node({
        block = id, resource = kind.resource, role = "valve", rate = kind.rate,
        ports = { north = "in", south = "out" }, slots = kind.fluid and 1 or 4,
    })
    tnx.set_components(id, { components = { [D.STATE] = { target = kind.default } } })
end

return D
