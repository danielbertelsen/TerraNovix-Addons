-- Test of the order logic (src/orders.lua) and the catalog (src/catalog.lua). No game needed:
--   lua tests/test_orders.lua src        (Lua 5.4, run from addons/nordic_machines)
local src = (arg and arg[1]) or "src"
local function load_module(name)
    local chunk = assert(loadfile(src .. "/" .. name .. ".lua"))
    return chunk()
end
local catalog = load_module("catalog")
local orders = load_module("orders")
local P = "nordic_machines:"
local failures, checks = 0, 0

local function check(ok, what)
    checks = checks + 1
    if not ok then
        failures = failures + 1
        print("FEIL: " .. what)
    end
end

local index = {}
for _, part in ipairs(catalog.parts) do index[part.id] = part end

-- The catalog: unique ids, tiers 1-5, every own input exists, no cycles, casings in all five tiers.
local seen = {}
for _, part in ipairs(catalog.parts) do
    check(not seen[part.id], "dobbel id " .. part.id)
    seen[part.id] = true
    check(part.tier >= 1 and part.tier <= 5, "tier utenfor 1-5: " .. part.id)
    check(part.kind == "block" or part.kind == "item", "ukjent slag: " .. part.id)
    for input in pairs(part.inputs) do
        if input:sub(1, #P) == P then check(index[input] ~= nil, part.id .. " bruker ukjent del " .. input) end
    end
end
local state = {}
local function acyclic(id)
    if state[id] == "done" then return true end
    if state[id] == "busy" then return false end
    state[id] = "busy"
    for input in pairs(index[id].inputs) do
        if index[input] and not acyclic(input) then return false end
    end
    state[id] = "done"
    return true
end
for _, part in ipairs(catalog.parts) do check(acyclic(part.id), "oppskriftene går i ring ved " .. part.id) end
for tier = 1, 5 do check(index[P .. "machine_casing_t" .. tier] ~= nil, "mangler maskinblokk tier " .. tier) end
for tier = 1, 5 do check(index[P .. "circuit_board_t" .. tier] ~= nil, "mangler kretskort tier " .. tier) end
-- A part's tier is never below the tier of a part it is made from.
for _, part in ipairs(catalog.parts) do
    for input in pairs(part.inputs) do
        local i = index[input]
        if i then check(i.tier <= part.tier, part.id .. " (tier " .. part.tier .. ") lages av " .. input .. " (tier " .. i.tier .. ")") end
    end
end

-- No orders: nothing ordered, everything would be hidden.
local none = orders.resolve(catalog.parts, {})
check(none.count == 0, "uten bestillinger skal ingenting være bestilt")
check(#orders.hidden(catalog.parts, none) == #catalog.parts, "uten bestillinger skjules alt")

-- Daniel's example 1: Nordic Ores orders casing tier 1 -> tier 2-5 stay hidden; its ingredients come along.
local one = orders.resolve(catalog.parts, { { mod = "nordic_ores", items = { P .. "machine_casing_t1" } } })
check(one.ordered[P .. "machine_casing_t1"], "t1 bestilt")
check(one.ordered[P .. "plate_iron"] and one.ordered[P .. "bolts"], "ingrediensene til t1 følger med")
for tier = 2, 5 do check(not one.ordered[P .. "machine_casing_t" .. tier], "t" .. tier .. " skal være skjult") end
check(one.count == 3, "t1 gir nøyaktig 3 deler (blokk, plate, bolter), fikk " .. one.count)

-- Daniel's example 2: Ores orders tier 1, another addon tier 1-5 -> all tiers shown, t1 lists both.
local all = {}
for tier = 1, 5 do all[#all + 1] = P .. "machine_casing_t" .. tier end
local two = orders.resolve(catalog.parts, {
    { mod = "nordic_ores", items = { P .. "machine_casing_t1" } },
    { mod = "addon2", items = all },
})
for tier = 1, 5 do check(two.ordered[P .. "machine_casing_t" .. tier], "t" .. tier .. " skal vises") end
local by = two.by[P .. "machine_casing_t1"]
check(#by == 2 and by[1] == "nordic_ores" and by[2] == "addon2", "t1 bestilt av begge, i lasterekkefølge")

-- Ordering tier 5 alone pulls the lower casings in, since each tier is built from the one below.
local five = orders.resolve(catalog.parts, { { mod = "x", items = { P .. "machine_casing_t5" } } })
check(five.ordered[P .. "machine_casing_t1"] and five.ordered[P .. "aurora_crystal"], "t5 trekker med t1 og nordlyskrystall")

-- Unknown ids are reported, not ordered; ordering twice gives the addon once.
local bad = orders.resolve(catalog.parts, { { mod = "x", items = { P .. "nope", P .. "gear_iron", P .. "gear_iron" } } })
check(#bad.unknown == 1 and bad.unknown[1].item == P .. "nope", "ukjent id meldes")
check(#bad.by[P .. "gear_iron"] == 1, "samme addon telles en gang")
check(bad.count == 2, "tannhjul + jernplate")

print(string.format("%d av %d sjekker OK (%d deler i katalogen)", checks - failures, checks, #catalog.parts))
if failures > 0 then error(failures .. " feil") end
