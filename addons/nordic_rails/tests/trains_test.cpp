// The trains of Nordic Rails in the real mod engine (no Godot): track, wagons, driving over joints and a switch, coupling, pick-up.
// Run: bash tests/kjor_tester.sh <terranovix-checkout>
#include "subgrid_util.h"
#include "core/mod/base/addon_data.h"

#include "core/mod/world/worldgen_resolve.h"

#include <filesystem>
#include <thread>
#include <unistd.h>

static ModValue xyz(double x, double y, double z) {
	ModValue v = ModValue::map();
	v.set("x", ModValue::number(x)), v.set("y", ModValue::number(y)), v.set("z", ModValue::number(z));
	return v;
}

struct Game {
	JobPool pool{ 2 };
	ModManager mm;
	ModPackage pkg;
	std::string saved; // the addon data of this world
	std::unique_ptr<BlockRegistry> registry;
	std::unique_ptr<WorldSet> set;
	std::unique_ptr<ServerModAccess> access;
	std::vector<std::string> said, errors;
	std::map<std::string, ModValue> fx; // what the players see now, by the addon's own id
	std::map<std::string, ModValue> hud;
	std::map<std::string, int> box; // what lies in the fuel box, wherever it stands
	ClientId viewer = 0;
	int plays = 0; // sounds played once: the whistle
	int who = 1; // the player who sits down and drives
	double worst_bogie = 0, worst_gap = 0, top = 0;

	Game(const std::string &src, bool logistics = false, bool power = false) {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) base.push_back(BASE_TERRAIN_BLOCK_NAMES[i]);
		base.push_back("base:glass"); // the big tank of Nordic Logistics can have glass walls
		mm.set_base_blocks(base);
		std::string err;
		CHECK_MSG(pkg.add_directory(src, err), err);
		pkg.mods[0].folder = "nordic_rails";
		ModFiles oil; // only its name: the fuel box takes its jerry cans when it is there
		oil.folder = "nordic_oil";
		oil.files.push_back({ "mod.json", R"({"id":"nordic_oil","api":"1.206","main":"main.lua","permissions":["entities.edit"]})" });
		oil.files.push_back({ "main.lua", R"(tnx.on("command", function(e) -- land that belongs to player 2
			if e.name == "area" then tnx.areas.create("player:2", { from = { x = e.x, y = 0, z = -20 }, to = { x = e.x + 20, y = 40, z = 20 }, protect = { "break" } }) end
		end))" });
		pkg.mods.push_back(oil);
		if (logistics) {
			for (const char *id : { "nordic_machines", "nordic_logistics" }) {
				CHECK_MSG(pkg.add_directory(src + "/../../" + id + "/src", err), err);
				pkg.mods.back().folder = id;
			}
			ModFiles drv; // looks into the tanks, and fills one
			drv.folder = "drv";
			drv.files.push_back({ "mod.json", R"({"id":"drv","api":"1.171","main":"main.lua","depends":["nordic_logistics"],"permissions":["world.edit"]})" });
			drv.files.push_back({ "main.lua", R"(tnx.on("command", function(e)
				if e.add then tnx.transport.insert(e.at, "tnx:water", e.add) end
				local c = tnx.transport.contents(e.at)
				tnx.players.message(1, string.format("%.2f", c and c.items["tnx:water"] or 0))
			end))" });
			pkg.mods.push_back(drv);
		}
		if (power) {
			for (const char *id : { "nordic_machines", "nordic_power" }) {
				CHECK_MSG(pkg.add_directory(src + "/../../" + id + "/src", err), err);
				pkg.mods.back().folder = id;
			}
			ModFiles gen; // 300 kW at 22 kV
			gen.folder = "gen";
			gen.files.push_back({ "mod.json", R"({"id":"gen","api":"1.206","main":"main.lua","permissions":["world.edit"]})" });
			gen.files.push_back({ "main.lua", R"(tnx.register_block({ id = "gen:source", color = "#ffffff" })
				tnx.register_grid_node({ block = "gen:source", resource = "tnx:power", role = "source", voltage = 22000, rate = 300000 })
				tnx.on("command", function(e)
					tnx.players.message(1, tostring(math.floor(tnx.grid.info(e.x, e.y, e.z).level)))
				end))" });
			pkg.mods.push_back(gen);
		}
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		std::vector<std::string> own;
		for (const ModValue &b : mm.content().blocks) own.push_back(b.get_string("id"));
		own.push_back("base:core_bedrock");
		for (const char *way : { "_rw", "_rn", "_re" }) own.push_back(std::string("nordic_rails:driver_seat") + way);
		for (const char *id : { "signal", "signal_red", "station", "train_computer" }) for (const char *way : { "_rw", "_rn", "_re" }) own.push_back(std::string("nordic_rails:") + id + way);
		registry = std::make_unique<BlockRegistry>(registry_with(own));
		for (const ModValue &b : mm.content().blocks) // the weight the game gives the block (the rest of the definition is not needed here)
			registry->edit(registry->find(b.get_string("id"))).density = float(b.get_number("density", -1));
		for (const char *id : { "base:water", "base:lava" }) {
			BlockType &f = registry->edit(registry->find(id));
			f.fluid_level = FLUID_LEVELS, f.shape = BlockShape::Fluid;
		}
		registry->edit(registry->find("base:core_bedrock")).unbreakable = true, registry->edit(registry->find("base:core_bedrock")).hardness = -1;
		set = std::make_unique<WorldSet>(*registry, pool);
		ServerConfig cfg = flat_config(*registry, "");
		std::vector<std::string> warnings;
		resolve_mod_worldgen(mm.content(), *registry, nullptr, cfg.terrain, warnings);
		set->add(0, cfg);
		set->enable_subgrids(cfg);
		set->set_fixed_dt(0.05);
		const ClientId cid = viewer = set->add_client(0);
		set->set_viewer(cid, 60, 12, 0, 6);
		settle(*set, pool, cid, 20);
		access = std::make_unique<ServerModAccess>(*set);
		mm.set_game_query([this](const ModValue &q) {
			ModValue a = ModValue::map();
			const std::string op = q.get_string("op"), item = q.get_string("item");
			if (op == "containers_list") { // the box, and nothing in a block that holds nothing
				std::string id;
				access->get_block({ int(q.get_int("x")), int(q.get_int("y")), int(q.get_int("z")), int(q.get_int("frame")) }, id);
				const bool holds = id == "nordic_rails:cargo_hatch" || id == "nordic_rails:fuel_box" || id == "nordic_rails:bore_tracks";
				a.set("ok", ModValue::boolean(holds));
				if (!holds) return a.set("reason", ModValue::string("no_container")), a;
				ModValue items = ModValue::map();
				for (const auto &kv : box) if (kv.second) items.set(kv.first, ModValue::integer(kv.second));
				return a.set("items", items), a;
			}
			int &have = box[item];
			a.set("ok", ModValue::boolean(true));
			if (op == "containers_count") return a.set("count", ModValue::integer(have)), a;
			if (op == "containers_insert") return have += int(q.get_number("count")), a.set("moved", ModValue::integer(q.get_int("count"))), a;
			const int n = std::min(have, int(q.get_number("count")));
			have -= n;
			return a.set("moved", ModValue::integer(n)), a;
		});
		// A folder of its own: the areas, chunk holds and entities of the world are saved beside the file.
		const std::filesystem::path dir = std::filesystem::temp_directory_path() / ("trains_test_" + std::to_string(getpid()));
		std::filesystem::remove_all(dir), std::filesystem::create_directories(dir);
		saved = (dir / "mods.json").string();
		mm.open_addon_data(saved);
		mm.start_world(4, access.get());
		set->set_listener(&mm);
		stand(20, 11, 3);
		look(0);
	}
	void look(double yaw, bool creative = true) {
		// The player as the game reports it: creative (nothing is paid, no fuel), with the track layer in the hand.
		ModValue state = ModValue::map(), all = ModValue::map(), me = ModValue::map(), held = ModValue::map();
		held.set("item", ModValue::string("nordic_rails:track_layer")), held.set("count", ModValue::integer(1));
		me.set("mode", ModValue::string(creative ? "creative" : "survival"));
		me.set("creative", ModValue::boolean(creative)), me.set("held", held);
		ModValue counts = ModValue::map();
		for (const char *id : { "frame_15", "tunnel_borer" }) counts.set(std::string("nordic_rails:") + id, ModValue::integer(1));
		me.set("counts", counts);
		me.set("yaw", ModValue::number(yaw)), me.set("pitch", ModValue::number(0));
		all.set("1", me), all.set("2", me), state.set("players", all);
		mm.set_game_state(state);
	}
	void stand(double x, double y, double z) { mm.set_players({ { 1, x, y, z, 0 }, { 2, x, y, z, 0 } }); }
	static std::string own_id(const ModAction &a) { return a.args.get_string("id").substr(std::string("nordic_rails:").size()); }
	void collect() {
		for (const ModAction &a : mm.take_actions())
			if (a.type == ModAction::Type::Message) said.push_back(a.key);
			else if (a.key == "fx_set") fx[own_id(a)] = *a.args.find("def");
			else if (a.key == "hud_set") hud[own_id(a)] = a.args;
			else if (a.key == "fx_play") plays++;
			else if (a.key == "fx_remove") fx.erase(own_id(a));
		for (const std::string &t : take_texts(mm))
			if (t.find("lua") != std::string::npos || t.find("error") != std::string::npos) errors.push_back(t);
	}
	bool told(const std::string &key) {
		collect();
		const bool yes = has(said, key);
		said.clear();
		return yes;
	}
	void run(double seconds) {
		for (int i = 0; i < int(seconds * 20); i++) {
			mm.tick(0.05);
			set->tick();
			watch();
		}
		collect();
	}
	const SubgridInfo &g(int f) { return *set->subgrid(f); }
	std::vector<int> cars() {
		std::vector<int> out;
		for (int f : set->subgrid_frames())
			if (g(f).tag == "nordic_rails:car") out.push_back(f);
		return out;
	}
	// The bogies stay under their mounts and coupled wagons keep their distance.
	virtual void watch() {
		for (int f : cars()) {
			top = std::max(top, std::hypot(g(f).vx, g(f).vz));
			for (const SubgridCoupler &c : g(f).couplers) {
				if (!c.other || !set->subgrid(c.other)) continue;
				double a[3], b[3];
				g(f).to_parent(c.x, c.y, c.z, a);
				for (const SubgridCoupler &o : g(c.other).couplers)
					if (o.name == c.other_name) g(c.other).to_parent(o.x, o.y, o.z, b);
				const double d = std::hypot(a[0] - b[0], a[2] - b[2]);
				if (c.kind == "bogie") worst_bogie = std::max(worst_bogie, d);
				else worst_gap = std::max(worst_gap, std::fabs(d - 1));
			}
		}
	}
	bool lay(double x1, double z1, double x2, double z2, double y2 = 11.01) {
		ModValue q = ModValue::map(), ans = ModValue::map();
		q.set("item", ModValue::string("nordic_rails:track_layer"));
		q.set("from", xyz(x1, 11.01, z1)), q.set("to", xyz(x2, y2, z2));
		q.set("radius", ModValue::number(32));
		ans.set("curve_place", q);
		std::string err;
		stand((x1 + x2) / 2, 11, (z1 + z2) / 2);
		const bool ok = mm.ui_answer(1, ans, err);
		run(0.1);
		return ok;
	}
	void use(const std::string &item, int x, int z) {
		ModValue e = xyz(x, 10, z);
		e.set("player", ModValue::integer(1)), e.set("item", ModValue::string("nordic_rails:" + item)), e.set("has_target", ModValue::boolean(true));
		mm.dispatch("item_used", e);
		run(0.5);
	}
	// A right click on a block aboard: the vehicle's own cells and `frame`.
	void click(int frame, int x, int y, int z, const std::string &block, const std::string &item = "") {
		ModValue e = xyz(x, y, z);
		e.set("player", ModValue::integer(who)), e.set("frame", ModValue::integer(frame)), e.set("has_target", ModValue::boolean(true));
		e.set("block", ModValue::string("nordic_rails:" + block)), e.set("item", ModValue::string(item.empty() ? "" : "nordic_rails:" + item));
		mm.dispatch("block_used", e);
		if (!item.empty()) mm.dispatch("item_used", e);
		run(item.empty() ? 0.1 : 0.5);
	}
	void seat(int car, int x, const std::string &way = "_re") {
		access->set_block({ x, 2, 2, car }, "nordic_rails:driver_seat" + way);
		run(0.2);
		click(car, x, 2, 2, "driver_seat" + way);
	}
	~Game() { mm.stop_world(), std::filesystem::remove_all(std::filesystem::path(saved).parent_path()); }
	// The world is closed and opened again: the Lua side starts from nothing but the saved data.
	void reopen() {
		mm.stop_world();
		mm.load(pkg);
		mm.open_addon_data(saved);
		mm.start_world(4, access.get());
	}
	void answer(const std::string &window, const std::string &button, const std::string &station = "", double wait = 5, const std::string &row = "") {
		ModValue a = ModValue::map(), v = ModValue::map();
		if (window == "auto") v.set("wait", ModValue::number(wait));
		if (!station.empty()) v.set(window == "auto" ? "station" : "name", ModValue::string(station));
		a.set("window", ModValue::string("nordic_rails:" + window)), a.set("button", ModValue::string(button)), a.set("values", v);
		if (!row.empty()) a.set("row", ModValue::string(row));
		std::string err;
		CHECK_MSG(mm.ui_answer(1, a, err), err);
	}
	void leave(int car, int x) { access->set_block({ x, 2, 2, car }, "base:air"); } // the seat is broken: the driver gets up
	void press(int forward, bool jump = false, int times = 1) {
		for (int i = 0; i < times * 2; i++) {
			ModValue e = ModValue::map();
			e.set("player", ModValue::integer(who)), e.set("forward", ModValue::integer(i % 2 ? 0 : forward)), e.set("jump", ModValue::boolean(i % 2 ? false : jump));
			mm.dispatch("seat_input", e);
		}
	}
	double rpm(int bogie) {
		const auto it = fx.find("w" + std::to_string(bogie));
		return it == fx.end() ? NAN : it->second.find("model")->items()[0].find("spin")->get_number("rpm");
	}
	int sounds(const std::string &id) {
		int n = 0;
		for (const auto &kv : fx) n += kv.second.get_string("sound", "") == "nordic_rails:" + id;
		return n;
	}
	double speed(int f) { return std::hypot(g(f).vx, g(f).vz); }
};

// A closed oval: three long wagons run round it at full speed without stopping at the seams or catching their own tail.
static void test_loop(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 60.5, 0.5));
	CHECK(t.lay(60.5, 0.5, 50.5, 64.5));
	CHECK(t.lay(50.5, 64.5, 0.5, 64.5));
	CHECK(t.lay(0.5, 64.5, 0.5, 0.5));
	CHECK_MSG(t.set->curve_ids().size() == 4, all(t.said));
	// Sneak + right click with the track layer lifts the track (`sneak_use`): the game then sends item_used for it.
	CHECK(t.lay(0.5, 30.5, 40.5, 30.5));
	t.stand(20, 11, 30);
	t.use("track_layer", 20, 30);
	CHECK_MSG(t.set->curve_ids().size() == 4, std::to_string(t.set->curve_ids().size()) + all(t.said));
	t.stand(40, 11, 3);
	t.use("frame_15", 45, 1);
	t.use("frame_15", 29, 1);
	t.use("frame_15", 13, 1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 3, all(t.said));
	if (cars.size() != 3) return;
	for (int i : { 0, 1 }) {
		t.click(cars[i], 0, 1, 2, "coupler");
		CHECK_MSG(t.told("nordic_rails.couple.on"), all(t.said));
	}
	for (int x : { 50, 40, 34, 24 }) t.use("drive_bogie", x, 2);
	t.access->set_block({ 3, 6, 2, cars[0] }, "nordic_rails:exhaust"); // on the roof
	t.seat(cars[0], 12);
	t.run(1);
	const std::string pipe = "s" + std::to_string(cars[0]) + "_1";
	CHECK_MSG(t.fx.count(pipe) && t.fx[pipe].get_string("effect", "") == "smoke_thin", "idle: " + std::to_string(t.fx.size()));
	CHECK(t.sounds("engine") == 1 && t.sounds("rolling") == 0);
	t.worst_bogie = t.worst_gap = t.top = 0;
	t.press(1, false, 5);
	t.run(20);
	double slowest = 100, longest = 0, x = t.g(cars[2]).pose.x, z = t.g(cars[2]).pose.z;
	const auto from = std::chrono::steady_clock::now();
	for (int i = 0; i < 1200; i++) {
		t.run(0.05);
		slowest = std::min(slowest, t.speed(cars[0]));
		longest = std::max(longest, std::hypot(t.g(cars[2]).pose.x - x, t.g(cars[2]).pose.z - z));
		x = t.g(cars[2]).pose.x, z = t.g(cars[2]).pose.z;
	}
	const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - from).count() / 1200;
	std::printf("oval: slowest %.1f, top %.1f, bogie %.3f, gap %.3f, longest step %.3f, %.2f ms per tick\n", slowest, t.top, t.worst_bogie, t.worst_gap, longest, ms);
	CHECK(slowest > 18 && longest < 1.2 && t.worst_bogie < 0.5 && t.worst_gap < 0.6);
	int bogies = 0;
	for (const auto &kv : t.fx) {
		if (kv.first[0] != 'w') continue;
		bogies++;
		CHECK_MSG(near(t.rpm(std::stoi(kv.first.substr(1))), -480, 1), kv.first + " " + std::to_string(t.rpm(std::stoi(kv.first.substr(1)))));
	}
	CHECK_MSG(bogies == 6 && t.fx[pipe].get_string("effect", "") == "smoke", std::to_string(bogies));
	CHECK_MSG(t.sounds("engine") == 1 && t.sounds("rolling") == 2, std::to_string(t.sounds("rolling")));
	t.press(0, true);
	t.run(12);
	CHECK(t.speed(cars[0]) == 0);
	t.leave(cars[0], 12);
	t.run(2);
	CHECK_MSG(t.fx.size() == 6 && t.sounds("engine") + t.sounds("rolling") == 0, std::to_string(t.fx.size())); // the wheels stay, and stand still
	for (const auto &kv : t.fx) CHECK(t.rpm(std::stoi(kv.first.substr(1))) == 0);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Uphill on a ramp of blocks, a wagon that faces the other way, and a wall beside the track.
static void test_hits(const char *src) {
	Game t(src);
	for (int x = 0; x < 61; x++)
		for (int z = -3; z <= 3; z++)
			for (int y = 11; y < int(std::floor(11.001 + 5.0 * std::max(x - 0.5, 0.0) / 60)); y++) t.access->set_block({ x, y, z, 0 }, "base:stone");
	t.run(0.2);
	CHECK(t.lay(-39.5, 0.5, 0.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 60.5, 0.5, 16.01));
	t.stand(-25, 11, 3);
	t.use("frame_15", -27, 1);
	t.look(1.5708); // towards -x: this wagon stands the other way round
	t.stand(12, 11, 4);
	t.use("frame_11", 9, 1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 2, all(t.said));
	if (cars.size() != 2) return;
	const int loco = cars[0], wagon = cars[1];
	CHECK_MSG(near(std::fabs(t.g(wagon).pose.yaw), 180, 1), std::to_string(t.g(wagon).pose.yaw));
	t.stand(-25, 11, 3);
	t.use("drive_bogie", -22, 2);
	t.use("drive_bogie", -32, 2);
	t.seat(loco, 12);
	t.press(1);
	t.run(20);
	CHECK_MSG(t.told("nordic_rails.couple.on"), std::to_string(t.g(loco).pose.x) + " " + std::to_string(t.g(wagon).pose.x));
	t.worst_bogie = t.worst_gap = t.top = 0;
	t.press(1, false, 3);
	t.run(20);
	std::printf("uphill: loco x %.2f y %.2f, wagon x %.2f yaw %.1f, top %.1f, bogie %.3f, gap %.3f\n", t.g(loco).pose.x, t.g(loco).pose.y, t.g(wagon).pose.x, t.g(wagon).pose.yaw, t.top, t.worst_bogie, t.worst_gap);
	CHECK(t.g(wagon).pose.x > 50 && t.speed(loco) == 0 && near(std::fabs(t.g(wagon).pose.yaw), 180, 1));
	CHECK(t.worst_bogie < 0.35 && t.worst_gap < 0.35);
	// A wall that reaches 2 blocks from the middle of the track stops it on the way down; at 3 it does not.
	for (int y = 11; y < 16; y++) t.access->set_block({ -10, y, 3, 0 }, "base:stone"), t.access->set_block({ -20, y, 2, 0 }, "base:stone");
	t.press(-1, false, 2);
	t.run(30);
	std::printf("wall: loco x %.2f, rear end x %.2f\n", t.g(loco).pose.x, t.g(loco).pose.x - 7.5);
	CHECK(t.speed(loco) == 0 && t.g(loco).pose.x - 7.5 > -19.1 && t.g(loco).pose.x - 7.5 < -18);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Punkt 676: snow on the track: a wagon can be put down on it, and the train plows it away instead of stopping.
static void test_snow(const char *src) {
	Game t(src);
	CHECK(t.lay(-39.5, 0.5, 60.5, 0.5));
	const auto snow = [&](int x, int z) { t.access->set_block({ x, 11, z, 0 }, "base:snow"); };
	const auto at = [&](int x, int y, int z) { std::string id; t.access->get_block({ x, y, z, 0 }, id); return id; };
	for (int x = -34; x < -20; x++) snow(x, 0), snow(x, 2);
	for (int x = 0; x < 30; x++) snow(x, -2), snow(x, 0), snow(x, 2), snow(x, 6);
	t.run(0.2);
	t.stand(-25, 11, 4);
	t.use("frame_15", -27, 1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 1, all(t.said));
	if (cars.size() != 1) return;
	t.use("drive_bogie", -22, 2);
	t.use("drive_bogie", -32, 2);
	t.seat(cars[0], 12);
	t.press(1, false, 3);
	t.run(20);
	std::printf("snow: loco x %.2f\n", t.g(cars[0]).pose.x);
	CHECK(t.g(cars[0]).pose.x > 40);
	for (int x = 0; x < 30; x++)
		for (int z : { -2, 0, 2 }) CHECK_MSG(at(x, 11, z) == "base:air", std::to_string(x) + " " + std::to_string(z) + " " + at(x, 11, z));
	CHECK(at(15, 11, 6) == "base:snow"); // beside the train: left alone
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Heavy snow on a long stretch, and more of it laid while the train is moving: right in front of it, and further on where it
// has already looked. It never gets stuck, and the queue of snow to take away is emptied.
// Punkt 693: something on the track: the game says so, and a second click digs it away and puts the wagon down. Plants, litter and the
// ground one block up beside the track are not in the way (punkt 692).
static void test_force(const char *src) {
	Game t(src);
	CHECK(t.lay(-39.5, 0.5, 60.5, 0.5));
	const auto at = [&](int x, int y, int z) { std::string id; t.access->get_block({ x, y, z, 0 }, id); return id; };
	for (int x = -36; x < -18; x++) t.access->set_block({ x, 11, 2, 0 }, "base:stone"), t.access->set_block({ x, 11, -2, 0 }, "base:stone"); // a bank
	t.run(0.2);
	t.access->set_block({ -27, 12, 0, 0 }, "base:stone"); // and a rock on the track
	t.run(0.2);
	t.stand(-25, 11, 4);
	t.use("frame_15", -27, 1);
	CHECK_MSG(t.cars().empty(), "placed into a rock");
	CHECK(t.told("nordic_rails.car.blocked_force"));
	CHECK(at(-27, 12, 0) == "base:stone");
	t.use("frame_15", -27, 1);
	t.run(1);
	CHECK_MSG(t.cars().size() == 1, all(t.said));
	CHECK_MSG(at(-27, 12, 0) == "base:air", at(-27, 12, 0));
	CHECK(at(-27, 11, 2) == "base:stone"); // the bank beside the track is left alone
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// A wagon goes into a north-south tunnel under a high mountain: there is room for it only along the track.
static void test_tunnel(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, -39.5, 0.5, 39.5));
	for (int z = -20; z <= 20; z++)
		for (int x = -8; x <= 8; x++)
			for (int y = 11; y < 51; y++)
				if (x < -2 || x > 2 || y >= 18) t.access->set_block({ x, y, z, 0 }, "base:stone");
	t.run(0.2);
	t.stand(1, 11, 4);
	t.use("frame_15", 0, 1);
	t.run(1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 1, all(t.said));
	if (cars.size() != 1) return;
	CHECK_MSG(near(t.g(cars[0]).pose.x, 0.5, 0.1) && t.g(cars[0]).pose.y < 13, std::to_string(t.g(cars[0]).pose.x) + " " + std::to_string(t.g(cars[0]).pose.y));
	int bogies = 0;
	for (const SubgridCoupler &c : t.g(cars[0]).couplers) bogies += c.kind == "bogie" && c.other;
	CHECK_MSG(bogies == 2, std::to_string(bogies));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

static void test_snowfall(const char *src) {
	Game t(src);
	CHECK(t.lay(-60.5, 0.5, 20.5, 0.5));
	CHECK(t.lay(20.5, 0.5, 100.5, 0.5));
	const auto snow = [&](int x) { for (int z = -3; z <= 3; z++) t.access->set_block({ x, 11, z, 0 }, "base:snow"); };
	for (int x = -20; x < 90; x += 3) snow(x);
	t.run(0.2);
	t.stand(-45, 11, 4);
	t.use("frame_15", -47, 1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 1, all(t.said));
	if (cars.size() != 1) return;
	t.use("drive_bogie", -42, 2);
	t.use("drive_bogie", -52, 2);
	t.seat(cars[0], 12);
	t.press(1, false, 5);
	t.run(7); // about x 3, at 14 blocks a second
	const int front = int(std::floor(t.g(cars[0]).pose.x + 7.5));
	CHECK_MSG(t.speed(cars[0]) > 8 && front < 40, std::to_string(front));
	for (int x : { front + 8, front + 30 }) snow(x), snow(x + 1);
	double slowest = 100;
	for (int i = 0; i < 40; i++) t.run(0.1), slowest = std::min(slowest, t.speed(cars[0]));
	CHECK_MSG(slowest > 8, std::to_string(slowest));
	t.run(12);
	std::printf("snowfall: loco x %.2f, slowest %.1f\n", t.g(cars[0]).pose.x, slowest);
	CHECK(t.g(cars[0]).pose.x > 90);
	for (int x = 0; x < 90; x++)
		for (int z = -2; z <= 2; z++) {
			std::string id;
			t.access->get_block({ x, 11, z, 0 }, id);
			CHECK_MSG(id == "base:air", std::to_string(x) + " " + std::to_string(z) + " " + id);
		}
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Every pair of lengths, with the standing wagon either way round, couples by itself when the train meets it from either side.
static void test_meet(const char *src) {
	for (int n : { 7, 11, 15 }) for (int m : { 7, 11, 15 }) for (int turned : { 0, 1 }) for (int way : { 1, -1 }) for (int roll : { 0, 1 }) {
		const std::string what = std::to_string(n) + " meets " + (turned ? "turned " : "") + std::to_string(m) + (way > 0 ? " forwards" : " backwards") + (roll ? ", rolling" : "");
		Game t(src);
		t.look(-1.5708);
		CHECK(t.lay(-49.5, 0.5, 50.5, 0.5));
		t.stand(0, 11, 3);
		t.use("frame_" + std::to_string(n), 0, 1);
		if (turned) t.look(1.5708);
		t.use("frame_" + std::to_string(m), way * 25, 1);
		const std::vector<int> cars = t.cars();
		CHECK_MSG(cars.size() == 2, what);
		if (cars.size() != 2) continue;
		const bool faces_back = std::fabs(t.g(cars[1]).pose.yaw) > 90;
		CHECK_MSG(faces_back == bool(turned), what + ": yaw " + std::to_string(t.g(cars[1]).pose.yaw));
		t.use("drive_bogie", n == 7 ? 2 : n == 11 ? 3 : 5, 1);
		t.seat(cars[0], n - 2);
		t.press(way);
		for (int i = 0; roll && i < 300 && std::fabs(t.g(cars[0]).pose.x - t.g(cars[1]).pose.x) - (n + m) / 2.0 > 3; i++) t.run(0.05);
		if (roll) t.press(-way); // no power any more: it rolls the last 3 blocks
		t.run(25);
		CHECK_MSG(t.told("nordic_rails.couple.on"), what + ": " + std::to_string(t.g(cars[0]).pose.x) + " " + std::to_string(t.g(cars[1]).pose.x));
	}
}

// Wagons on tracks in every direction: 11 long along the track with the nose where the player looks, and they drive that way.
static void test_directions(const char *src) {
	const double way[5][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.6, 0.8 } };
	for (int n : { 7, 11, 15 }) for (const auto &to : way) {
		const std::string what = std::to_string(n) + " long towards " + std::to_string(to[0]) + ", " + std::to_string(to[1]);
		const int axle = n == 7 ? 2 : n == 11 ? 3 : 5;
		Game t(src);
		t.look(std::atan2(-to[0], -to[1])); // the track starts along an axis and then turns towards the point
		CHECK_MSG(t.lay(20.5, 0.5, 20.5 + std::round(60 * to[0]), 0.5 + std::round(60 * to[1])), all(t.said));
		double q[3], w3[3];
		const auto &geom = t.set->curve(t.set->curve_ids()[0])->geom;
		geom.at(geom.length / 2, q, w3);
		const double w[2] = { w3[0], w3[2] };
		const int cx = int(std::floor(q[0])), cz = int(std::floor(q[2]));
		t.stand(cx, 11, cz);
		t.use("frame_" + std::to_string(n), cx, cz);
		const std::vector<int> cars = t.cars();
		CHECK_MSG(cars.size() == 1, all(t.said));
		if (cars.size() != 1) continue;
		const SubgridInfo &c = t.g(cars[0]);
		double nose[3], tail[3];
		c.to_parent(n, 0, 2.5, nose), c.to_parent(0, 0, 2.5, tail);
		const double ahead = ((nose[0] - tail[0]) * w[0] + (nose[2] - tail[2]) * w[1]) / n;
		CHECK_MSG(c.sx == n && c.sz == 5 && ahead > 0.9, std::to_string(c.sx) + "x" + std::to_string(c.sz) + " " + std::to_string(ahead));
		CHECK(near(c.pose.y, 11.3, 0.01));
		// The bogies stand under the wagon, not where they were set out.
		for (const SubgridCoupler &k : c.couplers) {
			if (k.kind != "bogie") continue;
			CHECK_MSG(k.other, what + ": loose bogie");
			if (!k.other) continue;
			double at[3];
			c.to_parent(k.x, k.y, k.z, at);
			const double d = std::hypot(at[0] - t.g(k.other).pose.x, at[2] - t.g(k.other).pose.z);
			CHECK(c.collide && t.g(k.other).collide);
			CHECK_MSG(d < 0.35, what + ": bogie " + std::to_string(d) + " away");
		}
		t.use("drive_bogie", int(std::floor(c.pose.x + axle * w[0])), int(std::floor(c.pose.z + axle * w[1])));
		t.seat(cars[0], n - 2);
		const double x0 = c.pose.x, z0 = c.pose.z;
		t.press(1);
		t.run(5);
		CHECK_MSG((c.pose.x - x0) * w[0] + (c.pose.z - z0) * w[1] > 8, std::to_string(c.pose.x - x0) + " " + std::to_string(c.pose.z - z0));
		// A second cab that faces the rear: forwards is then towards the rear.
		t.press(0, true);
		t.leave(cars[0], n - 2);
		t.run(5);
		const double x1 = c.pose.x, z1 = c.pose.z;
		t.seat(cars[0], 1, "_rw");
		t.press(1);
		t.run(3);
		CHECK_MSG((c.pose.x - x1) * w[0] + (c.pose.z - z1) * w[1] < -4, std::to_string(c.pose.x - x1) + " " + std::to_string(c.pose.z - z1));
		CHECK_MSG(t.worst_bogie < 0.35, std::to_string(t.worst_bogie));
		CHECK_MSG(t.errors.empty(), all(t.errors));
	}
}

// Weight, tractive effort and fuel: a loaded wagon starts and brakes slower, one drive bogie can't lift it up 1:12, two can,
// and in survival the train runs on what lies in the fuel box.
static void test_load(const char *src) {
	Game t(src);
	for (int x = 0; x < 61; x++)
		for (int z = -3; z <= 3; z++)
			for (int y = 11; y < int(std::floor(11.001 + 5.0 * std::max(x - 0.5, 0.0) / 60)); y++) t.access->set_block({ x, y, z, 0 }, "base:stone");
	t.run(0.2);
	CHECK(t.lay(-119.5, 0.5, -60.5, 0.5));
	CHECK(t.lay(-60.5, 0.5, 0.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 60.5, 0.5, 16.01));
	t.stand(-70, 11, 3);
	t.use("frame_15", -70, 1);
	t.use("frame_15", -86, 1);
	const std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 2, all(t.said));
	if (cars.size() != 2) return;
	const int loco = cars[0], wagon = cars[1];
	t.click(loco, 0, 1, 2, "coupler");
	CHECK(t.told("nordic_rails.couple.on"));
	t.use("drive_bogie", -65, 2);
	const auto tons = [&] {
		const ModValue *a = t.hud["load"].find("args");
		return a ? a->get_number("tons") : 0;
	};
	const auto note = [&] { return t.hud["speed"].get_string("text"); };
	const auto start = [&] { // the speed after 6 seconds of full power, and the way it takes to stop
		const double from = t.g(loco).pose.x;
		t.press(1, false, 5);
		t.run(6);
		const double v = t.speed(loco), x = t.g(loco).pose.x;
		t.press(0, true);
		t.run(25);
		CHECK(t.speed(loco) == 0);
		std::printf("load: %.0f t, %.1f blocks/s after 6 s, stops in %.1f, x %.1f to %.1f\n", tons(), v, t.g(loco).pose.x - x, from, t.g(loco).pose.x);
		return std::pair<double, double>(v, (t.g(loco).pose.x - x) / (v * v));
	};
	t.seat(loco, 12);
	const double empty = tons();
	CHECK_MSG(empty > 40 && empty < 80, std::to_string(empty) + all(t.errors) + all(t.said));
	const auto light = start();
	t.press(-1, false, 2);
	t.run(25);
	// What lies in the chests weighs too: 54 stacks of stone in a hatch.
	t.access->set_block({ 7, 2, 4, wagon }, "nordic_rails:cargo_hatch");
	t.box["base:stone"] = 54 * 64;
	t.run(0.5);
	start();
	CHECK_MSG(near(tons(), empty + 17.5, 1.1), std::to_string(tons()));
	t.box.clear();
	t.access->set_block({ 7, 2, 4, wagon }, "base:air");
	t.press(-1, false, 2);
	t.run(25);
	for (int x = 1; x < 14; x++) for (int y = 2; y < 6; y++) for (int z = 0; z < 4; z++) t.access->set_block({ x, y, z, wagon }, "base:stone");
	t.run(0.5);
	const auto heavy = start();
	CHECK_MSG(near(tons(), empty + 312, 2), std::to_string(tons()));
	CHECK(heavy.first < 0.6 * light.first && heavy.second > 1.3 * light.second);
	// Up the slope: too heavy for one drive bogie, and the driver is told until the next key.
	t.press(1, false, 2);
	t.run(60);
	std::printf("load: one drive bogie stands at x %.1f, %s\n", t.g(loco).pose.x, note().c_str());
	const double stuck = t.g(loco).pose.x; // it ran at the hill, so it comes some way up; from there it can't start again
	t.press(1, false, 5);
	t.run(5);
	CHECK_MSG(t.speed(loco) == 0 && stuck < 52 && t.g(loco).pose.x - stuck < 0.1 && note() == "nordic_rails.hud.too_heavy", note());
	for (const SubgridCoupler &c : std::vector<SubgridCoupler>(t.g(loco).couplers))
		if (c.name == "b2") t.click(c.other, 0, 0, 0, "bogie_wheel_l", "drive_bogie");
	t.press(1, false, 2);
	t.run(60);
	std::printf("load: two stand at x %.1f, %s\n", t.g(loco).pose.x, note().c_str());
	CHECK(t.g(loco).pose.x > 52);
	// Survival: nothing in the box, then two pieces of coal.
	t.look(0, false);
	t.press(-1);
	t.run(2);
	CHECK_MSG(t.speed(loco) == 0 && note() == "nordic_rails.hud.no_fuel", note());
	t.access->set_block({ 2, 2, 2, loco }, "nordic_rails:fuel_box");
	t.box["base:coal"] = 2;
	t.run(0.2);
	const double x0 = t.g(loco).pose.x;
	t.press(-1);
	t.run(5);
	CHECK_MSG(t.box["base:coal"] == 1 && t.g(loco).pose.x < x0 - 5, std::to_string(t.box["base:coal"]));
	CHECK(t.hud["load"].get_string("text") == "nordic_rails.hud.load");
	for (int i = 0; i < 8; i++) {
		t.press(i % 2 ? -1 : 1, false, 5);
		t.run(40);
	}
	CHECK_MSG(t.box["base:coal"] == 0 && note() == "nordic_rails.hud.no_fuel", std::to_string(t.box["base:coal"]) + " " + note() + " " + std::to_string(t.g(loco).pose.x));
	// A jerry can from Nordic Oil, and the empty one stays in the box.
	t.box["nordic_oil:jerry_can_nordic_oil_diesel"] = 1;
	t.run(0.2);
	t.press(-1); // the train stands at the end of the track: the other way
	t.run(5);
	CHECK_MSG(t.box["nordic_oil:jerry_can_nordic_oil_diesel"] == 0 && t.box["nordic_oil:jerry_can"] == 1, note());
	// The rest of the can is still there when the world is opened again, and is saved once more.
	for (int i = 0; i < 2; i++) {
		t.mm.stop_world(), t.mm.open_addon_data(t.saved);
		const ModValue burning = t.mm.addon_data().get("nordic_rails", "fire");
		CHECK_MSG(burning.entries().size() == 1 && burning.entries()[0].second.as_number() > 6000, std::to_string(burning.entries().size()));
		t.mm.start_world(4, t.access.get()), t.set->set_listener(&t.mm), t.run(1);
	}
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Signals: red in front of a wagon, green when it is gone, and two trains that meet on a single track never share the stretch.
static void test_signals(const char *src) {
	Game t(src);
	CHECK(t.lay(-119.5, 0.5, 0.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 120.5, 0.5));
	const auto signal = [&](int x, bool east) { t.access->set_block({ x, 11, east ? 4 : -4, 0 }, std::string("nordic_rails:signal") + (east ? "_rw" : "_re")); };
	const auto lamp = [&](int x, bool east) {
		std::string b;
		t.access->get_block({ x, 11, east ? 4 : -4, 0 }, b);
		return b.find("signal_red") != std::string::npos ? "red" : b.find("signal") != std::string::npos ? "green" : "none";
	};
	signal(-40, true), signal(40, true);
	t.run(0.5);
	t.stand(80, 11, 3);
	t.use("frame_7", 80, 1);
	CHECK_MSG(lamp(-40, true) == std::string("green") && lamp(40, true) == std::string("red"), lamp(-40, true) + std::string(" ") + lamp(40, true));
	t.stand(-100, 11, 3);
	t.use("frame_11", -100, 1);
	const int a = t.cars()[1];
	t.use("drive_bogie", -97, 2);
	t.seat(a, 8);
	t.press(1, false, 5);
	t.run(30);
	std::printf("signals: front stands at x %.2f\n", t.g(a).pose.x + 5.5);
	CHECK(t.speed(a) == 0 && near(t.g(a).pose.x + 5.5, 39.5, 0.4));
	CHECK(t.hud["speed"].get_string("text") == "nordic_rails.hud.red" && lamp(-40, true) == std::string("red"));
	t.stand(80, 11, 3);
	t.use("track_layer", 80, 0);
	t.run(1);
	for (int x = 70; x < 95; x++) for (int y = 11; y < 18; y++) for (int z = -3; z < 4; z++) {
		std::string left;
		t.access->get_block({ x, y, z, 0 }, left);
		CHECK_MSG(left == "base:air", "the wagon left " + left);
	}
	CHECK_MSG(t.cars().size() == 1 && lamp(40, true) == std::string("green"), lamp(40, true));
	t.press(1);
	t.run(4);
	CHECK(t.g(a).pose.x + 5.5 > 42 && lamp(40, true) == std::string("red"));
	t.press(0, true);
	t.run(4);
	t.press(-1, false, 2);
	t.run(50);
	CHECK(lamp(40, true) == std::string("green") && t.g(a).pose.x < -100);
	// Two trains against each other, each with a green signal in front.
	signal(100, false), signal(-60, false);
	t.stand(114, 11, 3);
	t.look(1.5708);
	t.use("frame_7", 116, 1);
	const int b = t.cars()[1];
	t.use("drive_bogie", 114, 2);
	CHECK_MSG(lamp(-40, true) == std::string("green") && lamp(100, false) == std::string("green"), lamp(-40, true) + std::string(" ") + lamp(100, false));
	t.press(1, false, 5);
	t.collect();
	const int before = t.plays;
	ModValue key = ModValue::map();
	key.set("key", ModValue::string("nordic_rails:whistle"));
	std::string wrong;
	CHECK_MSG(t.mm.ui_answer(1, key, wrong), wrong);
	t.run(0.1);
	CHECK(t.plays == before + 1);
	t.who = 2;
	t.seat(b, 5);
	t.press(1, false, 5);
	bool both = false;
	for (int i = 0; i < 1200; i++) {
		t.run(0.05);
		both = both || (t.g(a).pose.x + 5.5 > -40 && t.g(b).pose.x - 3.5 < 100);
	}
	std::printf("signals: a at x %.2f, b at x %.2f, %s, %s\n", t.g(a).pose.x, t.g(b).pose.x, t.hud["speed"].get_string("text").c_str(), all(t.said).c_str());
	CHECK(!both && (t.g(a).pose.x + 5.5 > -39 || t.g(b).pose.x - 3.5 < 99));
	// The signal is dug up.
	t.access->set_block({ 40, 11, 4, 0 }, "base:air");
	t.run(0.5);
	CHECK(lamp(40, true) == std::string("none"));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// With Nordic Logistics: water goes from the ramp through the hatch into the tank behind it, and back out at an unloading ramp.
static void test_fluid(const char *src) {
	Game t(src, true);
	CHECK(t.lay(-49.5, 0.5, 50.5, 0.5));
	t.stand(0, 11, 3);
	t.use("frame_7", 0, 1);
	const int car = t.cars()[0]; // x -3..4, z -2..3, the floor of the cargo at y 12.3
	const auto tank = [&](BlockPos p, double add) {
		ModValue e = ModValue::map(), at = xyz(p.x, p.y, p.z);
		at.set("frame", ModValue::integer(p.frame)), e.set("at", at);
		if (add > 0) e.set("add", ModValue::number(add));
		t.collect(), t.said.clear();
		e.set("name", ModValue::string("tank")), t.mm.dispatch("command", e);
		t.collect();
		return t.said.empty() ? -1 : std::atof(t.said.back().c_str());
	};
	const BlockPos hatch{ 3, 2, 4, car }, inside{ 3, 2, 3, car }, ramp{ 0, 13, 3, 0 };
	t.access->set_block(hatch, "nordic_rails:fluid_hatch");
	t.access->set_block(inside, "nordic_logistics:tank");
	t.access->set_block(ramp, "nordic_rails:fluid_loader");
	t.run(2);
	CHECK(near(tank(ramp, 10), 10, 0.01));
	t.run(15);
	std::printf("fluid: ramp %.2f, hatch %.2f, tank %.2f\n", tank(ramp, 0), tank(hatch, 0), tank(inside, 0));
	CHECK(tank(inside, 0) > 9 && near(tank(ramp, 0) + tank(hatch, 0) + tank(inside, 0), 10, 0.01));
	const auto tons = [&] { // as the driver reads it
		t.seat(car, 1);
		const double out = t.hud["load"].find("args")->get_number("tons");
		t.leave(car, 1);
		t.run(1);
		return out;
	};
	const double full = tons();
	t.access->set_block(ramp, "base:air");
	t.run(0.5);
	t.access->set_block(ramp, "nordic_rails:fluid_unloader");
	t.run(15);
	std::printf("fluid: ramp %.2f, hatch %.2f, tank %.2f\n", tank(ramp, 0), tank(hatch, 0), tank(inside, 0));
	CHECK(tank(ramp, 0) > 9 && near(tank(ramp, 0) + tank(hatch, 0) + tank(inside, 0), 10, 0.01));
	const double empty = tons();
	CHECK_MSG(near(full - empty, 9.5, 1.6), std::to_string(full) + " " + std::to_string(empty)); // a tonne per m3 of water
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Power in the rails: a train with an electric motor stands without it, the cabinet fills from the grid, and the train empties it.
static void test_electric(const char *src) {
	Game t(src, false, true);
	CHECK(t.lay(-119.5, 0.5, 0.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 100.5, 0.5));
	CHECK(t.lay(100.5, 0.5, 200.5, 0.5));
	const BlockPos cab{ -100, 12, 5, 0 };
	const auto level = [&] {
		t.collect(), t.said.clear();
		ModValue at = ModValue::map();
		at.set("x", ModValue::integer(cab.x)), at.set("y", ModValue::integer(cab.y)), at.set("z", ModValue::integer(cab.z));
		at.set("name", ModValue::string("level")), t.mm.dispatch("command", at);
		t.collect();
		return t.said.empty() ? -1.0 : std::stod(t.said.back());
	};
	t.access->set_block(cab, "nordic_rails:feeder_cabinet");
	t.access->set_block({ -100, 13, 5, 0 }, "nordic_power:line_terminal_22000");
	t.access->set_block({ -101, 13, 5, 0 }, "gen:source");
	for (int x = -101; x <= -99; x++) for (int y = 11; y <= 12; y++) for (int z = 4; z <= 5; z++)
		if ((x != -100 || y != 12 || z != 5) && (x != -99 || y != 11 || z != 4)) t.access->set_block({ x, y, z, 0 }, "nordic_rails:feeder_housing");
	t.stand(-80, 11, 3);
	t.use("frame_11", -80, 1);
	const int car = t.cars()[0];
	t.use("drive_bogie", -77, 2);
	t.access->set_block({ 5, 2, 2, car }, "nordic_rails:electric_motor");
	t.look(0, false); // survival
	t.run(0.5);
	t.seat(car, 8);
	const auto note = [&] { return t.hud["speed"].get_string("text"); };
	t.press(1, false, 5);
	t.run(3);
	CHECK_MSG(t.speed(car) == 0 && note() == "nordic_rails.hud.no_power", note());
	t.stand(-100, 11, 8);
	t.click(0, cab.x, cab.y, cab.z, "feeder_cabinet");
	CHECK_MSG(t.told("nordic_rails.feeder.missing"), all(t.said));
	t.access->set_block({ -99, 11, 4, 0 }, "nordic_rails:feeder_housing"); // the last wall
	t.access->set_block(cab, "base:air"), t.run(0.5), t.access->set_block(cab, "nordic_rails:feeder_cabinet"); // empty again
	t.run(60);
	const double full = level();
	CHECK_MSG(full > 15e6 && full < 19e6, std::to_string(full));
	t.click(0, cab.x, cab.y, cab.z, "feeder_cabinet");
	CHECK_MSG(t.told("nordic_rails.feeder.level"), all(t.said));
	t.access->set_block({ -101, 13, 5, 0 }, "base:air");
	t.press(1, false, 5);
	t.run(8);
	const double left = level(), v = t.speed(car);
	std::printf("electric: %.0f J after 60 s, %.0f J left at %.1f blocks/s, x %.1f\n", full, left, v, t.g(car).pose.x);
	CHECK_MSG(v > 15 && left < full - 2e6 && left > 0, all(t.errors));
	CHECK(t.hud["load"].get_string("text") == "nordic_rails.hud.electric");
	// The rails carry 250 blocks, over the joints.
	double far = 0;
	for (int i = 0; i < 30 && far == 0; i++) {
		t.run(0.5);
		if (note() == "nordic_rails.hud.no_power") far = t.g(car).pose.x;
	}
	std::printf("electric: no power from x %.1f, %.0f J left\n", far, level());
	CHECK_MSG(near(far, 150, 12) && level() > 0, std::to_string(far));
	t.run(30);
	// Empty: it rolls to a stand. With coal aboard it goes on.
	t.access->set_block(cab, "base:air");
	t.run(1);
	t.press(0, true);
	t.run(20);
	t.press(-1, false, 2);
	t.run(1);
	CHECK_MSG(t.speed(car) == 0 && note() == "nordic_rails.hud.no_power", note());
	t.press(0, true);
	t.access->set_block({ 6, 2, 2, car }, "nordic_rails:fuel_box");
	t.box["base:coal"] = 2;
	t.run(1);
	t.press(-1, false, 2);
	t.run(4);
	CHECK_MSG(t.speed(car) > 3 && t.box["base:coal"] < 2, note());
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// A train without a driver runs between two stations: one straight on, one behind a switch, which it sets by itself.
static void test_auto(const char *src) {
	Game t(src);
	CHECK(t.lay(-99.5, 0.5, -19.5, 0.5));
	CHECK(t.lay(-19.5, 0.5, 40.5, 0.5));
	CHECK(t.lay(40.5, 0.5, 120.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 60.5, 25.5));
	for (int x : { -80, 100 }) t.access->set_block({ x, 11, -4, 0 }, "nordic_rails:station");
	double end[3], dir[3];
	const auto &siding = t.set->curve(t.set->curve_ids().back())->geom;
	siding.at(siding.length - 12, end, dir);
	const int sx = int(std::floor(end[0] - 4 * dir[2])), sz = int(std::floor(end[2] + 4 * dir[0]));
	t.access->set_block({ sx, 11, sz, 0 }, "nordic_rails:station");
	t.run(0.2);
	t.stand(-40, 11, 3);
	t.use("frame_11", -40, 1);
	const int car = t.cars()[0];
	t.use("drive_bogie", -37, 2);
	t.access->set_block({ 5, 2, 2, car }, "nordic_rails:train_computer");
	t.run(0.2);
	t.click(car, 5, 2, 2, "train_computer");
	const std::string west = "st:-80:11:-4", east = "st:100:11:-4", side = "st:" + std::to_string(sx) + ":11:" + std::to_string(sz);
	for (const std::string &s : { west, side, west, east }) t.answer("auto", "add", "", 5, s);
	t.answer("auto", "go");
	std::string seen;
	bool stood = false;
	for (int i = 0; i < 20 * 400; i++) {
		if (i == 20 * 80) t.access->set_block({ -20, 11, 4, 0 }, "nordic_rails:signal_rw"); // the switch is now inside a signal's stretch
		std::this_thread::sleep_for(std::chrono::milliseconds(2)); // the test runs far faster than the game: give the land ahead time to come
		if (i == 20 * 120) t.reopen(); // under way
		if (i == 20 * 90) t.set->set_viewer(t.viewer, 3000, 12, 0, 4); // the player walks away: the train keeps its own land loaded
		t.run(0.05);
		const SubgridInfo c = t.g(car);
		const bool still = t.speed(car) == 0;
		if (still && !stood && i > 40 && (i < 20 * 120 || i > 20 * 123)) { // not the moment it stands after t.reopen()
			const std::string at = c.pose.x < -70 ? "W" : c.pose.z > 8 ? "S" : c.pose.x > 80 ? "E" : "?";
			std::printf("auto: %4.0f s stands at x %.2f z %.2f %s\n", i / 20.0, c.pose.x, c.pose.z, at.c_str());
			seen += at;
		}
		stood = still;
	}
	CHECK_MSG(seen.rfind("WSWEWSWEWSWE", 0) == 0, seen);
	CHECK_MSG(t.worst_bogie < 0.35, std::to_string(t.worst_bogie));
	CHECK_MSG(t.errors.empty(), all(t.errors));
	CHECK_MSG(t.plays >= 12, std::to_string(t.plays)); // it whistles when it leaves
	// Stopped from the window; a driver can take over.
	t.click(car, 5, 2, 2, "train_computer");
	t.answer("auto", "go");
	t.run(15);
	CHECK(t.speed(car) == 0);
}

// Two stations on tracks that both leave the switch westwards: the train must run past the switch, turn, and go back the other way.
// `cars` wagons; `stub`: the length of the track behind the switch. Gives where it stood, in order.
static std::string turn_run(const char *src, int cars, double stub, bool astride, bool signals) {
	Game t(src);
	CHECK(t.lay(-119.5, 0.5, 0.5, 0.5));
	CHECK(t.lay(0.5, 0.5, 0.5 + stub, 0.5));
	CHECK(t.lay(0.5, 0.5, -99.5, 40.5));
	double end[3], dir[3];
	const auto &side = t.set->curve(t.set->curve_ids().back())->geom;
	side.at(side.length - 6, end, dir);
	const int sx = int(std::floor(end[0] + 4 * dir[2])), sz = int(std::floor(end[2] - 4 * dir[0]));
	t.access->set_block({ -110, 11, -4, 0 }, "nordic_rails:station");
	t.access->set_block({ sx, 11, sz, 0 }, "nordic_rails:station");
	if (signals) t.access->set_block({ -30, 11, -4, 0 }, "nordic_rails:signal_rw"); // guards the switch and the stub
	t.run(0.2);
	const int x = astride ? 2 : -60; // astride: it starts on top of the switch
	t.stand(x, 11, 3);
	t.use("frame_11", x, 1);
	const int car = t.cars()[0];
	if (cars > 1) {
		t.use("frame_11", x - 12, 1);
		CHECK(t.cars().size() == 2);
		t.click(car, 0, 1, 2, "coupler");
		CHECK_MSG(t.told("nordic_rails.couple.on"), all(t.said));
	}
	t.use("drive_bogie", x + 3, 2);
	t.access->set_block({ 5, 2, 2, car }, "nordic_rails:train_computer");
	t.run(0.2);
	t.click(car, 5, 2, 2, "train_computer");
	std::string to[2] = { "st:-110:11:-4", "st:" + std::to_string(sx) + ":11:" + std::to_string(sz) };
	if (astride) std::swap(to[0], to[1]); // first to the track it does not stand on
	for (const std::string &s : to) t.answer("auto", "add", "", 5, s);
	t.answer("auto", "go");
	std::string seen;
	bool stood = false;
	for (int i = 0; i < 20 * 200; i++) {
		std::this_thread::sleep_for(std::chrono::milliseconds(2));
		t.run(0.05);
		const SubgridInfo c = t.g(car);
		const bool still = t.speed(car) == 0;
		if (still && !stood && i > 40) {
			const std::string at = c.pose.x > -10 ? "t" : c.pose.z > 20 ? "S" : c.pose.x < -70 ? "W" : "?";
			std::printf("turn: %4.0f s stands at x %.2f z %.2f %s\n", i / 20.0, c.pose.x, c.pose.z, at.c_str());
			seen += at;
		}
		stood = still;
	}
	CHECK_MSG(t.worst_bogie < 0.35, std::to_string(t.worst_bogie));
	CHECK_MSG(t.errors.empty(), all(t.errors));
	return seen;
}

static void test_turn(const char *src) {
	std::string seen = turn_run(src, 1, 40, false, false);
	CHECK_MSG(seen.rfind("WtStWtS", 0) == 0, seen);
	seen = turn_run(src, 2, 32, false, true); // 23 blocks of train and 5 of room: just long enough
	CHECK_MSG(seen.rfind("WtStWtS", 0) == 0, seen);
	seen = turn_run(src, 1, 40, true, false);
	CHECK_MSG(seen.rfind("tStWtS", 0) == 0, seen);
	seen = turn_run(src, 2, 24, false, false); // too short to turn on: it never gets to the other station
	CHECK_MSG(seen.find('S') == std::string::npos && seen.find('t') == std::string::npos, seen);
}

// Laying track, a joint, a switch, coupling, backing and picking up.
static void test_drive(const char *src) {
	Game t(src);
	// Track: 0..100 along x, then a switch at x = 60 that turns off towards +z.
	CHECK(t.lay(0.5, 0.5, 60.5, 0.5));
	CHECK(t.lay(60.5, 0.5, 100.5, 0.5));
	CHECK(!t.lay(0.5, 40.5, 20.5, 40.5, 16.01));
	CHECK(t.told("nordic_rails.track.steep"));
	CHECK(t.lay(40.5, 0.5, 75.5, 25.5));
	CHECK_MSG(t.set->curve_ids().size() == 4, std::to_string(t.set->curve_ids().size()));

	t.stand(20, 11, 3);
	t.use("frame_11", 24, 1);
	t.use("frame_7", 6, 1);
	std::vector<int> cars = t.cars();
	CHECK_MSG(cars.size() == 2 && t.set->subgrid_frames().size() == 6, std::to_string(t.set->subgrid_frames().size()) + " " + all(t.said));
	if (cars.size() != 2) return;
	const int loco = cars[0], wagon = cars[1];
	CHECK(t.g(loco).sx == 11 && t.g(loco).sy == 6 && t.g(loco).sz == 5 && t.g(wagon).sx == 7);
	CHECK_MSG(near(t.g(loco).pose.x, 24.5, 0.01) && near(t.g(loco).pose.y, 11.3, 0.01) && near(t.g(loco).pose.z, 0.5, 0.01),
			std::to_string(t.g(loco).pose.x) + " " + std::to_string(t.g(loco).pose.y) + " " + std::to_string(t.g(loco).pose.z));
	t.use("frame_7", 24, 1);
	CHECK(t.told("nordic_rails.car.occupied"));

	// No seat, no drive bogie, then a locomotive.
	t.click(0, 27, 11, 0, "driver_seat_re"); // a seat on the ground does nothing
	WorldServer *w = t.set->get(loco);
	CHECK(w != nullptr);
	t.seat(loco, 8);
	t.press(1);
	t.run(2);
	CHECK_MSG(near(t.g(loco).pose.x, 24.5, 0.01), "no drive bogie: stands still");
	t.use("drive_bogie", 27, 2);
	int bogies[2] = { 0, 0 };
	for (const SubgridCoupler &c : t.g(loco).couplers)
		if (c.kind == "bogie") bogies[c.name == "b2"] = c.other;
	t.click(bogies[1], 0, 0, 0, "bogie_wheel_l", "drive_bogie"); // on the bogie itself
	std::string motor;
	CHECK_MSG(t.access->get_block({ 1, 0, 1, bogies[1] }, motor) && motor == "nordic_rails:bogie_motor", motor);

	// Backwards until it meets the wagon: they couple by themselves.
	t.press(-1);
	t.run(12);
	CHECK_MSG(t.told("nordic_rails.couple.on"), std::to_string(t.g(loco).pose.x) + " " + std::to_string(t.g(wagon).pose.x));
	CHECK_MSG(near(t.g(loco).pose.x - t.g(wagon).pose.x, 10, 0.15), std::to_string(t.g(loco).pose.x - t.g(wagon).pose.x));

	// Forwards over the joint and past the switch (straight), to the end of the track.
	t.worst_bogie = t.worst_gap = t.top = 0;
	t.press(1, false, 5);
	t.run(25);
	std::printf("straight: loco x %.2f z %.2f, top %.1f, bogie %.3f, gap %.3f\n", t.g(loco).pose.x, t.g(loco).pose.z, t.top, t.worst_bogie, t.worst_gap);
	CHECK(near(t.g(loco).pose.z, 0.5, 0.05) && t.g(loco).pose.x > 94 && t.g(loco).pose.x + 5.5 < 100.6 && t.speed(loco) == 0);
	CHECK(t.top > 6 && t.worst_bogie < 0.3 && t.worst_gap < 0.3);
	CHECK(near(t.g(loco).pose.x - t.g(wagon).pose.x, 10, 0.2));

	// The switch is refused with a wagon on it, then set; back past it and into the branch.
	t.press(-1);
	t.press(-1);
	t.run(40);
	std::printf("back: loco x %.2f, wagon x %.2f\n", t.g(loco).pose.x, t.g(wagon).pose.x);
	CHECK(t.g(wagon).pose.x < 6);
	t.use("switch_key", 41, 1);
	CHECK(t.told("nordic_rails.switch.branch"));
	t.worst_bogie = t.worst_gap = t.top = 0;
	t.press(1, false, 5);
	double jump = 0, px = t.g(wagon).pose.x, pz = t.g(wagon).pose.z;
	for (int i = 0; i < 500; i++) {
		t.run(0.05);
		jump = std::max(jump, std::hypot(t.g(wagon).pose.x - px, t.g(wagon).pose.z - pz));
		px = t.g(wagon).pose.x, pz = t.g(wagon).pose.z;
	}
	std::printf("branch: loco x %.2f z %.2f yaw %.1f, top %.1f, bogie %.3f, gap %.3f, wagon's longest step %.3f\n", t.g(loco).pose.x, t.g(loco).pose.z, t.g(loco).pose.yaw, t.top, t.worst_bogie, t.worst_gap, jump);
	CHECK(t.g(loco).pose.z > 15 && t.speed(loco) == 0);
	CHECK(t.worst_bogie < 0.35 && t.worst_gap < 0.35 && jump < t.top * 0.05 + 0.1);

	// The driver gets up on the way: the train brakes. Then uncouple and pick up the wagon.
	t.press(-1);
	t.press(-1);
	t.run(4);
	CHECK(t.speed(loco) > 1);
	t.leave(loco, 8);
	t.run(5);
	CHECK(t.speed(loco) == 0);
	t.click(wagon, 6, 1, 2, "coupler");
	CHECK(t.told("nordic_rails.couple.off"));
	t.click(wagon, 3, 1, 1, "deck", "track_layer");
	t.access->set_block({ 5, 2, 2, loco }, "base:stone");
	t.run(1);
	CHECK_MSG(t.cars().size() == 1 && t.set->subgrid_frames().size() == 3, std::to_string(t.set->subgrid_frames().size()) + all(t.said));
	t.use("track_layer", int(std::floor(t.g(loco).pose.x)), int(std::floor(t.g(loco).pose.z)));
	CHECK(t.told("nordic_rails.car.not_empty"));
	// A bogie that lost its wagon can be picked up.
	t.set->decouple(loco, "nordic_rails", "b2");
	t.click(loco, 5, 2, 2, "stone", "track_layer");
	const size_t before = t.set->subgrid_frames().size();
	t.click(bogies[1], 0, 0, 0, "bogie_wheel_l", "track_layer");
	t.run(1);
	CHECK_MSG(!t.fx.count("w" + std::to_string(bogies[1])), "effect of a bogie that is gone");
	CHECK_MSG(before == 3 && t.set->subgrid_frames().size() == 2, std::to_string(before) + " " + std::to_string(t.set->subgrid_frames().size()));
	CHECK_MSG(t.errors.empty(), all(t.errors));
	std::printf(failures ? "trains_test: %d feil\n" : "trains_test: alt OK\n", failures);
}

// Server and client register on their own: the same order every time, or nobody can join ("Blokklista er ikke lik serverens").
static void test_order(const char *src) {
	const auto ids = [&] {
		ModPackage pkg;
		std::string err, out;
		CHECK_MSG(pkg.add_directory(src, err), err);
		pkg.mods[0].folder = "nordic_rails";
		for (const char *id : { "nordic_machines", "nordic_logistics", "nordic_power" }) {
			CHECK_MSG(pkg.add_directory(std::string(src) + "/../../" + id + "/src", err), err);
			pkg.mods.back().folder = id;
		}
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) base.push_back(BASE_TERRAIN_BLOCK_NAMES[i]);
		ModManager mm;
		mm.set_base_blocks(base);
		mm.load(pkg);
		for (const ModValue &b : mm.content().blocks)
			if (b.get_string("id").rfind("nordic_rails:", 0) == 0) out += b.get_string("id") + " ";
		return out;
	};
	const std::string first = ids();
	CHECK(first.find("nordic_rails:feeder_cabinet") != std::string::npos);
	for (int i = 0; i < 8; i++) CHECK(ids() == first); // Lua seeds pairs() anew for every load
}

// Three trains with two exhaust pipes per wagon: all 24 bogies and the pipes of both running trains get effects, past the old 32
// (core 819). Changing which train runs must not go over the limit (128): a
// refused fx.set is a Lua error, and after 25 of them the whole addon is switched off (no more wagons can be set out).
static void test_effect_limit(const char *src) {
	Game t(src);
	std::vector<int> heads;
	for (int n = 0; n < 3; n++) {
		const int z = n * 20;
		CHECK(t.lay(0.5, z + 0.5, 60.5, z + 0.5));
		t.stand(20, 11, z + 3);
		const size_t before = t.cars().size();
		for (int x : { 46, 33, 20, 7 }) t.use("frame_11", x, z + 1);
		const std::vector<int> cars = t.cars();
		CHECK_MSG(cars.size() == before + 4, all(t.said));
		if (cars.size() != before + 4) return;
		for (size_t i = before; i + 1 < cars.size(); i++) t.click(cars[i], 0, 1, 2, "coupler");
		for (size_t i = before; i < cars.size(); i++)
			for (int x : { 3, 6 }) t.access->set_block({ x, 6, 2, cars[i] }, "nordic_rails:exhaust");
		t.use("drive_bogie", 46, z + 2);
		heads.push_back(cars[before]);
	}
	size_t most = 0;
	for (int round = 0; round < 3; round++) { // one train at a time: the wheels of all 12 wagons end up with effects
		t.seat(heads[round], 8);
		t.run(1.5);
		t.leave(heads[round], 8);
		t.run(1);
	}
	// Two drivers: the second train may come first in the addon's list, so the pipes that smoke change while the bogies keep theirs.
	for (auto [first, second] : { std::pair{ 2, 0 }, { 0, 1 }, { 1, 2 }, { 0, 2 } }) {
		t.who = 1, t.seat(heads[first], 8);
		t.run(1.5);
		t.who = 2, t.seat(heads[second], 8);
		t.run(3);
		most = std::max(most, t.fx.size());
		t.leave(heads[first], 8), t.leave(heads[second], 8);
		t.run(1);
	}
	CHECK_MSG(most == 40, std::to_string(most));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Minecarts and trains in one world (nordic_rails is one addon): the tools and keys of the one leave the other alone, and the switch
// key takes the nearest switch of the two.
static void test_both(const char *src) {
	Game t(src);
	const auto rail = [&](double x1, double z1, double x2, double z2) {
		ModValue q = ModValue::map(), ans = ModValue::map(), state = ModValue::map(), all = ModValue::map(), me = ModValue::map(), held = ModValue::map();
		held.set("item", ModValue::string("nordic_rails:rail_tool")), held.set("count", ModValue::integer(1));
		me.set("mode", ModValue::string("creative")), me.set("creative", ModValue::boolean(true)), me.set("held", held);
		all.set("1", me), state.set("players", all);
		t.mm.set_game_state(state);
		q.set("item", ModValue::string("nordic_rails:rail_tool"));
		q.set("from", xyz(x1, 11.01, z1)), q.set("to", xyz(x2, 11.01, z2));
		ans.set("curve_place", q);
		std::string err;
		t.stand((x1 + x2) / 2, 11, (z1 + z2) / 2);
		CHECK_MSG(t.mm.ui_answer(1, ans, err), err);
		t.run(0.1);
		t.look(0);
	};
	CHECK(t.lay(0.5, 0.5, 60.5, 0.5));
	CHECK(t.lay(30.5, 0.5, 70.5, 20.5)); // the train's switch at x 30
	rail(0.5, 8.5, 48.5, 8.5);
	rail(10.5, 8.5, 20.5, 14.5); // the carts' switch at x 10
	t.stand(20, 11, 3);
	t.use("frame_7", 10, 1);
	const std::vector<int> before = t.set->subgrid_frames();
	CHECK(t.cars().size() == 1);
	t.use("minecart", 3, 8);
	int cart = 0;
	for (int f : t.set->subgrid_frames())
		if (std::find(before.begin(), before.end(), f) == before.end()) cart = f;
	CHECK_MSG(cart && t.g(cart).tag == "nordic_rails:cart", all(t.said));
	const int car = t.cars()[0];

	// The switch key by each switch.
	const auto set_to = [&](int x, int z) {
		const ModValue v = t.mm.addon_data().get("nordic_rails", "sw:" + std::to_string(x) + ":11:" + std::to_string(z));
		return v.is_string() ? v.as_string() : std::string();
	};
	t.use("switch_key", 11, 8);
	CHECK_MSG(set_to(10, 8) == "branch" && set_to(30, 0).empty(), all(t.said));
	t.use("switch_key", 31, 2);
	CHECK_MSG(set_to(30, 0) == "branch" && set_to(10, 8) == "branch", all(t.said));

	// The player drives off in the cart, gets up with the key held (the cart stops), and drives the train: the cart stays.
	const double from = t.g(cart).pose.x;
	const auto held = [&](int forward) {
		ModValue e = ModValue::map();
		e.set("player", ModValue::integer(1)), e.set("forward", ModValue::integer(forward));
		t.mm.dispatch("seat_input", e);
	};
	held(1);
	t.run(1);
	CHECK_MSG(std::fabs(t.g(cart).pose.x - from) > 1, all(t.said));
	ModValue up = ModValue::map(), ans = ModValue::map();
	up.set("sneak", ModValue::boolean(true)), ans.set("seat", up);
	std::string err;
	CHECK_MSG(t.mm.ui_answer(1, ans, err), err);
	t.run(3);
	const double stood = t.g(cart).pose.x;
	CHECK_MSG(t.speed(cart) == 0 && std::fabs(stood - from) < 12, std::to_string(stood));
	t.use("drive_bogie", 10, 1);
	t.seat(car, 5);
	const double train = t.g(car).pose.x;
	t.press(1, false, 2);
	t.run(3);
	CHECK_MSG(std::fabs(t.g(car).pose.x - train) > 1, all(t.said));
	CHECK(t.g(cart).pose.x == stood && t.speed(cart) == 0);
	t.press(0, true);
	t.leave(car, 5);
	t.run(6);

	// The train's tongs on a cart do nothing; the carts' tongs lift the cart and leave the train and the tracks.
	const size_t tracks = t.set->curve_ids().size();
	ModValue e = xyz(0, 0, 0);
	e.set("player", ModValue::integer(1)), e.set("frame", ModValue::integer(cart)), e.set("has_target", ModValue::boolean(true));
	e.set("item", ModValue::string("nordic_rails:track_layer"));
	t.mm.dispatch("item_used", e), t.run(0.5);
	CHECK(t.set->subgrid(cart) && t.set->curve_ids().size() == tracks);
	e.set("item", ModValue::string("nordic_rails:rail_tool"));
	t.mm.dispatch("item_used", e), t.run(1);
	CHECK(!t.set->subgrid(cart) && t.cars().size() == 1 && t.set->curve_ids().size() == tracks);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Punkt 878: the tunnel borer digs into rock from the end of the track with a wagon behind it, lays the track, seals water out, puts a
// floor over a cave, turns 45 degrees, climbs, and waits when the hatches are full or something runs out.
struct BoreGame : Game {
	int bore = 0, wagon = 0;
	double worst_ms = 0;
	bool aboard = true; // the player stands at the controls
	void watch() override {
		Game::watch();
		if (!bore || !set->subgrid(bore)) return;
		double p[3];
		g(bore).to_parent(5.5, 2, 2.5, p);
		stand(p[0], p[1], p[2] + (aboard ? 0 : 8));
	}
	explicit BoreGame(const char *src, bool creative = true, bool power = false) : Game(src, false, power) {
		CHECK(lay(-39.5, 0.5, 0.5, 0.5));
		for (int x = 1; x <= 100; x++) {
			for (int z = -8; z <= 60; z++)
				for (int y = 11; y <= 26; y++) put(x, y, z, "base:stone");
			set->tick();
		}
		run(0.2);
		stand(-10, 11, 4);
		use("frame_11", -18, 1);
		use("tunnel_borer", -6, 1);
		for (int f : cars()) (at(6, 2, 2, f) == "nordic_rails:bore_control" ? bore : wagon) = f;
		CHECK_MSG(bore && wagon, all(said));
		if (!bore || !wagon) return;
		put(4, 2, 2, "nordic_rails:cargo_hatch", wagon);
		run(0.2);
		click(bore, 0, 1, 2, "coupler");
		CHECK_MSG(told("nordic_rails.couple.on"), all(said));
		look(0, creative);
	}
	void put(int x, int y, int z, const std::string &id, int frame = 0) { access->set_block({ x, y, z, frame }, id); }
	std::string at(int x, int y, int z, int frame = 0) {
		std::string id;
		access->get_block({ x, y, z, frame }, id);
		return id;
	}
	void press_button(const std::string &button) {
		click(bore, 6, 2, 2, "bore_control");
		ModValue a = ModValue::map(), v = ModValue::map();
		a.set("window", ModValue::string("nordic_rails:bore")), a.set("button", ModValue::string(button)), a.set("values", v);
		std::string err;
		CHECK_MSG(mm.ui_answer(1, a, err), err);
	}
	void choose(const std::string &field, const std::string &value) {
		click(bore, 6, 2, 2, "bore_control");
		ModValue e = ModValue::map();
		e.set("player", ModValue::integer(1)), e.set("window", ModValue::string("bore")), e.set("field", ModValue::string(field)), e.set("value", ModValue::string(value));
		mm.dispatch("ui_changed", e);
	}
	double all_ms = 0; // the addon's own time
	int ticks = 0;
	void timed(double seconds) {
		for (int i = 0; i < int(seconds * 20); i++) {
			const auto from = std::chrono::steady_clock::now();
			mm.tick(0.05);
			all_ms += std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - from).count(), ticks++;
			set->tick(), watch(), collect();
			worst_ms = std::max(worst_ms, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - from).count());
		}
	}
	double x() { return g(bore).pose.x; }
	double y() { return g(bore).pose.y; }
	double z() { return g(bore).pose.z; }
	int items() { int n = 0; for (const auto &kv : box) if (kv.first != "nordic_rails:track") n += kv.second; return n; }
	void clean(const char *what) {
		CHECK_MSG(errors.empty(), std::string(what) + all(errors));
	}
};

static void test_bore(const char *src) {
	BoreGame t(src);
	if (!t.bore) return;
	// A lake right over the tunnel and in front of it, lava at the side, sand in the roof, a cave under it.
	for (int z = -2; z <= 2; z++) for (int y = 14; y <= 20; y++) t.put(12, y, z, "base:water"), t.put(13, y, z, "base:water");
	for (int y = 11; y < 16; y++) t.put(16, y, 3, "base:lava");
	for (int z = -2; z <= 2; z++) for (int y = 18; y <= 20; y++) t.put(20, y, z, "base:sand");
	for (int x = 22; x < 27; x++) for (int z = -5; z <= 5; z++) for (int y = 9; y <= 14; y++) t.put(x, y, z, "base:air");
	t.run(0.2);
	t.press_button("start");
	t.timed(4);
	CHECK_MSG(t.fx.count("bore" + std::to_string(t.bore)) && t.sounds("engine") == 1, std::to_string(t.fx.size()));
	t.choose("speed", "s3");
	t.timed(40);
	std::printf("bore: x %.1f, dug %d, tracks %zu, gap %.3f, worst tick %.1f ms\n", t.x(), t.items(), t.set->curve_ids().size(), t.worst_gap, t.worst_ms);
	CHECK_MSG(t.x() > 28 && near(t.z(), 0.5, 0.05), std::to_string(t.x()) + all(t.said));
	CHECK(t.g(t.wagon).pose.x > t.x() - 12.6 && t.worst_gap < 0.4);
	for (int x = 1; x < int(t.x()); x++) {
		for (int z = -2; z <= 2; z++) {
			for (int y = 11; y <= 17; y++) CHECK_MSG(t.at(x, y, z) == "base:air", std::to_string(x) + " " + std::to_string(y) + " " + std::to_string(z) + " " + t.at(x, y, z));
			CHECK_MSG(t.at(x, 10, z) != "base:air", "no floor at " + std::to_string(x));
		}
		if (x < 22 || x > 26) CHECK_MSG(t.at(x, 13, 3) != "base:air" && t.at(x, 13, -3) != "base:air", "too wide at " + std::to_string(x));
	}
	std::printf("lining: %s %s %s\n", t.at(12, 18, 0).c_str(), t.at(16, 13, 3).c_str(), t.at(20, 18, 0).c_str());
	CHECK(t.at(12, 18, 0) == "nordic_rails:tunnel_lining" && t.at(16, 13, 3) == "nordic_rails:tunnel_lining" && t.at(20, 18, 0) == "nordic_rails:tunnel_lining");
	CHECK(t.items() > 25 * 30);
	// A 45 degree turn to the right, and then up.
	t.press_button("right");
	t.timed(45);
	const double yaw = t.g(t.bore).pose.yaw;
	std::printf("bore turned: x %.1f z %.1f yaw %.2f\n", t.x(), t.z(), yaw);
	CHECK_MSG(near(std::fmod(yaw + 360, 360), 315, 0.5), std::to_string(yaw) + all(t.said));
	const double y0 = t.y();
	t.choose("grade", "g2");
	t.timed(16);
	CHECK_MSG(t.y() > y0 + 0.4, std::to_string(t.y() - y0) + all(t.said));
	t.choose("grade", "g1");
	t.timed(20);
	const double level = t.y();
	t.timed(3);
	CHECK_MSG(near(t.y(), level, 0.01) && near(level - std::floor(level), 0.31, 0.02), "not level on a whole block: " + std::to_string(level) + " " + std::to_string(t.y()));
	t.press_button("stop");
	t.run(1);
	CHECK(t.speed(t.bore) == 0);
	// The track it laid is one line an ordinary train can use, and it stays after the borer is stopped.
	double laid = 0;
	for (const std::string &id : t.set->curve_ids()) laid += double(t.set->curve(id)->def.points.size()) - 1;
	std::printf("bore: %.1f blocks of track in %zu pieces, gap %.3f, bogie %.3f, worst tick %.1f ms, addon %.3f ms per tick\n", laid, t.set->curve_ids().size(), t.worst_gap, t.worst_bogie, t.worst_ms, t.all_ms / t.ticks);
	CHECK(t.set->curve_ids().size() <= 4);
	t.clean("bore");
}

// In survival it needs track and fuel, waits for a hatch with room, stops at bedrock and without anyone aboard, and goes on after the world is reopened.
static void test_bore_needs(const char *src) {
	BoreGame t(src, false);
	if (!t.bore) return;
	const auto wait_for = [&](const char *why, double seconds = 12) {
		bool seen = false;
		for (int i = 0; i < int(seconds * 2) && !seen; i++) t.run(0.5), seen = has(t.said, std::string("nordic_rails.bore.") + why);
		CHECK_MSG(seen, std::string(why) + ":" + all(t.said));
		t.said.clear();
	};
	t.press_button("start");
	wait_for("no_tracks");
	t.box["nordic_rails:track"] = 4;
	wait_for("no_fuel");
	t.box["base:coal"] = 5;
	const double from = t.x();
	wait_for("no_tracks", 60); // 4 tracks are 8 blocks
	std::printf("bore needs: 4 tracks gave %.1f blocks, %d coal left\n", t.x() - from, t.box["base:coal"]);
	CHECK(t.x() - from > 7 && t.x() - from < 13);
	// The world is closed and opened: it goes on by itself.
	t.box["nordic_rails:track"] = 40;
	t.reopen();
	const double before = t.x();
	t.run(20);
	CHECK_MSG(t.x() > before + 5, std::to_string(t.x() - before) + all(t.said));
	// Nobody aboard: it stands still until someone is back, and after a long while it switches off.
	t.aboard = false, t.said.clear();
	wait_for("no_pilot", 2);
	const double left = t.x();
	t.run(10);
	CHECK_MSG(near(t.x(), left, 0.01) && t.speed(t.bore) == 0, std::to_string(t.x() - left));
	t.aboard = true;
	t.run(10);
	CHECK_MSG(t.x() > left + 3, std::to_string(t.x() - left) + all(t.said));
	t.said.clear();
	const int ahead = int(t.x()) + 12;
	for (int z = -2; z <= 2; z++) t.put(ahead, 12, z, "base:core_bedrock");
	t.said.clear();
	wait_for("bedrock", 40);
	CHECK(t.speed(t.bore) == 0 && t.x() + 5.5 < ahead);
	t.clean("needs");
	// The tongs do not take it up while something is in it; empty and uncoupled they do.
	t.click(t.bore, 0, 1, 2, "coupler");
	t.click(t.bore, 3, 1, 2, "deck", "track_layer");
	CHECK_MSG(t.told("nordic_rails.bore.not_empty"), all(t.said));
	t.box.clear();
	t.run(1);
	t.click(t.bore, 3, 1, 2, "deck", "track_layer");
	t.run(1);
	CHECK_MSG(!t.set->subgrid(t.bore), all(t.said));
	t.clean("needs");
}

// It stops at another track, never through it, and comes out of the mountain on its own floor.
static void test_bore_stops(const char *src) {
	BoreGame t(src);
	if (!t.bore) return;
	CHECK(t.lay(112.5, -20.5, 112.5, 20.5));
	t.choose("speed", "s3");
	t.choose("grade", "g0"); // down and level again, under the ground outside
	t.press_button("start");
	t.timed(25);
	t.choose("grade", "g2");
	t.timed(30);
	t.choose("grade", "g1");
	for (int i = 0; i < 160 && !has(t.said, "nordic_rails.bore.track_ahead"); i++) t.run(0.5);
	std::printf("bore stops: x %.1f y %.2f gap %.3f%s", t.x(), t.y(), t.worst_gap, all(t.said).c_str());
	CHECK(t.x() + 5.5 < 112 && t.x() > 90 && t.speed(t.bore) == 0);
	t.clean("stops");
}

// The land of another player: it stops at the border, and not one block inside is touched.
static void test_bore_area(const char *src) {
	BoreGame t(src);
	if (!t.bore) return;
	ModValue e = xyz(20, 0, 0);
	e.set("name", ModValue::string("area")), t.mm.dispatch("command", e);
	t.choose("speed", "s3");
	t.press_button("start");
	for (int i = 0; i < 100 && !has(t.said, "nordic_rails.bore.protected"); i++) t.run(0.5);
	std::printf("bore area: x %.1f%s", t.x(), all(t.said).c_str());
	CHECK(has(t.said, "nordic_rails.bore.protected") && t.speed(t.bore) == 0 && t.x() > 8 && t.x() + 5.5 < 20);
	for (int z = -2; z <= 2; z++) for (int y = 11; y <= 17; y++) CHECK_MSG(t.at(20, y, z) == "base:stone", t.at(20, y, z));
	CHECK(t.at(18, 13, 0) == "base:air");
	t.clean("area");
}

// Power from the rails in survival: a feeder at the old track reaches the track the borer lays, so it goes on when it stands on nothing
// but its own track, also after the world is reopened. An ordinary electric train gets power there too.
static void test_bore_electric(const char *src) {
	BoreGame t(src, false, true);
	if (!t.bore) return;
	t.put(-30, 12, 5, "nordic_rails:feeder_cabinet");
	t.put(-30, 13, 5, "nordic_power:line_terminal_22000"), t.put(-31, 13, 5, "gen:source");
	for (int x = -31; x <= -29; x++) for (int y = 11; y <= 12; y++) for (int z = 4; z <= 5; z++)
		if (x != -30 || y != 12 || z != 5) t.put(x, y, z, "nordic_rails:feeder_housing");
	t.put(1, 2, 2, "nordic_rails:electric_motor", t.bore);
	t.box["nordic_rails:track"] = 200;
	t.run(20);
	t.said.clear();
	t.choose("speed", "s3");
	t.press_button("start");
	t.run(55);
	const double first = t.x();
	t.reopen();
	t.run(25);
	std::printf("bore electric: x %.1f, after reopening %.1f%s\n", first, t.x(), all(t.said).c_str());
	CHECK_MSG(first > 30 && t.x() > first + 15 && !has(t.said, "nordic_rails.bore.no_fuel"), all(t.said));
	t.press_button("stop");
	t.run(1);
	// The wagon behind gets a motor of its own and drives on the new track.
	t.click(t.bore, 0, 1, 2, "coupler");
	const double at = t.g(t.wagon).pose.x;
	CHECK_MSG(at > 15, std::to_string(at));
	t.aboard = false, t.look(0, false);
	t.use("drive_bogie", int(at) + 3, 2);
	t.put(5, 2, 2, "nordic_rails:electric_motor", t.wagon);
	t.seat(t.wagon, 8);
	t.press(-1, false, 3);
	t.run(2);
	std::printf("bore electric: wagon from %.1f to %.1f%s\n", at, t.g(t.wagon).pose.x, all(t.said).c_str());
	CHECK_MSG(t.g(t.wagon).pose.x < at - 1 && t.hud["speed"].get_string("text") != "nordic_rails.hud.no_power", t.hud["speed"].get_string("text") + all(t.said));
	t.clean("electric");
}

int main(int argc, char **argv) {
	if (argc < 2) return 2;
	// Part 1 to 6 can run at the same time (kjor_tester.sh); without a number everything runs.
	const int part = argc > 2 ? std::atoi(argv[2]) : 0;
	const char *src = argv[1];
	if (!part || part == 1) test_auto(src);
	if (!part || part == 2) test_electric(src), test_fluid(src), test_signals(src);
	if (!part || part == 3) test_load(src), test_directions(src), test_meet(src), test_snow(src), test_snowfall(src), test_force(src), test_tunnel(src);
	if (!part || part == 4) test_order(src), test_loop(src), test_hits(src), test_drive(src), test_effect_limit(src);
	if (!part || part == 5) test_turn(src), test_both(src);
	if (!part || part == 6) test_bore(src), test_bore_needs(src), test_bore_stops(src), test_bore_area(src), test_bore_electric(src);
	return failures ? 1 : 0;
}
