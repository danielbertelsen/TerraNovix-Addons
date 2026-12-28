// Nordic Ores storage blocks in the real mod engine (no Godot): data loads without warnings, blocks and tags exist, copper oxidises
// stage by stage only with open air, an axe scrapes one stage back, and the crusher runs from a shaft below its inlet.
#include "grid_test_world.h"

static std::string ROOT;

// The shared fake world refuses set_block; this one applies it at once (the real server does it in its next step).
struct TW : FakeWorld {
	bool set_block(const BlockPos &bp, const std::string &id) override {
		if (bp.frame != 0) return false;
		blocks[{ bp.x, bp.y, bp.z }] = id;
		return true;
	}
	bool fluid_info(const std::string &b, WorldFluidCell &out) override { // the server reads this from the block registry
		if (b != "base:water") return false;
		out.fluid = "tnx:water";
		out.family = b;
		out.level = FLUID_LEVELS;
		return true;
	}
};
struct FEnv {
	ModManager mm;
	TW w;
	std::vector<std::string> log;
	std::string cmd(const std::string &name, const std::vector<std::string> &args, const std::string &prefix) {
		ModValue a = ModValue::map();
		ModValue l = ModValue::list();
		for (const std::string &s : args) l.push(ModValue::string(s));
		a.set("name", ModValue::string(name));
		a.set("args", l);
		mm.dispatch("command", a);
		log = take_log(mm);
		return last_with(log, prefix);
	}
};


static ModFiles driver() {
	ModFiles d;
	d.folder = "ores_test";
	d.files.push_back({ "mod.json", R"({"id":"ores_test","api":"1.168","main":"main.lua","depends":["nordic_ores"],"permissions":["world.edit","players.items"]})" });
	d.files.push_back({ "main.lua", R"(
		tnx.on("command", function(e)
			if e.name == "ex" then
				tnx.log("info", "ex " .. e.args[1] .. " " .. tostring(tnx.items.exists(e.args[1])))
			elseif e.name == "bx" then
				tnx.log("info", "bx " .. e.args[1] .. " " .. tostring(tnx.world.block_exists(e.args[1])))
			elseif e.name == "tag" then
				tnx.log("info", "tag " .. tostring(tnx.world.has_tag(e.args[1], e.args[2])))
			elseif e.name == "ins" then
				tnx.log("info", "ins " .. tostring(tnx.machines.insert(10, 30, 10, e.args[1], 4)))
			elseif e.name == "wins" then
				tnx.log("info", "wins " .. tostring(tnx.machines.insert(20, 30, 10, e.args[1], 8)))
			elseif e.name == "wi" then
				local i = tnx.machines.info(20, 30, 10)
				local b = i.buffers
				tnx.log("info", "wi formed=" .. tostring(i.formed) .. " state=" .. tostring(i.state) .. " washed=" .. math.floor(b["nordic_ores:washed_iron"].amount) .. " water=" .. b["tnx:water"].amount)
			elseif e.name == "mi" then
				local i = tnx.machines.info(10, 30, 10)
				local out = 0
				for id, b in pairs(i.buffers) do if id:find("crushed") then out = out + b.amount end end
				tnx.log("info", "mi formed=" .. tostring(i.formed) .. " state=" .. tostring(i.state) .. " crushed=" .. math.floor(out))
			end
		end)
	)" });
	return d;
}

static bool yes(FEnv &e, const char *cmd, const std::string &id) {
	return e.cmd(cmd, { id }, std::string(cmd) + " ").find("true") != std::string::npos;
}
static void seconds(FEnv &e, double s) {
	for (int i = 0; i < int(s * 10 + 0.5); i++) e.mm.tick(TICK_STEP);
	take_log(e.mm);
}
static std::string at(FEnv &e, int x, int y, int z) {
	const auto it = e.w.blocks.find({ x, y, z });
	return it == e.w.blocks.end() ? "air" : it->second;
}
static void dispatch(FEnv &e, const char *ev, const std::vector<std::pair<std::string, ModValue>> &fields) {
	ModValue a = ModValue::map();
	for (const auto &f : fields) a.set(f.first, f.second);
	e.mm.dispatch(ev, a);
}
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int i) { return ModValue::integer(i); }

int main(int argc, char **argv) {
	if (argc < 3) { std::printf("bruk: ores_test <terranovix-checkout> <addon-repo>\n"); return 2; }
	ROOT = argv[2];
	std::printf("== ores_test ==\n");
	FEnv e;
	ModPackage pkg;
	std::string err;
	{
		ModValue v;
		std::string perr;
		CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/blocks.json"), v, perr), perr);
		std::vector<std::string> ids = { "base:air" };
		if (const ModValue *bl = v.find("blocks"))
			for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
		e.mm.set_base_blocks(ids);
	}
	CHECK_MSG(pkg.add_directory(ROOT + "/addons/nordic_ores/src", err), err);
	for (auto &m : pkg.mods) if (m.folder == "src") m.folder = "nordic_ores";
	pkg.mods.push_back(driver());
	e.mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : e.mm.mods()) if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	CHECK_MSG(load_err.empty(), load_err);
	if (!load_err.empty()) return 1;
	for (const ModLogEntry &l : e.mm.take_log()) {
		if (l.level >= 1 && l.mod == "nordic_ores") std::printf("logg [%s] %s\n", l.mod.c_str(), l.text.c_str());
		CHECK_MSG(!(l.level >= 1 && l.mod == "nordic_ores"), l.text);
	}
	e.mm.start_world(1, &e.w);
	take_log(e.mm);

	std::printf("data: blokker og merkelapper\n");
	for (const char *b : { "iron_block", "tin_block", "chromium_block", "raw_iron_block", "raw_platinum_block", "coal_block", "sulfur_block", "quartz_block",
	                       "diamond_block", "fluorite_block", "quartz_bricks", "copper_block", "copper_block_exposed", "copper_block_weathered", "copper_block_oxidized" })
		CHECK_MSG(yes(e, "bx", std::string("nordic_ores:") + b), b);
	CHECK(e.cmd("tag", { "nordic_ores:tin_block", "#nordic_ores:storage_blocks" }, "tag ").find("true") != std::string::npos);
	CHECK(e.cmd("tag", { "nordic_ores:copper_block_oxidized", "#nordic_ores:metal_blocks" }, "tag ").find("true") == std::string::npos);
	CHECK(e.cmd("tag", { "nordic_ores:copper_block", "#nordic_ores:metal_blocks" }, "tag ").find("true") != std::string::npos);

	std::printf("oksidasjon: trinn for trinn, bare med fri luft\n");
	e.w.place(e.mm, 0, 20, 0, "nordic_ores:copper_block");
	auto update = [&](int x, int y, int z, const std::string &b) {
		dispatch(e, "block_update", { { "x", I(x) }, { "y", I(y) }, { "z", I(z) }, { "frame", I(0) }, { "block", S(b) }, { "dt", ModValue::number(1e6) }, { "reason", S("wake") } });
		seconds(e, 0.5);
	};
	update(0, 20, 0, "nordic_ores:copper_block");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_ores:copper_block_exposed", at(e, 0, 20, 0));
	update(0, 20, 0, "nordic_ores:copper_block_exposed");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_ores:copper_block_weathered", at(e, 0, 20, 0));
	update(0, 20, 0, "nordic_ores:copper_block_weathered");
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_ores:copper_block_oxidized", at(e, 0, 20, 0));
	update(0, 20, 0, "nordic_ores:copper_block_oxidized");
	CHECK(at(e, 0, 20, 0) == "nordic_ores:copper_block_oxidized");
	// walled in on all sides: no air, no change
	for (int dx = -1; dx <= 1; dx++) for (int dy = -1; dy <= 1; dy++) for (int dz = -1; dz <= 1; dz++)
		e.w.place(e.mm, 50 + dx, 20 + dy, 50 + dz, "base:stone");
	e.w.place(e.mm, 50, 20, 50, "nordic_ores:copper_block");
	update(50, 20, 50, "nordic_ores:copper_block");
	CHECK_MSG(at(e, 50, 20, 50) == "nordic_ores:copper_block", "innestengt: " + at(e, 50, 20, 50));

	std::printf("øks: skraper ett trinn tilbake\n");
	dispatch(e, "item_used", { { "player", I(1) }, { "item", S("base:iron_axe") }, { "count", I(1) }, { "has_target", ModValue::boolean(true) }, { "x", I(0) }, { "y", I(20) }, { "z", I(0) } });
	seconds(e, 0.5);
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_ores:copper_block_weathered", at(e, 0, 20, 0));
	dispatch(e, "item_used", { { "player", I(1) }, { "item", S("base:iron_pickaxe") }, { "count", I(1) }, { "has_target", ModValue::boolean(true) }, { "x", I(0) }, { "y", I(20) }, { "z", I(0) } });
	seconds(e, 0.5);
	CHECK_MSG(at(e, 0, 20, 0) == "nordic_ores:copper_block_weathered", "hakke skraper ikke");

	std::printf("knuser: formes og knuser med motor under akselinntaket\n");
	const std::string F = "nordic_ores:machine_frame";
	for (int y = 29; y <= 31; y++) for (int z = 10; z <= 12; z++) for (int x = 9; x <= 11; x++) {
		std::string b = F;
		if (x == 10 && y == 29 && z == 10) b = "nordic_ores:crusher_shaft_inlet";
		if (x == 10 && y == 30 && z == 10) b = "nordic_ores:crusher_controller";
		e.w.place(e.mm, x, y, z, b);
	}
	e.w.place(e.mm, 10, 28, 10, "nordic_ores:creative_motor");
	seconds(e, 3);
	const std::string ins = e.cmd("ins", { "base:iron_ore" }, "ins ");
	seconds(e, 30);
	const std::string mi = e.cmd("mi", {}, "mi ");
	CHECK_MSG(mi.find("formed=true") != std::string::npos && mi.find("crushed=0") == std::string::npos, ins + " / " + mi);

	std::printf("vaskeri: vann inntil inntaket, 2 knuste + 0,25 m3 -> 3 rensede\n");
	for (int y = 29; y <= 31; y++) for (int z = 10; z <= 12; z++) for (int x = 19; x <= 21; x++) {
		std::string b = F;
		if (x == 20 && y == 29 && z == 10) b = "nordic_ores:crusher_shaft_inlet";
		if (x == 20 && y == 30 && z == 10) b = "nordic_ores:washer_controller";
		if (x == 21 && y == 30 && z == 11) b = "nordic_ores:water_inlet_hatch";
		if (x == 20 && y == 31 && z == 11) continue; // the open basin
		e.w.place(e.mm, x, y, z, b);
	}
	e.w.place(e.mm, 20, 28, 10, "nordic_ores:creative_motor");
	seconds(e, 3);
	const std::string wins = e.cmd("wins", { "nordic_ores:crushed_iron" }, "wins ");
	seconds(e, 10);
	const std::string dry = e.cmd("wi", {}, "wi ");
	CHECK_MSG(dry.find("formed=true") != std::string::npos && dry.find("washed=0") != std::string::npos, wins + " / " + dry);
	e.w.place(e.mm, 22, 30, 11, "base:water");
	seconds(e, 40);
	const std::string wet = e.cmd("wi", {}, "wi ");
	CHECK_MSG(wet.find("washed=12 ") != std::string::npos, wet);

	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2), l.text);
	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
