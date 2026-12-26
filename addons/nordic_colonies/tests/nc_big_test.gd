extends SceneTree
## 200 citizens are saved and loaded: one saved value holds 32 KiB, so the colony keeps its people in parts. The world is made
## with one citizen, 199 more are written into the saved file (as the addon saves them), and the world is opened and left twice.
##   TEST=nc_big_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>

const P := "nordic_colonies:"
const MANY := 200

var main
var world
var failures := 0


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


## The colony as it lies in the saved file: [the colony without its people, the people of all parts, the longest value in bytes].
func _saved(path: String) -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))["addons"]["nordic_colonies"]["data"]
	var people := []
	var longest := JSON.stringify(data["colony:1"]).length()
	for p in range(1, int(data["colony:1"].get("parts", 0)) + 1):
		people.append_array(data["people:1:%d" % p])
		longest = maxi(longest, JSON.stringify(data["people:1:%d" % p]).length())
	return [data["colony:1"], people, longest]


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	for w in worlds.list(): # the world of the last run
		if String(w.get("name", "")) == "nc big":
			worlds.delete(String(w["id"]))
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	var flat = load("res://scripts/flat_world.gd")
	worlds.selected = worlds.create("nc big", "1", ww.rules(),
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
	for i in 80: # more chests than a board of the game holds as stores
		world.set_block(o + Vector3i(-12 + i % 20, 0, 4 + 2 * (i / 20)), world.find_block("base:chest"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _figures() >= 1, 30.0))
	main.queue_free() # as when the player leaves the world: it is saved
	await _until(func() -> bool: return false, 5.0)
	var first := _saved(path)
	check("kolonien er lagret med innbyggerne i biter (%d bit, %d innbygger)" % [int(first[0].get("parts", 0)), first[1].size()],
		int(first[0].get("parts", 0)) == 1 and first[1].size() == 1 and not first[0].has("people"))
	check("80 kister står i kolonien", first[0]["chests"].size() == 80)
	# 199 more, written as the addon writes them: 16 in each part, each with needs and a sack
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = file["addons"]["nordic_colonies"]["data"]
	var one: Dictionary = first[1][0]
	var parts := int(ceil(MANY / 16.0))
	for p in range(1, parts + 1):
		var part := []
		for n in range((p - 1) * 16 + 1, mini(p * 16, MANY) + 1):
			var who := one.duplicate(true)
			if n == 1: # the one the game saved a figure for: kept as it is
				part.append(who)
				continue
			who["n"] = n
			who["name"] = "Innbygger nummer %d" % n
			who["sack"] = { "base:apple": n, "base:stone": 64, "base:spruce_planks": 64, "nordic_building_blocks:cobblestone": 64 }
			part.append(who)
		data["people:1:%d" % p] = part
	data["colony:1"]["parts"] = parts
	data["colony:1"]["serial"] = MANY
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()
	for turn in 2: # loaded, lived in for a while, saved: twice, so what the addon wrote itself is read too
		await _open()
		main._host.set_hour(8.0)
		var made: bool = await _until(func() -> bool: return _figures() >= 150, 120.0)
		check("figurene til innbyggerne lages (%d)" % _figures(), made)
		await _until(func() -> bool: return false, 20.0)
		main.queue_free()
		await _until(func() -> bool: return false, 8.0)
		var now := _saved(path)
		var apples := 0
		var empty := 0
		for who in now[1]:
			if who.get("sack") is Dictionary:
				apples += int(who["sack"].get("base:apple", 0))
			else:
				empty += 1
		if empty > 0:
			print("  %d innbyggere har tom sekk" % empty)
		print("  runde %d: %d innbyggere i %d biter, lengste verdi %d byte, %d epler" % [turn + 1, now[1].size(), int(now[0].get("parts", 0)), now[2], apples])
		check("alle %d er lagret etter runde %d" % [MANY, turn + 1], now[1].size() == MANY and now[1][MANY - 1]["name"] == "Innbygger nummer %d" % MANY)
		check("hver lagret verdi er godt under 32 KiB", now[2] < 16 * 1024)
		check("sekkene er som de var", apples == MANY * (MANY + 1) / 2 - 1)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
