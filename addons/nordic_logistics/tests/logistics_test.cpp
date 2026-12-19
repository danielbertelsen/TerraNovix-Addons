// Nordic Logistics in the real mod engine (no Godot): loads base ids, Nordic Machines, Nordic Logistics and a small driver addon on a
// world in memory and checks: everything loads without errors; vacuum pipes join crates (send works, the items arrive);
// a sorter's filter lets one item through and refuses another; belts carry forward and refuse to go backwards, fast belts too;
// a junction splits one belt into two; the block_used handler sets and clears the sorter's filter; water goes from an intake through a
// pump into a tank but not backwards through a turned pump; a closed shutoff valve stops it; a compressor fills a gas tank.
//
//   tests/kjor_tester.sh <terranovix-checkout>     (builds the engine once in /tmp/tnxlib)
#include "grid_test_world.h"

#include <cstdio>

using namespace tnx;

static std::string ROOT;

static ModFiles driver_mod() {
	ModFiles drv;
	drv.folder = "drv";
	drv.files.push_back({ "mod.json", R"({"id":"drv","api":"1.171","main":"main.lua","depends":["nordic_logistics"],"permissions":["world.edit"]})" });
	drv.files.push_back({ "main.lua", R"(
		tnx.on("command", function(e)
			local a = e.args or {}
			local n = function(i) return tonumber(a[i]) or 0 end
			if e.name == "x_insert" then tnx.log("info", string.format("insert %g", tnx.transport.insert(n(1), n(2), n(3), a[4], n(5))))
			elseif e.name == "x_send" then
				local r = tnx.transport.send({ from = { n(1), n(2), n(3) }, to = { n(4), n(5), n(6) }, id = a[7], amount = n(8) })
				tnx.log("info", "send ok=" .. tostring(r.ok) .. " reason=" .. tostring(r.reason))
			elseif e.name == "x_info" then
				local i = tnx.grid.info(n(1), n(2), n(3))
				tnx.log("info", "info " .. tostring(i and i.role) .. " " .. tostring(i and i.resource))
			elseif e.name == "x_pressure" then
				local i = tnx.grid.info(n(1), n(2), n(3))
				tnx.log("info", string.format("pressure %.0f", i and i.network and i.network.pressure or -1))
			elseif e.name == "x_filter" then
				local f = tnx.transport.filter(n(1), n(2), n(3))
				tnx.log("info", "filter " .. (f and f.block and f.block.allow and f.block.allow[1] and "allow" or "none") .. " " .. tostring(f and f.block and f.block.allow and f.block.allow[1]))
			end
		end)
	)" });
	return drv;
}

static void load(Env &e) {
	ModValue v;
	std::string perr;
	CHECK_MSG(parse_json(slurp(std::string(getenv("TNX_CORE")) + "/game/mods/base/blocks.json"), v, perr), perr);
	std::vector<std::string> ids = { "base:air" };
	if (const ModValue *bl = v.find("blocks"))
		for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
	e.mm.set_base_blocks(ids);
	ModPackage pkg;
	std::string err;
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_machines/src", err), err);
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_logistics/src", err), err);
	for (auto &m : pkg.mods) { // both folders are called src: name them after their id
		if (m.folder == "src") m.folder = m.find("mod.json")->data.find("\"nordic_machines\"") != std::string::npos ? "nordic_machines" : "nordic_logistics";
	}
	pkg.mods.push_back(driver_mod());
	e.mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : e.mm.mods()) {
		if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	}
	CHECK_MSG(load_err.empty(), load_err);
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2 && (l.mod == "nordic_logistics" || l.mod == "drv")), l.text);
	e.mm.start_world(1, &e.w);
	take_log(e.mm);
}

static std::string S(int v) { return std::to_string(v); }
static const char *IRON = "base:iron_ingot", *COAL = "base:coal";

static std::string send(Env &e, int fx, int tx, int y, const char *id, int n) {
	return e.cmd("x_send", { S(fx), S(y), "0", S(tx), S(y), "0", id, S(n) }, "send");
}

static void test_pipes() {
	std::printf("vakuumrør: kasse - rør - kasse, og tilkobling av alle nodetypene\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	for (int x = 1; x <= 3; x++) w.place(e.mm, x, 10, 0, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 4, 10, 0, "nordic_logistics:crate");
	e.run(2);
	e.cmd("x_insert", { "0", "10", "0", IRON, "10" }, "insert");
	CHECK_MSG(send(e, 0, 4, 10, IRON, 6).find("send ok=true") == 0, all_of(e.log));
	e.run(10);
	CHECK_MSG(near(w.amount(4, 10, 0, IRON), 6), S(int(w.amount(4, 10, 0, IRON))));
	CHECK_MSG(near(w.amount(0, 10, 0, IRON), 4), S(int(w.amount(0, 10, 0, IRON))));
	// The pipe, crate, extractor, inserter, sorter and junction are all nodes in the shared tnx:items net.
	const char *nodes[] = { "vacuum_pipe", "crate", "extractor", "inserter", "sorter", "belt_junction" };
	int y = 12;
	for (const char *n : nodes) {
		w.place(e.mm, 20, y, 0, std::string("nordic_logistics:") + n);
		const std::string r = e.cmd("x_info", { "20", S(y), "0" }, "info");
		CHECK_MSG(r.find("tnx:items") != std::string::npos, std::string(n) + ": " + r);
		y += 2;
	}
	CHECK_MSG(e.cmd("x_info", { "20", "12", "0" }, "info") == "info conductor tnx:items", e.log.empty() ? "" : all_of(e.log));
}

static void test_sorter() {
	std::printf("sorterer: filter slipper ett gjennom og stenger ute et annet, block_used setter og fjerner filteret\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	// crate - pipe - sorter (turned: in west, out east) - pipe - crate
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	w.place(e.mm, 1, 10, 0, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 2, 10, 0, "nordic_logistics:sorter_rw");
	w.place(e.mm, 3, 10, 0, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 4, 10, 0, "nordic_logistics:crate");
	e.run(2);
	e.cmd("x_insert", { "0", "10", "0", IRON, "10" }, "insert");
	e.cmd("x_insert", { "0", "10", "0", COAL, "10" }, "insert");
	CHECK_MSG(send(e, 0, 4, 10, IRON, 2).find("send ok=true") == 0, all_of(e.log)); // no filter yet: everything passes
	// The player right-clicks the sorter with iron in hand.
	e.mm.set_players({ { 1, 2.5, 11.0, 2.5, 0 } });
	e.mm.on_client_added(1);
	ModValue a = ModValue::map();
	a.set("player", ModValue::integer(1));
	a.set("block", ModValue::string("nordic_logistics:sorter_rw"));
	a.set("x", ModValue::integer(2));
	a.set("y", ModValue::integer(10));
	a.set("z", ModValue::integer(0));
	a.set("item", ModValue::string(IRON));
	e.mm.dispatch("block_used", a);
	e.run(1);
	CHECK_MSG(e.cmd("x_filter", { "2", "10", "0" }, "filter") == std::string("filter allow ") + IRON, all_of(e.log));
	CHECK_MSG(send(e, 0, 4, 10, IRON, 2).find("send ok=true") == 0, all_of(e.log));
	CHECK_MSG(send(e, 0, 4, 10, COAL, 2).find("send ok=false") == 0, all_of(e.log));
	// An empty hand clears it again.
	a.set("item", ModValue::string(""));
	e.mm.dispatch("block_used", a);
	e.run(1);
	CHECK_MSG(e.cmd("x_filter", { "2", "10", "0" }, "filter").find("filter none") == 0, all_of(e.log));
	CHECK_MSG(send(e, 0, 4, 10, COAL, 2).find("send ok=true") == 0, all_of(e.log));
}

static void test_belts(const char *belt, const char *label) {
	std::printf("bånd (%s): fram, ikke baklengs, knutepunkt som deler i to\n", label);
	Env e;
	load(e);
	FakeWorld &w = e.w;
	const std::string b = std::string("nordic_logistics:") + belt + "_rw"; // in west, out east
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	for (int x = 1; x <= 3; x++) w.place(e.mm, x, 10, 0, b);
	w.place(e.mm, 4, 10, 0, "nordic_logistics:crate");
	e.run(2);
	e.cmd("x_insert", { "0", "10", "0", IRON, "10" }, "insert");
	e.cmd("x_insert", { "4", "10", "0", COAL, "10" }, "insert");
	CHECK_MSG(e.cmd("x_info", { "2", "10", "0" }, "info") == "info conveyor tnx:items", all_of(e.log));
	CHECK_MSG(send(e, 0, 4, 10, IRON, 5).find("send ok=true") == 0, all_of(e.log));
	e.run(10);
	CHECK_MSG(near(w.amount(4, 10, 0, IRON), 5), S(int(w.amount(4, 10, 0, IRON))));
	CHECK_MSG(send(e, 4, 0, 10, COAL, 3).find("send ok=false") == 0, all_of(e.log)); // nothing goes backwards

	// A junction after one belt: two belts lead away from it (east and a turned one south), each ends in a crate.
	w.place(e.mm, 0, 14, 0, "nordic_logistics:crate");
	w.place(e.mm, 1, 14, 0, b);
	w.place(e.mm, 2, 14, 0, "nordic_logistics:belt_junction");
	w.place(e.mm, 3, 14, 0, b);
	w.place(e.mm, 4, 14, 0, "nordic_logistics:crate");
	w.place(e.mm, 2, 14, 1, std::string("nordic_logistics:") + belt + "_rn"); // in north, out south
	w.place(e.mm, 2, 14, 2, "nordic_logistics:crate");
	e.run(2);
	e.cmd("x_insert", { "0", "14", "0", IRON, "20" }, "insert");
	CHECK_MSG(e.cmd("x_send", { "0", "14", "0", "4", "14", "0", IRON, "4" }, "send").find("send ok=true") == 0, all_of(e.log));
	CHECK_MSG(e.cmd("x_send", { "0", "14", "0", "2", "14", "2", IRON, "4" }, "send").find("send ok=true") == 0, all_of(e.log));
	e.run(10);
	CHECK_MSG(near(w.amount(4, 14, 0, IRON), 4), S(int(w.amount(4, 14, 0, IRON))));
	CHECK_MSG(near(w.amount(2, 14, 2, IRON), 4), S(int(w.amount(2, 14, 2, IRON))));
}

static void test_rise() {
	std::printf("stigende bånd: inn vest, ut opp, knutepunkt oppå og bånd videre\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	w.place(e.mm, 1, 10, 0, "nordic_logistics:belt_rise_rw"); // in west, out up
	w.place(e.mm, 1, 11, 0, "nordic_logistics:belt_junction");
	w.place(e.mm, 2, 11, 0, "nordic_logistics:belt_rw");
	w.place(e.mm, 3, 11, 0, "nordic_logistics:crate");
	e.run(2);
	CHECK_MSG(e.cmd("x_info", { "1", "10", "0" }, "info") == "info conveyor tnx:items", all_of(e.log));
	e.cmd("x_insert", { "0", "10", "0", IRON, "10" }, "insert");
	CHECK_MSG(e.cmd("x_send", { "0", "10", "0", "3", "11", "0", IRON, "5" }, "send").find("send ok=true") == 0, all_of(e.log));
	e.run(1);
	CHECK_MSG(w.item(1, 10, 0) == IRON, "the ramp says what it carries: " + w.item(1, 10, 0));
	e.run(9);
	CHECK_MSG(near(w.amount(3, 11, 0, IRON), 5), "opp: " + S(int(w.amount(3, 11, 0, IRON))));
	CHECK_MSG(e.cmd("x_send", { "3", "11", "0", "0", "10", "0", IRON, "1" }, "send").find("send ok=false") == 0, all_of(e.log)); // not back down
}

static const char *WATER = "tnx:water";

// x0 intake, x1 pipe, x2 the given middle block, x3 pipe, x4 tank, all on row y.
static void fluid_line(Env &e, int y, const std::string &mid) {
	e.w.place(e.mm, 0, y, 0, "nordic_logistics:fluid_intake");
	e.w.place(e.mm, 1, y, 0, "nordic_logistics:fluid_pipe");
	e.w.place(e.mm, 2, y, 0, mid);
	e.w.place(e.mm, 3, y, 0, "nordic_logistics:fluid_pipe");
	e.w.place(e.mm, 4, y, 0, "nordic_logistics:tank");
}

static void use_block(Env &e, const char *block, int x, int y) {
	ModValue a = ModValue::map();
	a.set("player", ModValue::integer(1));
	a.set("block", ModValue::string(block));
	a.set("x", ModValue::integer(x));
	a.set("y", ModValue::integer(y));
	a.set("z", ModValue::integer(0));
	a.set("item", ModValue::string(""));
	e.mm.dispatch("block_used", a);
	e.run(1);
}

static void test_fluids() {
	std::printf("væsker: inntak - pumpe - tank, ikke baklengs gjennom pumpa, stengeventil stopper\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	fluid_line(e, 10, "nordic_logistics:pump_rw"); // in west, out east
	fluid_line(e, 20, "nordic_logistics:pump_re"); // turned the other way
	fluid_line(e, 30, "nordic_logistics:shutoff_valve");
	e.run(2);
	CHECK_MSG(e.cmd("x_info", { "1", "10", "0" }, "info") == "info conductor tnx:fluid", all_of(e.log));
	CHECK_MSG(e.cmd("x_info", { "2", "10", "0" }, "info") == "info valve tnx:fluid", all_of(e.log));
	for (int y : { 10, 20, 30 }) e.cmd("x_insert", { "0", S(y), "0", WATER, "2" }, "insert");
	e.run(1);
	CHECK_MSG(w.item(1, 10, 0) == WATER && w.state_int(1, 10, 0, "arms_out") == 1, w.item(1, 10, 0) + " " + S(w.state_int(1, 10, 0, "arms_out"))); // the pipe before the pump shows the water going east (API 1.179)
	e.run(9);
	CHECK_MSG(near(w.amount(4, 10, 0, WATER), 2), "fram: " + std::to_string(w.amount(4, 10, 0, WATER)));
	CHECK_MSG(near(w.amount(4, 20, 0, WATER), 0), "baklengs: " + std::to_string(w.amount(4, 20, 0, WATER)));
	CHECK_MSG(near(w.amount(4, 30, 0, WATER), 2), "åpen ventil: " + std::to_string(w.amount(4, 30, 0, WATER)));
	// Close the valve: new water stays in the intake. Open it: it flows on.
	e.mm.set_players({ { 1, 2.5, 31.0, 2.5, 0 } });
	e.mm.on_client_added(1);
	use_block(e, "nordic_logistics:shutoff_valve", 2, 30);
	e.cmd("x_insert", { "0", "30", "0", WATER, "2" }, "insert");
	e.run(10);
	CHECK_MSG(near(w.amount(4, 30, 0, WATER), 2) && near(w.amount(0, 30, 0, WATER), 2),
			"stengt: " + std::to_string(w.amount(4, 30, 0, WATER)) + " " + std::to_string(w.amount(0, 30, 0, WATER)));
	use_block(e, "nordic_logistics:shutoff_valve", 2, 30);
	e.run(10);
	CHECK_MSG(near(w.amount(4, 30, 0, WATER), 4), "åpnet: " + std::to_string(w.amount(4, 30, 0, WATER)));
	// A gas tank takes no liquid, a liquid tank no gas.
	w.place(e.mm, 10, 40, 0, "nordic_logistics:gas_tank");
	CHECK_MSG(e.cmd("x_insert", { "10", "40", "0", WATER, "1" }, "insert") == "insert 0", all_of(e.log));
	CHECK_MSG(e.cmd("x_insert", { "4", "10", "0", "tnx:oxygen", "1" }, "insert") == "insert 0", all_of(e.log));
}

static void test_gas() {
	std::printf("gass: gasstank - rør - kompressor - rør - gasstank, til 600 kPa\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	w.place(e.mm, 0, 10, 0, "nordic_logistics:gas_tank");
	w.place(e.mm, 1, 10, 0, "nordic_logistics:gas_pipe");
	w.place(e.mm, 2, 10, 0, "nordic_logistics:compressor_rw");
	w.place(e.mm, 3, 10, 0, "nordic_logistics:gas_pipe");
	w.place(e.mm, 4, 10, 0, "nordic_logistics:gas_tank");
	e.run(2);
	CHECK_MSG(e.cmd("x_insert", { "0", "10", "0", "tnx:oxygen", "8" }, "insert") == "insert 8", all_of(e.log));
	e.run(2);
	// API 1.179 (punkt 392 og 394): the pipes say what goes through and which way (arms_in/arms_out: bit 0 east, bit 1 west).
	CHECK_MSG(w.item(3, 10, 0) == "tnx:oxygen" && w.item(1, 10, 0) == "tnx:oxygen", w.item(3, 10, 0) + " " + w.item(1, 10, 0));
	CHECK_MSG(w.state_int(3, 10, 0, "arms_in") == 2 && w.state_int(3, 10, 0, "arms_out") == 1, S(w.state_int(3, 10, 0, "arms_in")) + "/" + S(w.state_int(3, 10, 0, "arms_out")));
	CHECK_MSG(w.state_int(1, 10, 0, "arms_in") == 2 && w.state_int(1, 10, 0, "arms_out") == 1, S(w.state_int(1, 10, 0, "arms_in")) + "/" + S(w.state_int(1, 10, 0, "arms_out")));
	CHECK_MSG(w.item(4, 10, 0) == "tnx:oxygen", "the tank says what it holds: " + w.item(4, 10, 0));
	e.run(58);
	const double got = w.amount(4, 10, 0, "tnx:oxygen");
	CHECK_MSG(near(got, 4.8), "kompressor: " + std::to_string(got)); // stops at 600 of 1000 kPa: 4.8 of 8 m3
	CHECK_MSG(e.cmd("x_pressure", { "4", "10", "0" }, "pressure") == "pressure 600", all_of(e.log));
	CHECK_MSG(w.amount(0, 10, 0, "tnx:oxygen") < 8 - 4.8 + 1e-6, std::to_string(w.amount(0, 10, 0, "tnx:oxygen")));
}

int main(int argc, char **argv) {
	if (argc < 3) {
		std::printf("bruk: logistics_test <terranovix-checkout> <addon-repo>\n");
		return 2;
	}
	setenv("TNX_CORE", argv[1], 1);
	ROOT = argv[2];
	test_pipes();
	test_sorter();
	test_belts("belt", "vanlig");
	test_belts("belt_fast", "raskt");
	test_rise();
	test_fluids();
	test_gas();
	std::printf("OK\n");
	return 0;
}
