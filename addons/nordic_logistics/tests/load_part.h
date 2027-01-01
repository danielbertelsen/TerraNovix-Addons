// How much a big network costs (punkt 875): logistics_test <core> <addons> load [lines] [length] [orders per terminal]. Not part of the test run.
// Every line is crate - pipe .. pipe - terminal with four benches on top; a pipe across joins all the lines to one network.
#pragma once

static int run_load(int lines, int length, int orders) {
	Env e;
	load(e);
	ModValue book;
	std::string err;
	CHECK_MSG(parse_json(BOOK, book, err), err);
	e.mm.set_recipe_book(book);
	e.mm.set_game_query(craft_query);
	const auto z = [](int i) { return 20 + i * 4; }; // away from the furnace of craft_query
	for (int i = 0; i < lines; i++) {
		e.w.place(e.mm, 0, 10, z(i), "nordic_logistics:crate");
		for (int x = 1; x < length; x++) e.w.place(e.mm, x, 10, z(i), "nordic_logistics:vacuum_pipe");
		e.w.place(e.mm, length, 10, z(i), TERMINAL);
		for (int b = 1; b <= 4; b++) e.w.place(e.mm, b * length / 5, 11, z(i), BENCH);
		if (i) for (int k = 1; k < 4; k++) e.w.place(e.mm, 1, 10, z(i) - k, "nordic_logistics:vacuum_pipe");
	}
	e.run(2);
	const auto lua_run = [&](const std::string &code) { e.cmd("x_run", { code }, "=> "); };
	for (int i = 0; i < lines; i++) {
		lua_run("tnx.transport.insert(0,10," + S(z(i)) + ",'" + LOG + "',400) tnx.transport.insert(0,10," + S(z(i)) + ",'" + IRON + "',400) return 1");
		const char *teach[] = { PLANKS, STICK, PICK, PICK };
		for (int b = 1; b <= 4; b++) {
			click(e, BENCH, b * length / 5, 11, z(i));
			press(e, "learn", row("learn", teach[b - 1]));
		}
	}
	const auto writes = [&]() { uint64_t n = 0; for (const auto &kv : e.w.revs) n += kv.second; return n; };
	const auto ms = [&](int n) {
		const uint64_t w0 = writes();
		double worst = 0, sum = 0;
		for (int i = 0; i < n; i++) {
			const auto t0 = std::chrono::steady_clock::now();
			e.run(1);
			const double t = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
			worst = std::max(worst, t), sum += t;
		}
		e.mm.take_log();
		char line[96];
		std::snprintf(line, sizeof line, "%.2f ms, verst %.1f, %.0f blokker skrevet", sum / n, worst, double(writes() - w0) / n);
		return std::string(line);
	};
	std::printf("%d linjer, %d blokker rør\n  i ro: %s\n", lines, lines * (length + 2), ms(40).c_str());
	const auto t0 = std::chrono::steady_clock::now();
	for (int i = 0; i < lines; i++) {
		click(e, TERMINAL, length, 10, z(i));
		for (int o = 0; o < orders; o++) {
			press(e, "order", row("order", o % 2 ? STICK : PICK));
			choose(e, o % 2 ? "200" : "64");
			if (ui.get_string("id") != TERMINAL) press(e, "back");
		}
		answer(e, "lukk", [] { ModValue a = ModValue::map(); a.set("closed", ModValue::boolean(true)); return a; }());
	}
	if (orders) std::printf("  %d bestillinger: %.1f ms hver (fire klikk)\n", lines * orders, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / (lines * orders));
	for (int k = 0; orders && k < 4; k++) std::printf("  i arbeid: %s\n", ms(15).c_str());
	return failures;
}

// A plant that is never done: full crates, terminals that are emptied, and always new jobs, far more than the pipes can carry (32 a second
// for the whole network). For over five minutes the number of transfers that wait must not grow, and as much must arrive at the end as at
// the start.
static void test_busy() {
	const int lines = 10, length = 12;
	std::printf("fullt rørnett i fem og et halvt minutt: køen vokser ikke\n");
	Env e;
	load(e);
	ModValue book;
	std::string err;
	CHECK_MSG(parse_json(BOOK, book, err), err);
	e.mm.set_recipe_book(book);
	e.mm.set_game_query(craft_query);
	const auto z = [](int i) { return 20 + i * 4; };
	for (int i = 0; i < lines; i++) {
		e.w.place(e.mm, 0, 10, z(i), "nordic_logistics:crate");
		for (int x = 1; x < length; x++) e.w.place(e.mm, x, 10, z(i), "nordic_logistics:vacuum_pipe");
		e.w.place(e.mm, length, 10, z(i), TERMINAL);
		for (int b = 1; b <= 4; b++) e.w.place(e.mm, b * 2, 11, z(i), BENCH);
		for (int k = 1; i && k < 4; k++) e.w.place(e.mm, 1, 10, z(i) - k, "nordic_logistics:vacuum_pipe");
	}
	e.run(2);
	const char *teach[] = { PLANKS, STICK, PICK, STICK };
	for (int i = 0; i < lines; i++)
		for (int b = 1; b <= 4; b++) click(e, BENCH, b * 2, 11, z(i)), press(e, "learn", row("learn", teach[b - 1]));
	size_t peak[11] = {};
	int came[11] = {};
	double ms[11] = {};
	for (int part_no = 0; part_no < 11; part_no++) { // half a minute each
		for (int s = 0; s < 60; s++) {
			if (s % 4 == 0) {
				came[part_no] += std::stoi(lua(e, "local n = 0 for i = 0, " + S(lines - 1) + " do local z = 20 + i * 4 for _, k in ipairs({ { '" + LOG + "', 200 }, { '" + IRON + "', 200 } }) do local c = tnx.transport.contents(0, 10, z) tnx.transport.insert(0, 10, z, k[1], math.max(0, k[2] - (c.items[k[1]] or 0))) end "
					"for _, k in ipairs({ '" + PICK + "', '" + STICK + "' }) do n = n + tnx.transport.extract(" + S(length) + ", 10, z, k, 512) end end return math.floor(n)"));
				const int i = (s / 4) % lines;
				click(e, TERMINAL, length, 10, z(i));
				for (const char *what : { PICK, STICK }) {
					press(e, "order", row("order", what));
					choose(e, what == PICK ? "32" : "200");
					if (ui.get_string("id") != TERMINAL) press(e, "back"); // no room for more jobs
				}
				answer(e, "lukk", [] { ModValue a = ModValue::map(); a.set("closed", ModValue::boolean(true)); return a; }());
			}
			const auto t0 = std::chrono::steady_clock::now();
			e.run(1);
			ms[part_no] += std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / 60;
			peak[part_no] = std::max(peak[part_no], const_cast<ModApi &>(e.mm.api()).transport().transfer_count());
		}
		if (getenv("EACH")) std::printf("  %3d s: høyst %zu sendinger, %d framme, %.2f ms per steg\n", part_no * 30 + 30, peak[part_no], came[part_no], ms[part_no]);
	}
	no_errors(e, "fullt nett");
	const auto sum = [&](int from) { return came[from] + came[from + 1] + came[from + 2]; };
	std::printf("  sendinger: %zu etter ett minutt, %zu til slutt. Framme: %d, så %d på halvannet minutt\n", peak[1], peak[10], sum(2), sum(8));
	CHECK_MSG(peak[10] <= peak[2] * 5 / 4, "køen vokser: " + S(int(peak[2])) + " til " + S(int(peak[10])));
	CHECK_MSG(sum(8) * 10 >= sum(2) * 8, "like mye kommer fram: " + S(sum(2)) + " og " + S(sum(8)));
}
