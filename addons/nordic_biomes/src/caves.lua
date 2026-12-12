-- Hulepynt: mose på gulvet, røtter fra taket nær overflaten, istapper i isgrottene og dryppstein i marmorgrottene.
-- Hulene selv er data (`caves` i worldgen.json). Kroken pynter alle hulrom under addonens biomer, også grunnspillets
-- huler. Den ser på et utvalg kolonner per chunk, ikke alle, så den koster lite.
--
-- Kroken må være en ren funksjon av chunken: bare `g` og lokale variabler (se docs/Moddutvikling.md, Hooks).

local P = "nordic_biomes:"

local LAND = {}
for _, k in ipairs({ "pine_heath", "bilberry_spruce_forest", "birch_hillside", "oak_grove", "bog", "highlands",
		"hill_pasture", "hay_meadow", "mountain_plateau", "vidda" }) do
	LAND[#LAND + 1] = P .. k
end

-- Biomer der overflaten er jord med røtter og mose under (ikke snaufjell og høyfjell).
local SOIL = {}
for _, k in ipairs({ "pine_heath", "bilberry_spruce_forest", "birch_hillside", "oak_grove", "bog", "hill_pasture", "hay_meadow" }) do
	SOIL[P .. k] = true
end

local ROCK = {
	["base:stone"] = true, ["base:deepstone"] = true, ["base:granite"] = true, ["base:slate"] = true,
	["base:ice"] = true, [P .. "marble"] = true, [P .. "mountain_rock"] = true,
}
local CEILING_SOIL = { ["base:dirt"] = true, ["base:clay"] = true, [P .. "peat"] = true }

local COLUMNS = 160     -- kolonner per chunk som ses på
local ROOT_DEPTH = 14   -- røtter henger fra tak som er høyst så dypt under bakken
local MOSS_DEPTH = 40   -- mose på gulv som er høyst så dypt

local function air(id) return id == "air" or id == "base:air" end

-- Gulv: `below` er den faste blokka, `y` er lufta over den.
local function floor(g, x, y, z, below, depth, biome)
	local r = g.random(1, 100)
	if below == P .. "marble" then
		if r <= 22 then g.set(x, y, z, P .. "dripstone") end
	elseif below == "base:ice" then
		return
	elseif SOIL[biome] and depth <= MOSS_DEPTH and ROCK[below] then
		if r <= 45 then g.set(x, y - 1, z, P .. "cave_moss") end
	elseif r <= 4 then
		g.set(x, y, z, "base:pebbles")
	end
end

-- Tak: `above` er den faste blokka, `y` er lufta under den.
local function ceiling(g, x, y, z, above, depth, biome)
	local r = g.random(1, 100)
	if above == "base:ice" then
		if r <= 35 then g.set(x, y, z, P .. "icicle") end
	elseif above == P .. "marble" then
		if r <= 30 then g.set(x, y, z, P .. "dripstone") end
	elseif SOIL[biome] and depth <= ROOT_DEPTH and (ROCK[above] or CEILING_SOIL[above]) then
		if r <= 40 then g.set(x, y, z, P .. "hanging_roots") end
	end
end

tnx.on_generate({ stage = "final", y_min = 40, y_max = 430, biomes = LAND }, function(g)
	local top_y = g.y0 + g.size - 1
	-- Chunker som ligger helt over bakken (luft og fjelltopper rundt) hoppes over etter ni prøver.
	local highest = -1
	for i = 0, 2 do
		for j = 0, 2 do
			highest = math.max(highest, g.surface(g.x0 + i * 15 + 1, g.z0 + j * 15 + 1).height)
		end
	end
	if highest - 3 <= g.y0 then return end
	for _ = 1, COLUMNS do
		local x = g.x0 + g.random(0, g.size - 1)
		local z = g.z0 + g.random(0, g.size - 1)
		local s = g.surface(x, z)
		local y1 = math.min(top_y, s.height - 3)
		if y1 > g.y0 then
			local prev = g.get(x, g.y0, z)
			for y = g.y0 + 1, y1 do
				local id = g.get(x, y, z)
				if air(id) and (ROCK[prev] or CEILING_SOIL[prev]) then
					floor(g, x, y, z, prev, s.height - y, s.biome)
				elseif air(prev) and (ROCK[id] or CEILING_SOIL[id]) then
					ceiling(g, x, y - 1, z, id, s.height - y, s.biome)
				end
				prev = id
			end
		end
	end
end)
