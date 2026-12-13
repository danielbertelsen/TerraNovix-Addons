// Nordic Smithing: the smelter in the real mod engine (no Godot). Loads base (from a TerraNovix checkout), Nordic Smithing,
// optionally Nordic Ores, and a small driver addon; builds the brick box in a world in memory and checks:
// forming and size, speed from the volume, glass in the walls, heating with coal, 2 raw ore -> 3 ingots, crushed ore 1:1
// (with Ores), output full, breaking a wall, resizing, the shared fluids and the window texts.
//
//   tests/kjor_tester.sh <terranovix-checkout>     (builds the engine once in /tmp/tnxlib and runs this test with and without Ores)
#include "grid_test_world.h"

#include <filesystem>

static std::string ROOT; // the addon repo
static bool WITH_ORES = false;

static ModFiles driver() {
	ModFiles d;
	d.folder = "smith_test";
	std::string deps = WITH_ORES ? R"(["nordic_smithing","nordic_ores"])" : R"(["nordic_smithing"])";
	d.files.push_back({ "mod.json", R"({"id":"smith_test","api":"1.128","main":"main.lua","depends":)" + deps + R"(,"permissions":["world.edit"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.on("command", function(e)
			local a = {}
			for i, v in ipairs(e.args) do a[i] = tonumber(v) or v end
			if e.name == "mi" then
				local i = tnx.machines.info(a[1], a[2], a[3])
				if not i then tnx.log("info", "mi nil") return end
				local d = i.drive or {}
				local function b(id) local x = i.buffers[id] return x and x.amount or -1 end
				tnx.log("info", string.format("mi %s %s formed=%s temp=%.0f speed=%.2f iron=%g ingot=%g coal=%g tin=%g cr=%g", i.state, tostring(i.reason), tostring(i.formed),
					d.temperature or -1, i.speed or -1, b("base:iron_ore"), b("base:iron_ingot"), b("base:coal"), b("nordic_ores:raw_tin"), b("nordic_ores:crushed_iron")))
			elseif e.name == "tin" then
				local i = tnx.machines.info(a[1], a[2], a[3])
				tnx.log("info", string.format("tin raw=%g ingot=%g", i.buffers["nordic_ores:raw_tin"].amount, i.buffers["nordic_ores:tin_ingot"].amount))
			elseif e.name == "mb" then
				local s = tnx.multiblock.info(a[1], a[2], a[3])
				tnx.log("info", string.format("mb formed=%s volume=%s", tostring(s and s.formed), tostring(s and s.volume)))
			elseif e.name == "ins" then
				tnx.log("info", "ins " .. tostring(tnx.machines.insert(a[1], a[2], a[3], a[4], a[5])))
			elseif e.name == "take" then
				tnx.log("info", "take " .. tostring(tnx.machines.extract(a[1], a[2], a[3], a[4], a[5])))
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

	std::printf("1x1x1 boks formes, fart 1\n");
	build(e, X, Y, Z, 1, 1, 1);
	seconds(e, 3);
	std::string s = e.cmd("mb", { cx, cy, cz }, "mb ");
	CHECK_MSG(has(s, "formed=true volume=1"), s);
	s = mi();
	CHECK_MSG(has(s, "formed=true") && near(field(s, "speed"), 1.0, 0.01), s);

	std::printf("uten brensel: står kald\n");
	CHECK(has(ins("base:iron_ore", 4), "ins 4"));
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "no_fuel") && field(s, "temp") < 30 && field(s, "ingot") == 0, s);

	std::printf("med kull: varmes opp, 2 malm gir 3 barrer\n");
	CHECK(has(ins("base:coal", 4), "ins 4"));
	seconds(e, 8);
	s = mi();
	CHECK_MSG(has(s, "cold") && field(s, "temp") > 200, s);
	seconds(e, 90);
	s = mi();
	CHECK_MSG(field(s, "iron") == 0 && field(s, "ingot") == 6, s);

	std::printf("stokker er også brensel, andre ting nektes\n");
	CHECK(has(ins("base:oak_log", 2), "ins 2"));
	s = ins("base:stone", 2);
	CHECK_MSG(!has(s, "ins 2"), s); // not a buffer of the smelter

	std::printf("større boks (3x3x3 inni) gir fart 3, med glass i veggen\n");
	build(e, X, Y, Z, 3, 3, 3, true);
	seconds(e, 3);
	s = e.cmd("mb", { cx, cy, cz }, "mb ");
	CHECK_MSG(has(s, "formed=true volume=27"), s);
	s = mi();
	CHECK_MSG(near(field(s, "speed"), 3.0, 0.01), s);

	std::printf("hull i veggen: ikke formet, maskinen står\n");
	e.w.place(e.mm, X + 4, Y + 2, Z + 2, "base:air");
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "formed=false"), s);
	e.w.place(e.mm, X + 4, Y + 2, Z + 2, "nordic_smithing:smelter_bricks");
	seconds(e, 3);
	s = mi();
	CHECK_MSG(has(s, "formed=true"), s);

	std::printf("full utgang stopper smeltingen\n");
	CHECK(has(ins("base:coal", 8), "ins"));
	CHECK(has(ins("base:iron_ore", 32), "ins 32"));
	seconds(e, 400);
	s = mi();
	CHECK_MSG(field(s, "ingot") == 54 && field(s, "iron") == 0, s); // 6 + 32/2*3 = 54 (under 64), the box was rebuilt around the same controller
	CHECK(has(ins("base:iron_ore", 20), "ins 20"));
	seconds(e, 200);
	s = mi();
	CHECK_MSG(field(s, "ingot") <= 64 && field(s, "iron") > 0 && has(s, "output_full"), s);
	CHECK(has(e.cmd("take", { cx, cy, cz, "base:iron_ingot", "64" }, "take "), "take"));

	if (WITH_ORES) {
		std::printf("Nordic Ores: knust jern 1:1, rå tinn 2 gir 3\n");
		CHECK(has(ins("base:coal", 8), "ins"));
		CHECK(has(ins("nordic_ores:crushed_iron", 4), "ins 4"));
		CHECK(has(ins("nordic_ores:raw_tin", 4), "ins 4"));
		seconds(e, 300);
		s = mi();
		CHECK_MSG(field(s, "cr") == 0 && field(s, "tin") == 0, s);
		s = e.cmd("tin", { cx, cy, cz }, "tin ");
		CHECK_MSG(has(s, "ingot=6"), s);
		s = e.cmd("fluid", { "metal:tin" }, "fluid ");
		CHECK_MSG(has(s, "fluid true 1"), s); // made by Smithing; Nordic Ores does not register metal fluids yet
	}
	s = e.cmd("fluid", { "metal:iron" }, "fluid ");
	CHECK_MSG(has(s, "fluid true"), s);
	s = e.cmd("nbuf", { cx, cy, cz }, "nbuf ");
	std::printf("  %s (høyst 64)\n", s.c_str());
	CHECK_MSG(field(" " + s.substr(5), "") <= 64 || std::atoi(s.c_str() + 5) <= 64, s);

	if (failures) {
		std::printf("smelter_test: %d feil\n", failures);
		return 1;
	}
	std::printf("smelter_test: alt ok\n");
	return 0;
}
