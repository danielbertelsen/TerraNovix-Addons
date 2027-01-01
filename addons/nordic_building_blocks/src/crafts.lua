-- Oppskrifter som trenger gjenstander fra Nordic Animals (valgfri avhengighet): stearin og spinning.
-- Uten Animals finnes blokkene (stearinlys, rokk) likevel, men disse oppskriftene registreres ikke.
if tnx.mods.is_loaded("nordic_animals") then
    local bench = "base:workbench"
    tnx.register_recipe({
        id = "nordic_building_blocks:candle",
        type = "shaped",
        station = bench,
        pattern = { "S", "T" },
        key = { S = "nordic_animals:string", T = "nordic_animals:tallow" },
        result = { item = "nordic_building_blocks:candle", count = 2 },
    })
    -- rokka gir mer snor enn håndarbeid ved benken (Animals har en treg oppskrift uten rokk)
    tnx.register_recipe({
        id = "nordic_building_blocks:spin_wool",
        type = "shapeless",
        station = bench,
        needs = { "spinning" },
        ingredients = { { item = "base:wool", count = 1 } },
        result = { item = "nordic_animals:string", count = 1 }, -- three times the bench (3 wool a string), as for sinew
    })
    tnx.register_recipe({
        id = "nordic_building_blocks:spin_sinew",
        type = "shapeless",
        station = bench,
        needs = { "spinning" },
        ingredients = { { item = "nordic_animals:sinew", count = 1 } }, -- twice the bench (2 sinew a string)
        result = { item = "nordic_animals:string", count = 1 },
    })
else
    -- alone: tallow from the meat you have and a stick for the wick
    tnx.register_recipe({
        id = "nordic_building_blocks:candle",
        type = "shaped",
        station = "base:workbench",
        pattern = { "S", "M" },
        key = { S = "base:stick", M = "base:raw_meat" },
        result = { item = "nordic_building_blocks:candle", count = 2 },
    })
end
