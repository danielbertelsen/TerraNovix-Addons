-- The alloys of the smithy: mixed in the tank by themselves as soon as it holds the parts of one (like a recipe). Units are
-- ingots' worth, so 3 copper + 1 tin gives 4 bronze. Steel also uses a piece of coke from the input (the carbon; coke is
-- made from coal at the workbench), so plain iron stays iron unless the player puts coke in.
-- Another addon can add an alloy with tnx.extend("nordic_smithing:alloys", ...) (docs/Utvide-smelteverket.md).
local A = { list = {}, by_id = {} }

local P = "nordic_smithing:"
-- Steel ingots: ours always exists (items.json); with Nordic Machines its steel ingot counts too (tool and armour recipes
-- take either from the tag nordic_smithing:steel_ingots) and is what the smelter makes.
local MACHINES = tnx.mods.is_loaded("nordic_machines")
local STEEL = MACHINES and "nordic_machines:steel_ingot" or (P .. "steel_ingot")
if MACHINES then tnx.add_to_tag("nordic_smithing:steel_ingots", { STEEL }) end

-- id, metals it is made of (units), what comes out (units), coal from the fuel buffer, the ingot and its colour
local DEFS = {
    { id = "bronze", parts = { copper = 3, tin = 1 }, units = 4, ingot = P .. "bronze_ingot", color = "#d9a05a" },
    { id = "brass", parts = { copper = 3, zinc = 1 }, units = 4, ingot = P .. "brass_ingot", color = "#e8c25a" },
    { id = "steel", parts = { iron = 4 }, units = 4, item = P .. "coke", ingot = STEEL, color = "#c4ccd6" },
}
for _, a in ipairs(DEFS) do
    A.list[#A.list + 1] = a
    A.by_id[a.id] = a
end
A.COKE = P .. "coke"
A.STEEL = STEEL

return A
