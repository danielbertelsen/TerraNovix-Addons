// Nordic Logistics in the real mod engine (no Godot): loads base ids, Nordic Machines, Nordic Logistics and a small driver addon on a
// world in memory and checks: everything loads without errors; vacuum pipes join crates (send works, the items arrive);
// a sorter's filter lets one item through and refuses another; belts carry forward and refuse to go backwards, fast belts too;
// a junction splits one belt into two; the block_used handler sets and clears the sorter's filter.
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
	std::printf("OK\n");
	return 0;
}
