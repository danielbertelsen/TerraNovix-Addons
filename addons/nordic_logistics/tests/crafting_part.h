// The part of logistics_test.cpp about autocrafting (punkt 875): the benches learn recipes, the terminal makes a plan with every step, and
// the things travel storage - bench - bench - terminal. Nothing may be lost or doubled, whatever goes wrong on the way.
#pragma once

#include <chrono>

static const char *BENCH = "nordic_logistics:crafting_bench", *LOG = "base:oak_log", *PLANKS = "base:planks", *STICK = "base:stick", *PICK = "base:iron_pickaxe", *ORE = "base:iron_ore";
static const char *BOOK = R"([
	{ "id": "base:planks", "mod": "base", "type": "shapeless", "result": { "item": "base:planks", "count": 4 }, "ingredients": [ { "item": "base:oak_log", "count": 1 } ], "station": "hand" },
	{ "id": "base:stick", "mod": "base", "type": "process", "time": 1, "result": { "item": "base:stick", "count": 4 }, "ingredients": [ { "item": "base:planks", "count": 2 } ], "station": "base:workbench" },
	{ "id": "base:iron_pickaxe", "mod": "base", "type": "shaped", "result": { "item": "base:iron_pickaxe", "count": 1 }, "ingredients": [ { "item": "base:iron_ingot", "count": 3 }, { "item": "base:stick", "count": 2 } ], "station": "base:workbench" },
	{ "id": "base:iron_ingot", "mod": "base", "type": "smelting", "result": { "item": "base:iron_ingot", "count": 1 }, "ingredients": [ { "item": "base:iron_ore", "count": 1 } ], "input": "base:iron_ore", "station": "furnace", "time": 10 }
])";

static int furnace_ingots = 0;
static ModValue craft_query(const ModValue &q) { // a furnace at 6, 12, 0 that melts at once; what falls to the ground; no chests
	const std::string op = q.get_string("op"), item = q.get_string("item");
	ModValue r = ModValue::map();
	if (op == "drops_spawn") dropped[item] += int(q.get_int("count")), r.set("ok", ModValue::boolean(true));
	if (op.rfind("containers_", 0) != 0) return r;
	const bool here = q.get_int("x") == 6 && q.get_int("y") == 12 && q.get_int("z") == 0;
	r.set("ok", ModValue::boolean(here));
	if (!here) return r;
	r.set("kind", ModValue::string("furnace"));
	if (op == "containers_list") r.set("slots", ModValue::list());
	const ModValue *slot = q.find("slot");
	const int n = int(q.get_int("count"));
	if (op == "containers_insert") {
		CHECK_MSG(slot && slot->as_int() == 1 && item == ORE, "malm i den første plassen: " + item);
		furnace_ingots += n;
		r.set("moved", ModValue::integer(n));
	} else if (op == "containers_extract") {
		CHECK_MSG(slot && slot->as_int() == 3 && item == IRON, "barrer ut av den tredje: " + item);
		const int got = std::min(n, furnace_ingots);
		furnace_ingots -= got;
		r.set("moved", ModValue::integer(got));
	}
	return r;
}

static const int CRAFT_T = 8; // where the terminal stands
// crate - seven pipes - terminal, with a bench on top of the second, fourth and sixth pipe
static void craft_line(Env &e) {
	ModValue book;
	std::string err;
	CHECK_MSG(parse_json(BOOK, book, err), err);
	e.mm.set_recipe_book(book);
	e.mm.set_game_query(craft_query);
	e.w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
	for (int x = 1; x < CRAFT_T; x++) e.w.place(e.mm, x, 10, 0, "nordic_logistics:vacuum_pipe");
	e.w.place(e.mm, CRAFT_T, 10, 0, TERMINAL);
	for (int x : { 2, 4, 6 }) e.w.place(e.mm, x, 11, 0, BENCH);
	e.run(2);
}
static void learn(Env &e, int x, std::initializer_list<const char *> items) {
	click(e, BENCH, x, 11, 0);
	for (const char *i : items) {
		CHECK_MSG(!row("learn", i).empty(), std::string("kan læres: ") + i);
		press(e, "learn", row("learn", i));
		CHECK_MSG(!row("forget", i).empty() && row("learn", i).empty(), std::string("lært: ") + i);
	}
}
static void ask(Env &e, const char *item, const char *amount) { // up to the plan
	click(e, TERMINAL, CRAFT_T, 10, 0);
	CHECK_MSG(!row("order", item).empty(), std::string("kan lages: ") + item);
	press(e, "order", row("order", item));
	change(e, "amount", ModValue::string(amount));
}
static int everywhere(Env &e, const char *item) { // crate, benches, terminal
	int n = 0;
	const int at[][2] = { { 0, 10 }, { 2, 11 }, { 4, 11 }, { 6, 11 }, { CRAFT_T, 10 } };
	for (const auto &p : at) n += std::stoi(held(e, p[0], p[1], 0, item));
	return n;
}
static std::vector<std::string> job_rows() {
	std::vector<std::string> ids;
	for (const ModValue &r : part("busy") ? part("busy")->find("rows")->items() : std::vector<ModValue>())
		if ((r.get_string("note") + (r.find("args") ? r.find("args")->get_string("status") : "")).find(".job_") != std::string::npos) ids.push_back(r.get_string("id"));
	return ids;
}
static int jobs() { return int(job_rows().size()); }
static bool can_start() { // what the window says about the plan
	for (const ModValue &w : ui.find("widgets")->items())
		if (w.get_string("text").find("plan_ok") != std::string::npos) return true;
	return false;
}

static void test_crafting() {
	std::printf("autocrafting: benkene lærer, planen har alle mellomleddene, varene reiser fra benk til benk, mangler, stopp, brytes, hold fylt\n");
	Env e;
	load(e);
	craft_line(e);
	learn(e, 2, { PLANKS, STICK });
	learn(e, 4, { PICK });
	e.cmd("x_insert", { "0", "10", "0", LOG, "5" }, "insert");
	e.cmd("x_insert", { "0", "10", "0", IRON, "10" }, "insert");

	// Ten picks take thirty ingots: the plan says what is missing, and it cannot start.
	ask(e, PICK, "10");
	CHECK_MSG(!can_start(), "noe mangler");
	const ModValue *plan = part("plan");
	int missing = 0;
	for (const ModValue &r : plan ? plan->find("rows")->items() : std::vector<ModValue>())
		if (r.get_string("note").find("missing") != std::string::npos && r.get_string("item") == IRON) missing += int(r.get_int("count"));
	CHECK_MSG(missing == 20, "mangler " + S(missing) + " barrer");
	press(e, "go");
	CHECK_MSG(part("go") != nullptr, "vinduet står, for noe mangler");
	e.run(5);
	HAS(0, 10, 0, IRON, 10); // and nothing has been ordered

	// Two picks: a log becomes planks, planks sticks, and they go on to the other bench by themselves.
	change(e, "amount", ModValue::string("2"));
	CHECK_MSG(can_start(), "alt er på plass");
	press(e, "go");
	CHECK_MSG(jobs() == 1, "jobben står i lista");
	std::map<std::string, int> flew; // "from x > to x item" -> how many, as the players see them
	int steps = 0;
	take_ui(e);
	for (; steps < 120 && held(e, CRAFT_T, 10, 0, PICK) != "2"; steps++) {
		e.run(1);
		for (const ModAction &a : e.mm.take_actions()) {
			if (a.key != "parcels") continue;
			for (const ModValue &v : a.args.find("values")->items()) {
				const ModValue *path = v.find("path");
				if (path) flew[S(int(path->items()[0].as_int())) + ">" + S(int(path->items()[path->items().size() - 3].as_int())) + " " + v.get_string("item")] += int(v.get_int("count"));
			}
		}
	}
	std::string all;
	for (const auto &f : flew) all += "\n    " + f.first + " " + S(f.second);
	std::printf("  to hakker: %d nettsteg\n", steps);
	CHECK_MSG(flew[std::string("0>2 ") + LOG] == 1 && flew[std::string("0>4 ") + IRON] == 6 && flew[std::string("2>4 ") + STICK] == 4 && flew[std::string("4>8 ") + PICK] == 2, "alt reiser:" + all);
	HAS(CRAFT_T, 10, 0, PICK, 2);
	e.run(40);
	HAS(0, 10, 0, LOG, 4);
	HAS(0, 10, 0, IRON, 4);
	HAS(0, 10, 0, PLANKS, 2); // left over: back to the crate
	CHECK(everywhere(e, STICK) == 0);

	// Some are there and the rest is made: five planks are the two in the crate and a log that gives four.
	ask(e, PLANKS, "5");
	CHECK_MSG(can_start() && !row("order", PLANKS).size(), "to fra lageret, tre lages");
	press(e, "go");
	e.run(80);
	HAS(CRAFT_T, 10, 0, PLANKS, 5);
	HAS(0, 10, 0, LOG, 3);
	HAS(0, 10, 0, PLANKS, 1);
	e.cmd("x_insert", { "0", "10", "0", LOG, "1" }, "insert");
	e.cmd("x_insert", { "0", "10", "0", PLANKS, "1" }, "insert");

	// Stopped in the middle: what was fetched goes back.
	ask(e, PICK, "1");
	press(e, "go");
	e.run(3);
	press(e, "busy", job_rows().at(0));
	CHECK(jobs() == 0);
	e.run(80);
	HAS(0, 10, 0, IRON, 4);
	CHECK_MSG(everywhere(e, PICK) == 2, "ingen ny hakke");
	const int wood = 4 * std::stoi(held(e, 0, 10, 0, LOG)) + std::stoi(held(e, 0, 10, 0, PLANKS)) + std::stoi(held(e, 0, 10, 0, STICK)) / 2;
	CHECK_MSG(wood == 18, "veden er der ennå: " + S(wood));

	// The pipe is broken while it works and put back: the job goes on.
	ask(e, PICK, "1");
	press(e, "go");
	e.run(2);
	e.w.place(e.mm, 3, 10, 0, "base:air");
	e.run(20);
	e.w.place(e.mm, 3, 10, 0, "nordic_logistics:vacuum_pipe");
	e.run(120);
	const int fell = dropped[IRON];
	CHECK_MSG(everywhere(e, PICK) == 3 || fell > 0, "hakka kom: " + S(everywhere(e, PICK)) + ", på bakken " + S(fell));
	no_errors(e, "brutt rør");

	// The bench is broken with things at it: the player gets them, the job is over and the other things go home. A pick is three ingots.
	const auto iron_of = [&] { return everywhere(e, IRON) + given[IRON] + dropped[IRON] + 3 * (everywhere(e, PICK) + given[PICK] + dropped[PICK]); };
	e.cmd("x_insert", { "0", "10", "0", IRON, "12" }, "insert");
	e.run(2);
	given.clear(), dropped.clear();
	const int iron = iron_of();
	ask(e, PICK, "4");
	press(e, "go");
	e.run(3);
	given.clear();
	CHECK(breaks(e, BENCH, 4, 11, 0));
	CHECK_MSG(given[IRON] > 0, "spilleren får det som lå på benken");
	e.w.place(e.mm, 4, 11, 0, "base:air");
	e.run(60);
	CHECK_MSG(iron_of() == iron, "jern: " + S(iron_of()) + " av " + S(iron) + ", på bakken " + S(dropped[IRON]));
	click(e, TERMINAL, CRAFT_T, 10, 0);
	CHECK_MSG(jobs() == 0 && row("order", PICK).empty() && !row("order", STICK).empty(), "jobben er over, og ingen kan lage hakker");
	no_errors(e, "autocrafting");
}

static void test_crafting_keep() {
	std::printf("autocrafting: hold fylt lager det som mangler, og ovnen ved benken smelter malm på veien\n");
	Env e;
	load(e);
	craft_line(e);
	learn(e, 2, { PLANKS, STICK });
	learn(e, 4, { PICK });
	click(e, BENCH, 6, 11, 0);
	const ModValue *from = part("from");
	CHECK(from && from->find("options")->items()[0].get_string("text").find("furnace") != std::string::npos);
	learn(e, 6, { IRON });
	// Punkt 944: on land that guards open, build and break (the colony), the furnace beside the bench is still fed and emptied.
	CHECK_MSG(lua(e, "return tostring(tnx.areas.create('player:1', { from = { x = -2, y = 9, z = -2 }, to = { x = 12, y = 13, z = 2 }, protect = { 'build', 'break', 'open' } }) ~= nil)") == "true", "området");
	e.cmd("x_insert", { "0", "10", "0", LOG, "5" }, "insert");
	e.cmd("x_insert", { "0", "10", "0", ORE, "20" }, "insert");
	click(e, TERMINAL, CRAFT_T, 10, 0);
	change(e, "page", ModValue::string("keep"));
	press(e, "keep", row("keep", PICK));
	choose(e, "4");
	e.run(200);
	HAS(CRAFT_T, 10, 0, PICK, 4);
	HAS(0, 10, 0, ORE, 8);
	e.run(60);
	HAS(CRAFT_T, 10, 0, PICK, 4); // and never more
	HAS(0, 10, 0, ORE, 8);
	no_errors(e, "hold fylt med benk");

	// What it costs: twelve jobs at once, on three benches.
	e.cmd("x_insert", { "0", "10", "0", LOG, "300" }, "insert");
	click(e, TERMINAL, CRAFT_T, 10, 0);
	for (int i = 0; i < 12; i++) press(e, "order", row("order", STICK)), choose(e, "64");
	CHECK_MSG(jobs() == 12, S(jobs()));
	answer(e, "lukk", [] { ModValue a = ModValue::map(); a.set("closed", ModValue::boolean(true)); return a; }());
	const auto t0 = std::chrono::steady_clock::now();
	e.run(100);
	std::printf("  tolv jobber: %.2f ms per nettsteg\n", std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / 100);
	e.run(600);
	CHECK_MSG(everywhere(e, STICK) == 7 * 64, "sju plasser er ledige, resten venter ved benken: " + S(everywhere(e, STICK)));
	no_errors(e, "tolv jobber");
}

// The world is saved in the middle of two jobs and loaded again, all at once or one chunk at a time in every order: everything comes.
static void test_crafting_saved() {
	std::printf("autocrafting: lagret midt i to jobber og lastet igjen, alt på en gang eller litt etter litt\n");
	const int T = 70, at[] = { 0, 20, 40, T };
	const std::string dir = (std::filesystem::temp_directory_path() / "nl_saved").string();
	for (int when : { 3, 10, 24, 40 }) {
		for (std::vector<int> order : std::vector<std::vector<int>>{ {}, { 0, 1, 2 }, { 2, 1, 0 }, { 1, 2, 0 }, { 0, 2, 1 } }) {
			std::filesystem::remove_all(dir);
			std::filesystem::create_directories(dir);
			dropped.clear(), given.clear();
			FakeWorld kept;
			ModValue book;
			std::string err;
			CHECK_MSG(parse_json(BOOK, book, err), err);
			const auto begin = [&](Env &e) {
				load(e, dir + "/addon_data.json");
				e.mm.set_recipe_book(book);
				e.mm.set_game_query(craft_query);
			};
			{
				Env e;
				begin(e);
				e.w.place(e.mm, 0, 10, 0, "nordic_logistics:crate");
				for (int x = 1; x < T; x++) e.w.place(e.mm, x, 10, 0, "nordic_logistics:vacuum_pipe");
				e.w.place(e.mm, T, 10, 0, TERMINAL);
				for (int x : { 20, 40 }) e.w.place(e.mm, x, 11, 0, BENCH);
				e.run(2);
				for (int b = 0; b < 2; b++) {
					click(e, BENCH, b ? 40 : 20, 11, 0);
					for (const char *i : b ? std::vector<const char *>{ PICK } : std::vector<const char *>{ PLANKS, STICK }) press(e, "learn", row("learn", i));
				}
				e.cmd("x_insert", { "0", "10", "0", LOG, "40" }, "insert");
				e.cmd("x_insert", { "0", "10", "0", IRON, "60" }, "insert");
				click(e, TERMINAL, T, 10, 0);
				press(e, "order", row("order", PICK));
				choose(e, "16");
				press(e, "order", row("order", STICK));
				choose(e, "40");
				e.run(when);
				no_errors(e, "før lagring");
				e.mm.stop_world();
				kept = e.w;
			}
			Env e;
			e.w = kept;
			for (int c : order) e.w.unloaded_chunks.insert({ c, 0, 0 });
			begin(e);
			for (int c : order) {
				e.run(7);
				e.w.unloaded_chunks.erase({ c, 0, 0 });
			}
			e.run(500);
			const auto all = [&](const char *item) {
				int n = 0;
				for (int x : at) n += std::stoi(held(e, x, x == 0 || x == T ? 10 : 11, 0, item));
				return n;
			};
			std::string name = "lagret etter " + S(when) + " steg, kart";
			for (int c : order) name += " " + S(c);
			CHECK_MSG(held(e, T, 10, 0, PICK) == "16" && held(e, T, 10, 0, STICK) == "40", name + ": " + held(e, T, 10, 0, PICK) + " hakker, " + held(e, T, 10, 0, STICK) + " pinner");
			CHECK_MSG(all(IRON) == 12, name + ", barrer igjen: " + S(all(IRON)));
			const int wood = 8 * all(LOG) + 2 * all(PLANKS) + all(STICK) + 2 * all(PICK); // in sticks
			CHECK_MSG(wood == 320, name + ", ved: " + S(wood) + " av 320");
			int fell = 0;
			for (const auto &d : dropped) fell += d.second;
			CHECK_MSG(fell == 0, name + ", på bakken: " + S(fell));
			click(e, TERMINAL, T, 10, 0);
			CHECK_MSG(jobs() == 0, name + ", jobber igjen: " + S(jobs()));
			no_errors(e, "etter lasting");
		}
	}
	std::filesystem::remove_all(dir);
}

// More kinds than the window takes: the list is cut and says so, and the game's own search reaches the rest.
static void test_many_kinds() {
	std::printf("terminal: over 1000 slag, søk i hele lageret\n");
	Env e;
	load(e);
	const int crates = 130, kinds = crates * 8;
	for (int x = 0; x < crates; x++) e.w.place(e.mm, x, 10, 0, "nordic_logistics:vacuum_pipe"), e.w.place(e.mm, x, 9, 0, "nordic_logistics:crate");
	e.w.place(e.mm, crates, 10, 0, TERMINAL);
	e.run(2);
	lua(e, "for i = 0, " + S(kinds - 1) + " do tnx.transport.insert(i // 8, 9, 0, 'base:thing_' .. i, 5) end return 1");
	const std::string last = "base:thing_999"; // the last by name
	const auto pick = [&](const std::string &item) {
		ModValue a = ModValue::map();
		a.set("button", ModValue::string("all")), a.set("item", ModValue::string(item));
		answer(e, "all", a);
	};
	click(e, TERMINAL, crates, 10, 0);
	CHECK_MSG(part("order") && part("order")->find("rows")->items().size() == 1000 && !part("order")->get_bool("search", false), "rutene er fulle");
	CHECK(part("find") && row("order", last).empty());
	press(e, "find");
	CHECK(part("all") && !part("order"));
	pick("base:nothing");
	CHECK_MSG(ui.get_string("id") == TERMINAL, "ingen på lager");
	pick(last);
	choose(e, "3");
	for (int i = 0; i < 80 && held(e, crates, 10, 0, last) != "3"; i++) e.run(1);
	CHECK_MSG(held(e, crates, 10, 0, last) == "3", "søket finner den: " + held(e, crates, 10, 0, last));
	take_ui(e);
	press(e, "find");
	CHECK(part("order") && !part("all"));
	// The filter of a route is cut the same way.
	change(e, "page", ModValue::string("routes"));
	press(e, "route", part("route")->find("rows")->items()[0].get_string("id"));
	CHECK(part("filter") && part("filter")->find("rows")->items().size() == 200 && part("find"));
	press(e, "find");
	pick(last);
	press(e, "find");
	CHECK_MSG(!row("filter", last).empty(), "valgt i filteret");
	no_errors(e, "mange slag");
}
