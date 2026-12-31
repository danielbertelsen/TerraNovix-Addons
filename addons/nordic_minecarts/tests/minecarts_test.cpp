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
	std::vector<std::string> errors, said;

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
		for (const ModValue &b : mm.content().blocks) { // thin plates between the rails do not stop a cart: the boxes count
			const ModValue *boxes = b.find("boxes");
			if (!boxes) continue;
			BlockType &t = registry->edit(registry->find(b.get_string("id")));
			t.shape = BlockShape::Boxes;
			for (const ModValue &box : boxes->items()) {
				std::array<float, 6> v{};
				for (size_t i = 0; i < 6; i++) v[i] = float(box.items()[i].as_number());
				t.boxes.push_back(v);
			}
		}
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
		for (const ModAction &a : mm.take_actions())
			if (a.type == ModAction::Type::Message) said.push_back(a.key);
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
	// Right click with an item on the block at (x, y, z), in the world or on a cart.
	void use(const std::string &item, int x, int y, int z, int frame = 0, const std::string &block = "") {
		ModValue e = xyz(x, y, z);
		e.set("player", ModValue::integer(1)), e.set("item", ModValue::string(item)), e.set("has_target", ModValue::boolean(true));
		e.set("frame", ModValue::integer(frame));
		if (!block.empty()) e.set("block", ModValue::string(block));
		mm.dispatch(block.empty() ? "item_used" : "block_used", e);
		run(0.5);
	}
	void put(const std::string &block, int x, int y = 11, int z = 0) { access->set_block({ x, y, z, 0 }, "nordic_minecarts:" + block), run(0.1); }
	std::string at(int x, int y = 11, int z = 0, int frame = 0) {
		std::string id;
		access->get_block({ x, y, z, frame }, id);
		return id;
	}
	int64_t signal(int x) {
		ModValue v;
		return access->get_block_component({ x, 11, 0, 0 }, "tnx:signal_node", v) ? v.get_int("output", 0) : -1;
	}
	bool told(const std::string &key) {
		const bool yes = std::find(said.begin(), said.end(), "nordic_minecarts." + key) != said.end();
		said.clear();
		return yes;
	}
	// A cart without anyone in it, standing at x on the track along z = 0.
	int empty_cart(int x, const std::string &item = "chest_minecart") {
		const std::vector<int> before = set->subgrid_frames();
		use("nordic_minecarts:" + item, x, 10, 0);
		for (int f : set->subgrid_frames())
			if (std::find(before.begin(), before.end(), f) == before.end()) return f;
		return 0;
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

// A powered rail sends the cart on without a driver, a detector rail gives a signal while it passes, and a brake rail stops it.
static void test_plates(const char *src) {
	Game t(src);
	for (int x = 0; x < 120; x += 24) CHECK(t.lay(x + 0.5, 0.5, x + 24.5, 0.5));
	t.put("powered_rail", 6), t.put("detector_rail", 20), t.put("brake_rail", 40);
	const int c = t.cart(1, 1, 0);
	CHECK(c);
	if (!c) return;
	t.press(1, 1);
	t.run(2.4);
	CHECK_MSG(t.g(c).pose.x > 7 && t.g(c).pose.x < 18, std::to_string(t.g(c).pose.x));
	t.press(1, 0);
	double top = 0, far = 0;
	int on = 0;
	for (int i = 0; i < 160; i++) {
		t.run(0.05);
		top = std::max(top, t.speed(c));
		if (t.signal(20) == 15) on++, far = std::max(far, std::fabs(t.g(c).pose.x - 20.5));
	}
	std::printf("powered rail: top %.2f, signal for %d ticks, stands on the brake at x %.2f\n", top, on, t.g(c).pose.x);
	CHECK(top > 13.9 && on >= 10 && far < 12 && t.signal(20) == 0 && t.speed(c) == 0 && near(t.g(c).pose.x, 40.5, 0.1));
	// The brake is let go: it rolls on the same way for 64 blocks, and stops softly there.
	t.use("", 40, 11, 0, 0, "nordic_minecarts:brake_rail");
	CHECK(t.at(40) == "nordic_minecarts:brake_rail_off" && t.told("brake.off"));
	t.run(12);
	std::printf("brake let go: stands at x %.2f\n", t.g(c).pose.x);
	CHECK(t.speed(c) == 0 && near(t.g(c).pose.x, 104.5, 0.5));
	// The driver goes on to the end of the track; a powered rail that is switched on there sends the cart back.
	t.put("powered_rail_off", 119);
	t.press(1, 1);
	t.run(8);
	CHECK_MSG(near(t.g(c).pose.x, 120.15, 0.1), std::to_string(t.g(c).pose.x));
	t.press(1, 0);
	t.use("", 119, 11, 0, 0, "nordic_minecarts:powered_rail_off");
	t.run(12);
	std::printf("sent back from the end: stands at x %.2f\n", t.g(c).pose.x);
	CHECK(t.at(119) == "nordic_minecarts:powered_rail" && t.speed(c) == 0 && t.g(c).pose.x < 60 && t.g(c).pose.x > 50);
	// The other key brakes a cart that rolls, and turns it only when it is pressed again.
	t.put("powered_rail", 45);
	t.press(1, -1), t.run(2.8), t.press(1, 0), t.run(0.5);
	const double x = t.g(c).pose.x;
	CHECK(t.speed(c) > 8);
	t.press(1, 1), t.run(0.2);
	CHECK_MSG(t.speed(c) == 0 && t.g(c).pose.x <= x, std::to_string(t.speed(c)));
	t.press(1, 0), t.press(1, 1), t.run(1);
	CHECK(t.speed(c) > 2 && t.g(c).vx > 0);
	t.press(1, 0);
	t.put("powered_rail", int(t.g(c).pose.x) - 5);
	// Closed and opened again while it rolls: it rolls on.
	t.press(1, -1), t.run(2.5), t.press(1, 0), t.run(0.2);
	const double left = t.g(c).pose.x;
	CHECK(t.speed(c) > 8);
	t.mm.stop_world(), t.mm.open_addon_data(t.saved), t.mm.start_world(4, t.access.get()), t.set->set_listener(&t.mm);
	t.run(1.5);
	CHECK_MSG(t.speed(c) > 8 && t.g(c).pose.x < left - 8, std::to_string(t.speed(c)));
	t.run(10);
	CHECK(t.speed(c) == 0);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Three carts, one of them with a chest, hooked together: through a bend and a switch both ways, up a slope, to a brake and the end.
static void test_train(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 20.5, 0.5));
	CHECK(t.lay(20.5, 0.5, 44.5, 0.5));
	CHECK(t.lay(30.5, 0.5, 44.5, 8.5)); // a switch
	CHECK(t.lay(44.5, 8.5, 60.5, 20.5, 11.01, 14.01));
	const int c = t.cart(1, 4, 0), b = t.empty_cart(4), a = t.empty_cart(5);
	CHECK(a && b && c);
	if (!a || !b || !c) return;
	std::printf("train: carts at x %.2f, %.2f, %.2f\n", t.g(a).pose.x, t.g(b).pose.x, t.g(c).pose.x);
	t.use("nordic_minecarts:cart_hook", 0, 0, 0, b);
	CHECK(t.told("hook.on"));
	CHECK_MSG(t.access->subgrid_train(c).size() == 3, std::to_string(t.access->subgrid_train(c).size()));
	t.use("nordic_minecarts:switch_key", 30, 10, 0);
	CHECK(t.told("switch.branch"));
	double worst = 0, least = 9;
	const auto drive = [&](int key, double seconds) {
		t.press(1, key);
		for (int i = 0; i < int(seconds * 20); i++) {
			t.run(0.05);
			std::vector<int> list = { a, b, c };
			std::sort(list.begin(), list.end(), [&](int p, int q) { return t.g(p).pose.x < t.g(q).pose.x; });
			for (int k = 0; k < 2; k++) {
				const SubgridPose p = t.g(list[k]).pose, q = t.g(list[k + 1]).pose;
				const double d = std::sqrt((p.x - q.x) * (p.x - q.x) + (p.y - q.y) * (p.y - q.y) + (p.z - q.z) * (p.z - q.z));
				worst = std::max(worst, d), least = std::min(least, d);
			}
		}
		t.press(1, 0), t.run(0.1);
	};
	drive(1, 14);
	double front = std::max({ t.g(a).pose.x, t.g(b).pose.x, t.g(c).pose.x });
	std::printf("train: at the top x %.2f z %.2f, between carts %.3f to %.3f\n", front, t.g(c).pose.z, least, worst);
	CHECK(front > 59 && t.g(c).pose.z > 16 && t.speed(a) == 0 && worst < 1.1 && least > 0.95);
	t.use("nordic_minecarts:switch_key", 30, 10, 0); // the switch is set the other way behind the train: it stays on its own track
	drive(-1, 14);
	double rear = std::min({ t.g(a).pose.x, t.g(b).pose.x, t.g(c).pose.x });
	std::printf("train: back at x %.2f, between carts %.3f to %.3f\n", rear, least, worst);
	CHECK(near(rear, 0.85, 0.1) && worst < 1.1 && least > 0.95);
	t.put("brake_rail", 16);
	drive(1, 6);
	front = std::max({ t.g(a).pose.x, t.g(b).pose.x, t.g(c).pose.x });
	CHECK_MSG(near(front, 16.5, 0.1), std::to_string(front));
	drive(1, 3); // from the brake, and stopped in the middle of the switch: on from there
	drive(-1, 0.5), drive(1, 0.5);
	CHECK(worst < 1.1 && least > 0.95);
	// The middle cart is let go of: the three stand for themselves.
	t.use("nordic_minecarts:cart_hook", 0, 0, 0, b);
	CHECK(t.told("hook.off") && t.access->subgrid_train(b).size() == 1);
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// Signals (punkt 776): a detector beside the block is the sender, pressed by hand. Signal = go: the powered rail on, the brake
// off, the switch to the branch; signal gone = back again. Without a signal the plates keep what they were set to.
static void test_signals(const char *src) {
	Game t(src);
	for (int x = 0; x < 48; x += 8) CHECK(t.lay(x + 0.5, 0.5, x + 8.5, 0.5));
	CHECK(t.lay(20.5, 0.5, 44.5, 8.5)); // a switch
	t.put("powered_rail_off", 6), t.put("brake_rail", 10), t.put("switch_motor", 20, 11, -3); // 3 blocks from the switch, as far as the guide says
	const int senders[3][2] = { { 6, 1 }, { 10, 1 }, { 20, -4 } };
	for (const auto &s : senders) t.put("detector_rail", s[0], 11, s[1]);
	const auto press = [&](bool on) {
		for (const auto &s : senders) {
			ModValue e = xyz(s[0], 11, s[1]);
			e.set("block", ModValue::string("nordic_minecarts:detector_rail")), e.set("type", ModValue::string("nordic_minecarts:cart"));
			e.set("ref", ModValue::string("x"));
			t.mm.dispatch(on ? "block_entered" : "block_left", e);
		}
		t.run(1.5);
	};
	press(true);
	CHECK_MSG(t.at(6) == "nordic_minecarts:powered_rail" && t.at(10) == "nordic_minecarts:brake_rail_off", t.at(6) + " " + t.at(10));
	press(false);
	CHECK_MSG(t.at(6) == "nordic_minecarts:powered_rail_off" && t.at(10) == "nordic_minecarts:brake_rail", t.at(6) + " " + t.at(10));
	press(true);
	const int c = t.cart(1, 1, 0);
	CHECK(c);
	if (!c) return;
	t.press(1, 1);
	ride(t, { c }, [](size_t, const SubgridPose &p) { return p.x > 38; });
	CHECK_MSG(t.g(c).pose.z > 3, std::to_string(t.g(c).pose.z));
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

// The rail tool picks a cart up, but not one somebody sits in; a cart that is dug to pieces leaves nothing behind.
static void test_pick_up(const char *src) {
	Game t(src);
	CHECK(t.lay(0.5, 0.5, 24.5, 0.5));
	const int c = t.cart(1, 4, 0);
	t.use("nordic_minecarts:rail_tool", 4, 10, 0);
	CHECK(t.told("cart.taken") && t.set->subgrid(c));
	const int d = t.empty_cart(10);
	CHECK(d);
	t.use("nordic_minecarts:rail_tool", 10, 10, 0);
	t.run(1);
	CHECK(!t.set->subgrid(d) && t.set->curve_ids().size() == 1);
	const int m = t.empty_cart(14);
	CHECK(m);
	if (m) t.access->set_block({ 0, 0, 0, m }, "base:air"), t.run(1);
	CHECK(!t.set->subgrid(m));
	t.use("nordic_minecarts:rail_tool", 20, 10, 0);
	CHECK(t.set->curve_ids().empty());
	CHECK_MSG(t.errors.empty(), all(t.errors));
}

int main(int argc, char **argv) {
	const char *src = argc > 1 ? argv[1] : "../src";
	test_straight(src);
	test_loop(src);
	test_slope(src);
	test_two_and_switch(src);
	test_lift(src);
	test_plates(src);
	test_signals(src);
	test_train(src);
	test_pick_up(src);
	std::printf("minecarts_test: %s\n", failures ? "FEIL" : "ALT OK");
	return failures ? 1 : 0;
}
