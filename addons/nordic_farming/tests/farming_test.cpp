// Nordic Farming in the real mod engine (no Godot): loads base ids + the addon + a small driver, then checks that the
// data loads without warnings, crops grow stage by stage only on farmland, the hoe tills grass, and the fishing rod gives a fish.
#include "grid_test_world.h"

static std::string ROOT;

// The shared fake world refuses set_block; this one applies it at once (the real server does it in its next step).
struct TW : FakeWorld {
	bool terrain_at(int, int, int, std::string &biome, int &height) override { biome = "base:plains"; height = 19; return true; }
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
			elseif e.name == "put" then
				tnx.log("info", "put " .. math.floor(tnx.machines.insert(tonumber(e.args[1]), 20, 60, e.args[2], tonumber(e.args[3]))))
			elseif e.name == "put100" then
				tnx.log("info", "put " .. math.floor(tnx.machines.insert(tonumber(e.args[1]), 20, 100, e.args[2], tonumber(e.args[3]))))
			elseif e.name == "m100" then
				local i, t = tnx.machines.info(tonumber(e.args[1]), 20, 100), {}
				for id, b in pairs(i.buffers) do if b.amount > 0 then t[#t + 1] = id:gsub("^.*:", "") .. "=" .. math.floor(b.amount) end end
				table.sort(t)
				tnx.log("info", "m " .. i.state .. " " .. string.format("%.2f", i.speed) .. " " .. table.concat(t, ","))
			elseif e.name == "fx" then
				tnx.log("info", "fx " .. tostring(tnx.effects.has({ player = 1 }, e.args[1])))
			elseif e.name == "swarm" then
				tnx.machines.set_slot(tonumber(e.args[1]), 20, 60, "swarm", "nordic_farming:bee_swarm", 1)
			elseif e.name == "m" then -- state, speed and what lies in the buffers
				local i, t = tnx.machines.info(tonumber(e.args[1]), 20, 60), {}
				for id, b in pairs(i.buffers) do if b.amount > 0 then t[#t + 1] = id:gsub("^.*:", "") .. "=" .. math.floor(b.amount) end end
				table.sort(t)
				tnx.log("info", "m " .. i.state .. " " .. string.format("%.2f", i.speed) .. " " .. table.concat(t, ","))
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
// What the game publishes about the sky: the season, the weather and a climate of 15 degrees where rain falls.
static ModValue sky_state(const char *season, const char *type) {
	ModValue s = ModValue::map(), cal = ModValue::map(), model = ModValue::map(), def = ModValue::map(), falls = ModValue::map();
	cal.set("season", ModValue::string(season));
	def.set("temperature", ModValue::number(15.0));
	falls.set("base:precipitation", ModValue::number(0.6));
	model.set("default", def);
	model.set("falls", falls);
	s.set("type", ModValue::string(type));
	s.set("calendar", cal);
	s.set("climate_model", model);
	return s;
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
	for (const char *b : { "quern", "kitchen", "smokehouse", "beehive", "beeswax_candle" }) CHECK_MSG(yes(e, "bx", std::string("nordic_farming:") + b), b);
	CHECK(e.cmd("tag", { "nordic_farming:dye_red", "#nordic_farming:dyes" }, "tag ").find("true") != std::string::npos);
	CHECK(e.cmd("tag", { "nordic_farming:salmon", "#nordic_farming:raw_fish" }, "tag ").find("true") != std::string::npos);

	std::printf("vekst: motoren lar plantene i crops.json vokse, bare på åker og ikke om vinteren\n");
	e.w.place(e.mm, 0, 19, 0, "base:farmland");
	e.w.place(e.mm, 0, 20, 0, "nordic_farming:potato_1");
	e.w.place(e.mm, 5, 19, 5, "base:dirt");
	e.w.place(e.mm, 5, 20, 5, "nordic_farming:potato_1"); // no farmland below
	auto away = [&](int x, int y, int z, const std::string &b) { // the chunk was unloaded for a very long time
		e.mm.on_chunk_wake(0, 1e6, false, "wake", { { { x, y, z }, b } });
		if (getenv("DBG")) for (auto &l : take_log(e.mm)) std::printf("  log: %s\n", l.c_str());
		seconds(e, 0.5);
	};
	e.mm.set_weather_state(sky_state("winter", "base:clear"));
	away(0, 20, 0, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_farming:potato_1", "ingen vekst om vinteren: " + at(e, 0, 20, 0));
	e.mm.set_weather_state(sky_state("summer", "base:clear"));
	away(0, 20, 0, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_farming:potato_3", at(e, 0, 20, 0));
	away(5, 20, 5, "nordic_farming:potato_1");
	CHECK_MSG(at(e, 5, 20, 5) == "nordic_farming:potato_1", "ingen vekst uten åker: " + at(e, 5, 20, 5));
	const std::vector<std::string> grows = e.mm.update_blocks();
	for (const char *c : { "potato", "carrot", "turnip", "onion", "cabbage", "pea", "barley", "rye", "oats", "flax", "woad", "madder", "weld" })
		for (const char *n : { "_1", "_2" }) CHECK_MSG(std::count(grows.begin(), grows.end(), std::string("nordic_farming:") + c + n) == 1, std::string(c) + n);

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

	std::printf("stasjonene er maskiner: kvern, kjel (honning og bivoks) og røykeovn\n");
	auto machine = [&](int x) { return e.cmd("m", { std::to_string(x) }, "m "); };
	auto put = [&](int x, const char *id, int n) { return e.cmd("put", { std::to_string(x), id, std::to_string(n) }, "put "); };
	e.w.place(e.mm, 60, 20, 60, "nordic_farming:quern");
	e.w.place(e.mm, 64, 20, 60, "nordic_farming:kitchen");
	e.w.place(e.mm, 68, 20, 60, "nordic_farming:smokehouse");
	e.w.place(e.mm, 72, 20, 60, "nordic_farming:beehive");
	seconds(e, 1);
	CHECK(put(60, "nordic_farming:rye", 2) == "put 2");
	CHECK(put(64, "nordic_farming:honeycomb", 1) == "put 1");
	CHECK(put(68, "nordic_farming:cod", 1) == "put 1");
	CHECK_MSG(put(68, "base:oak_planks", 1) == "put 1", "ved er en merkelapp");
	seconds(e, 23);
	CHECK_MSG(machine(60) == "m idle 1.00 rye_flour=2", machine(60));
	CHECK_MSG(machine(64) == "m idle 1.00 beeswax=1,honey=1", machine(64));
	CHECK_MSG(machine(68) == "m idle 1.00 smoked_cod=1", machine(68));

	std::printf("bikube: blomster gir fart, vinteren stopper den\n");
	auto season = [&](const char *name) { e.mm.set_weather_state(sky_state(name, "base:clear")); };
	auto hive_update = [&]() {
		dispatch(e, "block_update", { { "x", I(72) }, { "y", I(20) }, { "z", I(60) }, { "frame", I(0) }, { "block", S("nordic_farming:beehive") }, { "dt", ModValue::number(10) }, { "reason", S("interval") } });
		seconds(e, 1);
	};
	season("summer");
	e.cmd("swarm", { "72" }, "");
	hive_update();
	CHECK_MSG(machine(72).rfind("m off", 0) == 0, "ingen blomster: " + machine(72));
	for (int i = 0; i < 6; i++) e.w.place(e.mm, 70 + i, 20, 62, "nordic_farming:flax_3");
	hive_update();
	CHECK_MSG(machine(72).rfind("m working 0.50", 0) == 0, "seks blomster er halv fart: " + machine(72));
	e.mm.set_weather_state(sky_state("summer", "base:precipitation"));
	hive_update();
	CHECK_MSG(machine(72).rfind("m working 0.25", 0) == 0, "regn halverer farten: " + machine(72));
	e.w.place(e.mm, 72, 24, 60, "base:stone");
	hive_update();
	CHECK_MSG(machine(72).rfind("m working 0.50", 0) == 0, "kuba står under tak: " + machine(72));
	season("winter");
	hive_update();
	CHECK_MSG(machine(72).rfind("m off", 0) == 0, "vinter: " + machine(72));
	season("summer");
	for (int i = 0; i < 6; i++) e.w.place(e.mm, 70 + i, 20, 63, "nordic_farming:flax_3");
	hive_update();
	seconds(e, 245);
	CHECK_MSG(machine(72) == "m working 1.00 honeycomb=1", machine(72));

	std::printf("punkt 806: tørkestativ, mjødtønne og måltider med varig virkning\n");
	{
		season("summer");
		for (const char *b : { "drying_rack", "mead_barrel" }) CHECK_MSG(yes(e, "bx", std::string("nordic_farming:") + b), b);
		e.w.place(e.mm, 90, 20, 100, "nordic_farming:drying_rack");
		e.w.place(e.mm, 94, 20, 100, "nordic_farming:mead_barrel");
		seconds(e, 1);
		auto put100 = [&](int x, const char *id, int n) { return e.cmd("put100", { std::to_string(x), id, std::to_string(n) }, "put "); };
		auto m100 = [&](int x) { return e.cmd("m100", { std::to_string(x) }, "m "); };
		auto rack_update = [&]() {
			dispatch(e, "block_update", { { "x", I(90) }, { "y", I(20) }, { "z", I(100) }, { "frame", I(0) }, { "block", S("nordic_farming:drying_rack") }, { "dt", ModValue::number(10) }, { "reason", S("interval") } });
			seconds(e, 0.5);
		};
		CHECK(put100(90, "nordic_farming:cod", 1) == "put 1");
		e.mm.set_weather_state(sky_state("summer", "base:precipitation"));
		rack_update();
		CHECK_MSG(m100(90).rfind("m off", 0) == 0, "regn stopper tørkingen: " + m100(90));
		season("summer");
		rack_update();
		CHECK(put100(94, "nordic_farming:honey", 2) == "put 2");
		CHECK(put100(94, "nordic_farming:bowl", 1) == "put 1");
		seconds(e, 305);
		CHECK_MSG(m100(90) == "m idle 1.00 dried_fish=1", m100(90));
		CHECK_MSG(m100(94) == "m idle 1.00 mead=1", m100(94));

		auto eat = [&](const char *item) { dispatch(e, "item_eaten", { { "player", I(1) }, { "item", S(item) } }); seconds(e, 0.5); };
		auto has = [&](const char *effect) { return e.cmd("fx", { effect }, "fx ").find("true") != std::string::npos; };
		eat("nordic_farming:porridge");
		CHECK(has("nordic_farming:porridge"));
		eat("nordic_farming:vegetable_stew");
		CHECK_MSG(has("nordic_farming:stew") && !has("nordic_farming:porridge"), "ett måltid om gangen");
		eat("nordic_farming:mead");
		CHECK_MSG(has("nordic_farming:mead") && has("nordic_farming:stew"), "mjøden kommer i tillegg");
	}

	std::printf("punkt 791: kompost, vanning, innhøster og pollinering\n");
	{
		season("summer");
		auto update = [&](int x, const char *block, double dt) {
			dispatch(e, "block_update", { { "x", I(x) }, { "y", I(20) }, { "z", I(100) }, { "frame", I(0) }, { "block", S(block) }, { "dt", ModValue::number(dt) }, { "reason", S("interval") } });
			seconds(e, 0.5);
		};
		for (const char *b : { "composter", "loom", "harvester", "sprinkler" }) CHECK_MSG(yes(e, "bx", std::string("nordic_farming:") + b), b);
		e.w.place(e.mm, 80, 20, 100, "nordic_farming:composter");
		e.w.place(e.mm, 84, 20, 100, "nordic_farming:loom");
		seconds(e, 1);
		auto at100 = [&](const std::string &cmd, int x, const char *id, int n) {
			return cmd == "put" ? e.cmd("put100", { std::to_string(x), id, std::to_string(n) }, "put ") : e.cmd("m100", { std::to_string(x) }, "m ");
		};
		CHECK(at100("put", 80, "nordic_farming:rye", 4) == "put 4");
		CHECK(at100("put", 84, "nordic_farming:linen_thread", 3) == "put 3");
		seconds(e, 35);
		CHECK_MSG(at100("m", 80, "", 0) == "m idle 1.00 compost=1", at100("m", 80, "", 0));
		CHECK_MSG(at100("m", 84, "", 0) == "m idle 1.00 linen_cloth=1", at100("m", 84, "", 0));

		// vanningsanlegg: uten vann skjer ingenting, med vann får umodne planter ett trinn
		e.w.place(e.mm, 90, 20, 100, "nordic_farming:sprinkler");
		e.w.place(e.mm, 92, 19, 100, "base:farmland");
		e.w.place(e.mm, 92, 20, 100, "nordic_farming:rye_1");
		update(90, "nordic_farming:sprinkler", 1e6);
		CHECK_MSG(at(e, 92, 20, 100) == "nordic_farming:rye_1", "uten vann: " + at(e, 92, 20, 100));
		e.w.place(e.mm, 89, 20, 100, "base:water");
		update(90, "nordic_farming:sprinkler", 1e6);
		CHECK_MSG(at(e, 92, 20, 100) == "nordic_farming:rye_2", at(e, 92, 20, 100));

		// kompost på en plante
		e.w.place(e.mm, 92, 20, 100, "nordic_farming:rye_2");
		ModValue counts = ModValue::map(), one = ModValue::map(), pl = ModValue::map(), st = ModValue::map();
		counts.set("nordic_farming:compost", I(1));
		one.set("counts", counts);
		pl.set("1", one);
		st.set("players", pl);
		e.mm.set_game_state(st);
		e.mm.set_players({ { 1, 92.5, 20.0, 102.5, 0 } });
		dispatch(e, "item_used", { { "player", I(1) }, { "item", S("nordic_farming:compost") }, { "count", I(1) }, { "has_target", ModValue::boolean(true) }, { "x", I(92) }, { "y", I(20) }, { "z", I(100) } });
		seconds(e, 0.5);
		CHECK_MSG(at(e, 92, 20, 100) == "nordic_farming:rye_3", "kompost: " + at(e, 92, 20, 100));

		// innhøster: moden rug og hvete høstes, sås på nytt og lagres
		e.w.place(e.mm, 100, 20, 100, "nordic_farming:harvester");
		e.w.place(e.mm, 102, 20, 100, "nordic_farming:rye_3");
		e.w.place(e.mm, 103, 20, 100, "base:wheat_3");
		seconds(e, 1);
		MachineSim &ms = const_cast<MachineSim &>(e.mm.machines());
		ms.set_control({ 100, 20, 100 }, { true, 1 }); // en styringsluke holder den
		update(100, "nordic_farming:harvester", 10);
		CHECK_MSG(at(e, 102, 20, 100) == "nordic_farming:rye_3", "stoppet: " + at(e, 102, 20, 100));
		ms.set_control({ 100, 20, 100 }, {});
		update(100, "nordic_farming:harvester", 10);
		CHECK_MSG(at(e, 102, 20, 100) == "nordic_farming:rye_1", at(e, 102, 20, 100));
		CHECK_MSG(at(e, 103, 20, 100) == "base:wheat_1", at(e, 103, 20, 100));
		const std::string held = at100("m", 100, "", 0);
		CHECK_MSG(held.find("rye=") != std::string::npos && held.find("wheat=") != std::string::npos, held);
	}
	std::printf("vinduene: hvert felt godtas av motoren, og oppskrift og sverm kan velges\n");
	seen.clear();
	{
		ModValue bag = ModValue::list(), counts = ModValue::map(), one = ModValue::map(), pl = ModValue::map(), st = ModValue::map();
		for (int i = 0; i < 36; i++) bag.push(ModValue::map());
		counts.set("nordic_farming:bee_swarm", I(1));
		one.set("counts", counts);
		one.set("slots", bag);
		one.set("size", I(36));
		pl.set("1", one);
		st.set("players", pl);
		e.mm.set_game_state(st);
	}
	auto open = [&](int x, const char *block) { // the JSON of the window that opened
		e.mm.set_players({ { 1, x + 1.5, 20.0, 62.5, 0 } });
		e.mm.take_actions();
		dispatch(e, "block_used", { { "player", I(1) }, { "block", S(block) }, { "x", I(x) }, { "y", I(20) }, { "z", I(60) }, { "frame", I(0) }, { "item", S("") } });
		std::string out;
		for (const ModAction &a : e.mm.take_actions()) if (a.key == "ui_open") out = to_json(a.args);
		for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(l.level < 2, l.text);
		return out;
	};
	auto press = [&](const char *window, const char *button, const char *row) {
		ModValue a = ModValue::map();
		a.set("window", S(std::string("nordic_farming:") + window));
		a.set("button", S(button));
		if (*row) a.set("row", S(row));
		std::string err;
		CHECK_MSG(e.mm.ui_answer(1, a, err), err);
	};
	for (const auto &b : std::vector<std::pair<int, const char *>>{ { 60, "nordic_farming:quern" }, { 64, "nordic_farming:kitchen" }, { 68, "nordic_farming:smokehouse" } })
		CHECK_MSG(open(b.first, b.second).find("\"recipes\"") != std::string::npos, b.second);
	CHECK(open(64, "nordic_farming:kitchen").find("need_1") == std::string::npos);
	press("station", "recipes", "cook_pea_soup");
	CHECK_MSG(open(64, "nordic_farming:kitchen").find("need_3") != std::string::npos, "ertesuppe trenger tre ting");
	put(64, "nordic_farming:honeycomb", 1);
	seconds(e, 10);
	CHECK_MSG(machine(64) == "m idle 1.00 beeswax=1,honey=1,honeycomb=1", "bare den valgte oppskriften: " + machine(64));
	press("station", "recipes", "auto");
	seconds(e, 10);
	CHECK_MSG(machine(64) == "m idle 1.00 beeswax=2,honey=2", machine(64));
	CHECK(open(72, "nordic_farming:beehive").find("nordic_farming.hive.working") != std::string::npos);
	press("hive", "swarm", "");
	CHECK_MSG(gave().empty(), gave());
	for (ModAction &a : e.mm.take_actions()) seen.push_back(a);
	CHECK_MSG(gave() == "nordic_farming:bee_swarm", "svermen kommer tilbake: " + gave());
	CHECK(open(72, "nordic_farming:beehive").find("nordic_farming.hive.empty") != std::string::npos);
	press("hive", "swarm", "");
	seconds(e, 1);
	CHECK_MSG(machine(72).rfind("m working", 0) == 0, "svermen er inne igjen: " + machine(72));

	std::printf("pollinering: en hugget moden plante nær kuba gir av og til én ekstra\n");
	{
		auto extra = [&](int x) {
			e.mm.take_actions();
			for (int i = 0; i < 100; i++)
				dispatch(e, "block_changed", { { "x", I(x) }, { "y", I(20) }, { "z", I(60) }, { "frame", I(0) }, { "old", S("nordic_farming:rye_3") }, { "new", S("base:air") }, { "player", I(1) } });
			int n = 0;
			for (const ModAction &a : e.mm.take_actions()) n += to_json(a.args).find("nordic_farming:rye") != std::string::npos;
			return n;
		};
		const int near = extra(74);
		CHECK_MSG(near > 20 && near < 80, "nær kuba: " + std::to_string(near));
		CHECK(extra(200) == 0);
	}

	std::printf("bisvermer finnes i løv, ikke om vinteren\n");
	auto swarms = [&]() {
		e.mm.take_actions();
		for (int i = 0; i < 400; i++)
			dispatch(e, "block_changed", { { "x", I(30) }, { "y", I(20) }, { "z", I(30) }, { "old", S("base:birch_leaves") }, { "new", S("base:air") }, { "player", I(1) } });
		int n = 0;
		for (const ModAction &a : e.mm.take_actions()) n += to_json(a.args).find("bee_swarm") != std::string::npos;
		return n;
	};
	CHECK(swarms() > 0);
	season("winter");
	CHECK(swarms() == 0);
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2), l.text);

	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
