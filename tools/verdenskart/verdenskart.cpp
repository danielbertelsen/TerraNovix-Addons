// Verdenskart: lager en verden med basen og addonene du gir, med den ekte generatoren fra spillrepoet (uten Godot),
// og skriver biomkart, snitt gjennom berget og tall om biomer og huler. Bygg med bygg.sh.
//
//   verdenskart --spill <terranovix> --ut <mappe> [--addon <addons/x/src>]... [--seed N] [--valg mod#valg=0]...
//               [--vidde 4096] [--steg 8] [--snitt-lengde 384] [--snitt-topp 320] [--uten-hooks] [--punkt x,z]...
//
// Ut:  biomer.ppm      kartet sett ovenfra, ett biom per farge, skygget etter høyde (forklaring i tall.txt)
//      snitt_<biom>.ppm  et loddrett snitt (x-retning) gjennom et sted midt i hvert addon-biom: svart = hulrom
//      tall.txt        andel av landet per biom, og per addon-biom: hulrom og blokker under bakken per høydebånd
// Gjør om til PNG med verdenskart_png.py.
#include "verden.h"

#include <set>
#include <sstream>

namespace fs = std::filesystem;

struct Rgb {
	uint8_t r, g, b;
};
static Rgb hash_color(const std::string &s) {
	uint32_t h = 2166136261u;
	for (const char c : s) h = (h ^ uint8_t(c)) * 16777619u;
	return { uint8_t(60 + (h & 0xFF) % 170), uint8_t(60 + ((h >> 8) & 0xFF) % 170), uint8_t(60 + ((h >> 16) & 0xFF) % 170) };
}
static Rgb biome_color(const std::string &name) {
	static const std::map<std::string, Rgb> fixed = {
		{ "base:ocean", { 30, 60, 140 } }, { "base:coast", { 225, 210, 150 } }, { "base:peaks", { 235, 235, 240 } },
		{ "base:plains", { 140, 190, 90 } }, { "base:forest", { 40, 110, 40 } }, { "base:swamp", { 80, 100, 60 } },
		{ "base:desert", { 230, 200, 100 } }, { "base:tundra", { 200, 220, 220 } }, { "base:volcano", { 120, 30, 20 } },
		{ "nordic_biomes:pine_heath", { 170, 140, 70 } }, { "nordic_biomes:bilberry_spruce_forest", { 20, 70, 50 } },
		{ "nordic_biomes:birch_hillside", { 150, 200, 120 } }, { "nordic_biomes:oak_grove", { 60, 140, 30 } },
		{ "nordic_biomes:bog", { 120, 90, 60 } }, { "nordic_biomes:highlands", { 150, 150, 160 } },
		{ "nordic_biomes:mountain_plateau", { 110, 110, 120 } }, { "nordic_biomes:hill_pasture", { 190, 220, 110 } },
		{ "nordic_biomes:hay_meadow", { 230, 220, 80 } }, { "nordic_biomes:vidda", { 205, 190, 150 } },
	};
	auto it = fixed.find(name);
	return it != fixed.end() ? it->second : hash_color(name);
}

struct Image {
	int w, h;
	std::vector<Rgb> px;
	Image(int w_, int h_) : w(w_), h(h_), px(size_t(w_) * size_t(h_), Rgb{ 0, 0, 0 }) {}
	void set(int x, int y, Rgb c) {
		if (x >= 0 && y >= 0 && x < w && y < h) px[size_t(y) * size_t(w) + size_t(x)] = c;
	}
	void save(const std::string &path) const {
		std::ofstream o(path, std::ios::binary);
		o << "P6\n" << w << " " << h << "\n255\n";
		o.write(reinterpret_cast<const char *>(px.data()), std::streamsize(px.size() * 3));
	}
};

static std::string safe(const std::string &s) {
	std::string r;
	for (const char c : s) r += (c == ':' || c == '/') ? '_' : c;
	return r;
}

int main(int argc, char **argv) {
	std::string game, out = "verdenskart-ut";
	std::vector<std::string> addons;
	std::map<std::string, GenOption> opts;
	uint32_t seed = 4242;
	int width = 4096, step = 8, slice_len = 384, slice_top = 320;
	bool hooks = true;
	std::vector<std::pair<int, int>> points; // --punkt x,z: egne snitt i tillegg til ett per addon-biom
	for (int i = 1; i < argc; i++) {
		const std::string a = argv[i];
		const auto next = [&]() { return i + 1 < argc ? std::string(argv[++i]) : std::string(); };
		if (a == "--spill") game = next();
		else if (a == "--ut") out = next();
		else if (a == "--addon") addons.push_back(next());
		else if (a == "--seed") seed = uint32_t(std::stoul(next()));
		else if (a == "--vidde") width = std::stoi(next());
		else if (a == "--steg") step = std::stoi(next());
		else if (a == "--snitt-lengde") slice_len = std::stoi(next());
		else if (a == "--snitt-topp") slice_top = std::stoi(next());
		else if (a == "--uten-hooks") hooks = false;
		else if (a == "--punkt") {
			const std::string v = next();
			const size_t c = v.find(',');
			points.push_back({ std::stoi(v.substr(0, c)), std::stoi(v.substr(c + 1)) });
		}
		else if (a == "--valg") {
			const std::string v = next();
			const size_t eq = v.find('=');
			GenOption o;
			o.kind = GenOption::Bool;
			o.number = eq == std::string::npos ? 1 : std::stod(v.substr(eq + 1));
			opts[v.substr(0, eq)] = o;
		} else {
			std::printf("ukjent valg %s\n", a.c_str());
			return 2;
		}
	}
	if (game.empty()) {
		std::printf("mangler --spill <sti til terranovix>\n");
		return 2;
	}
	fs::create_directories(out);

	VkWorld world;
	world.game = game, world.addons = addons, world.seed = seed, world.opts = opts, world.hooks = hooks;
	world.build();
	Setup &s = *world.s;
	std::ostringstream log;
	log << world.log;
	const TerrainGenerator &gen = *s.gen;

	// 1. The map from above.
	const int n = width / step, half = width / 2;
	Image map(n, n);
	std::map<std::string, long> count;
	std::map<std::string, std::pair<long, long>> centre; // the sum of positions per biome, to find a typical spot
	std::vector<std::string> names(size_t(n) * size_t(n));
	long land = 0;
	for (int j = 0; j < n; j++)
		for (int i = 0; i < n; i++) {
			const int wx = -half + i * step, wz = -half + j * step;
			const TerrainSample q = gen.sample(wx, wz);
			std::string name = gen.biome_name(q.biome);
			if (name.empty()) name = "rolle#" + std::to_string(int(q.biome));
			names[size_t(j) * size_t(n) + size_t(i)] = name;
			count[name]++;
			if (q.biome != Biome::Ocean) land++;
			Rgb c = biome_color(name);
			const float shade = std::clamp(0.55f + float(q.height - DEFAULT_SEA_LEVEL) / 160.0f, 0.4f, 1.25f);
			c = { uint8_t(std::min(255.0f, c.r * shade)), uint8_t(std::min(255.0f, c.g * shade)), uint8_t(std::min(255.0f, c.b * shade)) };
			if (q.water > q.height && q.biome != Biome::Ocean) c = { 50, 90, 200 }; // rivers and lakes
			map.set(i, j, c);
		}
	map.save(out + "/biomer.ppm");

	std::ostringstream t;
	t << "seed " << seed << ", " << width << " x " << width << " blokker rundt (0,0), steg " << step << "\n" << log.str() << "\n";
	t << "Biomer (andel av alle punkter / av land) og farge i kartet:\n";
	std::vector<std::pair<long, std::string>> sorted;
	for (const auto &[k, v] : count) sorted.push_back({ v, k });
	std::sort(sorted.rbegin(), sorted.rend());
	for (const auto &[v, k] : sorted) {
		const Rgb c = biome_color(k);
		char line[200];
		std::snprintf(line, sizeof line, "  %-40s %6.2f %%  %6.2f %% av land   rgb(%d,%d,%d)\n", k.c_str(), 100.0 * v / (double(n) * n),
				k == "base:ocean" ? 0.0 : 100.0 * v / std::max(1L, land), c.r, c.g, c.b);
		t << line;
	}

	// 2. For each addon biome: the spot nearest to the middle of the map whose neighbours (r = 8 samples) are the same biome.
	std::map<std::string, std::pair<int, int>> spot;
	for (const auto &[v, k] : sorted) {
		if (k.rfind("base:", 0) == 0 || k.rfind("rolle#", 0) == 0) continue;
		long best = -1;
		for (int j = 8; j < n - 8; j++)
			for (int i = 8; i < n - 8; i++) {
				if (names[size_t(j) * size_t(n) + size_t(i)] != k) continue;
				bool all = true;
				for (int d = -8; d <= 8 && all; d += 4)
					all = names[size_t(j) * size_t(n) + size_t(i + d)] == k && names[size_t(j + d) * size_t(n) + size_t(i)] == k;
				if (!all) continue;
				const long dist = long(i - n / 2) * (i - n / 2) + long(j - n / 2) * (j - n / 2);
				if (best < 0 || dist < best) best = dist, spot[k] = { -half + i * step, -half + j * step };
			}
	}

	for (size_t i = 0; i < points.size(); i++) spot["punkt_" + std::to_string(points[i].first) + "_" + std::to_string(points[i].second)] = points[i];

	// 3. A slice and a count of the ground under each spot.
	const BlockId water = s.id("base:water"), lava = s.id("base:lava");
	std::map<BlockId, Rgb> block_rgb = {
		{ s.id("base:stone"), { 120, 120, 120 } }, { s.id("base:deepstone"), { 80, 80, 90 } }, { s.id("base:dirt"), { 120, 85, 50 } },
		{ s.id("base:grass"), { 80, 160, 60 } }, { water, { 40, 80, 220 } }, { lava, { 255, 110, 0 } },
		{ s.id("base:ice"), { 120, 230, 230 } }, { s.id("nordic_biomes:marble"), { 235, 225, 200 } }, { s.id("base:snow"), { 245, 245, 255 } }, { s.id("base:gravel"), { 150, 140, 130 } },
		{ s.id("base:sand"), { 220, 200, 140 } }, { s.id("base:granite"), { 160, 110, 100 } }, { s.id("base:slate"), { 70, 80, 90 } },
		{ s.id("base:coal_ore"), { 30, 30, 30 } }, { s.id("base:iron_ore"), { 190, 140, 110 } }, { s.id("base:copper_ore"), { 200, 110, 60 } },
	};
	const auto rgb_of = [&](BlockId b) {
		auto it = block_rgb.find(b);
		if (it != block_rgb.end()) return it->second;
		const Rgb c = hash_color(s.registry.name_of(b));
		block_rgb[b] = c;
		return c;
	};
	const int top_chunk = (slice_top + CHUNK_SIZE - 1) / CHUNK_SIZE;
	t << "\nUnder hvert addon-biom (snitt gjennom stedet, og 3 x 3 chunker rundt det, y 0.." << top_chunk * CHUNK_SIZE - 1 << "):\n";
	for (const auto &[k, p] : spot) {
		const auto [sx, sz] = p;
		const int x0 = sx - slice_len / 2;
		Image img(slice_len, slice_top);
		std::map<int, ColumnRef> cols;
		std::map<std::tuple<int, int, int>, std::unique_ptr<Chunk>> chunks;
		const auto get_chunk = [&](int cx, int cy, int cz) -> const Chunk & {
			auto key = std::make_tuple(cx, cy, cz);
			auto it = chunks.find(key);
			if (it != chunks.end()) return *it->second;
			auto c = std::make_unique<Chunk>();
			c->pos = { cx, cy, cz };
			gen.generate(*c);
			return *(chunks[key] = std::move(c));
		};
		for (int x = 0; x < slice_len; x++) {
			const int wx = x0 + x;
			const int h = gen.sample(wx, sz).height;
			for (int y = 0; y < slice_top; y++) {
				const Chunk &c = get_chunk(floor_div(wx, CHUNK_SIZE), y / CHUNK_SIZE, floor_div(sz, CHUNK_SIZE));
				const BlockId b = c.get(floor_mod(wx, CHUNK_SIZE), y % CHUNK_SIZE, floor_mod(sz, CHUNK_SIZE));
				Rgb col;
				if (b == AIR) col = y >= h ? Rgb{ 180, 210, 240 } : Rgb{ 0, 0, 0 };
				else col = rgb_of(b);
				if (y == DEFAULT_SEA_LEVEL && b == AIR && y >= h) col = { 150, 170, 200 };
				img.set(x, slice_top - 1 - y, col);
			}
		}
		img.save(out + "/snitt_" + safe(k) + ".ppm");

		// The ground of 3 x 3 chunk columns around the spot: open space under the surface per band of 16, and blocks.
		const int ccx = floor_div(sx, CHUNK_SIZE), ccz = floor_div(sz, CHUNK_SIZE);
		std::map<int, std::pair<long, long>> band; // y/16 -> (open, solid) under the ground
		std::map<std::string, long> under;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++)
				for (int cy = 0; cy < top_chunk; cy++) {
					const Chunk &c = get_chunk(ccx + dx, cy, ccz + dz);
					for (int lz = 0; lz < CHUNK_SIZE; lz++)
						for (int lx = 0; lx < CHUNK_SIZE; lx++) {
							const int wx = (ccx + dx) * CHUNK_SIZE + lx, wz = (ccz + dz) * CHUNK_SIZE + lz;
							const int h = gen.sample(wx, wz).height;
							for (int ly = 0; ly < CHUNK_SIZE; ly++) {
								const int wy = cy * CHUNK_SIZE + ly;
								if (wy >= h - 1) break;
								const BlockId b = c.get(lx, ly, lz);
								auto &bd = band[wy / 16];
								if (b == AIR || b == water || b == lava) bd.first++;
								else bd.second++;
								if (b != AIR) under[s.registry.name_of(b)]++;
							}
						}
				}
		t << "\n" << k << " ved (" << sx << ", " << sz << "), bakken " << gen.sample(sx, sz).height << ":\n  hulrom per høydebånd (luft/vann/lava under bakken):";
		for (const auto &[b, v] : band) {
			const long tot = v.first + v.second;
			if (tot == 0) continue;
			char cell[40];
			std::snprintf(cell, sizeof cell, " %d-%d:%.1f%%", b * 16, b * 16 + 15, 100.0 * v.first / tot);
			t << cell;
		}
		t << "\n  blokker under bakken:";
		std::vector<std::pair<long, std::string>> ub;
		for (const auto &[b, v] : under) ub.push_back({ v, b });
		std::sort(ub.rbegin(), ub.rend());
		for (size_t i = 0; i < ub.size() && i < 14; i++) t << " " << ub[i].second << "=" << ub[i].first;
		t << "\n";
	}
	std::ofstream(out + "/tall.txt") << t.str();
	std::fputs(t.str().c_str(), stdout);
	return 0;
}
