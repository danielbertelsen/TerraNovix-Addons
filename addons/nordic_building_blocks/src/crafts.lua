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
        type = "process",
        station = bench,
        needs = { "spinning" },
        time = 2,
        ingredients = { { item = "base:wool", count = 1 } },
        result = { item = "nordic_animals:string", count = 3 },
    })
    tnx.register_recipe({
        id = "nordic_building_blocks:spin_sinew",
        type = "process",
        station = bench,
        needs = { "spinning" },
        time = 2,
        ingredients = { { item = "nordic_animals:sinew", count = 2 } },
        result = { item = "nordic_animals:string", count = 3 },
    })
end
