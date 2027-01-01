extends SceneTree
## Drawers from Nordic Logistics are chests to the citizens (the tag tnx:chest, punkt 807): the hungry ones eat from one, and a drawer
## that is gone is forgotten.
## BEFORE=1: the drawer stands there before the town hall does.
## Run: LOGISTICS=1 TEST=nc_storage_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nordic_machines", "nordic_logistics", "nc_hook"])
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
	var at := o + Vector3i(-3, 0, 0)
	var drawer: int = world.find_block("nordic_logistics:drawer_1")
	var before := OS.get_environment("BEFORE") == "1"
	if before:
		world.set_block(at, drawer)
		await _until(func() -> bool: return false, 2.0)
	world.set_block(o, hall)
	await _until(func() -> bool: return false, 2.0)
	check("rådhuset står", world.get_block(o) == hall)
	world.set_block(o + Vector3i(3, 0, 0), world.find_block("base:bed"))
	world.set_block(o + Vector3i(3, 0, -1), world.find_block("base:bed_hn"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	if not before:
		world.set_block(at, drawer)
	var bread := func() -> int: return int(world.get_block_state(at).get("tnx:grid_contents", {}).get("n0", 0))
	check("brødet ligger i skuffa", await _until(func() -> bool: return bread.call() == 3, 10.0))
	await _until(func() -> bool: return false, 3.0) # a new figure gets its needs on the first look at it, over the ones the hook sets
	world.set_block(o + Vector3i(0, 0, 6), world.find_block("base:glass")) # the hook: everyone is hungry
	check("innbyggeren spiser fra skuffa", await _until(func() -> bool: return bread.call() == 2, 90.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(0 if failures == 0 else 1)
