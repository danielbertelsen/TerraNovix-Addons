// Nordic Ruins, under the ground: every place, put together by the real engine (no Godot). For each main piece and some seeds: it is made,
// the great chest is there once, nothing but the entrance opens into the rock, and every floor larger than a corner is reached on foot
// (one block up or down per step, ladders climbed), and no lantern or torch is in the air. A part that fails is named.
//
//   tests/kjor_tester.sh <terranovix-checkout>
//   depths_test <addon repo> <core> world <seed> <regions> [other addons ...]                    (real land, see world())
//   depths_test <addon repo> <core> dump <main piece> <seed> <file> [other addons ...]   (the blocks of one place, to draw it)
#include "gen_test_util.h"
#include "core/terrain/caveplan.h"
#include "core/terrain/place_layout.h"
#include "core/worldmap/worldmap.h"

#include <set>
#include <unordered_map>

namespace {

std::string slurp(const std::string &p) {
	std::ifstream f(p, std::ios::binary);
	return { std::istreambuf_iterator<char>(f), {} };
}

// "nordic_ruins:mine_coal_shaft" -> "mine shaft": a fault is told once, not once per look.
std::string kind(const std::string &id) {
	const size_t a = id.find('_', id.find(':')), b = a == std::string::npos ? a : id.find('_', a + 1);
	return b == std::string::npos ? id : id.substr(0, a) + id.substr(b);
}

// The ids in a blocks.json, with the turned ones of the blocks that turn.
std::vector<std::string> ids_in(const std::string &text) {
	std::vector<std::string> out;
	for (size_t p = text.find("\"id\": \""); p != std::string::npos; p = text.find("\"id\": \"", p + 1)) out.push_back(text.substr(p + 7, text.find('"', p + 7) - p - 7));
	return out;
}

using P3 = std::array<int, 3>;
constexpr BlockId ROCK = 65535;

struct Grid {
	PlaceBox b{};
	std::vector<BlockId> c;
	std::vector<uint8_t> part; // number of the part + 1, 0 = outside
	size_t at(int x, int y, int z) const { return size_t(x - b.x0) + size_t(b.x1 - b.x0 + 1) * (size_t(z - b.z0) + size_t(b.z1 - b.z0 + 1) * size_t(y - b.y0)); }
	BlockId get(int x, int y, int z) const { return b.holds(x, y, z) ? c[at(x, y, z)] : ROCK; }
	int piece(int x, int y, int z) const { return b.holds(x, y, z) ? part[at(x, y, z)] - 1 : -1; }
};

struct Place {
	Setup s;
	std::set<BlockId> soft; // what one walks through or over
	std::map<std::string, int> main; // place -> number in ts.structures

	Place(const std::string &repo, const std::string &core, const std::vector<std::string> &others) {
		ModPackage pkg;
		std::string e;
		std::vector<std::string> base = ids_in(slurp(core + "/game/mods/base/blocks.json"));
		for (const std::string &o : others) {
			ModFiles m; // the blocks only
			m.folder = o;
			m.files.push_back({ "mod.json", "{\"id\":\"" + o + "\",\"api\":1}" });
			m.files.push_back({ "blocks.json", slurp(repo + "/addons/" + o + "/src/blocks.json") });
			pkg.mods.push_back(m);
		}
		CHECK_MSG(pkg.add_directory(repo + "/addons/nordic_ruins/src", e), e);
		for (ModFile &f : pkg.mods.back().files)
			if (f.path == "main.lua") f.data = "require(\"depths.main\")"; // the ruins on the surface have ruins_test
		std::set<std::string> terrain(BASE_TERRAIN_BLOCK_NAMES, BASE_TERRAIN_BLOCK_NAMES + TB_COUNT);
		std::vector<std::string> extra;
		for (const std::string &i : base)
			if (!terrain.count(i)) extra.push_back(i);
		s.before_resolve = [&](BlockRegistry &r) {
			for (const char *n : { "rune_stone", "skull", "bones", "beam", "old_rails", "old_cart", "bars" }) { // as the game makes them: south, west, north, east
				const std::string id = std::string("nordic_ruins:") + n;
				for (const char *v : { "_rw", "_rn", "_re" }) {
					BlockType t;
					t.id = id + v;
					r.add(t);
				}
				const char *turn[] = { "", "_rw", "_rn", "_re", "" };
				for (int k = 0; k < 4; k++) r.set_turn(r.find(id + turn[k]), r.find(id + turn[k + 1]));
			}
		};
		s.ts.world_type = REGION_WORLD_TYPE;
		const auto t0 = std::chrono::steady_clock::now();
		s.build(pkg.mods, 1, extra);
		std::printf("loaded in %.0f ms\n", std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count());
		CHECK_MSG(s.loaded("nordic_ruins"), s.why("nordic_ruins"));
		for (const std::string &w : s.warnings)
			if (w.find("nordic_ruins") != std::string::npos) CHECK_MSG(false, w);
		for (const char *n : { "base:torch", "base:pebbles", "base:fern", "base:ladder", "nordic_ruins:bones", "nordic_ruins:rubble", "nordic_ruins:old_rails", "nordic_ruins:cobweb",
					 "nordic_ruins:hanging_lantern", "nordic_ruins:hanging_meat", "nordic_ruins:beam", "nordic_ruins:fur_bed", "nordic_ruins:embers", "nordic_ruins:skull", "nordic_ruins:prop",
					 "nordic_biomes:hanging_roots", "nordic_biomes:dripstone", "nordic_biomes:icicle", "nordic_biomes:glow_mushroom", "nordic_biomes:glow_lichen", "nordic_biomes:cave_crystal" })
			for (const char *v : { "", "_rw", "_rn", "_re" })
				if (const BlockId b = s.id(std::string(n) + v); b != AIR) soft.insert(b);
		for (int i = 0; i < int(s.ts.structures.size()); i++)
			if (s.ts.structures[size_t(i)].place.on) main[s.ts.templates[size_t(s.ts.structures[size_t(i)].tmpl)].id] = i;
	}

	const StructureTemplate &tmpl(int t) const { return s.ts.templates[size_t(t)]; }
	bool make(int f, uint32_t seed, PlaceLayout &L) const { return make_place(s.ts.structures[size_t(f)].place, s.ts.structures[size_t(f)].tmpl, s.ts.templates, seed, L); }

	BlockId turned(BlockId id, int rot) const {
		std::string n = s.registry.get(id).id;
		static const char *V[] = { "", "_rw", "_rn", "_re" };
		int k = 0;
		for (int i = 1; i < 4; i++)
			if (n.size() > 3 && n.compare(n.size() - 3, 3, V[i]) == 0) k = i, n.resize(n.size() - 3);
		if (s.id(n + "_rw") == AIR) return id;
		return s.id(n + V[(k + rot) & 3]);
	}

	Grid stamp(const PlaceLayout &L) const {
		Grid g;
		g.b = L.box;
		g.c.assign(size_t(L.box.x1 - L.box.x0 + 1) * size_t(L.box.y1 - L.box.y0 + 1) * size_t(L.box.z1 - L.box.z0 + 1), ROCK);
		g.part.assign(g.c.size(), 0);
		for (size_t i = 0; i < L.boxes.size(); i++) {
			const PlaceBox &b = L.boxes[i];
			for (int y = b.y0; y <= b.y1; y++)
				for (int z = b.z0; z <= b.z1; z++)
					for (int x = b.x0; x <= b.x1; x++) g.part[g.at(x, y, z)] = uint8_t(i + 1);
		}
		for (const PlaceLayout::Piece &p : L.pieces) {
			const StructureTemplate &t = tmpl(p.tmpl);
			for (int y = 0; y < t.sy; y++)
				for (int z = 0; z < t.sz; z++)
					for (int x = 0; x < t.sx; x++) {
						const BlockId id = t.cells[size_t(x) + size_t(z) * size_t(t.sx) + size_t(y) * size_t(t.sx) * size_t(t.sz)];
						if (id == KEEP) continue;
						const int dx = x - t.ax, dz = z - t.az;
						const int rx = p.rot == 0 ? dx : p.rot == 1 ? -dz : p.rot == 2 ? -dx : dz, rz = p.rot == 0 ? dz : p.rot == 1 ? dx : p.rot == 2 ? -dz : -dx;
						g.c[g.at(p.x + rx, p.y + y - t.ay, p.z + rz)] = id == AIR ? AIR : turned(id, p.rot);
					}
		}
		return g;
	}

	// Names what is wrong with one place; `told` keeps a part from being named twice.
	void check(int f, uint32_t seed, std::map<std::string, int> &told, int &floors, int &parts) {
		const std::string name = tmpl(s.ts.structures[size_t(f)].tmpl).id;
		PlaceLayout L;
		CHECK_MSG(make(f, seed, L), name + " was not made with seed " + std::to_string(seed));
		if (L.pieces.empty()) return;
		parts += int(L.boxes.size());
		int great = 0;
		for (const PlaceLayout::Piece &p : L.pieces)
			for (const auto &l : tmpl(p.tmpl).loot) great += l.table.find("treasure") != std::string::npos || l.table.find("hoard") != std::string::npos;
		CHECK_MSG(great == 1, name + ": great chests " + std::to_string(great));
		const Grid g = stamp(L);
		const BlockId ladder = s.id("base:ladder");
		const auto free = [&](int x, int y, int z) { const BlockId b = g.get(x, y, z); return b == AIR || soft.count(b); };
		const auto stands = [&](const P3 &p) { return free(p[0], p[1], p[2]) && free(p[0], p[1] + 1, p[2]) && !free(p[0], p[1] - 1, p[2]); };
		std::set<P3> seen;
		std::vector<P3> q;
		const auto go = [&](const P3 &e) { if (seen.insert(e).second) q.push_back(e); };
		const auto spread = [&](size_t i) {
			for (; i < q.size(); i++) {
				const P3 p = q[i];
				for (int d = 0; d < 4; d++)
					for (int up = -1; up <= 1; up++) {
						const P3 e{ p[0] + PLACE_DX[d], p[1] + up, p[2] + PLACE_DZ[d] };
						if (stands(e) && !(up == 1 && !free(p[0], p[1] + 2, p[2])) && !(up == -1 && !free(e[0], e[1] + 2, e[2]))) go(e);
					}
				for (int up = -1; up <= 1; up += 2) // a ladder
					if (g.get(p[0], p[1] + (up < 0 ? -1 : 0), p[2]) == ladder && free(p[0], p[1] + up, p[2])) go({ p[0], p[1] + up, p[2] });
			}
		};
		const BlockId lantern = s.id("nordic_ruins:hanging_lantern"), torch = s.id("base:torch");
		go({ L.x, L.y, L.z });
		CHECK(stands(q[0]));
		spread(0);
		for (int y = g.b.y0; y <= g.b.y1; y++)
			for (int z = g.b.z0; z <= g.b.z1; z++)
				for (int x = g.b.x0; x <= g.b.x1; x++) {
					const int pc = g.piece(x, y, z);
					const BlockId light = g.get(x, y, z);
					if (light != AIR && (light == lantern && g.get(x, y + 1, z) == AIR || light == torch && g.get(x, y - 1, z) == AIR)) {
						const std::string who = pc < 0 ? "?" : tmpl(L.pieces[size_t(pc)].tmpl).id;
						if (!told[kind(who) + " light"]++) CHECK_MSG(false, who + " has a lantern or a torch in the air in " + name);
					}
					if (free(x, y, z))
						for (int d = 0; d < 6; d++) {
							const int ex = x + (d == 0) - (d == 1), ey = y + (d == 2) - (d == 3), ez = z + (d == 4) - (d == 5);
							if (g.piece(ex, ey, ez) >= 0 || (ex - L.x) * PLACE_DX[L.dir] + (ez - L.z) * PLACE_DZ[L.dir] == 1) continue;
							const std::string who = pc < 0 ? "?" : tmpl(L.pieces[size_t(pc)].tmpl).id;
							if (!told[kind(who) + " leak"]++) CHECK_MSG(false, who + " is open to the rock in " + name);
						}
					if (!stands({ x, y, z })) continue;
					floors++;
					if (seen.count({ x, y, z })) continue;
					const size_t from = q.size();
					go({ x, y, z });
					spread(from);
					if (pc < 0 || q.size() - from < (y - L.boxes[size_t(pc)].y0 > 4 ? 25 : 10)) continue; // tables, and ledges high up in the rock
					const std::string who = tmpl(L.pieces[size_t(pc)].tmpl).id;
					if (!told[kind(who)]++) CHECK_MSG(false, who + ": " + std::to_string(q.size() - from) + " floor cells not reached, first at " + std::to_string(x - L.boxes[size_t(pc)].x0) + "," + std::to_string(y - L.boxes[size_t(pc)].y0) + "," + std::to_string(z - L.boxes[size_t(pc)].z0) + " turn " + std::to_string(L.pieces[size_t(pc)].rot) + " in " + name + " seed " + std::to_string(seed));
				}
	}
};

// Real land: the places of some regions of a base:regions world. Every block stands as planned, no cave and no water opens into a place
// through its walls, and the space before the entrance hangs together with a cave.
int world(const std::string &repo, const std::string &core, uint32_t seed, int want, const std::vector<std::string> &others) {
	Place p(repo, core, others);
	p.s.ts.seed = seed;
	std::string e;
	CHECK(p.s.ts.profile.set("caves.places", 2, &e));
	p.s.gen = std::make_unique<TerrainGenerator>(p.s.ts, base_terrain_ids(p.s.registry));
	const TerrainGenerator &gen = *p.s.gen;
	const auto world_map = gen.region_cache()->world(gen); // delt eier: kartet lever så lenge testen bruker det
	const WorldMap &W = *world_map;
	std::set<std::pair<int, int>> used;
	int places = 0, blocks = 0, wrong = 0, open = 0, wet = 0, apart = 0;
	std::map<std::string, int> kinds, diff;
	for (uint32_t h = seed | 1; int(used.size()) < want;) {
		h ^= h << 13, h ^= h >> 17, h ^= h << 5;
		const int k = int(h % uint32_t(WorldMap::N * WorldMap::N));
		if (W.kind[size_t(k)] != WorldMap::DRY || W.land[size_t(k)] < 20) continue;
		const int rx = region_of((k % WorldMap::N - WorldMap::N / 2) * WorldMap::CELL), rz = region_of((k / WorldMap::N - WorldMap::N / 2) * WorldMap::CELL);
		if (!used.insert({ rx, rz }).second) continue;
		for (const PlaceLayout &L : gen.region_places(rx, rz)) {
			places++;
			const std::string name = p.tmpl(L.pieces[0].tmpl).id;
			kinds[name.substr(14, name.find('_', 14) - 14)]++;
			std::unordered_map<uint64_t, std::unique_ptr<Chunk>> chunks;
			const auto get = [&](int x, int y, int z) {
				const int cx = floor_div(x, 32), cy = floor_div(y, 32), cz = floor_div(z, 32);
				std::unique_ptr<Chunk> &c = chunks[(uint64_t(uint32_t(cx + 100000)) << 40) | (uint64_t(uint32_t(cz + 100000)) << 16) | uint64_t(cy)];
				if (!c) c = std::make_unique<Chunk>(), c->pos = { cx, cy, cz }, gen.generate(*c);
				return c->get(floor_mod(x, 32), floor_mod(y, 32), floor_mod(z, 32));
			};
			const BlockId water = p.s.id("base:water"), lava = p.s.id("base:lava");
			const Grid g = p.stamp(L);
			for (int y = g.b.y0; y <= g.b.y1; y++)
				for (int z = g.b.z0; z <= g.b.z1; z++)
					for (int x = g.b.x0; x <= g.b.x1; x++) {
						const BlockId b = g.get(x, y, z);
						if (b == ROCK) continue;
						blocks++;
						if (const BlockId r = get(x, y, z); r != b) wrong++, diff[p.s.registry.get(b).id + " -> " + p.s.registry.get(r).id]++;
						if (b != AIR && !p.soft.count(b)) continue;
						for (int d = 0; d < 6; d++) {
							const int ex = x + (d == 0) - (d == 1), ey = y + (d == 2) - (d == 3), ez = z + (d == 4) - (d == 5);
							if (g.get(ex, ey, ez) != ROCK || (ex - L.x) * PLACE_DX[L.dir] + (ez - L.z) * PLACE_DZ[L.dir] == 1) continue;
							const BlockId r = get(ex, ey, ez);
							open += r == AIR, wet += r == water || r == lava;
						}
					}
			const int dx = PLACE_DX[L.dir], dz = PLACE_DZ[L.dir];
			std::set<P3> air{ { L.x + dx, L.y, L.z + dz }, { L.x + dx, L.y + 1, L.z + dz } };
			std::vector<P3> q(air.begin(), air.end());
			for (size_t i = 0; i < q.size() && q.size() < 6000; i++)
				for (int d = 0; d < 6; d++) {
					const P3 n{ q[i][0] + (d == 0) - (d == 1), q[i][1] + (d == 2) - (d == 3), q[i][2] + (d == 4) - (d == 5) };
					if (g.piece(n[0], n[1], n[2]) < 0 && get(n[0], n[1], n[2]) == AIR && air.insert(n).second) q.push_back(n);
				}
			if (q.size() < 6000) apart++, std::printf("  not joined: %s, entrance %d %d %d\n", name.c_str(), L.x, L.y, L.z);
			std::printf("  %s: %d parts, entrance %d %d %d (out %c)\n", name.c_str(), int(L.boxes.size()), L.x, L.y, L.z, "nesw"[L.dir]);
		}
	}
	std::printf("seed %u: %d regions, %d places (", seed, want, places);
	for (const auto &[k, n] : kinds) std::printf(" %s %d", k.c_str(), n);
	std::printf(" ), %d blocks, %d not as planned, %d open to a cave, %d to water or lava, %d not joined to a cave\n", blocks, wrong, open, wet, apart);
	for (const auto &[k, n] : diff) std::printf("  %s: %d\n", k.c_str(), n);
	CHECK(places > 0 && wrong == 0 && open == 0 && wet == 0 && apart == 0);
	return failures ? 1 : 0;
}

int test(const std::string &repo, const std::string &core, const std::vector<std::string> &others) {
	Place p(repo, core, others);
	std::map<std::string, int> told;
	int floors = 0, parts = 0, n = 0;
	for (const auto &[name, f] : p.main)
		for (uint32_t seed = 1; seed <= 6; seed++) p.check(f, seed, told, floors, parts), n++;
	std::printf("%d kinds of place from %d parts; %d made, %d rooms and ways, %d floor cells\n", int(p.main.size()), int(p.s.ts.templates.size()), n, parts, floors);
	CHECK(p.main.size() >= 40);
	return failures;
}

int dump(const std::string &repo, const std::string &core, char **a, int n) {
	Place p(repo, core, std::vector<std::string>(a + 3, a + n));
	const auto it = p.main.find("nordic_ruins:" + std::string(a[0]));
	if (it == p.main.end()) return std::printf("no such place\n"), 2;
	PlaceLayout L;
	if (!p.make(it->second, uint32_t(std::atoi(a[1])), L)) return 3;
	const Grid g = p.stamp(L);
	FILE *f = std::fopen(a[2], "wb");
	std::fprintf(f, "%d %d %d  %d %d %d %d\n%d\n", g.b.x1 - g.b.x0 + 1, g.b.y1 - g.b.y0 + 1, g.b.z1 - g.b.z0 + 1, L.x - g.b.x0, L.y - g.b.y0, L.z - g.b.z0, L.dir, int(L.boxes.size()));
	for (size_t i = 0; i < L.boxes.size(); i++) {
		const PlaceBox &b = L.boxes[i];
		std::fprintf(f, "%s %d %d %d %d %d %d %d\n", p.tmpl(L.pieces[i].tmpl).id.c_str(), b.x0 - g.b.x0, b.y0 - g.b.y0, b.z0 - g.b.z0, b.x1 - g.b.x0, b.y1 - g.b.y0, b.z1 - g.b.z0, L.pieces[i].rot);
	}
	std::set<BlockId> used(g.c.begin(), g.c.end());
	used.erase(ROCK);
	std::fprintf(f, "%d\n", int(used.size()));
	for (BlockId b : used) std::fprintf(f, "%d %s\n", int(b), b == AIR ? "air" : p.s.registry.get(b).id.c_str());
	std::fwrite(g.c.data(), sizeof(BlockId), g.c.size(), f);
	std::fclose(f);
	std::printf("%d parts, %d x %d x %d\n", int(L.boxes.size()), g.b.x1 - g.b.x0 + 1, g.b.y1 - g.b.y0 + 1, g.b.z1 - g.b.z0 + 1);
	return 0;
}

} // namespace

int main(int argc, char **argv) {
	setvbuf(stdout, nullptr, _IONBF, 0);
	if (argc < 3) return 2;
	if (argc > 6 && std::string(argv[3]) == "dump") return dump(argv[1], argv[2], argv + 4, argc - 4);
	if (argc > 5 && std::string(argv[3]) == "world") return world(argv[1], argv[2], uint32_t(std::strtoul(argv[4], nullptr, 10)), std::atoi(argv[5]), std::vector<std::string>(argv + 6, argv + argc));
	test(argv[1], argv[2], {});
	std::printf("with Nordic Biomes and Nordic Building Blocks\n");
	test(argv[1], argv[2], { "nordic_biomes", "nordic_building_blocks" });
	std::printf(failures ? "%d FEIL\n" : "Alt OK\n", failures);
	return failures ? 1 : 0;
}
