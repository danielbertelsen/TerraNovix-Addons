// Nordic Smithing with Nordic Ores and Nordic Machines in the real mod engine: the trip hammer (fuel, shaft, picked work, window,
// breaking it) and the levels of the smelter (bellows). The recipes and the gear live in the game: smithing_spill_test.gd.
//   press_test <terranovix-checkout> <addon-repo>
#include "grid_test_world.h"

static bool has(const std::string &s, const std::string &part) { return s.find(part) != std::string::npos; }

static ModFiles driver() {
	ModFiles d;
	d.folder = "press_drv";
	d.files.push_back({ "mod.json", R"({"id":"press_drv","api":"1.182","main":"main.lua","depends":["nordic_smithing","nordic_logistics"],"permissions":["world.edit"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.register_block({ id = "press_drv:shaft", shape = "cube" })
		tnx.register_grid_node({ block = "press_drv:shaft", resource = "tnx:shaft", role = "source", rpm = 60, max_torque = 500 })
		tnx.on("command", function(e)
			local a = {}
			for i, v in ipairs(e.args) do a[i] = tonumber(v) or v end
			local out = "?"
			if e.name == "p" then
				local i = tnx.machines.info(a[1], a[2], a[3])
				local b = {}
				for id, x in pairs(i.buffers) do if x.amount > 0 then b[#b + 1] = id .. "=" .. x.amount end end
				table.sort(b)
				local n = 0
				for _ in pairs(i.buffers) do n = n + 1 end
				out = string.format("%s %s formed=%s drive=%s speed=%.2f nbuf=%d ", i.state, tostring(i.reason), tostring(i.formed), tostring((i.drive or {}).active), i.speed or -1, n) .. table.concat(b, " ")
			elseif e.name == "i" then
				out = tostring(tnx.machines.insert(a[1], a[2], a[3], a[4], a[5]))
			elseif e.name == "t" then
				out = tostring(tnx.transport.insert(a[1], a[2], a[3], a[4], a[5]))
			elseif e.name == "c" then
				local b = {}
				for id, n in pairs(tnx.transport.contents(a[1], a[2], a[3]).items or {}) do b[#b + 1] = id .. "=" .. n end
				out = table.concat(b, " ")
			end
			tnx.log("info", e.name .. " " .. out)
		end)
	)" });
	return d;
}

int main(int argc, char **argv) {
	if (argc < 3) return 2;
	std::printf("== press_test ==\n");
	const std::string repo = argv[2];
	Env e;
	ModPackage pkg;
	std::string err;
	{
		ModValue v;
		CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/blocks.json"), v, err), err);
		std::vector<std::string> ids = { "base:air" };
		for (const ModValue &b : v.find("blocks")->items()) ids.push_back(b.get_string("id"));
		e.mm.set_base_blocks(ids);
	}
	for (const char *id : { "nordic_machines", "nordic_logistics", "nordic_ores", "nordic_smithing" }) {
		CHECK_MSG(pkg.add_directory(repo + "/addons/" + id + "/src", err), err);
		pkg.mods.back().folder = id;
	}
	pkg.mods.push_back(driver());
	e.mm.load(pkg);
	for (const ModInfo &i : e.mm.mods()) CHECK_MSG(i.state == ModInfo::State::Loaded, i.id + ": " + i.error);
	const auto errors = [&](const char *where) {
		for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(l.level < 2, std::string(where) + " [" + l.mod + "] " + l.text);
	};
	errors("lasting");
	if (failures) return 1;
	e.mm.start_world(1, &e.w);
	const auto seconds = [&](double s) { for (int i = 0; i < int(s * 10 + 0.5); i++) e.mm.tick(TICK_STEP); errors("steg"); };
	const std::vector<std::string> at = { "0", "20", "0" };
	const auto info = [&]() { return e.cmd("p", at, "p "); };
	const auto put = [&](const std::string &id, int n) { return e.cmd("i", { "0", "20", "0", id, std::to_string(n) }, "i "); };

	std::printf("hammerverket: bygg, brensel, valg\n");
	const std::string F = "nordic_smithing:press_frame";
	e.w.place(e.mm, 0, 20, 0, "nordic_smithing:press_anvil");
	seconds(1);
	CHECK_MSG(has(info(), "formed=false"), info());
	for (int y = 20; y <= 22; y++) for (int x : { -1, 1 }) e.w.place(e.mm, x, y, 0, F);
	e.w.place(e.mm, 0, 22, 0, "nordic_smithing:press_hammer");
	seconds(1);
	std::string s = info();
	std::printf("  %s\n", s.c_str());
	CHECK_MSG(has(s, "formed=true"), s);
	CHECK(has(put("base:iron_ingot", 4), "4"));
	seconds(3);
	CHECK_MSG(!has(info(), "plate_iron"), "uten kraft skjer ingenting: " + info());
	CHECK(has(put("base:coal", 4), "4"));
	seconds(60);
	s = info();
	CHECK_MSG(has(s, "nordic_machines:plate_iron=6") && !has(s, "base:iron_ingot="), "4 barrer gir 6 plater: " + s);

	e.mm.set_players({ { 1, 1.5, 20, 1.5, 0 } });
	e.mm.on_client_added(1);
	{ // the window needs an inventory to show
		ModValue slots = ModValue::list(), p = ModValue::map(), players = ModValue::map(), st = ModValue::map();
		for (int i = 0; i < 36; i++) slots.push(ModValue::map());
		p.set("counts", ModValue::map()); p.set("slots", slots); p.set("size", ModValue::integer(36));
		players.set("1", p);
		st.set("mobs", ModValue::list()); st.set("npcs", ModValue::list()); st.set("players", players);
		e.mm.set_game_state(st);
	}
	ModValue u = ModValue::map();
	u.set("player", ModValue::integer(1)); u.set("block", ModValue::string("nordic_smithing:press_anvil")); u.set("item", ModValue::string(""));
	u.set("x", ModValue::integer(0)); u.set("y", ModValue::integer(20)); u.set("z", ModValue::integer(0)); u.set("frame", ModValue::integer(0));
	e.mm.take_actions();
	e.mm.dispatch("block_used", u);
	bool opened = false;
	for (const ModAction &a : e.mm.take_actions()) opened |= a.key == "ui_open";
	errors("vindu");
	CHECK_MSG(opened, "vinduet åpnes");
	const auto click = [&](const std::string &button, const std::string &row) {
		ModValue a = ModValue::map();
		a.set("window", ModValue::string("nordic_smithing:nordic_smithing_press")); a.set("button", ModValue::string(button));
		if (!row.empty()) a.set("row", ModValue::string(row));
		std::string why;
		CHECK_MSG(e.mm.ui_answer(1, a, why), why);
		errors("klikk");
	};
	click("work", "bolts");
	put("base:iron_ingot", 2);
	seconds(40);
	s = info();
	CHECK_MSG(has(s, "nordic_machines:bolts=24") && has(s, "plate_iron=6"), "valgt arbeid: " + s);

	std::printf("aksling fra undersiden\n");
	seconds(300); // the fire goes out
	e.cmd("p", at, "p ");
	e.w.place(e.mm, 0, 19, 0, "press_drv:shaft");
	seconds(2);
	put("base:iron_ingot", 2);
	seconds(2);
	s = info();
	std::printf("  %s\n", s.c_str());
	CHECK_MSG(has(s, "drive=shaft"), s);
	seconds(6);
	s = info();
	CHECK_MSG(has(s, "nordic_machines:bolts=48"), s);

	{
		std::string air = "base:air", why;
		e.mm.take_actions();
		CHECK(e.mm.before_block_change({ 0, 20, 0 }, "nordic_smithing:press_anvil", air, 1, why));
		int64_t bolts = 0;
		for (const ModAction &a : e.mm.take_actions()) if (a.key == "give" && a.args.get_string("item") == "nordic_machines:bolts") bolts += a.args.get_int("count");
		CHECK_MSG(bolts == 48, "alt kommer tilbake når ambolten brytes: " + std::to_string(bolts));
	}

	std::printf("rør inn på den ene siden og ut på den andre, begge veier porten kan stå\n");
	for (const bool turned : { false, true }) { // the gate along x (pipes north and south) and along z (pipes west and east)
		const int X = turned ? 80 : 60;
		const auto put_at = [&](int along, int up, int across, const std::string &id) { e.w.place(e.mm, X + (turned ? across : along), 20 + up, turned ? along : across, id); };
		const auto cell = [&](int across) { return std::vector<std::string>{ std::to_string(X + (turned ? across : 0)), "20", std::to_string(turned ? 0 : across) }; };
		const auto feed = [&](const std::string &id, int n) { auto a = cell(-2); a.push_back(id); a.push_back(std::to_string(n)); e.cmd("t", a, "t "); };
		put_at(0, 0, 0, "nordic_smithing:press_anvil");
		put_at(0, 2, 0, "nordic_smithing:press_hammer");
		for (int y = 0; y < 3; y++) for (int x : { -1, 1 }) put_at(x, y, 0, F);
		put_at(0, 0, -2, "nordic_logistics:extractor");
		put_at(0, 0, -1, "nordic_logistics:vacuum_pipe");
		put_at(0, 0, 1, "nordic_logistics:vacuum_pipe");
		put_at(0, 0, 2, "nordic_logistics:crate");
		seconds(1);
		feed("base:coal", 4);
		seconds(2);
		for (int i = 0; i < 4; i++, seconds(1)) feed("base:iron_ingot", 4); // it holds four of each
		seconds(90);
		const std::string in = e.cmd("c", cell(-2), "c "), out = e.cmd("c", cell(2), "c ");
		std::printf("  inn: %s, ut: %s, %s\n", in.c_str(), out.c_str(), e.cmd("p", cell(0), "p ").c_str());
		CHECK_MSG(!has(in, "plate_iron") && has(out, "plate_iron=24"), "16 barrer gir 24 plater ut og ingen tilbake: " + in + " / " + out);
	}

	std::printf("nivåene på smelteverket\n");
	const auto box = [&](const std::string &wall) { // 1x1x1 inside, the controller in the west face
		for (int x = 40; x <= 42; x++) for (int y = 20; y <= 21; y++) for (int z = 40; z <= 42; z++) {
			if (x == 41 && y == 21 && z == 41) continue;
			const std::string id = x == 40 && y == 21 && z == 41 ? "nordic_smithing:smelter_controller" : x == 42 && y == 21 && z == 41 ? wall : "nordic_smithing:smelter_bricks";
			const auto it = e.w.blocks.find({ x, y, z });
			if (it == e.w.blocks.end() || it->second != id) e.w.place(e.mm, x, y, z, id);
		}
		seconds(1);
		return e.cmd("p", { "40", "21", "41" }, "p ");
	};
	s = box("nordic_smithing:smelter_bricks");
	std::printf("  %s\n", s.c_str());
	CHECK_MSG(has(s, "formed=true") && has(s, "speed=1.00"), s);
	const std::pair<const char *, const char *> levels[] = { { "nordic_smithing:bellows", "speed=1.50" }, { "nordic_smithing:steel_blower", "speed=2.00" }, { "nordic_smithing:smelter_bricks", "speed=1.00" } };
	for (const auto &l : levels) {
		e.w.place(e.mm, 42, 21, 41, "base:air"); // the player breaks the old one first
		seconds(1);
		s = box(l.first);
		CHECK_MSG(has(s, "formed=true") && has(s, l.second), std::string(l.first) + ": " + s);
	}

	std::printf(failures ? "press_test: %d feil\n" : "press_test: alt ok\n", failures);
	return failures ? 1 : 0;
}
