-- Dyredeler fra basens store dyr. `drops` byttes ut i hele, så basens egne drops står med her.
local A = "nordic_animals:"
local function d(item, chance, lo, hi) return { item = item, chance = chance, min = lo, max = hi, size = true } end
local meat, leather = "base:raw_meat", "base:leather"

tnx.modify_mob("base:bear", { drops = {
    d(meat, 1.0, 3, 5), d(leather, 1.0, 2, 3),
    d(A .. "fur", 1.0, 2, 3), d(A .. "bone", 1.0, 1, 2), d(A .. "sinew", 0.7, 1, 2), d(A .. "tallow", 0.8, 1, 2),
} })
tnx.modify_mob("base:moose", { drops = {
    d(meat, 1.0, 3, 5), d(leather, 1.0, 2, 3),
    d(A .. "bone", 0.8, 1, 2), d(A .. "sinew", 0.6, 1, 2), d(A .. "tallow", 0.5, 1, 2),
} })
tnx.modify_mob("base:cow", { drops = {
    d(meat, 1.0, 2, 3), d(leather, 1.0, 1, 2),
    d(A .. "bone", 0.6, 1, 2), d(A .. "sinew", 0.4, 1, 1), d(A .. "tallow", 0.5, 1, 1),
} })
