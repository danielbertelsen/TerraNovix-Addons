-- Farge-oppskrifter: fargestoffene (#nordic_farming:dyes) kommer fra Nordic Farming, som er en valgfri avhengighet.
-- Uten Farming finnes fargede blokker likevel (kreativ/juks), men de kan ikke farges i spillet.
-- Oppskriftene står i dye_recipes.lua (generert av tools/lag_data.py).
if tnx.mods.is_loaded("nordic_farming") then
    for _, recipe in ipairs(require("dye_recipes")) do
        tnx.register_recipe(recipe)
    end
end
