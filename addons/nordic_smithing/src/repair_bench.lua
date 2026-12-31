-- Repair equipment in the selected hotbar slot, preserving its other stack data.
local P = "nordic_smithing:"
local TEXT = "nordic_smithing.repair."
local STEEL = { P .. "steel_ingot" }
if tnx.mods.is_loaded("nordic_machines") then
    STEEL[#STEEL + 1] = "nordic_machines:steel_ingot"
end

local materials = {
    { prefix = "base:primitive_", life = 40, costs = { "base:pebble" } },
    { prefix = "base:stone_", life = 131, costs = { "base:stone" } },
    { prefix = "base:copper_", life = 160, costs = { "base:copper_ingot" } },
    { prefix = "base:iron_", life = 250, costs = { "base:iron_ingot" } },
    { prefix = "base:gold_", life = 32, costs = { "base:gold_ingot" } },
    { prefix = "base:diamond_", life = 1561, costs = { "base:diamond" } },
    { prefix = P .. "bronze_", life = 200, costs = { P .. "bronze_ingot" }, armor = true },
    { prefix = P .. "steel_", life = 500, costs = STEEL, armor = true },
}
if tnx.mods.is_loaded("nordic_enemies") then -- monster_gear.lua
    materials[#materials + 1] = { prefix = P .. "draug_iron_", life = 700, costs = { "nordic_enemies:draug_iron" } }
    materials[#materials + 1] = { prefix = P .. "troll_hide_", life = 700, costs = { "nordic_enemies:troll_hide" }, armor = true }
end
for _, level in ipairs(require("gear_levels")) do
    materials[#materials + 1] = { prefix = P .. level.name .. "_", life = level.life, costs = { level.ingot }, armor = level.armor ~= nil }
end
local tool_types = { "pickaxe", "axe", "shovel", "sword" }
local armor_types = { head = "helmet", chest = "chestplate", legs = "leggings", feet = "boots" }
local equipment = {}
for _, material in ipairs(materials) do
    for _, tool in ipairs(tool_types) do
        equipment[material.prefix .. tool] = material
    end
    if material.armor then
        for _, piece in pairs(armor_types) do
            equipment[material.prefix .. piece] = material
        end
    end
end

local function copy_data(stack)
    local data = {}
    for key, value in pairs(stack.data or {}) do data[key] = value end
    return data
end

local function repair(player, item)
    local inv = tnx.inventory.list(player)
    local held = inv and tnx.inventory.get(player, inv.selected)
    local material = held and held.item == item and equipment[held.item]
    if not material or held.count ~= 1 then return "unsupported" end

    local data = copy_data(held)
    local wear = tonumber(data.wear) or 0
    if wear <= 0 then return "fine" end

    for _, cost in ipairs(material.costs) do
        if (tnx.inventory.count(player, cost) or 0) > 0 then
            tnx.inventory.take(player, cost, 1)
            data.wear = math.max(0, wear - math.max(1, math.floor(material.life / 4)))
            tnx.inventory.set_slot_data(player, inv.selected, data)
            return "repaired"
        end
    end
    return "no_material"
end

tnx.on("block_used", function(e)
    if e.block ~= P .. "repair_bench" or (e.frame or 0) ~= 0 then return end
    local result = repair(e.player, e.item)
    if result == "repaired" then
        tnx.play_sound("base:block_break_stone", e.x + 0.5, e.y + 0.5, e.z + 0.5, 0.5, 1.6)
    end
    tnx.players.message(e.player, TEXT .. result)
end)

-- The core tracks wear on tools and shields. Track armor made by this addon on mob hits.
tnx.on("before_player_damage", function(e)
    if e.cause ~= "mob" or e.amount <= 0 then return end
    local broke = false
    for slot, piece in pairs(armor_types) do
        local stack = tnx.inventory.get(e.player, slot)
        local material = stack and equipment[stack.item]
        if material and material.armor and stack.item == material.prefix .. piece then
            local data = copy_data(stack)
            data.wear = (tonumber(data.wear) or 0) + 1
            if data.wear >= material.life then
                tnx.inventory.take_slot(e.player, slot, 1)
                broke = true
            else
                tnx.inventory.set_slot_data(e.player, slot, data)
            end
        end
    end
    if broke then tnx.players.message(e.player, TEXT .. "armor_broke") end
end)
