// The tests of bifrost_test.cpp.
#pragma once

static void test_storage() {
	std::printf("lager: hallen bygges, varer inn og ut i terminalen, vareluka er en kiste, diskene står når de trengs, ingenting forsvinner\n");
	Env e;
	load(e);
	hall(e);
	click(e, N("hall_controller"), 2, 11, 0);
	CHECK_MSG(says("hall.online"), shown());
	give(IRON, 200, 10), give(COAL, 5, 0);
	publish(e);
	terminal(e);
	CHECK_MSG(says("terminal.empty"), "tomt lager");
	press(e, "store_all");
	CHECK_MSG(stored(e, IRON) == 200 && have(IRON) == 0 && have(COAL) == 5, "legg inn alt: " + S(stored(e, IRON)) + ", kull igjen " + S(have(COAL)));
	press(e, "bag", row("bag", COAL));
	CHECK_MSG(stored(e, COAL) == 5 && have(COAL) == 0, "klikk i sekken");
	press(e, "goods", row("goods", IRON));
	change(e, "amount", ModValue::string("150"));
	CHECK(says("pick.fetch"));
	press(e, "go");
	CHECK_MSG(have(IRON) == 150 && stored(e, IRON) == 50, "tatt ut: " + S(have(IRON)));
	CHECK_MSG(ui.get_string("id") == N("terminal"), "tilbake i terminalen: " + ui.get_string("id"));
	// Everyone else sees a chest in the hatch: the tag, the contents, out and in.
	CHECK(lua(e, "return tostring(tnx.world.has_tag('nordic_bifrost:goods_hatch', 'tnx:chest'))") == "true");
	CHECK(lua(e, "return tnx.containers.list(4, 11, 0).items['base:iron_ingot']") == "50");
	CHECK(lua(e, "return tnx.containers.extract(4, 11, 0, 'base:iron_ingot', 20).moved") == "20" && stored(e, IRON) == 30);
	CHECK(lua(e, "return tnx.containers.insert(4, 11, 0, 'base:iron_ingot', 20).moved") == "20" && stored(e, IRON) == 50);
	// More than three disks hold (4096 each), and then the racks cannot be broken or lose their disks.
	CHECK_MSG(lua(e, "return tnx.containers.insert(3, 11, 0, 'base:stone', 9999).moved + tnx.containers.insert(3, 11, 0, 'base:stone', 9999).moved") == S(3 * 4096 - 55), "fullt");
	CHECK(breaks(e, N("disk_rack_re"), 1, 10, 3).find("not_empty") != std::string::npos);
	click(e, N("disk_rack_re"), 1, 10, 3);
	press(e, "take", "c1");
	CHECK_MSG(have(N("disk_1")) == 0, "disken trengs");
	lua(e, "return tnx.containers.extract(3, 11, 0, 'base:stone', 9999).moved");
	click(e, N("disk_rack_re"), 1, 10, 3);
	press(e, "empty");
	click(e, N("disk_rack_re"), 1, 10, 3);
	press(e, "take", "c1");
	CHECK_MSG(have(N("disk_1")) == 1, "tømt og disken tatt ut");
	CHECK_MSG(breaks(e, N("disk_rack_re"), 1, 10, 3).empty(), "tomt skap kan brytes");
	CHECK_MSG(stored(e, IRON) + stored(e, COAL) + stored(e, "base:stone") == 3 * 4096 - 9999, "alt er der: " + S(stored(e, IRON)) + " " + S(stored(e, "base:stone")));
	// A hole in the wall: locked, but safe. And a hall of another size is the same hall.
	e.w.place(e.mm, 6, 11, 2, "base:air");
	run(e, 3);
	CHECK(lua(e, "return tnx.containers.insert(3, 11, 0, 'base:coal', 1).moved or 0") == "0" && stored(e, COAL) == 5);
	terminal(e);
	CHECK_MSG(says("no_network"), "ingen hall");
	e.w.place(e.mm, 6, 11, 2, N("hall_glass"));
	run(e, 3);
	terminal(e);
	CHECK(!row("goods", COAL).empty());
}

static void test_crafting() {
	std::printf("autocrafting: kort, plan med mellomledd, mangler, ferdig i sekken eller på lageret, kø etter prosessorer, stopp\n");
	Env e;
	load(e);
	hall(e);
	give(N("recipe_card"), 2), publish(e);
	learn(e, 3, 10, 3, { PICK, STICK });
	CHECK_MSG(have(N("recipe_card")) == 0, "kortene er brukt");
	put(e, N("recipe_card"), 1);
	learn(e, 3, 10, 3, { PLANKS });
	CHECK_MSG(stored(e, N("recipe_card")) == 0, "kortet fra lageret er brukt");
	put(e, LOG, 5), put(e, IRON, 10);
	ask(e, PICK, 10); // takes 30 ingots
	CHECK(says("plan_missing"));
	int missing = 0;
	for (const ModValue &r : rows("plan")) if (r.get_string("note").find("missing") != std::string::npos && r.get_string("item") == IRON) missing += int(r.get_int("count"));
	CHECK_MSG(missing == 20, "mangler " + S(missing));
	press(e, "go");
	CHECK_MSG(part("go") && stored(e, IRON) == 10, "ingenting er rørt");
	change(e, "amount", ModValue::string("3"));
	CHECK_MSG(says("plan_ok"), shown());
	press(e, "go");
	CHECK_MSG(stored(e, IRON) == 1 && rows("jobs").size() == 1, "jobben har tatt ni barrer: " + S(stored(e, IRON)));
	run(e, 15);
	CHECK_MSG(have(PICK) == 3, "tre hakker i sekken: " + S(have(PICK)));
	CHECK_MSG(stored(e, STICK) == 2 && stored(e, PLANKS) == 0 && stored(e, LOG) == 4, "resten er tilbake: " + S(stored(e, STICK)) + " pinner, " + S(stored(e, PLANKS)) + " planker, " + S(stored(e, LOG)) + " stokker");
	CHECK(rows("jobs").empty());
	// Away from the terminal: into the storage, with a word about it.
	put(e, IRON, 60);
	ask(e, PICK, 2);
	press(e, "go");
	stand(e, 300, 10, 300);
	said.clear();
	run(e, 15);
	CHECK_MSG(stored(e, PICK) == 2 && said.size() == 1, "på lageret: " + S(stored(e, PICK)));
	// Three jobs at once with three processors; the fourth waits. Stopped jobs give back what they took.
	const int iron = stored(e, IRON), logs = stored(e, LOG), sticks = stored(e, STICK), planks = stored(e, PLANKS);
	for (int i = 0; i < 4; i++) ask(e, PICK, 3), press(e, "go"); // two lie there, so one is made
	int waits = 0;
	terminal(e);
	for (const ModValue &r : rows("jobs")) waits += r.get_string("note").find("job_waits") != std::string::npos;
	CHECK_MSG(rows("jobs").size() == 4, "jobber: " + S(rows("jobs").size()));
	run(e, 0.6);
	terminal(e);
	for (const ModValue &r : rows("jobs")) waits += r.get_string("note").find("job_waits") != std::string::npos;
	CHECK_MSG(waits == 1, "venter: " + S(waits));
	CHECK_MSG(breaks(e, N("hall_controller"), 2, 11, 0).find("has_jobs") != std::string::npos, "styringen har jobber");
	while (!rows("jobs").empty()) press(e, "jobs", rows("jobs")[0].get_string("id")), run(e, 1);
	run(e, 2);
	const int made = stored(e, PICK) + have(PICK) - 5;
	CHECK_MSG(stored(e, IRON) == iron - 3 * made, "barrene er tilbake: " + S(iron) + " -> " + S(stored(e, IRON)) + ", laget " + S(made));
	const int wood = (stored(e, LOG) - logs) * 8 + (stored(e, PLANKS) - planks) * 2 + stored(e, STICK) - sticks + 2 * made;
	CHECK_MSG(wood == 0, "treet er tilbake: " + S(wood));
	CHECK_MSG(breaks(e, N("hall_controller"), 2, 11, 0).empty(), "ingen jobber igjen");
	// Broken: the cards come out.
	CHECK(breaks(e, N("assembler"), 3, 10, 3).empty() && dropped[N("recipe_card")] == 3);
}

static void test_machines() {
	std::printf("autocrafting: en monteringsenhet på en kabel utenfor hallen bruker ovnen ved siden av\n");
	Env e;
	load(e);
	hall(e);
	for (int x = 7; x <= 9; x++) e.w.place(e.mm, x, 11, 3, N("data_cable"));
	e.w.place(e.mm, 10, 11, 3, N("assembler"));
	box(e, { 11, 11, 3 }, "furnace");
	run(e, 2);
	give(N("recipe_card"), 1), publish(e);
	learn(e, 10, 11, 3, { IRON });
	put(e, ORE, 20);
	ask(e, IRON, 16);
	CHECK_MSG(says("plan_ok"), shown());
	press(e, "go");
	run(e, 2);
	Box &f = boxes[{ 11, 11, 3 }];
	CHECK_MSG(f.slots[1].first == ORE && f.slots[1].second == 16 && stored(e, ORE) == 4, "malmen er i ovnen: " + S(f.slots[1].second));
	for (int i = 0; i < 4; i++) { // the furnace melts
		f.slots[1].second -= 4;
		f.slots[3] = { IRON, 4 };
		if (!f.slots[1].second) f.slots.erase(1);
		run(e, 1);
	}
	run(e, 2);
	CHECK_MSG(have(IRON) == 16 && !f.slots.count(3), "barrer i sekken: " + S(have(IRON)));
}

static void test_ports() {
	std::printf("porter: inn fra kiste og ovn, ut til kiste og ovn, bare det som er valgt, aldri mer enn det er plass til\n");
	Env e;
	load(e);
	hall(e);
	for (int x = 7; x <= 11; x++) e.w.place(e.mm, x, 11, 3, N("data_cable"));
	e.w.place(e.mm, 8, 12, 3, N("importer"));
	e.w.place(e.mm, 11, 12, 3, N("exporter"));
	const BlockPos from{ 8, 13, 3 }, furnace{ 8, 12, 4 }, to{ 11, 13, 3 }, oven{ 11, 12, 4 };
	box(e, from, "chest"), box(e, to, "chest"), box(e, furnace, "furnace"), box(e, oven, "furnace");
	boxes[from].slots[1] = { IRON, 64 }, boxes[from].slots[2] = { COAL, 30 };
	boxes[furnace].slots[1] = { ORE, 5 }, boxes[furnace].slots[3] = { IRON, 7 };
	click(e, N("importer"), 8, 12, 3, IRON);
	press(e, "held");
	run(e, 6);
	CHECK_MSG(stored(e, IRON) == 71 && in_box(from, COAL) == 30 && in_box(furnace, ORE) == 5, "bare jern: " + S(stored(e, IRON)));
	click(e, N("importer"), 8, 12, 3);
	press(e, "chosen", row("chosen", IRON)); // and now everything
	run(e, 6);
	CHECK_MSG(stored(e, COAL) == 30 && in_box(furnace, ORE) == 5, "alt: " + S(stored(e, COAL)));
	put(e, ORE, 100);
	click(e, N("exporter"), 11, 12, 3, ORE);
	change(e, "keep", ModValue::number(20));
	press(e, "held");
	press(e, "more", row("more", IRON));
	run(e, 6);
	CHECK_MSG(in_box(to, ORE) == 20 && in_box(to, IRON) == 20, "i kista: " + S(in_box(to, ORE)) + " " + S(in_box(to, IRON)));
	CHECK_MSG(boxes[oven].slots[1] == std::make_pair(std::string(ORE), 20) && stored(e, ORE) == 60, "i ovnen: " + S(boxes[oven].slots[1].second));
	// A pipe dock beside both: what is in it goes in.
	e.w.place(e.mm, 8, 12, 2, N("pipe_dock"));
	lua(e, "return tnx.transport.insert(8, 12, 2, 'base:stick', 40)");
	run(e, 6);
	CHECK_MSG(stored(e, STICK) == 40, "fra rørkoblingen: " + S(stored(e, STICK)));
}

static double rate(Env &e, int x) { return std::stod(lua(e, "local i = tnx.grid.info(" + S(x) + ", 9, 0) return i and i.enabled and i.values and i.values.rate or 0")); }
static void test_power() {
	std::printf("strøm: låst uten, trygt innhold, nivå 3 trenger 22 kV, farten følger det som er til overs\n");
	Env e;
	load(e, {}, true);
	hall(e, 1, 1, true);
	terminal(e);
	CHECK_MSG(says("hall.no_power"), shown());
	CHECK(lua(e, "return tnx.containers.insert(4, 11, 0, 'base:coal', 5).moved or 0") == "0");
	e.w.place(e.mm, 1, 8, 0, "drv:low");
	run(e, 3);
	put(e, COAL, 50);
	click(e, N("hall_controller"), 2, 11, 0);
	CHECK_MSG(says("hall.online") && !says("hall.slow"), shown());
	CHECK_MSG(near(rate(e, 1), 200 + 3 * 20 + 3 * 50), "ro: " + std::to_string(rate(e, 1)));
	e.w.place(e.mm, 1, 8, 0, "base:air"); // the power goes
	run(e, 3);
	CHECK_MSG(lua(e, "return tnx.containers.extract(4, 11, 0, 'base:coal', 5).moved or 0") == "0" && stored(e, COAL) == 50, "låst, men trygt");
	e.w.place(e.mm, 1, 8, 0, "drv:low");
	run(e, 3);
	CHECK(lua(e, "return tnx.containers.extract(4, 11, 0, 'base:coal', 5).moved or 0") == "5");
	// A disk of tier 3: now it asks for 22 kV.
	bag[0] = { N("disk_3"), 1 };
	click(e, N("disk_rack_re"), 1, 10, 3, N("disk_3"));
	e.w.place(e.mm, 3, 9, 0, N("floor_tile"));
	run(e, 3);
	terminal(e);
	CHECK_MSG(says("hall.needs_hv"), shown());
	e.w.place(e.mm, 3, 9, 0, N("power_inlet_hv"));
	e.w.place(e.mm, 3, 8, 0, "drv:high");
	run(e, 3);
	terminal(e);
	CHECK_MSG(!row("goods", COAL).empty(), shown());
	// Work: the processors ask for more while there are jobs.
	const double idle = rate(e, 3);
	give(N("recipe_card"), 1), publish(e);
	learn(e, 3, 10, 3, { PLANKS });
	put(e, LOG, 500);
	ask(e, PLANKS, 2000);
	press(e, "go");
	run(e, 2);
	CHECK_MSG(near(rate(e, 3), idle + 3 * 150), "arbeid: " + std::to_string(rate(e, 3)) + " mot " + std::to_string(idle));
	terminal(e);
	CHECK(rows("jobs").size() == 1);
	e.w.place(e.mm, 3, 8, 0, "base:air"); // the power goes in the middle of it: the job waits
	run(e, 30);
	e.w.place(e.mm, 3, 8, 0, "drv:high");
	run(e, 260);
	CHECK_MSG(stored(e, PLANKS) + have(PLANKS) + dropped[PLANKS] == 2000 && stored(e, LOG) == 0, "planker: " + S(stored(e, PLANKS)) + " + " + S(have(PLANKS)));
	// A weak source: the hall runs, but slowly.
	e.w.place(e.mm, 3, 8, 0, "drv:weak");
	run(e, 3);
	put(e, LOG, 100);
	ask(e, PLANKS, 9999);
	change(e, "amount", ModValue::string(S(stored(e, PLANKS) + 400)));
	press(e, "go");
	run(e, 3);
	click(e, N("hall_controller"), 2, 11, 0);
	CHECK_MSG(says("hall.online") && says("hall.slow"), shown());
}

static void test_tablet() {
	std::printf("nettbrett: virker nær et tilgangspunkt, og ikke lenger unna\n");
	Env e;
	load(e);
	hall(e);
	e.w.place(e.mm, 0, 11, 2, N("access_point"));
	run(e, 2);
	put(e, IRON, 40);
	give(N("tablet"), 1);
	const auto use = [&](double x) {
		stand(e, x, 11, 2);
		ModValue a = ModValue::map();
		a.set("player", ModValue::integer(1)), a.set("item", ModValue::string(N("tablet"))), a.set("count", ModValue::integer(1)), a.set("has_target", ModValue::boolean(false));
		ui = ModValue(), said.clear();
		e.mm.dispatch("item_used", a);
		no_errors(e, "nettbrett");
		play(e);
	};
	use(-25);
	CHECK_MSG(!row("goods", IRON).empty(), shown());
	press(e, "goods", row("goods", IRON));
	change(e, "amount", ModValue::string("10"));
	press(e, "go");
	CHECK_MSG(have(IRON) == 10, "tatt på avstand: " + S(have(IRON)));
	use(-60);
	CHECK(row("goods", IRON).empty() && said.size() == 1);
}

static void test_together() {
	std::printf("sammen med Ores, Power og Logistics: oppskrifter for nivå 3 og 4, 22 kV, rør til rørkoblingen\n");
	Env e;
	load(e, { "nordic_ores", "nordic_power", "nordic_logistics" });
	hall(e, 1, 1, true);
	terminal(e);
	CHECK_MSG(says("hall.no_power"), "Nordic Power lager strøm, så hallen trenger den: " + shown());
	// Crate - pipe - dock: the pipes of Logistics fill the dock.
	e.w.place(e.mm, 20, 10, 0, "nordic_logistics:crate");
	e.w.place(e.mm, 21, 10, 0, "nordic_logistics:vacuum_pipe");
	e.w.place(e.mm, 22, 10, 0, N("pipe_dock"));
	run(e, 1);
	lua(e, "return tnx.transport.insert(20, 10, 0, 'base:coal', 50)");
	CHECK(lua(e, "return tnx.transport.send({ from = { 20, 10, 0 }, to = { 22, 10, 0 }, id = 'base:coal', amount = 30 }).ok") == "true");
	run(e, 20);
	CHECK_MSG(near(e.w.amount(22, 10, 0, COAL), 30), "i rørkoblingen: " + S(int(e.w.amount(22, 10, 0, COAL))));
}

static void test_cost() {
	std::printf("fart: tolv skap fulle av slag, 64 jobber i åtte monteringsenheter\n");
	Env e;
	load(e);
	hall(e, 4, 4);
	for (int z = 1; z <= 2; z++)
		for (int x = 2; x <= 5; x++) e.w.place(e.mm, x, 10, z, N("assembler"));
	run(e, 2);
	for (int z = 1; z <= 2; z++)
		for (int x = 2; x <= 5; x++) give(N("recipe_card"), 3), publish(e), learn(e, x, 10, z, { PLANKS, STICK, PICK });
	lua(e, "for i = 0, 169 do tnx.containers.insert(3, 11, 0, 'base:thing_' .. i, 50) end return 1");
	put(e, LOG, 9999), put(e, IRON, 9999), put(e, IRON, 9999);
	const int before = stored(e, PICK), iron = stored(e, IRON);
	for (int i = 0; i < 64; i++) {
		terminal(e);
		press(e, "goods", row("goods", PICK));
		change(e, "amount", ModValue::string(S(before + 100)));
		press(e, "go");
	}
	const int took = have(PICK) + dropped[PICK];
	ui = ModValue();
	stand(e, 300, 10, 300);
	const auto t0 = std::chrono::steady_clock::now();
	const int ticks = 300;
	double worst = 0;
	for (int i = 0; i < ticks; i++) {
		const auto t = std::chrono::steady_clock::now();
		e.mm.tick(TICK_STEP);
		worst = std::max(worst, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t).count());
	}
	const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / ticks;
	std::printf("  %.3f ms per tikk (ti i sekundet), verste %.2f ms\n", ms, worst);
	CHECK_MSG(ms < 3, "for tregt");
	run(e, 600);
	std::printf("  hakker laget: %d av barrer %d -> %d\n", stored(e, PICK) + took - before, iron, stored(e, IRON));
	CHECK_MSG((iron - stored(e, IRON)) == 3 * (stored(e, PICK) + have(PICK) + dropped[PICK] - before), "ingenting forsvinner");
}

static void test_big() {
	std::printf("fart: den største hallen, 200 skap med varer i, terminalen åpen\n");
	Env e;
	load(e);
	for (int x = 0; x <= 17; x++)
		for (int y = 9; y <= 16; y++)
			for (int z = 0; z <= 17; z++)
				if (x == 0 || x == 17 || y == 9 || y == 16 || z == 0 || z == 17) e.w.place(e.mm, x, y, z, N("panel"));
	for (int i = 0; i < 200; i++) e.w.place(e.mm, 1 + i % 16, 10 + i / 80, 2 + 3 * (i / 16 % 5), N(i % 5 ? "disk_rack" : "compute_rack"));
	e.w.place(e.mm, 3, 11, 0, N("terminal"));
	e.w.place(e.mm, 2, 11, 0, N("hall_controller"));
	for (int i = 0; i < 200; i++) lua(e, "return tnx.components.set_block(" + S(1 + i % 16) + "," + S(10 + i / 80) + "," + S(2 + 3 * (i / 16 % 5)) + ", 'nordic_bifrost:cards', { c1 = 'nordic_bifrost:" + (i % 5 ? "disk_4" : "processor_4") + "' })");
	for (int i = 0; i < 200; i++) if (i % 5) lua(e, "return tnx.grid.set(" + S(1 + i % 16) + "," + S(10 + i / 80) + "," + S(2 + 3 * (i / 16 % 5)) + ", { capacity = 262144 })");
	run(e, 3);
	lua(e, "for i = 0, 199 do tnx.containers.insert(3, 11, 0, 'base:thing_' .. i, 5000) end return 1");
	const auto time = [&](const char *what) {
		double sum = 0, worst = 0;
		for (int i = 0; i < 100; i++) {
			const auto t = std::chrono::steady_clock::now();
			e.mm.tick(TICK_STEP);
			const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t).count();
			sum += ms, worst = std::max(worst, ms);
		}
		std::printf("  %s: %.3f ms per tikk, verste %.2f ms\n", what, sum / 100, worst);
		CHECK_MSG(sum / 100 < 3, "for tregt");
	};
	time("i ro");
	terminal(e);
	CHECK_MSG(rows("goods").size() == 200, "slag: " + S(rows("goods").size()));
	time("terminalen åpen");
	ui = ModValue();
	stand(e, 300, 10, 300);
	lua(e, "for i = 200, 3999 do tnx.containers.insert(3, 11, 0, 'base:thing_' .. i, 50) end return 1");
	time("4000 slag, i ro");
	stand(e, 3, 10, -2);
	terminal(e);
	CHECK_MSG(ui.get_string("id") == N("terminal"), "terminalen åpner seg med 4000 slag");
	time("4000 slag, terminalen åpen");
	// A long list is sent again only now and then, but at once after a click.
	int sent = 0;
	for (int i = 0; i < 12; i++) {
		lua(e, "return tnx.containers.insert(3, 11, 0, 'base:thing_1', 1).moved");
		const std::string before = row("goods", "base:thing_1").empty() ? "" : to_json(ui);
		run(e, 1);
		sent += to_json(ui) != before;
	}
	CHECK_MSG(sent >= 2 && sent <= 4, "sendt: " + S(sent));
	// More kinds than a window takes, and a bag with something in every place: the list is cut, and the game's own search finds the rest.
	for (auto &b : bag) b = { COAL, 1 };
	run(e, 5);
	CHECK_MSG(rows("goods").size() + rows("bag").size() == 1000 && rows("bag").size() == bag.size(), "ruter: " + S(rows("goods").size()) + " + " + S(rows("bag").size()));
	CHECK_MSG(says("terminal.too_many") && !part("goods")->get_bool("search", false), shown());
	const auto pick = [&](const std::string &item) {
		ModValue a = ModValue::map();
		a.set("button", ModValue::string("all")), a.set("item", ModValue::string(item));
		answer(e, "all", a);
	};
	CHECK_MSG(row("goods", "base:thing_3998").empty(), "et slag uten plass i lista");
	press(e, "find");
	CHECK_MSG(part("all") && !part("goods"), shown());
	said.clear();
	pick(PICK);
	CHECK_MSG(ui.get_string("id") == N("terminal") && said.size() == 1, "ingen på lager");
	bag.assign(36, { "", 0 });
	pick("base:thing_3998");
	CHECK_MSG(ui.get_string("id") == N("amount"), "søket finner det: " + shown());
	change(e, "amount", ModValue::string("7"));
	press(e, "go");
	CHECK(have("base:thing_3998") == 7);
	press(e, "find");
	CHECK(part("goods") && !part("all"));
	// A port chooses among the same kinds.
	e.w.place(e.mm, 1, 10, 17, N("panel"));
	e.w.place(e.mm, 1, 10, 18, N("exporter"));
	run(e, 2);
	stand(e, 1, 10, 20);
	click(e, N("exporter"), 1, 10, 18);
	CHECK_MSG(part("all") != nullptr, shown());
	pick("base:thing_3998");
	CHECK_MSG(!row("chosen", "base:thing_3998").empty(), "porten: " + shown());
	no_errors(e, "stor hall");
}

// The world is saved and loaded again and again in the middle of a job with many steps, one of them in a furnace.
static void test_restart() {
	std::printf("omstart midt i jobber: alt kommer tilbake, jobbene blir ferdige, ingenting forsvinner eller dobles\n");
	const std::string data = (std::filesystem::temp_directory_path() / "bifrost_restart.json").string();
	std::filesystem::remove(data);
	auto e = std::make_unique<Env>();
	load(*e, {}, true, data);
	hall(*e, 2, 2, true);
	e->w.place(e->mm, 1, 8, 0, "drv:low");
	run(*e, 3);
	for (int x = 7; x <= 9; x++) e->w.place(e->mm, x, 11, 3, N("data_cable"));
	e->w.place(e->mm, 10, 11, 3, N("assembler"));
	box(*e, { 11, 11, 3 }, "furnace");
	run(*e, 2);
	give(N("recipe_card"), 4), publish(*e);
	learn(*e, 3, 10, 3, { PLANKS, STICK, PICK });
	click(*e, N("assembler"), 10, 11, 3);
	change(*e, "from", ModValue::string("m0"));
	press(*e, "learn", row("learn", IRON));
	CHECK_MSG(!row("forget", IRON).empty(), shown());
	put(*e, LOG, 200), put(*e, ORE, 600), put(*e, IRON, 30);
	ask(*e, PICK, 40);
	CHECK_MSG(says("plan_ok"), shown());
	press(*e, "go");
	ask(*e, PICK, 25), press(*e, "go");
	ask(*e, STICK, 90), press(*e, "go");
	ui = ModValue();
	// Everything there is, wherever it is: in the racks, the furnace, the player's bag and on the ground. No job is left when it is asked.
	const auto total = [&](const std::string &item) {
		return stored(*e, item) + in_box({ 11, 11, 3 }, item) + have(item) + dropped[item];
	};
	int restarts = 0;
	const auto jobs = [&] { terminal(*e); const size_t n = rows("jobs").size(); ui = ModValue(); stand(*e, 300, 10, 300); return n; };
	CHECK_MSG(jobs() == 3, "jobber: " + S(jobs()));
	for (int i = 0; i < 400 && jobs(); i++) {
		for (int t = 0; t < 7; t++) { // a tick at a time, so the save comes everywhere in a step
			e->mm.tick(TICK_STEP), play(*e);
			auto &f = boxes[{ 11, 11, 3 }].slots; // the furnace: one ore in ten ticks
			if (t == 3 && f.count(1)) {
				const int n = std::min(4, f[1].second);
				if ((f[1].second -= n) == 0) f.erase(1);
				f[3] = { IRON, (f.count(3) ? f[3].second : 0) + n };
			}
		}
		if (i % 3) continue;
		const int before = stored(*e, LOG) + stored(*e, IRON) + stored(*e, ORE);
		e->mm.stop_world();
		auto next = std::make_unique<Env>();
		next->w = e->w;
		e = std::move(next);
		load(*e, {}, true, data, true);
		restarts++;
		CHECK_MSG(stored(*e, LOG) + stored(*e, IRON) + stored(*e, ORE) == before, "diskene etter omstart " + S(restarts));
		run(*e, 3);
	}
	std::printf("  %d omstarter\n", restarts);
	CHECK_MSG(jobs() == 0, "jobbene ble ferdige");
	CHECK_MSG(total(PICK) == 65, "hakker: " + S(total(PICK)));
	CHECK_MSG(total(IRON) + total(ORE) + 3 * total(PICK) == 630, "jern: " + S(total(IRON)) + " + " + S(total(ORE)));
	// A log is four planks or eight sticks.
	CHECK_MSG(8 * total(LOG) + 2 * total(PLANKS) + total(STICK) + 2 * total(PICK) == 1600, "tre: " + S(total(LOG)) + ", " + S(total(PLANKS)) + ", " + S(total(STICK)));
}
