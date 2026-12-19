// Nordic Farming in the real mod engine (no Godot): loads base ids + the addon + a small driver, then checks that the
// data loads without warnings, crops grow stage by stage only on farmland, the hoe tills grass, and the fishing rod gives a fish.
#include "grid_test_world.h"

static std::string ROOT;

// The shared fake world refuses set_block; this one applies it at once (the real server does it in its next step).
struct TW : FakeWorld {
	bool set_block(const BlockPos &bp, const std::string &id) override {
		if (bp.frame != 0) return false;
		blocks[{ bp.x, bp.y, bp.z }] = id;
		return true;
	}
};
struct FEnv {
	ModManager mm;
	TW w;
	std::vector<std::string> log;
	std::string cmd(const std::string &name, const std::vector<std::string> &args, const std::string &prefix) {
		ModValue a = ModValue::map();
		ModValue l = ModValue::list();
		for (const std::string &s : args) l.push(ModValue::string(s));
		a.set("name", ModValue::string(name));
		a.set("args", l);
		mm.dispatch("command", a);
		log = take_log(mm);
		return last_with(log, prefix);
	}
};


static ModFiles driver() {
	ModFiles d;
	d.folder = "farm_test";
	d.files.push_back({ "mod.json", R"({"id":"farm_test","api":"1.168","main":"main.lua","depends":["nordic_farming"],"permissions":["world.edit"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.on("command", function(e)
			if e.name == "ex" then
				tnx.log("info", "ex " .. e.args[1] .. " " .. tostring(tnx.items.exists(e.args[1])))
			elseif e.name == "bx" then
				tnx.log("info", "bx " .. e.args[1] .. " " .. tostring(tnx.world.block_exists(e.args[1])))
			elseif e.name == "tag" then
				tnx.log("info", "tag " .. tostring(tnx.world.has_tag(e.args[1], e.args[2])))
			end
		end)
	)" });
	return d;
}

static bool yes(FEnv &e, const char *cmd, const std::string &id) {
	return e.cmd(cmd, { id }, std::string(cmd) + " ").find("true") != std::string::npos;
}
static void seconds(FEnv &e, double s) {
	for (int i = 0; i < int(s * 10 + 0.5); i++) e.mm.tick(TICK_STEP);
	take_log(e.mm);
}
static std::string at(FEnv &e, int x, int y, int z) {
	const auto it = e.w.blocks.find({ x, y, z });
	return it == e.w.blocks.end() ? "air" : it->second;
}
static void dispatch(FEnv &e, const char *ev, const std::vector<std::pair<std::string, ModValue>> &fields) {
	ModValue a = ModValue::map();
	for (const auto &f : fields) a.set(f.first, f.second);
	e.mm.dispatch(ev, a);
}
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int i) { return ModValue::integer(i); }

int main(int argc, char **argv) {
	if (argc < 3) { std::printf("bruk: farming_test <terranovix-checkout> <addon-repo>\n"); return 2; }
	ROOT = argv[2];
	std::printf("== farming_test ==\n");
	FEnv e;
	ModPackage pkg;
	std::string err;
	{
		ModValue v;
		std::string perr;
		CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/blocks.json"), v, perr), perr);
		std::vector<std::string> ids = { "base:air" };
		if (const ModValue *bl = v.find("blocks"))
			for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
		e.mm.set_base_blocks(ids);
	}
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_farming/src", err), err);
	for (auto &m : pkg.mods) if (m.folder == "src") m.folder = "nordic_farming";
	pkg.mods.push_back(driver());
	e.mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : e.mm.mods()) if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	CHECK_MSG(load_err.empty(), load_err);
	if (!load_err.empty()) return 1;
	for (const ModLogEntry &l : e.mm.take_log()) {
		if (l.level >= 1 && l.mod == "nordic_farming") std::printf("logg [%s] %s\n", l.mod.c_str(), l.text.c_str());
		CHECK_MSG(!(l.level >= 1 && l.mod == "nordic_farming"), l.text);
	}
	e.mm.start_world(1, &e.w);
	take_log(e.mm);

	std::printf("data: gjenstander, blokker og merkelapper\n");
	for (const char *c : { "potato", "carrot", "turnip", "onion", "cabbage", "pea", "barley", "rye", "oats", "flax", "woad", "madder", "weld" }) {
		for (int n = 1; n <= 3; n++) CHECK_MSG(yes(e, "bx", std::string("nordic_farming:") + c + "_" + std::to_string(n)), c);
	}
	for (const char *b : { "quern", "kitchen", "smokehouse" }) CHECK_MSG(yes(e, "bx", std::string("nordic_farming:") + b), b);
	CHECK(e.cmd("tag", { "nordic_farming:dye_red", "#nordic_farming:dyes" }, "tag ").find("true") != std::string::npos);
	CHECK(e.cmd("tag", { "nordic_farming:salmon", "#nordic_farming:raw_fish" }, "tag ").find("true") != std::string::npos);

	std::printf("vekst: trinn for trinn, bare på åker\n");
	e.w.place(e.mm, 0, 19, 0, "base:farmland");
	e.w.place(e.mm, 0, 20, 0, "nordic_farming:potato_1");
	e.w.place(e.mm, 5, 19, 5, "base:dirt");
	e.w.place(e.mm, 5, 20, 5, "nordic_farming:potato_1"); // no farmland below
	auto update = [&](int x, int y, int z, const std::string &b) {
		dispatch(e, "block_update", { { "x", I(x) }, { "y", I(y) }, { "z", I(z) }, { "frame", I(0) }, { "block", S(b) }, { "dt", ModValue::number(1e6) }, { "reason", S("wake") } });
		if (getenv("DBG")) for (auto &l : take_log(e.mm)) std::printf("  log: %s\n", l.c_str());
		seconds(e, 0.5);
	};
	update(0, 20, 0, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_farming:potato_2", at(e, 0, 20, 0));
	update(0, 20, 0, "nordic_farming:potato_2");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_farming:potato_3", at(e, 0, 20, 0));
	update(5, 20, 5, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 5, 20, 5) == "nordic_farming:potato_1", "ingen vekst uten åker: " + at(e, 5, 20, 5));
	update(0, 20, 0, "nordic_farming:potato_3"); // ripe plants are not registered: nothing happens
	CHECK(at(e, 0, 20, 0) == "nordic_farming:potato_3");

	std::printf("vekst i regn (weather.get().precipitation er en tekst)\n");
	ModValue rain = ModValue::map();
	rain.set("type", ModValue::string("base:rain"));
	rain.set("precipitation", ModValue::string("rain"));
	e.mm.set_weather_state(rain);
	e.w.place(e.mm, 2, 19, 0, "base:farmland");
	e.w.place(e.mm, 2, 20, 0, "nordic_farming:potato_1");
	update(2, 20, 0, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 2, 20, 0) == "nordic_farming:potato_2", at(e, 2, 20, 0));

	std::printf("hakke: gress blir åker, bare med fri luft over\n");
	e.w.place(e.mm, 10, 19, 10, "base:grass");
	e.w.place(e.mm, 12, 19, 12, "base:grass");
	e.w.place(e.mm, 12, 20, 12, "base:stone");
	dispatch(e, "item_used", { { "player", I(1) }, { "item", S("base:iron_hoe") }, { "count", I(1) }, { "has_target", ModValue::boolean(true) }, { "x", I(10) }, { "y", I(19) }, { "z", I(10) } });
	dispatch(e, "item_used", { { "player", I(1) }, { "item", S("base:iron_hoe") }, { "count", I(1) }, { "has_target", ModValue::boolean(true) }, { "x", I(12) }, { "y", I(19) }, { "z", I(12) } });
	seconds(e, 0.5);
	CHECK_MSG(at(e, 10, 19, 10) == "base:farmland", at(e, 10, 19, 10));
	CHECK_MSG(at(e, 12, 19, 12) == "base:grass", at(e, 12, 19, 12));

	std::printf("fiske: kast, napp, dra inn gir en fisk\n");
	e.w.place(e.mm, 20, 19, 20, "base:water");
	e.mm.set_players({ { 1, 20.5, 20.0, 18.5, 0 } });
	e.mm.on_client_added(1);
	take_log(e.mm);
	e.mm.take_actions();
	auto look_at = [&](double pitch) { // yaw pi: looks towards +z, where the water is
		ModValue st = ModValue::map(), pl = ModValue::map(), one = ModValue::map();
		one.set("yaw", ModValue::number(3.14159265));
		one.set("pitch", ModValue::number(pitch));
		one.set("eye", ModValue::number(1.62));
		pl.set("1", one);
		st.set("players", pl);
		e.mm.set_game_state(st);
	};
	auto use_rod = [&]() {
		dispatch(e, "item_used", { { "player", I(1) }, { "item", S("nordic_farming:fishing_rod") }, { "count", I(1) }, { "has_target", ModValue::boolean(false) }, { "x", I(0) }, { "y", I(0) }, { "z", I(0) } }); // the player's target ray goes through water
	};
	std::vector<ModAction> seen;
	auto pump = [&](double secs, const std::string &until) { // tick until a message with this key shows (or the time is up)
		for (int i = 0; i < int(secs * 10); i++) {
			e.mm.tick(TICK_STEP);
			for (ModAction &a : e.mm.take_actions()) seen.push_back(a);
			for (const ModAction &a : seen) if (a.key == until) return true;
		}
		return false;
	};
	auto has_key = [&](const std::string &k) { for (const ModAction &a : seen) if (a.key == k) return true; return false; };
	auto gave = [&]() { for (const ModAction &a : seen) if (a.key == "give" && a.player == 1) return a.args.get_string("item"); return std::string(); };
	look_at(0.5); // up in the air: no cast
	use_rod();
	CHECK(!pump(0.2, "nordic_farming.fish.cast"));
	look_at(-0.7);
	use_rod();
	CHECK(pump(0.1, "nordic_farming.fish.cast"));
	CHECK_MSG(pump(16, "nordic_farming.fish.bite"), "napp innen 16 s");
	seen.clear();
	use_rod();
	pump(0.2, "give");
	const std::string fish = gave();
	CHECK_MSG(fish.rfind("nordic_farming:", 0) == 0, "fisk: '" + fish + "'");
	seen.clear();
	use_rod(); // cast again, then wait out the 3 s window: the fish gets away
	CHECK(pump(16, "nordic_farming.fish.bite"));
	CHECK_MSG(pump(4, "nordic_farming.fish.lost"), "den slapp unna");
	seen.clear();
	use_rod(); // a new cast works after a lost fish
	CHECK(pump(0.1, "nordic_farming.fish.cast"));
	use_rod(); // reel in too early: no fish
	pump(0.1, "x");
	CHECK(has_key("nordic_farming.fish.reeled") && gave().empty());

	std::printf("ville frø: ingen feil\n");
	for (int i = 0; i < 300; i++)
		dispatch(e, "block_changed", { { "x", I(30 + i % 7) }, { "y", I(20) }, { "z", I(30) }, { "old", S("base:tall_grass") }, { "new", S("base:air") }, { "player", I(1) } });
	seconds(e, 0.5);
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2), l.text);

	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
