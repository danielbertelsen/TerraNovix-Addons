extends SceneTree
## A town of 200 citizens (punkt 789): the land of a full grown town hall, a kitchen where the wheat becomes bread, everyone spread
## over the town, and what the time is worth when the player comes back. The town is written into the saved file, as in nc_big_test.
##   TEST=nc_town_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>

const P := "nordic_colonies:"
const MANY := 200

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


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	for w in worlds.list(): # the world of the last run
		if String(w.get("name", "")) == "nc town":
			worlds.delete(String(w["id"]))
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	if OS.get_cmdline_user_args().has("--farming"):
		enabled["nordic_farming"] = true
	var flat = load("res://scripts/flat_world.gd")
	worlds.selected = worlds.create("nc town", "1", ww.rules(),
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": ww.FLOOR_LAYERS, "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
	var path: String = worlds.path_of(worlds.selected) + "/regions/addon_data.json"
	await _open()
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
	# the town: a town hall under work to level 3, houses' beds in rows far out, a kitchen, and a field of wheat
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = file["addons"]["nordic_colonies"]["data"]
	var c: Dictionary = data["colony:1"]
	var one: Dictionary = data["people:1:1"][0]
	var parts := int(ceil(MANY / 16.0))
	for p in range(1, parts + 1):
		var part := []
		for n in range((p - 1) * 16 + 1, mini(p * 16, MANY) + 1):
			var who := one.duplicate(true)
			who["n"] = n
			who["name"] = "Innbygger nummer %d" % n
			part.append(who)
		data["people:1:%d" % p] = part
	c["parts"] = parts
	c["serial"] = MANY
	c["beds"] = range(MANY).map(func(i: int) -> String: return "%d,%d,%d" % [o.x - 38 + 4 * (i % 20), o.y, o.z + 14 + 4 * (i / 20)])
	c["buildings"] = [
		{ "kind": "townhall", "level": 2, "want": 3, "job": 987654, "x": o.x, "y": o.y, "z": o.z - 12, "rot": 0 },
		{ "kind": "kitchen", "level": 3, "x": o.x + 20, "y": o.y, "z": o.z, "rot": 0 },
		{ "kind": "farm", "level": 3, "x": o.x - 24, "y": o.y, "z": o.z, "rot": 0 },
		{ "kind": "residence", "level": 3, "x": o.x, "y": o.y, "z": o.z + 28, "rot": 0 }]
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	q = main._host.game.game_query
	main._host.set_hour(8.0)
	check("figurene til alle innbyggerne lages", await _until(func() -> bool: return _figures() >= MANY, 60.0))
	main.mods.emit_event("job_done", { "kind": P + "build", "job": 987654, "worker": "npc:x" })
	await _until(func() -> bool: return false, 2.0)
	# the land has grown to 64: a chest 60 blocks out belongs to the colony (it is found again below, when the crops are put away)
	var out := o + Vector3i(60, 0, 0)
	world.set_block(out, world.find_block("base:chest"))
	var spots := {}
	for n in main._host.game.entities.npcs.npcs.values():
		if n["mob"] != null:
			spots[Vector2i((Vector2(n["mob"].body.pos.x, n["mob"].body.pos.z) / 16.0).floor())] = true
	if spots.size() < 4:
		for n in main._host.game.entities.npcs.npcs.values().slice(0, 12):
			print("  ", n["id"], " ", n["mob"].body.pos if n["mob"] != null else null, " ", n.get("state"))
	check("innbyggerne er spredt i byen (%d ruter på 16 x 16)" % spots.size(), spots.size() >= 4)
	q.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:wheat", "count": 60 })
	check("kokkene baker brød av hveten", await _until(func() -> bool: return _count(chest, "base:bread") >= 3 and _count(chest, "base:wheat") <= 51, 90.0))

	# away: 300 blocks off the figures go, twelve hours pass, and the food is eaten when the player is back
	for x in range(8): # grown wheat in the field, on farmland as the farm has it
		for z in range(9):
			world.set_block(Vector3i(o.x - 24 + 7 + x, o.y - 1, o.z + z), world.find_block("base:farmland"))
			world.set_block(Vector3i(o.x - 24 + 7 + x, o.y, o.z + z), world.find_block("base:wheat_3"))
	var home: Vector3 = main.player.body.pos
	main.player.body.pos = home + Vector3(300, 3, 0)
	check("uten spiller nær er figurene borte", await _until(func() -> bool: return _figures() == 0, 60.0))
	var wheat := _count(chest, "base:wheat")
	for i in 6:
		q.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:bread", "count": 64 })
	var bread := _count(chest, "base:bread")
	main._host.set_hour(20.0)
	await _until(func() -> bool: return false, 5.0)
	check("ingenting skjer mens spilleren er borte", _count(chest, "base:bread") == bread and _count(chest, "base:wheat") == wheat)
	main.player.body.pos = home
	check("innbyggerne er tilbake", await _until(func() -> bool: return _figures() >= MANY, 90.0))
	# 200 people for 12 hours (720 s): 8640 points of hunger, a bread is 45, so about 192 meals
	print("  brød før og etter: %d, %d. Hvete: %d, %d" % [bread, _count(chest, "base:bread"), wheat, _count(chest, "base:wheat")])
	check("de spiste omtrent 192 brød mens spilleren var borte", absi(bread - _count(chest, "base:bread") - 192) < 40)
	await _until(func() -> bool: return false, 6.0)
	main.queue_free()
	await _until(func() -> bool: return false, 8.0)
	data = JSON.parse_string(FileAccess.get_file_as_string(path))["addons"]["nordic_colonies"]["data"]
	c = data["colony:1"]
	check("landet har vokst til 129 blokker", int(c.get("r", 0)) == 64)
	check("kista 60 blokker ute hører til kolonien", c["chests"].has("%d,%d,%d" % [out.x, out.y, out.z]))
	check("kolonien er ikke lenger alene", not c.has("left"))
	var people := 0
	for p in range(1, int(c["parts"]) + 1):
		people += data["people:1:%d" % p].size()
	check("alle %d bor der fortsatt" % MANY, people == MANY)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
