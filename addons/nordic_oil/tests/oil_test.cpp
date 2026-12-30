// Nordic Oil on the real WorldServer and generator, no Godot: oil ponds and pockets are generated, a pumpjack empties a pool,
// rigs bore to the bedrock through water and unloaded chunks and draw from the field, the refinery distils on power and on its
// own heavy oil, the chemical plant makes rubber, plastic and asphalt, and the engines burn by the load on the shaft.
#include "gen_test_util.h"
#include <functional>
#include "core/mod/manager/server_access.h"

static std::string ROOT, CORE;

static std::string slurp(const std::string &path) {
	std::ifstream f(path, std::ios::binary);
	return std::string(std::istreambuf_iterator<char>(f), {});
}
static const double TICK_DT = 0.1;
static bool has(const std::string &a, const std::string &b) { return a.find(b) != std::string::npos; }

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
static std::vector<ModFiles> oil_mods() { return { addon("nordic_machines"), addon("nordic_logistics"), addon("nordic_power"), addon("nordic_oil") }; }
static ModValue options(const std::string &size) {
	ModValue mine = ModValue::map(), all = ModValue::map();
	mine.set("field_size", ModValue::string(size));
	all.set("nordic_oil", mine);
	return all;
}
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int64_t i) { return ModValue::integer(i); }

// ---- The rigs ------------------------------------------------------------------------------------

static const char *DRIVER = R"(
	tnx.register_block({ id = "drill_test:power", shape = "cube" })
	tnx.register_block({ id = "drill_test:load", shape = "cube" })
	tnx.register_grid_node({ block = "drill_test:power", resource = "tnx:power", role = "source", rate = 50000, voltage = 1000 })
	tnx.register_grid_node({ block = "drill_test:load", resource = "tnx:shaft", role = "consumer", torque = 1000, ports = { west = "both" } })
	tnx.register_block({ id = "drill_test:gravel", shape = "cube" })
	tnx.register_block({ id = "drill_test:bin", shape = "cube" })
	tnx.register_grid_node({ block = "drill_test:gravel", resource = "tnx:items", role = "source", rate = 8, item = "base:gravel" })
	tnx.register_grid_node({ block = "drill_test:bin", resource = "tnx:items", role = "storage", rate = 32, capacity = 256, slots = 8 })
	tnx.register_block({ id = "drill_test:slow", shape = "cube" })
	tnx.register_block({ id = "drill_test:fast", shape = "cube" })
	tnx.register_block({ id = "drill_test:belt", shape = "cube" })
	tnx.register_grid_node({ block = "drill_test:slow", resource = "tnx:shaft", role = "source", rpm = 60, max_torque = 1000 })
	tnx.register_grid_node({ block = "drill_test:fast", resource = "tnx:shaft", role = "source", rpm = 600, max_torque = 1000 })
	tnx.register_grid_node({ block = "drill_test:belt", resource = "tnx:items", role = "conductor", rate = 32 })
	local function show(v)
		if type(v) ~= "table" then return tostring(v) end
		local s = {}
		for k, x in pairs(v) do s[#s + 1] = tostring(k) .. "=" .. show(x) end
		table.sort(s)
		return "{" .. table.concat(s, ",") .. "}"
	end
	tnx.on("command", function(e)
		if e.name ~= "run" then return end
		local ok, r = pcall(load(e.args[1]))
		tnx.log("info", (ok and "=> " or "ERR ") .. show(r))
	end)
)";

struct Rig {
	BlockRegistry registry;
	ModManager mm;
	std::unique_ptr<JobPool> pool;
	std::unique_ptr<WorldServer> server;
	std::unique_ptr<ServerModAccess> access;
	ClientId cid{};
	std::string log;
	double top = 78; // the player's height

	explicit Rig(int sea_level) {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) {
			BlockType t;
			t.id = BASE_TERRAIN_BLOCK_NAMES[i];
			if (t.id == "base:water" || t.id == "base:lava") t.hardness = -1, t.shape = BlockShape::Fluid, t.fluid_level = FLUID_LEVELS;
			registry.add(t);
			base.push_back(t.id);
		}
		BlockType rock;
		rock.id = "base:core_bedrock";
		rock.hardness = -1;
		rock.unbreakable = true;
		registry.add(rock);
		base.push_back(rock.id);
		mm.set_settings_values(ModValue::map(), options("small"));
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
		pkg.mods = oil_mods();
		ModFiles d;
		d.folder = "drill_test";
		d.files.push_back({ "mod.json", R"({"id":"drill_test","api":"1.186","main":"main.lua","depends":["nordic_oil"],"permissions":["world.edit"]})" });
		d.files.push_back({ "main.lua", DRIVER });
		pkg.mods.push_back(d);
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		for (const ModValue &b : mm.content().blocks) {
			BlockType t;
			t.id = b.get_string("id");
			if (b.get_string("shape") == "fluid") {
				t.shape = BlockShape::Fluid, t.hardness = -1;
				t.fluid_level = uint8_t(b.get_int("fluid_level", FLUID_LEVELS)), t.fluid_fall = b.get_bool("fluid_fall", false);
				t.fluid_family = b.get_string("fluid_family"), t.fluid_type = b.get_string("fluid_type");
			}
			registry.add(t);
		}
		ServerConfig cfg;
		cfg.terrain.seed = 5;
		cfg.terrain.height_chunks = 6;
		if (sea_level != 128) cfg.terrain.sea_level = sea_level;
		cfg.ids = base_terrain_ids(registry);
		if (sea_level != 128) {
		flat_land(cfg.terrain, cfg.ids);
		cfg.terrain.flat_layers = { { cfg.ids[TB::Stone], 75 }, { cfg.ids[TB::Dirt], 1 }, { cfg.ids[TB::Grass], 1 } }; // the grass is y = 76
		} else top = 131, cfg.terrain.height_chunks = 12;
		std::vector<std::string> warnings;
		resolve_mod_worldgen(mm.content(), registry, nullptr, cfg.terrain, warnings);
		cfg.vertical_distance = 0; // only the chunk the player is in: y 64 to 95
		pool = std::make_unique<JobPool>(2);
		server = std::make_unique<WorldServer>(registry, cfg, *pool);
		access = std::make_unique<ServerModAccess>(*server);
		mm.start_world(5, access.get());
		server->set_listener(&mm);
		cid = server->add_client();
		look(0, 0);
	}
	void look(int x, int z) {
		mm.set_players({ ModPlayer{ 1, x + 0.5, top, z + 0.5 } });
		server->set_viewer(cid, float(x), float(top), float(z), 2);
		for (int i = 0; i < 4000; i++) {
			step(1);
			const ServerStats ss = server->stats();
			if (i > 20 && ss.loading == 0 && ss.columns_loading == 0 && pool->queued() == 0 && pool->running() == 0) break;
			std::this_thread::sleep_for(std::chrono::microseconds(200));
		}
	}
	void step(int ticks) {
		for (int i = 0; i < ticks; i++) {
			server->tick();
			mm.tick(TICK_DT);
			server->take_messages(cid);
			while (pool->queued() || pool->running()) std::this_thread::sleep_for(std::chrono::microseconds(50));
		}
		for (const ModLogEntry &l : mm.take_log()) {
			CHECK_MSG(l.level < 2, l.text);
			log += l.text + "\n";
		}
	}
	void seconds(double s) { step(int(s / TICK_DT + 0.5)); }
	std::string run(const std::string &code) {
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
	int number(const std::string &code) { return std::atoi(run(code).c_str() + 3); }
	void put(int x, int y, int z, const std::string &id) {
		const BlockId b = id == "air" ? AIR : registry.find(id);
		CHECK_MSG(b != AIR || id == "air", "ukjent blokk " + id);
		ClientCommand c;
		c.x = x, c.y = y, c.z = z, c.block = b;
		server->submit_system(c);
	}
	std::string at(int x, int y, int z) { return registry.get(server->get_block(x, y, z)).id; }
	int count(int x, int y, int z, const std::string &item) {
		return number("local c = tnx.transport.contents(" + std::to_string(x) + "," + std::to_string(y) + "," + std::to_string(z) + ") return math.floor(c and c.items and c.items['" + item + "'] or 0)");
	}
};

// Builds a pattern with its first cell at ox, oy, oz (rows run along +z, columns along +x).
using Pattern = std::vector<std::vector<std::string>>;
static void build(Rig &r, const Pattern &p, int ox, int oy, int oz, const std::map<char, std::string> &key) {
	for (size_t y = 0; y < p.size(); y++)
		for (size_t z = 0; z < p[y].size(); z++)
			for (size_t x = 0; x < p[y][z].size(); x++)
				if (p[y][z][x] != ' ') r.put(ox + int(x), oy + int(y), oz + int(z), "nordic_oil:" + key.at(p[y][z][x]));
}
static std::string at3(int x, int y, int z) { return std::to_string(x) + "," + std::to_string(y) + "," + std::to_string(z); }
static double real(Rig &r, const std::string &code) { return std::atof(r.run(code).c_str() + 3); }
static double tank(Rig &r, const std::string &pos, const std::string &fluid) {
	return real(r, "return tnx.machines.info(" + pos + ").buffers['" + fluid + "'].amount");
}
static bool formed(Rig &r, const std::string &pos) { return has(r.run("return tnx.machines.info(" + pos + ").formed"), "true"); }

// Opens the window of the machine at x, y, z: one window, and every text in it is in both language files.
static std::string window(Rig &r, const ModValue *event, const std::string &name) {
	static const std::string nb = slurp(ROOT + "/addons/nordic_oil/src/lang/nb.json"), en = slurp(ROOT + "/addons/nordic_oil/src/lang/en.json");
	r.mm.take_actions();
	r.mm.dispatch(name, *event);
	std::string shown;
	int windows = 0;
	const std::function<void(const ModValue &)> keys = [&](const ModValue &v) {
		for (const ModValue &x : v.items()) keys(x);
		for (const auto &kv : v.entries()) {
			const std::string &t = kv.second.as_string();
			if ((kv.first == "text" || kv.first == "title") && !t.empty()) {
				shown += t + " ";
				CHECK_MSG(has(nb, "\"" + t + "\":") && has(en, "\"" + t + "\":"), "mangler " + t);
			}
			keys(kv.second);
		}
	};
	for (const ModAction &a : r.mm.take_actions())
		if (a.args.find("widgets")) windows++, keys(a.args);
	CHECK_MSG(windows == 1, name + ": " + std::to_string(windows) + " vinduer");
	return shown;
}
static ModValue used(Rig &r, int x, int y, int z, const std::string &item = "") {
	r.mm.set_players({ ModPlayer{ 1, x + 0.5, double(y), z + 2.0 } });
	ModValue e = ModValue::map();
	for (const auto &f : { std::make_pair("x", x), { "y", y }, { "z", z }, { "player", 1 }, { "frame", 0 } }) e.set(f.first, I(f.second));
	e.set("block", S(r.at(x, y, z)));
	e.set("item", S(item));
	return e;
}
static std::string window(Rig &r, int x, int y, int z) {
	const ModValue e = used(r, x, y, z);
	return window(r, &e, "block_used");
}

// Right-clicks a hatch with a can in the hand; returns what the hand got.
static std::string can(Rig &r, int x, int y, int z, const std::string &item) {
	ModValue s = ModValue::map(), players = ModValue::map(), p = ModValue::map(), h = ModValue::map();
	h.set("item", S(item)), h.set("count", I(1));
	p.set("held", h), p.set("selected", I(1)), p.set("size", I(36));
	players.set("1", p), s.set("players", players);
	r.mm.set_game_state(s);
	r.mm.take_actions();
	r.mm.dispatch("block_used", used(r, x, y, z, item));
	std::string got;
	for (const ModAction &a : r.mm.take_actions())
		if (a.key == "inv_set_slot" || a.key == "give") got += a.args.get_string("item");
	return got;
}
// The filled cans, as the game makes them (game/scripts: one per container and fluid).
static void catalog(Rig &r) {
	ModValue cat = ModValue::map(), items = ModValue::list();
	ModValue empty = ModValue::map(), c = ModValue::map();
	c.set("amount", ModValue::number(1));
	empty.set("id", S("nordic_oil:jerry_can")), empty.set("tags", ModValue::list()), empty.set("container", c);
	items.push(empty);
	ModValue full = ModValue::map(), f = ModValue::map();
	f.set("id", S("nordic_oil:diesel")), f.set("amount", ModValue::number(1));
	full.set("id", S("nordic_oil:jerry_can_nordic_oil_diesel")), full.set("tags", ModValue::list()), full.set("fluid", f), full.set("leftover", S("nordic_oil:jerry_can"));
	items.push(full);
	cat.set("items", items), cat.set("blocks", ModValue::list()), cat.set("mobs", ModValue::list());
	r.mm.set_catalog(cat);
}

static const std::map<char, std::string> WELL_KEY = { { 'F', "derrick_frame" }, { 'S', "shaft_inlet" }, { 'R', "derrick_frame" } };
static std::map<char, std::string> well_key(const std::string &controller, const std::string &head) {
	auto k = WELL_KEY;
	k['C'] = controller, k['H'] = head;
	return k;
}
static const Pattern PUMPJACK = { { "FSF", "FHF", "FFF" }, { " C ", " F ", "   " } };
static const Pattern RIG_SMALL = { { "FSF", "FHF", "FFF" }, { "FCF", "FRF", "FFF" }, { "F F", " R ", "F F" }, { "F F", " R ", "F F" }, { "FFF", "FRF", "FFF" } };
static const Pattern RIG_LARGE = { { "FSFF", "FHHF", "FHHF", "FFFF" }, { "FCFF", "FRRF", "FRRF", "FFFF" }, { "F  F", " RR ", " RR ", "F  F" },
	{ "F  F", " RR ", " RR ", "F  F" }, { "F  F", "    ", "    ", "F  F" }, { "FFFF", "FFFF", "FFFF", "FFFF" } };

static void test_pumpjack() {
	std::printf("nikkepumpe\n");
	Rig r(20); // flat land, grass at y 76
	// a pool of 5 x 1 x 5 in the ground, two blocks under the grass
	for (int x = -2; x <= 2; x++)
		for (int z = -2; z <= 2; z++) r.put(x, 74, z, "nordic_oil:crude");
	const int oy = 77;
	r.put(0, oy, -2, "drill_test:slow"); // the shaft, behind the inlet at (0, oy, -1)
	build(r, PUMPJACK, -1, oy, -1, well_key("pumpjack_controller", "pump_head"));
	r.put(1, oy, 0, "nordic_oil:oil_hatch");
	r.put(2, oy, 0, "nordic_logistics:fluid_pipe");
	r.put(3, oy, 0, "nordic_logistics:tank");
	const std::string ctrl = at3(0, oy + 1, -1);
	r.seconds(2);
	CHECK_MSG(formed(r, ctrl), r.run("return tnx.multiblock.plan('nordic_oil:pumpjack', " + ctrl + ")"));
	CHECK(has(window(r, 0, oy + 1, -1), "well."));
	r.seconds(120);
	const double piped = real(r, "local c = tnx.transport.contents(3, " + std::to_string(oy) + ", 0) return c and c.items['tnx:oil'] or 0");
	const double own = tank(r, ctrl, "tnx:oil");
	std::printf("  %.1f m3 i tanken, %.1f m3 i brønnen, %s", piped, own, r.run("return tnx.machines.info(" + ctrl + ").state").c_str());
	CHECK_MSG(piped > 8, std::to_string(piped));
	int left = 0;
	for (int x = -2; x <= 2; x++)
		for (int z = -2; z <= 2; z++) left += r.at(x, 74, z) == "nordic_oil:crude";
	std::printf("  %d blokker igjen i dammen\n", left);
	CHECK(left < 17);
	CHECK(r.at(0, 76, 0) == "nordic_oil:well_pipe" && r.at(0, 75, 0) == "nordic_oil:well_pipe");
}

static void test_rigs(int sea_level, const Pattern &pattern, const std::string &name, double seconds, int ox, int oy) {
	std::printf("%s, hav %d\n", name.c_str(), sea_level);
	Rig r(sea_level);
	const std::string kind = sea_level == 128 ? "nordic_oil:sea_field" : "nordic_oil:land_field";
	// the nearest field to the middle of the world, looked for 1024 blocks at a time
	std::string find;
	for (int ring = 0; ring < 12 && find.empty(); ring++)
		for (int cx = -ring; cx <= ring && find.empty(); cx++)
			for (int cz = -ring; cz <= ring && find.empty(); cz++) {
				if (std::max(std::abs(cx), std::abs(cz)) != ring) continue;
				const std::string f = "local d = tnx.deposits.near(" + at3(cx * 1024, 0, cz * 1024) + ", 1024, { type = '" + kind + "', depleted = true, max = 1 })[1] return ";
				if (has(r.run(f + "d and d.type"), kind)) find = f;
			}
	CHECK_MSG(has(r.run(find + "d.type"), kind), "ingen felt av typen " + kind);
	const int fx = r.number(find + "math.floor(d.x)"), fz = r.number(find + "math.floor(d.z)"), amount = r.number(find + "math.floor(d.amount)");
	std::printf("  felt på %d, %d: %d m3\n", fx, fz, amount);
	r.look(fx, fz);
	const int x0 = fx - ox, z0 = fz - 1;
	r.put(fx, oy, z0 - 1, "drill_test:slow");
	build(r, pattern, x0, oy, z0, well_key(name + "_controller", "drill_head"));
	// the controller is straight above the inlet, in the second layer
	const std::string ctrl = at3(fx, oy + 1, z0);
	r.seconds(2);
	CHECK_MSG(formed(r, ctrl), r.run("return tnx.multiblock.plan('nordic_oil:" + name + "', " + ctrl + ")"));
	double t = 0;
	const std::string arrived = "return tnx.components.get_block({ x = " + std::to_string(fx) + ", y = " + std::to_string(oy + 1) + ", z = " + std::to_string(z0) + " }, 'nordic_oil:well_state').arrived";
	while (t < 900 && !has(r.run(arrived), "true")) r.seconds(5), t += 5;
	std::printf("  %d blokker ned på %.0f s\n", oy, t);
	CHECK_MSG(t < seconds, std::to_string(t));
	const double before = real(r, find + "d.remaining");
	r.seconds(10);
	const double taken = before - real(r, find + "d.remaining");
	std::printf("  %.0f m3 på 10 s, %.0f i tanken\n", taken, tank(r, ctrl, "tnx:oil"));
	CHECK(taken > 2);
	CHECK(has(window(r, fx, oy + 1, z0), "well.pumping"));
	{ // the scanner on the field
		r.mm.set_players({ ModPlayer{ 1, fx + 0.5, r.top, fz + 0.5 } });
		ModValue e = ModValue::map();
		e.set("item", S("nordic_oil:oil_scanner")), e.set("player", I(1));
		CHECK(has(window(r, &e, "item_used"), "scanner.here."));
	}
	r.seconds(120); // a full tank stops it
	const double full = real(r, find + "d.remaining");
	r.seconds(20);
	CHECK(full == real(r, find + "d.remaining"));
}

// Ten large rigs side by side in the sea, all at once: every one gets down, none loses its hold on the deep, and the time the
// addon takes in its worst tick stays small. Then the field runs dry.
static void test_many() {
	std::printf("ti store rigger\n");
	Rig r(128);
	std::string find;
	for (int cx = -3; cx <= 3 && find.empty(); cx++)
		for (int cz = -3; cz <= 3 && find.empty(); cz++) {
			const std::string f = "local d = tnx.deposits.near(" + at3(cx * 1024, 0, cz * 1024) + ", 1024, { type = 'nordic_oil:sea_field', max = 1 })[1] return ";
			if (has(r.run(f + "d and d.type"), "sea_field")) find = f;
		}
	const int fx = r.number(find + "math.floor(d.x)"), fz = r.number(find + "math.floor(d.z)"), oy = 131;
	r.look(fx, fz);
	std::vector<std::string> ctrl;
	for (int i = 0; i < 10; i++) {
		const int x = fx - 20 + (i % 5) * 9, z = fz - 8 + (i / 5) * 9;
		r.put(x, oy, z - 1, "drill_test:slow");
		build(r, RIG_LARGE, x - 1, oy, z, well_key("rig_large_controller", "drill_head"));
		ctrl.push_back(at3(x, oy + 1, z));
	}
	r.seconds(2);
	for (const std::string &c : ctrl) CHECK(formed(r, c));
	const auto arrived = [&]() {
		int n = 0;
		for (const std::string &c : ctrl) n += has(r.run("return tnx.components.get_block(" + c + ", 'nordic_oil:well_state').arrived"), "true");
		return n;
	};
	double worst = 0;
	int t = 0;
	for (; t < 400 && arrived() < 10; t += 5)
		for (int i = 0; i < 50; i++) {
			r.server->tick();
			const auto t0 = std::chrono::steady_clock::now();
			r.mm.tick(TICK_DT);
			worst = std::max(worst, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count());
			r.server->take_messages(r.cid);
			while (r.pool->queued() || r.pool->running()) std::this_thread::sleep_for(std::chrono::microseconds(50));
		}
	r.step(1); // collects the log
	std::printf("  %d av 10 nede på %d s, verste tikk for alle addons %.1f ms\n", arrived(), t, worst);
	CHECK(arrived() == 10);
	CHECK_MSG(!has(r.log, "released"), r.log);
	r.seconds(5);
	double all = 0;
	for (const std::string &c : ctrl) all += tank(r, c, "tnx:oil");
	std::printf("  %.0f m3 i tankene\n", all);
	CHECK(all > 20);
	// empty the field: the rig in the middle says so within a step or two
	r.run(find + "tnx.deposits.extract(d.id, 1e9)");
	for (const std::string &c : ctrl) r.run("return tnx.machines.extract(" + c + ", 'tnx:oil', 100)");
	r.seconds(6);
	const std::string shown = window(r, fx - 2, oy + 1, fz + 1);
	CHECK_MSG(has(shown, "well.empty"), shown);
}

static const std::map<char, std::string> REFINERY_KEY = { { 'C', "refinery_controller" }, { 'I', "crude_hatch" }, { 'B', "heavy_hatch" },
	{ 'D', "diesel_hatch" }, { 'P', "petrol_hatch" }, { 'F', "refinery_casing" }, { 'T', "tower_casing" } };

static void test_refinery() {
	std::printf("raffineri\n");
	Rig r(20);
	const Pattern tower = { { "FIF", "FFF", "FCF" }, { "FBF", "F F", "FFF" }, { "TTT", "T T", "TTT" }, { "TDT", "T T", "TTT" }, { "TTT", "T T", "TTT" }, { "TPT", "TTT", "TTT" } };
	build(r, tower, -1, 77, -1, REFINERY_KEY);
	const std::string ctrl = at3(0, 77, 1);
	r.put(0, 77, 2, "drill_test:power");
	r.seconds(2);
	CHECK_MSG(formed(r, ctrl), r.run("return tnx.multiblock.plan('nordic_oil:refinery', " + ctrl + ")"));
	r.run("return tnx.machines.insert(" + ctrl + ", 'tnx:oil', 20)");
	r.seconds(50);
	const double d = tank(r, ctrl, "nordic_oil:diesel"), p = tank(r, ctrl, "nordic_oil:petrol"), h = tank(r, ctrl, "nordic_oil:heavy_oil");
	std::printf("  på strøm: diesel %.1f, bensin %.1f, tungolje %.1f\n", d, p, h);
	CHECK(d == 8 && p == 6 && h == 4);
	CHECK(has(window(r, 0, 77, 1), "tank.heavy_oil"));
	// a can on the diesel hatch: filled with 1 m3, and a full one is not taken back by an outlet
	catalog(r);
	const std::string got = can(r, 0, 80, -1, "nordic_oil:jerry_can");
	CHECK_MSG(got == "nordic_oil:jerry_can_nordic_oil_diesel", got);
	CHECK(tank(r, ctrl, "nordic_oil:diesel") == 7);
	CHECK(can(r, 0, 80, -1, "nordic_oil:jerry_can_nordic_oil_diesel").empty());
	r.run("return tnx.machines.insert(" + ctrl + ", 'nordic_oil:diesel', 1)");
	r.put(0, 77, 2, "air");
	r.run("return tnx.machines.insert(" + ctrl + ", 'tnx:oil', 10)");
	r.seconds(90);
	const double d2 = tank(r, ctrl, "nordic_oil:diesel"), h2 = tank(r, ctrl, "nordic_oil:heavy_oil");
	std::printf("  uten strøm: diesel %.1f, tungolje %.1f, %s", d2, h2, r.run("return tnx.machines.info(" + ctrl + ").state").c_str());
	CHECK_MSG(d2 == 12, std::to_string(d2)); // heated by its own heavy oil
	CHECK(h2 < 6);
}

// The chemical plant: rubber with coal, plastic without, asphalt from heavy oil and gravel. Fluid and goods go in through the
// hatches, the goods come out on a belt, and what lies in it falls out when it is broken.
static void test_chemical() {
	std::printf("kjemianlegg\n");
	Rig r(20);
	const Pattern plant = { { "FLF", "IFO", "FCF" }, { "FFF", "F F", "FFF" }, { "TTT", "TTT", "TTT" } };
	build(r, plant, -1, 77, -1, { { 'C', "chemical_controller" }, { 'L', "chemical_hatch" }, { 'I', "item_input_hatch" },
		{ 'O', "item_output_hatch" }, { 'F', "refinery_casing" }, { 'T', "tower_casing" } });
	const std::string ctrl = at3(0, 77, 1);
	r.put(2, 77, 0, "nordic_logistics:vacuum_pipe");
	r.put(3, 77, 0, "drill_test:bin");
	r.put(-2, 77, 0, "drill_test:gravel");
	r.seconds(2);
	CHECK_MSG(formed(r, ctrl), r.run("return tnx.multiblock.plan('nordic_oil:chemical_plant', " + ctrl + ")"));
	r.run("return tnx.machines.insert(" + ctrl + ", 'nordic_oil:petrol', 2) + tnx.machines.insert(" + ctrl + ", 'base:coal', 1)");
	r.seconds(15);
	CHECK(has(window(r, 0, 77, 1), "chemical.state.unpowered"));
	r.put(0, 77, 2, "drill_test:power");
	r.seconds(30);
	const int rubber = r.count(3, 77, 0, "nordic_oil:rubber"), plastic = r.count(3, 77, 0, "nordic_oil:plastic");
	const double gravel = tank(r, ctrl, "base:gravel");
	std::printf("  gummi %d, plast %d, grus i anlegget %.0f\n", rubber, plastic, gravel);
	CHECK(rubber == 8 && plastic == 8);
	CHECK(gravel >= 16); // came in through the hatch
	CHECK(tank(r, ctrl, "nordic_oil:petrol") == 0);
	r.run("return tnx.machines.insert(" + ctrl + ", 'nordic_oil:heavy_oil', 1)");
	r.seconds(20);
	CHECK_MSG(r.count(3, 77, 0, "nordic_oil:asphalt") == 16, "asfalt " + std::to_string(r.count(3, 77, 0, "nordic_oil:asphalt")));
	CHECK(has(window(r, 0, 77, 1), "chemical.state.idle"));
	CHECK(can(r, -1, 77, 0, "nordic_oil:jerry_can").empty()); // a can on a goods hatch does nothing
	r.mm.take_actions();
	r.put(0, 77, 1, "air");
	r.seconds(1);
	int dropped = 0;
	for (const ModAction &a : r.mm.take_actions()) dropped += a.args.get_string("item") == "base:gravel";
	CHECK_MSG(dropped > 0, "grusen ble borte");
}

static void test_engine(const std::string &name, const Pattern &pattern, const std::string &fuel, double watts, double joules) {
	std::printf("%s\n", name.c_str());
	Rig r(20);
	const std::map<char, std::string> key = { { 'C', name + "_controller" }, { 'H', name + "_hatch" }, { 'O', name + "_shaft" }, { 'F', "engine_casing" } };
	build(r, pattern, 0, 77, 0, key);
	int cx = 0, cy = 0, cz = 0, ox = 0, oy = 0, oz = 0;
	for (size_t y = 0; y < pattern.size(); y++)
		for (size_t z = 0; z < pattern[y].size(); z++)
			for (size_t x = 0; x < pattern[y][z].size(); x++) {
				if (pattern[y][z][x] == 'C') cx = int(x), cy = 77 + int(y), cz = int(z);
				if (pattern[y][z][x] == 'O') ox = int(x), oy = 77 + int(y), oz = int(z);
			}
	const std::string ctrl = at3(cx, cy, cz), out = at3(ox, oy, oz);
	r.seconds(2);
	CHECK_MSG(formed(r, ctrl), r.run("return tnx.multiblock.plan('nordic_oil:" + name + "', " + ctrl + ")"));
	r.run("return tnx.machines.insert(" + ctrl + ", '" + fuel + "', 4)");
	r.seconds(20);
	const double a = tank(r, ctrl, fuel);
	r.seconds(20);
	const double idle = a - tank(r, ctrl, fuel);
	r.put(ox + 1, oy, oz, "drill_test:load"); // 1000 Nm: more than the petrol engine has, part of what the diesel gives
	r.seconds(5);
	const double flow = real(r, "return math.abs(tnx.grid.info(" + out + ").flow)");
	const double b = tank(r, ctrl, fuel);
	r.seconds(20);
	const double loaded = b - tank(r, ctrl, fuel);
	std::printf("  tomgang %.5f m3, under last %.0f W og %.5f m3 på 20 s\n", idle, flow, loaded);
	CHECK_MSG(std::abs(idle - watts * 0.05 * 20 / joules) < idle * 0.2 + 1e-9, std::to_string(idle));
	CHECK_MSG(flow > watts * 0.2 && flow <= watts * 1.02, std::to_string(flow));
	CHECK_MSG(std::abs(loaded - flow * 20 / joules) < loaded * 0.2, std::to_string(loaded));
	CHECK(has(window(r, cx, cy, cz), "engine.running"));
	if (fuel == "nordic_oil:diesel") { // a full can on the tank hatch, at the corner
		catalog(r);
		const double before = tank(r, ctrl, fuel);
		CHECK(can(r, 0, 77, 0, "nordic_oil:jerry_can_nordic_oil_diesel") == "nordic_oil:jerry_can");
		CHECK(std::abs(tank(r, ctrl, fuel) - before - 1) < 1e-3);
	}
	r.run("return tnx.machines.extract(" + ctrl + ", '" + fuel + "', 100)");
	r.seconds(3);
	CHECK_MSG(real(r, "return math.abs(tnx.grid.info(" + out + ").flow or 0)") == 0, "går uten drivstoff");
}

static void test_pools() {
	std::printf("dammer og lommer i generatoren\n");
	Setup s;
	s.mm.set_settings_values(ModValue::map(), options("normal"));
	std::vector<std::string> base_ids;
	{
		ModValue v;
		std::string perr;
		CHECK_MSG(parse_json(slurp(CORE + "/game/mods/base/blocks.json"), v, perr), perr);
		std::set<std::string> known(BASE_TERRAIN_BLOCK_NAMES, BASE_TERRAIN_BLOCK_NAMES + TB_COUNT);
		if (const ModValue *bl = v.find("blocks"))
			for (const ModValue &b : bl->items())
				if (known.insert(b.get_string("id")).second) base_ids.push_back(b.get_string("id"));
	}
	s.build(oil_mods(), 4242, base_ids);
	CHECK_MSG(s.loaded("nordic_oil"), s.why("nordic_oil"));
	const Region a = make_region(*s.gen, -8, -8, 16, 16, 6, 0, true), b = make_region(*s.gen, -8, -8, 16, 16, 6, 2, false);
	CHECK(a.hashes == b.hashes); // the same world whatever order the chunks come in
	const BlockId crude = s.id("nordic_oil:crude");
	size_t oil = 0;
	for (const BlockId x : a.blocks) oil += x == crude;
	std::printf("  %zu oljeblokker på 256 x 256\n", oil);
	CHECK(oil > 300);
	// punkt 846: nothing lies or grows on a pond (pockets are far below y 110)
	size_t grown = 0;
	for (int x = -8 * CHUNK_SIZE; x < 8 * CHUNK_SIZE; x++)
		for (int z = -8 * CHUNK_SIZE; z < 8 * CHUNK_SIZE; z++)
			for (int y = 110; y < 6 * CHUNK_SIZE - 1; y++)
				if (region_get(a, x, y, z) == crude) grown += region_get(a, x, y + 1, z) != AIR && region_get(a, x, y + 1, z) != crude;
	CHECK_MSG(grown == 0, std::to_string(grown) + " things on the oil");
	for (const ModLogEntry &l : s.mm.take_log()) CHECK_MSG(l.level < 2, l.text);
}

int main(int argc, char **argv) {
	if (argc < 3) return std::printf("bruk: oil_test <terranovix-checkout> <addon-repo>\n"), 2;
	CORE = argv[1], ROOT = argv[2];
	std::printf("== oil_test ==\n");
	const std::vector<std::function<void()>> parts = {
		test_pools, test_pumpjack, [] { test_rigs(20, RIG_SMALL, "rig_small", 76 * 2 * 1.5, 1, 77); },
		[] { test_rigs(128, RIG_LARGE, "rig_large", 250, 1, 131); }, test_refinery,
		[] { test_engine("petrol_engine", { { "HCO" } }, "nordic_oil:petrol", 25000, 4e7); },
		[] { test_engine("diesel_engine", { { "HFF", "FFF", "FFF" }, { "FCO", "FFF", "FFF" } }, "nordic_oil:diesel", 250000, 6e7); },
		test_many, test_chemical,
	};
	for (size_t i = 0; i < parts.size(); i++) // a third argument runs one part alone
		if (argc < 4 || std::atoi(argv[3]) == int(i) + 1) parts[i]();
	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
