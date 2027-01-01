// Nordic Bifrost in the real mod engine (no Godot), on a world in memory: a data hall is built and powered, things go in and out through the
// terminal, the ports and the goods hatch, nothing is lost whatever happens to the power, a job is planned and made, and the addon works both
// alone and together with Nordic Power, Nordic Ores and Nordic Logistics.
//
//   tests/kjor_tester.sh <terranovix-checkout>     (builds the engine once in /tmp/tnxlib)
#include "ui_delta.h"
#include "grid_test_world.h"

#include <algorithm>
#include <chrono>
#include <filesystem>
#include <memory>

static std::string ROOT, CORE;
static std::string S(int64_t v) { return std::to_string(v); }
static std::string N(const char *id) { return std::string("nordic_bifrost:") + id; }
static const char *IRON = "base:iron_ingot", *LOG = "base:oak_log", *PLANKS = "base:planks", *STICK = "base:stick", *PICK = "base:iron_pickaxe", *ORE = "base:iron_ore", *COAL = "base:coal";

static const char *BOOK = R"([
	{ "id": "base:planks", "mod": "base", "type": "shapeless", "result": { "item": "base:planks", "count": 4 }, "ingredients": [ { "item": "base:oak_log", "count": 1 } ], "station": "hand" },
	{ "id": "base:stick", "mod": "base", "type": "process", "time": 1, "result": { "item": "base:stick", "count": 4 }, "ingredients": [ { "item": "base:planks", "count": 2 } ], "station": "base:workbench" },
	{ "id": "base:iron_pickaxe", "mod": "base", "type": "shaped", "result": { "item": "base:iron_pickaxe", "count": 1 }, "ingredients": [ { "item": "base:iron_ingot", "count": 3 }, { "item": "base:stick", "count": 2 } ], "station": "base:workbench" },
	{ "id": "base:iron_ingot", "mod": "base", "type": "smelting", "result": { "item": "base:iron_ingot", "count": 1 }, "ingredients": [ { "item": "base:iron_ore", "count": 1 } ], "input": "base:iron_ore", "station": "furnace", "time": 10 }
])";

// ---- What the game answers: chests, furnaces and the ground ------------------------------------------------------------------------------
struct Box { std::string kind = "chest"; std::map<int, std::pair<std::string, int>> slots; };
static std::map<BlockPos, Box> boxes;
static std::map<std::string, int> dropped;
static void box(Env &e, const BlockPos &p, const char *kind) { // "chest" or "furnace"
	boxes[p].kind = kind;
	e.w.place(e.mm, p.x, p.y, p.z, std::string("base:") + kind);
}
static int in_box(const BlockPos &p, const std::string &item) {
	int n = 0;
	for (const auto &s : boxes[p].slots) n += s.second.first == item ? s.second.second : 0;
	return n;
}
static ModValue query(const ModValue &q) {
	const std::string op = q.get_string("op"), item = q.get_string("item");
	ModValue r = ModValue::map();
	if (op == "drops_spawn") dropped[item] += int(q.get_int("count")), r.set("ok", ModValue::boolean(true));
	if (op.rfind("containers_", 0) != 0) return r;
	const auto it = boxes.find({ int(q.get_int("x")), int(q.get_int("y")), int(q.get_int("z")) });
	r.set("ok", ModValue::boolean(it != boxes.end()));
	if (it == boxes.end()) return r;
	Box &b = it->second;
	const int want = int(q.get_int("slot", 0)), n = int(q.get_int("count"));
	r.set("kind", ModValue::string(b.kind));
	if (op == "containers_list") {
		ModValue slots = ModValue::list(), items = ModValue::map();
		for (const auto &s : b.slots) {
			ModValue v = ModValue::map();
			v.set("slot", ModValue::integer(s.first)), v.set("item", ModValue::string(s.second.first)), v.set("count", ModValue::integer(s.second.second));
			slots.push(v);
			items.set(s.second.first, ModValue::integer(items.get_int(s.second.first) + s.second.second));
		}
		r.set("slots", slots), r.set("items", items);
	}
	int moved = 0;
	if (op == "containers_insert") {
		int at = want;
		for (int i = 1; !at && i <= 27; i++) if (!b.slots.count(i) || b.slots[i].first == item) at = i;
		if (at && (!b.slots.count(at) || b.slots[at].first == item)) b.slots[at] = { item, (b.slots.count(at) ? b.slots[at].second : 0) + n }, moved = n;
	}
	if (op == "containers_extract") {
		for (auto s = b.slots.begin(); s != b.slots.end();) {
			if (moved < n && (!want || s->first == want) && s->second.first == item) {
				const int k = std::min(n - moved, s->second.second);
				moved += k, s->second.second -= k;
			}
			s = s->second.second ? std::next(s) : b.slots.erase(s);
		}
	}
	r.set("moved", ModValue::integer(moved));
	r.set("left", ModValue::integer(n - moved));
	return r;
}

// ---- The player ----------------------------------------------------------------------------------------------------------------------------
static std::vector<std::pair<std::string, int>> bag(36);
static ModValue ui; // the window on top
static std::vector<std::string> said;
static int have(const std::string &item) {
	int n = 0;
	for (const auto &s : bag) n += s.first == item ? s.second : 0;
	return n;
}
static void publish(Env &e) {
	ModValue slots = ModValue::list(), counts = ModValue::map(), pl = ModValue::map(), all = ModValue::map(), state = ModValue::map();
	for (const auto &s : bag) {
		ModValue v = ModValue::map();
		v.set("item", ModValue::string(s.first)), v.set("count", ModValue::integer(s.second));
		slots.push(s.second ? v : ModValue());
		if (s.second) counts.set(s.first, ModValue::integer(counts.get_int(s.first) + s.second));
	}
	pl.set("size", ModValue::integer(36)), pl.set("selected", ModValue::integer(1)), pl.set("slots", slots), pl.set("counts", counts);
	all.set("1", pl), state.set("players", all);
	e.mm.set_game_state(state);
}
static void give(const std::string &item, int n, int from = 0) {
	for (int pass = 0; pass < 2; pass++)
		for (int i = from; i < 36 && n > 0; i++) {
			auto &s = bag[i];
			if (pass == 0 ? s.second && s.first == item && s.second < 64 : !s.second) {
				const int k = std::min(n, 64 - s.second);
				s = { item, s.second + k }, n -= k;
			}
		}
	if (n > 0) dropped[item] += n;
}
// Does what the addon asked the game for, and keeps the window on top in `ui`.
static void play(Env &e) {
	static std::map<std::string, ModValue> sent;
	for (const ModAction &a : e.mm.take_actions()) {
		const std::string item = a.args.get_string("item");
		int n = int(a.args.get_int("count"));
		if (a.key == "ui_open") ui = sent[a.args.get_string("id")] = ui_full(sent[a.args.get_string("id")], a.args);
		else if (a.key == "ui_close") {
			if (a.args.get_string("id") == ui.get_string("id")) ui = ui.get_string("id") == N("amount") ? sent[N("terminal")] : ModValue();
		} else if (a.key == "give") give(item, n);
		else if (a.key == "take") {
			for (auto &s : bag) if (s.first == item && n > 0) { const int k = std::min(n, s.second); s.second -= k, n -= k; }
		} else if (a.key == "inv_take_slot") bag[a.args.get_int("slot") - 1].second -= n;
		else if (a.type == ModAction::Type::Message) said.push_back(a.key);
	}
	publish(e);
}
static void no_errors(Env &e, const std::string &what) {
	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(l.level < 2, what + ": " + l.text);
}
static void stand(Env &e, double x, double y, double z) {
	e.mm.set_players({ { 1, x, y, z, 0 } });
	e.mm.on_client_added(1);
	publish(e);
}
static void click(Env &e, const std::string &block, int x, int y, int z, const std::string &item = "") {
	stand(e, x + 0.5, y + 1.0, z - 1.5);
	ModValue a = ModValue::map();
	a.set("player", ModValue::integer(1)), a.set("block", ModValue::string(block)), a.set("item", ModValue::string(item));
	a.set("x", ModValue::integer(x)), a.set("y", ModValue::integer(y)), a.set("z", ModValue::integer(z));
	ui = ModValue();
	e.mm.dispatch("block_used", a);
	no_errors(e, "klikk på " + block);
	play(e);
}
static void answer(Env &e, const std::string &what, ModValue a) { // as the player's own window would
	a.set("window", ModValue::string(ui.get_string("id")));
	std::string err;
	CHECK_MSG(e.mm.ui_answer(1, a, err), what + ": " + err);
	no_errors(e, what);
	play(e);
}
static void press(Env &e, const std::string &button, const std::string &row = "") {
	ModValue a = ModValue::map();
	a.set("button", ModValue::string(button));
	if (!row.empty()) a.set("row", ModValue::string(row));
	answer(e, button, a);
}
static void change(Env &e, const std::string &field, const ModValue &v) {
	ModValue a = ModValue::map(), values = ModValue::map();
	values.set(field, v), a.set("changed", ModValue::string(field)), a.set("values", values);
	answer(e, field, a);
}
static const ModValue *part(const std::string &id) {
	const ModValue *list = ui.find("widgets");
	if (list) for (const ModValue &w : list->items()) if (w.get_string("id") == id) return &w;
	return nullptr;
}
static bool says(const std::string &text) {
	const ModValue *list = ui.find("widgets");
	if (list) for (const ModValue &w : list->items()) if (w.get_string("text").find(text) != std::string::npos) return true;
	return false;
}
static std::string shown() { // the texts of the window, for the messages
	std::string all = ui.get_string("id") + ":";
	const ModValue *list = ui.find("widgets");
	if (list) for (const ModValue &w : list->items()) all += " " + w.get_string("text", w.get_string("id"));
	return all;
}
static std::vector<ModValue> rows(const std::string &list) {
	const ModValue *w = part(list), *r = w ? w->find("rows") : nullptr;
	return r ? r->items() : std::vector<ModValue>();
}
static std::string row(const std::string &list, const std::string &item) {
	for (const ModValue &r : rows(list)) if (r.get_string("item") == item) return r.get_string("id");
	return "";
}
static std::string lua(Env &e, const std::string &code) {
	const std::string r = e.cmd("x_run", { code }, "=> ");
	CHECK_MSG(!r.empty(), code + "\n" + all_of(e.log));
	return r.empty() ? r : r.substr(3);
}
static void run(Env &e, double seconds) {
	for (int i = 0; i < int(seconds / TICK_STEP + 0.5); i++) e.mm.tick(TICK_STEP), play(e);
	no_errors(e, "drift");
}
static std::string air = "base:air";
static std::string breaks(Env &e, const std::string &block, int x, int y, int z) { // "" when it may be broken
	std::string reason;
	return e.mm.before_block_change({ x, y, z }, block, air, 1, reason) ? "" : reason;
}

// ---- Setting up ------------------------------------------------------------------------------------------------------------------------------
// `data`: the file the addons save in. `again`: the same world, and what the chests and the player hold, after a restart.
static void load(Env &e, std::vector<std::string> with = {}, bool plant = false, const std::string &data = "", bool again = false) {
	if (!again) boxes.clear(), dropped.clear(), said.clear(), bag.assign(36, { "", 0 });
	ui = ModValue();
	ModValue v, book;
	std::string err;
	CHECK_MSG(parse_json(slurp(CORE + "/game/mods/base/blocks.json"), v, err), err);
	std::vector<std::string> ids = { "base:air" };
	for (const ModValue &b : v.find("blocks")->items()) ids.push_back(b.get_string("id"));
	e.mm.set_base_blocks(ids);
	ModPackage pkg;
	with.insert(with.begin(), "nordic_machines");
	with.push_back("nordic_bifrost");
	for (const std::string &id : with) {
		CHECK_MSG(pkg.add_directory(ROOT + "/addons/" + id + "/src", err), err);
		pkg.mods.back().folder = id;
	}
	ModFiles drv; // a little power plant in two voltages, and a way to run Lua
	drv.folder = "drv";
	drv.files.push_back({ "mod.json", R"({"id":"drv","api":"1.280","main":"main.lua","depends":["nordic_bifrost"],"permissions":["world.edit","players.items"]})" });
	drv.files.push_back({ "main.lua", std::string(plant ? R"(
		for _, id in ipairs({ "low", "high", "weak" }) do tnx.register_block({ id = "drv:" .. id, color = "#333333" }) end
		tnx.register_grid_node({ block = "drv:low", resource = "tnx:power", role = "source", voltage = 400, rate = 1e6 })
		tnx.register_grid_node({ block = "drv:high", resource = "tnx:power", role = "source", voltage = 22000, rate = 1e7 })
		tnx.register_grid_node({ block = "drv:weak", resource = "tnx:power", role = "source", voltage = 22000, rate = 1100 })
	)" : "") + R"(
		tnx.on("command", function(e)
			local ok, r = pcall(load(e.args[1]))
			tnx.log("info", (ok and "=> " or "ERR ") .. tostring(r))
		end)
	)" });
	pkg.mods.push_back(drv);
	e.mm.load(pkg);
	for (const ModInfo &i : e.mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
	no_errors(e, "lasting");
	CHECK_MSG(parse_json(BOOK, book, err), err);
	e.mm.set_recipe_book(book);
	ModValue list = ModValue::list(), cat = ModValue::map(); // the things of the base, as the game tells the engine about them
	const auto add = [&](const std::string &id, bool block) {
		ModValue i = ModValue::map();
		i.set("id", ModValue::string(id)), i.set("mod", ModValue::string("base")), i.set("block", ModValue::boolean(block)), i.set("stack", ModValue::integer(64));
		list.push(i);
	};
	for (const std::string &id : ids) add(id, true);
	for (const char *id : { IRON, STICK, PICK, COAL, PLANKS }) add(id, false);
	for (int i = 0; i < 4000; i++) add("base:thing_" + S(i), false);
	cat.set("items", list);
	e.mm.set_catalog(cat);
	e.mm.set_game_query(query);
	if (!data.empty()) e.mm.open_addon_data(data);
	e.mm.start_world(1, &e.w);
	no_errors(e, "start");
}
// A hall with room for 5 x 3 x 5 at 1..5, 10..12, 1..5. The controller is at 2, 11, 0; the terminal 3, 11, 0; the hatch 4, 11, 0; the inlets
// 1, 9, 1 and 3, 9, 1 in the floor. Disk racks along the west wall, compute racks along the east, an assembler in the middle.
static const int RACKS = 3;
static void hall(Env &e, int disk = 1, int cpu = 1, bool inlets = false) {
	for (int x = 0; x <= 6; x++)
		for (int y = 9; y <= 13; y++)
			for (int z = 0; z <= 6; z++)
				if (x == 0 || x == 6 || y == 9 || y == 13 || z == 0 || z == 6)
					e.w.place(e.mm, x, y, z, N(y == 9 ? "floor_tile" : y == 13 ? "ceiling_lamp" : x == 6 ? "hall_glass" : "panel"));
	for (int i = 0; i < RACKS; i++) {
		e.w.place(e.mm, 1, 10 + i, 3, N("disk_rack_re"));
		e.w.place(e.mm, 5, 10 + i, 3, N("compute_rack_rw"));
	}
	e.w.place(e.mm, 3, 10, 3, N("assembler"));
	e.w.place(e.mm, 3, 11, 0, N("terminal"));
	e.w.place(e.mm, 4, 11, 0, N("goods_hatch"));
	e.w.place(e.mm, 5, 10, 0, N("strip_curtain"));
	if (inlets) e.w.place(e.mm, 1, 9, 0, N("power_inlet")), e.w.place(e.mm, 3, 9, 0, N("power_inlet_hv"));
	e.w.place(e.mm, 2, 11, 0, N("hall_controller"));
	for (int i = 0; i < RACKS; i++) {
		if (disk) bag[0] = { N("disk_") + S(disk), 1 }, click(e, N("disk_rack_re"), 1, 10 + i, 3, bag[0].first);
		if (cpu) bag[0] = { N("processor_") + S(cpu), 1 }, click(e, N("compute_rack_rw"), 5, 10 + i, 3, bag[0].first);
	}
	CHECK_MSG(bag[0].second == 0, "kortet er satt inn");
	run(e, 3);
}
static void terminal(Env &e) { click(e, N("terminal"), 3, 11, 0); }
static int stored(Env &e, const std::string &item) {
	return std::stoi(lua(e, "local n = 0 for y = 10, 12 do local c = tnx.transport.contents(1, y, 3) n = n + (c and c.items and c.items['" + item + "'] or 0) end return math.floor(n + 0.0001)"));
}
static void put(Env &e, const std::string &item, int n) {
	CHECK_MSG(lua(e, "return tnx.containers.insert(3, 11, 0, '" + item + "', " + S(n) + ").moved") == S(n), "legge inn " + item);
}
static void learn(Env &e, int x, int y, int z, std::initializer_list<const char *> items) {
	for (const char *i : items) {
		click(e, N("assembler"), x, y, z, i);
		CHECK_MSG(!row("learn", i).empty(), std::string("kan læres: ") + i);
		press(e, "learn", row("learn", i));
		CHECK_MSG(!row("forget", i).empty(), std::string("lært: ") + i);
	}
}
static void ask(Env &e, const std::string &item, int n) { // up to the plan
	terminal(e);
	CHECK_MSG(!row("goods", item).empty(), "står i terminalen: " + item);
	press(e, "goods", row("goods", item));
	CHECK(ui.get_string("id") == N("amount"));
	change(e, "amount", ModValue::string(S(n)));
}

#include "bifrost_parts.h"

int main(int argc, char **argv) {
	if (argc < 3) return std::printf("bruk: bifrost_test <terranovix-checkout> <addon-repo>\n"), 2;
	std::setbuf(stdout, nullptr);
	CORE = argv[1], ROOT = argv[2];
	if (argc > 3) { // one of them: the number
		void (*all[])() = { test_storage, test_crafting, test_machines, test_ports, test_power, test_tablet, test_together, test_cost, test_big, test_restart };
		all[std::atoi(argv[3])]();
		return std::printf(failures ? "%d FEIL\n" : "OK\n", failures), failures ? 1 : 0;
	}
	test_storage();
	test_crafting();
	test_machines();
	test_ports();
	test_power();
	test_tablet();
	test_together();
	test_cost();
	test_big();
	test_restart();
	std::printf(failures ? "%d FEIL\n" : "OK\n", failures);
	return failures ? 1 : 0;
}
