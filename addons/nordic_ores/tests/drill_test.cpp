// Nordic Ores drilling rigs, ore fields and the world's own ore choices (punkt 711) on the real WorldServer and generator, no Godot:
// a rig of each tier bores down to the bedrock through chunks that are not loaded, lines the hole with pipe, and brings up ore
// from the field below; a full hatch, an empty field and no field stop it; the scanner lists fields; veins follow the options.
#include "gen_test_util.h"
#include "core/mod/manager/server_access.h"

static std::string ROOT, CORE;

static std::string slurp(const std::string &path) {
	std::ifstream f(path, std::ios::binary);
	return std::string(std::istreambuf_iterator<char>(f), {});
}
static const double TICK_DT = 0.1;
static bool has(const std::string &a, const std::string &b) { return a.find(b) != std::string::npos; }

static ModFiles ores_mod() {
	ModPackage pkg;
	std::string err;
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_ores/src", err), err);
	for (ModFiles &m : pkg.mods)
		if (m.folder == "src") {
			m.folder = "nordic_ores";
			return m;
		}
	return {};
}
static ModValue options(const std::vector<std::pair<std::string, std::string>> &chosen) {
	ModValue mine = ModValue::map(), all = ModValue::map();
	for (const auto &c : chosen) mine.set(c.first, ModValue::string(c.second));
	all.set("nordic_ores", mine);
	return all;
}
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int64_t i) { return ModValue::integer(i); }

// ---- Ordinary veins ----------------------------------------------------------------------------

struct Veins {
	size_t ore = 0;
	uint64_t hash = 0;
	double ms = 0;
};
static Veins veins(const std::vector<std::pair<std::string, std::string>> &chosen) {
	Setup s;
	s.mm.set_settings_values(ModValue::map(), options(chosen));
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
	s.build({ ores_mod() }, 4242, base_ids);
	CHECK_MSG(s.loaded("nordic_ores"), s.why("nordic_ores"));
	const auto t0 = std::chrono::steady_clock::now();
	const Region r = make_region(*s.gen, -5, -5, 10, 10, 6, 0, true);
	Veins out;
	out.ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / 600;
	std::vector<char> is_ore(65536, 0);
	for (const ModValue &b : s.mm.content().blocks)
		if (has(b.get_string("id"), "_ore_")) is_ore[s.id(b.get_string("id"))] = 1;
	for (const BlockId b : r.blocks) out.ore += is_ore[b];
	for (const uint64_t h : r.hashes) out.hash = out.hash * 1099511628211ull ^ h;
	for (const ModLogEntry &l : s.mm.take_log()) CHECK_MSG(l.level < 2, l.text);
	// the same world whatever order the chunks come in: a larger vein must not be cut at a chunk edge
	const Region a = make_region(*s.gen, -2, -2, 4, 4, 5, 0, false), b = make_region(*s.gen, -2, -2, 4, 4, 5, 2, false);
	CHECK(a.hashes == b.hashes);
	return out;
}

static void test_veins() {
	std::printf("vanlige årer: hvor ofte og hvor store\n");
	const Veins normal = veins({}), often = veins({ { "vein_frequency", "often" } }), rare = veins({ { "vein_frequency", "rare" } }),
				large = veins({ { "vein_size", "large" } }), small = veins({ { "vein_size", "small" } }),
				huge = veins({ { "vein_size", "huge" } }), most = veins({ { "vein_frequency", "very_often" }, { "vein_size", "huge" } });
	for (const auto &v : { std::make_pair("normal", normal), { "sjelden", rare }, { "ofte", often }, { "små", small }, { "store", large }, { "svært store", huge }, { "mest", most } })
		std::printf("  %-8s %7zu malm (%.2f x), %.2f ms per chunk\n", v.first, v.second.ore, double(v.second.ore) / double(normal.ore), v.second.ms);
	const auto times = [&](const Veins &v) { return double(v.ore) / double(normal.ore); };
	CHECK(times(rare) > 0.3 && times(rare) < 0.75);
	CHECK(times(often) > 1.5 && times(often) < 2.6);
	CHECK(times(small) > 0.25 && times(small) < 0.8);
	CHECK(times(large) > 1.4 && times(large) < 2.6);
	CHECK(times(huge) > 3.4 && times(huge) < 4.6);
	CHECK(times(most) > 6);
}

// ---- The rigs ------------------------------------------------------------------------------------

static const char *DRIVER = R"(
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

	explicit Rig(const std::string &size) {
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
		mm.set_settings_values(ModValue::map(), options({ { "field_size", size } }));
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
		pkg.mods = { ores_mod() };
		ModFiles d;
		d.folder = "drill_test";
		d.files.push_back({ "mod.json", R"({"id":"drill_test","api":"1.186","main":"main.lua","depends":["nordic_ores"],"permissions":["world.edit"]})" });
		d.files.push_back({ "main.lua", DRIVER });
		pkg.mods.push_back(d);
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		for (const ModValue &b : mm.content().blocks) {
			BlockType t;
			t.id = b.get_string("id");
			registry.add(t);
		}
		ServerConfig cfg;
		cfg.terrain.seed = 5;
		cfg.terrain.height_chunks = 6;
		cfg.terrain.sea_level = 20;
		cfg.ids = base_terrain_ids(registry);
		flat_land(cfg.terrain, cfg.ids);
		cfg.terrain.flat_layers = { { cfg.ids[TB::Stone], 75 }, { cfg.ids[TB::Dirt], 1 }, { cfg.ids[TB::Grass], 1 } }; // the grass is y = 76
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
		mm.set_players({ ModPlayer{ 1, x + 0.5, 78, z + 0.5 } });
		server->set_viewer(cid, float(x), 78, float(z), 2);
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

struct Shape {
	std::vector<std::vector<std::string>> layers;
	int hole; // the first hole block's offset in x and z is 1
};
static Shape shape_of(int tier) {
	if (tier == 1) return { { { "FSF", "FHF", "FFF" }, { "FCF", "FRF", "FFF" }, { "F F", " R ", "F F" }, { "FFF", "FRF", "FFF" } }, 1 };
	const std::vector<std::string> legs2 = { "F  F", "    ", "    ", "F  F" }, legs3 = { "F   F", "     ", "  R  ", "     ", "F   F" };
	if (tier == 2) return { { { "FSFF", "FHHF", "FHHF", "FFFF" }, { "FCFF", "FRRF", "FRRF", "FFFF" }, legs2, legs2, { "FFFF", "FFFF", "FFFF", "FFFF" } }, 2 };
	return { { { "FFSFF", "FHHHF", "FHHHF", "FHHHF", "FFFFF" }, { "FFCFF", "FRRRF", "FRRRF", "FRRRF", "FFFFF" }, legs3, legs3, legs3, { "FFFFF", "FFFFF", "FFFFF", "FFFFF", "FFFFF" } }, 3 };
}

// Builds a rig with its first hole block at x, z and its bottom layer on the grass. The output hatch is on the left of the bottom layer.
struct Built {
	int cx, cy, cz, hx, hy, hz, sx;
};
static Built build(Rig &r, int tier, int x, int z, const std::string &motor = "") {
	const Shape s = shape_of(tier);
	const std::string n = std::to_string(tier), F = "nordic_ores:machine_frame";
	const int ox = x - 1, oz = z - 1, oy = 77;
	Built b{};
	for (size_t y = 0; y < s.layers.size(); y++)
		for (size_t row = 0; row < s.layers[y].size(); row++)
			for (size_t col = 0; col < s.layers[y][row].size(); col++) {
				const char c = s.layers[y][row][col];
				if (c == ' ') continue;
				const int px = ox + int(col), py = oy + int(y), pz = oz + int(row);
				std::string id = c == 'S' ? "nordic_ores:crusher_shaft_inlet" : c == 'H' ? "nordic_ores:drill_head_" + n : c == 'C' ? "nordic_ores:drill_controller_" + n : F;
				if (c == 'C') b.cx = px, b.cy = py, b.cz = pz;
				if (c == 'S') r.put(px, py, pz - 1, !motor.empty() ? motor : tier == 3 ? "drill_test:fast" : "drill_test:slow");
				if (tier == 2 && y == 0 && row == 1 && col + 1 == s.layers[y][row].size()) id = "nordic_ores:stone_hatch", b.sx = px;
				if (y == 0 && col == 0 && row == 1) id = "nordic_ores:item_output_hatch", b.hx = px, b.hy = py, b.hz = pz;
				r.put(px, py, pz, id);
			}
	return b;
}
static std::string pos(const Built &b) { return std::to_string(b.cx) + "," + std::to_string(b.cy) + "," + std::to_string(b.cz); }

// A row in the scanner's window does not wrap: about 70 letters fit, whatever the ore and the numbers are.
static void test_row_lengths() {
	std::printf("skannervinduet: ingen linje er for lang\n");
	for (const char *l : { "nb", "en" }) {
		ModValue v;
		std::string perr;
		CHECK_MSG(parse_json(slurp(ROOT + "/addons/nordic_ores/src/lang/" + l + ".json"), v, perr), perr);
		int rows = 0;
		for (const auto &kv : v.find("strings")->entries()) {
			const std::string &k = kv.first;
			bool row = k.rfind("nordic_ores.prospect_", 0) == 0;
			for (const char *p : { "dir.", "empty", "unloaded", "no_field", "field_left" }) row = row || k.rfind(std::string("nordic_ores.prospect.") + p, 0) == 0;
			if (!row) continue;
			rows++;
			size_t letters = 0;
			bool arg = false;
			std::string name;
			for (const char c : kv.second.as_string()) {
				if (c == '{') arg = true, name.clear();
				else if (c == '}') arg = false, letters += name == "count" ? 5 : 3;
				else if (arg) name += c;
				else letters += (c & 0xC0) != 0x80; // UTF-8: count letters, not bytes
			}
			CHECK_MSG(letters <= 70, k + ": " + std::to_string(letters) + " tegn");
		}
		CHECK_MSG(rows > 80, std::to_string(rows));
	}
}

static void test_rigs() {
	std::printf("boretårn\n");
	Rig r("small");
	// a field of every kind that may lie under plains, and where a copper field is
	const std::string kinds = r.run("local n = {} for _, d in ipairs(tnx.deposits.near(0, 0, 0, 1000, { kind = 'ore_field', max = 64 })) do n[d.type] = (n[d.type] or 0) + 1 end return n");
	std::printf("  felt innen 1000 blokker: %s", kinds.c_str());
	std::string biome;
	int height = 0;
	r.server->terrain_at(0, 0, biome, height);
	std::printf("  biom '%s' høyde %d\n", biome.c_str(), height);
	for (const char *k : { "iron", "copper", "tin", "lead", "coal", "aluminium", "salt" }) CHECK_MSG(has(kinds, std::string("nordic_ores:") + k + "_field"), k);
	CHECK_MSG(!has(kinds, "gold_field") && !has(kinds, "tungsten_field"), "fjellfelt på sletta: " + kinds);
	const std::string COPPER = "local d = tnx.deposits.near(0, 0, 0, 1000, { type = 'nordic_ores:copper_field', depleted = true })[1] return ";
	const int fx = r.number(COPPER + "math.floor(d.x)"), fz = r.number(COPPER + "math.floor(d.z)"), amount = r.number(COPPER + "math.floor(d.amount)");
	CHECK_MSG(amount >= 1500 && amount <= 5000, "halv størrelse: " + std::to_string(amount));

	// the scanner: standing on the field it is named, with the way to go
	r.look(fx, fz);
	{
		ModValue e = ModValue::map();
		e.set("item", S("nordic_ores:geological_scanner"));
		e.set("player", I(1));
		r.mm.take_actions();
		r.mm.dispatch("item_used", e);
		r.seconds(30);
		// one window with every line: the game shows only one message at a time
		size_t lists = 0, messages = 0, lines = 0; // the one message says that the search has started
		std::string keys;
		for (const ModAction &a : r.mm.take_actions()) {
			messages += a.type == ModAction::Type::Message;
			const ModValue *w = a.args.find("widgets");
			if (!w) continue;
			lists++;
			const ModValue *rows = w->items()[0].find("rows");
			lines = rows ? rows->items().size() : 0;
			for (size_t i = 0; i < lines; i++) keys += rows->items()[i].get_string("text") + " ";
		}
		CHECK_MSG(lists == 1 && messages == 1 && lines >= 3, std::to_string(lists) + " vinduer, " + std::to_string(messages) + " meldinger, " + std::to_string(lines) + " linjer");
		CHECK_MSG(keys.rfind("nordic_ores.prospect_field.", 0) == 0, "feltene står ikke øverst: " + keys);
		CHECK_MSG(has(keys, "nordic_ores.prospect_field.copper nordic_ores.prospect.field_left nordic_ores.prospect.dir."), keys);
		std::printf("  skanneren: ett vindu med %zu linjer\n", lines);
	}

	for (int tier = 1; tier <= 3; tier++) {
		const int x = fx + (tier - 2) * 8, z = fz, hole = shape_of(tier).hole;
		r.put(x, 40, z, "base:water"); // the drill goes through a cave with water
		const Built b = build(r, tier, x, z);
		r.seconds(1);
		if (tier == 1) { // a player placed it: the rig digs with that player's rights
			ModValue e = ModValue::map();
			for (const auto &f : { std::make_pair("x", b.cx), { "y", b.cy }, { "z", b.cz }, { "player", 1 }, { "frame", 0 } }) e.set(f.first, I(f.second));
			e.set("old", S("base:air"));
			e.set("new", S("nordic_ores:drill_controller_1"));
			r.mm.dispatch("block_changed", e);
			CHECK(r.number("return tnx.components.get_block({ x = " + std::to_string(b.cx) + ", y = " + std::to_string(b.cy) + ", z = " + std::to_string(b.cz) + " }, 'nordic_ores:drill_state').owner") == 1);
		}
		r.seconds(2);
		CHECK_MSG(has(r.run("return tnx.machines.info(" + pos(b) + ").formed"), "true"), "tier " + std::to_string(tier));
		// the hatch is emptied all the time, as a chest next to it does
		double t = 0;
		int stone = 0;
		const auto empty_at = [&](std::map<std::string, int> &got, int hx) {
			const std::string items = r.run("local o = '' for k, n in pairs(tnx.transport.contents(" + std::to_string(hx) + "," + std::to_string(b.hy) + "," + std::to_string(b.hz) + ").items) do tnx.transport.extract(" + std::to_string(hx) + "," + std::to_string(b.hy) + "," + std::to_string(b.hz) + ", k, n) o = o .. k .. ' ' .. math.floor(n) .. ' ' end return o");
			std::istringstream in(items.substr(3));
			std::string k;
			int n;
			while (in >> k >> n) got[k] += n;
		};
		std::map<std::string, int> dug, ore, rocks;
		const auto empty = [&](std::map<std::string, int> &got) {
			empty_at(got, b.hx);
			if (tier == 2) empty_at(rocks, b.sx);
		};
		const std::string ARRIVED = "return tnx.components.get_block({ x = " + std::to_string(b.cx) + ", y = " + std::to_string(b.cy) + ", z = " + std::to_string(b.cz) + " }, 'nordic_ores:drill_state').arrived";
		while (t < 900 && !has(r.run(ARRIVED), "true")) r.seconds(2), t += 2, empty(dug);
		r.seconds(2);
		empty(dug);
		if (tier == 2) { // with a stone hatch only metal ore reaches the output hatch
			for (const auto &d : dug) CHECK_MSG(d.first == "base:copper_ore" || d.first == "base:iron_ore" || d.first == "base:gold_ore" || has(d.first, ":raw_"), "i utgangsluka: " + d.first);
			for (const auto &d : rocks) dug[d.first] += d.second;
			CHECK(!rocks.empty() && !rocks.count("base:copper_ore"));
		}
		for (const auto &d : dug) stone += d.first.rfind("base:", 0) == 0 && d.first != "base:copper_ore" ? d.second : 0;
		CHECK(r.server->held_chunks() == 0); // it let go of the deep chunks
		std::printf("  tier %d: 76 blokker ned på %.0f s, %d blokker opp\n", tier, t, stone);
		const double want = (tier == 1 ? 76 * 4 + 28 : tier == 2 ? 76 * 2 + 9 : 76 + 2);
		CHECK_MSG(t > want * 0.85 && t < want * 1.35, std::to_string(t) + " s mot " + std::to_string(want));
		CHECK_MSG(stone == 76 * hole * hole - 1, /* one of them was water */ std::to_string(stone));
		r.seconds(1);
		const double seconds = 200 * (tier == 1 ? 4 : tier == 2 ? 2 : 1);
		dug.clear();
		empty(dug); // ore from the moment it arrived
		const int before = r.number(COPPER + "math.floor(d.remaining)");
		for (double s = 0; s < seconds; s += 10) r.seconds(10), empty(ore);
		const int taken = before - r.number(COPPER + "math.floor(d.remaining)");
		std::printf("  tier %d: %d malm på %.0f s: kobber %d, sink %d, kobolt %d\n", tier, taken, seconds, ore["base:copper_ore"], ore["nordic_ores:raw_zinc"], ore["nordic_ores:raw_cobalt"]);
		int sum = 0;
		for (const auto &o : ore) sum += o.second;
		CHECK_MSG(sum == taken && taken >= 175 && taken <= 202, std::to_string(taken));
		CHECK((ore["nordic_ores:raw_zinc"] > 0) == (tier >= 2) && (ore["nordic_ores:raw_cobalt"] > 0) == (tier == 3));

		// a full hatch stops the rig, and the field keeps what is left
		r.seconds(400);
		const int full = r.number(COPPER + "math.floor(d.remaining)");
		r.seconds(60);
		CHECK(full == r.number(COPPER + "math.floor(d.remaining)"));
		CHECK_MSG(has(r.run("return tnx.machines.info(" + pos(b) + ").state"), "blocked"), r.run("return tnx.machines.info(" + pos(b) + ").state"));

		if (tier == 1) { // a belt from the output hatch reaches an input hatch without a chest
			for (int i = 1; i <= 3; i++) r.put(b.hx - i, b.hy, b.hz, i < 3 ? "drill_test:belt" : "nordic_ores:item_input_hatch");
			r.seconds(60);
			CHECK_MSG(r.count(b.hx - 3, b.hy, b.hz, "base:copper_ore") > 0, "bånd fra utgangsluka");
		}
		r.put(b.cx, b.cy, b.cz, "air"); // gone: nothing goes on
		r.seconds(5);
	}
	// what the deep chunks hold: look at them from below
	r.server->set_viewer(r.cid, float(fx), 40, float(fz), 2);
	r.seconds(20);
	for (int y = 33; y < 64; y++) CHECK_MSG(r.at(fx, y, fz) == "nordic_ores:drill_pipe", r.at(fx, y, fz) + " y " + std::to_string(y));
	r.server->set_viewer(r.cid, float(fx), 10, float(fz), 2);
	r.seconds(20);
	for (int y = 1; y < 32; y++)
		for (int dx = 0; dx < 3; dx++) CHECK_MSG(r.at(fx + 8 + dx, y, fz + 2) == "nordic_ores:drill_pipe", r.at(fx + 8 + dx, y, fz + 2));
	CHECK(r.at(fx, 0, fz) == "base:core_bedrock");
	r.look(fx, fz);

	std::printf("  tomt felt: tårnet står, og vinduet sier det\n");
	r.run("for _, d in ipairs(tnx.deposits.at(" + std::to_string(fx + 9) + ", 0, " + std::to_string(fz + 1) + ")) do tnx.deposits.extract(d.id, 1e9) end");
	const Built b = build(r, 3, fx + 8, fz); // over the old hole, which is pipe already
	r.seconds(200);
	r.mm.take_actions();
	ModValue e = ModValue::map();
	for (const auto &f : { std::make_pair("x", b.cx), { "y", b.cy }, { "z", b.cz }, { "player", 1 }, { "frame", 0 } }) e.set(f.first, I(f.second));
	e.set("block", S("nordic_ores:drill_controller_3"));
	e.set("item", S(""));
	r.mm.set_players({ ModPlayer{ 1, b.cx + 0.5, double(b.cy), b.cz - 1.5 } });
	r.mm.dispatch("block_used", e);
	const std::string lang = slurp(ROOT + "/addons/nordic_ores/src/lang/nb.json");
	int windows = 0;
	std::string shown;
	const std::function<void(const ModValue &)> keys = [&](const ModValue &v) {
		for (const ModValue &x : v.items()) keys(x);
		for (const auto &kv : v.entries()) {
			const std::string &t = kv.second.as_string();
			if (kv.first == "text") shown += t + " ";
			if (kv.first == "text" && t.rfind("nordic_ores", 0) == 0) CHECK_MSG(has(lang, "\"" + t + "\":"), "mangler " + t);
			keys(kv.second);
		}
	};
	for (const ModAction &a : r.mm.take_actions())
		if (a.args.find("widgets")) windows++, keys(a.args);
	CHECK_MSG(windows == 1 && has(shown, "drill.reason.empty"), shown);

	std::printf("  for sakte aksel, og hologrammet blir stående\n");
	const Built c = build(r, 3, fx - 16, fz, "drill_test:slow"); // 60 rpm, and tier 3 needs 200
	r.seconds(5);
	const auto open = [&](const Built &m, const std::string &block) {
		r.mm.set_players({ ModPlayer{ 1, m.cx + 0.5, double(m.cy), m.cz - 1.5 } });
		ModValue u = ModValue::map();
		for (const auto &f : { std::make_pair("x", m.cx), { "y", m.cy }, { "z", m.cz }, { "player", 1 }, { "frame", 0 } }) u.set(f.first, I(f.second));
		u.set("block", S(block));
		u.set("item", S(""));
		r.mm.dispatch("block_used", u);
	};
	int up = 0; // 1 = a hologram is shown
	const auto look_at_ui = [&]() {
		shown.clear();
		for (const ModAction &a : r.mm.take_actions()) {
			if (a.args.find("widgets")) keys(a.args);
			const std::string kind = a.args.get_string("type") + a.key;
			if (has(kind, "ghost_set")) up = 1;
			if (has(kind, "ghost_remove")) up = 0;
		}
	};
	r.mm.take_actions();
	open(c, "nordic_ores:drill_controller_3");
	look_at_ui();
	CHECK_MSG(has(shown, "machine.slow") && !has(shown, "state.unpowered"), shown);

	const auto ui = [&](const char *event, const char *button) {
		ModValue u = ModValue::map();
		u.set("player", I(1));
		u.set("window", S("drill"));
		u.set("button", S(button));
		u.set("values", ModValue::map());
		r.mm.dispatch(event, u);
	};
	r.put(c.cx - 2, c.cy + 4, c.cz, "air"); // a frame of the top is missing
	r.seconds(1);
	open(c, "nordic_ores:drill_controller_3");
	ui("ui_action", "preview");
	look_at_ui();
	CHECK_MSG(up == 1 && has(shown, "machine.hide_preview"), shown);
	ui("ui_closed", "");
	r.seconds(60);
	look_at_ui();
	CHECK_MSG(up == 1, "hologrammet forsvant med vinduet");
	r.put(c.cx - 2, c.cy + 4, c.cz, "nordic_ores:machine_frame");
	r.seconds(2);
	look_at_ui();
	CHECK_MSG(up == 0, "hologrammet står etter at tårnet er bygd");
	r.put(c.cx - 2, c.cy + 4, c.cz, "air");
	r.seconds(1);
	open(c, "nordic_ores:drill_controller_3");
	ui("ui_action", "preview");
	look_at_ui();
	CHECK(up == 1);
	ui("ui_action", "preview"); // the same button hides it
	look_at_ui();
	CHECK_MSG(up == 0 && !has(shown, "hide_preview"), shown);
}

int main(int argc, char **argv) {
	if (argc < 3) return std::printf("bruk: drill_test <terranovix-checkout> <addon-repo>\n"), 2;
	CORE = argv[1], ROOT = argv[2];
	std::printf("== drill_test ==\n");
	test_row_lengths();
	test_rigs();
	if (!std::getenv("RIGS")) test_veins();
	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
