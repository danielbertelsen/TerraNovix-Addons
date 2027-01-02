extends SceneTree
## The trades of the hand (punkt 858): what the builder lacks is made of logs, sand and wool, ore becomes bars, the smith keeps tools,
## the barn gets its animals and the fisher fishes. The buildings are written into the saved file, as in nc_town_test.
## Also: everything our buildings are made of can be made by a player (a recipe, or a block of nature).
##   TEST=nc_hands_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>

const P := "nordic_colonies:"

var main
var world
var failures := 0
var q


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


func _until(done: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		if done.call():
			return true
		await process_frame
	return false


func _open() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true


func _figures() -> int:
	return main._host.game.entities.npcs.npcs.keys().filter(func(id) -> bool: return String(id).begins_with(P)).size()


func _count(at: Vector3i, item: String) -> int:
	return int(q.handle({ "op": "containers_count", "x": at.x, "y": at.y, "z": at.z, "item": item }).get("count", 0))


func _herd() -> Array:
	return main._host.game.entities.sim.mobs.filter(func(m) -> bool: return not m.dead and m.data.has("nc_barn"))


## The items the blocks of our buildings cost, that no recipe makes.
func _no_recipe() -> Array:
	var npcs = main._host.game.entities.npcs
	var build = load("res://scripts/npc_build.gd")
	var args := OS.get_cmdline_user_args()
	var dir: String = args[args.find("--strukturer") + 1]
	var out := {}
	for f in DirAccess.get_files_at(dir):
		for b in JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))["structures"][0]["palette"].values():
			var item: String = build.item_of(npcs, npcs.blocks.get_info(world.find_block(b)), b)
			if item != "" and main.recipes.recipes_for(item).is_empty():
				out[item] = true
	return out.keys()


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	if OS.get_cmdline_user_args().has("--farming"):
		enabled["nordic_farming"] = true
	var flat = load("res://scripts/flat_world.gd")
	var rules: Dictionary = ww.rules()
	rules["mobs_passive"] = true
	rules["mode"] = "survival" # in creative every age is open
	worlds.selected = worlds.create("nc hands", "1", rules,
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": ww.FLOOR_LAYERS, "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
	var path: String = worlds.path_of(worlds.selected) + "/regions/addon_data.json"
	await _open()
	var nature := ["base:gravel", "base:oak_log", "base:spruce_log", "base:water"] # buildings.lua gives the water
	var none := _no_recipe().filter(func(i: String) -> bool: return not nature.has(i))
	check("alt byggene er laget av, har en oppskrift %s" % str(none), none.is_empty())
	main._host.set_hour(8.0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	await _until(func() -> bool: return false, 2.0)
	world.set_block(o + Vector3i(3, 0, 0), world.find_block("base:bed"))
	world.set_block(o + Vector3i(3, 0, -1), world.find_block("base:bed_hn"))
	var chest := o + Vector3i(-3, 0, 0)
	world.set_block(chest, world.find_block("base:chest"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _figures() >= 1, 30.0))
	main.queue_free()
	await _until(func() -> bool: return false, 5.0)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = file["addons"]["nordic_colonies"]["data"]
	var c: Dictionary = data["colony:1"]
	var one: Dictionary = data["people:1:1"][0]
	var part := []
	for n in range(1, 6):
		var who := one.duplicate(true)
		who["n"] = n
		who["name"] = "Innbygger nummer %d" % n
		part.append(who)
	data["people:1:1"] = part
	c["serial"] = 5
	c["beds"] = range(5).map(func(i: int) -> String: return "%d,%d,%d" % [o.x + 3 + 2 * i, o.y, o.z])
	# the builder stands and lacks stairs of planks (from logs) and glass (from sand): `asked` lies in the time to come, so it stays so
	c["buildings"] = [
		{ "kind": "residence", "level": 1, "want": 2, "job": 987654, "x": o.x, "y": o.y, "z": o.z + 40, "rot": 0, "asked": 1000000000,
			"missing": { "base:oak_planks_stair": 6, "base:glass": 3 } },
		{ "kind": "smithy", "level": 1, "x": o.x + 14, "y": o.y, "z": o.z + 10, "rot": 0 },
		{ "kind": "workshop", "level": 1, "x": o.x - 14, "y": o.y, "z": o.z + 10, "rot": 0 },
		{ "kind": "fishery", "level": 1, "x": o.x + 14, "y": o.y, "z": o.z - 14, "rot": 0 },
		{ "kind": "barn", "level": 1, "x": o.x - 14, "y": o.y, "z": o.z - 14, "rot": 0 }]
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	q = main._host.game.game_query
	main._host.set_hour(8.0)
	for i in [["base:oak_log", 30], ["base:sand", 5], ["base:iron_ore", 20], ["base:wheat", 20], ["base:bread", 20]]:
		q.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": i[0], "count": i[1] })
	check("snekkeren lager trapper av tømmer, gjennom planker", await _until(func() -> bool: return _count(chest, "base:oak_planks_stair") >= 6, 60.0))
	check("smeden smelter glass av sand", await _until(func() -> bool: return _count(chest, "base:glass") >= 3, 30.0))
	check("det lages ikke mer enn det trengs", _count(chest, "base:oak_planks_stair") < 12 and _count(chest, "base:oak_log") >= 22)
	# tech-treet (803): kolonien følger eieren
	check("smeden lar jernet ligge til eieren har nådd jernalderen", not await _until(func() -> bool: return _count(chest, "base:iron_ingot") > 0, 12.0))
	main.mods.tech_had(1, PackedStringArray(["base:copper_ore", "base:iron_ore"]))
	check("smeden smelter jern av malm", await _until(func() -> bool: return _count(chest, "base:iron_ingot") >= 8, 60.0))
	for x in range(5, 12): # the pen is not built here
		for z in range(-1, 6):
			if x in [5, 11] or z in [-1, 5]:
				world.set_block(Vector3i(o.x - 14 + x, o.y, o.z - 14 + z), world.find_block("base:stone"))
				world.set_block(Vector3i(o.x - 14 + x, o.y + 1, o.z - 14 + z), world.find_block("base:stone"))
	check("fjøset får dyrene sine", await _until(func() -> bool: return _herd().size() == 3, 60.0))
	var x0 := o.x - 14 + 6 # the pen of level 1: 5 x 5 blocks from here
	check("dyrene står i innhegningen", await _until(func() -> bool: return _herd().all(func(m) -> bool: return m.body.pos.x > x0 - 1 and m.body.pos.x < x0 + 6), 15.0))
	check("smeden holder et sett verktøy", await _until(func() -> bool: return _count(chest, "base:iron_pickaxe") == 1 and _count(chest, "base:bucket") >= 1, 180.0))
	var given := func() -> int:
		return ["raw_meat", "leather", "wool", "egg", "feather", "milk_bucket"].reduce(func(n: int, i: String) -> int: return n + _count(chest, "base:" + i), 0)
	check("fjøsrøkteren gir noe for hveten", await _until(func() -> bool: return given.call() > 0, 60.0) and _count(chest, "base:wheat") < 20)
	var farming := OS.get_cmdline_user_args().has("--farming")
	var fish := func() -> int:
		return ["herring", "cod", "trout", "salmon", "perch", "pike"].reduce(func(n: int, i: String) -> int: return n + _count(chest, "nordic_farming:" + i), 0) if farming else _count(chest, P + "raw_fish")
	check("fiskeren fisker", await _until(func() -> bool: return fish.call() > 0, 60.0))
	load("res://scripts/mob_damage.gd").kill(main._host.game.entities.sim, _herd()[0])
	check("et dyr er borte", await _until(func() -> bool: return _herd().size() == 2, 10.0))
	await _until(func() -> bool: return false, 15.0)
	check("det nye dyret kommer ikke med en gang", _herd().size() == 2)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
