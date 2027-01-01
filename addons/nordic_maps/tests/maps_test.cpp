// Nordic Maps in the real mod engine (no Godot): loads base ids + the addon with two players, then checks the minimap, the big map, waypoints,
// the layers, what cheats and the options of the world open and close, and teleporting.
#include "grid_test_world.h"

struct TrainWorld : FakeWorld {
	int grids = 0;
	SubgridInfo train;
	std::vector<int> subgrids() override {
		std::vector<int> out;
		for (int i = 0; i < grids; i++) out.push_back(1001 + i);
		return out;
	}
	const SubgridInfo *subgrid(int frame) override {
		train.frame = frame;
		train.mod = "nordic_rails", train.tag = "nordic_rails:car";
		train.pose.x = 60, train.pose.y = 64, train.pose.z = 60 + frame - 1001;
		return &train;
	}
};

struct Game {
	ModManager mm;
	TrainWorld w;
	std::map<std::string, ModValue> hud, windows; // "<player>:<id>" -> the last one sent
	std::vector<ModAction> teleports;
	int messages = 0;
	double x2 = 40;
	int crowd = 0;

	static ModValue parse(const std::string &text) {
		ModValue v;
		std::string err;
		CHECK_MSG(parse_json(text, v, err), err);
		return v;
	}
	void rules(bool cheats, const std::string &options = "{}") {
		mm.set_world_rules(parse(std::string("{ \"cheats\": ") + (cheats ? "true" : "false") + " }"));
		mm.set_settings_values(ModValue::map(), parse("{ \"nordic_maps\": " + options + " }"));
	}
	void publish() {
		mm.set_players({ ModPlayer{ 1, 0, 64, 0, 0 }, ModPlayer{ 2, x2, 64, 10, 0 } });
		std::string herd; // a crowd listed before the near cow
		for (int i = 0; i < crowd; i++) herd += "{ \"uid\": " + std::to_string(100 + i) + ", \"id\": \"base:cow\", \"x\": 30, \"y\": 64, \"z\": 30, \"frame\": 0 }, ";
		mm.set_game_state(parse(R"({ "players": { "1": { "name": "Ola", "yaw": 0 }, "2": { "name": "Kari", "yaw": 1.5707963 } },
			"mobs": [ )" + herd + R"({ "uid": 7, "id": "foe:troll", "x": 60, "y": 64, "z": 50, "frame": 0 }, { "uid": 5, "id": "base:cow", "x": 10, "y": 64, "z": 10, "frame": 0 }, { "uid": 6, "id": "base:cow", "x": 4000, "y": 64, "z": 10, "frame": 0 } ] })"));
	}
	void take() {
		for (const ModAction &a : mm.take_actions()) {
			if (getenv("DBG")) std::printf("  %s %s\n", a.key.c_str(), to_json(a.args).c_str());
			const std::string at = std::to_string(a.player) + ":" + a.args.get_string("id");
			if (a.key == "hud_set") hud[at] = a.args;
			if (a.key == "hud_remove") hud.erase(at);
			if (a.key == "ui_open") windows[at] = a.args;
			if (a.key == "ui_close") windows.erase(at);
			if (a.key == "ui_live") live = a.args;
			if (a.type == ModAction::Type::Teleport) teleports.push_back(a);
			messages += a.type == ModAction::Type::Message;
		}
		for (const ModLogEntry &e : mm.take_log())
			if (e.text.find("rror") != std::string::npos || e.text.find("attempt") != std::string::npos) CHECK_MSG(false, e.text);
	}
	ModValue live;
	void seconds(int s) {
		for (int i = 0; i < s * 10; i++) {
			publish();
			mm.tick(TICK_STEP);
			take();
		}
	}
	void key(int player) {
		publish();
		mm.dispatch("key_pressed", parse("{ \"player\": " + std::to_string(player) + ", \"key\": \"map\" }"));
		take();
	}
	bool answer(int player, const std::string &json) {
		std::string err;
		publish();
		const bool ok = mm.ui_answer(player, parse(json), err);
		if (!ok) std::printf("  svar avvist: %s\n", err.c_str());
		take();
		return ok;
	}
	const ModValue *widget(int player, const char *window, const std::string &id) { // nullptr when it is not there
		const auto it = windows.find(std::to_string(player) + ":nordic_maps:" + window);
		if (it == windows.end()) return nullptr;
		for (const ModValue &w : it->second.find("widgets")->items())
			if (w.get_string("id") == id) return &w;
		return nullptr;
	}
	static const ModValue *marker(const ModValue *map, const std::string &id) {
		const ModValue *list = map ? map->find("markers") : nullptr;
		if (list)
			for (const ModValue &m : list->items())
				if (m.get_string("id") == id) return &m;
		return nullptr;
	}
	const ModValue *on_map(int player, const std::string &id) { return marker(widget(player, "map", "map"), id); }
	const ModValue *on_minimap(int player, const std::string &id) {
		const auto it = hud.find(std::to_string(player) + ":nordic_maps:minimap");
		return it == hud.end() ? nullptr : marker(&it->second, id);
	}
};

int main(int argc, char **argv) {
	const std::string core = argc > 1 ? argv[1] : "../terranovix", repo = argc > 2 ? argv[2] : ".";
	const std::string src = repo + "/addons/nordic_maps/src/";
	Game g;
	ModPackage pkg;
	ModFiles base, maps;
	base.folder = "base";
	base.files.push_back({ "mod.json", R"({"id":"base","api":"1.0","main":"main.lua"})" });
	base.files.push_back({ "main.lua", "" });
	maps.folder = "nordic_maps";
	for (const char *f : { "mod.json", "main.lua", "rules.lua", "markers.lua", "window.lua" }) maps.files.push_back({ f, slurp(src + f) });
	pkg.mods = { base, maps };
	g.rules(false);
	g.mm.load(pkg);
	for (const std::string &l : take_log(g.mm)) std::printf("  %s\n", l.c_str());
	std::string err;
	g.mm.set_catalog(Game::parse(R"({ "mobs": [ { "id": "base:cow", "type": "passive" }, { "id": "foe:troll", "type": "hostile" } ] })")); // the game gives it
	g.publish();
	g.mm.start_world(1, &g.w);
	g.mm.on_client_added(1);
	g.mm.on_client_added(2);
	g.seconds(3);

	std::printf("minikart: på for alle, med dyr og spillere i nærheten\n");
	CHECK(g.hud.count("1:nordic_maps:minimap") && g.hud.count("2:nordic_maps:minimap"));
	CHECK(g.on_minimap(1, "player:2") && !g.on_minimap(1, "player:1"));
	CHECK(g.on_minimap(1, "mob:5") && !g.on_minimap(1, "mob:6"));

	std::printf("trangt på minikartet: kjøretøy først, så fiender, så det nærmeste\n");
	g.crowd = 60;
	g.w.grids = 2;
	g.seconds(2);
	CHECK(g.on_minimap(1, "player:2") && g.on_minimap(1, "grid:1001") && g.on_minimap(1, "grid:1002") && g.on_minimap(1, "mob:7") && g.on_minimap(1, "mob:5"));
	CHECK(g.hud["1:nordic_maps:minimap"].find("markers")->items().size() == 32);
	g.crowd = 0;
	g.w.grids = 0;
	g.seconds(2);

	std::printf("kartet: tåke, ingen «vis alt» og ingen teleport uten juks\n");
	g.key(1);
	const ModValue *map = g.widget(1, "map", "map");
	CHECK(map && map->get_bool("fog", false) && map->get_bool("terrain", false) && map->get_bool("press", false));
	const ModValue *kari = g.on_map(1, "player:2");
	CHECK(kari && kari->get_string("text") == "Kari" && std::fabs(kari->get_number("yaw") - 90) < 0.1);
	CHECK(g.on_map(1, "mob:5") && !g.on_map(1, "mob:6")); // the other one stands where nobody has been
	CHECK(g.widget(1, "side", "layer_players") && !g.widget(1, "side", "all") && !g.widget(1, "side", "teleport"));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "button": "map", "x": 20, "z": 30, "y": 65 })"));
	CHECK(g.widget(1, "side", "mark") && !g.widget(1, "side", "teleport"));

	std::printf("merker: høyreklikk, navn, farge, på minikartet, bare for den som eier dem\n");
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "button": "map", "x": 500, "z": 30, "y": 70, "right": true })"));
	const ModValue *list = g.widget(1, "side", "waypoints");
	CHECK(list && list->find("rows")->items().size() == 1 && g.widget(1, "side", "name"));
	const std::string id = list ? list->find("rows")->items()[0].get_string("id") : "0";
	CHECK(g.on_map(1, id));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "name", "values": { "name": "Hytta", "color": "#e0913a" } })"));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "color", "values": { "name": "Hytta", "color": "#4aa8ff" } })"));
	CHECK(g.on_map(1, id) && g.on_map(1, id)->get_string("text") == "Hytta" && g.on_map(1, id)->get_string("color") == "#4aa8ff");
	g.seconds(2);
	CHECK(g.on_minimap(1, id) && !g.on_minimap(2, id));
	g.key(2);
	CHECK(!g.on_map(2, id) && g.widget(2, "side", "waypoints")->find("rows")->items().empty());
	CHECK(g.windows.count("1:nordic_maps:side"));

	std::printf("lag: av og på, og nye markører uten nytt vindu\n");
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "layer_players", "values": { "layer_players": false } })"));
	CHECK(!g.on_map(1, "player:2") && g.on_map(2, "player:1") && !g.on_minimap(1, "player:2"));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "layer_players", "values": { "layer_players": true } })"));
	g.x2 = 60;
	g.live = ModValue();
	g.seconds(2);
	CHECK(g.live.is_map());
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "minimap", "values": { "minimap": false } })"));
	CHECK(!g.hud.count("1:nordic_maps:minimap") && g.hud.count("2:nordic_maps:minimap"));

	std::printf("vis alt landet: spillerens egen innstilling, uten juks, også på minikartet, og bare for den spilleren\n");
	const auto fog = [&](int player) { return g.hud[std::to_string(player) + ":nordic_maps:minimap"].get_bool("fog", false); };
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "changed": "minimap", "values": { "minimap": true } })"));
	CHECK(fog(1) && fog(2));
	g.mm.set_player_settings(1, Game::parse(R"({ "nordic_maps": { "all_land": true } })"));
	g.seconds(2);
	CHECK(!fog(1) && fog(2));
	g.key(1), g.key(1); // closed and opened again
	CHECK(g.widget(1, "map", "map") && !g.widget(1, "map", "map")->get_bool("fog", true) && g.on_map(1, "mob:6") && !g.widget(1, "side", "all") && !g.widget(1, "side", "teleport"));
	g.rules(false, R"({ "show_all": "cheats" })"); // a world from 0.1.0: as the default
	g.seconds(2);
	CHECK(!fog(1));
	g.rules(false, R"({ "show_all": "never" })"); // the world says no
	g.seconds(2);
	g.key(1), g.key(1);
	CHECK(fog(1) && g.widget(1, "map", "map") && g.widget(1, "map", "map")->get_bool("fog", false) && !g.on_map(1, "mob:6"));

	std::printf("juks på: teleport, og av igjen\n");
	g.rules(true);
	g.seconds(2);
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "button": "map", "x": 500, "z": 30, "y": 70 })"));
	CHECK(g.widget(1, "side", "teleport"));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "button": "teleport" })"));
	CHECK(g.teleports.size() == 1 && !g.windows.count("1:nordic_maps:map") && !g.windows.count("1:nordic_maps:side"));
	if (g.teleports.size() == 1) CHECK_MSG(std::fabs(g.teleports[0].x - 500.5) < 0.01 && std::fabs(g.teleports[0].y - 70.1) < 0.01, std::to_string(g.teleports[0].y));
	g.key(1);
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "button": "map", "x": 900, "z": 30 })"));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:side", "button": "teleport" })")); // the height is not known
	CHECK(g.teleports.size() == 1 && g.messages == 1);
	g.rules(false);
	g.seconds(2);
	CHECK(g.widget(1, "map", "map") && !g.widget(1, "side", "teleport"));

	std::printf("lukk det ene, og det andre følger med\n");
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "closed": true })"));
	CHECK(!g.windows.count("1:nordic_maps:side"));

	std::printf("serveren bestemmer: ingen spillere, ikke noe minikart, aldri vis alt, aldri teleport\n");
	g.rules(true, R"({ "show_players": false, "minimap": false, "show_all": "never", "teleport": "never" })");
	g.seconds(2);
	CHECK(!g.hud.count("2:nordic_maps:minimap"));
	g.key(1);
	CHECK(!g.on_map(1, "player:2") && !g.widget(1, "side", "layer_players") && !g.widget(1, "side", "minimap") && g.widget(1, "map", "map")->get_bool("fog", false));
	CHECK(g.answer(1, R"({ "window": "nordic_maps:map", "button": "map", "x": 20, "z": 30, "y": 65 })"));
	CHECK(!g.widget(1, "side", "teleport"));

	std::printf(failures ? "%d FEIL\n" : "maps_test: alt OK\n", failures);
	return failures ? 1 : 0;
}
