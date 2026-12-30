extends SceneTree
## Nordic Colonies in the real game (a flat world, the server inside the game): a town hall founds a colony, a second one is refused,
## beds bring people, they eat from a chest, go home when cold and to bed at night, the window opens, and the colony goes when the town hall does.
## Run: TEST=nc_colony_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var farming := OS.get_cmdline_user_args().has("--farming")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"] + (["nordic_farming"] if farming else []))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true
	npcs = main._host.game.entities.npcs
	main._host.set_hour(10.0)
	var hall: int = world.find_block(P + "townhall")
	check("rådhusblokka finnes", hall > 0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(4, 0, 4) # on the floor, near the player: figures are only made near one
	world.set_block(o, hall)
	await _until(func() -> bool: return false, 2.0)
	check("rådhuset står", world.get_block(o) == hall)
	var far := o + Vector3i(20, 0, 0)
	world.set_block(far, hall)
	check("et rådhus til på samme land nektes", await _until(func() -> bool: return world.get_block(far) != hall, 5.0))
	for i in 2: # two beds: the foot, and the head to the north
		world.set_block(o + Vector3i(3 + 2 * i, 0, 0), world.find_block("base:bed"))
		world.set_block(o + Vector3i(3 + 2 * i, 0, -1), world.find_block("base:bed_hn"))
	check("den første flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	check("den andre flytter inn etter en stund", await _until(func() -> bool: return _people().size() >= 2, 90.0))
	await _until(func() -> bool: return false, 70.0)
	check("ikke flere enn sengene", _people().size() == 2)
	print("  innbyggere: ", _people().map(func(n) -> String: return n["name"] + " " + String(n["type"])))
	main.structure_window.close() # the workshop opens it, and an addon window waits while another menu is open
	main.player.ui_open = false
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("vinduet til rådhuset åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "townhall", 8.0))
	_window().close_all()
	main.player.ui_open = false
	# needs: hungry citizens eat from a chest on the land, cold ones go home in the middle of the day
	var chest := o + Vector3i(-3, 0, 0)
	world.set_block(chest, world.find_block("base:chest"))
	await _until(func() -> bool: return false, 1.0)
	var q = main._host.game.game_query
	var put := { "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:bread", "count": 3 }
	check("brød i kista", q.handle(put).get("ok", false))
	var bread := func() -> int: return int(q.handle({ "op": "containers_count", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:bread" }).get("count", -1))
	world.set_block(o + Vector3i(0, 0, 6), world.find_block("base:glass")) # the hook: everyone is hungry
	check("sultne innbyggere spiser ett brød hver", await _until(func() -> bool: return bread.call() == 1, 120.0))
	await _until(func() -> bool: return false, 8.0)
	check("mette innbyggere spiser ikke mer", bread.call() == 1)
	if farming: # the stew fills more than the bread, and the bowls are put back
		var many := func(item: String) -> int: return int(q.handle({ "op": "containers_count", "x": chest.x, "y": chest.y, "z": chest.z, "item": item }).get("count", -1))
		q.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": "nordic_farming:vegetable_stew", "count": 2 })
		check("gryta ligger i kista", many.call("nordic_farming:vegetable_stew") == 2)
		world.set_block(o + Vector3i(0, 0, 6), 0)
		await _until(func() -> bool: return false, 1.0)
		world.set_block(o + Vector3i(0, 0, 6), world.find_block("base:glass"))
		check("sultne innbyggere spiser gryta før brødet, og bollene kommer tilbake", await _until(func() -> bool:
			return many.call("nordic_farming:vegetable_stew") == 0 and many.call("nordic_farming:bowl") == 2, 120.0) and bread.call() == 1)
	var beds := [Vector3(o) + Vector3(3.5, 0, 0.5), Vector3(o) + Vector3(5.5, 0, 0.5)]
	var home := func() -> bool:
		return _people().all(func(n) -> bool: return beds.any(func(b: Vector3) -> bool: return n["mob"].body.pos.distance_to(b) < 3.0))
	main.player.block_used.emit(P + "townhall", o, "", 0) # the window again: now with the needs in the list
	q.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": P + "wool_coat", "count": 2 })
	var coats := func() -> int: return int(q.handle({ "op": "containers_count", "x": chest.x, "y": chest.y, "z": chest.z, "item": P + "wool_coat" }).get("count", -1))
	check("ullkoftene ligger i kista", coats.call() == 2)
	world.set_block(o + Vector3i(0, 0, 7), world.find_block("base:sand")) # the hook: everyone is cold while it lies there
	check("kalde innbyggere går hjem midt på dagen", await _until(home, 90.0))
	check("de som fryser tar hver sin ullkofte fra kista", await _until(func() -> bool: return coats.call() == 0, 40.0))
	_window().close_all()
	main.player.ui_open = false
	world.set_block(o + Vector3i(0, 0, 7), 0)
	check("varme igjen går de ut", await _until(func() -> bool: return not home.call(), 120.0))
	world.set_block(o + Vector3i(0, 0, 8), world.find_block("base:coal_ore")) # the hook: a storm while it lies there
	check("det er storm", await _until(func() -> bool: return main.weather.current == "base:storm", 10.0))
	check("i storm går de hjem", await _until(home, 90.0))
	world.set_block(o + Vector3i(0, 0, 8), 0)
	check("etter stormen går de ut", await _until(func() -> bool: return not home.call(), 120.0))
	main._host.set_hour(22.5)
	check("om natta går de til sengene", await _until(home, 90.0))
	# someone who stands where the builder is to put a block is moved to the town hall, and keeps away from the bed for a while
	# (at night they were made again at the bed, and stood in the way once more)
	var ids: Array = npcs.npcs.keys().filter(func(id) -> bool: return String(id).begins_with(P))
	ids.sort()
	var other: String = ids[1]
	var old = npcs.npcs[other]["mob"]
	var stood := Vector3i(old.body.pos.floor())
	main.mods.emit_event("npc_step_failed", { "id": ids[0], "x": stood.x, "y": stood.y, "z": stood.z, "block": "base:stone", "reason": "blocked_by_body" })
	check("den som sto i veien for byggmesteren tas bort og lages på nytt", await _until(func() -> bool:
		return npcs.npcs.has(other) and npcs.npcs[other]["mob"] != null and npcs.npcs[other]["mob"] != old, 30.0))
	await _until(func() -> bool: return false, 3.0)
	var pos: Vector3 = npcs.npcs[other]["mob"].body.pos
	check("ved rådhuset, ikke ved senga igjen (%s, rådhuset %s)" % [pos, o], beds.all(func(b: Vector3) -> bool: return Vector2(pos.x - o.x - 0.5, pos.z - o.z - 0.5).length() < Vector2(pos.x - b.x, pos.z - b.z).length()))
	# a colony where people starve and freeze does not thrive: after five minutes the one who came last leaves, and only that one
	main._host.set_hour(9.0)
	world.set_block(chest, 0) # no food left
	world.set_block(o + Vector3i(0, 0, 7), world.find_block("base:obsidian")) # the hook: hungry and cold while it lies there
	check("to bor der fortsatt etter fire minutter uten mat og varme", not await _until(func() -> bool: return _people().size() < 2, 240.0))
	check("den som kom sist flytter når kolonien ikke trives", await _until(func() -> bool: return _people().size() == 1, 150.0))
	world.set_block(o + Vector3i(0, 0, 7), 0)
	world.set_block(o, 0)
	check("uten rådhus er innbyggerne borte", await _until(func() -> bool: return _people().is_empty(), 10.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
