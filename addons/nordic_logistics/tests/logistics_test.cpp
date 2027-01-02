// Nordic Logistics in the real mod engine (no Godot): loads base ids, Nordic Machines, Nordic Logistics and a small driver addon on a
// world in memory and checks: everything loads without errors; vacuum pipes join crates (send works, the items arrive);
// a sorter's filter lets one item through and refuses another; belts carry forward and refuse to go backwards, fast belts too;
// a junction splits one belt into two; the block_used handler sets and clears the sorter's filter; water goes from an intake through a
// pump into a tank but not backwards through a turned pump; a closed shutoff valve stops it; a compressor fills a gas tank;
// the order terminal fetches from the crates, hands over to a chest and keeps it stocked; the big tank fills and empties by its ports;
// drawers, barrels and the big storage are in drawers_part.h, autocrafting in crafting_part.h.
//
//   tests/kjor_tester.sh <terranovix-checkout>     (builds the engine once in /tmp/tnxlib)
#include "ui_delta.h"
#include "grid_test_world.h"

#include <cstdio>

using namespace tnx;

static std::string ROOT;

static ModFiles driver_mod() {
	ModFiles drv;
	drv.folder = "drv";
	drv.files.push_back({ "mod.json", R"({"id":"drv","api":"1.171","main":"main.lua","depends":["nordic_logistics"],"permissions":["world.edit","players.items","entities.edit"]})" });
	drv.files.push_back({ "main.lua", R"(
		tnx.on("command", function(e)
			local a = e.args or {}
			local n = function(i) return tonumber(a[i]) or 0 end
			if e.name == "x_run" then
				local ok, r = pcall(load(a[1]))
				tnx.log("info", (ok and "=> " or "ERR ") .. tostring(r))
			elseif e.name == "x_insert" then tnx.log("info", string.format("insert %g", tnx.transport.insert(n(1), n(2), n(3), a[4], n(5))))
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

static void load(Env &e, const std::string &file = "") {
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
	if (!file.empty()) e.mm.open_addon_data(file);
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

// ---- The order terminal and the big tank ---------------------------------------------------------

// Chests as the game would answer (containers.* is GDScript there): position -> item -> count.
static std::map<BlockPos, std::map<std::string, int64_t>> chests;
static ModValue chest_query(const ModValue &q) {
	ModValue r = ModValue::map();
	const auto it = chests.find({ int(q.get_int("x")), int(q.get_int("y")), int(q.get_int("z")) });
	const std::string op = q.get_string("op"), item = q.get_string("item");
	r.set("ok", ModValue::boolean(it != chests.end()));
	if (it == chests.end()) return r;
	r.set("kind", ModValue::string("chest"));
	if (op == "containers_list") r.set("slots", ModValue::list());
	else if (op == "containers_count") r.set("count", ModValue::integer(it->second[item]));
	else if (op == "containers_insert") {
		it->second[item] += q.get_int("count");
		r.set("moved", ModValue::integer(q.get_int("count")));
		r.set("left", ModValue::integer(0));
	}
	return r;
}

static std::string lua(Env &e, const std::string &code) {
	const std::string r = e.cmd("x_run", { code }, "=> ");
	CHECK_MSG(!r.empty(), code + "\n" + all_of(e.log));
	return r.empty() ? r : r.substr(3);
}
static std::string held(Env &e, int x, int y, int z, const std::string &item) {
	return lua(e, "local c = tnx.transport.contents(" + S(x) + "," + S(y) + "," + S(z) + ") return math.floor((c and c.items and c.items['" + item + "'] or 0) + 0.0001)");
}

// The player at x, y, z clicks a block, and what the server answers with is kept in `ui`.
static ModValue ui; // the window on top
static void take_ui(Env &e) {
	static std::map<std::string, ModValue> sent;
	for (const ModAction &a : e.mm.take_actions()) {
		if (a.type != ModAction::Type::Ui) continue;
		if (a.key == "ui_open") ui = sent[a.args.get_string("id")] = ui_full(sent[a.args.get_string("id")], a.args);
		if (a.key == "ui_close" && a.args.get_string("id") == ui.get_string("id")) ui = sent["nordic_logistics:order_terminal"]; // the one under it
	}
}
static void no_errors(Env &e, const char *what) {
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(l.level < 2, std::string(what) + ": " + l.text);
}
static void click(Env &e, const std::string &block, int x, int y, int z, const char *item = "") {
	e.mm.set_players({ { 1, x + 0.5, y + 1.0, z - 1.5, 0 } });
	e.mm.on_client_added(1);
	ModValue a = ModValue::map();
	a.set("player", ModValue::integer(1));
	a.set("block", ModValue::string(block));
	a.set("x", ModValue::integer(x));
	a.set("y", ModValue::integer(y));
	a.set("z", ModValue::integer(z));
	a.set("item", ModValue::string(item));
	ui = ModValue();
	e.mm.dispatch("block_used", a);
	no_errors(e, "klikk");
	take_ui(e);
}
static void answer(Env &e, const std::string &what, ModValue a) { // as the player's own window would
	a.set("window", ModValue::string(ui.get_string("id")));
	std::string err;
	CHECK_MSG(e.mm.ui_answer(1, a, err), what + ": " + err);
	no_errors(e, what.c_str());
	take_ui(e);
}
static void press(Env &e, const std::string &button, const std::string &row = "") {
	ModValue a = ModValue::map();
	a.set("button", ModValue::string(button));
	if (!row.empty()) a.set("row", ModValue::string(row));
	answer(e, button, a);
}
static void change(Env &e, const std::string &field, const ModValue &v) {
	ModValue a = ModValue::map(), values = ModValue::map();
	values.set(field, v);
	a.set("changed", ModValue::string(field));
	a.set("values", values);
	answer(e, field, a);
}
static const ModValue *part(const std::string &id) {
	const ModValue *list = ui.find("widgets");
	if (!list) return nullptr;
	for (const ModValue &w : list->items())
		if (w.get_string("id") == id) return &w;
	return nullptr;
}
// The id of the row for an item (or with a text in its args) in one of the window's lists; "" when it is not there.
static std::string row(const std::string &list, const std::string &item, const char *arg = nullptr, int64_t value = 0) {
	const ModValue *w = part(list), *rows = w ? w->find("rows") : nullptr;
	if (!rows) return "";
	for (const ModValue &r : rows->items()) {
		if (!arg && (r.get_string("item") == item || r.get_string("text") == item)) // the base's items are not loaded here: some rows show the id
			 return r.get_string("id");
		if (arg && r.find("args") && r.find("args")->get_int(arg, -999) == value) return r.get_string("id");
	}
	return "";
}

static const char *TERMINAL = "nordic_logistics:order_terminal";
// Types a number in the small window of the terminal and presses its button.
static void choose(Env &e, const char *n) {
	CHECK_MSG(ui.get_string("id") == "nordic_logistics:order_amount", "vinduet for antall: " + ui.get_string("id"));
	change(e, "amount", ModValue::string(n));
	press(e, "go");
}

static void test_extractor() {
	std::printf("uttrekker: nettet fyller den aldri, og barrer ingen vil ha stenger ikke for kullet\n");
	Env e;
	load(e);
	FakeWorld &w = e.w;
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	w.place(e.mm, 1, 10, 0, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 2, 10, 0, "nordic_logistics:extractor");
	e.run(2);
	e.cmd("x_insert", { "0", "10", "0", COAL, "20" }, "insert");
	CHECK_MSG(send(e, 0, 2, 10, COAL, 2).find("no_network_fill") != std::string::npos, all_of(e.log));
	e.run(10);
	CHECK_MSG(near(w.amount(2, 10, 0, COAL), 0), "nettet la noe i den");
	CHECK(e.cmd("x_insert", { "2", "10", "0", IRON, "16" }, "insert") == "insert 4");
	CHECK(e.cmd("x_insert", { "2", "10", "0", COAL, "16" }, "insert") == "insert 4");
	no_errors(e, "uttrekker");
}

static void test_orders() {
	std::printf("bestilling: fra to kasser til terminalen, rør i kassa og ikke av seg selv, videre til kista, hold fylt, ruter\n");
	Env e;
	load(e);
	chests.clear();
	e.mm.set_game_query(chest_query);
	FakeWorld &w = e.w;
	// crate - pipe - pipe - pipe - terminal; a second crate under the middle pipe, a belt out of a third that leads away
	w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	for (int x = 1; x <= 3; x++) w.place(e.mm, x, 10, 0, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 2, 9, 0, "nordic_logistics:crate");
	w.place(e.mm, 4, 10, 0, TERMINAL);
	w.place(e.mm, 1, 10, 1, "nordic_logistics:belt_rn"); // in north, out south: away from the pipe
	w.place(e.mm, 1, 10, 2, "nordic_logistics:crate");
	e.run(2);
	e.cmd("x_insert", { "0", "10", "0", IRON, "30" }, "insert");
	e.cmd("x_insert", { "2", "9", "0", IRON, "20" }, "insert");
	e.cmd("x_insert", { "1", "10", "2", COAL, "5" }, "insert"); // cannot come back up the belt
	e.run(20);
	CHECK_MSG(held(e, 4, 10, 0, IRON) == "0", "ingenting kommer uten bestilling: " + held(e, 4, 10, 0, IRON));

	click(e, TERMINAL, 4, 10, 0);
	CHECK_MSG(!row("order", IRON).empty(), "jern står i lista");
	CHECK_MSG(row("order", COAL).empty(), "kull bak båndet kan ikke bestilles");
	const ModValue *grid = part("order");
	CHECK_MSG(grid && grid->get_int("cell") > 0 && grid->find("rows")->items()[0].get_int("count") == 50, "rutenett med antallet fra begge kassene");
	press(e, "order", row("order", IRON));
	press(e, "step6"); // +64
	CHECK_MSG(part("amount") && part("amount")->get_string("value") == "64", "fra 1 til 64");
	press(e, "step1");
	CHECK(part("amount")->get_string("value") == "1");
	change(e, "amount", ModValue::string("tull"));
	CHECK(part("amount")->get_string("value") == "1");
	press(e, "back");
	CHECK_MSG(ui.get_string("id") == TERMINAL, "tilbake til rutenettet");
	press(e, "order", row("order", IRON));
	ModValue who = ModValue::map(), players = ModValue::map(), state = ModValue::map(); // punkt 912: the server knows the name
	who.set("name", ModValue::string("Kari"));
	players.set("1", who);
	state.set("players", players);
	e.mm.set_game_state(state);
	choose(e, "64"); // only 50 there: those come
	CHECK_MSG(!row("busy", IRON).empty(), "bestillingen vises");
	CHECK_MSG(part("busy")->find("rows")->items()[0].find("args")->get_string("by") == "Kari", "lista sier hvem som bestilte");
	e.run(40);
	CHECK_MSG(held(e, 4, 10, 0, IRON) == "50", "fra begge kassene: " + held(e, 4, 10, 0, IRON));
	take_ui(e);
	CHECK_MSG(part("busy") && part("busy")->find("rows")->items().size() == 1 && !row("busy", IRON).empty(), "bestillingen er ferdig og klar til å tas");
	CHECK_MSG(part("busy")->find("rows")->items()[0].find("args")->get_string("by") == "Kari", "ferdig bestilling sier hvem som bestilte (917)");
	CHECK(row("order", IRON).empty());
	press(e, "busy", row("busy", IRON));
	CHECK_MSG(held(e, 4, 10, 0, IRON) == "0", "tatt: " + held(e, 4, 10, 0, IRON));

	// A chest next to the terminal gets what comes.
	chests[{ 5, 10, 0 }] = {};
	e.cmd("x_insert", { "0", "10", "0", IRON, "100" }, "insert");
	e.run(3);
	take_ui(e); // it shows up by itself
	press(e, "order", row("order", IRON));
	choose(e, "16");
	e.run(30);
	CHECK_MSG((chests[{ 5, 10, 0 }][IRON]) == 16, "kista: " + S(int(chests[{ 5, 10, 0 }][IRON])));

	// Keep 64 in the chest; when some are taken they come again, and never more than that.
	change(e, "page", ModValue::string("keep"));
	press(e, "keep", row("keep", IRON));
	choose(e, "64");
	CHECK(!row("kept", IRON).empty());
	e.run(150);
	CHECK_MSG((chests[{ 5, 10, 0 }][IRON]) == 64, "hold fylt: " + S(int(chests[{ 5, 10, 0 }][IRON])));
	chests[{ 5, 10, 0 }][IRON] = 50;
	e.run(150);
	CHECK_MSG((chests[{ 5, 10, 0 }][IRON]) == 64, "fylt på igjen: " + S(int(chests[{ 5, 10, 0 }][IRON])));
	take_ui(e);
	press(e, "kept", row("kept", IRON));
	CHECK(row("kept", IRON).empty());

	// Routes: priority and filter of the crate at 2, 9, 0.
	change(e, "page", ModValue::string("routes"));
	press(e, "route", row("route", "", "y", 9));
	CHECK(part("priority") && part("filter"));
	change(e, "priority", ModValue::number(30));
	CHECK_MSG(part("priority") && part("priority")->get_number("value", 0) == 30, "glideren blir stående");
	e.run(1);
	CHECK_MSG(lua(e, "return math.floor(tnx.grid.info(2, 9, 0).priority)") == "30", "prioritet");
	press(e, "filter", row("filter", IRON));
	CHECK_MSG(e.cmd("x_filter", { "2", "9", "0" }, "filter") == std::string("filter allow ") + IRON, all_of(e.log));
	press(e, "filter", row("filter", IRON));
	CHECK_MSG(e.cmd("x_filter", { "2", "9", "0" }, "filter").find("filter none") == 0, all_of(e.log));
	press(e, "back");
	CHECK(part("route"));

	// Breaking the terminal gives back what waits in it.
	chests.clear();
	change(e, "page", ModValue::string("order"));
	press(e, "order", row("order", IRON));
	choose(e, "16");
	e.run(30);
	CHECK(held(e, 4, 10, 0, IRON) != "0");
	std::string air = "base:air", reason;
	CHECK_MSG(e.mm.before_block_change({ 4, 10, 0 }, TERMINAL, air, 1, reason), reason);
	CHECK_MSG(held(e, 4, 10, 0, IRON) == "0", "terminalen brytes: " + held(e, 4, 10, 0, IRON));
	no_errors(e, "bestilling");
}

static void test_big_tank() {
	std::printf("stor tank: bygges av vegger, fylles og tømmes gjennom portene, én væske, innholdet tåler en ødelagt vegg\n");
	for (int n : { 1, 3 }) {
		Env e;
		load(e);
		FakeWorld &w = e.w;
		const std::string wall = "nordic_logistics:tank_wall", ctrl = "nordic_logistics:tank_controller", port = "nordic_logistics:tank_port";
		w.place(e.mm, 1, 11, 0, ctrl);
		click(e, ctrl, 1, 11, 0);
		CHECK(part("size") && part("preview"));
		change(e, "size", ModValue::number(n));
		press(e, "preview");
		for (int x = 0; x <= n + 1; x++)
			for (int y = 10; y <= 11 + n; y++)
				for (int z = 0; z <= n + 1; z++) {
					const bool inside = x > 0 && x <= n && y > 10 && y <= 10 + n && z > 0 && z <= n;
					const bool face = x == n + 1 && y > 10 && y <= 10 + n && z > 0 && z <= n; // one side of glass
					if (!inside && !(x == 1 && y == 11 && z == 0)) w.place(e.mm, x, y, z, face ? "base:glass" : wall);
				}
		w.place(e.mm, 0, 11, 1, port);
		w.place(e.mm, n + 1, 11, 1, port);
		// A full tank west of one port, an empty one with a pump east of the other.
		w.place(e.mm, -1, 11, 1, "nordic_logistics:fluid_pipe");
		w.place(e.mm, -2, 11, 1, "nordic_logistics:pump_rw");
		w.place(e.mm, -3, 11, 1, "nordic_logistics:tank");
		e.run(5);
		CHECK_MSG(lua(e, "local i = tnx.multiblock.info(1, 11, 0) return tostring(i and i.formed) .. ' ' .. #(i.hatches or {})") == "true 2", "formet: " + S(n));
		const std::string amount = "local c = tnx.components.get_block(1, 11, 0, 'nordic_logistics:tank_contents') or {} return math.floor((c.amount or 0) + 0.5) .. ' ' .. (c.fluid or '')";
		e.cmd("x_insert", { "-3", "11", "1", WATER, "16" }, "insert");
		e.run(100);
		const std::string filled = lua(e, amount);
		const double in_ports = std::stod(held(e, 0, 11, 1, WATER)) + std::stod(held(e, n + 1, 11, 1, WATER));
		CHECK_MSG(filled == "8 tnx:water" && near(in_ports, 8), "fylt: " + filled + ", i portene " + std::to_string(in_ports));
		const std::string fill = "local f = tnx.components.get_block(1, 11, 0, 'tnx:multiblock_fill') return f and f.item .. ' ' .. math.floor(f.level * 100 + 0.5) or 'nil'";
		CHECK_MSG(lua(e, fill) == (n == 1 ? "tnx:water 25" : "tnx:water 1"), "vannet synes i tanken: " + lua(e, fill));
		CHECK_MSG(e.cmd("x_insert", { "0", "11", "1", "tnx:lava", "1" }, "insert") == "insert 0", "to væsker blandes ikke: " + all_of(e.log));
		take_ui(e);
		CHECK_MSG(part("drain") && !part("size"), "vinduet viser innholdet");

		// Breaking a wall keeps the contents; the controller cannot be broken while there is something in it.
		w.place(e.mm, 1, 10, 1, "base:air");
		e.run(5);
		CHECK_MSG(lua(e, amount) == filled, "ødelagt vegg: " + lua(e, amount));
		std::string air = "base:air", reason;
		CHECK_MSG(!e.mm.before_block_change({ 1, 11, 0 }, ctrl, air, 1, reason) && reason.find("not_empty") != std::string::npos, "styringen kan ikke brytes med innhold");
		w.place(e.mm, 1, 10, 1, wall);
		e.run(5);

		// Out again, to the last drop, through the other port.
		w.place(e.mm, n + 2, 11, 1, "nordic_logistics:pump_rw");
		w.place(e.mm, n + 3, 11, 1, "nordic_logistics:tank");
		e.run(200);
		CHECK_MSG(std::stod(held(e, n + 3, 11, 1, WATER)) >= 15, "tømt: " + held(e, n + 3, 11, 1, WATER) + ", igjen " + lua(e, amount));
		// Throwing the rest away empties the ports too, and then the controller can be broken.
		w.place(e.mm, n + 2, 11, 1, "base:air");
		e.cmd("x_insert", { "-3", "11", "1", WATER, "10" }, "insert");
		e.run(100);
		take_ui(e);
		press(e, "drain");
		CHECK_MSG(!part("drain") && held(e, 0, 11, 1, WATER) == "0" && held(e, n + 1, 11, 1, WATER) == "0", "kastet");
		CHECK_MSG(e.mm.before_block_change({ 1, 11, 0 }, ctrl, air, 1, reason), "tom styring kan brytes: " + reason);
		no_errors(e, "stor tank");
	}
}

#include "drawers_part.h"
#include "crafting_part.h"
#include "load_part.h"

int main(int argc, char **argv) {
	if (argc < 3) {
		std::printf("bruk: logistics_test <terranovix-checkout> <addon-repo>\n");
		return 2;
	}
	setenv("TNX_CORE", argv[1], 1);
	ROOT = argv[2];
	if (argc > 3 && std::string(argv[3]) == "load") return run_load(argc > 4 ? atoi(argv[4]) : 6, argc > 5 ? atoi(argv[5]) : 40, argc > 6 ? atoi(argv[6]) : 4);
	test_pipes();
	test_extractor();
	test_sorter();
	test_belts("belt", "vanlig");
	test_belts("belt_fast", "raskt");
	test_rise();
	test_fluids();
	test_gas();
	test_orders();
	test_big_tank();
	test_drawers();
	test_big_storage();
	test_crafting();
	test_crafting_keep();
	test_crafting_saved();
	test_many_kinds();
	test_busy();
	std::printf(failures ? "%d FEIL\n" : "OK\n", failures);
	return failures ? 1 : 0;
}
