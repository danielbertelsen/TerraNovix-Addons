extends "felles.gd"
## Bygger testverdenen en scene-beskrivelse fra scener.py ber om (--spec fil.json), lagrer den og avslutter.
## Kjøres med --intern-server, så blokker og kister settes rett i serverens verden.
## Stegene i spec["steps"]: ["blocks", [[x,y,z,"id"]...]] (i bulk, uten hendelser), ["place", [x,y,z], "id"] (som spilleren,
## med hendelser til addonene), ["chest", [x,y,z], "id", antall], ["wait", sekunder], ["cmd", "linje"].


func _go() -> void:
	var worlds = root.get_node("Worlds")
	var mods := {}
	for m in spec["mods"]:
		mods[m] = true
	var w: Dictionary = spec["world"]
	var extra := { "enabled_folders": mods, "world_type": w["type"] }
	if w.has("flat"):
		extra["flat"] = w["flat"]
	var id: String = worlds.create(spec["name"], str(int(w["seed"])), w["rules"], extra)
	if not await start_game(id):
		return
	root.disable_3d = true
	await until(func() -> bool: return not main._host.game.server.players().is_empty(), 60.0)
	stand(v3(spec["stand"]))
	await quiet()
	for step in spec.get("steps", []):
		match step[0]:
			"blocks":
				await _blocks(step[1])
			"place":
				world.set_block(v3i(step[1]), _block(step[2]))
			"chest":
				_chest(v3i(step[1]), step[2], int(step[3]))
			"wait":
				await wait(float(step[1]))
			"cmd":
				var g = main._host.game
				var me: Dictionary = g.server.players()[0]
				say("/%s -> %s" % [step[1], g.server.commands.run(int(me["cid"]), String(me.get("pid", "")), step[1])])
	await quiet()
	main._host.save()
	say("lagret, verden " + id)
	await wait(2.0)
	print("BENCH_WORLD " + id)
	quit()


var _ids := {}


func _block(name: String) -> int:
	if not _ids.has(name):
		var i: int = 0 if name == "base:air" else world.find_block(name)
		if i < 0:
			say("ukjent blokk " + name)
			i = 0
		_ids[name] = i
	return _ids[name]


func _blocks(list: Array) -> void:
	var cells := PackedInt32Array()
	for b in list:
		cells.append_array([int(b[0]), int(b[1]), int(b[2]), _block(b[3])])
		if cells.size() >= 40000:
			world.sys_set_blocks(cells, 0)
			cells.clear()
			await process_frame
	if not cells.is_empty():
		world.sys_set_blocks(cells, 0)
	say("satte %d blokker" % list.size())


func _chest(cell: Vector3i, item: String, count: int) -> void:
	var box = main._host.game.containers_net.containers.get_or_create(cell, "chest", 0)
	if box == null:
		say("ingen kiste i %s" % cell)
		return
	box.inv.add(item, count)
