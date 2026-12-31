// Can everything be made? Loads the real addons in the real mod engine (no world, no Godot) and works out what a player can
// reach from what is mined: with Nordic Ores all parts, without it still every machine in Nordic Power and Nordic Oil.
#include "core/mod/api/api_books.h"
#include "core/mod/api/api_sims.h"
#include "fx_test_util.h"
#include <functional>

static std::string ROOT;
using Ids = std::set<std::string>;
static bool starts(const std::string &s, const std::string &p) { return s.rfind(p, 0) == 0; }

// One way to make things: every group needs one of its ids.
struct Way {
	std::vector<std::vector<std::string>> needs;
	std::vector<std::string> gives;
};

struct Pack {
	ModManager mm;
	std::map<std::string, Way> ways;
	std::map<std::string, Ids> tags;
	Ids made; // everything reachable
	explicit Pack(const std::vector<std::string> &addons) {
		mm.set_base_blocks({ "base:air", "base:stone", "base:glass" });
		ModPackage pkg;
		for (const std::string &id : addons) {
			std::string err;
			CHECK_MSG(pkg.add_directory(ROOT + "/addons/" + id + "/src", err), err);
			pkg.mods.back().folder = id;
		}
		mm.load(pkg);
		for (const ModInfo &m : mm.mods()) CHECK_MSG(m.state == ModInfo::State::Loaded, m.id + ": " + m.error);
		for (const ModLogEntry &l : mm.take_log()) CHECK_MSG(l.level < 1 || l.mod == "base", l.mod + ": " + l.text);
		for (const char *g : { "planks", "logs", "building_stone", "sticks" }) tags[std::string("base:") + g] = { "base:any" };
		std::map<std::string, std::vector<std::vector<std::string>>> built; // machine -> its blocks
		for (const ModData &d : mm.content().data) {
			if (d.kind == "tag") {
				for (const ModValue &m : d.value.find("members")->items()) tags[d.value.get_string("tag")].insert(m.as_string());
			} else if (d.kind == "multiblock") {
				if (const ModValue *key = d.value.find("key"))
					for (const auto &e : key->entries()) built[d.value.get_string("id")].push_back(ids(e.second));
			}
		}
		for (const ModData &d : mm.content().data) {
			Way w;
			if (d.kind == "recipe" || d.kind == "recipe_replace") {
				if (const ModValue *l = d.value.find("ingredients"))
					for (const ModValue &i : l->items()) w.needs.push_back(ids(i));
				if (const ModValue *k = d.value.find("key"))
					for (const auto &e : k->entries()) w.needs.push_back(ids(e.second));
				if (const ModValue *i = d.value.find("input")) w.needs.push_back(ids(*i));
				CHECK_MSG(!w.needs.empty(), d.value.get_string("id"));
				w.gives = ids(*d.value.find("result"));
			} else if (d.kind == "machine_recipe") {
				w.needs = built[d.value.get_string("machine")];
				if (const ModValue *in = d.value.find("inputs"))
					for (const auto &e : in->entries()) w.needs.push_back({ e.first });
				if (const ModValue *out = d.value.find("outputs"))
					for (const auto &e : out->entries()) w.gives.push_back(e.first);
			} else continue;
			ways[d.value.get_string("id")] = w;
		}
		for (bool more = true; more;) {
			more = false;
			for (const auto &w : ways) {
				bool all = true;
				for (const auto &group : w.second.needs) {
					bool any = false;
					for (const std::string &id : group) any = any || have(id);
					all = all && any;
				}
				if (all)
					for (const std::string &g : w.second.gives) more = made.insert(g).second || more;
			}
		}
	}
	static std::vector<std::string> ids(const ModValue &v) {
		if (v.is_string()) return { v.as_string() };
		if (v.is_map()) return { v.get_string("item") };
		std::vector<std::string> out;
		for (const ModValue &x : v.items()) out.push_back(ids(x)[0]);
		return out;
	}
	bool have(const std::string &id) const {
		if (id[0] == '#') {
			const auto t = tags.find(id.substr(1));
			if (t == tags.end()) return false;
			for (const std::string &m : t->second)
				if (have(m)) return true;
			return false;
		}
		static const Ids mined = { "tnx:oil", "tnx:water", "nordic_ores:quartz", "nordic_ores:graphite", "nordic_ores:sulfur",
			"nordic_ores:salt", "nordic_ores:limestone", "nordic_ores:phosphate", "nordic_ores:potash", "nordic_ores:fluorite" };
		return starts(id, "base:") || (starts(id, "nordic_ores:raw_") && id.find("_block") == std::string::npos) || mined.count(id) || made.count(id);
	}
	// What the recipes of an addon should make, but nobody can.
	std::string missing(const std::string &addon) const {
		std::string out;
		for (const auto &w : ways)
			for (const std::string &g : w.second.gives)
				if (starts(g, addon + ":") && !have(g)) out += g + " ";
		return out;
	}
};

int main(int argc, char **argv) {
	if (argc < 2) return std::printf("bruk: parts_test <addon-repo>\n"), 2;
	ROOT = argv[1];
	const std::vector<std::string> rest = { "nordic_machines", "nordic_logistics", "nordic_power", "nordic_oil" };
	{
		std::printf("med Nordic Ores\n");
		std::vector<std::string> all = rest;
		all.push_back("nordic_ores");
		Pack p(all);
		for (const char *a : { "nordic_machines", "nordic_power", "nordic_oil", "nordic_ores", "nordic_logistics" }) CHECK_MSG(p.missing(a).empty(), p.missing(a));
		CHECK(p.have("nordic_oil:rubber") && p.have("nordic_oil:plastic") && p.have("nordic_oil:asphalt"));
		CHECK(p.tags["nordic_machines:rubber"].count("nordic_oil:rubber") && p.tags["nordic_machines:plastic"].count("nordic_oil:plastic"));
		const ItemOrders &o = p.mm.api().item_orders();
		std::string idle;
		size_t parts = 0;
		for (const std::string &id : o.on_demand)
			if (starts(id, "nordic_machines:")) {
				parts++;
				if (!o.ordered(id)) idle += " " + id.substr(16);
			}
		std::printf("  %zu deler, ikke i bruk:%s\n", parts, idle.c_str());
		CHECK(parts == 78);
		// every part of tier 3 to 5 goes into a machine
		for (const char *id : { "electric_motor_large", "drill_bit_diamond", "drill_bit_tungsten", "antenna", "display_panel", "battery_cell",
				"machine_casing_t5", "circuit_board_t5", "coil_block_aurora", "machine_frame_t3", "gear_titanium", "capacitor" })
			CHECK_MSG(o.ordered(std::string("nordic_machines:") + id), id);
	}
	{
		std::printf("uten Nordic Ores\n");
		Pack p(rest);
		for (const char *a : { "nordic_power", "nordic_oil", "nordic_logistics" }) CHECK_MSG(p.missing(a).empty(), p.missing(a));
		CHECK(!p.have("nordic_machines:plate_titanium"));
	}
	{
		std::printf("Nordic Ores alene\n");
		Pack p({ "nordic_ores" });
		CHECK_MSG(p.missing("nordic_ores").empty(), p.missing("nordic_ores"));
	}
	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
