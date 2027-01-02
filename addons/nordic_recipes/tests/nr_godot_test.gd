extends SceneTree
## Nordic Recipes i en ekte verden: panelet åpnes når spilleren kommer inn, tasten skjuler og viser det, og et
## klikk i lista når frem til addonen.
## Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout>
var failures := 0
var host


func _initialize() -> void:
	process_frame.connect(_main, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


## Handlingene addonen har sendt siden sist, av typen `type` for vinduet «items».
func _took(type: String) -> Array:
	return host.take_actions().filter(func(a) -> bool: return String(a.get("type", "")) == type and String(a.get("id", "")) == "nordic_recipes:items")


var _opened: Array = []


## Oppskriftene i panelet slik addonen sist åpnet det (tom hvis det ikke ble åpnet siden sist).
func _recipes() -> Array:
	_opened = host.take_actions().filter(func(a) -> bool: return String(a.get("type", "")) == "ui_open" and String(a.get("id", "")) == "nordic_recipes:recipes")
	if _opened.is_empty():
		return []
	return _opened.back()["widgets"].filter(func(w) -> bool: return w["type"] == "recipe")


## Det «Låst: krever …»-linjene i panelet nevner.
func _needs() -> Array:
	return _opened.back()["widgets"].filter(func(w) -> bool: return w.get("text") == "nordic_recipes.locked_needs").map(func(w): return w["args"]["what"])


func _main() -> void:
	var world = ClassDB.instantiate("VoxelWorld")
	root.add_child(world)
	world.seed = 7
	world.view_distance = 2
	var ids := {}
	var bi = load("res://tools/tnx_test_support.gd").setup_base(world, ids)
	host = ClassDB.instantiate("ModHost")
	var info: Dictionary = host.load_mods(PackedStringArray([OS.get_cmdline_user_args()[0]]), PackedStringArray(), PackedStringArray(ids.keys()))
	check("lastes uten feil: %s" % str(info), info.get("errors", []).size() == 0 and int(info.get("failed", 1)) == 0 and int(info.get("loaded", 0)) == 2)
	load("res://scripts/mod_blocks.gd").register(host, bi, world)
	var items = load("res://scripts/items.gd").load_base()
	items.add_blocks(bi) # blokkene er gjenstander også (kista, plankene)
	var book = load("res://scripts/recipes.gd").load_base(items)
	book.stations = load("res://scripts/stations.gd").load_base()
	book.add_mod_data(host.get_data()) # låsene fra tests/nr_lock
	host.set_recipe_book(book.to_book()) # basens oppskrifter, som i spillet
	var cat: Dictionary = load("res://scripts/game_catalog.gd").build(items, bi, null)
	cat["blocks"].append({ "id": "test:ore", "mod": "test", "tags": [], "tool": "pickaxe", "tier": 3, "drops": [{ "item": "base:coal", "chance": 0.5, "min": 1, "max": 3 }] })
	for i in 5000:
		cat["items"].append({ "id": "aa:filler_%04d" % i, "mod": "aa", "block": false, "stack": 64, "category": "", "tags": [], "disabled": false })
	cat["mobs"] = [{ "id": "base:cow", "mod": "base", "type": "passive", "tags": [], "disabled": false, "drops": [{ "item": "base:leather", "chance": 1.0, "min": 1, "max": 2 }] }]
	cat["items"] = cat["items"].filter(func(it): return it["id"] != "base:birch_planks") # en avslått gjenstand står ikke i lista, og skal aldri vises
	host.set_catalog(cat) # listene over alt som finnes, som i spillet, pluss en malm og et dyr som slipper noe
	book.lock_tech(host.tech_locks()) # aldrene i tech-treet, som game_catalog.gd
	host.set_recipe_book(book.to_book())
	world.set_mod_host(host)
	world.host = true
	world.start()
	world.viewer_position = Vector3(40, 72, 40)
	for i in 30:
		await process_frame
	var opened := _took("ui_open")
	check("panelet åpnes når spilleren kommer inn", opened.size() == 1)
	if opened.size() == 1:
		var def: Dictionary = opened[0]
		var w: Dictionary = def["widgets"][0]
		check("det er et sidepanel til høyre med en katalog som fyller høyden", def.get("dock") == true and def.get("side") == "right" and w["type"] == "catalog" and int(w["rows"]) == 0 and int(w["cell"]) == 32)
	check("tasten skjuler panelet", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_close").size() == 1)
	check("og viser det igjen", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_open").size() == 1)
	check("krysset skjuler panelet", host.ui_answer(1, { "window": "nordic_recipes:items", "button": "", "values": {} }))
	check("og tasten viser det igjen", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_open").size() == 1)
	# 0.6: låste oppskrifter (tests/nr_lock låser kista og glasset).
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:chest" })
	check("en låst oppskrift sier hva den krever", _recipes().size() >= 1 and _needs() == ["mod.nr_lock.carpentry"])
	check("og har ikke Legg inn", not _opened.back()["widgets"].any(func(w): return w["id"] == "p1"))
	check("Shift-klikk legger ikke inn en låst oppskrift", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "r1", "item": "base:chest", "shift": true, "right": false, "values": {} }) and not host.take_actions().any(func(a): return a.get("type") == "ui_fill_recipe"))
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:glass" })
	check("ovnen også, med id-en når opplåsingen ikke er registrert", _recipes().size() >= 1 and _needs() == ["nr_lock:not_registered"])
	# 0.8: låst av en alder i tech-treet
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:iron_pickaxe" })
	check("en ting i en alder viser navnet på alderen", _recipes().size() >= 1 and _needs() == ["mod.tnx.iron_age"])
	host.ui_answer(1, { "key": "nr_lock:unlock" })
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:chest" })
	check("etter opplåsingen er linja borte", _recipes().size() >= 1 and _needs().is_empty())
	host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "", "values": {} }) # lukk: spillet åpner ikke et likt vindu på nytt
	# 0.2: oppskriftene i panelet til venstre.
	host.take_actions()
	check("R over en gjenstand godtas", host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:chest" }))
	var shown := _recipes()
	check("kista vises slik benken viser den: %s" % str(shown.map(func(w): return [w["layout"], w["inputs"].size(), w.get("station", "")])),
		shown.size() >= 1 and shown[0]["layout"] == "grid" and shown[0]["inputs"].size() == 9 and shown[0]["inputs"][4]["item"] == "" and shown[0]["outputs"][0]["item"] == "base:chest" and shown[0].get("station", "") == "base:crafting_table")
	check("panelet er lite og inntil inventaret", _opened.back().get("dock") == true and _opened.back().get("fit") == true and int(_opened.back()["width"]) == 340)
	check("to oppskrifter per side", shown.size() <= 2)
	check("en merkelapp har gjenstandene den står for", shown.size() >= 1 and shown[0]["inputs"][0]["item"] == "#base:planks" and shown[0]["inputs"][0]["items"].size() >= 2)
	check("en avslått gjenstand er ikke blant valgene i merkelappen", shown.size() >= 1 and not "base:birch_planks" in shown[0]["inputs"][0]["items"] and "base:oak_planks" in shown[0]["inputs"][0]["items"])
	check("et klikk på plankene går videre til plankene", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "r1", "item": "base:oak_planks", "values": {} }) and _recipes().any(func(w): return w["outputs"][0]["item"] == "base:oak_planks"))
	check("U viser det sand brukes i (glass i ovnen)", host.ui_answer(1, { "key": "nordic_recipes:uses", "item": "base:sand" }) and _recipes().any(func(w): return w["layout"] == "furnace" and w["outputs"][0]["item"] == "base:glass"))
	check("uten spiller i kreativ viser et klikk i lista oppskriftene", host.ui_answer(1, { "window": "nordic_recipes:items", "button": "items", "item": "base:chest", "right": false, "shift": false, "values": {} }) and _recipes().size() >= 1)
	check("knappen «Brukes i» bytter visning", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "uses", "values": {} }) and _recipes().size() >= 0 and _opened.size() == 1)
	# 0.4: alt fra arbeidsbenken i 3 x 3, også uten fast mønster (planker av en stokk).
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:oak_planks" })
	var planks := _recipes()
	check("en oppskrift uten fast mønster står i 3 x 3 med merket", planks.size() >= 1 and planks[0]["inputs"].size() == 9 and int(planks[0]["columns"]) == 3 and planks[0]["inputs"][0]["item"] != "" and planks[0]["inputs"][1]["item"] == "" and _opened.back()["widgets"].any(func(w): return w.get("text") == "nordic_recipes.shapeless"))
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:chest" })
	check("valgene er der også med over 5000 gjenstander i spillet", _recipes()[0]["inputs"][0]["items"].size() >= 2)
	# 0.3: drops, favoritter og legg inn.
	check("R over kull viser malmen som slipper det", host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:coal" }) and _recipes().any(func(w): return w["inputs"][0]["item"] == "test:ore" and w["outputs"][0]["item"] == "base:coal" and is_equal_approx(w["outputs"][0]["chance"], 0.5)))
	check("drops fra malmen sier hvilket verktøy den krever", _opened.back()["widgets"].any(func(w): return w.get("text") == "nordic_recipes.needs_level" and w["args"]["tool"] == "tool.pickaxe" and w["args"]["level"] == "nordic_recipes.level_iron"))
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:stone" })
	check("en blokk som krever verktøy, sier det øverst", _recipes().size() >= 0 and _opened.back()["widgets"].any(func(w): return w.get("text") == "nordic_recipes.needs_tool" and w["args"]["tool"] == "tool.pickaxe"))
	check("Tilbake går til kullet igjen", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "back", "values": {} }) and _recipes().any(func(w): return w["outputs"][0]["item"] == "base:coal"))
	check("R over lær viser dyret som slipper det", host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:leather" }) and _recipes().any(func(w): return String(w["inputs"][0]["item"]).begins_with("base:cow")))
	host.ui_answer(1, { "key": "nordic_recipes:recipe", "item": "base:chest" })
	var chest: Array = _opened.back()["widgets"] if _recipes().size() > 0 else []
	check("kista har knappene Lagre og Legg inn", chest.any(func(w): return w["id"] == "f1" and w["text"] == "nordic_recipes.favorite_add") and chest.any(func(w): return w["id"] == "p1"))
	check("Lagre gjør oppskriften til favoritt", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "f1", "values": {} }) and _recipes().size() >= 1 and _opened.back()["widgets"].any(func(w): return w["id"] == "f1" and w["text"] == "nordic_recipes.favorite_remove"))
	host.ui_answer(1, { "key": "nordic_recipes:uses", "item": "base:sand" })
	check("Favoritter viser kista igjen", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "favorites", "values": {} }) and _recipes().size() == 1 and _opened.back()["widgets"].filter(func(w): return w["type"] == "recipe")[0]["outputs"][0]["item"] == "base:chest")
	host.take_actions()
	check("Shift-klikk på en plass ber spillet legge inn oppskriften", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "r1", "item": "base:chest", "shift": true, "right": false, "values": {} }) and host.take_actions().any(func(a): return a.get("type") == "ui_fill_recipe" and a.get("id") == "base:chest"))
	check("Legg inn gjør det samme", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "p1", "values": {} }) and host.take_actions().any(func(a): return a.get("type") == "ui_fill_recipe"))
	check("Fjern tar favoritten bort", host.ui_answer(1, { "window": "nordic_recipes:recipes", "button": "f1", "values": {} }) and _recipes().size() == 0 and _opened.size() == 1)
	world.queue_free()
	await process_frame
	print("FEIL: %d" % failures if failures else "ALT OK")
	quit(1 if failures > 0 else 0)
