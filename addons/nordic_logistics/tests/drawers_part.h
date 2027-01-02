// The part of logistics_test.cpp about drawers, barrels, the drawer controller, upgrades and the big storage (punkt 807).
// It uses the helpers there (load, lua, held, click, press, part, row) and gives the player a bag, which the game has the real one of.
#pragma once

static const char *PLATE = "nordic_machines:plate_iron", *GEAR = "nordic_machines:gear_iron"; // the base's items are not loaded here
static std::map<int, std::pair<std::string, int>> bag; // slot -> item and count; slot 1 is in the hand
static std::map<std::string, int> given, dropped;
static void send_bag(Env &e) {
	ModValue slots = ModValue::list(), pl = ModValue::map(), all = ModValue::map(), state = ModValue::map();
	for (int i = 1; i <= 36; i++) {
		const auto it = bag.find(i);
		ModValue s;
		if (it != bag.end() && it->second.second > 0) {
			s = ModValue::map();
			s.set("item", ModValue::string(it->second.first));
			s.set("count", ModValue::integer(it->second.second));
			if (i == 1) pl.set("held", s);
		}
		slots.push(s);
	}
	pl.set("size", ModValue::integer(36));
	pl.set("selected", ModValue::integer(1));
	pl.set("slots", slots);
	all.set("1", pl);
	state.set("players", all);
	e.mm.set_game_state(state);
}
// What the game does with what the addon asked for.
static void play(Env &e) {
	for (const ModAction &a : e.mm.take_actions()) {
		if (a.type == ModAction::Type::Ui && a.key == "ui_open") ui = a.args;
		const std::string item = a.args.is_map() ? a.args.get_string("item") : "";
		const int n = a.args.is_map() ? int(a.args.get_int("count", 0)) : 0;
		if (a.key == "inv_take_slot") {
			auto &s = bag[int(a.args.get_int("slot"))];
			CHECK_MSG(s.first == item && s.second >= n, "tar noe som ikke er der: " + item + " " + S(n) + " av " + S(s.second));
			s.second -= n;
		}
		if (a.key == "give") given[item] += n;
	}
	send_bag(e);
}
static ModValue ground(const ModValue &q) { // a game without chests, that says what fell to the ground
	if (q.get_string("op") == "drops_spawn") dropped[q.get_string("item")] += int(q.get_int("count"));
	return ModValue();
}
static ModValue at_block(const std::string &block, int x, int y, int z) {
	ModValue a = ModValue::map();
	a.set("player", ModValue::integer(1));
	a.set("block", ModValue::string(block));
	a.set("x", ModValue::integer(x));
	a.set("y", ModValue::integer(y));
	a.set("z", ModValue::integer(z));
	return a;
}
static void use(Env &e, const std::string &block, int x, int y, int z, int times = 1) {
	e.mm.set_players({ { 1, x + 0.5, y + 1.0, z + 2.5, 0 } });
	e.mm.on_client_added(1);
	send_bag(e);
	ModValue a = at_block(block, x, y, z);
	a.set("item", ModValue::string(bag[1].second > 0 ? bag[1].first : ""));
	for (int i = 0; i < times; i++) e.mm.dispatch("block_used", a);
	no_errors(e, "høyreklikk");
	play(e);
}
static void hit(Env &e, const std::string &block, int x, int y, int z, double u, double v, bool again = false) {
	ModValue a = at_block(block, x, y, z);
	a.set("u", ModValue::number(u));
	a.set("v", ModValue::number(v));
	a.set("again", ModValue::boolean(again));
	e.mm.dispatch("block_hit", a);
	no_errors(e, "slag");
	play(e);
}
#define HAS(x, y, z, item, n) CHECK_MSG(held(e, x, y, z, item) == S(n), std::string(item) + ": " + held(e, x, y, z, item))

static bool breaks(Env &e, const std::string &block, int x, int y, int z, std::string *why = nullptr) {
	std::string air = "base:air", reason;
	dropped.clear();
	const bool ok = e.mm.before_block_change({ x, y, z }, block, air, 1, reason);
	no_errors(e, "brytes");
	play(e);
	if (why) *why = reason;
	return ok;
}

static void test_drawers() {
	std::printf("skuffer: inn og ut på fronten, oppgradering, styring for alle, skuffa finnes av røret, brytes med innhold\n");
	Env e;
	load(e);
	e.mm.set_game_query(ground);
	FakeWorld &w = e.w;
	const std::string d4 = "nordic_logistics:drawer_4_rn", d1 = "nordic_logistics:drawer_1", ctrl = "nordic_logistics:drawer_controller", barrel = "nordic_logistics:barrel";
	const char *WOOD = "nordic_machines:rod_iron", *UP1 = "nordic_logistics:storage_upgrade_iron", *UP2 = "nordic_logistics:storage_upgrade_steel";
	w.place(e.mm, 0, 10, 0, d4);
	w.place(e.mm, 1, 10, 0, d1);
	w.place(e.mm, 2, 10, 0, ctrl);
	e.run(2);
	CHECK(lua(e, "return tostring(tnx.world.has_tag('nordic_logistics:drawer_4_rn', '#tnx:chest')) .. tostring(tnx.world.has_tag('nordic_logistics:drawer_controller', '#tnx:chest'))") == "truefalse");

	// In: the stack in the hand; a second quick click takes the rest of the kind in the bag, and nothing twice.
	bag = { { 1, { PLATE, 64 } }, { 2, { GEAR, 30 } }, { 3, { PLATE, 20 } } };
	given.clear();
	use(e, d4, 0, 10, 0, 2);
	HAS(0, 10, 0, PLATE, 84);
	CHECK(bag[1].second == 0 && bag[3].second == 0);
	bag[1] = { GEAR, 10 };
	use(e, d4, 0, 10, 0);
	HAS(0, 10, 0, GEAR, 10);
	// Empty hand: all the bag has of what lies here.
	bag[1] = { "", 0 };
	bag[4] = { WOOD, 5 };
	use(e, d4, 0, 10, 0);
	HAS(0, 10, 0, PLATE, 84);
	HAS(0, 10, 0, GEAR, 40);
	HAS(0, 10, 0, WOOD, 0);
	// Out: iron is upper left, coal upper right, nothing below.
	hit(e, d4, 0, 10, 0, 0.2, 0.8);
	hit(e, d4, 0, 10, 0, 0.8, 0.8, true);
	hit(e, d4, 0, 10, 0, 0.2, 0.2);
	CHECK_MSG(given[PLATE] == 1 && given[GEAR] == 40, S(given[PLATE]) + " " + S(given[GEAR]));

	// The controller: iron to the drawer that has it, wood to an empty place.
	bag[1] = { PLATE, 7 };
	use(e, ctrl, 2, 10, 0);
	HAS(0, 10, 0, PLATE, 90);
	HAS(1, 10, 0, PLATE, 0);
	bag[1] = { "", 0 };
	bag[5] = { PLATE, 3 };
	use(e, ctrl, 2, 10, 0);
	HAS(0, 10, 0, PLATE, 93);

	// Room and upgrades: 512 of each, then 1024, then 2048; the old one comes back; not back to one that is too small.
	lua(e, "return tnx.transport.insert(0, 10, 0, '" + std::string(PLATE) + "', 9999)");
	HAS(0, 10, 0, PLATE, 512);
	bag[1] = { UP2, 2 };
	use(e, d4, 0, 10, 0);
	e.run(1);
	lua(e, "return tnx.transport.insert(0, 10, 0, '" + std::string(PLATE) + "', 9999)");
	HAS(0, 10, 0, PLATE, 2048);
	CHECK(bag[1].second == 1);
	use(e, d4, 0, 10, 0);
	CHECK_MSG(bag[1].second == 1, "samme en gang til");
	bag[1] = { UP1, 1 };
	use(e, d4, 0, 10, 0);
	CHECK_MSG(bag[1].second == 1 && given[UP2] == 0, "for liten");
	lua(e, "return tnx.transport.extract(0, 10, 0, '" + std::string(PLATE) + "', 1500)");
	use(e, d4, 0, 10, 0);
	CHECK_MSG(bag[1].second == 0 && given[UP2] == 1, "byttet");

	// Broken: what is in it and the upgrade fall out; a full barrel cannot be broken; a turn is not a break.
	std::string turned = "nordic_logistics:drawer_4", why;
	CHECK(e.mm.before_block_change({ 0, 10, 0 }, d4, turned, 1, why));
	HAS(0, 10, 0, PLATE, 548);
	CHECK_MSG(breaks(e, d4, 0, 10, 0, &why), why);
	CHECK_MSG(dropped[PLATE] == 548 && dropped[UP1] == 1, S(dropped[PLATE]) + " " + S(dropped[UP1]));
	w.place(e.mm, 5, 10, 5, barrel);
	e.run(1);
	lua(e, "return tnx.transport.insert(5, 10, 5, '" + std::string(GEAR) + "', 9999)");
	HAS(5, 10, 5, GEAR, 8192);
	CHECK(!breaks(e, barrel, 5, 10, 5, &why) && why.find("too_much") != std::string::npos);
	HAS(5, 10, 5, GEAR, 8192);

	// Punkt 917: in an area that is someone else's, the player is told why nothing happens.
	e.mm.set_players({ { 1, 5.5, 11.0, 7.5, 0 }, { 2, 40.0, 11.0, 40.0, 0 } });
	e.mm.on_client_added(1);
	e.mm.on_client_added(2);
	CHECK_MSG(lua(e, "return tostring(tnx.areas.create('player:2', { from = { x = 5, y = 10, z = 5 }, to = { x = 5, y = 10, z = 5 } }) ~= nil)") == "true", "området");
	bag[1] = { GEAR, 10 };
	e.mm.take_actions();
	e.mm.dispatch("block_used", at_block(barrel, 5, 10, 5));
	bool told = false;
	for (const ModAction &a : e.mm.take_actions()) told = told || (a.type == ModAction::Type::Message && a.key == "area.denied.use");
	CHECK_MSG(told, "gjesten får beskjed ved tønna");

	// Punkt 944: the colony guards open, not use. The guest is told so, and nothing goes in.
	CHECK_MSG(lua(e, "for _, a in ipairs(tnx.areas.list()) do tnx.areas.update(a.id, { protect = { 'build', 'break', 'open' } }) end return 'ok'") == "ok", "vernet byttet");
	bag[1] = { GEAR, 10 };
	e.mm.take_actions();
	e.mm.dispatch("block_used", at_block(barrel, 5, 10, 5));
	told = false;
	for (const ModAction &a : e.mm.take_actions()) told = told || (a.type == ModAction::Type::Message && a.key == "area.denied.open");
	CHECK_MSG(told && bag[1].second == 10, "gjesten får beskjed om lov, og beholder varene");
}

static void test_big_storage() {
	std::printf("stort lager: bygges av vegger, røret kobles til veggen, 64 slag, vindu, kan ikke brytes med innhold\n");
	Env e;
	load(e);
	e.mm.set_game_query(ground);
	FakeWorld &w = e.w;
	const std::string wall = "nordic_logistics:storage_wall", ctrl = "nordic_logistics:storage_controller", crate = "nordic_logistics:crate";
	bag.clear();
	given.clear();
	w.place(e.mm, 1, 11, 0, ctrl);
	w.place(e.mm, 1, 11, -1, crate); // next to the controller: takes nothing before the box is whole
	e.run(2);
	use(e, ctrl, 1, 11, 0);
	CHECK(part("size") && part("preview"));
	press(e, "preview");
	CHECK(lua(e, "return tostring(tnx.grid.info(1, 11, 0).enabled)") == "false");
	for (int x = 0; x <= 3; x++)
		for (int y = 10; y <= 13; y++)
			for (int z = 0; z <= 3; z++) {
				const bool inside = x > 0 && x < 3 && y > 10 && y < 13 && z > 0 && z < 3;
				if (!inside && !(x == 1 && y == 11 && z == 0)) w.place(e.mm, x, y, z, wall);
			}
	// A crate with a low priority far from the controller: pipe into the back wall, and the terminal at the side.
	w.place(e.mm, 4, 12, 2, "nordic_logistics:vacuum_pipe");
	w.place(e.mm, 5, 12, 2, crate);
	e.run(12);
	CHECK_MSG(lua(e, "local i = tnx.grid.info(1, 11, 0) return tostring(i.enabled) .. ' ' .. math.floor(i.capacity)") == "true 32768", lua(e, "local i = tnx.grid.info(1, 11, 0) return tostring(i.enabled) .. ' ' .. math.floor(i.capacity)"));
	e.cmd("x_insert", { "5", "12", "2", PLATE, "100" }, "insert");
	const std::string sent = e.cmd("x_send", { "5", "12", "2", "1", "11", "0", PLATE, "100" }, "send");
	e.run(20);
	HAS(1, 11, 0, PLATE, 100);
	CHECK_MSG(sent.find("ok=true") != std::string::npos, sent);
	// One kind fills a quarter at most.
	CHECK(e.cmd("x_insert", { "1", "11", "0", PLATE, "99999" }, "insert") == "insert 8092");
	// The item in the hand goes in, an empty hand opens the window, and a click there takes a stack.
	bag[1] = { GEAR, 12 };
	use(e, ctrl, 1, 11, 0);
	HAS(1, 11, 0, GEAR, 12);
	bag[2] = { GEAR, 5 };
	use(e, ctrl, 1, 11, 0);
	CHECK(part("take") && part("put") && !part("size"));
	press(e, "put");
	HAS(1, 11, 0, GEAR, 17);
	press(e, "take", row("take", PLATE));
	HAS(1, 11, 0, PLATE, 8128);
	// A broken wall: the contents wait, and the controller cannot be broken.
	w.place(e.mm, 1, 10, 1, "base:air");
	e.run(6);
	CHECK(lua(e, "return tostring(tnx.grid.info(1, 11, 0).enabled)") == "false");
	HAS(1, 11, 0, PLATE, 8128);
	std::string why;
	CHECK(!breaks(e, ctrl, 1, 11, 0, &why) && why.find("not_empty") != std::string::npos);
	w.place(e.mm, 1, 10, 1, wall);
	e.run(12);
	CHECK(lua(e, "return tostring(tnx.grid.info(1, 11, 0).enabled)") == "true");
	no_errors(e, "stort lager");
}
