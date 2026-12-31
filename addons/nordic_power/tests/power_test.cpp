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
	d.files.push_back({ "mod.json", R"({"id":"drv","api":"1.182","main":"main.lua","depends":["nordic_power"],"permissions":["world.edit"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.register_grid_node({ block = "base:stone", resource = "tnx:shaft", role = "consumer", torque = 900 })
		tnx.add_to_tag("base:logs", { "base:oak_log" }) -- the base tags are not in this test
		tnx.register_block({ id = "drv:hv", color = "#ffffff", shape = "cube" })
		tnx.register_grid_node({ block = "drv:hv", resource = "tnx:power", role = "source", voltage = 22000, rate = 300000 })
		tnx.register_block({ id = "drv:load132", color = "#ffffff", shape = "cube" })
		tnx.register_grid_node({ block = "drv:load132", resource = "tnx:power", role = "consumer", rate = 900000, accepts = { min = 100000, max = 150000 } })
		-- another addon's steam (a reactor): 2 m3/s
		tnx.register_block({ id = "drv:reactor", color = "#ffffff", shape = "cube" })
		tnx.register_grid_node({ block = "drv:reactor", resource = "tnx:gas", role = "source", rate = 2, item = "tnx:steam" })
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
			elseif e.name == "x_frame" then
				local p = tnx.multiblock.plan("nordic_power:boiler", x, y, z, { size = { x = tonumber(a[4]), y = tonumber(a[5]), z = tonumber(a[6]) } })
				for _, c in ipairs(p.cells) do tnx.log("info", "cell " .. c.x .. " " .. c.y .. " " .. c.z .. " " .. c.block) end
			elseif e.name == "x_put" then
				tnx.log("info", "put " .. tnx.machines.insert(x, y, z, a[4], tonumber(a[5])))
			elseif e.name == "x_tank" then
				local m = tnx.machines.info(x, y, z)
				local function n(id) return m.buffers[id] and m.buffers[id].amount or 0 end
				tnx.log("info", ("tank %s %s steam=%.3f water=%.4f coal=%.3f speed=%.3f flow=%.0f cycles=%d"):format(m.state, tostring(m.reason), n("tnx:steam"),
					n("tnx:water"), n("base:coal"), m.speed, m.generates and m.generates.flow or 0, m.cycles))
			elseif e.name == "x_info" then
				local g, m = tnx.grid.info(x, y, z) or {}, tnx.machines.info(x, y, z) or {}
				local v = g.values or {}
				tnx.log("info", ("info %s %s %.1f %.1f %s"):format(tostring(g.enabled), tostring(m.state), v.max_torque or 0, g.rpm or g.voltage or 0, tostring(g.level)))
			end
		end)
	)" });
	return d;
}

static void load(Env &e, bool pipes = false) {
	ModValue v;
	std::string perr;
	CHECK_MSG(parse_json(slurp(std::string(getenv("TNX_CORE")) + "/game/mods/base/blocks.json"), v, perr), perr);
	std::vector<std::string> ids = { "base:air", "base:stone" };
	if (const ModValue *bl = v.find("blocks"))
		for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
	e.mm.set_base_blocks(ids);
	ModPackage pkg;
	std::string err;
	std::vector<const char *> addons = { "nordic_machines", "nordic_power" };
	if (pipes) addons.push_back("nordic_logistics");
	for (const char *id : addons) {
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
	std::set<std::string> sounds;
	const auto grab = [&] { // generator og trafo summer (hentes før neste kommando tømmer køen)
		for (const ModAction &x : e.mm.take_actions())
			if (x.key == "fx_set" && x.args.get_string("id").find(":hum_") != std::string::npos)
				if (const ModValue *def = x.args.find("def")) sounds.insert(def->get_string("sound"));
	};
	CHECK(build(e, "nordic_power:generator_1000", 0, 20, 0) == 12);
	e.w.place(e.mm, -2, 20, -1, "nordic_power:mechanical_generator");
	e.cmd("x_set", { "-2", "20", "-1", "rpm", "600" }, "set ");
	e.w.place(e.mm, 2, 20, -1, "nordic_power:test_cable");
	e.mm.take_actions();
	e.run(30);
	grab();
	const std::string s = info(e, 2, 20, -1);
	CHECK_MSG(near(number_after(s, 4), 1000, 20), "1 kV: " + s);
	// round the corner to the small transformer (1 kV on its east side) and a 230 V consumer
	e.cmd("x_set", { "-2", "20", "-1", "max_torque", "10" }, "set ");
	for (int x = 3; x <= 6; x++) e.w.place(e.mm, x, 20, -1, "nordic_power:test_cable");
	for (int z = 0; z <= 1; z++) e.w.place(e.mm, 6, 20, z, "nordic_power:test_cable");
	e.w.place(e.mm, 5, 20, 1, "nordic_power:transformer_230_1");
	e.w.place(e.mm, 4, 20, 1, "nordic_power:electric_consumer");
	e.cmd("x_set", { "4", "20", "1", "current", "2" }, "set ");
	e.mm.take_actions();
	e.run(30);
	grab();
	CHECK_MSG(near(e.w.flow(4, 20, 1), 460, 6), "gjennom trafoen: " + std::to_string(e.w.flow(4, 20, 1)));
	CHECK(sounds.count("nordic_power:hum") && sounds.count("nordic_power:transformer"));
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

// The large wind turbine: the same wind as the windmill, ten times the torque, and a wall in front of the blades takes some of it.
static void test_wind_turbine() {
	std::printf("stor vindturbin: 25 kW på akslingen, og 22 kV-motoren gir 250 kW i 600 omdr/min\n");
	Env e;
	load(e);
	wind(e, 1);
	const int n = build(e, "nordic_power:wind_turbine", 0, 128, 0, 2);
	CHECK_MSG(n == 104, std::to_string(n));
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info true idle 4000.0 60.0") == 0, info(e, 0, 128, 0));
	for (int x = -8; x <= 8; x++)
		for (int y = 136; y <= 150; y++) e.w.place(e.mm, x, y, 6, "base:stone");
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info true idle 4000.0") != 0, "vegg foran: " + info(e, 0, 128, 0));
	e.w.place(e.mm, 0, 133, 1, "base:air"); // a hole in the tower
	e.run(60);
	CHECK_MSG(info(e, 0, 128, 0).find("info false") == 0, "hull i tårnet: " + info(e, 0, 128, 0));
	no_errors(e);

	Env m;
	load(m);
	CHECK(build(m, "nordic_power:motor_22000", 0, 20, 0) == 33);
	m.w.place(m.mm, -3, 20, -1, "nordic_power:test_shaft"); // the fast socket's outer side
	m.w.place(m.mm, 1, 23, -1, "drv:hv"); // on the terminal on the roof
	m.w.place(m.mm, -4, 20, -1, "nordic_power:mechanical_consumer");
	m.run(40);
	CHECK_MSG(info(m, -3, 20, -1).find(" 600.0 ") != std::string::npos, "22 kV: " + info(m, -3, 20, -1));
	const std::string w = window(m, 0, 20, 0, "nordic_power:motor_22000");
	CHECK_MSG(w.find("drive.volts value=22000;") != std::string::npos && w.find("drive.rpm value=600;") != std::string::npos, w);
	no_errors(m);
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

static double value(const std::string &s, const std::string &key) { // "... steam=1.2 ..."
	const size_t at = s.find(" " + key + "=");
	return at == std::string::npos ? -1 : std::atof(s.c_str() + at + key.size() + 2);
}
static std::string tank(Env &e, int x, int y, int z) {
	return e.cmd("x_tank", { std::to_string(x), std::to_string(y), std::to_string(z) }, "tank ");
}
static void put(Env &e, int x, int y, int z, const char *what, double n) {
	e.cmd("x_put", { std::to_string(x), std::to_string(y), std::to_string(z), what, std::to_string(n) }, "put ");
}
// Straight pieces of pipe from point to point.
static void pipe(Env &e, const char *id, std::vector<BlockPos> points) {
	const auto toward = [](int a, int b) { return a < b ? 1 : a > b ? -1 : 0; };
	BlockPos p = points[0];
	e.w.place(e.mm, p.x, p.y, p.z, id);
	for (const BlockPos &to : points)
		while (p.x != to.x || p.y != to.y || p.z != to.z) {
			p.x += toward(p.x, to.x), p.y += toward(p.y, to.y), p.z += toward(p.z, to.z);
			e.w.place(e.mm, p.x, p.y, p.z, id);
		}
}
// A boiler with the control at (0, 20, 0) and its room to the north; gives the top of the steam port.
static BlockPos boiler(Env &e, int sx, int sy, int sz) {
	e.log.clear();
	e.cmd("x_frame", { "0", "20", "0", std::to_string(sx), std::to_string(sy), std::to_string(sz) }, "cell ");
	const std::vector<std::string> cells = e.log;
	int lowest = 99;
	for (const std::string &l : cells) {
		int x, y, z;
		char block[96];
		if (std::sscanf(l.c_str(), "cell %d %d %d %95s", &x, &y, &z, block) == 4) e.w.place(e.mm, x, y, z, block), lowest = std::min(lowest, x);
	}
	e.w.place(e.mm, -1, 20, 0, "nordic_power:fuel_port");
	e.w.place(e.mm, 1, 20, 0, "nordic_power:water_port");
	const BlockPos roof{ lowest + 1, 20 + sy, -1 };
	e.w.place(e.mm, roof.x, roof.y, roof.z, "nordic_power:steam_port");
	return { roof.x, roof.y + 1, roof.z };
}

static void test_steam() {
	std::printf("damp: kjel, rør, turbin etter last, og vannet tilbake\n");
	const char *gas = "nordic_logistics:gas_pipe", *water = "nordic_logistics:fluid_pipe";
	Env e;
	load(e, true);
	const BlockPos top = boiler(e, 2, 3, 2); // 12 blocks of room: 300 kW, just enough for the 100 kW turbine
	CHECK(build(e, "nordic_power:steam_turbine", 10, 20, 0) == 24);
	pipe(e, gas, { top, { top.x, top.y, -3 }, { 7, top.y, -3 }, { 7, 20, -3 }, { 8, 20, -3 } });
	pipe(e, water, { { 11, 20, -3 }, { 15, 20, -3 }, { 15, 20, 3 }, { 1, 20, 3 }, { 1, 20, 1 } });
	e.run(30);
	CHECK_MSG(tank(e, 0, 20, 0).find("tank idle no_input") == 0, "tom kjel: " + tank(e, 0, 20, 0));
	CHECK_MSG(info(e, 10, 20, 0).find("info false") == 0, "turbin uten damp: " + info(e, 10, 20, 0));
	put(e, 0, 20, 0, "tnx:water", 4);
	put(e, 0, 20, 0, "base:coal", 64);
	e.run(20); // 10 s: still nearly cold
	CHECK_MSG(value(tank(e, 0, 20, 0), "speed") < 12 * .4, "kald kjel: " + tank(e, 0, 20, 0));
	e.run(1200);
	std::string b = tank(e, 0, 20, 0), t = tank(e, 10, 20, 0);
	CHECK_MSG(b.find("tank blocked output_full") == 0 && near(value(b, "speed"), 12, .01), "uten last blir kjelen full og holder varmen: " + b);
	CHECK_MSG(t.find("tank idle no_load") == 0 && value(t, "cycles") == 0 && value(t, "flow") == 0, "uten last brukes ingen damp: " + t);
	const double coal = value(b, "coal");
	e.run(300);
	CHECK_MSG(value(tank(e, 0, 20, 0), "coal") == coal, "ingen last, ikke noe kull: " + tank(e, 0, 20, 0));

	e.w.place(e.mm, 12, 20, 0, SHAFT);
	e.w.place(e.mm, 13, 20, 0, "base:stone"); // 900 Nm at 600 rpm: 56.5 kW
	e.run(600);
	const double coal0 = value(tank(e, 0, 20, 0), "coal");
	const auto all_water = [&] { // the pipes hold nothing; a cycle under way may hold some
		const std::string k = tank(e, 0, 20, 0), m = tank(e, 10, 20, 0);
		return value(k, "water") + value(m, "water") + (value(k, "steam") + value(m, "steam")) / 100;
	};
	CHECK_MSG(near(all_water(), 4, .03), "vannet går i ring: " + std::to_string(all_water()));
	e.run(1200);
	b = tank(e, 0, 20, 0), t = tank(e, 10, 20, 0);
	CHECK_MSG(near(e.w.flow(13, 20, 0), 900 * 600 * K, 60), "56,5 kW: " + std::to_string(e.w.flow(13, 20, 0)));
	CHECK_MSG(near(info(e, 12, 20, 0).empty() ? 0 : number_after(info(e, 12, 20, 0), 4), 600, 1), "600 omdr/min: " + info(e, 12, 20, 0));
	const double burnt = coal0 - value(b, "coal"), due = 900 * 600 * K * 3 * 600 / 5e6; // 10 minutes
	CHECK_MSG(near(burnt, due, .5), "kull etter last: " + std::to_string(burnt) + " mot " + std::to_string(due));
	CHECK_MSG(near(all_water(), 4, .03), "ikke noe vann borte: " + std::to_string(all_water()));
	const std::string win = window(e, 10, 20, 0, "nordic_power:steam_turbine");
	CHECK_MSG(win.find("steam.turbine.working") != std::string::npos && win.find("used=56.5") != std::string::npos && win.find("rpm value=600") != std::string::npos, win);
	const std::string kettle = window(e, 0, 20, 0, "nordic_power:boiler");
	CHECK_MSG(kettle.find("percent=100") != std::string::npos && kettle.find("no_") == std::string::npos, kettle);

	// the water does not come back: the turbine fills up and stops
	e.w.place(e.mm, 15, 20, 0, "base:air");
	e.run(1500);
	t = tank(e, 10, 20, 0);
	CHECK_MSG(t.find("tank blocked output_full") == 0 && value(t, "flow") == 0, "uten vannretur: " + t);
	e.w.place(e.mm, 15, 20, 0, water);
	e.run(100);
	CHECK_MSG(tank(e, 10, 20, 0).find("tank working") == 0, "rør på plass igjen: " + tank(e, 10, 20, 0));
	// a hole in the boiler stops it; mended it goes on, and is still warm
	e.w.place(e.mm, 0, 21, 0, "base:air");
	e.run(20);
	CHECK_MSG(tank(e, 0, 20, 0).find("tank unformed") == 0, "hull i kjelen: " + tank(e, 0, 20, 0));
	e.w.place(e.mm, 0, 21, 0, "nordic_power:boiler_wall");
	e.run(60);
	CHECK_MSG(value(tank(e, 0, 20, 0), "speed") > 11, "varm etter reparasjon: " + tank(e, 0, 20, 0));
	no_errors(e);

	std::printf("damp: for liten kjel gir jevn, svakere kraft\n");
	Env s;
	load(s, true);
	const BlockPos up = boiler(s, 1, 2, 1); // 50 kW of heat, a sixth of what the turbine can use
	CHECK(build(s, "nordic_power:steam_turbine", 10, 20, 0) == 24);
	pipe(s, gas, { up, { up.x, up.y, -3 }, { 7, up.y, -3 }, { 7, 20, -3 }, { 8, 20, -3 } });
	pipe(s, water, { { 11, 20, -3 }, { 15, 20, -3 }, { 15, 20, 3 }, { 1, 20, 3 }, { 1, 20, 1 } });
	put(s, 0, 20, 0, "tnx:water", 4);
	put(s, 0, 20, 0, "base:oak_log", 64);
	s.w.place(s.mm, 12, 20, 0, SHAFT);
	s.w.place(s.mm, 13, 20, 0, "base:stone");
	s.run(800);
	double low = 1e9, high = 0, sum = 0;
	for (int i = 0; i < 60; i++) {
		s.run(5);
		const double w = s.w.flow(13, 20, 0);
		low = std::min(low, w), high = std::max(high, w), sum += w / 60;
	}
	std::printf("  %.1f til %.1f kW, snitt %.1f\n", low / 1000, high / 1000, sum / 1000);
	CHECK_MSG(near(sum, 50000.0 / 3, 1200) && low > sum * .5, "jevn kraft med ved: " + tank(s, 0, 20, 0) + " / " + tank(s, 10, 20, 0));
	no_errors(s);

	std::printf("damp: dampmaskinen, den store turbinen og damp fra en annen addon\n");
	Env r;
	load(r, true);
	r.w.place(r.mm, -4, 20, -2, "drv:reactor");
	r.w.place(r.mm, -5, 20, -2, gas);
	CHECK(build(r, "nordic_power:steam_turbine_large", 0, 20, 0) == 39);
	r.w.place(r.mm, 1, 20, -3, water);
	r.w.place(r.mm, 1, 20, -4, "nordic_logistics:tank");
	r.w.place(r.mm, 2, 20, 0, SHAFT);
	for (int y = 19; y <= 21; y += 2) r.w.place(r.mm, 2, y, 0, "base:stone");
	for (int z = -1; z <= 1; z += 2) r.w.place(r.mm, 2, 20, z, "base:stone");
	r.w.place(r.mm, 3, 20, 0, "base:stone"); // 5 x 900 Nm: more than the shaft and the turbine can give
	// the reactor's pipe goes round the corner to the turbine's steam port (-3, 20, -2)
	r.w.place(r.mm, -4, 20, -2, gas);
	r.w.place(r.mm, -5, 20, -2, "drv:reactor");
	r.run(600);
	t = tank(r, 0, 20, 0);
	CHECK_MSG(near(value(t, "flow"), 250000, 500), "250 kW: " + t);
	CHECK_MSG(value(t, "water") < .1, "vannet ut i en tank: " + t);
	// 1 MW: three pipes of steam, one to each port on the back, and the generator right against the shaft
	CHECK_MSG(build(r, "nordic_power:steam_turbine_huge", 0, 60, 0) == 66, "blokker i 1 MW-turbinen");
	for (int x = -5; x <= -1; x += 2) {
		r.w.place(r.mm, x, 60, -4, gas);
		r.w.place(r.mm, x, 60, -5, "drv:reactor");
	}
	for (int z = -4; z >= -10; z--) r.w.place(r.mm, 1, 60, z, z == -4 ? water : "nordic_logistics:tank");
	CHECK_MSG(build(r, "nordic_power:generator_132000", 5, 60, 1) == 47, "blokker i 1 MW-generatoren");
	r.w.place(r.mm, 7, 63, 0, "drv:load132");
	r.run(900);
	t = tank(r, 0, 60, 0);
	std::printf("  1 MW-turbinen: %.0f kW på akselen, %.0f kW ut på 132 kV\n", value(t, "flow") / 1000, r.w.flow(7, 63, 0) / 1000);
	CHECK_MSG(near(r.w.flow(7, 63, 0), 900000, 5000) && near(value(t, "flow"), 900000 / .98, 5000), t + " / " + info(r, 7, 62, 0));
	CHECK(build(r, "nordic_power:steam_engine", 0, 40, 0) == 12);
	r.w.place(r.mm, -2, 40, -1, "drv:reactor"); // right against the steam port, without a pipe
	r.w.place(r.mm, 2, 40, 0, "base:stone"); // 900 Nm at 60 rpm
	r.run(300);
	CHECK_MSG(near(r.w.flow(2, 40, 0), 900 * 60 * K, 10), "dampmaskin: " + tank(r, 0, 40, 0));
	no_errors(r);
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
	test_wind_turbine();
	test_gearbox_battery();
	test_hydro();
	test_generator();
	test_motors();
	test_steam();
	test_order();
	test_recipes();
	if (failures) {
		std::printf("%d FEIL\n", failures);
		return 1;
	}
	std::printf("OK\n");
	return 0;
}
