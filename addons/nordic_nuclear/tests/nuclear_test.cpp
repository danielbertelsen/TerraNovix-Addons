// Nordic Nuclear on the real WorldServer, no Godot: the reactor is built from its window, runs on water and pumps, is stopped by hand, by a
// PLC's write and by a signal, glows and melts when nobody stops it, and the dose rises and sinks with walls, suit, lead case and tablets.
//   bash tests/kjor_tester.sh <terranovix-checkout>
#include "gen_test_util.h"
#include <functional>
#include "core/mod/manager/server_access.h"

static std::string ROOT, CORE;
static const std::string N = "nordic_nuclear:";

static std::string slurp(const std::string &path) {
	std::ifstream f(path, std::ios::binary);
	return std::string(std::istreambuf_iterator<char>(f), {});
}
static const double TICK_DT = 0.1;
static bool has(const std::string &a, const std::string &b) { return a.find(b) != std::string::npos; }
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int64_t i) { return ModValue::integer(i); }

static ModFiles addon(const std::string &id) {
	ModPackage pkg;
	std::string err;
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/" + id + "/src", err), err);
	for (ModFiles &m : pkg.mods)
		if (m.folder == "src") {
			m.folder = id;
			return m;
		}
	return {};
}

// `loop` stands in for turbines and pipes: takes the steam and gives the water back.
static const char *DRIVER = R"(
	tnx.register_block({ id = "drv:power", shape = "cube" })
	tnx.register_grid_node({ block = "drv:power", resource = "tnx:power", role = "source", rate = 50000, voltage = 230 })
	tnx.register_block({ id = "drv:button", shape = "cube" })
	tnx.register_signal_node({ block = "drv:button", role = "emitter", channel = "*", max = 15 })
	tnx.register_block({ id = "drv:lamp", shape = "cube" })
	tnx.register_signal_node({ block = "drv:lamp", role = "receiver", channel = "*", max = 15 })
	tnx.register_block({ id = "drv:steam_tank", shape = "cube" })
	tnx.register_grid_node({ block = "drv:steam_tank", resource = "tnx:gas", role = "storage", rate = 32, capacity = 100000 })
	tnx.register_block({ id = "drv:water", shape = "cube" })
	tnx.register_grid_node({ block = "drv:water", resource = "tnx:fluid", role = "source", rate = 2, item = "tnx:water" })
	tnx.register_block({ id = "drv:rods", shape = "cube" })
	tnx.register_grid_node({ block = "drv:rods", resource = "tnx:items", role = "source", rate = 2, item = "nordic_nuclear:fuel_rod" })
	tnx.register_block({ id = "drv:spent", shape = "cube" })
	tnx.register_grid_node({ block = "drv:spent", resource = "tnx:items", role = "source", rate = 2, item = "nordic_nuclear:spent_fuel_rod" })
	tnx.register_block({ id = "drv:box", shape = "cube" })
	tnx.register_grid_node({ block = "drv:box", resource = "tnx:items", role = "storage", rate = 8, capacity = 100 })
	loop, taken, boiler = false, 0, nil
	-- a pipe through these corners, block by block
	function pipe(id, corners)
		local p = corners[1]
		local x, y, z = p[1], p[2], p[3]
		tnx.world.set_block(x, y, z, id)
		for i = 2, #corners do
			local q = corners[i]
			while x ~= q[1] or y ~= q[2] or z ~= q[3] do
				local function to(a, b) return a < b and a + 1 or a > b and a - 1 or a end
				x, y, z = to(x, q[1]), to(y, q[2]), to(z, q[3])
				tnx.world.set_block(x, y, z, id)
			end
		end
	end
	C = { x = 0, y = 77, z = 5 }
	STATE = "nordic_nuclear:reactor"
	function state() return tnx.components.get_block(C, STATE) end
	function change(k, v) local s = state() s[k] = v tnx.components.set_block(C, STATE, s) end
	function amount(id) return tnx.machines.info(C).buffers[id].amount end
	function count(id)
		local r = tnx.world.scan(-12, 77, -12, 12, 90, 12, { blocks = { "nordic_nuclear:" .. id }, positions = true, max = 4096 })
		return r.counts["nordic_nuclear:" .. id] or 0, r.positions
	end
	tnx.on("world_started", function() tnx.timers.every(1, "loop") end)
	tnx.on("timer", function(e)
		if e.name ~= "loop" or not loop then return end
		local at = boiler or C
		local n = tnx.machines.extract(at, "tnx:steam", 1000)
		taken = taken + n
		tnx.machines.insert(at, "tnx:water", n / 100)
	end)
	tnx.on("command", function(e)
		if e.name ~= "run" then return end
		local ok, r = pcall(load(e.args[1]))
		tnx.log("info", (ok and "=> " or "ERR ") .. tostring(r))
	end)
)";

struct Rig {
	BlockRegistry registry;
	ModManager mm;
	std::unique_ptr<JobPool> pool;
	std::unique_ptr<WorldServer> server;
	std::unique_ptr<ServerModAccess> access;
	ClientId cid{};
	double px = 0.5, py = 77, pz = 8.5;
	std::string mode = "creative", texts;
	std::map<std::string, std::string> worn;
	std::map<std::string, int> bag;
	std::string held;
	int held_count = 0;
	std::string opened; // the window the player has open, as it was last drawn
	double health = 20, hurt = 0;
	int clicks = 0;

	explicit Rig(const std::string &meltdown = "reactor") {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) {
			BlockType t;
			t.id = BASE_TERRAIN_BLOCK_NAMES[i];
			if (t.id == "base:water" || t.id == "base:lava") t.hardness = -1, t.shape = BlockShape::Fluid, t.fluid_level = FLUID_LEVELS;
			if (t.id == "base:water") t.fluid_type = "tnx:water", t.shield = .6f; // as waste.lua makes it
			registry.add(t);
			base.push_back(t.id);
		}
		ModValue mine = ModValue::map(), all = ModValue::map(), v;
		mine.set("meltdown", S(meltdown));
		all.set("nordic_nuclear", mine);
		mm.set_settings_values(ModValue::map(), all);
		std::string perr;
		CHECK_MSG(parse_json(slurp(CORE + "/game/mods/base/blocks.json"), v, perr), perr);
		if (const ModValue *bl = v.find("blocks"))
			for (const ModValue &b : bl->items()) {
				if (registry.find(b.get_string("id")) != AIR) continue;
				BlockType t;
				t.id = b.get_string("id");
				registry.add(t);
				base.push_back(t.id);
			}
		mm.set_base_blocks(base);
		mm.set_base_biomes(base_biome_roles_json());
		ModPackage pkg;
		pkg.mods = { addon("nordic_machines"), addon("nordic_logistics"), addon("nordic_power"), addon("nordic_ores"), addon("nordic_nuclear") };
		ModFiles d;
		d.folder = "drv";
		d.files.push_back({ "mod.json", R"({"id":"drv","api":"1.275","main":"main.lua","depends":["nordic_nuclear"],"permissions":["world.edit","entities.edit"]})" });
		d.files.push_back({ "main.lua", DRIVER });
		pkg.mods.push_back(d);
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		for (const ModLogEntry &l : mm.take_log()) CHECK_MSG(!(l.level >= 1 && l.mod == "nordic_nuclear"), l.text);
		if (failures) std::exit(1);
		for (const ModValue &b : mm.content().blocks) {
			BlockType t;
			t.id = b.get_string("id");
			if (b.get_string("shape") == "fluid") {
				t.shape = BlockShape::Fluid, t.hardness = -1;
				t.fluid_level = uint8_t(b.get_int("fluid_level", FLUID_LEVELS)), t.fluid_fall = b.get_bool("fluid_fall", false);
				t.fluid_family = b.get_string("fluid_family"), t.fluid_type = b.get_string("fluid_type");
			}
			t.radiation = float(b.get_number("radiation", 0)), t.shield = float(b.get_number("shield", -1));
			for (const ModData &d : mm.content().data) // what modify_block changed
				if (d.value.get_string("id") == t.id) t.radiation = float(d.value.get_number("radiation", t.radiation)), t.shield = float(d.value.get_number("shield", t.shield));
			registry.add(t);
		}
		ServerConfig cfg;
		cfg.terrain.seed = 5;
		cfg.terrain.height_chunks = 6;
		cfg.terrain.sea_level = 20;
		cfg.ids = base_terrain_ids(registry);
		flat_land(cfg.terrain, cfg.ids);
		cfg.terrain.flat_layers = { { cfg.ids[TB::Stone], 74 }, { cfg.ids[TB::Dirt], 1 }, { cfg.ids[TB::Grass], 1 } }; // the grass is y = 75, so the floor of the reactor stands on it
		std::vector<std::string> warnings;
		resolve_mod_worldgen(mm.content(), registry, nullptr, cfg.terrain, warnings);
		cfg.vertical_distance = 1;
		pool = std::make_unique<JobPool>(2);
		server = std::make_unique<WorldServer>(registry, cfg, *pool);
		access = std::make_unique<ServerModAccess>(*server);
		mm.start_world(5, access.get());
		server->set_listener(&mm);
		ModValue weather = ModValue::map(), model = ModValue::map(), biomes = ModValue::map(), plains = ModValue::map();
		plains.set("temperature", ModValue::number(18)), biomes.set("base:plains", plains), model.set("biomes", biomes);
		weather.set("type", S("base:clear")), weather.set("climate_model", model);
		mm.set_weather_state(weather);
		cid = server->add_client();
		server->set_viewer(cid, 0, 77, 0, 3);
		for (int i = 0; i < 4000; i++) {
			step(1);
			const ServerStats ss = server->stats();
			if (i > 20 && ss.loading == 0 && ss.columns_loading == 0 && pool->queued() == 0 && pool->running() == 0) break;
			std::this_thread::sleep_for(std::chrono::microseconds(200));
		}
	}
	void publish() {
		mm.set_players({ ModPlayer{ 1, px, py, pz } });
		ModValue s = ModValue::map(), players = ModValue::map(), p = ModValue::map(), eq = ModValue::map(), counts = ModValue::map(), rules = ModValue::map();
		for (const auto &kv : worn) {
			ModValue it = ModValue::map();
			it.set("item", S(N + kv.second)), it.set("count", I(1));
			eq.set(kv.first, it);
		}
		for (const auto &kv : bag) counts.set(N + kv.first, I(kv.second));
		p.set("equipment", eq), p.set("counts", counts), p.set("mode", S(mode)), p.set("health", ModValue::number(health)), p.set("max_health", I(20));
		p.set("size", I(36));
		if (!held.empty()) {
			ModValue h = ModValue::map();
			h.set("item", S(held)), h.set("count", I(held_count));
			p.set("held", h), p.set("selected", I(1));
		}
		players.set("1", p), s.set("players", players);
		mm.set_game_state(s);
		rules.set("mode", S(mode)), rules.set("difficulty", S("normal"));
		mm.set_world_rules(rules);
	}
	void step(int ticks) {
		for (int i = 0; i < ticks; i++) {
			publish();
			server->tick();
			mm.tick(TICK_DT);
			server->take_messages(cid);
			while (pool->queued() || pool->running()) std::this_thread::sleep_for(std::chrono::microseconds(50));
			for (const ModAction &a : mm.take_actions()) {
				if (has(to_json(a.args), "pool_0_72_0")) lamps.insert(to_json(a.args));
				if (a.key == "ui_open") opened = to_json(a.args);
				if (a.key == "player_damage") hurt += a.args.get_number("amount");
				if (has(a.key, "nordic_nuclear.")) texts += a.key + " ";
				if (to_json(a.args).find("nordic_nuclear:geiger") != std::string::npos) clicks++;
				if (getenv("DBG")) std::printf("  %s %s\n", a.key.c_str(), to_json(a.args).substr(0, 300).c_str());
			}
		}
		for (const ModLogEntry &l : mm.take_log())
			if (l.level >= 1 && l.mod == "nordic_nuclear" && said.insert(l.text).second) CHECK_MSG(false, l.text);
	}
	std::set<std::string> said, lamps;
	void seconds(double s) { step(int(s / TICK_DT + 0.5)); }
	std::string run(const std::string &code) {
		publish();
		ModValue a = ModValue::map(), list = ModValue::list();
		list.push(S(code));
		a.set("name", S("run"));
		a.set("args", list);
		mm.take_log();
		mm.dispatch("command", a);
		std::string out;
		for (const ModLogEntry &l : mm.take_log()) out += l.text + "\n";
		CHECK_MSG(!has(out, "ERR "), out);
		return out;
	}
	double number(const std::string &code) { return std::atof(run("return " + code).c_str() + 3); }
	double state(const std::string &field) { return number("state()." + field); }
	void put(int x, int y, int z, const std::string &id) {
		const BlockId b = id == "air" ? AIR : registry.find(id);
		CHECK_MSG(b != AIR || id == "air", "ukjent blokk " + id);
		ClientCommand c;
		c.x = x, c.y = y, c.z = z, c.block = b;
		server->submit_system(c);
	}
	std::string at(int x, int y, int z) { return registry.get(server->get_block(x, y, z)).id; }
	void use(int x, int y, int z) {
		publish();
		ModValue e = ModValue::map();
		for (const auto &f : { std::make_pair("x", x), { "y", y }, { "z", z }, { "player", 1 }, { "frame", 0 } }) e.set(f.first, I(f.second));
		e.set("block", S(at(x, y, z)));
		mm.dispatch("block_used", e);
	}
	void press(const std::string &button, const ModValue &values = ModValue::map()) {
		ModValue e = ModValue::map();
		e.set("player", I(1)), e.set("window", S("reactor")), e.set("button", S(button)), e.set("values", values), e.set("closed", ModValue::boolean(false));
		mm.dispatch("ui_action", e);
	}
	// The texts of the window that is open now; each of them is in both language files.
	std::string window(int x = 0, int y = 77, int z = 5) {
		static const std::string nb = slurp(ROOT + "/addons/nordic_nuclear/src/lang/nb.json"), en = slurp(ROOT + "/addons/nordic_nuclear/src/lang/en.json");
		mm.take_actions();
		use(x, y, z);
		std::string shown;
		const std::function<void(const ModValue &)> keys = [&](const ModValue &v) {
			for (const ModValue &x : v.items()) keys(x);
			for (const auto &kv : v.entries()) {
				const std::string &t = kv.second.as_string();
				if ((kv.first == "text" || kv.first == "title") && !t.empty()) {
					shown += t.substr(t.rfind('.') + 1) + " ";
					CHECK_MSG(has(nb, "\"" + t + "\":") && has(en, "\"" + t + "\":"), "mangler " + t);
				}
				keys(kv.second);
			}
		};
		for (const ModAction &a : mm.take_actions())
			if (a.args.find("widgets")) keys(a.args);
		return shown;
	}
	// The control at (0, 77, 5), the player south of it, a 5 x 3 x 5 inside to the north with the ready-made core.
	void build(int x = 5, int y = 3, int z = 5, const std::string &control = "reactor_control") {
		put(0, 77, 5, N + control);
		step(3);
		CHECK(has(window(), "unformed"));
		ModValue v = ModValue::map();
		v.set("x", I(x)), v.set("y", I(y)), v.set("z", I(z)), v.set("core", ModValue::boolean(true));
		press("build", v);
		step(30);
		CHECK_MSG(has(run("return tnx.multiblock.info(C).formed"), "true"), run("local c, t = tnx.multiblock.check('nordic_nuclear:reactor_control', C.x, C.y, C.z), '' for k, v in pairs(c or {}) do t = t .. k .. '=' .. tostring(v) .. ' ' if type(v) == 'table' then for a, b in pairs(v) do t = t .. '[' .. a .. ':' .. (type(b) == 'table' and table.concat({ tostring(b.x), tostring(b.y), tostring(b.z), tostring(b.found), tostring(b.block) }, ' ') or tostring(b)) .. ']' end end end return t"));
	}
	void fuel_and_water() {
		run("tnx.machines.insert(C, 'nordic_nuclear:fuel_rod', 100) tnx.machines.insert(C, 'tnx:water', 100)");
		step(12);
	}
	void power_pumps(bool on) {
		run(std::string("local n, at = count('coolant_pump') for _, p in ipairs(at) do for _, d in ipairs({ -1, 1 }) do "
				"if tnx.world.get_block(p.x + d, p.y, p.z) == '") + (on ? "base:air" : "drv:power") + "' then tnx.world.set_block(p.x + d, p.y, p.z, '" + (on ? "drv:power" : "base:air") + "') end end end");
		step(5);
	}
};

static void test_run() {
	std::printf("bygge, starte og stoppe\n");
	Rig r;
	r.build();
	std::printf("  %s", r.run("return count('fuel_column') .. ' brensel, ' .. count('control_rod') .. ' staver, ' .. count('coolant_pump') .. ' pumper'").c_str());
	const std::string cold = r.window();
	CHECK_MSG(has(cold, "cold") && !has(cold, "no_") && !has(cold, "few_rods"), cold);
	r.fuel_and_water();
	const double rods = r.number("amount('nordic_nuclear:fuel_rod')"), columns = r.number("(count('fuel_column'))");
	CHECK_MSG(rods == columns && columns > 25, std::to_string(rods) + " staver i " + std::to_string(columns));
	r.power_pumps(true);
	r.run("loop = true");
	r.seconds(30);
	CHECK_MSG(r.state("heat") == 0 && r.state("temperature") < 21, "stavene er nede fra start");
	ModValue v = ModValue::map();
	v.set("rods", I(0));
	r.use(0, 77, 5);
	r.press("set", v);
	r.seconds(1200);
	const double t = r.state("temperature"), heat = r.state("heat");
	r.run("taken = 0");
	r.seconds(100);
	const double steam = r.number("taken") / 100 * 5e5;
	std::printf("  full kraft: %.0f kW, %.0f grader, damp for %.0f kW\n", heat / 1000, t, steam / 1000);
	CHECK(heat > 1.4e6 && t > 230 && t < 380);
	CHECK_MSG(std::fabs(steam - heat) < heat * .1, "varmen blir damp");
	CHECK_MSG(r.number("amount('tnx:water') + amount('tnx:steam') / 100") > 20, "vannet går i ring");
	CHECK(has(r.window(), "running"));
	CHECK_MSG(r.at(-1, 78, 5) == N + "gauge", r.at(-1, 78, 5));
	r.put(-1, 78, 6, "drv:lamp");
	r.seconds(3);
	CHECK_MSG(r.number("tnx.signal.info(-1, 78, 6).input") == std::floor(r.state("temperature") / 100), "måleren sender temperaturen");
	// what a PLC sees and writes
	CHECK(r.number("tnx.io.read(C.x, C.y, C.z, 'temperature')") == r.state("temperature"));
	CHECK(has(r.run("local t = '' for _, f in ipairs(tnx.io.functions(C.x, C.y, C.z)) do if f.write then t = t .. f.name .. ' ' end end return t"), "rods scram vent"));
	r.run("change('rods', 50)");
	r.seconds(1200);
	CHECK_MSG(std::fabs(r.state("heat") - heat / 2) < heat * .05, std::to_string(r.state("heat")));
	// used up fuel becomes spent rods
	const double spent = r.number("amount('nordic_nuclear:spent_fuel_rod')");
	r.run("change('burned', 2e9 - 1)");
	r.seconds(3);
	CHECK(r.number("amount('nordic_nuclear:spent_fuel_rod')") == spent + 1 && r.number("amount('nordic_nuclear:fuel_rod')") == rods - spent - 1);
	// the button in the wall, by a signal: the rods stay down when the signal goes
	CHECK_MSG(r.at(1, 78, 5) == N + "scram_button", r.at(1, 78, 5));
	r.put(1, 78, 6, "drv:button");
	r.step(5);
	r.run("tnx.signal.set(1, 78, 6, 15)");
	r.seconds(1);
	r.run("tnx.signal.set(1, 78, 6, 0)");
	r.seconds(4);
	CHECK(has(r.run("return state().scram"), "true") && r.state("position") == 100);
	const double after = r.state("heat");
	std::printf("  ettervarme rett etter nødstopp: %.0f kW\n", after / 1000);
	CHECK(after > heat * .07 && after < heat * .12);
	CHECK(has(r.window(), "scrammed"));
	r.seconds(600);
	CHECK_MSG(r.state("heat") < after * .06, std::to_string(r.state("heat")));
	r.use(0, 77, 5);
	r.press("reset");
	CHECK(has(r.run("return state().scram"), "false") && r.state("rods") == 100);
	r.press("take_spent");
	CHECK(r.number("amount('nordic_nuclear:spent_fuel_rod')") == 0);
	CHECK_MSG(has(r.run("return tnx.multiblock.info(C).formed"), "true"), "står fortsatt");
	const auto t0 = std::chrono::steady_clock::now();
	r.run("change('rods', 0)");
	r.seconds(100);
	std::printf("  100 s i spillet tok %.0f ms\n", std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count());
}

static void hot(Rig &r) { // full power with the pumps running
	r.fuel_and_water();
	r.power_pumps(true);
	r.run("loop = true change('rods', 0)");
	r.seconds(300);
	CHECK_MSG(r.state("temperature") > 200 && r.state("temperature") < 400, std::to_string(r.state("temperature")));
}

static void test_melt() {
	std::printf("rødglødende og nedsmelting\n");
	Rig r;
	r.build();
	hot(r);
	CHECK(r.number("(count('reactor_wall'))") > 50);
	r.power_pumps(false);
	int glows = 0, leaks = 0, melts = 0;
	for (int s = 1; s < 1200 && !melts; s++) {
		r.seconds(1);
		if (!glows && r.number("(count('reactor_wall_hot2'))") > 50) glows = s;
		if (!leaks && r.number("(count('reactor_wall_hot3'))") > 50) {
			leaks = s;
			CHECK(r.number("tnx.climate.radiation(0, 78, 12)") >= 400);
		}
		if (r.number("(count('corium'))") > 0) melts = s;
	}
	std::printf("  uten pumper: rødglødende etter %d s, lekker etter %d s, smelter etter %d s\n", glows, leaks, melts);
	CHECK(glows > 5 && leaks > glows && melts > leaks + 30);
	r.seconds(3);
	std::printf("  %s", r.run("return count('corium') .. ' smeltede blokker, stråling ' .. math.floor(tnx.climate.radiation(20, 78, 0)) .. ' på 20 blokker'").c_str());
	CHECK(r.number("(count('reactor_control'))") == 0 && r.number("(count('reactor_wall'))") > 30 && r.number("(count('reactor_wall_hot3'))") == 0);
	CHECK(r.number("tnx.climate.radiation(20, 78, 0)") >= 500); // in the open: over the land
	CHECK(has(r.texts, "leak") && has(r.texts, "melted"));

	std::printf("nødstopp i tide redder den, også uten vann\n");
	Rig s;
	s.build();
	hot(s);
	s.power_pumps(false);
	s.run("loop = false tnx.machines.extract(C, 'tnx:water', 100)");
	while (s.state("temperature") < 520) s.seconds(1);
	s.use(0, 77, 5);
	s.press("scram");
	double most = 0;
	for (int i = 0; i < 60; i++) s.seconds(20), most = std::max(most, s.state("temperature"));
	std::printf("  høyest %.0f grader\n", most);
	CHECK(most > 600 && most < 1100);
	CHECK(s.number("(count('reactor_control'))") == 1);
	s.seconds(3000);
	CHECK_MSG(s.state("temperature") < 300 && s.number("(count('reactor_wall_hot1'))") == 0, std::to_string(s.state("temperature")));
	CHECK(s.number("(count('reactor_wall'))") > 50);
}

static void test_pipes() {
	std::printf("rør og avblåsing\n");
	Rig r;
	r.build();
	r.put(0, 81, 2, "drv:steam_tank"); // on top of the steam port
	r.put(1, 77, 6, "drv:water");      // at the water port
	r.put(-1, 77, 6, "drv:rods");      // at the fuel port
	r.power_pumps(true);
	r.seconds(60);
	CHECK_MSG(r.number("amount('tnx:water')") > 20 && r.number("amount('nordic_nuclear:fuel_rod')") == 30, r.run("return amount('tnx:water') .. ' ' .. amount('nordic_nuclear:fuel_rod')"));
	r.run("change('rods', 0)");
	r.seconds(200);
	const double steam = r.number("tnx.transport.contents(0, 81, 2).items['tnx:steam'] or 0");
	CHECK_MSG(steam > 100, std::to_string(steam));
	std::printf("  %.0f m3 damp i røret, %.0f grader\n", steam, r.state("temperature"));
	// nobody takes the steam: the tank fills and the core gets hot, the relief valve saves it
	r.put(0, 81, 2, "air");
	while (r.state("temperature") < 480) r.seconds(1);
	CHECK_MSG(r.at(1, 80, 2) == N + "relief_valve", r.at(1, 80, 2));
	r.use(0, 77, 5);
	r.press("vent_open");
	r.seconds(200);
	CHECK_MSG(r.state("temperature") < 320, std::to_string(r.state("temperature")));
	r.use(0, 77, 5);
	r.press("vent_close");
	r.seconds(60);
	CHECK_MSG(r.state("temperature") > 320, std::to_string(r.state("temperature")));
	r.put(1, 81, 2, "drv:button"); // and by a signal
	r.step(5);
	r.run("tnx.signal.set(1, 81, 2, 5)");
	r.seconds(200);
	CHECK_MSG(r.state("temperature") < 320, std::to_string(r.state("temperature")));
}

// Right-clicks a block with something in the hand; answers what the addon did with the inventory.
static std::string by_hand(Rig &r, const std::string &item, int count, int x, int y, int z) {
	r.held = item, r.held_count = count;
	r.mm.take_actions();
	r.use(x, y, z);
	std::string did;
	for (const ModAction &a : r.mm.take_actions()) did += a.key + to_json(a.args) + " ";
	r.held.clear();
	return did;
}

static void test_hand() {
	std::printf("fylle for hånd\n");
	Rig r;
	ModValue cat = ModValue::map(), items = ModValue::list(), bucket = ModValue::map(), f = ModValue::map();
	f.set("id", S("tnx:water")), f.set("amount", ModValue::number(1));
	bucket.set("id", S("base:water_bucket")), bucket.set("tags", ModValue::list()), bucket.set("fluid", f), bucket.set("leftover", S("base:bucket"));
	items.push(bucket);
	cat.set("items", items), cat.set("blocks", ModValue::list()), cat.set("mobs", ModValue::list());
	r.mm.set_catalog(cat);
	r.build();
	r.seconds(2);
	std::string did = by_hand(r, N + "fuel_rod", 16, -1, 77, 5);
	CHECK_MSG(r.number("amount('nordic_nuclear:fuel_rod')") == 16 && has(did, "take") && has(did, "16"), did);
	did = by_hand(r, N + "fuel_rod", 16, -1, 77, 5); // room for 30
	CHECK_MSG(r.number("amount('nordic_nuclear:fuel_rod')") == 30 && has(did, "14"), did);
	did = by_hand(r, N + "fuel_rod", 16, -1, 77, 5);
	CHECK_MSG(has(did, "reactor.full") && !has(did, "take"), did);
	CHECK(has(by_hand(r, "base:coal", 1, -1, 77, 5), "need_fuel"));
	did = by_hand(r, "base:water_bucket", 1, 1, 77, 5);
	CHECK_MSG(r.number("amount('tnx:water')") == 1 && has(did, "base:bucket"), did);
	CHECK(has(by_hand(r, "base:coal", 1, 1, 77, 5), "need_water"));
}

// No creative power anywhere: the core starts on the water that moves by itself, a steam engine turns two dynamos, and they run the pumps.
static void test_own_power() {
	std::printf("pumpene på egen strøm\n");
	Rig r;
	r.build();
	r.fuel_and_water();
	r.run(R"(
		local function line(id, ...)
			local p = { ... }
			for i = 1, #p - 1 do
				local a, b = p[i], p[i + 1]
				local n = math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2]), math.abs(b[3] - a[3]))
				for k = 0, n do tnx.world.set_block(a[1] + (b[1] - a[1]) // n * k, a[2] + (b[2] - a[2]) // n * k, a[3] + (b[3] - a[3]) // n * k, id) end
			end
		end
		tnx.world.set_block(8, 83, 3, "nordic_power:steam_engine")
		for _, c in ipairs(tnx.multiblock.plan("nordic_power:steam_engine", 8, 83, 3, { orientation = 0 }).cells) do tnx.world.set_block(c.x, c.y, c.z, c.block) end
		line("nordic_logistics:gas_pipe", { 0, 81, 2 }, { 0, 83, 2 }, { 6, 83, 2 })
		line("nordic_logistics:fluid_pipe", { 9, 83, 1 }, { 14, 83, 1 }, { 14, 83, 12 }, { 1, 83, 12 }, { 1, 77, 12 }, { 1, 77, 6 })
		line("nordic_power:test_shaft", { 10, 83, 3 }, { 10, 83, 4 })
		line("nordic_power:dynamo", { 11, 83, 3 }, { 11, 83, 4 })
		line("nordic_power:test_cable", { 12, 83, 4 }, { 12, 83, 3 }, { 12, 77, 3 }, { 12, 77, -4 }, { -4, 77, -4 }, { -4, 77, 0 })
		line("nordic_power:test_cable", { 12, 77, 0 }, { 4, 77, 0 })
	)");
	r.seconds(3);
	CHECK_MSG(has(r.run("return tnx.multiblock.info(8, 83, 3).formed"), "true"), "dampmaskinen");
	r.run("change('rods', 90)"); // 10 %: 168 kW, less than the 200 kW that needs no pump
	r.seconds(900);
	const std::string flows = "(function() local t, n, at = 0, count('coolant_pump') for _, p in ipairs(at) do t = t + math.abs((tnx.grid.info(p) or {}).flow or 0) end return t end)()";
	std::printf("  på 10 %%: %.0f grader, pumpene får %.0f W\n", r.state("temperature"), r.number(flows));
	CHECK(r.number(flows) > 3600 && r.state("temperature") < 400);
	const double water = r.number("amount('tnx:water')");
	r.run("change('vent', true)"); // the engine takes only 60 kW of steam, the valve the rest
	r.run("change('rods', 80)");
	r.seconds(600);
	std::printf("  på 20 %%: %.0f grader, pumpene får %.0f W, vann %.2f mot %.2f\n", r.state("temperature"), r.number(flows), r.number("amount('tnx:water')"), water);
	CHECK(r.number(flows) > 3600 && r.state("temperature") < 300);
}

// A pool the player digs: a rack cools rods only under two blocks of water, water holds the radiation back, pipes fill and empty it, the cask
// keeps it all in, and a chest does not.
static void test_waste() {
	std::printf("kjølebasseng, beholder og kister\n");
	Rig r;
	const auto level = [&](double y) { return r.number("tnx.climate.radiation(0.5, " + std::to_string(y) + ", 0.5)"); };
	const auto rack = [&](const std::string &what) { return r.number("tnx.machines.info(0, 72, 0).buffers['nordic_nuclear:" + what + "'].amount"); };
	r.pz = 0.5;
	r.run("for x = -1, 1 do for z = -1, 1 do for y = 72, 75 do tnx.world.set_block(x, y, z, 'base:air') end end end tnx.world.set_block(0, 72, 0, 'nordic_nuclear:fuel_rack')");
	r.step(5);
	r.run("tnx.machines.insert(0, 72, 0, 'nordic_nuclear:spent_fuel_rod', 16)");
	r.seconds(330);
	CHECK_MSG(rack("cooled_fuel_rod") == 0 && has(r.run("return tnx.machines.info(0, 72, 0).state"), "dry"), "tørt: ingenting kjøles");
	const double dry = level(76.5);
	r.run("for x = -1, 1 do for z = -1, 1 do for y = 72, 75 do if tnx.world.get_block(x, y, z) == 'base:air' then tnx.world.set_block(x, y, z, 'base:water') end end end end");
	r.seconds(5);
	const double wet = level(76.5);
	std::printf("  16 brukte staver, målt på kanten: tørt %.0f, under vann %.0f per time\n", dry, wet);
	CHECK(dry > 300 && wet < dry * .15 && wet > 0);
	CHECK_MSG(r.lamps.size() == 1, "ett lys over stativet, fant " + std::to_string(r.lamps.size()));
	r.seconds(610);
	CHECK_MSG(rack("cooled_fuel_rod") == 2 && rack("spent_fuel_rod") == 13, std::to_string(rack("cooled_fuel_rod")) + " " + std::to_string(rack("spent_fuel_rod")));
	r.run("tnx.world.set_block(0, 73, 0, 'nordic_ores:lead_block')");
	r.seconds(400);
	CHECK_MSG(rack("cooled_fuel_rod") == 2, "en blokk over stativet: ikke noe vann der");
	r.run("tnx.world.set_block(0, 73, 0, 'base:water')");
	r.seconds(300 * 14 + 20);
	CHECK_MSG(rack("cooled_fuel_rod") == 16 && rack("spent_fuel_rod") == 0, "alle er kjølt");
	const double cooled = level(76.5);
	CHECK_MSG(cooled < wet / 5, std::to_string(cooled));

	// the cask takes only cooled rods and lets nothing out
	r.run("tnx.machines.drain(0, 72, 0) tnx.world.set_block(3, 76, 0, 'nordic_nuclear:waste_cask')");
	r.seconds(3);
	CHECK(r.number("tnx.machines.insert(3, 76, 0, 'nordic_nuclear:cooled_fuel_rod', 100)") == 64);
	CHECK_MSG(!has(r.run("return pcall(tnx.machines.insert, 3, 76, 0, 'nordic_nuclear:spent_fuel_rod', 1)") + r.run("return select(2, pcall(tnx.machines.insert, 3, 76, 0, 'nordic_nuclear:spent_fuel_rod', 1)) == 1"), "=> true\n=> true"), "varme staver i beholderen");
	r.seconds(3);
	CHECK_MSG(level(77) == 0, std::to_string(level(77)));
	// a chest with rods in it radiates until they are taken out
	const auto chest = [&](int rods) {
		ModValue e = ModValue::map(), items = ModValue::map();
		if (rods) items.set(N + "spent_fuel_rod", I(rods));
		for (const auto &f : { std::make_pair("x", 2), { "y", 76 }, { "z", 0 }, { "frame", 0 } }) e.set(f.first, I(f.second));
		e.set("kind", S("chest")), e.set("items", items);
		r.mm.dispatch("container_changed", e);
		r.seconds(3);
	};
	r.put(2, 76, 0, "base:chest");
	r.step(3);
	chest(8);
	const double box = level(77);
	CHECK_MSG(box > 200, std::to_string(box));
	chest(0);
	CHECK(level(77) == 0);

	// by pipe: spent rods out of the reactor's fuel port and into a rack, cooled ones out again
	r.pz = 8.5;
	r.put(3, 76, 0, "air"), r.put(2, 76, 0, "air");
	r.build();
	r.run("tnx.machines.insert(C, 'nordic_nuclear:spent_fuel_rod', 5) tnx.world.set_block(-1, 77, 6, 'drv:box')");
	r.seconds(20);
	CHECK_MSG(r.number("tnx.transport.contents(-1, 77, 6).items['nordic_nuclear:spent_fuel_rod'] or 0") == 5, "brukte staver ut av luka med rør");
	r.run("tnx.world.set_block(20, 76, 0, 'nordic_nuclear:fuel_rack') tnx.world.set_block(20, 77, 0, 'base:water') tnx.world.set_block(20, 78, 0, 'base:water') tnx.world.set_block(21, 76, 0, 'drv:spent')");
	r.seconds(10);
	CHECK(r.number("tnx.machines.info(20, 76, 0).buffers['nordic_nuclear:spent_fuel_rod'].amount") >= 15);
	r.run("tnx.world.set_block(19, 76, 0, 'drv:box')");
	r.seconds(320);
	CHECK_MSG(r.number("tnx.transport.contents(19, 76, 0).items['nordic_nuclear:cooled_fuel_rod'] or 0") == 1, "avkjølte ut");

	Rig big; // the build plan of the largest one has a steam port for each MW
	big.build(7, 6, 7);
	CHECK_MSG(big.number("(count('steam_port'))") == 8, big.run("return count('steam_port')"));
}

static void test_options() {
	std::printf("ingen nær: smelter ikke. Verdensvalg: ingen, og eksplosjon\n");
	Rig r;
	r.build(3, 2, 3);
	r.run("tnx.machines.insert(C, 'nordic_nuclear:fuel_rod', 100) change('rods', 0)");
	r.px = 120;
	r.seconds(400);
	CHECK_MSG(std::fabs(r.state("temperature") - 700) < 1, std::to_string(r.state("temperature")));
	r.px = 0.5;
	r.seconds(30);
	CHECK(r.number("(count('corium'))") == 0);
	r.seconds(200);
	CHECK(r.number("(count('corium'))") > 0);
	Rig none("none");
	none.build(3, 2, 3);
	none.run("tnx.machines.insert(C, 'nordic_nuclear:fuel_rod', 100) change('rods', 0)");
	none.seconds(400);
	CHECK(none.number("(count('corium'))") == 0 && none.number("(count('reactor_control'))") == 1);
	CHECK(none.number("amount('nordic_nuclear:fuel_rod')") == 0 && has(none.run("return state().scram"), "true"));
	Rig boom("explosion");
	boom.build(3, 2, 3);
	boom.run("tnx.machines.insert(C, 'nordic_nuclear:fuel_rod', 100) change('rods', 0)");
	boom.seconds(400);
	std::printf("  etter eksplosjonen: %s", boom.run("return count('corium') .. ' smeltede, ' .. count('reactor_wall') .. ' vegger'").c_str());
	CHECK(boom.number("(count('reactor_wall'))") < 40);
}

static double dose(Rig &r) { return 100 - r.number("tnx.needs.get('player:1', 'nordic_nuclear:resistance') or 100"); }
static void test_hall() {
	std::printf("tett hall holder gassen inne\n");
	Rig r;
	r.build(3, 2, 3);
	r.run("for x = -6, 6 do for y = 76, 84 do for z = -4, 10 do if (x == -6 or x == 6 or y == 84 or z == -4 or z == 10) then tnx.world.set_block(x, y, z, 'base:stone') end end end end");
	r.seconds(20);
	CHECK_MSG(has(r.run("local a = tnx.rooms.at(0, 78, 8) return a and a.sealed"), "true"), r.run("return tnx.rooms.at(0, 78, 8)"));
	r.run("tnx.machines.insert(C, 'nordic_nuclear:fuel_rod', 100) change('rods', 0)");
	while (r.number("(count('corium'))") == 0) r.seconds(1);
	r.seconds(5);
	const double gas = r.number("(tnx.atmosphere.at(0, 78, 8).partial or {})['nordic_nuclear:fallout'] or 0"), outside = r.number("tnx.climate.radiation(20, 78, 0)");
	std::printf("  %.1f kPa gass i hallen, stråling ute %.0f\n", gas, outside);
	CHECK(gas > 1 && outside < 60);
	r.mode = "survival";
	r.seconds(30);
	CHECK_MSG(dose(r) > 5, std::to_string(dose(r)));
}

static double rise(Rig &r, int seconds = 60) {
	r.run("tnx.needs.set('player:1', 'nordic_nuclear:resistance', 50)");
	r.seconds(seconds);
	const double d = (dose(r) - 50) * 3600 / seconds;
	r.run("tnx.needs.set('player:1', 'nordic_nuclear:resistance', 100)");
	return d;
}

static void test_dose() {
	std::printf("dose, vegger, drakt, blykasse og tabletter\n");
	Rig r;
	r.mode = "survival";
	r.px = 40.5;
	r.seconds(5);
	CHECK_MSG(dose(r) == 0 && r.clicks == 0, std::to_string(dose(r)) + " " + std::to_string(r.clicks));
	const double rest = rise(r);
	r.bag["spent_fuel_rod"] = 4;
	const double rods = rise(r);
	r.bag["lead_case"] = 1;
	const double cased = rise(r);
	r.bag["spent_fuel_rod"] = 2, r.bag["cooled_fuel_rod"] = 4; // the case takes the hot ones first
	const double mixed = rise(r);
	CHECK_MSG(mixed > 10 && mixed < 30, std::to_string(mixed));
	r.bag.erase("cooled_fuel_rod"), r.bag["spent_fuel_rod"] = 4;
	r.bag.erase("lead_case");
	r.worn = { { "head", "suit_helmet" }, { "chest", "suit_jacket" }, { "legs", "suit_trousers" }, { "feet", "suit_boots" } };
	const double suited = rise(r);
	std::printf("  per time: hvile %.0f, fire brukte staver %.0f, i blykasse %.0f, med drakt %.0f\n", rest, rods, cased, suited);
	CHECK(rest < -55 && rods > 1500 && cased < -55 && suited > 80 && suited < 120);
	r.worn.clear();
	r.run("tnx.needs.set('player:1', 'nordic_nuclear:resistance', 60)");
	r.seconds(3);
	CHECK_MSG(r.number("tnx.effects.modifier({ player = 1 }, 'speed')") < .9 && has(r.texts, "sick"), r.run("return tnx.effects.modifier({ player = 1 }, 'speed')") + r.texts);
	r.run("tnx.needs.set('player:1', 'nordic_nuclear:resistance', 10)");
	r.seconds(30);
	CHECK_MSG(r.hurt >= 5 && r.hurt <= 7, std::to_string(r.hurt));
	r.bag.clear();
	r.bag["iodine_tablets"] = 2;
	r.publish();
	ModValue e = ModValue::map();
	e.set("player", I(1)), e.set("item", S(N + "iodine_tablets"));
	const double before = dose(r);
	r.mm.dispatch("item_used", e);
	r.mm.dispatch("item_used", e);
	CHECK_MSG(std::fabs(before - dose(r) - 25) < 1, "én tablett om gangen");
	// the reactor through its wall, and what more walls do
	r.mode = "creative", r.px = 0.5;
	r.bag["geiger_counter"] = 1;
	r.build();
	hot(r);
	const double wall = r.number("tnx.climate.radiation(0.5, 78, 7.5)");
	r.run("for x = -4, 4 do for y = 77, 82 do tnx.world.set_block(x, y, 6, 'nordic_ores:lead_block') end end");
	r.step(5);
	const double lead = r.number("tnx.climate.radiation(0.5, 78, 7.5)");
	std::printf("  ved veggen på full kraft: %.0f per time, bak bly: %.0f\n", wall, lead);
	CHECK(wall > 60 && wall < 600 && lead < wall / 5);
	r.clicks = 0;
	r.seconds(20);
	CHECK_MSG(r.clicks > 2, std::to_string(r.clicks));
}

static void test_enrich() {
	std::printf("sentrifuge\n");
	Rig r;
	r.pz = 4.5;
	r.run("tnx.world.set_block(0, 77, 0, 'nordic_nuclear:centrifuge')");
	r.step(5);
	const auto has_n = [&](const std::string &item) { return r.number("tnx.machines.info(0, 77, 0).buffers['" + item + "'].amount"); };
	r.run("tnx.machines.insert(0, 77, 0, 'nordic_ores:uranium_ingot', 10)");
	r.seconds(70);
	CHECK_MSG(has_n(N + "enriched_uranium") == 0 && has(r.window(0, 77, 0), "no_power"), r.run("local i = tnx.machines.info(0, 77, 0) return i.state .. ' ' .. tostring(i.reason) .. ' ' .. tostring(tnx.grid.info(0, 77, 0).supply)") + r.window(0, 77, 0));
	r.put(1, 77, 0, "drv:power");
	r.seconds(5);
	CHECK_MSG(has(r.opened, "centrifuge.working"), r.opened);
	r.seconds(125);
	CHECK_MSG(has_n(N + "enriched_uranium") == 2, std::to_string(has_n(N + "enriched_uranium")));
	CHECK_MSG(has(r.opened, "centrifuge.empty"), r.opened);
}

// The water reactor with a steam generator 20 blocks away, joined with real pipes. `loop` is the turbine.
static void water_plant(Rig &r) {
	r.build(5, 3, 5, "water_reactor_control");
	const std::string cold = r.window();
	CHECK_MSG(has(cold, "cold") && !has(cold, "no_") && !has(cold, "few_rods"), cold);
	r.px = 20.5;
	r.put(20, 77, 5, N + "steam_generator");
	r.step(3);
	CHECK(has(r.window(20, 77, 5), "unformed"));
	ModValue v = ModValue::map();
	v.set("core", ModValue::boolean(true));
	r.press("build", v);
	r.step(30);
	const std::string made = r.window(20, 77, 5);
	CHECK_MSG(has(made, "no_water") && !has(made, "no_water_port") && !has(made, "no_steam_port") && !has(made, "no_hot") && !has(made, "no_return") && !has(made, "no_tubes") && !has(made, "unformed"), made);
	r.px = 0.5;
	CHECK_MSG(r.at(-1, 80, 1) == N + "hot_port" && r.at(1, 80, 3) == N + "return_port", r.at(-1, 80, 1) + " " + r.at(1, 80, 3));
	r.run("local p = 'nordic_logistics:fluid_pipe' "
		  "pipe(p, { { -1, 81, 1 }, { -1, 84, 1 }, { -1, 84, 6 }, { 17, 84, 6 }, { 17, 77, 6 }, { 19, 77, 6 } }) "
		  "pipe(p, { { 19, 79, 6 }, { 19, 86, 6 }, { 1, 86, 6 }, { 1, 86, 3 }, { 1, 81, 3 } }) "
		  "boiler = { x = 20, y = 77, z = 5 } tnx.machines.insert(boiler, 'tnx:water', 2) "
		  "tnx.machines.insert(C, 'nordic_nuclear:enriched_fuel_rod', 100) tnx.machines.insert(C, 'tnx:water', 100)");
	r.step(12);
	r.run("tnx.machines.insert(C, 'nordic_nuclear:enriched_fuel_rod', 100) tnx.machines.insert(C, 'tnx:water', 100)");
	r.power_pumps(true);
	r.run("loop = true change('rods', 0)");
	r.seconds(600);
}
static double worst(Rig &r, int seconds) { // the highest temperature on the way
	double most = 0;
	for (int i = 0; i < seconds; i += 5) r.seconds(5), most = std::max(most, r.state("temperature"));
	return most;
}

static void test_water() {
	std::printf("vannreaktor med dampgenerator\n");
	Rig r;
	water_plant(r);
	const double rods = r.number("amount('nordic_nuclear:enriched_fuel_rod')");
	r.run("taken = 0");
	r.seconds(100);
	const double heat = r.state("heat"), steam = r.number("taken") / 100 * 5e5;
	std::printf("  %.0f staver, full kraft: %.0f kW, %.0f grader, damp for %.0f kW\n", rods, heat / 1000, r.state("temperature"), steam / 1000);
	CHECK(rods == 30 && heat > 2.8e6 && r.state("temperature") > 230 && r.state("temperature") < 340);
	CHECK_MSG(std::fabs(steam - heat) < heat * .1, "varmen blir damp");
	CHECK_MSG(r.number("amount('tnx:water') + amount('nordic_nuclear:hot_water')") > 20, "trykkvannet går i ring");
	r.px = 20.5;
	CHECK(has(r.window(20, 77, 5), "working"));
	r.px = 0.5;
	const std::string runs = r.window();
	CHECK_MSG(has(runs, "running") && has(runs, "hot "), runs);
	r.run("loop = false"); // the turbine stops and nobody does anything
	const double stopped = worst(r, 1200);
	std::printf("  turbinen stopper: høyest %.0f grader, varme etterpå %.0f kW\n", stopped, r.state("heat") / 1000);
	CHECK(stopped > 320 && stopped < 600 && r.state("heat") < heat * .05);
	r.run("loop = true");
	r.seconds(400);
	CHECK_MSG(r.state("heat") > heat * .9, "kommer i gang igjen av seg selv");
	r.power_pumps(false);
	const double dead = worst(r, 1200);
	std::printf("  uten pumper: høyest %.0f grader, varme etterpå %.0f kW\n", dead, r.state("heat") / 1000);
	CHECK(dead < 600 && r.state("heat") < heat * .2);
	r.run("change('burned', 6e9 - 1)");
	r.seconds(3);
	CHECK(r.number("amount('nordic_nuclear:spent_fuel_rod')") == 1);

	std::printf("  tomt for vann midt i full kraft, den største kjernen\n");
	Rig s;
	s.build(7, 6, 7, "water_reactor_control");
	for (int i = 0; i < 2; i++) s.run("tnx.machines.insert(C, 'nordic_nuclear:enriched_fuel_rod', 400) tnx.machines.insert(C, 'tnx:water', 200)"), s.step(12);
	s.power_pumps(true);
	s.run("change('rods', 0) tnx.on('timer', function(e) if e.name == 'loop' and not dry then local n = tnx.machines.extract(C, 'nordic_nuclear:hot_water', 10) tnx.machines.insert(C, 'nordic_nuclear:cooled_water', n) end end)");
	s.seconds(600);
	std::printf("  %.0f kW, %.0f grader\n", s.state("heat") / 1000, s.state("temperature"));
	CHECK(s.state("heat") > 1e7);
	s.run("dry = true tnx.machines.extract(C, 'tnx:water', 200) tnx.machines.extract(C, 'nordic_nuclear:hot_water', 200)");
	const double empty = worst(s, 1500);
	std::printf("  høyest %.0f grader\n", empty);
	CHECK_MSG(empty < 1200 && s.number("(count('corium'))") == 0, "smelter ikke av seg selv");
}

int main(int argc, char **argv) {
	CORE = argv[1], ROOT = argv[2];
	void (*tests[])() = { test_run, test_melt, test_options, test_hall, test_dose, test_pipes, test_hand, test_own_power, test_waste, test_enrich, test_water };
	const int part = argc > 3 ? std::atoi(argv[3]) : 0;
	for (int i = 0; i < 11; i++)
		if (!part || part == i + 1) tests[i]();
	std::printf(failures ? "%d feil\n" : "alt i orden\n", failures);
	return failures ? 1 : 0;
}
