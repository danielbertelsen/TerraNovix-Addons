// Nordic Smithing: the smelter in the real mod engine (no Godot). Loads base (from a TerraNovix checkout), Nordic Smithing,
// optionally Nordic Ores, and a small driver addon; builds the brick box in a world in memory and checks:
// forming and size, speed from the volume, glass in the walls, heating with coal, everything melting into the tank
// (2 raw ore -> 3 units, an ingot -> 1, crushed ore 1:1 with Ores), a full tank stopping the smelter, breaking a wall,
// resizing, tapping into a casting basin, breaking the controller (the tank is emptied) and the shared fluids.
//
//   tests/kjor_tester.sh <terranovix-checkout>     (builds the engine once in /tmp/tnxlib and runs this test with and without Ores)
#include "grid_test_world.h"

#include <filesystem>
#include <map>

static std::string ROOT; // the addon repo
static bool WITH_ORES = false;

static ModFiles driver() {
	ModFiles d;
	d.folder = "smith_test";
	std::string deps = WITH_ORES ? R"(["nordic_smithing","nordic_ores"])" : R"(["nordic_smithing"])";
	d.files.push_back({ "mod.json", R"({"id":"smith_test","api":"1.168","main":"main.lua","depends":)" + deps + R"(,"permissions":["world.edit"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.register_block({ id = "smith_test:pipe", shape = "cube" })
		tnx.register_block({ id = "smith_test:drum", shape = "cube" })
		-- the base's tags are not loaded here; many kinds of trees from other addons still fit (core 842)
		local logs = { "base:oak_log" }
		for i = 1, 60 do logs[#logs + 1] = "smith_test:log" .. i; tnx.register_block({ id = "smith_test:log" .. i, shape = "cube" }) end
		tnx.add_to_tag("base:logs", logs)
		tnx.register_tech("base:iron_ingot", { needs = { "smith_test:drum" } }) -- casting follows the tech tree (see "låst metall")
		tnx.register_grid_node({ block = "smith_test:pipe", resource = "tnx:fluid", role = "conductor", rate = 4 })
		tnx.register_grid_node({ block = "smith_test:drum", resource = "tnx:fluid", role = "storage", rate = 4, capacity = 20 })
		tnx.on("command", function(e)
			local a = {}
			for i, v in ipairs(e.args) do a[i] = tonumber(v) or v end
			if e.name == "mi" then
				local i = tnx.machines.info(a[1], a[2], a[3])
				if not i then tnx.log("info", "mi nil") return end
				local d = i.drive or {}
				local function b(id) local x = i.buffers[id] return x and x.amount or -1 end
				tnx.log("info", string.format("mi %s %s formed=%s enabled=%s temp=%.0f speed=%.2f iron=%g ingot=%g coal=%g tin=%g cr=%g", i.state, tostring(i.reason), tostring(i.formed),
					tostring(i.enabled), d.temperature or -1, i.speed or -1, b("base:iron_ore"), b("base:iron_ingot"), b("base:coal"), b("nordic_ores:raw_tin"), b("nordic_ores:crushed_iron"))
					.. string.format(" incap=%g lava=%g liq=%g lavacap=%g", i.buffers["base:iron_ore"].capacity, b("tnx:lava"), b("nordic_smithing:liquid_fuel"),
						i.buffers["tnx:lava"] and i.buffers["tnx:lava"].capacity or -1))
			elseif e.name == "mb" then
				local s = tnx.multiblock.info(a[1], a[2], a[3])
				tnx.log("info", string.format("mb formed=%s volume=%s", tostring(s and s.formed), tostring(s and s.volume)))
			elseif e.name == "mh" then
				local s = tnx.multiblock.info(a[1], a[2], a[3])
				local names = {}
				for _, h in ipairs(s and s.hatches or {}) do names[#names + 1] = (h.block:gsub("^nordic_smithing:", "")) end
				table.sort(names)
				tnx.log("info", "mh " .. #names .. " " .. table.concat(names, ","))
			elseif e.name == "ins" then
				tnx.log("info", "ins " .. tostring(tnx.machines.insert(a[1], a[2], a[3], a[4], a[5])))
			elseif e.name == "take" then
				tnx.log("info", "take " .. tostring(tnx.machines.extract(a[1], a[2], a[3], a[4], a[5])))
			elseif e.name == "drum" then
				local c = tnx.transport.contents(a[1], a[2], a[3])
				tnx.log("info", "drum " .. string.format("%g", c and c.items["metal:iron"] or 0))
			elseif e.name == "nbuf" then
				local n = 0
				for _ in pairs(tnx.machines.info(a[1], a[2], a[3]).buffers) do n = n + 1 end
				tnx.log("info", "nbuf " .. n)
			elseif e.name == "fluid" then
				local f = tnx.fluids.get(a[1])
				tnx.log("info", "fluid " .. tostring(f and f.shared) .. " " .. tostring(f and #f.users))
			end
		end)
	)" });
	return d;
}

static bool has(const std::string &s, const std::string &part) { return s.find(part) != std::string::npos; }
static double field(const std::string &s, const std::string &key) {
	const size_t i = s.find(" " + key + "=");
	return i == std::string::npos ? -999 : std::atof(s.c_str() + i + key.size() + 2);
}
static void seconds(Env &e, double s) {
	for (int i = 0; i < int(s * 10 + 0.5); i++) e.mm.tick(TICK_STEP);
	take_log(e.mm);
}

// The outer box from (x0,y0,z0), interior sx*sy*sz; controller at the middle of the west face.
static void build(Env &e, int x0, int y0, int z0, int sx, int sy, int sz, bool glass = false) {
	for (int x = x0; x <= x0 + sx + 1; x++)
		for (int y = y0; y <= y0 + sy + 1; y++)
			for (int z = z0; z <= z0 + sz + 1; z++) {
				const bool shell = x == x0 || x == x0 + sx + 1 || y == y0 || y == y0 + sy + 1 || z == z0 || z == z0 + sz + 1;
				const int edges = (x == x0 || x == x0 + sx + 1) + (y == y0 || y == y0 + sy + 1) + (z == z0 || z == z0 + sz + 1);
				const bool ctrl = x == x0 && y == y0 + 1 && z == z0 + 1;
				std::string id = !shell ? "base:air" : ctrl ? "nordic_smithing:smelter_controller"
					: (glass && edges == 1 && x == x0 + sx + 1) ? "base:glass" : "nordic_smithing:smelter_bricks";
				const auto it = e.w.blocks.find({ x, y, z });
				if (it != e.w.blocks.end() && it->second == id) continue; // a rebuilt box keeps its controller (and what is in it)
				e.w.place(e.mm, x, y, z, id);
			}
}

static void dispatch(Env &e, const char *ev, const std::vector<std::pair<std::string, ModValue>> &fields) {
	ModValue a = ModValue::map();
	for (const auto &f : fields) a.set(f.first, f.second);
	e.mm.dispatch(ev, a);
}
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int i) { return ModValue::integer(i); }

int main(int argc, char **argv) {
	if (argc < 3) {
		std::printf("bruk: smelter_test <terranovix-checkout> <addon-repo> [ores]\n");
		return 2;
	}
	ROOT = argv[2];
	WITH_ORES = argc > 3 && std::string(argv[3]) == "ores";
	std::printf("== smelter_test %s ==\n", WITH_ORES ? "med Nordic Ores" : "uten Nordic Ores");
	Env e;
	ModPackage pkg;
	std::string err;
	{ // base is not an addon in the engine: the game hands it the base block ids (as mod_host.cpp does)
		ModValue v;
		std::string perr;
		CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/blocks.json"), v, perr), perr);
		std::vector<std::string> ids = { "base:air" };
		if (const ModValue *bl = v.find("blocks"))
			for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
		e.mm.set_base_blocks(ids);
	}
	if (WITH_ORES) CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_ores/src", err), err);
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_smithing/src", err), err);
	for (auto &m : pkg.mods) { // the folders are both called src: name them after their id
		if (m.folder == "src") m.folder = has(m.find("mod.json")->data, "\"id\": \"nordic_ores\"") ? "nordic_ores" : "nordic_smithing";
	}
	pkg.mods.push_back(driver());
	e.mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : e.mm.mods()) {
		if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	}
	CHECK_MSG(load_err.empty(), load_err);
	if (!load_err.empty()) return 1;
	for (const ModLogEntry &l : e.mm.take_log()) {
		if (l.level >= 1 && (l.mod == "nordic_smithing" || l.mod == "smith_test")) std::printf("logg [%s] %s\n", l.mod.c_str(), l.text.c_str());
		CHECK_MSG(!(l.level >= 2 && l.mod == "nordic_smithing"), l.text);
	}
	e.mm.start_world(1, &e.w);
	take_log(e.mm);

	const int X = 0, Y = 20, Z = 0;          // the controller sits at (X, Y+1, Z+1)
	const std::string cx = std::to_string(X), cy = std::to_string(Y + 1), cz = std::to_string(Z + 1);
	auto mi = [&]() { return e.cmd("mi", { cx, cy, cz }, "mi "); };
	auto ins = [&](const std::string &id, int n) { return e.cmd("ins", { cx, cy, cz, id, std::to_string(n) }, "ins "); };
	// What is in a tank (Smithing's own data in the world): units of one metal at a controller.
	auto units = [&](int x, int y, int z, const std::string &metal) {
		const ModValue v = e.mm.addon_data().get("nordic_smithing", "tanks");
		const ModValue *t = v.find(std::to_string(x) + "," + std::to_string(y) + "," + std::to_string(z));
		const ModValue *m = t ? t->find(metal) : nullptr;
		return m ? m->as_number() : 0.0;
	};

	{ // The window and the build help with a player, in the engine (ui.open checks every widget, build.place builds).
		std::printf("vinduet: byggetegning, bygg fra sekken, ferdig bygget, tank og støping\n");
		const int CX = 30, CY = 21, CZ = 31;
		e.mm.set_players({ { 1, CX - 1.5, double(CY), CZ + 0.5, 0 } });
		e.mm.on_client_added(1);
		auto carry = [&](int bricks, int ore, int coal) {
			ModValue counts = ModValue::map();
			counts.set("nordic_smithing:smelter_bricks", ModValue::integer(bricks));
			counts.set("base:iron_ore", ModValue::integer(ore));
			counts.set("base:coal", ModValue::integer(coal));
			// API 1.158: the window shows the whole inventory slot by slot (coal, ore, bricks in the first three slots)
			ModValue slots = ModValue::list();
			const auto stack = [&](const char *item, int n) {
				ModValue s = ModValue::map();
				if (n > 0) { s.set("item", ModValue::string(item)); s.set("count", ModValue::integer(n)); }
				slots.push(std::move(s));
			};
			stack("base:coal", coal);
			stack("base:iron_ore", ore);
			stack("nordic_smithing:smelter_bricks", bricks);
			for (int i = 3; i < 36; i++) stack("", 0);
			ModValue p1 = ModValue::map();
			p1.set("counts", counts);
			p1.set("slots", slots);
			p1.set("size", ModValue::integer(36));
			ModValue players = ModValue::map();
			players.set("1", p1);
			ModValue st = ModValue::map();
			st.set("mobs", ModValue::list());
			st.set("npcs", ModValue::list());
			st.set("players", players);
			e.mm.set_game_state(st);
		};
		struct Seen { int opens = 0, ghost_set = 0, ghost_remove = 0, ghost_cells = 0; std::string first, canvas; std::map<std::string, int64_t> took, given; };
		auto actions = [&]() {
			Seen out;
			for (const ModAction &a : e.mm.take_actions()) {
				if (a.type == ModAction::Type::Ui && a.key == "ui_open") {
					out.opens++;
					const ModValue *w = a.args.find("widgets");
					if (w && !w->items().empty()) out.first = w->items()[0].get_string("text");
					if (w) for (const ModValue &x : w->items()) if (x.get_string("type") == "canvas") out.canvas = to_json(x);
				}
				if (a.type == ModAction::Type::Ui && a.key == "ghost_set") {
					out.ghost_set++;
					if (const ModValue *c = a.args.find("cells")) out.ghost_cells = int(c->items().size()) / 4; // x, y, z and the block for each cell
				}
				if (a.type == ModAction::Type::Ui && a.key == "ghost_remove") out.ghost_remove++;
				if (a.type == ModAction::Type::Game && a.key == "take" && a.player == 1) out.took[a.args.get_string("item")] += a.args.get_int("count");
				if (a.type == ModAction::Type::Game && a.key == "give" && a.player == 1) out.given[a.args.get_string("item")] += a.args.get_int("count");
			}
			return out;
		};
		auto errors = [&]() {
			std::string out;
			for (const ModLogEntry &l : e.mm.take_log()) if (l.level >= 2) out += "[" + l.mod + "] " + l.text + "\n";
			return out;
		};
		auto press = [&](const std::string &button, int x = -1, int y = -1) {
			ModValue a = ModValue::map();
			a.set("window", ModValue::string("nordic_smithing:nordic_smithing_smelter"));
			a.set("button", ModValue::string(button));
			if (x >= 0) { a.set("x", ModValue::integer(x)); a.set("y", ModValue::integer(y)); }
			std::string err;
			const bool ok = e.mm.ui_answer(1, a, err);
			if (!ok) std::printf("  ui_answer %s: %s\n", button.c_str(), err.c_str());
			return ok;
		};
		auto use = [&]() {
			ModValue a = ModValue::map();
			a.set("player", ModValue::integer(1));
			a.set("block", ModValue::string("nordic_smithing:smelter_controller"));
			a.set("x", ModValue::integer(CX)); a.set("y", ModValue::integer(CY)); a.set("z", ModValue::integer(CZ));
			a.set("frame", ModValue::integer(0)); a.set("item", ModValue::string(""));
			e.mm.dispatch("block_used", a);
		};
		carry(200, 40, 64);
		e.w.place(e.mm, CX, CY, CZ, "nordic_smithing:smelter_controller");
		seconds(e, 1);
		e.mm.take_actions();
		e.mm.take_log();
		use();
		Seen a = actions();
		std::string errs = errors();
		CHECK_MSG(errs.empty(), errs);
		CHECK_MSG(a.opens == 1 && a.ghost_set == 0, a.first); // the build help waits for a click on the cross
		CHECK(press("structure", 20, 20));
		a = actions();
		CHECK_MSG(a.ghost_set == 1 && a.ghost_cells == 16, std::to_string(a.ghost_set) + " " + std::to_string(a.ghost_cells));
		{ // dragging full stacks of coal and iron ore from the bag into the fuel and input slots (Daniel's play test, 16-12):
		  // as much as there is room for goes in (fuel 16, input 16 before the box is built), the rest stays with the player
			auto drag = [&](const char *from, int fs, const char *to, int ts, int n) {
				ModValue mv = ModValue::map(), f = ModValue::map(), t = ModValue::map(), a = ModValue::map();
				f.set("field", ModValue::string(from)); f.set("slot", ModValue::integer(fs));
				t.set("field", ModValue::string(to)); t.set("slot", ModValue::integer(ts));
				mv.set("from", f); mv.set("to", t); mv.set("count", ModValue::integer(n));
				a.set("window", ModValue::string("nordic_smithing:nordic_smithing_smelter"));
				a.set("move", mv);
				std::string err;
				const bool ok = e.mm.ui_answer(1, a, err);
				int64_t op = 0;
				for (const ModAction &x : e.mm.take_actions()) if (x.key == "trade_items") op = x.args.get_int("op");
				if (op) e.mm.item_op_result(op, true);
				e.mm.tick(TICK_STEP);
				return ok ? std::string("ok") : err;
			};
			std::string r = drag("bag", 1, "fuel", 1, 64);
			CHECK_MSG(r == "ok", "kull: " + r);
			r = drag("bag", 2, "input", 1, 40);
			CHECK_MSG(r == "ok", "jernmalm: " + r);
			std::string m = e.cmd("mi", { std::to_string(CX), std::to_string(CY), std::to_string(CZ) }, "mi ");
			CHECK_MSG(field(m, "coal") == 16 && field(m, "iron") == 16, m);
			e.cmd("take", { std::to_string(CX), std::to_string(CY), std::to_string(CZ), "base:coal", "16" }, "take ");
			e.cmd("take", { std::to_string(CX), std::to_string(CY), std::to_string(CZ), "base:iron_ore", "16" }, "take ");
			e.mm.take_actions();
			e.mm.take_log();
		}
		CHECK(press("show_3"));
		a = actions();
		CHECK_MSG(a.ghost_set == 1 && a.ghost_cells == 72, std::to_string(a.ghost_cells));
		CHECK(press("build"));
		errs = errors();
		CHECK_MSG(errs.empty(), errs);
		// FakeWorld says no to every set_block, so build.place cannot build here (it does in the game): lay the same box.
		for (int x = CX; x <= CX + 4; x++)
			for (int y = CY - 1; y <= CY + 3; y++)
				for (int z = CZ - 2; z <= CZ + 2; z++) {
					const bool shell = x == CX || x == CX + 4 || y == CY - 1 || y == CY + 3 || z == CZ - 2 || z == CZ + 2;
					if (shell && !(x == CX && y == CY && z == CZ)) e.w.place(e.mm, x, y, z, "nordic_smithing:smelter_bricks");
				}
		e.mm.take_actions();
		seconds(e, 3);
		a = actions();
		errs = errors();
		CHECK_MSG(errs.empty(), errs);
		CHECK_MSG(a.ghost_remove == 1, a.first + " remove=" + std::to_string(a.ghost_remove));
		std::string mb = e.cmd("mb", { std::to_string(CX), std::to_string(CY), std::to_string(CZ) }, "mb ");
		CHECK_MSG(has(mb, "formed=true volume=27"), mb);
		e.cmd("ins", { std::to_string(CX), std::to_string(CY), std::to_string(CZ), "base:coal", "4" }, "ins ");
		e.cmd("ins", { std::to_string(CX), std::to_string(CY), std::to_string(CZ), "base:iron_ore", "6" }, "ins ");
		seconds(e, 80);
		e.mm.take_actions();
		use();
		a = actions();
		CHECK_MSG(has(a.canvas, "m_iron"), a.canvas);
		CHECK(press("tank", 60, 185)); // the bottom of the tank: the iron layer
		a = actions();
		CHECK_MSG(a.given["base:iron_ingot"] == 0, std::to_string(a.given["base:iron_ingot"])); // clicking the tank casts nothing (0.8.2)
		errs = errors();
		CHECK_MSG(errs.empty(), errs);
	}

	std::printf("1x1x1 boks formes, fart 1\n");
	build(e, X, Y, Z, 1, 1, 1);
	seconds(e, 3);
	std::string s = e.cmd("mb", { cx, cy, cz }, "mb ");
	CHECK_MSG(has(s, "formed=true volume=1"), s);
	s = mi();
	CHECK_MSG(has(s, "formed=true") && near(field(s, "speed"), 1.0, 0.01) && field(s, "incap") == 16, s);

	std::printf("uten brensel: står kald\n");
	CHECK(has(ins("base:iron_ore", 4), "ins 4"));
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "no_fuel") && field(s, "temp") < 30, s);
	CHECK(units(X, Y + 1, Z + 1, "iron") == 0);

	std::printf("med kull: varmes opp, 2 malm gir 3 i tanken\n");
	CHECK(has(ins("base:coal", 4), "ins 4"));
	seconds(e, 8);
	s = mi();
	CHECK_MSG(has(s, "cold") && field(s, "temp") > 200, s);
	seconds(e, 90);
	s = mi();
	CHECK_MSG(field(s, "iron") == 0, s);
	CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == 6, std::to_string(units(X, Y + 1, Z + 1, "iron")));

	std::printf("en barre smelter 1:1\n");
	CHECK(has(ins("base:iron_ingot", 2), "ins 2"));
	seconds(e, 20);
	s = mi();
	CHECK_MSG(field(s, "ingot") == 0, s);
	CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == 8, std::to_string(units(X, Y + 1, Z + 1, "iron")));

	std::printf("stokker er også brensel, andre ting nektes\n");
	CHECK(has(ins("base:oak_log", 2), "ins 2"));
	CHECK(has(ins("smith_test:log60", 2), "ins 2")); // a tree from another addon
	s = ins("base:stone", 2);
	CHECK_MSG(!has(s, "ins 2"), s); // not a buffer of the smelter

	std::printf("full tank (16 i en 1x1x1) stopper smeltingen, malmen blir liggende\n");
	CHECK(has(ins("base:coal", 8), "ins"));
	CHECK(has(ins("base:iron_ore", 10), "ins 10"));
	seconds(e, 200);
	s = mi();
	const double full = units(X, Y + 1, Z + 1, "iron");
	CHECK_MSG(full >= 14 && full <= 17 && field(s, "iron") > 0 && has(s, "enabled=false"), s + " tank=" + std::to_string(full));

	std::printf("større boks (3x3x3 inni) gir fart 3 og plass i tanken igjen, med glass i veggen\n");
	build(e, X, Y, Z, 3, 3, 3, true);
	seconds(e, 3);
	s = e.cmd("mb", { cx, cy, cz }, "mb ");
	CHECK_MSG(has(s, "formed=true volume=27"), s);
	s = mi();
	CHECK_MSG(near(field(s, "speed"), 3.0, 0.01) && has(s, "enabled=true") && field(s, "incap") == 64, s); // 0.4.0: a 3x3x3 takes 64
	seconds(e, 60);
	s = mi();
	CHECK_MSG(field(s, "iron") == 0 && units(X, Y + 1, Z + 1, "iron") == 8 + 15, s + " tank=" + std::to_string(units(X, Y + 1, Z + 1, "iron")));

	std::printf("hull i veggen: ikke formet, maskinen står\n");
	e.w.place(e.mm, X + 4, Y + 2, Z + 2, "base:air");
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "formed=false"), s);
	e.w.place(e.mm, X + 4, Y + 2, Z + 2, "nordic_smithing:smelter_bricks");
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "formed=true"), s);

	if (WITH_ORES) {
		std::printf("Nordic Ores: knust jern 1:1, rå tinn 2 gir 3\n");
		CHECK(has(ins("base:coal", 8), "ins"));
		CHECK(has(ins("nordic_ores:crushed_iron", 4), "ins 4"));
		CHECK(has(ins("nordic_ores:raw_tin", 4), "ins 4"));
		seconds(e, 300);
		s = mi();
		CHECK_MSG(field(s, "cr") == 0 && field(s, "tin") == 0, s);
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == 23 + 4, std::to_string(units(X, Y + 1, Z + 1, "iron")));
		CHECK_MSG(units(X, Y + 1, Z + 1, "tin") == 6, std::to_string(units(X, Y + 1, Z + 1, "tin")));
		s = e.cmd("fluid", { "metal:tin" }, "fluid ");
		CHECK_MSG(has(s, "fluid true"), s);
	}

	{ // 0.16.5: metal through a fluid hatch and pipes counts like a bucket (1 m3 = 9 ingots), both ways
		std::printf("væskeluke: 9 enheter jern ut i rør er 1 m3, og tilbake igjen\n");
		const double before = units(X, Y + 1, Z + 1, "iron");
		const int HX = X + 2, HY = Y + 1, HZ = Z + 4; // south wall, the face points away from the box
		e.w.place(e.mm, HX, HY, HZ, "nordic_smithing:configurable_fluid_hatch");
		e.mm.set_players({ { 1, HX + 0.5, double(HY), HZ + 1.5, 0 } });
		auto setting = [&](const char *field, const char *value) {
			dispatch(e, "ui_changed", { { "player", I(1) }, { "window", S("configure_hatch") }, { "field", S(field) }, { "value", S(value) } });
			seconds(e, 0.5);
		};
		seconds(e, 3);
		dispatch(e, "block_used", { { "player", I(1) }, { "block", S("nordic_smithing:configurable_fluid_hatch") }, { "x", I(HX) }, { "y", I(HY) }, { "z", I(HZ) }, { "frame", I(0) }, { "item", S("") } });
		setting("target", "metal");
		setting("direction", "out");
		e.w.place(e.mm, HX, HY, HZ + 1, "smith_test:pipe");
		e.w.place(e.mm, HX, HY, HZ + 2, "smith_test:drum");
		seconds(e, 40);
		const std::string at_x = std::to_string(HX), at_y = std::to_string(HY), at_z = std::to_string(HZ + 2);
		s = e.cmd("drum", { at_x, at_y, at_z }, "drum ");
		const double left = units(X, Y + 1, Z + 1, "iron");
		const double m3 = std::atof(s.c_str() + 5);
		CHECK_MSG(m3 > 0 && std::fabs(before - left - m3 * 9) < 0.5, s + " tank " + std::to_string(before) + " -> " + std::to_string(left));
		setting("direction", "in");
		seconds(e, 40);
		CHECK_MSG(std::fabs(units(X, Y + 1, Z + 1, "iron") - before) < 0.01, std::to_string(before) + " -> " + std::to_string(units(X, Y + 1, Z + 1, "iron")));
		e.w.place(e.mm, HX, HY, HZ + 1, "base:air");
		e.w.place(e.mm, HX, HY, HZ + 2, "base:air");
		e.w.place(e.mm, HX, HY, HZ, "nordic_smithing:smelter_bricks");
		seconds(e, 3);
	}

	{ // 0.5.0: a drain in the east wall (where the glass is), a faucet outside it, a casting basin right below the faucet
		std::printf("tappeåpning, kran og støpebenk: kranen heller én jernbarre i formen når den brukes\n");
		const double before = units(X, Y + 1, Z + 1, "iron");
		const int TX = X + 4, TY = Y + 1, TZ = Z + 2, FX = X + 5, FY = Y + 1, FZ = Z + 2, BX = X + 5, BY = Y, BZ = Z + 2;
		e.w.place(e.mm, TX, TY, TZ, "nordic_smithing:smelter_tap");
		e.w.place(e.mm, BX, BY - 1, BZ, "base:stone");
		e.w.place(e.mm, BX, BY, BZ, "nordic_smithing:casting_basin");
		e.w.place(e.mm, FX, FY, FZ, "nordic_smithing:faucet_re");
		seconds(e, 3);
		CHECK_MSG(has(mi(), "formed=true"), mi()); // the drain counts as wall
		e.mm.set_players({ { 1, double(BX) + 1.5, double(BY), double(BZ) + 0.5, 0 } });
		{
			ModValue counts = ModValue::map(), p1 = ModValue::map(), players = ModValue::map(), st = ModValue::map();
			counts.set("nordic_smithing:ingot_mould", ModValue::integer(2));
			p1.set("counts", counts);
			players.set("1", p1);
			st.set("mobs", ModValue::list());
			st.set("npcs", ModValue::list());
			st.set("players", players);
			e.mm.set_game_state(st);
		}
		std::string fx; // every effect set since the last look (as JSON)
		auto look = [&]() {
			for (const ModAction &x : e.mm.take_actions())
				if (x.type == ModAction::Type::Ui && x.key == "fx_set") fx += to_json(x.args) + "\n";
		};
		auto use_block = [&](const char *block, int x, int y, int z, const char *item) {
			ModValue a = ModValue::map();
			a.set("player", ModValue::integer(1));
			a.set("block", ModValue::string(block));
			a.set("x", ModValue::integer(x)); a.set("y", ModValue::integer(y)); a.set("z", ModValue::integer(z));
			a.set("frame", ModValue::integer(0)); a.set("item", ModValue::string(item));
			e.mm.dispatch("block_used", a);
			std::map<std::string, int64_t> took, given;
			for (const ModAction &x : e.mm.take_actions()) {
				if (x.type == ModAction::Type::Game && x.key == "take" && x.player == 1) took[x.args.get_string("item")] += x.args.get_int("count");
				if (x.type == ModAction::Type::Game && x.key == "give" && x.player == 1) given[x.args.get_string("item")] += x.args.get_int("count");
				if (x.type == ModAction::Type::Ui && x.key == "fx_set") fx += to_json(x.args) + "\n";
			}
			return std::make_pair(took, given);
		};
		auto use_basin = [&](const char *item) { return use_block("nordic_smithing:casting_basin", BX, BY, BZ, item); };
		auto use_faucet = [&]() { return use_block("nordic_smithing:faucet_re", FX, FY, FZ, ""); };
		seconds(e, 1);
		look();
		CHECK_MSG(has(fx, "nordic_smithing:metal_body_3x3"), "metallet vises inni smelteverket");
		fx.clear();
		use_faucet();
		seconds(e, 2);
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before, "uten form tappes ingenting");
		auto r = use_basin("nordic_smithing:ingot_mould");
		CHECK_MSG(r.first["nordic_smithing:ingot_mould"] == 1, "formen tas fra spilleren");
		CHECK_MSG(has(fx, "nordic_smithing:ingot_mould"), "formen vises oppå benken: " + fx);
		seconds(e, 2);
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before, "formen alene tapper ingenting (kranen må brukes)");
		{ // the tech tree is filled from the game's list of things
			ModValue items = ModValue::list(), catalog = ModValue::map();
			for (const char *id : { "base:iron_ingot", "smith_test:drum" }) {
				ModValue v = ModValue::map();
				v.set("id", ModValue::string(id));
				items.push(v);
			}
			catalog.set("items", items);
			e.mm.set_catalog(catalog);
		}
		use_faucet();
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before, "et låst metall helles ikke");
		e.mm.tech_had(1, { "smith_test:drum" });
		fx.clear();
		use_faucet();
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before - 1, std::to_string(units(X, Y + 1, Z + 1, "iron")));
		CHECK_MSG(has(fx, "nordic_smithing:metal_stream") && has(fx, "nordic_smithing:molten_iron"), "strålen vises: " + fx);
		seconds(e, 1.5);
		look();
		CHECK_MSG(has(fx, "nordic_smithing:fill_ingot"), "metallet stiger i formen");
		r = use_basin("");
		CHECK_MSG(r.second.empty(), "ikke ferdig ennå (helles og kjøles)");
		seconds(e, 6);
		look();
		CHECK_MSG(has(fx, "nordic_smithing:cast_ingot") && has(fx, "nordic_smithing:solid_iron"), "barren vises i formen");
		r = use_basin("");
		CHECK_MSG(r.second["base:iron_ingot"] == 1, "en jernbarre er ferdig");
		seconds(e, 7);
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before - 1, "kranen heller ikke av seg selv");
		use_faucet();
		use_faucet(); // busy: the mould is full
		seconds(e, 7);
		CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before - 2, std::to_string(units(X, Y + 1, Z + 1, "iron")));
		r = use_basin("");
		CHECK_MSG(r.second["base:iron_ingot"] == 1, "den andre barren");
		r = use_basin("");
		CHECK_MSG(r.second["nordic_smithing:ingot_mould"] == 1, "tom hånd på tom benk gir formen tilbake");
		{ // a faucet with no drain next to it pours nothing
			e.w.place(e.mm, BX, BY, BZ + 3, "nordic_smithing:casting_basin");
			e.w.place(e.mm, FX, FY, FZ + 3, "nordic_smithing:faucet");
			use_block("nordic_smithing:casting_basin", BX, BY, BZ + 3, "nordic_smithing:ingot_mould");
			use_block("nordic_smithing:faucet", FX, FY, FZ + 3, "");
			seconds(e, 1);
			CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == before - 2, "kran uten tappeåpning");
		}
		e.mm.take_actions();
	}

	{ // 0.7.0: hatches in the walls (core 326): the engine lists them, and the player puts a held stack in through them
		std::printf("luker: varelukke, brenselluke og brensel i luke for flytende brensel i veggen\n");
		e.w.place(e.mm, X, Y + 3, Z + 2, "nordic_smithing:item_hatch");
		e.w.place(e.mm, X, Y + 3, Z + 3, "nordic_smithing:fuel_hatch");
		e.w.place(e.mm, X, Y + 2, Z + 3, "nordic_smithing:liquid_fuel_hatch");
		seconds(e, 3);
		CHECK_MSG(has(mi(), "formed=true"), mi()); // the hatches count as wall
		s = e.cmd("mh", { cx, cy, cz }, "mh ");
		CHECK_MSG(has(s, "mh 3 fuel_hatch,item_hatch,liquid_fuel_hatch"), s);
		auto hold = [&](const char *item, int n) {
			ModValue counts = ModValue::map(), p1 = ModValue::map(), players = ModValue::map(), st = ModValue::map(), held = ModValue::map();
			counts.set(item, ModValue::integer(n));
			held.set("item", ModValue::string(item));
			held.set("count", ModValue::integer(n));
			p1.set("counts", counts);
			p1.set("held", held);
			players.set("1", p1);
			st.set("mobs", ModValue::list());
			st.set("npcs", ModValue::list());
			st.set("players", players);
			e.mm.set_game_state(st);
		};
		e.mm.set_players({ { 1, double(X) - 1.5, double(Y + 3), double(Z) + 2.5, 0 } });
		auto click = [&](const char *block, int x, int y, int z, const char *item) {
			ModValue a = ModValue::map();
			a.set("player", ModValue::integer(1));
			a.set("block", ModValue::string(block));
			a.set("x", ModValue::integer(x)); a.set("y", ModValue::integer(y)); a.set("z", ModValue::integer(z));
			a.set("frame", ModValue::integer(0)); a.set("item", ModValue::string(item));
			e.mm.dispatch("block_used", a);
			std::map<std::string, int64_t> took;
			std::string said;
			for (const ModAction &x : e.mm.take_actions()) {
				if (x.type == ModAction::Type::Game && x.key == "take" && x.player == 1) took[x.args.get_string("item")] += x.args.get_int("count");
				if (x.type == ModAction::Type::Message) said += x.key + " ";
			}
			return std::make_pair(took, said);
		};
		const double coal0 = field(mi(), "coal"), ore0 = field(mi(), "iron");
		hold("base:coal", 5);
		auto r = click("nordic_smithing:fuel_hatch", X, Y + 3, Z + 3, "base:coal");
		const int took_coal = int(r.first["base:coal"]);
		CHECK_MSG(took_coal > 0 && took_coal <= 5, "kull går inn gjennom brenselluka");
		s = mi();
		CHECK_MSG(field(s, "coal") == coal0 + took_coal, s);
		hold("base:iron_ore", 4);
		r = click("nordic_smithing:fuel_hatch", X, Y + 3, Z + 3, "base:iron_ore");
		CHECK_MSG(r.first.empty() && has(r.second, "hatch_not_fuel"), "malm nektes i brenselluka: " + r.second);
		r = click("nordic_smithing:item_hatch", X, Y + 3, Z + 2, "base:iron_ore");
		CHECK_MSG(r.first["base:iron_ore"] == 4, "malm går inn gjennom varelukka");
		s = mi();
		CHECK_MSG(field(s, "iron") >= 0 && field(s, "iron") <= ore0 + 4, s);
		hold("base:stone", 3);
		r = click("nordic_smithing:item_hatch", X, Y + 3, Z + 2, "base:stone");
		CHECK_MSG(r.first.empty() && has(r.second, "hatch_not_smeltable"), "stein nektes i varelukka: " + r.second);
		r = click("nordic_smithing:liquid_fuel_hatch", X, Y + 2, Z + 3, "base:stone");
		CHECK_MSG(r.first.empty() && has(r.second, "hatch_need_bucket"), "luka for flytende brensel vil ha bøtte: " + r.second);
		e.mm.take_log();
		e.mm.take_actions();
		{ // 0.8.0: the tank for liquid fuel is a machine buffer (core 339): lava poured in feeds the fire through the hidden item
			std::printf("flytende brensel: lava i tanken mater brenseldriften\n");
			s = mi();
			CHECK_MSG(field(s, "lavacap") == 54, "tanken rommer 2 m3 per celle (3x3x3): " + s);
			CHECK(has(ins("tnx:lava", 3), "ins 3"));
			seconds(e, 3);
			s = mi();
			CHECK_MSG(field(s, "liq") > 0 && field(s, "lava") < 3, "lava blir til brensel: " + s);
			CHECK_MSG(field(s, "lava") <= 3 - 10.0 / 60 + 1e-6, "minst én enhet (10 s) lava er tatt ut av tanken: " + s);
			CHECK_MSG(!has(ins("base:stone", 1), "ins 1"), "stein nektes fortsatt");
			e.cmd("take", { cx, cy, cz, "tnx:lava", "100" }, "take ");
		}
	}

	s = e.cmd("nbuf", { cx, cy, cz }, "nbuf ");
	std::printf("  %s (høyst 256)\n", s.c_str());
	CHECK_MSG(std::atoi(s.c_str() + 5) <= 256, s);

	std::printf("kontrollen brytes: tanken tømmes (blir til barrer)\n");
	{ // the server asks before a block goes (as the game does); then the block goes
		std::string air = "base:air", reason;
		CHECK(e.mm.before_block_change({ X, Y + 1, Z + 1 }, "nordic_smithing:smelter_controller", air, 0, reason));
	}
	e.w.place(e.mm, X, Y + 1, Z + 1, "base:air");
	seconds(e, 1);
	CHECK_MSG(units(X, Y + 1, Z + 1, "iron") == 0, std::to_string(units(X, Y + 1, Z + 1, "iron")));
	s = e.cmd("fluid", { "metal:iron" }, "fluid ");
	CHECK_MSG(has(s, "fluid true"), s);

	if (failures) {
		std::printf("smelter_test: %d feil\n", failures);
		return 1;
	}
	std::printf("smelter_test: alt ok\n");
	return 0;
}
