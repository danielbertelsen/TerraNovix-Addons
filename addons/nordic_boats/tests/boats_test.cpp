// Nordic Boats in the real mod engine (no Godot): put on the water, floating, rowing, steering, fuel, load, holes and pick-up.
// Run: bash tests/kjor_tester.sh <terranovix-checkout>
#include "subgrid_util.h"

#include "core/mod/world/worldgen_resolve.h"

#include <chrono>
#include <cmath>
#include <filesystem>
#include <functional>
#include <thread>

static const std::string NB = "nordic_boats:";
static const std::string RIVER = "base:water_current_s_8"; // runs south, +z
static ModValue xyz(double x, double y, double z) {
	ModValue v = ModValue::map();
	v.set("x", ModValue::number(x)), v.set("y", ModValue::number(y)), v.set("z", ModValue::number(z));
	return v;
}

struct Game {
	JobPool pool{ 2 };
	ModManager mm;
	ModPackage pkg;
	std::unique_ptr<BlockRegistry> registry;
	std::unique_ptr<WorldSet> set;
	std::unique_ptr<ServerModAccess> access;
	std::vector<std::string> said, errors;
	std::map<std::string, ModValue> fx, hud;
	std::map<std::string, int> box; // what lies in the fuel box
	double px = 0, py = 12, pz = 0, step = 0.05;
	std::string mode = "creative";
	int other = 0; // boat() skips this one
	int aboard = 0; // the player rides along with this boat

	std::string dir; // where the world is saved, empty: nowhere
	// The chunks load on a thread of their own: give it real time too, or a busy machine gets here before the boat.
	void wait_loaded() {
		for (int i = 0; i < 1000 && set->stats().loading; i++) run(0.1), std::this_thread::sleep_for(std::chrono::milliseconds(5));
	}
	explicit Game(const std::string &src, double dt = 0.05, const std::string &dir = "", bool logistics = false, bool again = false) : step(dt), dir(dir) {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) base.push_back(BASE_TERRAIN_BLOCK_NAMES[i]);
		base.push_back("base:glass"); // the big tank of Nordic Logistics can have glass walls
		mm.set_base_blocks(base);
		std::string err;
		CHECK_MSG(pkg.add_directory(src, err), err);
		pkg.mods[0].folder = "nordic_boats";
		ModFiles oil; // only its name: the fuel box takes its jerry cans when it is there
		oil.folder = "nordic_oil";
		oil.files.push_back({ "mod.json", R"({"id":"nordic_oil","api":1,"main":"main.lua"})" });
		oil.files.push_back({ "main.lua", "" });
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
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		std::vector<std::string> own;
		for (const ModValue &b : mm.content().blocks) {
			own.push_back(b.get_string("id"));
			if (b.get_bool("rotates"))
				for (const char *way : { "_rw", "_rn", "_re" }) own.push_back(b.get_string("id") + way);
		}
		for (const char *id : { "base:ladder_e", "base:ladder_w" }) own.push_back(id);
		registry = std::make_unique<BlockRegistry>(registry_with(own));
		for (const ModValue &b : mm.content().blocks)
			for (const char *way : { "", "_rw", "_rn", "_re" })
				if (const BlockId id = registry->find(b.get_string("id") + way); id > 0) registry->edit(id).density = float(b.get_number("density", -1));
		// The whole family, or the fluid step takes the water for something solid.
		std::vector<std::string> flows = { "base:water", "base:water_fall" };
		for (int l = 1; l < FLUID_LEVELS; l++) flows.push_back("base:water_flow_" + std::to_string(l));
		for (size_t i = 0; i < flows.size(); i++) {
			BlockType t;
			t.id = flows[i];
			const BlockId id = registry->find(flows[i]) > 0 ? registry->find(flows[i]) : registry->add(t);
			registry->edit(id).shape = BlockShape::Fluid, registry->edit(id).fluid_level = uint8_t(i < 2 ? FLUID_LEVELS : i - 1), registry->edit(id).fluid_fall = i == 1;
		}
		BlockType river;
		river.id = RIVER, river.shape = BlockShape::Fluid, river.fluid_level = 8, river.fluid_current = 2;
		registry->add(river);
		std::vector<BlockId> turns(registry->size()); // what a block becomes a quarter to the left
		for (size_t i = 0; i < turns.size(); i++) turns[i] = BlockId(i);
		for (const ModValue &b : mm.content().blocks)
			for (int i = 0; i < 4 && b.get_bool("rotates"); i++) {
				static const char *const LEFT[4] = { "", "_re", "_rn", "_rw" };
				turns[size_t(registry->find(b.get_string("id") + LEFT[i]))] = registry->find(b.get_string("id") + LEFT[(i + 1) % 4]);
			}
		set = std::make_unique<WorldSet>(*registry, pool);
		ServerConfig cfg = flat_config(*registry, dir);
		std::vector<std::string> warnings;
		resolve_mod_worldgen(mm.content(), *registry, nullptr, cfg.terrain, warnings);
		for (const std::string &w : warnings) std::printf("  advarsel: %s\n", w.c_str());
		CHECK(warnings.empty());
		set->add(0, cfg);
		set->enable_subgrids(cfg);
		set->set_block_turns(turns);
		set->set_fixed_dt(step);
		const ClientId cid = set->add_client(0);
		set->set_viewer(cid, 0, 12, 0, 7);
		if (!again) settle(*set, pool, cid, 20); // opened again: the addon runs before the land is there, as in the game
		access = std::make_unique<ServerModAccess>(*set);
		for (int x = -70; x <= 70 && !again; x++) // a pond, 7 deep, the surface at y = 10
			for (int z = -40; z <= 40; z++)
				for (int y = 3; y <= 9; y++) access->set_block({ x, y, z, 0 }, "base:water");
		mm.set_game_query([this](const ModValue &q) {
			ModValue a = ModValue::map();
			const std::string op = q.get_string("op"), item = q.get_string("item");
			a.set("ok", ModValue::boolean(true));
			if (op == "containers_list") {
				ModValue items = ModValue::map();
				for (const auto &kv : box) if (kv.second) items.set(kv.first, ModValue::integer(kv.second));
				return a.set("items", items), a;
			}
			int &have = box[item];
			if (op == "containers_count") return a.set("count", ModValue::integer(have)), a;
			if (op == "containers_insert") return have += int(q.get_number("count")), a.set("moved", ModValue::integer(q.get_int("count"))), a;
			const int n = std::min(have, int(q.get_number("count")));
			have -= n;
			return a.set("moved", ModValue::integer(n)), a;
		});
		if (!dir.empty()) mm.open_addon_data(dir + "/addon_data.json");
		mm.start_world(4, access.get());
		set->set_listener(&mm);
		look(0, 0), run(1);
	}
	~Game() {
		if (!dir.empty()) set->save_all();
		mm.stop_world();
	}
	// `yaw`: where the player looks, as the game has it (radians, 0 = north = -z).
	void look(double yaw, double pitch) {
		ModValue state = ModValue::map(), all = ModValue::map(), me = ModValue::map();
		me.set("mode", ModValue::string(mode)), me.set("creative", ModValue::boolean(mode == "creative"));
		me.set("yaw", ModValue::number(yaw)), me.set("pitch", ModValue::number(pitch));
		all.set("1", me), state.set("players", all);
		mm.set_game_state(state);
		stand(px, py, pz);
	}
	std::string got; // the last item the addon gave
	void stand(double x, double y, double z) { px = x, py = y, pz = z, mm.set_players({ { 1, x, y, z, 0 } }); }
	static std::string own_id(const ModAction &a) { return a.args.get_string("id").substr(NB.size()); }
	void collect() {
		for (const ModAction &a : mm.take_actions())
			if (a.type == ModAction::Type::Message) said.push_back(a.key);
			else if (a.type == ModAction::Type::Teleport) said.push_back("teleport"), stand(a.x, a.y, a.z);
			else if (a.key == "fx_set") fx[own_id(a)] = *a.args.find("def");
			else if (a.key == "fx_remove") fx.erase(own_id(a));
			else if (a.key == "hud_set") hud[own_id(a)] = a.args;
			else if (a.key == "hud_remove") hud.erase(own_id(a));
			else if (a.key == "give") got = a.args.get_string("item");
		for (const std::string &t : take_texts(mm))
			if (t.find("lua") != std::string::npos || t.find("error") != std::string::npos) errors.push_back(t);
	}
	bool told(const std::string &key) {
		collect();
		const bool yes = has(said, key);
		if (!yes) std::printf("  sagt: %s\n", all(said).c_str());
		said.clear();
		return yes;
	}
	void wind(double x, double z, double speed) { // blows towards (x, z)
		ModValue s = ModValue::map(), w = ModValue::map(), speeds = ModValue::map();
		speeds.set("0", ModValue::number(speed));
		w.set("x", ModValue::number(x)), w.set("z", ModValue::number(z)), w.set("speeds", speeds), s.set("env_wind", w);
		mm.set_weather_state(s);
	}
	int count(int f, const std::string &id) { // blocks aboard
		int n = 0;
		std::string b;
		for (int x = 0; x < g(f).sx; x++)
			for (int y = 0; y < g(f).sy; y++)
				for (int z = 0; z < g(f).sz; z++) n += access->get_block({ x, y, z, f }, b) && b == NB + id;
		return n;
	}
	void run(double seconds) {
		for (int i = 0; i < int(seconds / step + 0.5); i++) {
			mm.tick(step), set->tick(), collect();
			if (aboard && set->subgrid(aboard)) stand(g(aboard).pose.x, g(aboard).pose.y + 1.1, g(aboard).pose.z);
		}
	}
	const SubgridInfo &g(int f) { return *set->subgrid(f); }
	int boat() {
		for (int f : set->subgrid_frames())
			if (f != other && !g(f).tag.empty()) return f;
		return 0;
	}
	void use(const std::string &item, int frame = 0, int x = 0, int y = 0, int z = 0) {
		ModValue e = xyz(x, y, z);
		e.set("player", ModValue::integer(1)), e.set("item", ModValue::string(item)), e.set("has_target", ModValue::boolean(frame != 0));
		if (frame) e.set("frame", ModValue::integer(frame));
		mm.dispatch("item_used", e);
		run(0.6);
	}
	void click(int frame, int x, int y, int z, const std::string &item = "") {
		ModValue e = xyz(x, y, z);
		e.set("player", ModValue::integer(1));
		if (frame) e.set("frame", ModValue::integer(frame));
		std::string block;
		access->get_block({ x, y, z, frame }, block);
		e.set("block", ModValue::string(block)), e.set("item", ModValue::string(item));
		mm.dispatch("block_used", e);
		run(0.1);
	}
	void keys(double forward, double strafe, bool jump = false, bool sneak = false) {
		ModValue a = ModValue::map(), s = ModValue::map();
		s.set("forward", ModValue::number(forward)), s.set("strafe", ModValue::number(strafe));
		s.set("jump", ModValue::boolean(jump)), s.set("sneak", ModValue::boolean(sneak)), s.set("sprint", ModValue::boolean(false));
		a.set("seat", s);
		std::string err;
		CHECK_MSG(mm.ui_answer(1, a, err), err);
	}
	void notch(int n) {
		for (int i = 0; i < std::abs(n); i++) keys(n > 0 ? 1 : -1, 0), run(0.2), keys(0, 0), run(0.2);
	}
	double speed(int f) { return std::hypot(g(f).vx, g(f).vz); }
	double draft(int f) { return 10 - g(f).pose.y; }
	int launch(const std::string &name, double x = 0, double yaw = 0) {
		stand(x, 12, 0), look(yaw, -0.6);
		use(NB + name);
		run(8);
		const int f = boat();
		CHECK_MSG(f, name + ": " + all(said));
		if (f) std::printf("  tyngdepunkt %.2f %.2f %.2f (pivot %.1f %.1f), %.0f kg, vann %.1f\n", g(f).body.com[0], g(f).body.com[1], g(f).body.com[2], g(f).px, g(f).pz, g(f).body.mass, set->flood(f) ? set->flood(f)->flood.water() : -1.0);
		if (f && set->flood(f)) for (const FloodRoom &r : set->flood(f)->flood.rooms) std::printf("    rom %zu celler, vann %.2f\n", r.cells.size(), r.water);
	if (f) std::printf("%s: ligger %.2f dypt, helling %.1f / %.1f, yaw %.0f, midten %.1f %.1f\n", name.c_str(), draft(f), g(f).pose.pitch, g(f).pose.roll, g(f).pose.yaw, g(f).pose.x, g(f).pose.z);
		return f;
	}
	void done(const char *what) {
		collect();
		CHECK_MSG(errors.empty(), all(errors));
		std::printf("%s ferdig\n", what);
	}
};

static void rowboat(const std::string &src, double dt) {
	Game w(src, dt);
	const int f = w.launch("rowboat");
	if (!f) return;
	CHECK(near(w.draft(f), 1.2, 0.12) && std::fabs(w.g(f).pose.pitch) < 2 && std::fabs(w.g(f).pose.roll) < 2);
	CHECK(near(w.g(f).pose.yaw, 90, 1)); // the bow points where the player looked: north
	w.said.clear();
	w.click(f, 1, 1, 0); // the side, from the shore
	CHECK(w.told("teleport"));
	w.click(f, 2, 1, 1);
	const double z0 = w.g(f).pose.z;
	w.keys(1, 0), w.run(6);
	std::printf("robåt: %.1f blokker/s, %.1f blokker på 6 s\n", w.speed(f), z0 - w.g(f).pose.z);
	CHECK(w.speed(f) > 2 && w.speed(f) < 4.5 && z0 - w.g(f).pose.z > 8);
	CHECK(w.fx.size() == 1 && w.hud.count("speed") && w.hud.count("state"));
	const double yaw0 = w.g(f).pose.yaw;
	w.keys(0, 1), w.run(3); // D: to the right
	const double turned = std::remainder(w.g(f).pose.yaw - yaw0, 360);
	std::printf("robåt: dreide %.0f grader på 3 s\n", turned);
	CHECK(turned < -60 && turned > -150);
	w.keys(0, 0), w.run(6);
	CHECK(w.speed(f) < 0.8);
	w.keys(0, 0, false, true), w.run(0.3);
	CHECK(w.fx.empty() && w.hud.empty());
	w.stand(0, 12, 0);
	w.use(NB + "boat_hook", f, 1, 1, 0), w.run(1);
	CHECK_MSG(!w.boat(), all(w.said));
	w.done("robåt");
}

// Punkt 945: the one who rows logs out and back in: no error, and they sit at the oars again without clicking.
static void relog(const std::string &src) {
	Game w(src);
	const int f = w.launch("rowboat");
	if (!f) return;
	w.click(f, 2, 1, 1);
	ModValue id = ModValue::map();
	id.set("id", ModValue::integer(1));
	w.mm.set_players({}), w.mm.dispatch("player_left", id);
	for (int i = 0; i < 20; i++) w.mm.tick(w.step), w.set->tick(), w.collect();
	CHECK_MSG(w.errors.empty(), all(w.errors));
	w.stand(w.px, w.py, w.pz), w.mm.dispatch("player_joined", id), w.run(1);
	w.keys(1, 0), w.run(6);
	CHECK_MSG(w.speed(f) > 2, "ror ikke etter innlogging");
	w.done("utlogging");
}

static void motorboat(const std::string &src) {
	Game w(src);
	const int f = w.launch("motorboat", -60, -1.5708); // eastwards
	if (!f) return;
	CHECK(near(w.draft(f), 1.15, 0.1) && std::fabs(w.g(f).pose.pitch) < 3 && std::fabs(w.g(f).pose.roll) < 2);
	w.aboard = f, w.click(f, 5, 1, 2);
	w.keys(0, 1), w.run(2);
	CHECK(std::fabs(w.g(f).vyaw) < 0.5); // the rudder does nothing without speed
	w.keys(0, 0), w.notch(4), w.run(3);
	const double v = w.speed(f);
	std::printf("motorbåt: %.1f blokker/s, stiger %.1f grader\n", v, w.g(f).pose.pitch);
	CHECK(v > 5 && v < 11);
	w.keys(0, -1), w.run(2);
	std::printf("motorbåt: svinger %.0f grader/s, krenger %.1f\n", w.g(f).vyaw, w.g(f).pose.roll);
	CHECK(w.g(f).vyaw > 15 && w.g(f).pose.roll < 15);
	CHECK(w.fx.count("a" + std::to_string(f)) && w.fx.count("b" + std::to_string(f)));
	w.keys(0, 0, true), w.run(12);
	CHECK(w.speed(f) < 0.5);
	// Survival: no fuel, then coal.
	w.keys(0, 0), w.mode = "survival", w.look(0, 0);
	w.notch(1), w.run(1);
	CHECK(w.hud["state"].get_string("text") == "nordic_boats.hud.no_fuel" || w.speed(f) < 0.1);
	w.box["base:coal"] = 2;
	w.notch(-2), w.run(4);
	CHECK(w.speed(f) > 2 && w.box["base:coal"] == 1);
	// A jerry can from Nordic Oil: used when the coal is burnt, and the empty one stays in the box.
	w.box["base:coal"] = 0, w.box["nordic_oil:jerry_can_nordic_oil_diesel"] = 1;
	w.run(200);
	CHECK(w.box["nordic_oil:jerry_can_nordic_oil_diesel"] == 0 && w.box["nordic_oil:jerry_can"] == 1);
	w.box["nordic_oil:jerry_can"] = 0, w.box["base:coal"] = 1;
	w.keys(0, 0, true), w.run(10);
	w.keys(0, 0, false, true), w.run(0.5);
	// Not taken up with coal aboard, nor when something is built on it.
	w.aboard = 0, w.stand(0, 12, 0), w.said.clear();
	w.use(NB + "boat_hook", f, 1, 1, 0);
	CHECK(w.told("pick.cargo") && w.boat());
	w.box.clear();
	w.access->set_block({ 3, 1, 1, f }, "base:stone"), w.run(0.5);
	w.use(NB + "boat_hook", f, 1, 1, 0);
	CHECK(w.told("pick.changed"));
	w.access->set_block({ 3, 1, 1, f }, "base:air"), w.run(0.5);
	w.use(NB + "boat_hook", f, 1, 1, 0), w.run(1);
	CHECK_MSG(!w.boat(), all(w.said));
	w.done("motorbåt");
}

static void water(const std::string &src) {
	Game w(src);
	const int f = w.launch("motorboat");
	if (!f) return;
	w.aboard = f, w.click(f, 5, 1, 2);
	// Load: it lies deeper, warns, and goes under in the end.
	int n = 0;
	const double before = w.draft(f);
	bool warned = false;
	for (int y = 1; y <= 5 && w.draft(f) < 3; y++)
		for (int x = 2; x <= 4; x++) {
			for (int z = 1; z <= 3; z++) w.access->set_block({ x, y, z, f }, "base:stone"), n++;
			w.run(4);
			if (n == 9) {
				std::printf("9 stein: %.2f -> %.2f\n", before, w.draft(f));
				CHECK(w.draft(f) > before + 0.1 && w.draft(f) < 1.9);
			}
			if (warned || !has(w.said, "warn.low")) continue;
			warned = true;
			std::printf("advarsel ved %d stein, %.2f dypt\n", n, w.draft(f));
			CHECK(w.draft(f) < 2.6);
		}
	w.run(20);
	std::printf("%d stein: %.2f dypt\n", n, w.draft(f));
	CHECK(warned && w.draft(f) > 5);
	w.done("last");
}

static void hole(const std::string &src) {
	for (const bool pumped : { true, false }) {
		Game w(src);
		const int f = w.launch("motorboat");
		if (!f) return;
		w.aboard = f, w.click(f, 5, 1, 2);
		w.said.clear();
		w.access->set_block({ 3, 0, 2, f }, "base:air");
		w.run(1.5);
		CHECK(w.told("warn.flood"));
		if (pumped) {
			w.access->set_block({ 3, 0, 2, f }, NB + "hull"), w.run(0.5);
			const double deep = w.draft(f);
			int clicks = 0;
			for (; clicks < 60 && !has(w.said, "bail.dry"); clicks++) w.click(f, 1, 1, 3);
			w.run(6);
			std::printf("tettet og lenset med %d klikk: %.2f -> %.2f dypt\n", clicks, deep, w.draft(f));
			CHECK(clicks > 1 && clicks < 60 && near(w.draft(f), 1.15, 0.1));
		} else {
			w.run(60);
			std::printf("hull i bunnen i 60 s: %.2f dypt\n", w.draft(f));
			CHECK(w.draft(f) > 5);
		}
		w.done("hull");
	}
	// The rowboat stays up, awash.
	Game w(src);
	const int f = w.launch("rowboat");
	w.access->set_block({ 1, 0, 1, f }, "base:air"), w.run(40);
	std::printf("robåt med hull: %.2f dypt\n", w.draft(f));
	CHECK(w.draft(f) > 1.18 && w.draft(f) < 1.7);
	w.done("robåt med hull");
}

static void shore(const std::string &src) {
	Game w(src);
	w.stand(0, 12, -45), w.look(0, -0.6); // looks north from the edge: only ground
	w.use(NB + "rowboat");
	CHECK(w.told("place.water") && !w.boat());
	w.stand(0, 12, -34), w.look(0, -0.8); // the bow would stand on the shore
	w.use(NB + "motorboat");
	CHECK(w.told("place.shallow") && !w.boat());
	w.done("land");
}

static void hulls(const std::string &src) {
	for (const std::string name : { "cutter", "barge" }) {
		const bool cutter = name == "cutter";
		{
			Game w(src);
			const int f = w.launch(name, -50, -1.5708);
			if (!f) return;
			CHECK(w.draft(f) > 1.05 && w.draft(f) < 1.5 && std::fabs(w.g(f).pose.pitch) < 2 && std::fabs(w.g(f).pose.roll) < 1.5);
			if (cutter) {
				w.aboard = f, w.click(f, 4, 3, 3);
				w.notch(4), w.run(6);
				const double v = w.speed(f);
				w.keys(0, -1), w.run(2);
				std::printf("skøyte: %.1f blokker/s, svinger %.0f grader/s, krenger %.1f\n", v, w.g(f).vyaw, w.g(f).pose.roll);
				CHECK(v > 4 && v < 10 && w.g(f).vyaw > 8 && std::fabs(w.g(f).pose.roll) < 15);
				w.keys(0, 0, true), w.run(12), w.keys(0, 0, false, true), w.run(0.5), w.aboard = 0;
			}
			// Cargo: stone in the hold.
			int n = 0;
			for (int x = 1; x <= (cutter ? 10 : 11); x++)
				for (int z = 1; z <= 5; z++) {
					std::string b;
					w.access->get_block({ x, 1, z, f }, b);
					if (b == "base:air" && !(cutter && x < 6)) w.access->set_block({ x, 1, z, f }, "base:stone"), n++;
				}
			w.run(8);
			std::printf("%s: %d stein i lasterommet: %.2f dypt, helling %.1f / %.1f\n", name.c_str(), n, w.draft(f), w.g(f).pose.pitch, w.g(f).pose.roll);
			CHECK(n >= 20 && w.draft(f) < 2.6);
		}
		{ // a hole in one hold: the bulkhead saves it. Both: it sinks.
			Game w(src);
			const int f = w.launch(name);
			w.access->set_block({ 8, 0, 3, f }, "base:air"), w.run(60);
			std::printf("%s med hull i ett rom: %.2f dypt\n", name.c_str(), w.draft(f));
			CHECK(w.draft(f) > 1.5 && w.draft(f) < 3.5);
			w.access->set_block({ 2, 0, 3, f }, "base:air"), w.run(90);
			std::printf("%s med hull i begge: %.2f dypt\n", name.c_str(), w.draft(f));
			CHECK(w.draft(f) > 5);
		}
		Game w(src); // up again, with the lamps lit
		const int f = w.launch(name);
		w.click(f, cutter ? 12 : 0, cutter ? 7 : 3, cutter ? 3 : 1);
		std::string b;
		w.access->get_block({ cutter ? 5 : 0, cutter ? 6 : 3, 1, f }, b);
		CHECK_MSG(b == NB + (cutter ? "lantern_red" : "lantern"), b);
		w.run(0.5);
		CHECK(w.fx.count("l" + std::to_string(f)));
		w.click(f, cutter ? 5 : 0, cutter ? 6 : 3, 1), w.run(0.5);
		CHECK(!w.fx.count("l" + std::to_string(f)));
		w.use(NB + "boat_hook", f, 1, 1, 0), w.run(1);
		CHECK_MSG(!w.boat(), all(w.said));
		w.done(name.c_str());
	}
}

static const std::string ROPE = NB + "rope";

static void moor(const std::string &src) {
	Game w(src);
	const int f = w.launch("motorboat");
	if (!f) return;
	for (int y = 7; y <= 10; y++) w.access->set_block({ 5, y, 0, 0 }, "base:stone"); // a bollard
	w.said.clear();
	w.click(0, 5, 10, 0, ROPE);
	CHECK(w.told("rope.first"));
	w.click(f, 4, 1, 3, ROPE);
	CHECK(w.told("rope.start"));
	w.click(0, 5, 10, 0, ROPE);
	CHECK(w.told("rope.moored"));
	w.run(8);
	CHECK(!w.g(f).body.on && !w.g(f).body.current);
	w.click(f, 5, 1, 2);
	CHECK(w.told("seat.moored"));
	w.use(NB + "boat_hook", f, 1, 1, 0);
	CHECK(w.told("pick.roped"));
	const double before = w.draft(f), x0 = w.g(f).pose.x, z0 = w.g(f).pose.z;
	for (int x = 2; x <= 4; x++)
		for (int z = 1; z <= 3; z++) w.access->set_block({ x, 1, z, f }, "base:stone");
	w.run(12);
	std::printf("fortøyd: %.2f -> %.2f dypt med last, flyttet %.2f\n", before, w.draft(f), std::hypot(w.g(f).pose.x - x0, w.g(f).pose.z - z0));
	CHECK(w.draft(f) > before + 0.1 && !w.g(f).body.on && std::hypot(w.g(f).pose.x - x0, w.g(f).pose.z - z0) < 0.3);
	w.said.clear();
	w.click(f, 4, 1, 3, ROPE), w.click(f, 4, 1, 3, ROPE), w.run(1);
	CHECK(w.told("rope.loose") && w.g(f).body.on && w.g(f).body.current);
	w.click(f, 4, 1, 3, ROPE), w.click(0, 60, 10, 0, ROPE);
	CHECK(w.told("rope.far"));
	w.done("fortøyning");
}

static void tow(const std::string &src, bool barge_first) {
	Game w(src);
	int boat = 0, barge = 0;
	for (int i = 0; i < 2; i++) {
		const bool b = (i == 0) == barge_first;
		const int f = w.launch(b ? "barge" : "cutter", b ? -62 : -42, -1.5708);
		if (!f) return;
		(b ? barge : boat) = f, w.other = f;
	}
	w.said.clear();
	w.click(boat, 0, 3, 3, ROPE), w.click(barge, 12, 2, 3, ROPE);
	CHECK(w.told("rope.tow"));
	w.aboard = boat, w.click(boat, 4, 3, 3);
	w.notch(4);
	double low = 99, high = 0;
	const auto gap = [&] { return std::hypot(w.g(boat).pose.x - w.g(barge).pose.x, w.g(boat).pose.z - w.g(barge).pose.z); };
	for (int i = 0; i < 16; i++) w.run(0.5), low = std::min(low, gap()), high = std::max(high, gap());
	std::printf("slep (%s først): båt %.1f, lekter %.1f blokker/s, avstand %.1f-%.1f\n", barge_first ? "lekter" : "båt", w.speed(boat), w.speed(barge), low, high);
	CHECK(w.speed(boat) > 2.5 && near(w.speed(boat), w.speed(barge), 1) && low > 12 && high < 24);
	w.keys(0, -1), w.run(5), w.keys(0, 0), w.run(2);
	const double off = std::remainder(w.g(boat).pose.yaw - w.g(barge).pose.yaw, 360);
	std::printf("slep: etter sving %.0f mot %.0f grader, lekter krenger %.1f\n", w.g(boat).pose.yaw, w.g(barge).pose.yaw, w.g(barge).pose.roll);
	CHECK(w.g(boat).pose.yaw > 30 && std::fabs(off) < 65);
	w.keys(0, 0, true), w.run(15);
	std::printf("slep: stoppet, båt %.1f, lekter %.1f blokker/s, avstand %.1f\n", w.speed(boat), w.speed(barge), gap());
	CHECK(w.speed(boat) < 0.8 && gap() > 7.5); // not into the boat
	w.keys(0, 0, false, true), w.run(0.5);
	w.said.clear();
	w.click(barge, 12, 2, 3, ROPE), w.click(barge, 12, 2, 3, ROPE);
	CHECK(w.told("rope.loose"));
	w.done("slep");
}

// The rest of a jerry can is still in the engine when the world is opened again: the boat drives with an empty box.
static void can_saved(const std::string &src) {
	const std::string dir = (std::filesystem::temp_directory_path() / "nordic_boats_can").string();
	std::filesystem::remove_all(dir), std::filesystem::create_directories(dir);
	int f = 0;
	{
		Game w(src, 0.05, dir);
		f = w.launch("motorboat", -60, -1.5708);
		w.mode = "survival", w.look(0, 0), w.box["nordic_oil:jerry_can_nordic_oil_diesel"] = 1;
		w.aboard = f, w.click(f, 5, 1, 2), w.notch(2), w.run(4);
		CHECK(w.speed(f) > 2 && w.box["nordic_oil:jerry_can_nordic_oil_diesel"] == 0);
		w.keys(0, 0, true), w.run(10);
	}
	Game w(src, 0.05, dir, false, true);
	w.wait_loaded();
	w.mode = "survival", w.look(0, 0), w.run(3);
	w.aboard = f, w.click(f, 5, 1, 2), w.notch(2), w.run(4);
	std::printf("kanna etter ny start: %.1f blokker/s\n", w.speed(f));
	CHECK_MSG(w.speed(f) > 2, w.hud["state"].get_string("text"));
	w.done("kanna huskes");
}

// Out of the world and in again: moored and towing as before.
static void reload(const std::string &src) {
	const std::string dir = (std::filesystem::temp_directory_path() / "nordic_boats_reload").string();
	std::filesystem::remove_all(dir), std::filesystem::create_directories(dir);
	int moored = 0, tug = 0, barge = 0;
	size_t lamps = 0;
	{
		Game w(src, 0.05, dir);
		moored = w.launch("motorboat");
		w.access->set_block({ 5, 10, -9, 0 }, "base:stone");
		w.click(moored, 4, 1, 3, ROPE), w.click(0, 5, 10, -9, ROPE);
		w.other = moored, barge = w.launch("barge", -62, -1.5708);
		w.stand(-42, 12, 0), w.look(-1.5708, -0.6), w.use(NB + "cutter"), w.run(8);
		for (int f : w.set->subgrid_frames()) if (w.g(f).tag == "cutter") tug = f;
		CHECK(tug);
		w.said.clear();
		w.click(tug, 0, 3, 3, ROPE), w.click(barge, 12, 2, 3, ROPE);
		CHECK(w.told("rope.tow"));
		for (int x = 0; x < 15 && !lamps; x++)
			for (int y = 0; y < 14 && !lamps; y++)
				for (int z = 0; z < 7 && !lamps; z++)
					if (std::string b; w.access->get_block({ x, y, z, tug }, b) && b == NB + "lantern_off") w.click(tug, x, y, z), lamps = 1;
		w.run(4);
		std::printf("lys: %zu\n", w.fx.count("l" + std::to_string(tug)));
		lamps = w.fx.count("l" + std::to_string(tug));
		CHECK(lamps == 1);
	}
	Game w(src, 0.05, dir, false, true);
	w.wait_loaded();
	w.run(6);
	CHECK(w.fx.count("l" + std::to_string(tug)) == lamps);
	CHECK(w.set->subgrid(moored) && w.set->subgrid(tug) && w.set->subgrid(barge));
	if (failures) return;
	CHECK(!w.g(moored).body.on);
	w.said.clear();
	w.click(moored, 5, 1, 2);
	CHECK(w.told("seat.moored"));
	w.aboard = tug, w.click(tug, 4, 3, 3), w.notch(4), w.run(8);
	std::printf("inn i verdenen igjen: båt %.1f, lekter %.1f blokker/s\n", w.speed(tug), w.speed(barge));
	CHECK(w.speed(tug) > 2.5 && near(w.speed(tug), w.speed(barge), 1));
	w.keys(0, 0, false, true), w.run(0.5), w.said.clear();
	w.click(moored, 4, 1, 3, ROPE), w.click(moored, 4, 1, 3, ROPE);
	CHECK(w.told("rope.loose"));
	w.done("inn igjen");
}

// A hull the player built, the bow in each of the four directions: measured, launched, driven, set down as blocks and launched again.
static void own(const std::string &src) {
	const struct { const char *turn; int ax, az; } WAYS[4] = { { "_re", 1, 0 }, { "_rn", 0, -1 }, { "_rw", -1, 0 }, { "", 0, 1 } };
	for (const auto &way : WAYS) {
		const std::string dir = (std::filesystem::temp_directory_path() / ("nordic_boats_own" + std::string(way.turn))).string();
		std::filesystem::remove_all(dir), std::filesystem::create_directories(dir);
		int f = 0;
		BlockPos helm{ -way.ax * 2, 9, -way.az * 2, 0 };
		{
			Game w(src, 0.05, dir);
			// 9 long and 5 wide, two high around an open hold, in the water, on a slip.
			const auto put = [&](int along, int y, int across, const std::string &id) {
				return w.access->set_block({ along * way.ax + across * way.az, y, along * way.az + across * way.ax, 0 }, id);
			};
			for (int a = -4; a <= 4; a++)
				for (int c = -2; c <= 2; c++) {
					put(a, 8, c, NB + "hull");
					if (std::abs(a) == 4 || std::abs(c) == 2) put(a, 9, c, NB + "hull"), put(a, 10, c, NB + "hull");
					else put(a, 9, c, "base:air");
				}
			put(0, 7, 0, NB + "slip");
			put(-2, 9, 0, NB + "helm" + way.turn), put(-3, 9, 1, NB + "engine");
			w.run(0.5), w.said.clear();
			w.click(0, helm.x, 9, helm.z);
			CHECK(w.told("own.ready") && !w.boat());
			w.click(0, helm.x, 9, helm.z), w.run(4);
			CHECK(w.told("own.launched"));
			f = w.boat();
			CHECK(f);
			if (!f) return;
			std::string b;
			w.access->get_block({ 0, 7, 0, 0 }, b);
			CHECK_MSG(b == "base:water", b); // the slip is gone
			w.access->get_block({ 0, 8, 0, 0 }, b);
			CHECK_MSG(b == "base:water", b); // and the sea has closed
			std::printf("eget skrog%s: %.2f dypt, helling %.1f / %.1f\n", way.turn, w.draft(f), w.g(f).pose.pitch, w.g(f).pose.roll);
			CHECK(w.draft(f) > 0.8 && w.draft(f) < 2 && std::fabs(w.g(f).pose.pitch) < 5 && std::fabs(w.g(f).pose.roll) < 5);
		}
		Game w(src, 0.05, dir); // the bow is remembered
		w.run(2);
		CHECK(w.set->subgrid(f));
		if (failures) return;
		const auto cell = [&] { // the helm in the boat's own cells
			const double lx = way.ax ? 9 : 5, lz = way.ax ? 5 : 9;
			return BlockPos{ int(lx / 2 - way.ax * 2), 1, int(lz / 2 - way.az * 2), f };
		};
		const BlockPos h = cell();
		w.aboard = f, w.click(f, h.x, h.y, h.z);
		CHECK(w.hud.empty() || w.hud.count("speed"));
		const double x0 = w.g(f).pose.x, z0 = w.g(f).pose.z;
		w.notch(4), w.run(2);
		const double dx = w.g(f).pose.x - x0, dz = w.g(f).pose.z - z0, fwd = dx * way.ax + dz * way.az, off = std::fabs(dx * way.az) + std::fabs(dz * way.ax);
		std::printf("eget skrog%s: %.1f blokker fram, %.1f til siden, %.1f blokker/s\n", way.turn, fwd, off, w.speed(f));
		CHECK(fwd > 10 && off < 3 && w.speed(f) > 3);
		w.keys(0, 1), w.run(1.5);
		std::printf("eget skrog%s: svinger %.0f grader/s, krenger %.1f / %.1f\n", way.turn, w.g(f).vyaw, w.g(f).pose.pitch, w.g(f).pose.roll);
		CHECK(w.g(f).vyaw < -5); // D: to the right
		w.keys(0, 0, true), w.run(12);
		w.keys(0, 0, false, true), w.run(4);
		w.aboard = 0, w.stand(0, 12, 0), w.said.clear();
		w.use(NB + "boat_hook", f, h.x, h.y, h.z), w.run(1);
		CHECK(w.told("own.landed") && !w.boat());
		int n = 0;
		for (int x = -70; x <= 70; x++)
			for (int z = -40; z <= 40; z++)
				for (int y = 5; y <= 13; y++) {
					std::string b;
					w.access->get_block({ x, y, z, 0 }, b);
					if (b.rfind(NB, 0) != 0) continue;
					n++;
					if (b.rfind(NB + "helm", 0) == 0) helm = { x, y, z, 0 };
				}
		CHECK_MSG(n == 45 + 2 * 24 + 2, std::to_string(n));
		w.click(0, helm.x, helm.y, helm.z);
		CHECK(w.told("own.ready"));
		w.done("eget skrog");
	}
	Game w(src);
	w.access->set_block({ 0, 14, -45, 0 }, NB + "helm"), w.run(0.5), w.click(0, 0, 14, -45);
	CHECK(w.told("own.dry")); // it floats, but there is no water
	for (int i = 0; i < 70; i++) w.access->set_block({ i - 30, 11, 0, 0 }, NB + "hull");
	w.access->set_block({ 0, 12, 0, 0 }, NB + "helm"), w.run(0.5), w.click(0, 0, 12, 0);
	CHECK(w.told("own.too_big"));
	w.done("egne skrog som ikke går");
}

// Launched in a river: the river closes behind it and takes it along. Then a big ship is set down as blocks.
static void own_river(const std::string &src) {
	Game w(src);
	for (int x = -70; x <= 70; x++)
		for (int z = -40; z <= 40; z++) w.access->set_block({ x, 9, z, 0 }, RIVER);
	const auto build = [&](int y, int wide, int long_) {
		for (int x = -wide; x <= wide; x++)
			for (int z = -long_; z <= long_; z++) {
				w.access->set_block({ x, y, z, 0 }, NB + "hull");
				if (std::abs(x) == wide || std::abs(z) == long_) w.access->set_block({ x, y + 1, z, 0 }, NB + "hull"), w.access->set_block({ x, y + 2, z, 0 }, NB + "hull");
			}
		w.access->set_block({ 0, y + 1, 1, 0 }, NB + "helm");
	};
	build(8, 2, 4);
	w.access->set_block({ 0, 7, 0, 0 }, NB + "slip"), w.access->set_block({ 3, 9, 0, 0 }, NB + "slip");
	w.run(0.5), w.said.clear();
	w.click(0, 0, 9, 1);
	CHECK(w.told("own.ready"));
	w.click(0, 0, 9, 1), w.run(3);
	const int f = w.boat();
	CHECK(f);
	if (!f) return;
	int wrong = 0;
	std::string b;
	for (int x = -8; x <= 8; x++)
		for (int z = -8; z <= 8; z++) w.access->get_block({ x, 9, z, 0 }, b), wrong += b != RIVER;
	CHECK_MSG(!wrong, std::to_string(wrong));
	w.access->get_block({ 0, 7, 0, 0 }, b);
	CHECK_MSG(b == "base:water", b);
	const double z0 = w.g(f).pose.z;
	w.run(15);
	std::printf("eget skrog i elv: %.2f dypt, drev %.1f blokker på 15 s\n", w.draft(f), w.g(f).pose.z - z0);
	CHECK(w.g(f).pose.z - z0 > 5 && !has(w.said, "warn.low"));
	w.other = f;
	w.set->teleport_subgrid(f, "", { 0, -60, w.g(f).pose.y, 0, 0 });
	build(9, 10, 30), w.run(0.5), w.said.clear();
	w.click(0, 0, 10, 1);
	CHECK(w.told("own.ready"));
	w.click(0, 0, 10, 1), w.run(4);
	const int big = w.boat();
	CHECK(big);
	w.said.clear(), w.stand(40, 12, 0);
	w.use(NB + "boat_hook", big, 10, 1, 31), w.run(2);
	std::printf("21 x 61: %s\n", all(w.said).c_str());
	CHECK(w.told("own.landed") && !w.boat());
	w.done("egne skrog i elv");
}

// With Nordic Logistics: water from the quay through the hatch into the tank aboard, out again at an unloader, and nothing under way.
static void dock_fluid(const std::string &src) {
	Game w(src, 0.05, "", true);
	const int f = w.launch("motorboat", -60, -1.5708);
	if (!f) return;
	const auto tank = [&](BlockPos p, double add) {
		ModValue e = ModValue::map(), at = xyz(p.x, p.y, p.z);
		at.set("frame", ModValue::integer(p.frame)), e.set("at", at);
		if (add > 0) e.set("add", ModValue::number(add));
		w.collect(), w.said.clear();
		e.set("name", ModValue::string("tank")), w.mm.dispatch("command", e);
		w.collect();
		return w.said.empty() ? -1 : std::atof(w.said.back().c_str());
	};
	const BlockPos hatch{ 2, 1, 1, f }, inside{ 2, 1, 2, f };
	w.access->set_block(hatch, NB + "fluid_hatch"), w.access->set_block(inside, "nordic_logistics:tank"), w.run(3);
	const BlockPos quay{ int(std::floor(w.g(f).pose.x - w.g(f).px + 2)), 10, int(std::floor(w.g(f).pose.z - 4)), 0 };
	w.access->set_block(quay, NB + "dock_fluid_loader"), w.run(2);
	CHECK(near(tank(quay, 10), 10, 0.01));
	w.aboard = f, w.said.clear(), w.run(1.5);
	CHECK(w.told("dock.loading"));
	w.run(15);
	std::printf("væske: kai %.2f, luke %.2f, tank %.2f\n", tank(quay, 0), tank(hatch, 0), tank(inside, 0));
	CHECK(tank(inside, 0) > 9 && near(tank(quay, 0) + tank(hatch, 0) + tank(inside, 0), 10, 0.01));
	w.access->set_block(quay, "base:air"), w.run(0.5), w.access->set_block(quay, NB + "dock_fluid_unloader");
	w.run(15);
	std::printf("væske: kai %.2f, luke %.2f, tank %.2f\n", tank(quay, 0), tank(hatch, 0), tank(inside, 0));
	CHECK(tank(quay, 0) > 9);
	w.done("væske ved kai");
}

// The steering computer: the player drives from one quay to the other once, and the boat sails there and back, with load and in a current.
static void routes(const std::string &src, bool river, const std::string &name = "motorboat") {
	const bool big = name == "cutter";
	const BlockPos helm = big ? BlockPos{ 4, 3, 3, 0 } : BlockPos{ 5, 1, 2, 0 }, computer = big ? BlockPos{ 2, 3, 4, 0 } : BlockPos{ 5, 2, 0, 0 };
	const std::string dir = (std::filesystem::temp_directory_path() / ("nordic_boats_routes" + name + (river ? "r" : ""))).string();
	std::filesystem::remove_all(dir), std::filesystem::create_directories(dir);
	auto first = std::make_unique<Game>(src, 0.05, dir);
	Game &w = *first;
	if (river)
		for (int x = -70; x <= 70; x++)
			for (int z = -40; z <= 40; z++) w.access->set_block({ x, 9, z, 0 }, RIVER);
	const int f = w.launch(name, -40, -1.5708); // eastwards
	if (!f) return;
	w.access->set_block({ computer.x, computer.y, computer.z, f }, NB + "steering_computer"), w.run(1);
	const auto sign = [&](int side) {
		const BlockPos at{ int(std::floor(w.g(f).pose.x)), 11, int(std::floor(w.g(f).pose.z)) + side, 0 };
		w.access->set_block(at, "base:stone"), w.access->set_block({ at.x, 12, at.z, 0 }, NB + "harbor_sign"), w.run(0.2);
		return "0/" + std::to_string(at.x) + "/12/" + std::to_string(at.z);
	};
	const std::string a = sign(-5);
	w.aboard = f, w.click(f, helm.x, helm.y, helm.z), w.run(2.2);
	w.notch(4), w.run(2), w.keys(0, 1), w.run(1), w.keys(0, 0), w.run(river ? 0.5 : 1.5), w.keys(0, -1), w.run(1), w.keys(0, 0, true), w.run(6), w.keys(0, 0);
	const std::string b = sign(river ? 5 : -5);
	w.keys(0, 0, false, true), w.run(0.15);
	const double bx = w.g(f).pose.x, bz = w.g(f).pose.z, byaw = w.g(f).pose.yaw;
	CHECK(w.told("auto.learned"));
	const auto press = [&](const char *button, const std::string &row = "") {
		ModValue e = ModValue::map(), v = ModValue::map();
		v.set("wait", ModValue::number(10));
		e.set("player", ModValue::integer(1)), e.set("window", ModValue::string("auto")), e.set("button", ModValue::string(button)), e.set("values", v);
		if (!row.empty()) e.set("row", ModValue::string(row));
		w.mm.dispatch("ui_action", e), w.run(0.2);
	};
	w.click(f, computer.x, computer.y, computer.z), press("add", a), press("add", b), press("go");
	CHECK_MSG(w.errors.empty() && w.said.empty(), all(w.errors) + all(w.said));
	if (!river && !big) { // another boat lies just past the quay: it still sails all the way in
		w.aboard = 0, w.other = f;
		const int moored = w.launch(name, 30, -1.5708);
		const double len = w.g(f).sx - 0.8, r = byaw * 3.14159265 / 180;
		std::printf("ved plassen %.1f %.1f, %.0f grader, annen båt %.1f foran\n", bx, bz, byaw, len);
		w.set->teleport_subgrid(moored, "", tnx::SubgridPose{ 0, bx + std::cos(r) * len, w.g(moored).pose.y, bz - std::sin(r) * len, byaw });
		w.run(3);
	}
	w.aboard = 0, w.stand(bx, 12, bz + 20);
	const auto load = [&](int from, int to) {
		for (int i = from; i < to; i++) w.access->set_block({ 2 + i % 3, 1 + i / 9, 1 + i / 3 % 3, f }, "base:stone");
	};
	if (!big) load(0, 6);
	double far = 0, still = 0;
	int stops = 0;
	for (int s = 0; s < 260 && stops < 2; s++) {
		w.run(1);
		const auto &p = w.g(f).pose;
		far = std::max(far, std::hypot(p.x - bx, p.z - bz));
		if (std::getenv("SPOR")) std::printf("  %d: %.1f %.1f yaw %.0f fart %.1f\n", s, p.x, p.z, p.yaw, w.speed(f));
		still = w.speed(f) < 0.05 && std::fabs(w.g(f).vyaw) < 0.5 ? still + 1 : 0;
		if (still != 4) continue;
		stops++;
		std::printf("rute med %s%s: stopp %d etter %d s, %.2f fra plassen, %.0f grader feil\n", name.c_str(), river ? " i elv" : "", stops, s,
				stops == 1 ? 0.0 : std::hypot(p.x - bx, p.z - bz), stops == 1 ? 0.0 : std::fabs(std::remainder(p.yaw - byaw, 360)));
	}
	CHECK(stops == 2 && far > 25);
	CHECK(std::hypot(w.g(f).pose.x - bx, w.g(f).pose.z - bz) < 0.6 && std::fabs(std::remainder(w.g(f).pose.yaw - byaw, 360)) < 7);
	if (river) { // too heavy for the current: it says so to those aboard
		load(6, 20), w.aboard = f, w.said.clear();
		for (int i = 0; i < 60 && !has(w.said, "auto.stuck"); i++) w.run(1);
		CHECK(w.told("auto.stuck"));
	}
	if (river || big || failures) return w.done("rute");
	// Something in the way: it stops in front of it, and sails on when it is gone.
	for (int i = 0; i < 60 && !(w.g(f).pose.x < 5 && w.speed(f) > 3); i++) w.run(0.5);
	const int wall = int(w.g(f).pose.x) - 18;
	const auto build = [&](const std::string &block) {
		for (int z = -12; z <= 20; z++) w.access->set_block({ wall, 10, z, 0 }, block);
	};
	build("base:stone"), w.run(12);
	std::printf("hindring: ligger %.1f fra den, fart %.2f\n", w.g(f).pose.x - wall, w.speed(f));
	CHECK(w.speed(f) < 0.2 && w.g(f).pose.x > wall + 4.5);
	build("base:air"), w.run(6);
	const double x = w.g(f).pose.x, y = w.g(f).pose.y, kg = w.g(f).body.mass;
	CHECK(x < wall + 4);
	// The world is closed under way: it sails on when it opens again.
	first.reset();
	Game again(src, 0.05, dir, false, true);
	CHECK_MSG(near(again.g(f).pose.y, y, 0.3), std::to_string(again.g(f).pose.y - y));
	again.wait_loaded();
	again.run(2);
	std::printf("åpnet igjen: %.0f kg mot %.0f, dybde %.2f mot %.2f\n", again.g(f).body.mass, kg, again.draft(f), 10 - y);
	CHECK(near(again.g(f).body.mass, kg, 1) && near(again.g(f).pose.y, y, 0.3));
	int calm = 0, s = 0;
	for (; s < 120 && calm < 5; s++) again.run(1), calm = again.speed(f) < 0.05 && std::fabs(again.g(f).vyaw) < 0.5 ? calm + 1 : 0;
	std::printf("inn igjen: %.1f -> %.1f på %d s\n", x, again.g(f).pose.x, s);
	CHECK(near(again.g(f).pose.x, -30.5, 1));
	again.done("rute");
}

// Sails: the pull at each angle to the wind, the list, the cloth on the lee side, up and down, and together with an engine.
static void sails(const std::string &src) {
	{
		Game w(src);
		w.wind(0, 1, 8);
		const int f = w.launch("sailboat", -62, -1.5708); // eastwards
		if (!f) return;
		CHECK(near(w.draft(f), 1.15, 0.15) && std::fabs(w.g(f).pose.pitch) < 3 && std::fabs(w.g(f).pose.roll) < 2);
		CHECK(w.count(f, "sail") == 27);
		const auto at = [&](double x, double yaw) { w.set->teleport_subgrid(f, "", { 0, x, w.g(f).pose.y, 0, yaw }); };
		w.aboard = f, w.click(f, 2, 1, 2), w.keys(0, 0, true), w.run(1), w.keys(0, 0);
		std::printf("nede: %d ruller, %d fall\n", w.count(f, "sail_roll"), w.count(f, "sail_line"));
		CHECK(w.count(f, "sail") == 0 && w.count(f, "sail_roll") == 7 && w.count(f, "sail_line") == 20 && w.speed(f) < 0.3);
		w.notch(4), w.run(9);
		std::printf("seil, vind inn fra siden: %.1f blokker/s, krenger %.1f, stiger %.1f, drift %.1f\n", w.speed(f), w.g(f).pose.roll, w.g(f).pose.pitch, w.g(f).pose.z);
		CHECK(w.speed(f) > 4 && w.speed(f) < 9 && w.count(f, "sail") == 27 && std::fabs(w.g(f).pose.roll) > 1 && std::fabs(w.g(f).pose.roll) < 12);
		CHECK(w.hud["wind"].get_string("text") == "nordic_boats.hud.wind" && w.hud["wind"].find("args")->get_string("from") == "nordic_boats.wind.port");
		const double roll = w.g(f).pose.roll;
		at(-50, 0), w.wind(0, -1, 8), w.run(5);
		CHECK(w.count(f, "sail_rn") == 27 && w.g(f).pose.roll * roll < 0); // over on the other side
		at(-50, 0), w.wind(-1, 0, 8), w.run(12);
		std::printf("rett mot vinden: %.1f blokker/s\n", w.speed(f));
		CHECK(w.speed(f) < 0.8 && w.hud["wind"].get_string("text") == "nordic_boats.hud.irons");
		at(-50, 0);
		const double yaw = w.g(f).pose.yaw;
		w.keys(0, -1), w.run(7), w.keys(0, 0), w.run(6); // it can still turn out of it, and sails
		std::printf("ut av vindøyet: svingte %.0f grader, %.1f blokker/s\n", std::remainder(w.g(f).pose.yaw - yaw, 360), w.speed(f));
		CHECK(std::remainder(w.g(f).pose.yaw - yaw, 360) > 45 && w.speed(f) > 2);
		w.keys(0, 0, true), w.run(12);
		CHECK(w.count(f, "sail") + w.count(f, "sail_rn") == 0 && w.speed(f) < 0.4);
		w.keys(0, 0);
		at(0, 0);
		w.notch(-1), w.run(4);
		std::printf("staker bakover: %.2f blokker/s\n", w.speed(f));
		CHECK(w.g(f).pose.x < -0.5 && w.speed(f) > 0.3 && w.speed(f) < 2);
		at(-60, 0), w.notch(1), w.said.clear(), w.wind(0, 1, 30), w.notch(4), w.run(8); // a storm
		std::printf("storm: %.1f blokker/s, krenger %.1f, %.2f dypt\n", w.speed(f), w.g(f).pose.roll, w.draft(f));
		CHECK(w.speed(f) < 9.5 && std::fabs(w.g(f).pose.roll) < 16 && !has(w.said, "warn.flood") && !has(w.said, "warn.low"));
		w.keys(0, 0, false, true), w.run(1); // nobody at the helm: they come down
		CHECK(w.count(f, "sail") == 0 && !w.hud.count("wind"));
		w.wind(0, 1, 0), w.run(15);
		w.aboard = 0, w.stand(0, 12, 0), w.said.clear();
		w.click(f, 4, 4, 2), w.run(0.5);
		CHECK(w.count(f, "sail") == 27);
		w.use(NB + "boat_hook", f, 1, 1, 0), w.run(1);
		CHECK_MSG(!w.boat(), all(w.said));
		w.done("seilbåt");
	}
	{ // a sail on a motorboat with an empty fuel box
		Game w(src);
		w.wind(1, 0, 10);
		const int f = w.launch("motorboat", -60, -1.5708);
		for (int y = 3; y <= 5; y++)
			for (int z = 1; z <= 3; z++) w.access->set_block({ 5, y, z, f }, NB + "sail_roll_re");
		w.mode = "survival", w.look(0, 0), w.run(0.5);
		w.aboard = f, w.click(f, 5, 1, 2), w.run(1);
		CHECK_MSG(!w.hud.count("wind"), w.hud["wind"].get_string("text"));
		w.click(f, 5, 4, 1), w.run(8);
		std::printf("motorbåt med ni seil: %.1f blokker/s uten brensel\n", w.speed(f));
		CHECK(w.speed(f) > 1.5 && w.count(f, "sail_re") == 9 && w.hud.count("wind"));
		w.keys(0, 0, true), w.run(8);
		CHECK(w.speed(f) < 0.4);
		w.done("motor og seil");
	}
	// Own hulls with the bow in local -z and +z: the wind takes them forwards and lays them over to leeward.
	for (const int way : { -1, 1 }) {
		Game w(src);
		for (int x = -2; x <= 2; x++)
			for (int z = -4; z <= 4; z++) {
				w.access->set_block({ x, 8, z, 0 }, NB + "hull");
				const bool side = std::abs(x) == 2 || std::abs(z) == 4;
				for (int y = 9; y <= 10; y++) w.access->set_block({ x, y, z, 0 }, side ? NB + "hull" : "base:air");
			}
		w.access->set_block({ 0, 9, -2 * way, 0 }, NB + (way < 0 ? "helm_rn" : "helm"));
		for (int y = 9; y <= 14; y++) w.access->set_block({ 0, y, 0, 0 }, NB + "mast");
		for (int y = 12; y <= 14; y++)
			for (int z = 1; z <= 3; z++) w.access->set_block({ 0, y, z, 0 }, NB + "sail_re"), w.access->set_block({ 0, y, -z, 0 }, NB + "sail_re");
		w.run(0.5), w.click(0, 0, 9, -2 * way), w.click(0, 0, 9, -2 * way), w.run(4);
		const int f = w.boat();
		CHECK_MSG(f, all(w.said));
		if (!f) return;
		w.wind(-1, 0, 8);
		w.aboard = f, w.click(f, 2, 1, 4 - 2 * way), w.run(0.3);
		const double z0 = w.g(f).pose.z;
		w.notch(4), w.run(2);
		double side[3], mid[3];
		w.g(f).to_parent_at(w.g(f).pose, 0, 1, 4.5, side), w.g(f).to_parent_at(w.g(f).pose, 5, 1, 4.5, mid);
		std::printf("eget skrog med seil (%d): %.1f blokker fram, %.1f blokker/s, lav side %.2f\n", way, (w.g(f).pose.z - z0) * way, w.speed(f), mid[1] - side[1]);
		CHECK((w.g(f).pose.z - z0) * way > 6 && w.count(f, "sail_rw") == 18 && mid[1] - side[1] > 0.05);
		w.done("eget skrog med seil");
	}
}

struct Way { double x, z, yaw; };
// Straight pieces with quarter turns between them, a point for every second block.
static std::vector<Way> way_of(const std::vector<std::pair<double, double>> &corners, double radius) {
	std::vector<Way> out;
	double x = corners[0].first, z = corners[0].second;
	for (size_t i = 1; i < corners.size(); i++) {
		const bool last = i + 1 == corners.size();
		const double dx = corners[i].first - x, dz = corners[i].second - z, d = std::hypot(dx, dz) - (last ? 0 : radius), l = std::hypot(dx, dz), yaw = std::atan2(-dz, dx);
		for (double s = 0; s < d; s += 2) out.push_back({ x + dx / l * s, z + dz / l * s, yaw * 180 / M_PI });
		x += dx / l * d, z += dz / l * d;
		if (last) { out.push_back({ x, z, yaw * 180 / M_PI }); break; }
		const double turn = std::remainder(std::atan2(-(corners[i + 1].second - corners[i].second), corners[i + 1].first - corners[i].first) - yaw, 2 * M_PI), side = turn > 0 ? 1 : -1;
		const double cx = x - side * std::sin(yaw) * radius, cz = z - side * std::cos(yaw) * radius;
		const int n = int(std::ceil(std::fabs(turn) * radius / 2));
		for (int k = 1; k <= n; k++) {
			const double h = yaw + turn * k / n;
			if (k < n) out.push_back({ cx + side * std::sin(h) * radius, cz + side * std::cos(h) * radius, h * 180 / M_PI });
			else x = cx + side * std::sin(h) * radius, z = cz + side * std::cos(h) * radius;
		}
	}
	return out;
}

// The computer learns the ways (the boat is led along them with the player at the helm) and sails between the two harbours.
static bool teach(Game &w, int f, const std::vector<std::vector<Way>> &ways, BlockPos helm, BlockPos computer) {
	const std::vector<Way> &way = ways[0];
	const auto lay = [&](const Way &p, double speed = 0) {
		w.set->teleport_subgrid(f, "", { 0, p.x, w.g(f).pose.y, p.z, p.yaw });
		const double v[3] = { speed * std::cos(p.yaw / 180 * M_PI), 0, -speed * std::sin(p.yaw / 180 * M_PI) }, spin[3] = {};
		w.set->set_velocity(f, "", v, spin);
	};
	w.access->set_block({ computer.x, computer.y, computer.z, f }, NB + "steering_computer");
	std::string keys[2];
	for (int i = 0; i < 2; i++) {
		const Way &p = i ? way.back() : way.front();
		const BlockPos at{ int(std::floor(p.x)), 12, int(std::floor(p.z)) - 6, 0 }; // upstream, so a tow does not drift onto it
		w.access->set_block({ at.x, 11, at.z, 0 }, "base:stone"), w.access->set_block(at, NB + "harbor_sign");
		keys[i] = "0/" + std::to_string(at.x) + "/12/" + std::to_string(at.z);
	}
	lay(way.front()), w.run(2);
	w.aboard = f, w.click(f, helm.x, helm.y, helm.z), w.run(1.2);
	w.said.clear();
	for (const auto &leg : ways) {
		for (const Way &p : leg) lay(p, 4), w.run(0.5);
		lay(leg.back());
		w.keys(0, 0, false, true), w.run(0.4), w.click(f, helm.x, helm.y, helm.z), w.run(1.2); // ashore and back: it lies at the quay
	}
	w.keys(0, 0, false, true), w.run(0.3);
	CHECK(w.told("auto.learned"));
	const auto press = [&](const char *button, const std::string &row = "") {
		ModValue e = ModValue::map(), v = ModValue::map();
		v.set("wait", ModValue::number(8));
		e.set("player", ModValue::integer(1)), e.set("window", ModValue::string("auto")), e.set("button", ModValue::string(button)), e.set("values", v);
		if (!row.empty()) e.set("row", ModValue::string(row));
		w.mm.dispatch("ui_action", e), w.run(0.2);
	};
	w.said.clear(), w.click(f, computer.x, computer.y, computer.z), press("add", keys[0]), press("add", keys[1]), press("go");
	CHECK_MSG(w.errors.empty() && w.said.empty(), all(w.errors) + all(w.said));
	w.aboard = 0, w.stand(0, 30, 39);
	return failures == 0;
}

// Sails until it has lain still at `stops` quays, or gives up.
static int sail_on(Game &w, int f, const std::vector<Way> &quays, int stops, int seconds, const std::function<void(int)> &each = {}) {
	int done = 0;
	double still = 0;
	for (int s = 0; s < seconds && done < stops; s++) {
		w.run(1);
		if (each) each(s);
		const auto &p = w.g(f).pose;
		if (std::getenv("SPOR")) std::printf("  %d: %.1f %.1f yaw %.0f fart %.1f\n", s, p.x, p.z, p.yaw, w.speed(f));
		still = w.speed(f) < 0.05 && std::fabs(w.g(f).vyaw) < 0.5 ? still + 1 : 0;
		const Way &q = quays[size_t(done) % 2];
		const double off = std::hypot(p.x - q.x, p.z - q.z);
		if (still < 4 || off > 1.2) continue;
		done++;
		std::printf("  stopp %d etter %d s, %.2f fra plassen, %.0f grader feil\n", done, s, off, std::fabs(std::remainder(p.yaw - q.yaw, 360)));
	}
	return done;
}

static void canal(const std::string &src, int half) {
	Game w(src);
	const std::vector<Way> way = way_of({ { -50, 10 }, { -10, 10 }, { -10, -25 }, { 30, -25 } }, 12);
	const int f = w.launch("motorboat", -50, -1.5708);
	if (!f) return;
	w.stand(-50, 12, 0);
	// Stone everywhere but the canal itself.
	for (int x = -70; x <= 70; x++)
		for (int z = -40; z <= 40; z++) {
			double best = 1e9;
			for (size_t i = 1; i < way.size(); i++) {
				const double ax = way[i - 1].x, az = way[i - 1].z, dx = way[i].x - ax, dz = way[i].z - az, px = x + 0.5 - ax, pz = z + 0.5 - az;
				const double t = std::clamp((px * dx + pz * dz) / (dx * dx + dz * dz), 0.0, 1.0);
				best = std::min(best, std::hypot(px - dx * t, pz - dz * t));
			}
			const bool ends = best < 1e9 && (std::hypot(x + 0.5 + 50, z + 0.5 - 10) < 8 || std::hypot(x + 0.5 - 30, z + 0.5 + 25) < 8);
			if (best > half + 0.01 && !ends) for (int y = 6; y <= 10; y++) w.access->set_block({ x, y, z, 0 }, "base:stone");
		}
	if (!teach(w, f, { way }, { 5, 1, 2, 0 }, { 5, 2, 0, 0 })) return;
	const int n = sail_on(w, f, { way.front(), way.back() }, 3, 400);
	std::printf("kanal %d bred: %d stopp\n", half * 2, n);
	CHECK_MSG(n == 3, all(w.said));
	w.done("kanal");
}

// Punkt 825: skrått inn i kanalveggen glir båten langs veggen i stedet for å bli stående.
static void skew_canal(const std::string &src, double degrees) {
	Game w(src);
	const double yaw = -1.5708 - degrees / 57.2958; // eastwards, turned towards the wall
	const int f = w.launch("rowboat", -50, yaw);
	if (!f) return;
	const int mid = int(std::floor(w.g(f).pose.z));
	for (int x = -70; x <= 70; x++)
		for (int z = -40; z <= 40; z++)
			if (std::abs(z - mid) > 3)
				for (int y = 6; y <= 10; y++) w.access->set_block({ x, y, z, 0 }, "base:stone");
	w.click(f, 1, 1, 0), w.click(f, 2, 1, 1);
	w.aboard = f;
	w.keys(1, 0);
	for (int i = 0; i < 8; i++) {
		w.run(2);
		const auto &p = w.g(f).pose;
		std::printf("  %2d s: x %.2f z %.2f yaw %.1f fart %.2f\n", (i + 1) * 2, p.x, p.z, p.yaw, w.speed(f));
	}
	std::printf("skrå kanal %.0f grader: fart %.2f etter 16 s\n", degrees, w.speed(f));
	CHECK(w.speed(f) > 0.5); // it slides on along the wall, slower the more it points into it
	w.done("skrå kanal");
}

static void tow_route(const std::string &src, bool river) {
	Game w(src);
	if (river)
		for (int x = -70; x <= 70; x++)
			for (int z = -40; z <= 40; z++) w.access->set_block({ x, 9, z, 0 }, RIVER);
	const int barge = w.launch("barge", -10, -1.5708);
	w.other = barge;
	const int f = w.launch("cutter", 20, -1.5708);
	if (!f || !barge) return;
	// A round trip, so it never has to back with the barge behind it.
	const std::vector<Way> out = way_of({ { -35, 20 }, { 20, 20 }, { 20, -20 }, { -25, -20 } }, 14), home = way_of({ { -25, -20 }, { -58, -20 }, { -58, 20 }, { -35, 20 } }, 14);
	if (!teach(w, f, { out, home }, { 4, 3, 3, 0 }, { 2, 3, 4, 0 })) return;
	w.set->teleport_subgrid(barge, "", { 0, out.front().x - 17, w.g(barge).pose.y, out.front().z, 0 }); // behind it, on a rope
	w.run(0.5), w.said.clear(), w.click(f, 0, 3, 3, ROPE), w.click(barge, 12, 2, 3, ROPE);
	CHECK(w.told("rope.tow"));
	double low = 99, high = 0, tilt = 0;
	const int n = sail_on(w, f, { out.back(), out.front() }, 2, 260, [&](int) {
		const auto &a = w.g(f).pose, &b = w.g(barge).pose;
		const double gap = std::hypot(a.x - b.x, a.z - b.z);
		low = std::min(low, gap), high = std::max(high, gap), tilt = std::max(tilt, std::fabs(b.roll));
		if (std::getenv("SPOR")) std::printf("     lekter %.1f %.1f yaw %.0f avstand %.1f\n", b.x, b.z, b.yaw, gap);
	});
	std::printf("slep på rute%s: %d stopp, avstand %.1f-%.1f, lekteren krenger %.1f, fart ved kai %.2f\n", river ? " i elv" : "", n, low, high, tilt, w.speed(barge));
	CHECK_MSG(n == 2 && low > 10 && high < 24 && tilt < 15 && w.speed(barge) < 0.1, all(w.said));
	w.done("slep på rute");
}

// Fishing (809): from land and from a seat in a boat. The sky gives nothing, the water a fish.
static void fishing(const std::string &src) {
	Game game(src);
	auto until = [&](const char *key, double secs) { // runs until the addon has said it
		for (int i = 0; i < int(secs * 2); i++) {
			if (has(game.said, key)) return game.said.clear(), true;
			game.run(0.5);
		}
		return false;
	};
	auto catch_one = [&](const std::string &where) {
		game.said.clear(), game.got.clear();
		game.use(NB + "fishing_rod");
		CHECK_MSG(until("nordic_boats.fish.cast", 1), where + ": kastet");
		game.run(1.0);
		const CurveRec *line = game.set->curve("nordic_boats:line_1"), *red = game.set->curve("nordic_boats:bob_red_1");
		CHECK_MSG(line && red && game.set->curve("nordic_boats:bob_white_1"), where + ": snøret og duppen ligger ute");
		const double afloat = red ? red->def.points.front().y : 0;
		CHECK_MSG(until("nordic_boats.fish.bite", 16), where + ": napp");
		game.run(0.5);
		red = game.set->curve("nordic_boats:bob_red_1");
		CHECK_MSG(red && red->def.points.front().y < afloat - 0.15, where + ": duppen går under");
		game.use(NB + "fishing_rod");
		CHECK_MSG(!game.set->curve("nordic_boats:line_1") && !game.set->curve("nordic_boats:bob_red_1"), where + ": snøret er dratt inn");
		CHECK_MSG(until("nordic_boats.fish.caught", 1), where + ": fisk");
		CHECK_MSG(game.got.rfind(NB, 0) == 0, where + ": " + game.got);
		std::printf("  %s: %s\n", where.c_str(), game.got.c_str());
	};
	game.stand(0, 12, 0), game.look(0, 0.5); // up in the air: no cast
	game.said.clear();
	game.use(NB + "fishing_rod");
	CHECK(!has(game.said, "nordic_boats.fish.cast"));
	game.look(0, -0.7);
	catch_one("fra land");
	const int f = game.launch("rowboat", 20);
	game.click(f, 2, 1, 3); // the middle thwart, as in rowboat()
	game.look(1.57, -0.5);
	catch_one("fra båt");
	game.use(NB + "fishing_rod"); // cast again, and let it get away
	CHECK(until("nordic_boats.fish.bite", 16));
	CHECK(until("nordic_boats.fish.lost", 5));
	game.done("fiske");
}

int main(int argc, char **argv) {
	const std::string src = argv[1];
	const int part = argc > 2 ? std::atoi(argv[2]) : 0;
	// 0.005: many server steps between two ticks of the addon, as in the game at a high frame rate.
	if (part == 1 || !part) rowboat(src, 0.05), rowboat(src, 0.005), shore(src), relog(src);
	if (part == 2 || !part) motorboat(src), can_saved(src);
	if (part == 3 || !part) hole(src), water(src);
	if (part == 4 || !part) hulls(src);
	if (part == 5 || !part) moor(src), tow(src, false), tow(src, true);
	if (part == 6 || !part) reload(src);
	if (part == 7 || !part) own(src), own_river(src);
	if (part == 8 || !part) dock_fluid(src);
	if (part == 9 || !part) routes(src, false);
	if (part == 10 || !part) routes(src, true);
	if (part == 11 || !part) routes(src, false, "cutter");
	if (part == 12 || !part) sails(src);
	if (part == 13 || !part) canal(src, 5);
	if (part == 14 || !part) canal(src, 4);
	if (part == 15 || !part) tow_route(src, false);
	if (part == 16 || !part) tow_route(src, true);
	if (part == 17 || !part) skew_canal(src, 18), skew_canal(src, -33);
	if (part == 18 || !part) fishing(src);
	std::printf(failures ? "%d FEIL\n" : "del %d OK\n", failures ? failures : part);
	return failures ? 1 : 0;
}
