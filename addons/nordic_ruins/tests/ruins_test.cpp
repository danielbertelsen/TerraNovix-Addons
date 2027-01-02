// Nordic Ruins: the addon in the real generator (no Godot). Every kind of building loads without a warning and turns up in a
// normal world, its chests are there when the chunks are made, and how close together the ruins lie is printed.
//
//   tests/kjor_tester.sh <terranovix-checkout>
//   ruins_test <addon repo> <seed> [dump folder]     (with a folder: the blocks round the first of each building, to draw them)
#include "gen_test_util.h"

#include <cmath>
#include <fstream>
#include <map>
#include <set>
#include <sstream>

static std::string slurp(const std::string &p) {
	std::ifstream f(p, std::ios::binary);
	std::stringstream s;
	s << f.rdbuf();
	return s.str();
}

int main(int argc, char **argv) {
	if (argc < 3) return 2;
	const std::string dir = std::string(argv[1]) + "/addons/nordic_ruins/src/", dump = argc > 3 ? argv[3] : "";
	const uint32_t seed = uint32_t(std::stoul(argv[2]));
	ModFiles m;
	m.folder = "nordic_ruins";
	for (const auto &e : std::filesystem::recursive_directory_iterator(dir))
		if (e.is_regular_file()) m.files.push_back({ e.path().string().substr(dir.size()), slurp(e.path().string()) });
	for (ModFile &f : m.files)
		if (f.path == "main.lua") f.data = "require(\"surface\") require(\"sea\")"; // the places under the ground have depths_test
	// Every base block the buildings name (slabs, stairs and turned blocks are made by the game; here they are stubs).
	const std::string text = slurp(dir + "ruins.lua");
	std::set<std::string> ids;
	for (size_t p = text.find("base:"); p != std::string::npos; p = text.find("base:", p + 1)) {
		const size_t e = text.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789_", p + 5);
		ids.insert(text.substr(p, e - p));
	}
	std::set<std::string> terrain(BASE_TERRAIN_BLOCK_NAMES, BASE_TERRAIN_BLOCK_NAMES + TB_COUNT);
	std::vector<std::string> extra;
	for (const std::string &i : ids)
		if (!terrain.count(i)) extra.push_back(i);
	Setup s;
	s.ts.world_type = REGION_WORLD_TYPE;
	s.build({ m }, seed, extra);
	CHECK_MSG(s.loaded("nordic_ruins"), s.why("nordic_ruins"));
	if (!s.loaded("nordic_ruins")) return 1;
	for (const std::string &w : s.warnings)
		if (w.find("nordic_ruins") != std::string::npos) CHECK_MSG(false, w);

	const BlockId chest = s.id("base:chest");
	const int half = 3072; // 6 x 6 km
	std::map<std::string, int> count;
	size_t total = 0, placed = 0;
	std::vector<TerrainGenerator::Piece> pieces;
	std::vector<TerrainGenerator::CarveBox> boxes;
	for (size_t f = 0; f < s.ts.structures.size(); f++) {
		const StructureFeature &sf = s.ts.structures[f];
		const std::string id = s.ts.templates[size_t(sf.tmpl)].id;
		if (id.rfind("nordic_ruins:", 0) != 0) continue;
		placed++;
		for (int cz = -half / sf.spacing; cz < half / sf.spacing; cz++)
			for (int cx = -half / sf.spacing; cx < half / sf.spacing; cx++) {
				if (!s.gen->structure_plan(f, cx, cz, pieces, boxes)) continue;
				total++;
				if (count[id]++) continue;
				// The first of its kind: make the chunks and look for its chests.
				const TerrainGenerator::Piece &p = pieces[0];
				const Region r = make_region(*s.gen, floor_div(p.x - 48, CHUNK_SIZE), floor_div(p.z - 48, CHUNK_SIZE), 7, 7, 24, 0, true);
				size_t want = 0;
				for (const auto &l : s.ts.templates[size_t(p.tmpl)].loot) (void)l, want++;
				CHECK_MSG(count_block(r, chest) >= want && want > 0, id);
				if (dump.empty()) continue;
				std::ofstream out(dump + "/" + id.substr(id.find(':') + 1) + ".txt");
				for (int y = p.y - 2; y < p.y + 46; y++)
					for (int z = p.z - 48; z <= p.z + 48; z++)
						for (int x = p.x - 48; x <= p.x + 48; x++) {
							const BlockId b = region_get(r, x, y, z);
							if (b != AIR && b != KEEP) out << x - p.x << ' ' << y - p.y << ' ' << z - p.z << ' ' << s.registry.get(b).id << '\n';
						}
			}
	}
	const double km2 = double(2 * half) * double(2 * half) / 1e6;
	std::printf("seed %u: %zu kinds placed, %zu ruins on %.1f km2 (%.1f per km2, about one per %.0f x %.0f blocks, sea included)\n", seed, placed, total, km2,
			double(total) / km2, std::sqrt(km2 * 1e6 / double(total ? total : 1)), std::sqrt(km2 * 1e6 / double(total ? total : 1)));
	for (size_t f = 0; f < s.ts.structures.size(); f++) {
		const std::string id = s.ts.templates[size_t(s.ts.structures[f].tmpl)].id;
		if (id.rfind("nordic_ruins:", 0) == 0) std::printf("  %-28s %d\n", id.c_str(), count[id]);
	}
	for (const char *k : { "wreck_0", "wreck_1", "wreck_2", "net_0", "net_1" }) CHECK_MSG(count["nordic_ruins:" + std::string(k)] > 0, k);
	CHECK(placed == 77 && total > 120 && count.size() >= 40);
	return failures ? 1 : 0;
}
