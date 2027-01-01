// Nordic Building Blocks i den ekte modmotoren (uten Godot): lasting uten advarsler og at øks mot stokk gir avbarket stokk.
// Materialvariantene (falluke, avbarket stokk ...) lages av spillets GDScript og testes i bb_godot_test.gd; her får motoren
// de ferdige id-ene som «basblokker» så Lua kan se dem.
#include "grid_test_world.h"

struct TW : FakeWorld {
	bool set_block(const BlockPos &bp, const std::string &id) override {
		if (bp.frame != 0) return false;
		blocks[{ bp.x, bp.y, bp.z }] = id;
		return true;
	}
};
static ModValue S(const std::string &s) { return ModValue::string(s); }
static ModValue I(int i) { return ModValue::integer(i); }

int main(int argc, char **argv) {
	if (argc < 3) { std::printf("bruk: bb_test <terranovix-checkout> <addon-repo>\n"); return 2; }
	std::printf("== bb_test ==\n");
	ModManager mm;
	TW w;
	ModPackage pkg;
	std::string err;
	ModValue v;
	std::string perr;
	CHECK_MSG(parse_json(slurp(std::string(argv[1]) + "/game/mods/base/blocks.json"), v, perr), perr);
	std::vector<std::string> ids = { "base:air", "nordic_building_blocks:stripped_log_oak", "nordic_building_blocks:sign_oak_rn" };
	if (const ModValue *bl = v.find("blocks"))
		for (const ModValue &b : bl->items()) ids.push_back(b.get_string("id"));
	mm.set_base_blocks(ids);
	CHECK_MSG(pkg.add_directory(std::string(argv[2]) + "/addons/nordic_building_blocks/src", err), err);
	for (auto &m : pkg.mods) if (m.folder == "src") m.folder = "nordic_building_blocks";
	mm.load(pkg);
	std::string load_err;
	for (const ModInfo &i : mm.mods()) if (i.state != ModInfo::State::Loaded) load_err += i.id + ": " + i.error + "\n";
	CHECK_MSG(load_err.empty(), load_err);
	if (!load_err.empty()) return 1;
	for (const ModLogEntry &l : mm.take_log()) {
		if (l.level >= 1) std::printf("logg [%s] %s\n", l.mod.c_str(), l.text.c_str());
		CHECK_MSG(l.level < 1, l.text);
	}
	mm.start_world(1, &w);
	take_log(mm);
	auto use = [&](const std::string &item, int x, int y, int z) {
		ModValue a = ModValue::map();
		a.set("player", I(1)); a.set("item", S(item)); a.set("count", I(1)); a.set("has_target", ModValue::boolean(true));
		a.set("x", I(x)); a.set("y", I(y)); a.set("z", I(z));
		mm.dispatch("item_used", a);
		for (int i = 0; i < 5; i++) mm.tick(TICK_STEP);
		take_log(mm);
	};
	auto at = [&](int x, int y, int z) { auto it = w.blocks.find({ x, y, z }); return it == w.blocks.end() ? std::string("air") : it->second; };
	std::printf("avbarking: øks mot stokk\n");
	w.place(mm, 0, 20, 0, "base:oak_log");
	w.place(mm, 2, 20, 0, "base:oak_log");
	w.place(mm, 4, 20, 0, "base:stone");
	use("base:iron_axe", 0, 20, 0);
	CHECK_MSG(at(0, 20, 0) == "nordic_building_blocks:stripped_log_oak", at(0, 20, 0));
	use("base:iron_pickaxe", 2, 20, 0);
	CHECK_MSG(at(2, 20, 0) == "base:oak_log", "hakke gjør ingenting: " + at(2, 20, 0));
	use("base:iron_axe", 4, 20, 0);
	CHECK_MSG(at(4, 20, 0) == "base:stone", "øks mot stein gjør ingenting");
	use("base:iron_axe", 0, 20, 0); // allerede avbarket: ingen ny endring
	CHECK(at(0, 20, 0) == "nordic_building_blocks:stripped_log_oak");
	std::printf("karmvindu: kvist og halvblokk beholder retningen\n");
	mm.set_players({ ModPlayer{ 1, 0, 20, 0 } });
	ModValue counts = ModValue::map(), me = ModValue::map(), players = ModValue::map(), state = ModValue::map();
	counts.set("base:stick", I(9)); counts.set("base:spruce_planks_slab", I(9));
	me.set("counts", counts); players.set("1", me); state.set("players", players);
	mm.set_game_state(state);
	auto upgrade = [&](const std::string &item, int x) {
		ModValue a = ModValue::map();
		a.set("player", I(1)); a.set("item", S(item)); a.set("count", I(9)); a.set("has_target", ModValue::boolean(true));
		a.set("x", I(x)); a.set("y", I(20)); a.set("z", I(3)); a.set("frame", I(0));
		std::string reason;
		mm.before_event("before_item_use", a, reason);
		for (int i = 0; i < 40; i++) mm.tick(TICK_STEP); // the addon waits 0.6 s between two upgrades
		take_log(mm);
	};
	const std::string win = "nordic_building_blocks:framed_window";
	int wx = 0;
	for (const std::string turn : { "", "_rw", "_rn", "_re" }) {
		w.place(mm, wx, 20, 3, win + turn);
		upgrade("base:stick", wx);
		CHECK_MSG(at(wx, 20, 3) == win + "_muntins" + turn, at(wx, 20, 3));
		upgrade("base:spruce_planks_slab", wx);
		CHECK_MSG(at(wx, 20, 3) == win + "_complete" + turn, at(wx, 20, 3));
		wx += 2;
		w.place(mm, wx, 20, 3, win + turn);
		upgrade("base:spruce_planks_slab", wx);
		CHECK_MSG(at(wx, 20, 3) == win + "_sill" + turn, at(wx, 20, 3));
		upgrade("base:stick", wx);
		CHECK_MSG(at(wx, 20, 3) == win + "_complete" + turn, at(wx, 20, 3));
		wx += 2;
	}
	std::printf("skilt, maleri og ramme (punkt 808)\n");
	std::string fx; // det siste spillet fikk om skjermer
	const auto screens = [&]() {
		std::string out;
		for (const ModAction &a : mm.take_actions())
			if (a.type == ModAction::Type::Ui && a.key.rfind("fx_", 0) == 0) out += a.key + " " + a.args.get_string("id") + " " + (a.args.find("def") ? to_json(*a.args.find("def")) : std::string()) + "\n";
		return out;
	};
	const auto event = [&](const char *name, const std::string &block, int x, std::initializer_list<std::pair<const char *, ModValue>> more = {}) {
		ModValue a = ModValue::map();
		a.set("player", I(1)); a.set("block", S(block)); a.set("x", I(x)); a.set("y", I(20)); a.set("z", I(6));
		for (const auto &kv : more) a.set(kv.first, kv.second);
		mm.dispatch(name, a);
		mm.tick(TICK_STEP);
		for (const ModLogEntry &l : mm.take_log()) std::printf("  log %s\n", l.text.c_str());
		return screens();
	};
	const std::string M = "nordic_building_blocks:";
	screens();
	w.place(mm, 0, 20, 6, M + "painting");
	fx = event("block_used", M + "painting", 0);
	CHECK_MSG(fx.find("painting_") != std::string::npos, "maleriet vises: " + fx);
	ModValue slots = ModValue::list(), stick = ModValue::map(), hand = ModValue::map(), all = ModValue::map(), inv = ModValue::map();
	stick.set("item", S("base:stick")); stick.set("count", I(3)); slots.push(stick);
	hand.set("selected", I(1)); hand.set("slots", slots); all.set("1", hand); inv.set("players", all);
	mm.set_game_state(inv);
	w.place(mm, 2, 20, 6, M + "item_frame");
	fx = event("block_used", M + "item_frame", 2);
	CHECK_MSG(fx.find("base:stick") != std::string::npos, "ramma viser gjenstanden: " + fx);
	fx = event("block_used", M + "item_frame", 2);
	CHECK_MSG(fx.find("fx_remove") != std::string::npos, "et klikk til tar den ut: " + fx);
	w.place(mm, 4, 20, 6, M + "sign_oak_rn");
	event("block_used", M + "sign_oak_rn", 4);
	ModValue values = ModValue::map();
	values.set("text", S("Velkommen")); values.set("color", S("red"));
	fx = event("ui_action", "", 4, { { "window", S("sign") }, { "button", S("ok") }, { "values", values } });
	CHECK_MSG(fx.find("Velkommen") != std::string::npos && fx.find("north") != std::string::npos, "skiltet viser teksten: " + fx);

	std::printf("%s\n", failures == 0 ? "OK" : "FEIL");
	return failures == 0 ? 0 : 1;
}
