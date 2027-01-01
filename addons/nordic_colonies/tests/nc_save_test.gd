extends SceneTree
## A save and a load in the middle of an upgrade, in the real game: the house is built, level 2 is ordered, and while the builder
## takes down and sets up, the world is saved, closed and opened again. Everything is counted before and after (blocks in the
## world, sacks, chests, what lies on the ground): nothing may be lost and nothing doubled.
## Run: TEST=nc_save_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_colonies:"
var failures := 0
var main
var world
var npcs


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	failures += int(not ok)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _people() -> Array:
	return npcs.npcs.values().filter(func(n) -> bool: return String(n["id"]).begins_with(P) and n["mob"] != null)


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


## A block id without its last short ending (the variant: _s, _hn, _unlc ...).
func _base(id: String) -> String:
	var at := id.rfind("_")
	return id.substr(0, at) if at > id.find(":") and id.length() - at <= 5 else id


## Cells of the structure that do not stand in the world, with the anchor at `o`, the front (+z of the file) turned to -z (rotation 2).
func _wrong(def: Dictionary, o: Vector3i) -> Dictionary:
	var a: Array = def["anchor"]
	var wrong := {}
	for y in def["layers"].size():
		for z in def["layers"][y].size():
			var row: String = def["layers"][y][z]
			for x in row.length():
				var ch := row[x]
				if ch == " ":
					continue
				var want: int = 0 if ch == "." else world.find_block(def["palette"][ch])
				var cell := o + Vector3i(-(x - int(a[0])), y - int(a[1]), -(z - int(a[2])))
				var feet: Vector3 = main.player.body.pos
				if cell.x == floori(feet.x) and cell.z == floori(feet.z) and absf(feet.y - 1.0 - cell.y) < 1.0: # nobody changes the block a player stands on
					continue
				var got: int = world.get_block(cell)
				var key: String = "luft" if ch == "." else def["palette"][ch]
				# the house is turned half round, so turned blocks (stairs, beds, doors, windows) are other variants of the same block
				if got != want and not (ch != "." and (world.block_name(got).begins_with(_base(key)) or key.begins_with(_base(world.block_name(got))))):
					key += " ble " + world.block_name(got)
					wrong[key] = int(wrong.get(key, 0)) + 1
	return wrong


func _open() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true
	npcs = main._host.game.entities.npcs


## The builder's sack changes at once, the block in the world first in the next tick: the server stands still while the last
## change gets into the world, so that both are counted (and saved) as one.
func _still() -> void:
	main._host.game.process_mode = Node.PROCESS_MODE_DISABLED
	await _until(func() -> bool: return false, 1.0)


## Everything round `o`, by kind (variants of a block count as one): blocks in the world, sacks, chests and what lies on the ground.
func _count(o: Vector3i) -> Dictionary:
	var q = main._host.game.game_query
	var all := {}
	var add := func(where: String, id: String, n: int) -> void:
		var key := _base(id)
		if not all.has(key):
			all[key] = { "verden": 0, "sekk": 0, "kiste": 0, "bakke": 0 }
		all[key][where] += n
	for x in range(o.x - 22, o.x + 23):
		for z in range(o.z - 22, o.z + 23):
			for y in range(o.y - 1, o.y + 16):
				var id: int = world.get_block(Vector3i(x, y, z))
				if id <= 0:
					continue
				var name: String = world.block_name(id)
				if name.begins_with("base:bed_h"): # the head of a bed: one bed is one item, counted at its foot
					continue
				add.call("verden", name, 1)
				if name.begins_with("base:chest"):
					var got: Dictionary = q.handle({ "op": "containers_list", "x": x, "y": y, "z": z })
					for item in got.get("items", {}):
						add.call("kiste", item, int(got["items"][item]))
	for id in npcs.npcs:
		var items: Dictionary = npcs.info(id)["items"]
		for item in items:
			add.call("sekk", item, int(items[item]))
	if q.drops != null:
		for it in q.drops._items:
			add.call("bakke", String(it["stack"].id), int(it["stack"].n))
	return all


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/residence_1.json"))["structures"][0]
	var def2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/residence_2.json"))["structures"][0]
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	for w in worlds.list(): # the world of the last run
		if String(w.get("name", "")) == "nc save":
			worlds.delete(String(w["id"]))
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	var flat = load("res://scripts/flat_world.gd")
	worlds.selected = worlds.create("nc save", "1", ww.rules(),
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": ww.FLOOR_LAYERS, "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
	await _open()
	main._host.set_hour(8.0)
	var me := Vector3i(main.player.body.pos.floor())
	var o := me + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	await _until(func() -> bool: return false, 2.0)
	world.set_block(o + Vector3i(3, 0, 0), world.find_block("base:bed"))
	world.set_block(o + Vector3i(3, 0, -1), world.find_block("base:bed_hn"))
	for i in 4:
		world.set_block(o + Vector3i(-3 - 2 * i, 0, 0), world.find_block("base:chest"))
	await _until(func() -> bool: return false, 1.0)
	main._host.game.game_query.handle({ "op": "containers_insert", "x": o.x - 3, "y": o.y, "z": o.z, "item": "base:bread", "count": 8 })
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3)
	world.set_block(site, world.find_block(P + "site"))
	main.player.body.pos = Vector3(me.x + 8.5, main.player.body.pos.y, me.z - 2.5)
	await _until(func() -> bool: return false, 2.0)
	if main.get("structure_window") != null:
		main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed("residence", P + "site", "kind")
	await _until(func() -> bool: return false, 2.0)
	_window()._answer(P + "site", "build") # as the preview shows it
	await _until(func() -> bool: return false, 2.0)
	_window().close_all()
	main.player.ui_open = false
	var anchor := site + Vector3i(0, 0, 6)
	var left := func() -> int: return _wrong(def, anchor).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var last := [left.call(), Time.get_ticks_msec()]
	await _until(func() -> bool: # until the house stands, or nothing has been set for a minute
		var n: int = left.call()
		if n < last[0]:
			last[0] = n
			last[1] = Time.get_ticks_msec()
		return n == 0 or Time.get_ticks_msec() - last[1] > 240000, 1200.0)
	await _until(func() -> bool: return false, 8.0)
	main.player.block_used.emit(P + "townhall", o, "", 0)
	await _until(func() -> bool: return false, 2.0)
	main._host.set_hour(8.0)
	_window()._row_pressed("1", P + "townhall", "buildings")
	await _until(func() -> bool: return false, 2.0)
	if _window() != null:
		_window().close_all()
	main.player.ui_open = false
	var left2 := func() -> int: return _wrong(def2, anchor).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var before2: int = left2.call()
	check("byggmesteren begynner på nivå 2", await _until(func() -> bool: return left2.call() != before2, 240.0))
	await _until(func() -> bool: return false, 75.0) # in the middle of it: old blocks in the sack, new ones half set
	for id in npcs.npcs: # into the sack in the very frame of the save: the colony's own copy of the sack has not seen it
		if String(id).begins_with(P):
			npcs.give(id, "base:apple", 2)
	await _still()
	var a := _count(o)
	print("  lagrer med %d celler igjen av nivå 2" % left2.call())
	main.queue_free() # as when the player leaves the world: it is saved
	await _until(func() -> bool: return false, 5.0)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(worlds.path_of(worlds.selected) + "/regions/addon_data.json"))["addons"]["nordic_colonies"]["data"]
	var kept: Dictionary = saved["colony:1"]
	var people: Array = saved.get("people:1:1", kept.get("people", [])) # the people are saved in parts under their own keys (0.9.0)
	check("innbyggerne er lagret med kolonien (%d)" % people.size(), people.size() >= 1)
	print("  kolonien i fila: bygg ", kept["buildings"], " sekk ", people[0].get("sack") if not people.is_empty() else null)
	check("ordren på nivå 2 er lagret med kolonien", int(kept["buildings"][0].get("want", 0)) == 2 and kept["buildings"][0].has("job"))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(worlds.path_of(worlds.selected) + "/world.json"))
	var apples := 0
	for e in meta.get("npcs", {}).get("npcs", []):
		for st in e.get("inv", []):
			if st is Array and st.size() >= 2 and String(st[0]) == "base:apple":
				apples += int(st[1])
	check("figurene er lagret med sekken (%d epler)" % apples, apples == a.get("base:apple", {}).get("sekk", -1))
	await _open()
	await _until(func() -> bool: return _people().size() >= 1, 30.0) # the colony has made its figures again
	var sacks := func(c: Dictionary) -> int: return c.values().reduce(func(n: int, v: Dictionary) -> int: return n + v["sekk"], 0)
	await _until(func() -> bool: return sacks.call(_count(o)) == sacks.call(a), 40.0) # the colony takes the saved figures away and makes its own
	await _until(func() -> bool: return false, 12.0) # and nothing is doubled a little later
	await _still()
	var b := _count(o)
	var diff := []
	for key in a.keys() + b.keys().filter(func(k) -> bool: return not a.has(k)):
		var x: Dictionary = a.get(key, { "verden": 0, "sekk": 0, "kiste": 0, "bakke": 0 })
		var y: Dictionary = b.get(key, { "verden": 0, "sekk": 0, "kiste": 0, "bakke": 0 })
		var sx: int = x["verden"] + x["sekk"] + x["kiste"] + x["bakke"]
		var sy: int = y["verden"] + y["sekk"] + y["kiste"] + y["bakke"]
		if x["sekk"] + x["kiste"] + x["bakke"] + y["sekk"] + y["kiste"] + y["bakke"] > 0:
			print("  %s: før %s, etter %s" % [key, x, y])
		if sx != sy:
			diff.append("%s %d -> %d" % [key, sx, sy])
	check("ingenting er mistet eller doblet over lagring og lasting %s" % str(diff), diff.is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
