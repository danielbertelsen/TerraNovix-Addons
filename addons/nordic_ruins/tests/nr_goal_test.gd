extends SceneTree
## The goal under the ground in the real game: the notices in a grave, the mood, the relic in the great chest and the lantern.
## Run: bash tests/kjor_godot_test.sh <core>. Slow: it makes real terrain.
var failures := 0
var main
var seen := {} # titles of the notices that have been on screen
var stack


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	failures += int(not ok)


# A notice title is shown translated; compare with the translated key (without its {arguments}).
func _saw(key: String) -> bool:
	return seen.has(String(TranslationServer.translate("mod.nordic_ruins." + key)))


func _find(node: Node) -> Node:
	if node.has_method("titles") and node.has_method("push"):
		return node
	for c in node.get_children():
		var found := _find(c)
		if found != null:
			return found
	return null


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
		if stack != null:
			for t in stack.titles():
				seen[t] = true
	return test.call()


func _start() -> void:
	var w = root.get_node("Worlds")
	w.selected = w.create("nr_goal", "4711", { "mode": "survival", "cheats": true, "mobs_hostile": false, "day_speed": 0.0, "hunger": 0.0 },
		{ "enabled_folders": { "base": true, "nordic_ruins": true, "nr_hook": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ok := await _until(func() -> bool: return main.player != null, 300.0)
	root.disable_3d = true
	check("verdenen startet", ok)
	if ok:
		stack = _find(root)
		var start: Vector3 = main.player.body.pos
		var room := []
		ok = await _until(func() -> bool:
			main.player.vitals.health = 20.0
			if room.is_empty() and main.player.body.pos.distance_to(start) > 60.0:
				room.append(main.player.body.pos)
			if not room.is_empty(): # hold on, or the game lifts the player up to the surface
				main.player.body.pos = room[0]
				main.player.body.vel = Vector3.ZERO
			return _saw("great") and _saw("enter.grave"), 400.0)
		check("varsler i graven: %s" % str(seen.keys()), ok and _saw("hint"))
		var fx: Array = main.addon_fx._emitters.keys()
		check("stemningen er satt (%d effekter)" % fx.size(), not fx.is_empty())
		var net = main._host.game.containers_net
		var seal := false
		var at := Vector3i(main.player.body.pos.floor())
		for x in range(-20, 21):
			for z in range(-20, 21):
				for y in range(-4, 7):
					var cell := at + Vector3i(x, y, z)
					if not seal and net.world.get_block(cell) != 0 and net.world.block_name(net.world.get_block(cell)).contains("chest"):
						var got: Array = net.containers.loot_source.call(cell, 0)
						seal = str(got).contains("nordic_ruins:kings_seal")
		check("seglet ligger i den store kista", seal)
		for id in ["kings_seal", "mountain_heart", "troll_stone"]:
			main.player.inventory.add("nordic_ruins:" + id, 1)
			await _until(func() -> bool: return false, 3.0)
		ok = await _until(func() -> bool: return _saw("all"), 30.0)
		check("varsler om klenodiene: %s" % str(seen.keys()), ok and str(seen.keys()).contains("3)"))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
