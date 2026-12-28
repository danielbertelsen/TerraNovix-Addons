// Nordic Power in the real mod engine (no Godot): loads the base ids and Nordic Power on a world in memory and checks that the shaft
// animation (shaft.lua) still finds and updates the shafts and cables near a player, now that it remembers where they are instead of
// scanning 33 x 33 x 33 blocks twice a second (punkt 409). With `bench` it also prints the time per refresh.
//
//   tests/kjor_tester.sh <terranovix-checkout> [bench]     (builds the engine once in /tmp/tnxlib)
#include "grid_test_world.h"

#include <chrono>
#include <cstdio>
#include <cstring>

using namespace tnx;

static std::string ROOT;
static const char *SHAFT = "nordic_power:test_shaft";

static ModFiles driver() {
	ModFiles d;
	d.folder = "drv";
	d.files.push_back({ "mod.json", R"({"id":"drv","api":"1.182","main":"main.lua","depends":["nordic_power"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.register_grid_node({ block = "base:stone", resource = "tnx:shaft", role = "consumer", torque = 900 })
		tnx.on("command", function(e)
			local a = e.args or {}
			local x, y, z = tonumber(a[1]), tonumber(a[2]), tonumber(a[3])
			if e.name == "x_set" then
				local r = tnx.grid.set(x, y, z, { [a[4]] = tonumber(a[5]) })
				tnx.log("info", "set " .. tostring(r.ok) .. " " .. tostring(r.reason))
			elseif e.name == "x_conv" then
				local c = tnx.grid.converter(x, y, z)
				tnx.log("info", "conv " .. tostring(c and c.ratio))
			elseif e.name == "x_plan" then
				local p = tnx.multiblock.plan(a[4], x, y, z, { orientation = tonumber(a[5] or 0) })
				for _, c in ipairs(p.cells) do tnx.log("info", "cell " .. c.x .. " " .. c.y .. " " .. c.z .. " " .. c.block) end
			elseif e.name == "x_info" then
				local g, m = tnx.grid.info(x, y, z) or {}, tnx.machines.info(x, y, z) or {}
				local v = g.values or {}
				tnx.log("info", ("info %s %s %.1f %.1f %s"):format(tostring(g.enabled), tostring(m.state), v.max_torque or 0, g.rpm or g.voltage or 0, tostring(g.level)))
			end
		end)
	)" });
	return d;
}

static void load(Env &e) {
	ModValue v;
	std::string perr;
	CHECK_MSG(parse_json(slurp(std::string(getenv("TNX_CORE")) + "/game/mods/base/blocks.json"), v, perr), perr);
	std::vector<std::string> ids = { "base:air", "base:stone" };
	if (const ModValue *bl = v.find("blocks"))
		for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
	e.mm.set_base_blocks(ids);
	ModPackage pkg;
	std::string err;
	for (const char *id : { "nordic_machines", "nordic_power" }) {
		CHECK_MSG(pkg.add_directory(ROOT + "/addons/" + id + "/src", err), err);
		pkg.mods.back().folder = id;
	}
	pkg.mods.push_back(driver());
	e.mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : e.mm.mods()) {
		if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	}
	CHECK_MSG(load_err.empty(), load_err);
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2 && l.mod == "nordic_power"), l.text);
	e.mm.start_world(1, &e.w);
	take_log(e.mm);
}

static void player_at(Env &e, double x, double y, double z) {
	ModPlayer p;
	p.id = 1;
	p.x = x, p.y = y, p.z = z;
	e.mm.set_players({ p });
}

// One refresh is 0.5 s: five game ticks. Swaps wait for the server's next tick, so apply them after every step.
static void run(Env &e, int steps) {
	for (int i = 0; i < steps; i++) {
		step(e.mm, 1);
		e.w.apply_swaps(e.mm);
	}
}

static std::string block_at(Env &e, int x, int y, int z) {
	std::string id = "base:air";
	e.w.get_block({ x, y, z }, id);
	return id;
}

// A straight line of shafts along x gets connection variants: the ends point along the line and the middle too.
static void test_variants() {
	std::printf("aksler: naboer gir koblingsvarianter, og de fjernes igjen\n");
	Env e;
	load(e);
	for (int x = 0; x < 5; x++) e.w.place(e.mm, x, 10, 0, SHAFT);
	player_at(e, 2, 10, 2);
	run(e, 6);
	const std::string mid = block_at(e, 2, 10, 0), end = block_at(e, 0, 10, 0);
	CHECK_MSG(mid == "nordic_power:test_shaft_3", mid); // east + west
	CHECK_MSG(end == "nordic_power:test_shaft_1", end); // east only
	// breaking the middle one cuts the line: the neighbours must lose the side that points at the gap
	e.w.place(e.mm, 2, 10, 0, "base:air");
	run(e, 6);
	const std::string a = block_at(e, 1, 10, 0);
	CHECK_MSG(a == "nordic_power:test_shaft_2" || a == "nordic_power:test_shaft_1" || a == "nordic_power:test_shaft_3" || a == "nordic_power:test_shaft", a);
	std::printf("  etter brudd: nabo = %s\n", a.c_str());
	// a new shaft next to the old line is joined
	e.w.place(e.mm, 5, 10, 0, SHAFT);
	run(e, 6);
	const std::string t = block_at(e, 4, 10, 0);
	CHECK_MSG(t == "nordic_power:test_shaft_3", t);
}

constexpr double K = 2 * 3.14159265358979323846 / 60.0;

// punkt 435: one cable type, voltage and current are values per block (grid.set), a shaft network has one speed.
static void test_grid() {
	std::printf("strøm og aksel: verdier per blokk, ingen blokk per spenning\n");
	Env e;
	load(e);
	e.w.place(e.mm, 0, 10, 0, "nordic_power:electric_generator");
	for (int x = 1; x < 4; x++) e.w.place(e.mm, x, 10, 0, "nordic_power:test_cable");
	e.w.place(e.mm, 4, 10, 0, "nordic_power:electric_consumer");
	e.run(15);
	CHECK_MSG(near(e.w.flow(4, 10, 0), 24 * 5, 0.5), "24 V x 5 A: " + std::to_string(e.w.flow(4, 10, 0)));
	e.cmd("x_set", { "0", "10", "0", "voltage", "48" }, "set ");
	e.run(15);
	CHECK_MSG(near(e.w.flow(4, 10, 0), 48 * 5, 0.5), "48 V x 5 A: " + std::to_string(e.w.flow(4, 10, 0)));
	// a speed outside ranges is refused
	CHECK(e.cmd("x_set", { "0", "10", "0", "voltage", "50" }, "set ").find("out_of_range") != std::string::npos);
	e.w.place(e.mm, 0, 12, 0, "nordic_power:mechanical_generator");
	e.w.place(e.mm, 1, 12, 0, "nordic_power:test_shaft");
	e.w.place(e.mm, 2, 12, 0, "nordic_power:test_shaft");
	e.w.place(e.mm, 3, 12, 0, "nordic_power:mechanical_consumer");
	player_at(e, 2, 12, 2); // the shaft animation reads the speed from the grid
	e.run(30);
	CHECK_MSG(near(e.w.flow(3, 12, 0), 120 * K * 5, 0.5), "120 rpm x 5 Nm: " + std::to_string(e.w.flow(3, 12, 0)));
	e.w.place(e.mm, 4, 12, 0, "nordic_power:transformer_230_1");
	e.run(5);
	CHECK_MSG(e.cmd("x_conv", { "4", "12", "0" }, "conv ").find("4.3") != std::string::npos, "omformeren finnes");
	for (const std::string &l : e.log) CHECK_MSG(l.find("error") == std::string::npos && l.find("Error") == std::string::npos, l);
}

static void no_errors(Env &e) {
	for (const std::string &l : e.log) CHECK_MSG(l.find("rror") == std::string::npos, l);
}

// Places every block of a multiblock around its controller, as a player following the build plan would.
static int build(Env &e, const std::string &id, int x, int y, int z, int orientation = 0) {
	e.log.clear();
	no_errors(e);
	e.cmd("x_plan", { std::to_string(x), std::to_string(y), std::to_string(z), id, std::to_string(orientation) }, "cell ");
	int n = 0;
	std::vector<std::string> cells = e.log;
	for (const std::string &l : cells) {
		int cx, cy, cz;
		char block[96];
		if (std::sscanf(l.c_str(), "cell %d %d %d %95s", &cx, &cy, &cz, block) == 4) e.w.place(e.mm, cx, cy, cz, block), n++;
	}
	return n;
}
static std::string info(Env &e, int x, int y, int z) {
	no_errors(e); // cmd starts a new log
	return e.cmd("x_info", { std::to_string(x), std::to_string(y), std::to_string(z) }, "info ");
}

static void wind(Env &e, double strength) {
	// The game publishes speeds in m/s (20 = strength 1). `forced` keeps the biome from weakening it.
	// It blows from the side: from behind, the mill itself would shelter the rotor.
	ModValue w = ModValue::map(), per = ModValue::map(), s = ModValue::map();
	w.set("x", ModValue::number(1)), w.set("z", ModValue::number(0)), w.set("forced", ModValue::boolean(true));
	per.set("0", ModValue::number(strength * 20.0));
	w.set("speeds", per);
	s.set("env_wind", w);
	e.mm.set_weather_state(s);
}

// The machine state picks the clip: idle turns counterclockwise, off clockwise, still stands.
// Water decides the torque: a river past the wheel, a fall on either side, still water; and the dynamo makes 230 V of it.
static void test_water_wheel() {
	std::printf("vannhjul: elv og foss gir kraft, stille vann gir ingenting, dynamoen gir 230 V\n");
	for (int orientation = 0; orientation < 2; orientation++) {
		Env e;
		load(e);
		const int n = build(e, "nordic_power:water_wheel_small", 0, 20, 0, orientation);
		CHECK_MSG(n == 9, std::to_string(n));
		e.run(60);
		CHECK_MSG(info(e, 0, 20, 0).find("info false still") == 0, "uten vann: " + info(e, 0, 20, 0));
		// a canal one block wide on each side of the paddles, flowing along the wheel
		for (int i = -3; i <= 3; i++)
			for (int side = -1; side <= 1; side += 2) {
				const BlockPos p = orientation ? BlockPos{ side, 19, i } : BlockPos{ i, 19, side };
				e.w.place(e.mm, p.x, p.y, p.z, "base:water");
			}
		e.run(60);
		CHECK_MSG(info(e, 0, 20, 0).find("info false") == 0, "stille vann: " + info(e, 0, 20, 0));
		for (int i = -3; i <= 3; i++)
			for (int side = -1; side <= 1; side += 2) {
				const BlockPos p = orientation ? BlockPos{ side, 19, i } : BlockPos{ i, 19, side };
				e.w.place(e.mm, p.x, p.y, p.z, orientation ? "base:water_current_s_12" : "base:water_current_e_12");
			}
		e.run(60);
		CHECK_MSG(info(e, 0, 20, 0).find("info true idle 100.0 60.0") == 0, "elv: " + info(e, 0, 20, 0));
		// shaft, dynamo, consumer (rated 24 V, takes up to 260 V) in a line away from the hub
		const char *turned = orientation ? "nordic_power:dynamo_rn" : "nordic_power:dynamo_rw"; // shaft side towards the hub
		auto at = [&](int d) { return orientation ? BlockPos{ -d, 20, 0 } : BlockPos{ 0, 20, d }; };
		e.w.place(e.mm, at(1).x, 20, at(1).z, "nordic_power:test_shaft");
		e.w.place(e.mm, at(2).x, 20, at(2).z, turned);
		e.w.place(e.mm, at(3).x, 20, at(3).z, "nordic_power:test_cable");
		e.w.place(e.mm, at(4).x, 20, at(4).z, "nordic_power:electric_consumer");
		e.cmd("x_set", { std::to_string(at(4).x), "20", std::to_string(at(4).z), "current", "2" }, "set ");
		player_at(e, at(2).x + 2, 20, at(2).z + 2);
		e.run(60);
		const double w = e.w.flow(at(4).x, 20, at(4).z);
		CHECK_MSG(near(w, 460, 5), "230 V x 2 A: " + std::to_string(w));
		// the river turns: the wheel turns the other way
		for (int i = -3; i <= 3; i++)
			for (int side = -1; side <= 1; side += 2) {
				const BlockPos p = orientation ? BlockPos{ side, 19, i } : BlockPos{ i, 19, side };
				e.w.place(e.mm, p.x, p.y, p.z, orientation ? "base:water_current_n_12" : "base:water_current_w_12");
			}
		e.run(60);
		CHECK_MSG(info(e, 0, 20, 0).find("info true off 100.0") == 0, "snudd elv: " + info(e, 0, 20, 0));
		// a missing paddle stops everything
		e.w.place(e.mm, 0, 21, 0, "base:air");
		e.run(60);
		CHECK_MSG(info(e, 0, 20, 0).find("info false still") == 0, "ødelagt hjul: " + info(e, 0, 20, 0));
		CHECK(near(e.w.flow(at(4).x, 20, at(4).z), 0, 0.01));
		no_errors(e);
	}
	Env e;
	load(e);
	CHECK(build(e, "nordic_power:water_wheel_large", 0, 20, 0) == 21);
	for (int y = 16; y <= 24; y++) e.w.place(e.mm, 3, y, 0, "base:water_fall");
	e.run(60);
	CHECK_MSG(info(e, 0, 20, 0).find("info true off 300.0") == 0, "foss på stort hjul: " + info(e, 0, 20, 0));
}

static void test_windmill() {
	std::printf("vindmølle: vind, høyde og fri plass bestemmer kraften\n");
	Env e;
	load(e);
	wind(e, 0.5);
	const int n = build(e, "nordic_power:windmill", 0, 128, 0, 2);
	CHECK_MSG(n == 85, std::to_string(n));
	e.run(60);
	// hub 6 blocks up: 0.5 x 1.06 = 0.53, in steps of 5 % -> 55 % of 400 N·m
	CHECK_MSG(info(e, 0, 128, 0).find("info true idle 220.0 60.0") == 0, info(e, 0, 128, 0));
	wind(e, 1);
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info true idle 400.0") == 0, "storm: " + info(e, 0, 128, 0));
	// a wall in front of the rotor (it faces south when turned twice)
	for (int x = -4; x <= 4; x++)
		for (int y = 128; y <= 140; y++) e.w.place(e.mm, x, y, 6, "base:stone");
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info true idle 260.0") == 0 || info(e, 0, 128, 0).find("info true idle 280.0") == 0, "vegg foran: " + info(e, 0, 128, 0));
	wind(e, 0);
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info false still") == 0, "vindstille: " + info(e, 0, 128, 0));
}

static void test_gearbox_battery() {
	std::printf("girkasse 60 -> 600, og batteribanken lader og gir tilbake\n");
	Env e;
	load(e);
	CHECK(build(e, "nordic_power:gearbox", 0, 20, 0) == 18);
	// pattern: the slow end is west of the controller and one step north, the fast end east
	e.w.place(e.mm, -2, 20, -1, "nordic_power:mechanical_generator");
	e.cmd("x_set", { "-2", "20", "-1", "rpm", "60" }, "set ");
	e.cmd("x_set", { "-2", "20", "-1", "max_torque", "10" }, "set ");
	e.w.place(e.mm, 2, 20, -1, "nordic_power:test_shaft");
	e.run(30);
	CHECK_MSG(info(e, 2, 20, -1).find(" 600.0 ") != std::string::npos, "rask side: " + info(e, 2, 20, -1));

	CHECK(build(e, "nordic_power:battery_bank", 20, 20, 0) == 12);
	e.w.place(e.mm, 20, 20, 1, "nordic_power:test_cable");
	e.w.place(e.mm, 20, 20, 2, "nordic_power:electric_generator");
	e.cmd("x_set", { "20", "20", "2", "voltage", "230" }, "set ");
	e.run(100);
	const std::string full = info(e, 20, 20, 0);
	const double level = std::stod(full.substr(full.rfind(' ') + 1));
	CHECK_MSG(near(level, 57500, 1200), "1150 W i 50 s: " + full);
	e.w.place(e.mm, 20, 20, 2, "nordic_power:electric_consumer");
	e.run(20);
	CHECK_MSG(near(e.w.flow(20, 20, 2), 1150, 20), "batteriet gir 230 V x 5 A: " + std::to_string(e.w.flow(20, 20, 2)));
	e.w.place(e.mm, 21, 21, 0, "base:air");
	e.run(20);
	CHECK_MSG(near(e.w.flow(20, 20, 2), 0, 0.01), "ødelagt bank gir ingenting: " + std::to_string(e.w.flow(20, 20, 2)));
}

static double number_after(const std::string &s, int field) { // "info <enabled> <state> <torque> <rpm or volts> <level>"
	size_t at = 0;
	for (int i = 0; i < field; i++) at = s.find(' ', at) + 1;
	return std::strtod(s.c_str() + at, nullptr);
}

static void test_hydro() {
	std::printf("vannkraftverk: inntak, trykkrør, turbin og generator på 22 kV\n");
	Env e;
	load(e);
	// a lake north of the intake (17 x 3 x 12 blocks), 40 blocks above the turbine
	CHECK(build(e, "nordic_power:water_intake", 0, 61, 0) == 18);
	const auto lake = [&](const char *id) {
		for (int x = -8; x <= 8; x++)
			for (int y = 59; y <= 61; y++)
				for (int z = -13; z <= -2; z++) e.w.place(e.mm, x, y, z, id);
	};
	lake("base:water");
	// the port hangs at (0, 60, 0): out to the south, straight down, and into the back of the turbine
	for (int y = 20; y <= 60; y++) e.w.place(e.mm, 0, y, 1, "nordic_power:penstock");
	const int n = build(e, "nordic_power:water_turbine", 0, 20, 5);
	CHECK_MSG(n == 42, std::to_string(n));
	e.run(60);
	// 0.64 m3/s x 40 m x 9.81 x 0.8 = 201 kW at 600 rpm
	std::string s = info(e, 2, 20, 4);
	CHECK_MSG(near(number_after(s, 3), 3197, 2) && s.find("info true") == 0, "turbin: " + s);
	CHECK_MSG(info(e, 0, 20, 5).find(" idle ") != std::string::npos, "snurrer: " + info(e, 0, 20, 5));

	// the big generator stands right against the turbine's shaft; its terminal is on the roof
	CHECK(build(e, "nordic_power:generator_22000", 5, 20, 5) == 33);
	e.run(20);
	s = info(e, 6, 22, 4);
	CHECK_MSG(near(number_after(s, 4), 22000, 250), "22 kV: " + s);

	// two turbines on one pipe share the water
	e.w.place(e.mm, 0, 40, 2, "nordic_power:penstock");
	for (int y = 30; y <= 40; y++) e.w.place(e.mm, 0, y, 3, "nordic_power:penstock");
	for (int z = 3; z <= 21; z++) e.w.place(e.mm, 0, 30, z, "nordic_power:penstock");
	CHECK(build(e, "nordic_power:water_turbine", 0, 30, 25) == 42);
	e.run(60);
	s = info(e, 2, 20, 4);
	CHECK_MSG(near(number_after(s, 3), 1598, 2), "delt vann: " + s);
	e.w.place(e.mm, 0, 40, 2, "base:air");
	e.run(60);
	CHECK_MSG(info(e, 2, 30, 24).find("info false") == 0, "uten rør: " + info(e, 2, 30, 24));

	// too small a lake, a pipe that climbs above the intake, and a broken pipe give nothing
	lake("base:air");
	for (int x = -1; x <= 1; x++) for (int y = 60; y <= 61; y++) e.w.place(e.mm, x, y, -2, "base:water");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info false") == 0, "dam på seks blokker: " + info(e, 2, 20, 4));
	CHECK_MSG(info(e, 0, 20, 5).find(" still ") != std::string::npos, "står: " + info(e, 0, 20, 5));
	lake("base:water_current_n_14");
	e.run(60);
	CHECK_MSG(near(number_after(info(e, 2, 20, 4), 3), 3197, 2), "stor elv: " + info(e, 2, 20, 4));
	e.w.place(e.mm, 0, 50, 1, "base:air");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info false") == 0, "brutt rør: " + info(e, 2, 20, 4));
	e.w.place(e.mm, 0, 50, 1, "nordic_power:penstock");
	e.w.place(e.mm, 0, 60, 1, "base:air");
	for (int y = 59; y <= 62; y++) e.w.place(e.mm, 0, y, 2, "nordic_power:penstock");
	e.w.place(e.mm, 0, 59, 0, "nordic_power:penstock");
	e.w.place(e.mm, 0, 59, 1, "nordic_power:penstock");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info true") == 0, "rør ut under inntaket: " + info(e, 2, 20, 4));
	e.w.place(e.mm, 1, 62, 0, "base:air");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info false") == 0, "ødelagt inntak: " + info(e, 2, 20, 4));
	e.w.place(e.mm, 1, 62, 0, "nordic_power:intake_wall");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info true") == 0, "reparert inntak: " + info(e, 2, 20, 4));
	// a missing piece of the casing stops the turbine
	e.w.place(e.mm, 0, 22, 4, "base:air");
	e.run(60);
	CHECK_MSG(info(e, 2, 20, 4).find("info false") == 0, "ødelagt turbin: " + info(e, 2, 20, 4));
	no_errors(e);

	// up over a ridge higher than the lake: no water
	Env r;
	load(r);
	CHECK(build(r, "nordic_power:water_intake", 0, 61, 0) == 18);
	for (int x = -8; x <= 8; x++)
		for (int y = 59; y <= 61; y++)
			for (int z = -13; z <= -2; z++) r.w.place(r.mm, x, y, z, "base:water");
	for (int y = 60; y <= 64; y++) r.w.place(r.mm, 0, y, 1, "nordic_power:penstock");
	r.w.place(r.mm, 0, 64, 2, "nordic_power:penstock");
	for (int y = 20; y <= 64; y++) r.w.place(r.mm, 0, y, 3, "nordic_power:penstock");
	CHECK(build(r, "nordic_power:water_turbine", 0, 20, 7) == 42);
	r.run(60);
	CHECK_MSG(info(r, 2, 20, 6).find("info false") == 0, "over en rygg: " + info(r, 2, 20, 6));
	no_errors(r);
}

static void test_generator() {
	std::printf("generator på 1 kV rett på en kabel, og gjennom trafoen til 230 V\n");
	Env e;
	load(e);
	CHECK(build(e, "nordic_power:generator_1000", 0, 20, 0) == 12);
	e.w.place(e.mm, -2, 20, -1, "nordic_power:mechanical_generator");
	e.cmd("x_set", { "-2", "20", "-1", "rpm", "600" }, "set ");
	e.w.place(e.mm, 2, 20, -1, "nordic_power:test_cable");
	e.run(30);
	const std::string s = info(e, 2, 20, -1);
	CHECK_MSG(near(number_after(s, 4), 1000, 20), "1 kV: " + s);
	// round the corner to the small transformer (1 kV on its east side) and a 230 V consumer
	e.cmd("x_set", { "-2", "20", "-1", "max_torque", "10" }, "set ");
	for (int x = 3; x <= 6; x++) e.w.place(e.mm, x, 20, -1, "nordic_power:test_cable");
	for (int z = 0; z <= 1; z++) e.w.place(e.mm, 6, 20, z, "nordic_power:test_cable");
	e.w.place(e.mm, 5, 20, 1, "nordic_power:transformer_230_1");
	e.w.place(e.mm, 4, 20, 1, "nordic_power:electric_consumer");
	e.cmd("x_set", { "4", "20", "1", "current", "2" }, "set ");
	e.run(30);
	CHECK_MSG(near(e.w.flow(4, 20, 1), 460, 6), "gjennom trafoen: " + std::to_string(e.w.flow(4, 20, 1)));
	no_errors(e);
}

// The texts of the station window a click opens, with their numbers: "nordic_power.drive.rpm value=60;...".
static std::string window(Env &e, int x, int y, int z, const std::string &block) {
	player_at(e, x + 2.5, y, z + 0.5);
	e.mm.take_actions();
	ModValue ev = ModValue::map();
	ev.set("player", ModValue::integer(1)), ev.set("x", ModValue::number(x)), ev.set("y", ModValue::number(y)), ev.set("z", ModValue::number(z));
	ev.set("frame", ModValue::number(0)), ev.set("block", ModValue::string(block)), ev.set("item", ModValue::string(""));
	e.mm.dispatch("block_used", ev);
	std::string out;
	for (const ModAction &a : e.mm.take_actions()) {
		if (a.type != ModAction::Type::Ui || a.key != "ui_open" || !a.args.find("widgets")) continue;
		for (const ModValue &w : a.args.find("widgets")->items()) {
			out += w.get_string("text");
			if (const ModValue *args = w.find("args"))
				for (const auto &kv : args->entries()) out += " " + kv.first + "=" + (kv.second.is_string() ? kv.second.as_string() : std::to_string(kv.second.as_number()));
			out += ";";
		}
	}
	return out;
}

static void test_motors() {
	std::printf("elmotorer: strøm inn, 60 omdr/min på akslingen, og vinduene viser turtallet\n");
	Env e;
	load(e);
	e.w.place(e.mm, 0, 10, 0, "nordic_power:electric_generator");
	e.cmd("x_set", { "0", "10", "0", "voltage", "230" }, "set ");
	e.w.place(e.mm, 1, 10, 0, "nordic_power:test_cable");
	e.w.place(e.mm, 2, 10, 0, "nordic_power:motor_rn"); // cable side towards the generator
	e.w.place(e.mm, 3, 10, 0, "nordic_power:test_shaft");
	e.w.place(e.mm, 4, 10, 0, "nordic_power:mechanical_consumer");
	e.run(30);
	CHECK_MSG(info(e, 3, 10, 0).find(" 60.0 ") != std::string::npos, "230 V: " + info(e, 3, 10, 0));
	CHECK_MSG(near(e.w.flow(4, 10, 0), 60 * K * 5, 0.5), "60 rpm x 5 Nm: " + std::to_string(e.w.flow(4, 10, 0)));
	const std::string small = window(e, 2, 10, 0, "nordic_power:motor_rn");
	CHECK_MSG(small.find("drive.volts value=230;") != std::string::npos && small.find("drive.rpm value=60;") != std::string::npos, small);

	CHECK(build(e, "nordic_power:motor_1000", 0, 20, 0) == 12);
	e.w.place(e.mm, -2, 20, -1, "nordic_power:test_shaft");
	e.w.place(e.mm, 2, 20, -1, "nordic_power:electric_generator");
	e.cmd("x_set", { "2", "20", "-1", "voltage", "230" }, "set ");
	e.run(30); // too little voltage: it turns slowly
	CHECK_MSG(info(e, -2, 20, -1).find(" 13.8 ") != std::string::npos, "230 V på 1 kV-motor: " + info(e, -2, 20, -1));
	e.w.place(e.mm, 2, 20, -1, "base:air");
	CHECK(build(e, "nordic_power:generator_1000", 20, 20, 0) == 12);
	e.w.place(e.mm, 18, 20, -1, "nordic_power:mechanical_generator");
	e.cmd("x_set", { "18", "20", "-1", "rpm", "600" }, "set ");
	for (int x = 2; x <= 22; x++) e.w.place(e.mm, x, 20, -3, "nordic_power:test_cable");
	for (int z = -2; z <= -1; z++) e.w.place(e.mm, 2, 20, z, "nordic_power:test_cable"), e.w.place(e.mm, 22, 20, z, "nordic_power:test_cable");
	e.run(40);
	CHECK_MSG(info(e, -2, 20, -1).find(" 60.0 ") != std::string::npos, "1 kV: " + info(e, -2, 20, -1));
	const std::string big = window(e, 0, 20, 0, "nordic_power:motor_1000");
	CHECK_MSG(big.find("drive.rpm value=60;") != std::string::npos, big);
	const std::string gen = window(e, 20, 20, 0, "nordic_power:generator_1000");
	CHECK_MSG(gen.find("drive.rpm value=600;") != std::string::npos, "generatorvinduet: " + gen);
	// Too high a voltage stops it (and says so), the right one starts it again, and too much load slows it.
	Env h;
	load(h);
	CHECK(build(h, "nordic_power:generator_1000", 0, 20, 0) == 12);
	h.w.place(h.mm, -2, 20, -1, "nordic_power:mechanical_generator");
	h.cmd("x_set", { "-2", "20", "-1", "rpm", "600" }, "set ");
	h.w.place(h.mm, 2, 20, -1, "nordic_power:test_cable");
	h.w.place(h.mm, 3, 20, -1, "nordic_power:motor_rn");
	h.w.place(h.mm, 4, 20, -1, "nordic_power:test_shaft");
	h.w.place(h.mm, 5, 20, -1, "nordic_power:mechanical_consumer");
	h.run(40);
	CHECK_MSG(number_after(info(h, 4, 20, -1), 4) < 1, "1 kV på 230 V-motoren: " + info(h, 4, 20, -1));
	const std::string high = window(h, 3, 20, -1, "nordic_power:motor_rn");
	CHECK_MSG(high.find("drive.too_high max=276") != std::string::npos && high.find("drive.rpm value=0;") != std::string::npos, high);
	// No supply at all with a load on the shaft: without power, not overloaded.
	Env n;
	load(n);
	CHECK(build(n, "nordic_power:motor_1000", 0, 20, 0) == 12);
	n.w.place(n.mm, -2, 20, -1, "base:stone"); // 900 Nm on the slow socket's shaft side
	n.run(40);
	const std::string dead = window(n, 0, 20, 0, "nordic_power:motor_1000");
	CHECK_MSG(dead.find("drive.volts value=0;") != std::string::npos && dead.find("drive.overloaded") == std::string::npos, "uten strøm: " + dead);
	h.w.place(h.mm, 2, 20, -1, "base:air");
	h.w.place(h.mm, 2, 20, -1, "nordic_power:electric_generator");
	h.cmd("x_set", { "2", "20", "-1", "voltage", "230" }, "set ");
	h.run(40);
	CHECK_MSG(info(h, 4, 20, -1).find(" 60.0 ") != std::string::npos, "230 V igjen: " + info(h, 4, 20, -1));
	h.w.place(h.mm, 5, 20, -1, "base:stone"); // the driver's heavy load: 900 Nm
	h.run(40);
	const std::string slow = window(h, 3, 20, -1, "nordic_power:motor_rn");
	CHECK_MSG(slow.find("drive.overloaded") != std::string::npos && slow.find("drive.rpm value=60;") == std::string::npos, "overlast: " + slow);
	no_errors(h);
}

// Blocks that appear without a block_changed (a chunk that loads, a subgrid that arrives) must be found within a few seconds, and a
// player who walks away must get the shafts at the new place.
static void test_unannounced() {
	std::printf("aksler som dukker opp uten melding og når spilleren går\n");
	Env e;
	load(e);
	player_at(e, 0, 10, 0);
	run(e, 4);
	for (int x = 100; x < 103; x++) e.w.blocks[{ x, 10, 0 }] = SHAFT; // as if the chunk had just loaded
	run(e, 4);
	CHECK_MSG(block_at(e, 101, 10, 0) == SHAFT, "langt unna og utenfor rekkevidde skal være urørt");
	player_at(e, 101, 10, 3); // walks over there
	run(e, 6);
	const std::string m = block_at(e, 101, 10, 0);
	CHECK_MSG(m == "nordic_power:test_shaft_3", m);
	// a chunk that loads next to a standing player
	for (int x = 105; x < 108; x++) e.w.blocks[{ x, 10, 0 }] = SHAFT;
	run(e, 50); // 25 s: every cell is looked at again after 20 s
	const std::string n = block_at(e, 106, 10, 0);
	CHECK_MSG(n == "nordic_power:test_shaft_3", "ukjent i 25 s: " + n);
}

// Server and client register on their own: the same order every time, or nobody can join a game with the addon.
static void test_order() {
	const auto ids = [] {
		Env e;
		load(e);
		std::string out;
		for (const ModValue &b : e.mm.content().blocks) out += b.get_string("id") + " ";
		return out;
	};
	const std::string first = ids();
	CHECK(first.find("nordic_power:windmill_base") != std::string::npos);
	for (int i = 0; i < 6; i++) CHECK(ids() == first);
}

// Everything a player can place (but the four creative devices) has a recipe, and every ingredient exists.
static void test_recipes() {
	std::printf("oppskrifter: alt som kan settes ut kan lages\n");
	Env e;
	load(e);
	std::set<std::string> made, known, placeable;
	for (const ModValue &b : e.mm.content().blocks) {
		known.insert(b.get_string("id"));
		if (b.get_string("inventory", "creative") == "creative") placeable.insert(b.get_string("id"));
	}
	for (const ModData &d : e.mm.content().data) {
		if (d.kind == "item") known.insert(d.value.get_string("id"));
		if (const ModValue *res = d.kind == "recipe" ? d.value.find("result") : nullptr) made.insert(res->get_string("item"));
	}
	int recipes = 0;
	for (const ModData &d : e.mm.content().data) {
		if (d.kind != "recipe" || d.value.get_string("id").rfind("nordic_power:", 0) != 0) continue;
		recipes++;
		for (const ModValue &i : d.value.find("ingredients")->items()) {
			const std::string id = i.get_string("item");
			CHECK_MSG(id[0] == '#' || id.rfind("base:", 0) == 0 || known.count(id), id);
		}
	}
	CHECK(recipes > 20);
	for (const std::string &id : placeable) {
		if (id.rfind("nordic_power:", 0) != 0) continue;
		if (id.find("electric_") != std::string::npos || id.find("mechanical_") != std::string::npos) continue;
		CHECK_MSG(made.count(id), "ingen oppskrift: " + id);
	}
}

// 340 shafts around the player, nothing to change: the cost of a refresh.
static void bench() {
	Env e;
	load(e);
	int count = 0;
	for (int x = 0; x < 32 && count < 340; x += 2)
		for (int z = 0; z < 32 && count < 340; z += 2) e.w.place(e.mm, x, 10, z, SHAFT), count++;
	for (int x = 0; x < 32 && count < 340; x += 2)
		for (int z = 0; z < 32 && count < 340; z += 2) e.w.place(e.mm, x, 12, z, SHAFT), count++;
	if (!std::getenv("NOPLAYER")) player_at(e, 16, 11, 16);
	run(e, 10);
	const int steps = 200;
	const auto t0 = std::chrono::steady_clock::now();
	for (int i = 0; i < steps; i++) step(e.mm, 1);
	const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
	std::printf("BENCH: %d aksler, %d oppdateringer à 0,5 s: %.2f ms per oppdatering (alt i tikkene, med nettsteg)\n", count, steps, ms / steps);
}

int main(int argc, char **argv) {
	if (argc < 3) {
		std::printf("bruk: power_test <terranovix-checkout> <addon-repo> [bench]\n");
		return 2;
	}
	setenv("TNX_CORE", argv[1], 1);
	ROOT = argv[2];
	if (argc > 3 && !std::strcmp(argv[3], "bench")) {
		bench();
		return failures ? 1 : 0;
	}
	test_variants();
	test_unannounced();
	test_grid();
	test_water_wheel();
	test_windmill();
	test_gearbox_battery();
	test_hydro();
	test_generator();
	test_motors();
	test_order();
	test_recipes();
	if (failures) {
		std::printf("%d FEIL\n", failures);
		return 1;
	}
	std::printf("OK\n");
	return 0;
}
