// Felles for verdenskart og addon-testene: lager en verden med basen (biomene og blokkene fra game/mods/base) og addonene,
// med den ekte generatoren og mod-motoren fra spillrepoet. Bygges med bygg.sh (bench-hjelperne fra native/bench).
#pragma once
#include "gen_test_util.h"
#include "core/worldmap/regionmap.h"

#include <sstream>

inline std::string vk_read_file(const std::string &p) {
	std::ifstream in(p, std::ios::binary);
	return std::string((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
}

struct VkWorld {
	std::string game;                         // spillrepoet
	std::vector<std::string> addons;          // addon-mapper (src/)
	uint32_t seed = 4242;
	std::map<std::string, GenOption> opts;    // "<mod>#<valg>" -> verdi
	bool hooks = true;                        // false: main.lua byttes ut med en tom fil (ingen kroker)
	std::string world_type = REGION_WORLD_TYPE; // «Vanlig verden»
	bool seasons = false;                     // årstider på (rules.seasons): generatoren lager ingen tundra (generator 10)
	std::unique_ptr<Setup> s;
	std::string log;                          // OK/FEIL per addon og advarsler fra generatoren

	static GenOption flag(bool on) {
		GenOption o;
		o.kind = GenOption::Bool;
		o.number = on ? 1 : 0;
		return o;
	}
	bool build() {
		std::vector<std::string> extra;
		ModValue v;
		std::string err;
		if (!parse_json(vk_read_file(game + "/game/mods/base/blocks.json"), v, err)) {
			log = "base/blocks.json: " + err + "\n";
			return false;
		}
		if (const ModValue *list = v.find("blocks"))
			for (const ModValue &b : list->items()) {
				const std::string id = b.get_string("id");
				bool known = false;
				for (int i = 0; i < TB_COUNT; i++) known |= id == BASE_TERRAIN_BLOCK_NAMES[i];
				if (!known) extra.push_back(id);
			}
		ModPackage pkg;
		for (const std::string &d : addons) {
			if (!pkg.add_directory(d, err)) {
				log = "FEIL " + d + ": " + err + "\n";
				return false;
			}
		}
		if (!hooks)
			for (ModFiles &m : pkg.mods)
				for (ModFile &f : m.files)
					if (f.path == "main.lua") f.data = "-- kroker av\n";
		s = std::make_unique<Setup>();
		s->base_biomes = vk_read_file(game + "/game/mods/base/biomes.json");
		s->opts = opts;
		s->ts.seasons = seasons;
		s->ts.world_type = world_type;
		s->build(pkg.mods, seed, extra);
		std::ostringstream o;
		bool ok = true;
		for (const ModInfo &m : s->mm.mods()) {
			o << (m.state == ModInfo::State::Loaded ? "OK " : "FEIL ") << m.id << (m.error.empty() ? "" : ": " + m.error) << "\n";
			ok &= m.state == ModInfo::State::Loaded;
		}
		for (const std::string &w : s->warnings) o << "advarsel: " << w << "\n";
		log = o.str();
		return ok;
	}
	const TerrainGenerator &gen() const { return *s->gen; }
};
