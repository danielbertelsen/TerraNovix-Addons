// Nordic Biomes: måler trekanter og tid i skogen (punkt 411) og kostnaden ved å lage land (punkt 417), uten Godot.
//   bash tools/verdenskart/bygg.sh /sti/til/terranovix /tmp/nb_trekant addons/nordic_biomes/tests/trekant_test.cpp
//   /tmp/nb_trekant /sti/til/terranovix addons/nordic_biomes/src [flere addon-mapper ...]
// Skriver trekanter per chunk (nivå 0, 1 og 2) og ms per chunk (generering og mesh) i eikeskog, granskog og et snitt av land.
#include "verden.h"

#include "core/mesh/mesher.h"

#include <chrono>
#include <thread>

static double ms_since(std::chrono::steady_clock::time_point t0) {
	return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
}

static bool find_spot(const TerrainGenerator &gen, const std::vector<std::string> &biomes, int &fx, int &fz) {
	const auto in = [&](int x, int z) {
		const std::string b = gen.biome_name(gen.sample(x, z).biome);
		return std::find(biomes.begin(), biomes.end(), b) != biomes.end();
	};
	for (int r = 0; r < 8000; r += 32)
		for (int a = 0; a < 64; a++) {
			const int x = int(std::lround(r * std::cos(a * 0.0982))), z = int(std::lround(r * std::sin(a * 0.0982)));
			bool ok = true;
			for (int dz = -96; dz <= 96 && ok; dz += 32)
				for (int dx = -96; dx <= 96 && ok; dx += 32) ok = in(x + dx, z + dz);
			if (ok) {
				fx = x, fz = z;
				return true;
			}
		}
	return false;
}

static void set_shapes(BlockRegistry &reg, const std::vector<ModValue> &mod_blocks) {
	for (size_t i = 1; i < reg.size(); i++) {
		BlockType &t = reg.edit(BlockId(i));
		const bool leaf = t.id.find("leaves") != std::string::npos || t.id.find("needles") != std::string::npos;
		t.shape = BlockShape::Rounded;
		if (leaf) t.cutout = true;
		if (leaf && std::getenv("LEAFCHAMFER")) t.edges.style = EdgeStyle::Chamfer, t.edges.radius = float(std::atof(std::getenv("LEAFCHAMFER")));
		if (leaf && std::getenv("LEAFSHARP")) {
			std::string err;
			std::vector<std::string> names;
			std::string cur;
			for (const char *c = std::getenv("LEAFSHARP");; c++) {
				if (*c == ',' || !*c) {
					names.push_back(cur);
					cur.clear();
					if (!*c) break;
				} else cur += *c;
			}
			parse_edge_names(names, t.edges.sharp, err);
		}
		if (leaf && std::getenv("LEAFCUBE")) t.shape = BlockShape::Cube;
		if (std::getenv("ALLCUBE") && t.shape == BlockShape::Rounded) t.shape = BlockShape::Cube;
		for (const ModValue &mb : mod_blocks)
			if (mb.get_string("id") == t.id)
				if (const ModValue *e = mb.find("edges"))
					if (const ModValue *sh = e->find("sharp")) {
						std::vector<std::string> names;
						for (const ModValue &n : sh->items()) names.push_back(n.as_string());
						std::string err;
						parse_edge_names(names, t.edges.sharp, err);
					}
		if (t.id.find("water") != std::string::npos || t.id.find("lava") != std::string::npos) t.shape = BlockShape::Fluid;
	}
}

struct Result {
	double gen_ms = 0, mesh_ms = 0;
	size_t tris[3] = { 0, 0, 0 };
	size_t chunks = 0, leaves = 0, solid_chunks = 0;
};

static Result run(const VkWorld &w, int cx0, int cz0, int n, const char *name) {
	Result r;
	const int NY = 10;
	const auto t0 = std::chrono::steady_clock::now();
	Region reg = make_region(w.gen(), cx0, cz0, n, n, NY, 0, true);
	r.gen_ms = ms_since(t0);
	std::vector<BlockId> leafids;
	for (size_t i = 1; i < w.s->registry.size(); i++) {
		const std::string &id = w.s->registry.get(BlockId(i)).id;
		if (id.find("leaves") != std::string::npos || id.find("needles") != std::string::npos) leafids.push_back(BlockId(i));
	}
	for (const BlockId b : reg.blocks) r.leaves += std::find(leafids.begin(), leafids.end(), b) != leafids.end();
	// STRIP=leaves|logs|plants: tar bort disse blokkene før meshingen, for å se hva de koster (bare måling).
	const char *strip = std::getenv("STRIP");
	std::vector<BlockId> stripids;
	if (strip)
		for (size_t i = 1; i < w.s->registry.size(); i++) {
			const std::string &id = w.s->registry.get(BlockId(i)).id;
			const bool leaf = id.find("leaves") != std::string::npos || id.find("needles") != std::string::npos;
			const bool log = id.find("_log") != std::string::npos;
			const bool plant = w.s->registry.get(BlockId(i)).shape == BlockShape::Cross;
			if ((std::string(strip) == "leaves" && leaf) || (std::string(strip) == "logs" && log) || (std::string(strip) == "trees" && (leaf || log)) ||
					(std::string(strip) == "plants" && plant))
				stripids.push_back(BlockId(i));
		}
	MeshSettings ms;
	PaddedChunk pad;
	MeshData out, water, lava;
	const auto t1 = std::chrono::steady_clock::now();
	double mesh_total[3] = { 0, 0, 0 };
	for (int z = 1; z < n - 1; z++)
		for (int y = 0; y < NY; y++)
			for (int x = 1; x < n - 1; x++) {
				bool any = false;
				for (int lz = -1; lz <= CHUNK_SIZE; lz++)
					for (int ly = -1; ly <= CHUNK_SIZE; ly++)
						for (int lx = -1; lx <= CHUNK_SIZE; lx++) {
							const BlockId b = region_get(reg, (cx0 + x) * CHUNK_SIZE + lx, y * CHUNK_SIZE + ly, (cz0 + z) * CHUNK_SIZE + lz);
							pad.blocks[PaddedChunk::index(lx, ly, lz)] = b == KEEP || std::find(stripids.begin(), stripids.end(), b) != stripids.end() ? AIR : b;
							any |= b != AIR && b != KEEP;
						}
				if (!any) continue;
				r.chunks++;
				for (int lod = 0; lod < 3; lod++) {
					const auto m0 = std::chrono::steady_clock::now();
					mesh_chunk(pad, w.s->registry, ms, out, lod, &water, &lava, nullptr, nullptr, nullptr);
					mesh_total[lod] += ms_since(m0);
					r.tris[lod] += out.triangle_count();
				}
			}
	r.mesh_ms = mesh_total[0];
	std::printf("%-22s %zu chunker, land %.2f ms/kolonne (%.3f ms/chunk), %zu løvblokker, trekanter per chunk nivå 0/1/2: %.0f / %.0f / %.0f, mesh nivå 0 %.2f ms/chunk\n",
			name, r.chunks, r.gen_ms / (n * n), r.gen_ms / (n * n * NY), r.leaves, double(r.tris[0]) / r.chunks, double(r.tris[1]) / r.chunks,
			double(r.tris[2]) / r.chunks, mesh_total[0] / std::max<size_t>(1, r.chunks));
	return r;
}

// GENTID=1: bare tid for å lage land (minste av fem kjøringer av 12×12 kolonner × 16 chunker høyt), ms per chunk.
static void gentid(const VkWorld &w, int cx0, int cz0, const char *name) {
	double best = 1e9;
	for (int k = 0; k < (std::getenv("GENREPS") ? std::atoi(std::getenv("GENREPS")) : 5); k++) {
		const auto t0 = std::chrono::steady_clock::now();
		make_region(w.gen(), cx0, cz0, 12, 12, 16, 0, false);
		best = std::min(best, ms_since(t0));
	}
	std::printf("GENTID %-12s %.3f ms per chunk (%.2f ms per kolonne)\n", name, best / (12 * 12 * 16), best / 144);
}

// TRAADER=n: n tråder lager hver sin kolonnerekke samtidig (som verdensbyggerne i spillet); skriver ms per chunk målt per tråd.
static void gentraader(const VkWorld &w, int n) {
	std::vector<std::thread> th;
	std::vector<double> ms(size_t(n), 0);
	const auto t0 = std::chrono::steady_clock::now();
	for (int i = 0; i < n; i++)
		th.emplace_back([&, i]() {
			const auto a = std::chrono::steady_clock::now();
			for (int z = 0; z < 6; z++)
				for (int x = 0; x < 6; x++) {
					auto col = w.gen().make_column(i * 8 + x, 100 + z);
					for (int y = 0; y < 16; y++) {
						Chunk c;
						c.pos = { i * 8 + x, y, 100 + z };
						w.gen().generate(c, *col);
					}
				}
			ms[size_t(i)] = ms_since(a);
		});
	for (auto &t : th) t.join();
	double sum = 0;
	for (double m : ms) sum += m;
	std::printf("TRAADER %d: %.3f ms per chunk i hver tråd, vegg %.0f ms\n", n, sum / n / (36 * 16), ms_since(t0));
}

int main(int argc, char **argv) {
	if (argc < 2) {
		std::printf("bruk: %s <terranovix> <addon-mappe> [flere]\n", argv[0]);
		return 2;
	}
	VkWorld w;
	w.game = argv[1];
	for (int i = 2; i < argc; i++) w.addons.push_back(argv[i]);
	w.seed = 4242;
	if (std::getenv("NOHOOKS")) w.hooks = false;
	if (!w.build()) std::printf("FEIL: lastes ikke:\n%s", w.log.c_str());
	if (!std::getenv("INGEN_KANTER")) set_shapes(w.s->registry, w.s->mm.content().blocks);
	else set_shapes(w.s->registry, {});
	{
		std::map<std::string, int> seen;
		for (int z = -2000; z < 2000; z += 40)
			for (int x = -2000; x < 2000; x += 40) seen[w.gen().biome_name(w.gen().sample(x, z).biome)]++;
		std::printf("biomer:");
		for (const auto &[k, v] : seen) std::printf(" %s=%d", k.c_str(), v);
		std::printf("\n");
	}
	if (std::getenv("TRAADER")) {
		for (int n : { 1, 4 }) gentraader(w, n);
		return 0;
	}
	if (std::getenv("GENTID")) {
		gentid(w, -6, -6, "rundt (0,0)");
		int fx, fz;
		if (find_spot(w.gen(), { "nordic_biomes:oak_grove" }, fx, fz)) gentid(w, fx / CHUNK_SIZE - 6, fz / CHUNK_SIZE - 6, "eikeskog");
		if (find_spot(w.gen(), { "nordic_biomes:bilberry_spruce_forest" }, fx, fz)) gentid(w, fx / CHUNK_SIZE - 6, fz / CHUNK_SIZE - 6, "granskog");
		if (find_spot(w.gen(), { "forest" }, fx, fz)) gentid(w, fx / CHUNK_SIZE - 6, fz / CHUNK_SIZE - 6, "base skog");
		return 0;
	}
	const std::vector<std::pair<const char *, std::vector<std::string>>> spots = {
		{ "eikeskog", { "nordic_biomes:oak_grove" } },
		{ "granskog", { "nordic_biomes:bilberry_spruce_forest" } },
		{ "base skog", { "forest", "base:forest", "base:oak_forest" } },
	};
	for (const auto &[name, bio] : spots) {
		int fx, fz;
		if (!find_spot(w.gen(), bio, fx, fz)) {
			std::printf("%-22s fant ikke stedet\n", name);
			continue;
		}
		run(w, fx / CHUNK_SIZE - 5, fz / CHUNK_SIZE - 5, 10, name);
	}
	run(w, -6, -6, 12, "rundt (0,0)");
	return 0;
}
