// Nordic Biomes: test av biomene, hulene, hulepynten og hulestrukturene med den ekte generatoren fra spillrepoet (uten Godot).
//   bash tools/verdenskart/bygg.sh /sti/til/terranovix /tmp/nb_test addons/nordic_biomes/tests/generator_test.cpp
//   /tmp/nb_test /sti/til/terranovix addons/nordic_biomes/src
// Skriver FEIL-linjer og avslutter med 1 hvis noe feilet. Tar under ett minutt.
#include "verden.h"
#include "core/terrain/structure_find.h"
#include "core/worldmap/worldmap.h"

#include <set>

static const char *P = "nordic_biomes:";
static std::string N(const char *k) { return std::string(P) + k; }

static VkWorld make(const std::string &game, const std::string &addon, uint32_t seed, std::map<std::string, bool> off = {}, bool hooks = true) {
	VkWorld w;
	w.game = game, w.addons = { addon }, w.seed = seed, w.hooks = hooks;
	for (const auto &[k, v] : off) w.opts["nordic_biomes#" + k] = VkWorld::flag(v);
	if (!w.build()) std::printf("FEIL: verdenen lastes ikke:\n%s", w.log.c_str());
	return w;
}

// Andel av landet (alt unntatt hav) per biom, i et kvadrat med side `width` rundt (0, 0).
static std::map<std::string, double> shares(const TerrainGenerator &gen, int width, int step) {
	std::map<std::string, double> out;
	long land = 0;
	for (int z = -width / 2; z < width / 2; z += step)
		for (int x = -width / 2; x < width / 2; x += step) {
			const TerrainSample q = gen.sample(x, z);
			if (q.biome == Biome::Ocean) continue;
			land++;
			out[gen.biome_name(q.biome)] += 1;
		}
	for (auto &[k, v] : out) v = 100.0 * v / double(std::max(1L, land));
	return out;
}

// Et sted nær (0, 0) der biomet dekker minst 48 blokker i alle retninger. false hvis ingen.
static bool find_spot(const TerrainGenerator &gen, const std::vector<std::string> &biomes, int &fx, int &fz) {
	const auto in = [&](int x, int z) {
		const std::string b = gen.biome_name(gen.sample(x, z).biome);
		return std::find(biomes.begin(), biomes.end(), b) != biomes.end();
	};
	for (int r = 0; r < 6000; r += 32)
		for (int a = 0; a < 64; a++) {
			const int x = int(std::lround(r * std::cos(a * 0.0982))), z = int(std::lround(r * std::sin(a * 0.0982)));
			if (in(x, z) && in(x + 48, z) && in(x - 48, z) && in(x, z + 48) && in(x, z - 48)) {
				fx = x, fz = z;
				return true;
			}
		}
	return false;
}

int main(int argc, char **argv) {
	if (argc < 3) {
		std::printf("bruk: %s <terranovix> <addons/nordic_biomes/src>\n", argv[0]);
		return 2;
	}
	const std::string game = argv[1], addon = argv[2];

	std::printf("lasting\n");
	{
		VkWorld w = make(game, addon, 1);
		CHECK_MSG(w.s && w.s->loaded("nordic_biomes"), w.log);
		CHECK_MSG(w.s && w.s->warnings.empty(), w.log);
		CHECK(w.s && w.s->ts.caves.size() == 6);
		std::set<std::string> climates; // every biome has its own climate (climate.lua)
		for (const ModData &d : w.s->mm.content().data) if (d.kind == "climate") climates.insert(d.value.get_string("id"));
		CHECK(climates.size() == 19);
		for (const char *b : { "highlands", "vidda", "mountain_plateau", "birch_hillside", "bilberry_spruce_forest", "bog", "pine_heath", "hill_pasture", "hay_meadow", "oak_grove", "skerries", "limestone_coast", "glacier", "glacier_foreland", "lava_field", "ash_cone", "lava_vent", "old_forest", "canyon" }) CHECK_MSG(climates.count(N(b)) == 1, b);
	}

	std::printf("biomer (tre frø, 16000 x 16000 blokker rundt start)\n");
	{
		std::map<std::string, double> sum;
		for (uint32_t seed = 1; seed <= 3; seed++) {
			VkWorld w = make(game, addon, seed);
			for (const auto &[k, v] : shares(w.gen(), 8000, 32)) sum[k] += v / 3.0;
		}
		for (const auto &[k, v] : sum) std::printf("  %-40s %5.2f %%\n", k.c_str(), v);
		for (const char *k : { "pine_heath", "bilberry_spruce_forest", "birch_hillside", "oak_grove", "old_forest", "bog", "highlands", "hill_pasture",
					 "hay_meadow", "mountain_plateau", "vidda" })
			CHECK_MSG(sum[N(k)] >= 0.8, std::string(k) + " er nesten borte");
		CHECK_MSG(sum["base:tundra"] == 0 && sum["base:desert"] == 0 && sum["base:forest"] == 0 && sum["base:peaks"] == 0,
				"vidda, furumo, granskog og høyfjell skal ta over tundra, ørken, skog og fjelltopper");
		CHECK_MSG(sum[N("vidda")] < 35 && sum[N("bog")] < 25, "ett biom tar for mye");
	}

	std::printf("av og på\n");
	{
		VkWorld w = make(game, addon, 1, { { "nordic_biomes_vidda", false }, { "nordic_biomes_no_desert", false } });
		auto s = shares(w.gen(), 8000, 32);
		CHECK_MSG(s["base:tundra"] > 1 && s[N("vidda")] == 0, "vidda av: tundra tilbake");
		VkWorld w2 = make(game, addon, 2, { { "nordic_biomes_no_desert", false } });
		auto s2 = shares(w2.gen(), 8000, 32);
		VkWorld w3 = make(game, addon, 2);
		auto s3 = shares(w3.gen(), 8000, 32);
		CHECK_MSG(s2["base:desert"] > 0.5 && s3["base:desert"] == 0, "ørkenvalget");
	}

	// Med årstider (rules.seasons) lager generatoren ingen tundra, så vidda må stå på egne ben (rarity og priority).
	std::printf("årstider på\n");
	{
		std::map<std::string, double> sum;
		for (uint32_t seed = 1; seed <= 3; seed++) {
			VkWorld w;
			w.game = game, w.addons = { addon }, w.seed = seed, w.seasons = true;
			w.build();
			for (const auto &[k, v] : shares(w.gen(), 8000, 32)) sum[k] += v / 3.0;
		}
		std::printf("  vidde %.2f %%, granskog %.2f %%, myr %.2f %%, slette %.2f %%\n", sum[N("vidda")], sum[N("bilberry_spruce_forest")], sum[N("bog")], sum["base:plains"]);
		CHECK_MSG(sum[N("vidda")] > 8, "vidda er nesten borte med årstider");
		CHECK_MSG(sum["base:tundra"] == 0, "tundra med årstider");
	}

	// Huler (0.11.0: utseende på kjernens egne huler): tell blokker i 3 x 3 chunker (y 0..447) rundt et sted, med valget på og av.
	const auto count_at = [&](VkWorld &w, int x, int z, const std::string &block) {
		const Region r = make_region(w.gen(), floor_div(x, CHUNK_SIZE) - 1, floor_div(z, CHUNK_SIZE) - 1, 3, 3, 14, 0, true);
		return count_block(r, w.s->id(block));
	};
	struct CaveCase {
		const char *option, *block;
		std::vector<std::string> biomes;
	};
	const std::vector<CaveCase> cases = {
		{ "nordic_biomes_cave_karst", "nordic_biomes:marble", { N("pine_heath"), N("bilberry_spruce_forest"), N("oak_grove") } },
		{ "nordic_biomes_cave_ice", "base:ice", { N("highlands") } },
		{ "nordic_biomes_cave_bog_spring", "nordic_biomes:hanging_roots", { N("bog") } },
		{ "nordic_biomes_cave_roots", "nordic_biomes:hanging_roots", { N("pine_heath"), N("bilberry_spruce_forest"), N("oak_grove") } },
		{ "nordic_biomes_cave_mountain_hall", "base:gravel", { N("highlands") } },
		{ "nordic_biomes_cave_giant_hall", "nordic_biomes:cave_moss", { N("vidda"), N("bog") } },
	};
	std::printf("huler\n");
	for (const CaveCase &c : cases) {
		long on = 0, off = 0;
		for (uint32_t seed = 1; seed <= 3; seed++) {
			VkWorld a = make(game, addon, seed), b = make(game, addon, seed, { { c.option, false } });
			int x, z;
			if (!find_spot(a.gen(), c.biomes, x, z)) continue;
			on += long(count_at(a, x, z, c.block)), off += long(count_at(b, x, z, c.block));
		}
		std::printf("  %-32s %s: på %ld, av %ld\n", c.option, c.block, on, off);
		CHECK_MSG(on > off + 200, std::string(c.option) + " lager ingenting");
	}
	std::printf("hulepynt\n");
	{
		long icicles = 0, roots = 0, drip = 0, moss = 0, bad = 0, lights[4] = {};
		for (uint32_t seed = 1; seed <= 3; seed++) {
			VkWorld w = make(game, addon, seed);
			const Setup &s = *w.s;
			const BlockId icicle = s.id(N("icicle")), root = s.id(N("hanging_roots")), dripstone = s.id(N("dripstone")),
						  cmoss = s.id(N("cave_moss")), water = s.id("base:water"), lava = s.id("base:lava");
			const BlockId glow[4] = { s.id(N("glow_mushroom")), s.id(N("glow_lichen")), s.id(N("cave_crystal")), s.id(N("cave_crystal_hanging")) };
			const auto solid = [&](BlockId id) { return id != AIR && id != water && id != lava && id != icicle && id != root && id != dripstone && !std::count(glow, glow + 4, id); };
			const std::set<BlockId> on_moss = { AIR, glow[0], glow[1], glow[2], glow[3], cmoss, root, dripstone, s.id("base:pebbles"), s.id("base:twig"), s.id("base:fern"),
				s.id("base:chest"), s.id("base:torch"), s.id("base:gold_ore") };
			for (const auto &biomes : { std::vector<std::string>{ N("highlands") }, std::vector<std::string>{ N("pine_heath"), N("oak_grove"), N("bilberry_spruce_forest") } }) {
				int x, z;
				if (!find_spot(w.gen(), biomes, x, z)) continue;
				const int cx = floor_div(x, CHUNK_SIZE), cz = floor_div(z, CHUNK_SIZE);
				const Region r = make_region(w.gen(), cx - 1, cz - 1, 3, 3, 14, 0, true);
				for (int wz = (cz - 1) * 32 + 1; wz < (cz + 2) * 32 - 1; wz++)
					for (int wx = (cx - 1) * 32 + 1; wx < (cx + 2) * 32 - 1; wx++)
						for (int y = 41; y < 440; y++) {
							const BlockId b = region_get(r, wx, y, wz);
							if (b == AIR) continue;
							const BlockId up = region_get(r, wx, y + 1, wz), down = region_get(r, wx, y - 1, wz);
							bool ok = true;
							if (b == icicle) icicles++, ok = solid(up);
							else if (b == root) roots++, ok = up != AIR && up != water && up != lava && up != root;
							else if (b == dripstone) drip++, ok = solid(up) || solid(down);
							else if (b == cmoss) moss++, ok = on_moss.count(up) > 0;
							else if (const auto g = std::find(glow, glow + 4, b); g != glow + 4) { // lyssopp og gulvkrystall står, lav og takkrystall henger
								const int i = int(g - glow);
								lights[i]++, ok = solid(i == 0 || i == 2 ? down : up);
							} else continue;
							if (!ok && bad++ < 5) std::printf("  feil pynt %s ved (%d,%d,%d), over %s, under %s\n", s.registry.name_of(b).c_str(), wx, y, wz,
										s.registry.name_of(up).c_str(), s.registry.name_of(down).c_str());
						}
			}
		}
		std::printf("  istapper %ld, røtter %ld, dryppstein %ld, hulemose %ld, feil %ld\n", icicles, roots, drip, moss, bad);
		CHECK(icicles > 20 && drip > 20 && moss > 20 && roots > 0);
		std::printf("  lyssopp %ld, lav %ld, krystaller %ld + %ld\n", lights[0], lights[1], lights[2], lights[3]);
		CHECK(lights[0] > 0 && lights[1] > 0 && lights[2] > 0 && lights[3] > 0);
		CHECK(bad == 0);
	}

	// Strukturer i hulene (API 1.108): trollskatten (kiste) i bergsalene og bjørnehiet (kvist og bregne dypt under bakken) i skogen.
	std::printf("hulestrukturer\n");
	{
		long chests = 0, den = 0;
		for (uint32_t seed = 1; seed <= 4; seed++) {
			VkWorld w = make(game, addon, seed);
			const BlockId chest = w.s->id("base:chest"), twig = w.s->id("base:twig"), fern = w.s->id("base:fern");
			int x, z;
			if (find_spot(w.gen(), { N("highlands") }, x, z)) {
				const int ccx = floor_div(x, CHUNK_SIZE), ccz = floor_div(z, CHUNK_SIZE);
				const Region r = make_region(w.gen(), ccx - 3, ccz - 3, 7, 7, 10, 0, true);
				chests += long(count_block(r, chest));
			}
			if (find_spot(w.gen(), { N("pine_heath"), N("bilberry_spruce_forest"), N("oak_grove"), N("bog") }, x, z)) {
				const int ccx = floor_div(x, CHUNK_SIZE), ccz = floor_div(z, CHUNK_SIZE);
				const Region r = make_region(w.gen(), ccx - 3, ccz - 3, 7, 7, 6, 0, true);
				for (int wz = (ccz - 3) * 32; wz < (ccz + 4) * 32; wz++)
					for (int wx = (ccx - 3) * 32; wx < (ccx + 4) * 32; wx++) {
						const int top = std::min(190, w.gen().sample(wx, wz).height - 9);
						for (int y = 60; y <= top; y++) {
							const BlockId b = region_get(r, wx, y, wz);
							den += b == twig || b == fern;
						}
					}
			}
		}
		std::printf("  trollskatter (kister) %ld, bjørnehi (kvist og bregne under bakken) %ld\n", chests, den);
		CHECK_MSG(chests > 0, "ingen trollskatt i bergsalene");
		CHECK_MSG(den > 0, "ingen bjørnehi under skogen");
	}

	std::printf("samme verden i hvilken som helst rekkefølge, og tid\n");
	{
		VkWorld w = make(game, addon, 5);
		std::map<std::string, bool> no_caves;
		for (const char *o : { "nordic_biomes_cave_karst", "nordic_biomes_cave_ice", "nordic_biomes_cave_bog_spring", "nordic_biomes_cave_mountain_hall",
					 "nordic_biomes_cave_giant_hall", "nordic_biomes_cave_roots" })
			no_caves[o] = false;
		VkWorld bare = make(game, addon, 5, no_caves);
		int x = 0, z = 0;
		find_spot(w.gen(), { N("bilberry_spruce_forest"), N("pine_heath") }, x, z);
		const int cx = floor_div(x, CHUNK_SIZE) - 3, cz = floor_div(z, CHUNK_SIZE) - 3;
		const auto t0 = std::chrono::steady_clock::now();
		const Region a = make_region(w.gen(), cx, cz, 6, 6, 8, 0, false);
		const auto t1 = std::chrono::steady_clock::now();
		const Region b = make_region(w.gen(), cx, cz, 6, 6, 8, 2, false);
		make_region(bare.gen(), cx, cz, 6, 6, 8, 0, false);
		const auto t2 = std::chrono::steady_clock::now();
		const Region c = make_region(bare.gen(), cx, cz, 6, 6, 8, 0, false);
		const auto t3 = std::chrono::steady_clock::now();
		CHECK(a.hashes == b.hashes);
		const double with = std::chrono::duration<double, std::milli>(t1 - t0).count(), without = std::chrono::duration<double, std::milli>(t3 - t2).count();
		std::printf("  288 chunker: med hulene %.0f ms, uten %.0f ms (%.2fx)\n", with, without, with / std::max(1.0, without));
		CHECK(with < without * 1.8 + 100);
		(void)c;
	}


	// Flora, bergarter og treslag (0.7.0, punkt 397).
	std::printf("flora, bergarter og treslag\n");
	{
		VkWorld w = make(game, addon, 7);
		CHECK_MSG(w.s && w.s->warnings.empty(), w.log);
		const Setup &s = *w.s;
		for (const char *nw : { "alder_log", "aspen_log", "rowan_log", "willow_log", "juniper_log", "larch_log", "gneiss", "gabbro", "tuff", "limestone", "coarse_dirt",
					 "packed_ice", "blue_ice", "chanterelle", "porcini", "fly_agaric", "orange_bolete", "dandelion", "cotton_grass", "water_lily", "seagrass", "ivy" })
			CHECK_MSG(s.id(N(nw)) != AIR, nw);
		struct Want {
			const char *block;
			std::vector<std::string> biomes;
		};
		const Want wants[] = {
			{ "gneiss", { N("highlands"), N("vidda"), N("mountain_plateau") } }, { "gabbro", { N("highlands"), N("pine_heath") } },
			{ "tuff", { N("highlands"), N("pine_heath") } }, { "limestone", { N("pine_heath"), N("hill_pasture") } },
			{ "packed_ice", { N("highlands") } }, { "coarse_dirt", { N("oak_grove"), N("bilberry_spruce_forest"), N("birch_hillside") } },
			{ "dandelion", { N("hay_meadow"), N("hill_pasture") } }, { "wood_anemone", { N("birch_hillside"), N("oak_grove") } },
			{ "cotton_grass", { N("bog") } }, { "marsh_marigold", { N("bog") } }, { "chanterelle", { N("bilberry_spruce_forest"), N("pine_heath") } },
			{ "porcini", { N("bilberry_spruce_forest"), N("pine_heath") } }, { "alder_log", { N("bog") } }, { "willow_log", { N("bog") } },
			{ "aspen_log", { N("birch_hillside") } }, { "rowan_log", { N("birch_hillside"), N("oak_grove") } },
			{ "juniper_log", { N("pine_heath") } }, { "larch_log", { N("pine_heath"), N("bilberry_spruce_forest") } },
		};
		for (const Want &want : wants) {
			long n = 0;
			for (const std::string &b : want.biomes) {
				int x = 0, z = 0;
				if (!find_spot(w.gen(), { b }, x, z)) continue;
				for (int k = 0; k < 24 && (k < 2 || n == 0); k++) { // bergartene ligger i soner på noen hundre blokker
					const Region r = make_region(w.gen(), floor_div(x + k * (k < 2 ? 160 : 400), CHUNK_SIZE) - 3, floor_div(z, CHUNK_SIZE) - 3, 7, 7, 14, 0, true);
					n += long(count_block(r, s.id(N(want.block))));
				}
			}
			std::printf("  %-16s %ld\n", want.block, n);
			CHECK_MSG(n > 0, want.block);
		}
		// Vannplanter: nøkkerose på en innsjø, sjøgress i havet. Bruk de første innsjøene og kystene som finnes.
		long lily = 0, grass = 0;
		int lakes = 0, coasts = 0;
		for (int r = 64; r < 5000 && (lakes < 6 || coasts < 4); r += 96)
			for (int a = 0; a < 48 && (lakes < 6 || coasts < 4); a++) {
				const int x = int(std::lround(r * std::cos(a * 0.1309))), z = int(std::lround(r * std::sin(a * 0.1309)));
				const TerrainSample q = w.gen().sample(x, z);
				if (q.water <= q.height || q.water - q.height < 2) continue;
				const bool sea = q.biome == Biome::Ocean || q.biome == Biome::Coast;
				if ((sea && coasts >= 4) || (!sea && lakes >= 6)) continue;
				(sea ? coasts : lakes)++;
				const Region reg = make_region(w.gen(), floor_div(x, CHUNK_SIZE) - 1, floor_div(z, CHUNK_SIZE) - 1, 3, 3, 14, 0, true);
				lily += long(count_block(reg, s.id(N("water_lily"))));
				grass += long(count_block(reg, s.id(N("seagrass"))));
			}
		std::printf("  innsjøer %d, kyster %d: nøkkerose %ld, sjøgress %ld\n", lakes, coasts, lily, grass);
		CHECK(lily > 0);
		CHECK(grass > 0);
		// Valget «Vannplanter» av: ingen.
		VkWorld off = make(game, addon, 7, { { "nordic_biomes_water_plants", false } });
		long lily_off = 0;
		for (int r = 64; r < 3000 && lily_off == 0; r += 96)
			for (int a = 0; a < 48; a++) {
				const int x = int(std::lround(r * std::cos(a * 0.1309))), z = int(std::lround(r * std::sin(a * 0.1309)));
				const TerrainSample q = off.gen().sample(x, z);
				if (q.water <= q.height || q.biome == Biome::Ocean || q.biome == Biome::Coast) continue;
				const Region reg = make_region(off.gen(), floor_div(x, CHUNK_SIZE) - 1, floor_div(z, CHUNK_SIZE) - 1, 3, 3, 14, 0, true);
				lily_off += long(count_block(reg, off.s->id(N("water_lily"))) + count_block(reg, off.s->id(N("seagrass"))));
				break;
			}
		CHECK_MSG(lily_off == 0, "vannplanter med valget av");
	}

	std::printf("kyststempler, steinbuer og biomene som bare finnes der\n");
	{
		VkWorld w = make(game, addon, 70756036);
		std::map<std::string, int> seen;
		int arches = 0;
		w.gen().world_map(0, 0);
		for (const auto &t : w.gen().find_stamps("", 0, 0, 999)) {
			seen[t.id]++;
			const bool stacks = t.id == N("rauker"), plateau = t.id == N("tafjell");
			if (t.id == N("skjargard") || stacks) { // landet der er sitt eget biom
				long own = 0, land = 0;
				for (int z = -200; z <= 200; z += 16)
					for (int x = -200; x <= 200; x += 16) {
						const TerrainSample q = w.gen().sample(t.x + x, t.z + z);
						if (q.water > q.height || q.biome == Biome::Ocean) continue;
						land++, own += w.gen().biome_name(q.biome) == N(stacks ? "limestone_coast" : "skerries");
					}
				CHECK_MSG(land > 0 && own * 3 > land * 2, t.id + " har feil biom");
			}
			if (!stacks && !plateau) continue;
			StructureQuery q;
			q.x = t.x, q.z = t.z, q.radius = 700;
			std::vector<FoundStructure> found;
			std::string err;
			CHECK_MSG(find_structures(w.gen(), q, found, err), err);
			int here = 0;
			for (const FoundStructure &f : found) {
				if (f.id.rfind(N("rock_arch"), 0) != 0) continue;
				here++;
				const Region r = make_region(w.gen(), floor_div(f.x, CHUNK_SIZE), floor_div(f.z, CHUNK_SIZE), 1, 1, 14, 0, true);
				CHECK_MSG(region_get(r, f.x, f.y + 2, f.z) == AIR, f.id + " mangler åpning");
			}
			CHECK_MSG(here >= (stacks ? 3 : 1), t.id + " mangler steinbuer");
			arches += here;
		}
		for (const char *k : { "fjord", "skjargard", "rauker", "tafjell" }) CHECK_MSG(seen[N(k)] > 0, std::string(k) + " finnes ikke");
		CHECK(arches > 0);
		const auto wild = shares(w.gen(), 16000, 160);
		std::printf("  %d steinbuer, svaberg %.1f %%, kalksteinskyst %.1f %% av landet\n", arches, wild.count(N("skerries")) ? wild.at(N("skerries")) : 0, wild.count(N("limestone_coast")) ? wild.at(N("limestone_coast")) : 0);
	}

	std::printf("isbre, vulkansk land, canyon og urskog\n");
	{
		const std::map<std::string, std::vector<std::string>> parts = { { N("isbre"), { N("glacier"), N("glacier_foreland") } }, { N("vulkanland"), { N("lava_field"), N("ash_cone"), N("lava_vent") } }, { N("canyon"), { N("canyon") } } };
		std::map<std::string, int> seen;
		long ice = 0, lava = 0, trees = 0;
		for (uint32_t seed : { 70756036u, 2005793709u }) {
			VkWorld w = make(game, addon, seed);
			w.gen().world_map(0, 0);
			for (const auto &t : w.gen().find_stamps("", 0, 0, 999)) {
				const auto it = parts.find(t.id);
				if (it == parts.end()) continue;
				seen[t.id]++;
				std::map<std::string, int> biomes;
				for (int z = -700; z <= 700; z += 10)
					for (int x = -700; x <= 700; x += 10) {
						const TerrainSample q = w.gen().sample(t.x + x, t.z + z);
						if (q.water > q.height) continue;
						const std::string b = w.gen().biome_name(q.biome);
						const bool first = biomes[b]++ < 4;
						if (!first || (b != N("glacier") && b != N("lava_vent"))) continue;
						const Region r = make_region(w.gen(), floor_div(t.x + x, CHUNK_SIZE), floor_div(t.z + z, CHUNK_SIZE), 1, 1, 14, 0, true);
						ice += b == N("glacier") && region_get(r, t.x + x, q.height - 6, t.z + z) == w.s->id(N("packed_ice"));
						lava += count_block(r, w.s->id("base:lava"));
					}
				for (const std::string &b : it->second) CHECK_MSG(biomes[b] > 0, t.id + " mangler " + b);
			}
			for (int z = -3000; z < 3000 && trees == 0; z += 32)
				for (int x = -3000; x < 3000 && trees == 0; x += 32)
					if (w.gen().biome_name(w.gen().sample(x, z).biome) == N("old_forest") && w.gen().biome_name(w.gen().sample(x + 64, z + 64).biome) == N("old_forest"))
						trees = count_block(make_region(w.gen(), floor_div(x, CHUNK_SIZE), floor_div(z, CHUNK_SIZE), 3, 3, 14, 0, true), w.s->id("base:spruce_log"));
		}
		for (const auto &[k, l] : parts) CHECK_MSG(seen[k] > 0, k + " finnes ikke");
		std::printf("  is under breen %ld, lava %ld, stammeblokker %ld\n", ice, lava, trees);
		CHECK(ice > 0 && lava > 0 && trees > 500);
	}

	std::printf(failures ? "%d FEIL\n" : "alt OK\n", failures);
	return failures ? 1 : 0;
}
