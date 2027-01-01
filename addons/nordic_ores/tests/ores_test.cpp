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
		tnx.register_block({ id = "ores_test:supply", shape = "cube" })
		tnx.register_block({ id = "ores_test:pipe", shape = "cube" })
		tnx.register_block({ id = "ores_test:drum", shape = "cube" })
		tnx.register_grid_node({ block = "ores_test:supply", resource = "tnx:power", role = "source", voltage = 22000, rate = 250000 })
		tnx.register_grid_node({ block = "ores_test:pipe", resource = "tnx:fluid", role = "conductor", rate = 4 })
		tnx.register_grid_node({ block = "ores_test:drum", resource = "tnx:fluid", role = "storage", rate = 4, capacity = 20 })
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
			elseif e.name == "ains" then
				tnx.log("info", "ains " .. tostring(tnx.machines.insert(32, 31, 10, e.args[1], tonumber(e.args[2]))))
			elseif e.name == "count" then
				local c = tnx.transport.contents(tonumber(e.args[1]), tonumber(e.args[2]), tonumber(e.args[3]))
				tnx.log("info", "count " .. math.floor(c and c.items and c.items[e.args[4]] or 0))
			elseif e.name == "drain" then
				tnx.log("info", "drain " .. tostring(tnx.machines.extract(32, 31, 10, "metal:iron", 8)))
			elseif e.name == "put" then
				tnx.log("info", "put " .. tostring(tnx.transport.insert(tonumber(e.args[1]), tonumber(e.args[2]), tonumber(e.args[3]), e.args[4], tonumber(e.args[5]))))
			elseif e.name == "ai" then
				local i = tnx.machines.info(32, 31, 10)
				local function a(id) return i.buffers["metal:" .. id].amount end
				tnx.log("info", string.format("ai stainless=%g formed=%s state=%s reason=%s iron=%g copper=%g tin=%g bronze=%g steel=%g drum=%g", i.buffers["metal:stainless_steel"].amount * 9, tostring(i.formed), tostring(i.state), tostring(i.reason),
					a("iron"), a("copper"), a("tin"), a("bronze"), a("steel"), (tnx.transport.contents(34, 31, 16) or { total = -1 }).total))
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
// Every language key a window shows ("text", and the "name" argument of a row) must exist in the language file.
static void check_keys(const ModValue &v, const std::string &lang, std::vector<std::string> &missing) {
	for (const ModValue &x : v.items()) check_keys(x, lang, missing);
	for (const auto &kv : v.entries()) {
		const std::string &t = kv.second.as_string();
		if ((kv.first == "text" || kv.first == "name") && t.rfind("nordic_ores", 0) == 0 && lang.find("\"" + t + "\":") == std::string::npos) missing.push_back(t);
		check_keys(kv.second, lang, missing);
	}
}

static void seconds(FEnv &e, double s) {
	for (int i = 0; i < int(s * 10 + 0.5); i++) e.mm.tick(TICK_STEP);
	for (const std::string &l : take_log(e.mm)) CHECK_MSG(l.find("error in") == std::string::npos, l);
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
	{ // two recipes with the same ingredients: the grid only ever gives the first
		ModValue v;
		std::string perr, dup;
		CHECK_MSG(parse_json(slurp(ROOT + "/addons/nordic_ores/src/recipes.json"), v, perr), perr);
		const ModValue *list = v.find("recipes") ? v.find("recipes") : &v;
		std::map<std::string, std::string> seen;
		for (const ModValue &r : list->items()) {
			const std::string type = r.find("type") ? r.find("type")->as_string() : "";
			std::vector<std::string> parts;
			if (const ModValue *in = r.find("ingredients"); in && type == "shapeless")
				for (const ModValue &x : in->items()) // "id" or { item, count }
					parts.push_back(x.find("item") ? x.find("item")->as_string() + "*" + std::to_string(x.find("count") ? int(x.find("count")->as_number()) : 1) : x.as_string());
			if (parts.empty()) continue;
			std::sort(parts.begin(), parts.end());
			std::string key;
			for (const std::string &x : parts) key += x + " ";
			const std::string id = r.find("id")->as_string();
			if (seen.count(key)) dup += id + " = " + seen[key] + "; ";
			seen[key] = id;
		}
		CHECK_MSG(seen.size() > 5 && dup.empty(), "like oppskrifter: " + dup);
	}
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
	ModValue rain = ModValue::map(); // as the game publishes it: the precipitation is a name, not an amount
	rain.set("type", S("base:precipitation"));
	rain.set("precipitation", S("rain"));
	e.mm.set_weather_state(rain);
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

	std::printf("lysbueovn: 22 kV inntil kontrolleren, 9 malm + 1 grafitt = 1 m3, legering, ventil og barrer\n");
	// outer box x 30..34, y 30..33, z 10..14; the controller in the front face
	for (int y = 30; y <= 33; y++) for (int z = 10; z <= 14; z++) for (int x = 30; x <= 34; x++) {
		if ((y == 31 || y == 32) && x > 30 && x < 34 && z > 10 && z < 14) continue;
		std::string b = F;
		if (x == 32 && y == 31 && z == 10) b = "nordic_ores:arc_controller";
		if (y == 33 && z == 12 && x > 30 && x < 34) b = "nordic_ores:electrode_holder";
		e.w.place(e.mm, x, y, z, b);
	}
	seconds(e, 3);
	auto ains = [&](const char *id, const char *n) { return e.cmd("ains", { id, n }, "ains "); };
	auto ai = [&]() { return e.cmd("ai", {}, "ai "); };
	ains("nordic_ores:crushed_iron", "18");
	ains("nordic_ores:graphite", "40");
	seconds(e, 5);
	std::string a1 = ai();
	CHECK_MSG(a1.find("formed=true") != std::string::npos && a1.find("iron=0 ") != std::string::npos, "uten strøm: " + a1);
	e.w.place(e.mm, 32, 31, 9, "ores_test:supply");
	seconds(e, 20);
	a1 = ai();
	CHECK_MSG(a1.find("iron=2 ") != std::string::npos, a1);

	e.mm.set_players({ { 1, 32.5, 31.0, 8.5, 0 } });
	dispatch(e, "block_used", { { "player", I(1) }, { "block", S("nordic_ores:arc_controller") }, { "x", I(32) }, { "y", I(31) }, { "z", I(10) }, { "frame", I(0) }, { "item", S("") } });
	const std::string lang = slurp(ROOT + "/addons/nordic_ores/src/lang/nb.json");
	auto keys_ok = [&]() {
		std::vector<std::string> missing;
		int windows = 0;
		for (const ModAction &x : e.mm.take_actions())
			if (x.args.find("widgets")) windows++, check_keys(x.args, lang, missing);
		CHECK_MSG(windows > 0 && missing.empty(), "vinduet: " + std::to_string(windows) + (missing.empty() ? "" : " mangler " + missing[0]));
	};
	seconds(e, 1);
	keys_ok();
	auto program = [&](const char *p) { dispatch(e, "ui_changed", { { "player", I(1) }, { "window", S("arc_furnace") }, { "field", S("program") }, { "value", S(p) } }); };
	program("bronze");
	ains("nordic_ores:crushed_copper", "27");
	ains("nordic_ores:washed_tin", "9");
	seconds(e, 40);
	seconds(e, 40);
	a1 = ai();
	CHECK_MSG(a1.find("bronze=4 ") != std::string::npos && a1.find("copper=0 ") != std::string::npos, a1);
	program("steel");
	ains("base:coal", "8");
	seconds(e, 30);
	a1 = ai();
	CHECK_MSG(a1.find("steel=2 ") != std::string::npos && a1.find("iron=0 ") != std::string::npos, a1);

	program("pure");
	std::printf("støping: kran inntil uttaksventilen, barrestøpeform under\n");
	e.w.place(e.mm, 34, 31, 14, "nordic_ores:metal_outlet_valve");
	seconds(e, 2);
	e.w.place(e.mm, 35, 30, 14, "nordic_ores:ingot_mould_basin");
	e.w.place(e.mm, 35, 31, 14, "nordic_ores:metal_faucet");
	auto use = [&](int x, int y, int z, const char *block) { dispatch(e, "block_used", { { "player", I(1) }, { "block", S(block) }, { "x", I(x) }, { "y", I(y) }, { "z", I(z) }, { "frame", I(0) }, { "item", S("") } }); };
	auto given = [&](const char *item) {
		int64_t n = 0;
		for (const ModAction &x : e.mm.take_actions())
			if (x.type == ModAction::Type::Game && x.key == "give" && x.args.get_string("item") == item) n += x.args.get_int("count");
		return n;
	};
	dispatch(e, "ui_action", { { "player", I(1) }, { "window", S("arc_furnace") }, { "button", S("metals") }, { "row", S("iron") } });
	ains("nordic_ores:crushed_iron", "9");
	seconds(e, 8);
	keys_ok();
	use(35, 31, 14, "nordic_ores:metal_faucet");
	use(35, 30, 14, "nordic_ores:ingot_mould_basin");
	CHECK_MSG(given("base:iron_ingot") == 0, "barren er ikke kald ennå");
	seconds(e, 8);
	use(35, 30, 14, "nordic_ores:ingot_mould_basin");
	CHECK_MSG(given("base:iron_ingot") == 1, "barren fra formen / " + ai());
	// bronze has no bar without Nordic Smithing: the faucet pours nothing else in its place
	dispatch(e, "ui_action", { { "player", I(1) }, { "window", S("arc_furnace") }, { "button", S("metals") }, { "row", S("bronze") } });
	const std::string unpoured = ai();
	e.mm.take_actions();
	use(35, 31, 14, "nordic_ores:metal_faucet");
	seconds(e, 8);
	use(35, 30, 14, "nordic_ores:ingot_mould_basin");
	CHECK_MSG(given("base:iron_ingot") == 0 && ai() == unpoured, "bronse uten smia: " + unpoured + " -> " + ai());
	dispatch(e, "ui_action", { { "player", I(1) }, { "window", S("arc_furnace") }, { "button", S("metals") }, { "row", S("iron") } });

	std::printf("strømbrudd midt i eneste porsjon\n");
	const std::string iron = ai();
	ains("nordic_ores:crushed_iron", "9");
	seconds(e, 2);
	e.w.place(e.mm, 32, 31, 9, "base:air");
	seconds(e, 10);
	a1 = ai();
	CHECK_MSG(a1.find("state=unpowered") != std::string::npos, "strømbrudd: " + a1);
	e.w.place(e.mm, 32, 31, 9, "ores_test:supply");
	seconds(e, 10);
	a1 = ai();
	CHECK_MSG(a1.find("iron=1.88889") != std::string::npos, "etter strømbruddet (én bar er tappet): " + iron + " -> " + a1);

	std::printf("ventiler: ut til en tank, inn fra en tank\n");
	e.cmd("drain", {}, "drain ");
	e.w.place(e.mm, 34, 31, 15, "ores_test:pipe");
	e.w.place(e.mm, 34, 31, 16, "ores_test:drum");
	seconds(e, 20);
	a1 = ai();
	// one tank holds one metal: the bronze runs out, the steel stays
	CHECK_MSG(a1.find("bronze=0 ") != std::string::npos && a1.find("drum=4") != std::string::npos, "uttaksventilen: " + a1);
	e.w.place(e.mm, 30, 31, 14, "nordic_ores:metal_inlet_valve");
	e.w.place(e.mm, 30, 31, 15, "ores_test:pipe");
	e.w.place(e.mm, 30, 31, 16, "ores_test:drum");
	seconds(e, 3);
	e.cmd("put", { "30", "31", "16", "metal:tin", "2" }, "put ");
	seconds(e, 20);
	a1 = ai();
	CHECK_MSG(a1.find("tin=2 ") != std::string::npos, "inntaksventilen: " + a1);
	// the tank is full of bronze, so the outlet still holds 1 m3 of steel: tearing it down gives it back
	const std::string before = ai();
	dispatch(e, "before_block_change", { { "player", I(1) }, { "x", I(34) }, { "y", I(31) }, { "z", I(14) }, { "old", S("nordic_ores:metal_outlet_valve") }, { "new", S("base:air") } });
	a1 = ai();
	CHECK_MSG(before.find("steel=0 ") != std::string::npos ? a1.find("steel=1 ") != std::string::npos : a1 != before, "riving: " + before + " -> " + a1);

	for (const ModLogEntry &l : e.mm.take_log()) CHECK_MSG(!(l.level >= 2), l.text);
	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
