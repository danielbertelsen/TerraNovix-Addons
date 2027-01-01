// Chimneys and filters on the real WorldServer, no Godot: a coal boiler from Nordic Power fouls the air, a chimney with a filter helps, the filter
// makes soot and lets everything through when it is full. A diesel engine, a smelter and the world rule that turns pollution off too.
// What dirty air does to players and animals is tested in the game repo (native/bench/pollution_life_test.cpp).
//   bash tests/kjor_tester.sh <terranovix-checkout>
#include "gen_test_util.h"
#include "core/mod/api/api.h"
#include "core/mod/manager/server_access.h"

static std::string ROOT, CORE;

static std::string slurp(const std::string &path) {
	std::ifstream f(path, std::ios::binary);
	return std::string(std::istreambuf_iterator<char>(f), {});
}
static const double TICK_DT = 0.1;
static bool has(const std::string &a, const std::string &b) { return a.find(b) != std::string::npos; }
static bool starts(const std::string &a, const std::string &b) { return a.rfind(b, 0) == 0; }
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

static const char *DRIVER = R"(
	B = { x = 0, y = 78, z = 1 }
	SOOT, SOUR = "tnx:smoke", "tnx:sour_gas"
	function all(id) local k = tnx.pollution.stats().kinds[id] return k.air + k.ground end
	function boiler()
		for x = -1, 1 do for y = 77, 80 do for z = -1, 1 do
			if x ~= 0 or z ~= 0 or y == 77 or y == 80 then tnx.world.set_block(x, y, z, "nordic_power:boiler_wall") end
		end end end
		tnx.world.set_block(0, 78, 1, "nordic_power:boiler")
	end
	loop = false
	tnx.on("world_started", function() tnx.timers.every(1, "loop") end)
	tnx.on("timer", function(e)
		if e.name ~= "loop" or not loop then return end
		tnx.machines.extract(B, "tnx:steam", 1000)
		tnx.machines.insert(B, "tnx:water", 100)
		tnx.machines.insert(B, "base:coal", 64)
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
	const double strength;

	explicit Rig(double strength = 1) : strength(strength) {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) {
			BlockType t;
			t.id = BASE_TERRAIN_BLOCK_NAMES[i];
			if (t.id == "base:water" || t.id == "base:lava") t.hardness = -1, t.shape = BlockShape::Fluid, t.fluid_level = FLUID_LEVELS;
			registry.add(t);
			base.push_back(t.id);
		}
		ModValue v;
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
		pkg.mods = { addon("nordic_machines"), addon("nordic_logistics"), addon("nordic_power"), addon("nordic_ores"), addon("nordic_oil"), addon("nordic_smithing") };
		ModFiles d;
		d.folder = "drv";
		d.files.push_back({ "mod.json", R"({"id":"drv","api":"1.276","main":"main.lua","depends":["nordic_machines"],"permissions":["world.edit","entities.edit","players.affect"]})" });
		d.files.push_back({ "main.lua", DRIVER });
		pkg.mods.push_back(d);
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		for (const ModLogEntry &l : mm.take_log()) CHECK_MSG(!(l.level >= 1 && starts(l.mod, "nordic_")), l.text);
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
		mm.set_players({ ModPlayer{ 1, 0.5, 77, 8.5 } });
		ModValue s = ModValue::map(), players = ModValue::map(), p = ModValue::map(), rules = ModValue::map();
		p.set("mode", S("creative")), p.set("health", I(20));
		players.set("1", p), s.set("players", players);
		mm.set_game_state(s);
		rules.set("mode", S("creative")), rules.set("pollution", ModValue::number(strength));
		mm.set_world_rules(rules);
	}
	void step(int ticks) {
		for (int i = 0; i < ticks; i++) {
			publish();
			server->tick();
			mm.tick(TICK_DT);
			server->take_messages(cid);
			while (pool->queued() || pool->running()) std::this_thread::sleep_for(std::chrono::microseconds(50));
			mm.take_actions();
		}
		for (const ModLogEntry &l : mm.take_log())
			if (l.level >= 1 && starts(l.mod, "nordic_") && said.insert(l.text).second) CHECK_MSG(false, l.text);
	}
	std::set<std::string> said;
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
	void put(int x, int y, int z, const std::string &id) {
		const BlockId b = id == "air" ? AIR : registry.find(id);
		CHECK_MSG(b != AIR || id == "air", "ukjent blokk " + id);
		ClientCommand c;
		c.x = x, c.y = y, c.z = z, c.block = b;
		server->submit_system(c);
	}
	std::string at(int x, int y, int z) { return registry.get(server->get_block(x, y, z)).id; }
	double soot() { return number("all(SOOT)"); }
};

static double burn(Rig &r, double secs) { // soot that has come out, from clean air
	r.run("tnx.pollution.clear() loop = true");
	r.seconds(secs);
	return r.soot();
}

static void test_boiler() {
	std::printf("kjel, skorstein og filter\n");
	Rig r;
	r.run("boiler()");
	r.step(30);
	CHECK_MSG(has(r.run("return tnx.multiblock.info(B).formed"), "true"), "kjelen er bygget");
	CHECK(r.soot() == 0);
	r.run("loop = true");
	r.seconds(120); // warm
	const double kw = r.number("tnx.machines.info(B).speed") * 25, open = burn(r, 60);
	std::printf("  %.0f kW kull i ett minutt: %.1f sot\n", kw, open);
	CHECK(kw > 45 && open > kw * .07 && open < kw * .11);
	CHECK(r.number("all(SOUR)") > open * .15 && r.number("all(SOUR)") < open * .25);
	r.run("for y = 81, 90 do tnx.world.set_block(0, y, 0, y == 85 and 'nordic_machines:chimney_filter' or 'nordic_machines:chimney') end");
	r.seconds(11); // the next `pollution_sources` finds it
	const double cleaned = burn(r, 60);
	CHECK_MSG(cleaned > open * .12 && cleaned < open * .28, std::to_string(cleaned));
	r.seconds(1800);
	const double piles = r.number("tnx.machines.info(0, 85, 0).buffers['nordic_machines:soot_pile'].amount");
	std::printf("  %.0f sot i filteret etter en halvtime\n", piles);
	CHECK(piles >= 1);
	r.run("tnx.machines.insert(0, 85, 0, 'nordic_machines:soot_pile', 64)");
	r.seconds(11);
	const double full = burn(r, 60);
	CHECK_MSG(full > open * .8, "fullt filter: " + std::to_string(full));
	r.run("loop = false tnx.machines.extract(B, 'base:coal', 100)");
	r.seconds(30);
	const double stopped = r.soot();
	r.seconds(600);
	CHECK_MSG(r.soot() < stopped, "det forsvinner");
	Rig off(0);
	off.run("boiler()");
	off.step(30);
	CHECK(burn(off, 60) == 0);
}

static void test_others() {
	std::printf("motor og smelteverk\n");
	Rig r;
	r.run("E = { x = 0, y = 78, z = 0 } tnx.world.set_block(0, 78, 0, 'nordic_oil:diesel_engine_controller')");
	r.step(5);
	r.run("for _, c in ipairs(tnx.multiblock.plan('nordic_oil:diesel_engine', 0, 78, 0).cells) do if c.state == 'missing' then tnx.world.set_block(c.x, c.y, c.z, c.block) end end");
	r.step(30);
	CHECK_MSG(has(r.run("return tnx.multiblock.info(E).formed"), "true"), "motoren er bygget");
	r.seconds(30);
	CHECK(r.soot() == 0); // no fuel
	r.run("tnx.machines.insert(E, 'nordic_oil:diesel', 4)");
	r.seconds(60);
	const double idle = r.soot();
	CHECK_MSG(idle > .4 && idle < .9, std::to_string(idle));
	Rig s;
	s.run("for x = -1, 1 do for y = 77, 78 do for z = -1, 1 do if y == 77 or x ~= 0 or z ~= 0 then tnx.world.set_block(x, y, z, 'nordic_smithing:smelter_bricks') end end end end "
			"E = { x = 0, y = 78, z = 1 } tnx.world.set_block(0, 78, 1, 'nordic_smithing:smelter_controller')");
	s.step(30);
	CHECK_MSG(has(s.run("return tnx.multiblock.info(E).formed"), "true"), "smelteverket er bygget");
	s.run("tnx.machines.insert(E, 'base:coal', 16) tnx.machines.insert(E, 'base:copper_ore', 16)");
	s.seconds(70);
	std::printf("  motor på tomgang %.2f, smelteverk med kobber: %.1f sot, %.1f sur gass\n", idle, s.soot(), s.number("all(SOUR)"));
	CHECK(s.soot() > 2 && s.number("all(SOUR)") > 2);
}

int main(int argc, char **argv) {
	CORE = argv[1], ROOT = argv[2];
	void (*tests[])() = { test_boiler, test_others };
	const int part = argc > 3 ? std::atoi(argv[3]) : 0;
	for (int i = 0; i < 2; i++)
		if (!part || part == i + 1) tests[i]();
	std::printf(failures ? "%d feil\n" : "alt i orden\n", failures);
	return failures ? 1 : 0;
}
