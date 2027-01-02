// Nordic Survival in the real mod engine (no Godot): loads base ids + the addon + a small driver, then checks how fast you freeze on each
// difficulty, that clothes keep you warm, where the damage stops, that creative and the world option turn it off, and that a fire burns wood.
#include "grid_test_world.h"

static const char *DRIVER = R"(
	tnx.on("command", function(e)
		if e.name == "warm" then
			tnx.log("info", string.format("warm %.1f speed %.2f", tnx.needs.get("player:1", "nordic_survival:warmth") or -1, tnx.effects.modifier({ player = 1 }, "speed")))
		elseif e.name == "set" then
			tnx.needs.set("player:1", "nordic_survival:warmth", tonumber(e.args[1]))
		elseif e.name == "need" then
			if e.args[2] then tnx.needs.set("player:1", "nordic_survival:" .. e.args[1], tonumber(e.args[2])) end
			tnx.log("info", string.format("need %.1f", tnx.needs.get("player:1", "nordic_survival:" .. e.args[1]) or -1))
		elseif e.name == "wet" then
			tnx.climate.set_wetness("player:1", 1)
			tnx.log("info", "wet")
		elseif e.name == "sick" then
			if e.args[1] then tnx.effects.apply({ player = 1 }, "nordic_survival:sick") end
			tnx.log("info", "sick " .. tostring(tnx.effects.has({ player = 1 }, "nordic_survival:sick")))
		elseif e.name == "foul" then
			for x = -3, 3 do for z = -3, 3 do tnx.pollution.emit(e.args[1], x * 32 + 16, 64, z * 32 + 16, tonumber(e.args[2]), 0) end end
		elseif e.name == "lungs" then
			tnx.log("info", string.format("lung %.1f", tnx.needs.get("player:1", "tnx:lungs") or 100))
		elseif e.name == "put" then
			tnx.log("info", "put " .. tnx.machines.insert(10, 64, 10, e.args[1], tonumber(e.args[2])))
		elseif e.name == "fire" then
			local i = tnx.machines.info(10, 64, 10)
			tnx.log("info", "fire " .. i.state .. " kokt " .. i.buffers["nordic_survival:waterskin_boiled"].amount .. " heat " .. string.format("%.1f", tnx.climate.at(11, 64, 10).heat_delta or 0))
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
	std::map<std::string, int> bag;
	std::string mode = "survival";
	double health = 20, hurt = 0, healed = 0;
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
	void rules(const char *difficulty, bool cold, bool rest = false) { // rest: thirst and varied food
		ModValue r = ModValue::map(), world = ModValue::map(), mine = ModValue::map();
		r.set("difficulty", ModValue::string(difficulty));
		mm.set_world_rules(r);
		mine.set("cold", ModValue::boolean(cold));
		mine.set("thirst", ModValue::boolean(rest));
		mine.set("varied_food", ModValue::boolean(rest));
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
		pl.set("max_health", ModValue::number(20));
		pl.set("hunger", ModValue::number(15));
		pl.set("max_hunger", ModValue::number(20));
		ModValue inv = ModValue::map();
		for (const auto &kv : bag) inv.set(kv.first, ModValue::integer(kv.second));
		pl.set("counts", inv);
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
				if (a.key == "player_heal") healed += a.args.get_number("amount");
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
	// Eats something: how much of its 10 points it fills.
	double eat(const std::string &item) {
		publish();
		ModValue a = ModValue::map();
		a.set("player", ModValue::integer(1));
		a.set("item", ModValue::string(item));
		a.set("food", ModValue::number(10));
		std::string why;
		CHECK(mm.before_event("before_player_eat", a, why));
		mm.dispatch("item_eaten", a);
		return a.get_number("food");
	}
	void use(const std::string &item) {
		publish();
		ModValue a = ModValue::map();
		a.set("player", ModValue::integer(1));
		a.set("item", ModValue::string(item));
		mm.dispatch("item_used", a);
		for (const ModAction &x : mm.take_actions()) {
			if (x.key == "take") bag[x.args.get_string("item")] -= x.args.get_int("count");
			if (x.key == "give") bag[x.args.get_string("item")] += x.args.get_int("count");
		}
	}
	void sleep() { // a night in the bed where the player stands
		publish();
		ModValue a = ModValue::map();
		a.set("player", ModValue::integer(1));
		a.set("x", ModValue::integer(0));
		a.set("y", ModValue::integer(64));
		a.set("z", ModValue::integer(0));
		mm.dispatch("sleep_started", a);
		ModValue n = ModValue::map();
		n.set("day", ModValue::integer(2));
		n.set("hour", ModValue::integer(6));
		mm.dispatch("night_skipped", n);
	}
	double need(const char *name) { return std::atof(cmd("need", { name }).c_str() + 5); }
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
	d.files = { { "mod.json", R"({"id":"surv_test","api":"1.168","main":"main.lua","depends":["nordic_survival"],"permissions":["world.edit","entities.edit","players.affect"]})" }, { "main.lua", DRIVER }, { "tags.json", slurp(std::string(argv[1]) + "/game/mods/base/tags.json") } };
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

	CHECK_MSG(g.cmd("put", { "base:stick", "3" }).find("put 3") != std::string::npos, "put");
	CHECK_MSG(g.cmd("put", { "nordic_survival:waterskin_water", "1" }).find("put 1") != std::string::npos, "put");
	g.seconds(32);
	CHECK_MSG(g.cmd("fire").find("fire idle kokt 1") != std::string::npos, g.cmd("fire")); // the sticks boiled the water, and did not just burn

	std::printf("tørst: 80, 40 og 25 minutter, skade på 0, og flaska\n");
	const double MIN[] = { 80, 40, 25 };
	for (int i = 0; i < 3; i++) {
		g.rules(LEVELS[i].name, false, true);
		g.cmd("need", { "thirst", "100" });
		g.seconds(120);
		CHECK_MSG(about(g.need("thirst"), 100 - 200 / MIN[i], 0.3), std::string(LEVELS[i].name) + " " + g.cmd("need", { "thirst" }));
	}
	g.rules("normal", false, true);
	g.cmd("need", { "thirst", "0" });
	g.health = 20;
	g.seconds(100);
	CHECK_MSG(g.health == 0 && g.bars.count("nordic_survival:thirst"), std::to_string(g.health)); // normal: tørsten kan drepe
	g.bag = { { "nordic_survival:waterskin_boiled", 1 } };
	g.use("nordic_survival:waterskin_boiled");
	CHECK_MSG(about(g.need("thirst"), 60, 0.1) && g.bag["nordic_survival:waterskin"] == 1 && g.bag["nordic_survival:waterskin_boiled"] == 0, g.cmd("need", { "thirst" }));
	int sick = 0;
	for (int i = 0; i < 300; i++) {
		g.cmd("need", { "thirst", "10" });
		g.bag = { { "nordic_survival:waterskin_water", 1 } };
		g.seconds(1);
		g.use("nordic_survival:waterskin_water");
		if (g.cmd("sick").find("true") != std::string::npos) {
			sick++;
			g.seconds(61);
		}
	}
	CHECK_MSG(sick > 12 && sick < 50, std::to_string(sick)); // one in ten

	std::printf("variert mat: samme mat ned til halvparten, tre grupper helbreder\n");
	const double WANT[] = { 10, 9, 8, 7, 6, 5, 5 };
	for (double want : WANT) {
		const double got = g.eat("base:bread");
		CHECK_MSG(about(got, want, 0.01), std::to_string(got));
	}
	g.cmd("need", { "thirst", "50" });
	g.health = 10;
	g.healed = 0;
	g.seconds(60);
	CHECK_MSG(g.healed == 0, std::to_string(g.healed));
	CHECK(g.eat("base:apple") == 10 && g.eat("base:cooked_meat") == 10);
	CHECK_MSG(about(g.need("thirst"), 50 - 2.5 + 8, 0.3), g.cmd("need", { "thirst" })); // the apple is juicy
	g.seconds(60);
	CHECK_MSG(g.healed == 3, std::to_string(g.healed));
	g.rules("easy", false, true);
	for (int i = 0; i < 7; i++) CHECK(g.eat("base:bread") == 10);
	g.rules("normal", false, false);
	CHECK(g.eat("base:bread") == 10);

	std::printf("heteslag: 12, 6 og 3 minutter ved 41 grader, vann på kroppen kjøler, og du tørster dobbelt\n");
	g.weather(41);
	for (const auto &l : LEVELS) {
		g.rules(l.name, false, true);
		g.cmd("need", { "cool", "100" });
		g.cmd("need", { "thirst", "100" });
		g.seconds(l.half);
		CHECK_MSG(about(g.need("cool"), 50, 1.5), std::string(l.name) + " " + g.cmd("need", { "cool" }));
	}
	CHECK_MSG(about(g.need("thirst"), 100 - 2 * 100 * 90 / 1500.0, 1), g.cmd("need", { "thirst" }));
	CHECK(g.bars.count("nordic_survival:heat"));
	g.rules("normal", false, true);
	g.health = 20;
	g.cmd("need", { "cool", "0" });
	g.seconds(100);
	CHECK_MSG(g.health == 1, std::to_string(g.health));
	g.cmd("need", { "cool", "50" });
	g.cmd("wet");
	g.seconds(10);
	CHECK_MSG(g.need("cool") > 58, g.cmd("need", { "cool" }));
	g.weather(30); // plain summer heat is fine without clothes, but not in wool
	g.cmd("need", { "cool", "50" });
	g.seconds(60);
	CHECK_MSG(g.need("cool") == 100 && !g.bars.count("nordic_survival:heat"), g.cmd("need", { "cool" }));
	g.equipment = { "wool_hat", "wool_sweater", "wool_trousers", "wool_socks" };
	g.seconds(120);
	CHECK_MSG(g.need("cool") < 90, g.cmd("need", { "cool" }));
	g.equipment.clear();
	g.seconds(60);

	std::printf("søvn: kaldt rom tar varme og gjør deg trøtt, varmt rom gjør ingenting\n");
	const double COST[] = { 15, 30, 45 };
	for (int i = 0; i < 3; i++) {
		g.rules(LEVELS[i].name, true, false);
		g.weather(2);
		g.cmd("set", { "80" });
		g.sleep();
		CHECK_MSG(about(g.warmth(), 80 - COST[i], 0.01) && g.cmd("warm").find("speed 0.90") != std::string::npos, g.cmd("warm"));
		g.seconds(301);
	}
	g.cmd("set", { "20" });
	g.sleep();
	CHECK_MSG(g.warmth() == 5, g.cmd("warm"));
	g.weather(20);
	g.seconds(301);
	g.cmd("set", { "80" });
	g.sleep();
	CHECK_MSG(g.warmth() == 80 && g.cmd("warm").find("speed 1.00") != std::string::npos, g.cmd("warm"));

	std::printf("bandasje og urtete\n");
	for (const auto &b : { std::pair<const char *, double>{ "nordic_survival:bandage", 4 }, { "nordic_survival:herb_bandage", 8 } }) {
		g.bag = { { b.first, 2 } };
		g.health = 20;
		g.use(b.first);
		CHECK(g.bag[b.first] == 2); // nothing to heal
		g.health = 5;
		g.healed = 0;
		g.use(b.first);
		g.use(b.first); // the first one still works
		CHECK_MSG(g.bag[b.first] == 1, std::to_string(g.bag[b.first]));
		g.seconds(20);
		CHECK_MSG(about(g.healed, b.second, 0.5), std::to_string(g.healed));
	}
	g.rules("normal", true, true);
	g.cmd("set", { "50" });
	g.cmd("need", { "thirst", "30" });
	g.bag = { { "nordic_survival:herb_tea", 1 } };
	g.cmd("sick", { "on" });
	CHECK(g.cmd("sick").find("true") != std::string::npos);
	g.use("nordic_survival:herb_tea");
	CHECK_MSG(g.warmth() == 70 && about(g.need("thirst"), 90, 0.1) && g.cmd("sick").find("false") != std::string::npos && g.bag["nordic_survival:waterskin"] == 1 && g.bag["nordic_survival:herb_tea"] == 0, g.cmd("warm") + g.cmd("need", { "thirst" }));

	std::printf("skitten luft: maska, luftmåleren og surt vann\n");
	const auto lungs = [&] { return std::atof(g.cmd("lungs").c_str() + 5); };
	g.cmd("foul", { "tnx:smoke", "200" });
	g.seconds(30);
	const double bare = 100 - lungs();
	g.equipment = { "mask" };
	g.seconds(30);
	CHECK_MSG(bare > 1.5 && 100 - lungs() - bare < bare * 0.2, std::to_string(bare) + " " + std::to_string(lungs()));
	g.equipment.clear();
	g.cmd("foul", { "tnx:sour_gas", "3000" });
	g.seconds(300);
	g.publish();
	ModValue meter = ModValue::map();
	meter.set("player", ModValue::integer(1)), meter.set("item", ModValue::string("nordic_survival:air_meter"));
	g.mm.take_actions();
	g.mm.dispatch("item_used", meter);
	std::string said;
	for (const ModAction &a : g.mm.take_actions()) said += a.key + to_json(a.args);
	CHECK_MSG(said.find("survival.meter") != std::string::npos && said.find("water_bad") != std::string::npos, said);
	for (int i = 0; i < 8; i++) { // always ill, not one time in ten
		g.health = 20;
		g.use("nordic_survival:herb_tea"); // no tea: nothing
		g.bag = { { "nordic_survival:herb_tea", 1 } };
		g.use("nordic_survival:herb_tea"); // well again
		g.seconds(2);
		g.cmd("need", { "thirst", "10" });
		g.bag = { { "nordic_survival:waterskin_water", 1 } };
		g.use("nordic_survival:waterskin_water");
		CHECK_MSG(g.cmd("sick").find("true") != std::string::npos, "surt vann gjør syk");
	}

	std::printf(failures ? "%d FEIL\n" : "survival_test: alt OK\n", failures);
	return failures ? 1 : 0;
}
