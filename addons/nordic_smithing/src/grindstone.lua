-- The grindstone (0.10.0): right-click it with a worn tool in your hand and one ingot of the tool's metal in your bag, and
-- the tool is ground back part of the way (a quarter of its life per ingot). The wear lives in the stack's data (`wear`).
local P = "nordic_smithing:"
local TEXT = "nordic_smithing.grind."
local G = { BLOCK = P .. "grindstone", SHARE = 0.25 }

-- material -> { prefix of the tool ids, life of a tool, ingots it takes }
local STEEL = { P .. "steel_ingot" }
if tnx.mods.is_loaded("nordic_machines") then STEEL[#STEEL + 1] = "nordic_machines:steel_ingot" end
G.MATERIALS = {
    { prefix = "base:copper_", life = 160, ingots = { "base:copper_ingot" } },
    { prefix = "base:iron_", life = 250, ingots = { "base:iron_ingot" } },
    { prefix = "base:gold_", life = 32, ingots = { "base:gold_ingot" } },
    { prefix = P .. "bronze_", life = 200, ingots = { P .. "bronze_ingot" } },
    { prefix = P .. "steel_", life = 500, ingots = STEEL },
}
G.TYPES = { pickaxe = true, axe = true, shovel = true, sword = true }

-- What a held item is: its material entry, or nil (not a tool of ours or the base's metals; heads and armour do not count).
function G.material(item)
    if type(item) ~= "string" then return nil end
    for _, m in ipairs(G.MATERIALS) do
        if item:sub(1, #m.prefix) == m.prefix and G.TYPES[item:sub(#m.prefix + 1)] then return m end
    end
end

-- Grinds the held tool. Gives what happened: "ground", "no_tool", "fine" (not worn) or "no_ingot".
function G.use(player)
    local held = tnx.inventory.held(player)
    local m = held and G.material(held.item)
    if not m then return "no_tool" end
    local data = {}
    for k, v in pairs(held.data or {}) do data[k] = v end
    local wear = tonumber(data.wear) or 0
    if wear <= 0 then return "fine" end
    local ingot
    for _, id in ipairs(m.ingots) do
        if (tnx.inventory.count(player, id) or 0) > 0 then ingot = id; break end
    end
    if not ingot then return "no_ingot" end
    tnx.inventory.take(player, ingot, 1)
    data.wear = math.max(0, wear - math.max(1, math.floor(m.life * G.SHARE)))
    tnx.inventory.set_held_data(player, data)
    return "ground"
end

tnx.on("block_used", function(e)
    if e.block ~= G.BLOCK or (e.frame or 0) ~= 0 then return end
    local why = G.use(e.player)
    if why == "ground" then
        tnx.play_sound("base:block_break_stone", e.x + 0.5, e.y + 0.5, e.z + 0.5, 0.5, 1.6)
    else
        tnx.players.message(e.player, TEXT .. why)
    end
end)

return G
