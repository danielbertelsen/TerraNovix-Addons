extends SceneTree
## Røverangrep (punkt 778) i det ekte spillet: røverne samler seg i mørket utenfor, folk løper hjem, og spilleren får betalt.
## Kjør: TEST=nv_raid_test.gd ADDONS=nordic_enemies bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_villages:"
const KEY := "nordic_enemies_raid"
var failures := 0
var main
var world
var game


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
	return game.entities.npcs.npcs.values().filter(func(n) -> bool: return String(n["id"]).begins_with(P) and n["mob"] != null)


func _robbers() -> Array:
	return game.entities.sim.mobs.filter(func(m) -> bool: return not m.dead and m.data.has(KEY))


func _block(p: Vector3) -> String:
	var server = game.containers_net.world
	return server.block_name(server.net_block(Vector3i(p.floor()), 0))


func _outdoors(p: Vector3) -> bool:
	for y in range(2, 14):
		if _block(p + Vector3(0, y, 0)) not in ["", "air", "base:air"]:
			return false
	return true


func _out() -> int: # vakta slåss og teller ikke
	return _people().filter(func(n) -> bool: return not String(n["type"]).contains("guard") and _outdoors(n["mob"].body.pos)).size()


func _torch_near(p: Vector3) -> bool:
	for x in range(-30, 31):
		for z in range(-30, 31):
			for y in range(-8, 9):
				if _block(p + Vector3(x, y, z)) == "base:torch":
					return true
	return false


func _start() -> void:
	var worlds = root.get_node("Worlds")
	var on := { "base": true, "nordic_villages": true, "nordic_enemies": true, "nv_probe": true }
	var id: String = worlds.create("NV-raid", "3", { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0, "noclip": true },
		{ "enabled_folders": on, "world_type": "base:regions",
			"addon_options": { "nordic_enemies": { "robbers": "off" } } }) # bare angrepet testen selv ber om
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	var player = main.player
	game = main._host.game
	root.disable_3d = true
	player.body.flying = true
	player.body.noclip = true
	main._host.set_hour(16.0)
	var from: Vector3 = player.body.pos
	check("spilleren er satt ved landsbyen", await _until(func() -> bool: return player.body.pos.distance_to(from) > 60.0, 60.0))
	player.body.vel = Vector3.ZERO
	player.body.pos.y -= 24.0 # røvere mer enn 64 blokker unna står stille
	check("beboerne kommer", await _until(func() -> bool: return _people().size() >= 6, 90.0))
	main._host.set_hour(19.0)
	await _until(func() -> bool: return false, 20.0)
	print("  ute før angrepet: ", _out(), " av ", _people().size())
	check("noen er ute", _out() >= 2)
	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null

	# fjernland lastes gradvis: prøv til røverne finner et sted
	var came := false
	for i in 12:
		game.mod_bridge._emit("command", { "player": 1, "name": "enemy", "args": ["raid"] })
		if await _until(func() -> bool: return _robbers().size() >= 1, 4.0):
			came = true
			break
	await _until(func() -> bool: return false, 2.0) # de settes ut én og én
	var first := _robbers()
	print("  røvere: ", first.map(func(m) -> String: return m.type + " " + str(m.body.pos.round())))
	check("røverne kommer", came)
	if not came:
		quit(1)
		return
	check("ingen av dem innen 30 blokker fra en fakkel", not first.any(func(m) -> bool: return _torch_near(m.body.pos)))
	var there := _people().size()
	var t0 := Time.get_ticks_msec()
	var before := _out()
	check("folk kommer seg inn", await _until(func() -> bool: return _out() <= 1 and before >= 2, 60.0))
	print("  sekunder: ", (Time.get_ticks_msec() - t0) / 1000)
	print("  ute etterpå: ", _people().filter(func(n) -> bool: return _outdoors(n["mob"].body.pos)).map(func(n) -> String: return n["type"] + str(n["mob"].body.pos.round())), ", døde: ", there - _people().size())
	check("de fleste lever", _people().size() >= there - 3)
	print("  røvere etter flukten: ", _robbers().map(func(m) -> String: return m.type + " " + str(m.body.pos.round()) + " " + m.attack))

	var felt := 0
	load("res://scripts/mob_before.gd").actor = 1 # som når slaget kommer fra spilleren
	for m in _robbers():
		game.entities.sim.damage(m, 200.0, m.body.pos, true)
		felt += 1
	check("spilleren får betalt (%d felt)" % felt, await _until(func() -> bool: return player.inventory.count("base:copper_ingot") >= 3 * felt and felt > 0, 10.0))
	print("  kobberbarrer: ", player.inventory.count("base:copper_ingot"))
	check("folk går ut igjen", await _until(func() -> bool: return _out() >= 2, 60.0))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nv_raid_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
