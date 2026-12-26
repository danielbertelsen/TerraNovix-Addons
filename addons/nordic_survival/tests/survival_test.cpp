// Nordic Survival in the real mod engine (no Godot): loads base ids + the addon + a small driver, then checks how fast you freeze on each
// difficulty, that clothes keep you warm, where the damage stops, that creative and the world option turn it off, and that a fire burns wood.
#include "grid_test_world.h"

static const char *DRIVER = R"(
	tnx.on("command", function(e)
		if e.name == "warm" then
			tnx.log("info", string.format("warm %.1f speed %.2f", tnx.needs.get("player:1", "nordic_survival:warmth") or -1, tnx.effects.modifier({ player = 1 }, "speed")))
		elseif e.name == "set" then
			tnx.needs.set("player:1", "nordic_survival:warmth", tonumber(e.args[1]))
		elseif e.name == "put" then
			tnx.log("info", "put " .. tnx.machines.insert(10, 64, 10, e.args[1], tonumber(e.args[2])))
		elseif e.name == "fire" then
			local i = tnx.machines.info(10, 64, 10)
			tnx.log("info", "fire " .. i.state .. " heat " .. string.format("%.1f", tnx.climate.at(11, 64, 10).heat_delta or 0))
		end
	end)
)";

// Open plains with the ground at y = 64.
struct Plains : FakeWorld {
	bool terrain_at(int, int, int, std::string &biome, int &height) override {
		biome = "base:plains";
		height = 64;
		return true;
	}
};

struct Game {
	ModManager mm;
	Plains w;
	std::vector<std::string> equipment;
	std::string mode = "survival";
	double health = 20, hurt = 0;
	std::set<std::string> bars;

	void weather(double degrees) {
		ModValue def = ModValue::map(), model = ModValue::map(), s = ModValue::map(), cal = ModValue::map();
		def.set("temperature", ModValue::number(degrees));
		model.set("default", def);
		model.set("day_swing", ModValue::number(0));
		cal.set("hour", ModValue::number(12));
		s.set("type", ModValue::string("base:clear"));
		s.set("calendar", cal);
		s.set("climate_model", model);
		mm.set_weather_state(s);
	}
	void rules(const char *difficulty, bool cold) {
		ModValue r = ModValue::map(), world = ModValue::map(), mine = ModValue::map();
		r.set("difficulty", ModValue::string(difficulty));
		mm.set_world_rules(r);
		mine.set("cold", ModValue::boolean(cold));
		world.set("nordic_survival", mine);
		mm.set_settings_values(ModValue::map(), world);
	}
	void publish() {
		ModPlayer p{ 1, 0, 64, 0.5, 0 };
		mm.set_players({ p });
		static const char *SLOT[] = { "head", "chest", "legs", "feet" };
		ModValue eq = ModValue::map(), pl = ModValue::map(), all = ModValue::map(), st = ModValue::map();
		for (size_t i = 0; i < equipment.size(); i++) {
			ModValue it = ModValue::map();
			it.set("item", ModValue::string("nordic_survival:" + equipment[i]));
			it.set("count", ModValue::integer(1));
			eq.set(SLOT[i], it);
		}
		pl.set("equipment", eq);
		pl.set("mode", ModValue::string(mode));
		pl.set("health", ModValue::number(health));
		all.set("1", pl);
		st.set("players", all);
		mm.set_game_state(st);
	}
	void seconds(int s) {
		for (int i = 0; i < s * 10; i++) {
			publish();
			mm.tick(TICK_STEP);
			for (const ModAction &a : mm.take_actions()) {
				if (getenv("DBG")) std::printf("  %s %s\n", a.key.c_str(), to_json(a.args).c_str());
				if (a.key == "player_damage") {
					const double n = a.args.get_number("amount");
					hurt += n;
					health -= n;
				}
				if (a.key == "hud_set") bars.insert(a.args.get_string("id"));
				if (a.key == "hud_remove") bars.erase(a.args.get_string("id"));
			}
		}
	}
	std::string cmd(const char *name, const std::vector<std::string> &args = {}) {
		publish();
		ModValue a = ModValue::map(), l = ModValue::list();
		for (const std::string &s : args) l.push(ModValue::string(s));
		a.set("name", ModValue::string(name));
		a.set("args", l);
		mm.take_log();
		mm.dispatch("command", a);
		const std::vector<std::string> log = take_log(mm);
		return log.empty() ? "" : log.back();
	}
	double warmth() { return std::atof(cmd("warm").c_str() + 5); }
};

static bool about(double a, double b, double tol) { return std::fabs(a - b) <= tol; }

int main(int argc, char **argv) {
	if (argc < 3) { std::printf("bruk: survival_test <terranovix-checkout> <addon-repo>\n"); return 2; }
	std::printf("== survival_test ==\n");
	Game g;
	ModPackage pkg;
	std::string err;
	for (const char *kind : { "blocks", "items" }) {
		ModValue v;
		CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/" + kind + ".json"), v, err), err);
		std::vector<std::string> ids;
		if (std::string(kind) == "blocks") ids.push_back("base:air");
		for (const ModValue &b : v.find(kind)->items()) ids.push_back(b.get_string("id"));
		if (std::string(kind) == "blocks") g.mm.set_base_blocks(ids);
	}
	CHECK_MSG(pkg.add_directory(std::string(argv[2]) + "/addons/nordic_survival/src", err), err);
	for (auto &m : pkg.mods) if (m.folder == "src") m.folder = "nordic_survival";
	ModFiles d;
	d.folder = "surv_test";
	d.files = { { "mod.json", R"({"id":"surv_test","api":"1.168","main":"main.lua","depends":["nordic_survival"],"permissions":["world.edit","entities.edit"]})" }, { "main.lua", DRIVER }, { "tags.json", slurp(std::string(argv[1]) + "/game/mods/base/tags.json") } };
	pkg.mods.push_back(d);
	g.mm.load(pkg);
	for (const ModInfo &i : g.mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
	for (const ModLogEntry &l : g.mm.take_log()) CHECK_MSG(l.level < 1, l.mod + ": " + l.text);
	if (failures) return 1;
	g.rules("normal", true);
	g.weather(-10);
	g.publish();
	g.mm.start_world(1, &g.w);

	std::printf("fart: 12, 6 og 3 minutter fra varm til 0 ved -10\n");
	const struct { const char *name; int half; } LEVELS[] = { { "easy", 360 }, { "normal", 180 }, { "hard", 90 } };
	for (const auto &l : LEVELS) {
		g.rules(l.name, true);
		g.cmd("set", { "100" });
		g.seconds(l.half);
		CHECK_MSG(about(g.warmth(), 50, 1.5), std::string(l.name) + " " + g.cmd("warm"));
	}
	CHECK_MSG(g.bars.count("nordic_survival:warmth") && !g.bars.count("nordic_survival:wetness"), "stolpene");

	std::printf("klær: ull holder deg i live ved -6, og varmen kommer tilbake over 10\n");
	g.rules("normal", true);
	g.weather(-6);
	g.equipment = { "wool_hat", "wool_sweater", "wool_trousers", "wool_socks" };
	g.cmd("set", { "50" });
	g.seconds(60);
	CHECK_MSG(about(g.warmth(), 50, 0.1), g.cmd("warm")); // 7 grader: verken opp eller ned
	g.weather(7);
	g.seconds(60);
	CHECK_MSG(g.warmth() > 99, g.cmd("warm"));
	g.equipment.clear();

	std::printf("treg under 30, og skaden stopper ved 10, 1 og 0\n");
	g.weather(-10);
	g.cmd("set", { "28" });
	g.seconds(2);
	CHECK_MSG(g.cmd("warm").find("speed 0.80") != std::string::npos, g.cmd("warm"));
	g.cmd("set", { "5" });
	g.seconds(2);
	CHECK_MSG(g.cmd("warm").find("speed 0.64") != std::string::npos, g.cmd("warm"));
	const double FLOOR[] = { 10, 1, 0 };
	for (int i = 0; i < 3; i++) {
		g.rules(LEVELS[i].name, true);
		g.cmd("set", { "0" });
		g.health = 20;
		g.seconds(100);
		CHECK_MSG(g.health == FLOOR[i], std::string(LEVELS[i].name) + " " + std::to_string(g.health));
	}
	g.cmd("set", { "40" });
	g.seconds(4);
	CHECK_MSG(g.cmd("warm").find("speed 1.00") != std::string::npos, g.cmd("warm"));

	std::printf("av: i kreativ og med verdensvalget\n");
	g.rules("normal", true);
	g.mode = "creative";
	g.cmd("set", { "60" });
	g.seconds(30);
	CHECK_MSG(g.warmth() == 60 && !g.bars.count("nordic_survival:warmth"), g.cmd("warm"));
	g.mode = "survival";
	g.rules("normal", false);
	g.seconds(30);
	CHECK_MSG(g.warmth() == 60 && !g.bars.count("nordic_survival:warmth"), g.cmd("warm"));

	std::printf("bålet brenner en kubbe på 90 sekunder\n");
	g.w.place(g.mm, 10, 64, 10, "nordic_survival:campfire");
	g.seconds(1);
	CHECK_MSG(g.cmd("fire").find("fire idle") != std::string::npos, g.cmd("fire"));
	CHECK_MSG(g.cmd("put", { "base:spruce_log", "1" }).find("put 1") != std::string::npos, "put");
	g.seconds(80);
	CHECK_MSG(g.cmd("fire").find("fire working") != std::string::npos, g.cmd("fire"));
	g.seconds(12);
	CHECK_MSG(g.cmd("fire").find("fire idle") != std::string::npos, g.cmd("fire"));

	std::printf(failures ? "%d FEIL\n" : "survival_test: alt OK\n", failures);
	return failures ? 1 : 0;
}
