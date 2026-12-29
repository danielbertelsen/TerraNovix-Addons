// Nordic Minecarts in the real mod engine (no Godot): the speed over the joints of straight track, bends, slopes and a switch,
// with two carts at once, backwards, round a loop and to the end of the track.
// Run: bash tests/kjor_tester.sh <terranovix-checkout>
#include "subgrid_util.h"

#include "core/mod/world/worldgen_resolve.h"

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
	std::string saved;
	std::unique_ptr<BlockRegistry> registry;
	std::unique_ptr<WorldSet> set;
	std::unique_ptr<ServerModAccess> access;
	std::vector<std::string> errors;

	explicit Game(const std::string &src) {
		std::vector<std::string> base;
		for (int i = 0; i < TB_COUNT; i++) base.push_back(BASE_TERRAIN_BLOCK_NAMES[i]);
		mm.set_base_blocks(base);
		std::string err;
		CHECK_MSG(pkg.add_directory(src, err), err);
		pkg.mods[0].folder = "nordic_minecarts";
		mm.load(pkg);
		for (const ModInfo &i : mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
		std::vector<std::string> own;
		for (const ModValue &b : mm.content().blocks) own.push_back(b.get_string("id"));
		registry = std::make_unique<BlockRegistry>(registry_with(own));
		set = std::make_unique<WorldSet>(*registry, pool);
		ServerConfig cfg = flat_config(*registry, "");
		std::vector<std::string> warnings;
		resolve_mod_worldgen(mm.content(), *registry, nullptr, cfg.terrain, warnings);
		set->add(0, cfg);
		set->enable_subgrids(cfg);
		set->set_fixed_dt(0.05);
		const ClientId cid = set->add_client(0);
		set->set_viewer(cid, 40, 12, 20, 6);
		settle(*set, pool, cid, 20);
		access = std::make_unique<ServerModAccess>(*set);
		mm.set_game_query([](const ModValue &) { return ModValue::map(); });
		saved = (std::filesystem::temp_directory_path() / ("minecarts_test_" + std::to_string(getpid()) + ".json")).string();
		std::filesystem::remove(saved);
		mm.open_addon_data(saved);
		mm.start_world(4, access.get());
		set->set_listener(&mm);
		ModValue state = ModValue::map(), all = ModValue::map(), me = ModValue::map(), held = ModValue::map();
		held.set("item", ModValue::string("nordic_minecarts:rail_tool")), held.set("count", ModValue::integer(1));
		me.set("mode", ModValue::string("creative")), me.set("creative", ModValue::boolean(true)), me.set("held", held);
		me.set("yaw", ModValue::number(0)), me.set("pitch", ModValue::number(0));
		all.set("1", me), all.set("2", me), state.set("players", all);
		mm.set_game_state(state);
	}
	~Game() { mm.stop_world(), std::filesystem::remove(saved); }

	void collect() {
		mm.take_actions();
		for (const std::string &t : take_texts(mm))
			if (t.find("lua") != std::string::npos || t.find("error") != std::string::npos) errors.push_back(t);
	}
	void run(double seconds) {
		for (int i = 0; i < int(seconds * 20); i++) mm.tick(0.05), set->tick();
		collect();
	}
	// One drag of the rail tool.
	bool lay(double x1, double z1, double x2, double z2, double y1 = 11.01, double y2 = 11.01) {
		ModValue q = ModValue::map(), ans = ModValue::map();
		q.set("item", ModValue::string("nordic_minecarts:rail_tool"));
		q.set("from", xyz(x1, y1, z1)), q.set("to", xyz(x2, y2, z2));
		q.set("radius", ModValue::number(8));
		ans.set("curve_place", q);
		std::string err;
		mm.set_players({ { 1, (x1 + x2) / 2, 11, (z1 + z2) / 2, 0 }, { 2, (x1 + x2) / 2, 11, (z1 + z2) / 2, 0 } });
		const bool ok = mm.ui_answer(1, ans, err);
		run(0.1);
		return ok;
	}
	// Puts a cart on the track at (x, z) for the player, who is seated in it. Returns its frame.
	int cart(int player, int x, int z, int y = 10) {
		const std::vector<int> before = set->subgrid_frames();
		mm.set_players({ { 1, double(x), 11, double(z), 0 }, { 2, double(x), 11, double(z), 0 } });
		ModValue e = xyz(x, y, z);
		e.set("player", ModValue::integer(player)), e.set("item", ModValue::string("nordic_minecarts:minecart")), e.set("has_target", ModValue::boolean(true));
		mm.dispatch("item_used", e);
		run(0.5);
		for (int f : set->subgrid_frames())
			if (std::find(before.begin(), before.end(), f) == before.end()) return f;
		return 0;
	}
	void press(int player, int forward, bool sprint = false) {
		ModValue e = ModValue::map();
		e.set("player", ModValue::integer(player)), e.set("forward", ModValue::integer(forward)), e.set("sprint", ModValue::boolean(sprint));
		mm.dispatch("seat_input", e);
	}
	const SubgridInfo &g(int f) { return *set->subgrid(f); }
	double speed(int f) { return std::sqrt(g(f).vx * g(f).vx + g(f).vy * g(f).vy + g(f).vz * g(f).vz); }
};

struct Ride {
	double top = 0, slowest = 1e9, turn = 0, step = 0; // slowest: after full speed, before `done`
};

// Drives until `done` (or 30 s) and measures every tick.
template <typename F>
static std::vector<Ride> ride(Game &t, const std::vector<int> &carts, F done, double full_speed = 7.99) {
	std::vector<Ride> out(carts.size());
	std::vector<bool> full(carts.size(), false), over(carts.size(), false);
	std::vector<SubgridPose> last;
	for (int c : carts) last.push_back(t.g(c).pose);
	for (int i = 0; i < 600; i++) {
		t.run(0.05);
		bool all = true;
		for (size_t k = 0; k < carts.size(); k++) {
			const SubgridPose p = t.g(carts[k]).pose;
			const double v = t.speed(carts[k]);
			over[k] = over[k] || done(k, p);
			if (!over[k]) {
				all = false;
				out[k].top = std::max(out[k].top, v);
				full[k] = full[k] || v > full_speed;
				if (full[k]) {
					out[k].slowest = std::min(out[k].slowest, v);
					out[k].turn = std::max(out[k].turn, std::fabs(std::remainder(p.yaw - last[k].yaw, 360.0)));
					out[k].step = std::max(out[k].step, std::hypot(p.x - last[k].x, p.z - last[k].z));
				}
			}
			last[k] = p;
		}
		if (all) break;
	}
	return out;
}

static void report(const char *name, const Ride &r, double least = 7.95) {
	std::printf("%-28s slowest %5.2f, top %5.2f, largest turn %4.1f deg, longest step %.3f\n", name, r.slowest > 1e8 ? 0.0 : r.slowest, r.top, r.turn, r.step);
	CHECK_MSG(r.slowest > least && r.slowest < 1e8 && r.turn < 8 && r.step < least / 20 + 0.1, name);
}

// Straight track in pieces of 1 to 8 blocks: ten joints in a row. Backwards, and then to the end, where it brakes and stops.
static void test_straight(const char *src) {
	Game t(src);
	int x = 0;
	for (int len : { 8, 8, 2, 2, 8, 4, 8, 4, 8, 8, 8 }) {
		CHECK(t.lay(x + 0.5, 0.5, x + len + 0.5, 0.5));
		x += len;
	}
	const int c = t.cart(1, 1, 0);
	CHECK(c);
	if (!c) return;
	t.press(1, 1);
	report("straight, ten joints", ride(t, { c }, [](size_t, const SubgridPose &p) { return p.x > 55; })[0]);
	t.press(1, 0);
	t.run(0.2);
	t.press(1, -1);
	report("straight, backwards", ride(t, { c }, [](size_t, const SubgridPose &p) { return p.x < 12; })[0]);
	t.press(1, 0);
	t.run(0.2);
	t.press(1, 1);
	t.run(14);
	std::printf("end of the track at x %.2f: stands at %.2f, speed %.2f\n", x + 0.5, t.g(c).pose.x, t.speed(c));
	CHECK(t.speed(c) == 0 && near(t.g(c).pose.x, x + 0.5 - 0.35, 0.1));
	t.press(1, 0);
	// more track laid on: W goes on from the end
	CHECK(t.lay(x + 0.5, 0.5, x + 12.5, 0.5));
	t.press(1, 1);
	t.run(5);
	CHECK_MSG(t.g(c).pose.x > x + 8, std::to_string(t.g(c).pose.x));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// A closed loop of bends and straights: twice round at full speed, then round without ever stopping.
static void test_loop(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 20.5, 0.5));
	CHECK(t.lay(20.5, 0.5, 30.5, 10.5));
	CHECK(t.lay(30.5, 10.5, 30.5, 20.5));
	CHECK(t.lay(30.5, 20.5, 20.5, 30.5));
	CHECK(t.lay(20.5, 30.5, 0.5, 30.5));
	CHECK(t.lay(0.5, 30.5, -9.5, 20.5));
	CHECK(t.lay(-9.5, 20.5, -9.5, 10.5));
	CHECK(t.lay(-9.5, 10.5, 0.5, 0.5));
	CHECK_MSG(t.set->curve_ids().size() == 8, std::to_string(t.set->curve_ids().size()));
	const int c = t.cart(1, 5, 0);
	CHECK(c);
	if (!c) return;
	t.press(1, 1);
	report("loop, bends", ride(t, { c }, [](size_t, const SubgridPose &) { return false; })[0]);
	t.press(1, 0);
	t.run(0.2);
	t.press(1, 1, true); // Shift: the longest way to brake, so the route must be laid on well before its end
	report("loop, bends, fast", ride(t, { c }, [](size_t, const SubgridPose &) { return false; }, 13.99)[0], 13.9);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Flat, up a slope, flat again.
static void test_slope(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 16.5, 0.5));
	CHECK(t.lay(16.5, 0.5, 32.5, 0.5, 11.01, 15.01));
	CHECK(t.lay(32.5, 0.5, 48.5, 0.5, 15.01, 15.01));
	const int c = t.cart(1, 1, 0);
	CHECK(c);
	if (!c) return;
	t.press(1, 1);
	double highest = 0;
	const Ride r = ride(t, { c }, [&](size_t, const SubgridPose &p) { highest = std::max(highest, p.y); return p.x > 42; })[0];
	report("slope up", r);
	CHECK_MSG(highest > 14, std::to_string(highest));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Two players, each in a cart, on two tracks with joints; then a switch, straight on and into the branch.
static void test_two_and_switch(const char *src) {
	for (const bool branch : { false, true }) {
		Game t(src);
		for (int x = 0; x < 48; x += 8) {
			CHECK(t.lay(x + 0.5, 0.5, x + 8.5, 0.5));
			CHECK(t.lay(x + 0.5, 12.5, x + 8.5, 12.5));
		}
		CHECK(t.lay(20.5, 0.5, 44.5, 8.5)); // starts in the middle of a rail: a switch
		if (branch) {
			ModValue e = xyz(20, 10, 0);
			e.set("player", ModValue::integer(1)), e.set("item", ModValue::string("nordic_minecarts:switch_key")), e.set("has_target", ModValue::boolean(true));
			t.mm.dispatch("item_used", e);
			t.run(0.1);
		}
		const int a = t.cart(1, 1, 0), b = t.cart(2, 1, 12);
		CHECK(a && b);
		if (!a || !b) return;
		t.press(1, 1), t.press(2, 1);
		const std::vector<Ride> r = ride(t, { a, b }, [](size_t, const SubgridPose &p) { return p.x > 38; });
		report(branch ? "switch, branch" : "switch, straight on", r[0]);
		report("second player", r[1]);
		t.run(0.5);
		CHECK_MSG(branch ? t.g(a).pose.z > 3 : t.g(a).pose.z < 1, std::to_string(t.g(a).pose.z));
		CHECK_MSG(t.errors.empty(), all(t.errors));
	}
}

// Sneak + right click with the rail tool lifts the rail (`sneak_use`): the game then sends item_used for it.
static void test_lift(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 20.5, 0.5));
	CHECK(t.set->curve_ids().size() == 1);
	ModValue e = xyz(10, 10, 0);
	e.set("player", ModValue::integer(1)), e.set("item", ModValue::string("nordic_minecarts:rail_tool")), e.set("has_target", ModValue::boolean(true));
	t.mm.dispatch("item_used", e);
	t.run(0.2);
	CHECK(t.set->curve_ids().empty() && t.errors.empty());
}

int main(int argc, char **argv) {
	const char *src = argc > 1 ? argv[1] : "../src";
	test_straight(src);
	test_loop(src);
	test_slope(src);
	test_two_and_switch(src);
	test_lift(src);
	std::printf("minecarts_test: %s\n", failures ? "FEIL" : "ALT OK");
	return failures ? 1 : 0;
}
