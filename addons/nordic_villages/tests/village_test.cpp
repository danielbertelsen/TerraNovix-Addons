// Nordic Villages: the real worldgen.json in the real generator (no Godot). Checks that the villages load, that the timber house
// (exported with the structure tool, punkt 304) is part of them when Nordic Building Blocks is loaded, that it is skipped with a
// warning when it is not, and that villages are still built either way.
//
//   tests/kjor_tester.sh <terranovix-checkout>
#include "gen_test_util.h"
#include "core/regionmap.h"
#include "core/worldmap.h"
#include "core/mod/world/worldgen_spec.h"

#include <fstream>
#include <set>
#include <sstream>

static std::string ROOT; // the addon repo

static std::string slurp(const std::string &p) {
	std::ifstream f(p, std::ios::binary);
	std::stringstream s;
	s << f.rdbuf();
	return s.str();
}

// Every "ns:name" string of a JSON text whose namespace is `ns`.
static std::set<std::string> ids_of(const std::string &text, const std::string &ns) {
	std::set<std::string> out;
	const std::string key = "\"" + ns + ":";
	for (size_t p = text.find(key); p != std::string::npos; p = text.find(key, p + 1)) {
		const size_t e = text.find('"', p + 1);
		out.insert(text.substr(p + 1, e - p - 1));
	}
	return out;
}

static ModFiles villages() {
	ModFiles m;
	m.folder = "nordic_villages";
	const std::string dir = ROOT + "/addons/nordic_villages/src/";
	for (const char *f : { "mod.json", "blocks.json", "worldgen.json" }) m.files.push_back({ f, slurp(dir + f) });
	return m;
}

static ModFiles building_blocks(const std::set<std::string> &ids) {
	std::string blocks;
	for (const std::string &i : ids) blocks += std::string(blocks.empty() ? "" : ",") + "{\"id\":\"" + i + "\"}";
	ModFiles m;
	m.folder = "nordic_building_blocks";
	m.files.push_back({ "mod.json", R"({"id":"nordic_building_blocks","api":1})" });
	m.files.push_back({ "blocks.json", "{\"blocks\":[" + blocks + "]}" });
	return m;
}

static void run(bool with_bb) {
	std::printf(with_bb ? "with Nordic Building Blocks\n" : "without Nordic Building Blocks\n");
	const std::string wg = slurp(ROOT + "/addons/nordic_villages/src/worldgen.json");
	std::vector<std::string> base_ids;
	for (const std::string &i : ids_of(wg, "base")) base_ids.push_back(i);
	std::set<std::string> bb = ids_of(wg, "nordic_building_blocks");
	Setup s;
	std::vector<ModFiles> mods = { villages() };
	if (with_bb) mods.push_back(building_blocks(bb));
	s.build(mods, 4242, base_ids);
	CHECK_MSG(s.loaded("nordic_villages"), s.why("nordic_villages"));
	for (const std::string &w : s.warnings) std::printf("  warning: %s\n", w.c_str());
	bool house = false;
	for (const auto &t : s.ts.templates) house = house || t.id == "nordic_villages:timber_house";
	CHECK(house == with_bb);
	size_t skipped = 0;
	for (const std::string &w : s.warnings) skipped += w.find("timber_house") != std::string::npos;
	CHECK((skipped == 0) == with_bb);
	CHECK(s.ts.bridges.size() == 5); // the five kinds of bridge (API 1.192), base blocks only
	for (const std::string &w : s.warnings) CHECK(w.find("bridge") == std::string::npos);
	size_t sites = 0;
	std::mutex gate_m;
	s.gen->set_structure_gate([&](const VillageSite &) {
		std::lock_guard<std::mutex> lock(gate_m);
		sites++;
		return true;
	});
	const BlockId roof = s.id("nordic_building_blocks:tile_roof"), wall = s.id("base:oak_planks"), stone = s.id("base:stone");
	const Region r = make_region(*s.gen, -24, -24, 48, 48, 10, 0, true);
	size_t roofs = roof ? count_block(r, roof) : 0;
	std::printf("  gate calls %zu, roof blocks %zu, oak planks %zu, stone %zu\n", sites, roofs, count_block(r, wall), count_block(r, stone));
	CHECK(count_block(r, wall) > 200);
	CHECK(with_bb ? roofs > 20 : roofs == 0);
}

// The tunnel portal (turf roof) in a base:regions world: the tunnel type loads with both structures, and the chunks at a tunnel
// mouth hold the portal while the road through it stays open.
static void run_portal() {
	std::printf("tunnel portal\n");
	const std::string wg = slurp(ROOT + "/addons/nordic_villages/src/worldgen.json");
	std::vector<std::string> base_ids;
	for (const std::string &i : ids_of(wg, "base")) base_ids.push_back(i);
	Setup s;
	s.ts.world_type = REGION_WORLD_TYPE;
	s.build({ villages() }, 1643506164u, base_ids);
	CHECK_MSG(s.loaded("nordic_villages"), s.why("nordic_villages"));
	for (const std::string &w : s.warnings) CHECK_MSG(w.find("tunnel") == std::string::npos, w);
	CHECK(s.gen->settings().tunnels.size() == 1);
	CHECK(s.gen->settings().tunnels[0].portal_tmpl >= 0 && s.gen->settings().tunnels[0].portal_tmpl_diagonal >= 0);
	const WorldMap &W = s.gen->region_cache()->world(*s.gen);
	const BlockId eave = s.id("base:spruce_planks");
	int looked = 0, with_portal = 0, blocked = 0;
	for (const RoadOrder &o : W.tunnels) {
		if (o.type < 0 || o.supports.size() != 2) continue;
		const int x0 = int(std::floor(std::min(o.x0, o.x1))) - 16, x1 = int(std::floor(std::max(o.x0, o.x1))) + 16;
		const int z0 = int(std::floor(std::min(o.z0, o.z1))) - 16, z1 = int(std::floor(std::max(o.z0, o.z1))) + 16;
		const int cx = floor_div(x0, CHUNK_SIZE), cz = floor_div(z0, CHUNK_SIZE);
		const Region r = make_region(*s.gen, cx, cz, floor_div(x1, CHUNK_SIZE) - cx + 1, floor_div(z1, CHUNK_SIZE) - cz + 1, s.gen->settings().height_chunks, 0, true);
		looked++;
		with_portal += count_block(r, eave) > 100;
		// the road stays open from mouth to mouth: two blocks of air above the gravel along the middle (it may bend in to the portals)
		const std::vector<MapRoad::Pt> &pts = W.roads[size_t(o.road)].pts;
		for (int k = o.a; k < o.b; k++) {
			const MapRoad::Pt &a = pts[size_t(k)], &b = pts[size_t(k) + 1];
			const float len = std::hypot(b.x - a.x, b.z - a.z);
			for (float u = k == o.a ? 2.0f : 0.5f; u < len - (k + 1 == o.b ? 2.0f : 0.0f); u += 1.0f) {
				const float t = u / len;
				const int x = int(std::floor(a.x + (b.x - a.x) * t)), z = int(std::floor(a.z + (b.z - a.z) * t));
				const int y = s.gen->settings().sea_level + int(std::floor(a.y + (b.y - a.y) * t));
				blocked += region_get(r, x, y, z) != AIR && region_get(r, x, y + 1, z) != AIR;
			}
		}
		if (looked >= 6) break;
	}
	std::printf("  tunnels %zu, looked at %d, with a portal %d, blocked road cells %d\n", W.tunnels.size(), looked, with_portal, blocked);
	CHECK(looked > 0 && with_portal == looked);
	CHECK(blocked == 0);
}

int main(int argc, char **argv) {
	ROOT = argc > 1 ? argv[1] : ".";
	run(true);
	run(false);
	run_portal();
	if (failures) std::printf("%d FEIL\n", failures);
	else std::printf("OK\n");
	return failures ? 1 : 0;
}
