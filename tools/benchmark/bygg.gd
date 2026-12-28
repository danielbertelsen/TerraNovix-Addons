extends "felles.gd"
## Bygger testverdenen en scene-beskrivelse fra scener.py ber om (--spec fil.json), lagrer den og avslutter.
## Kjøres med --intern-server, så blokker og kister settes rett i serverens verden.
## Stegene i spec["steps"]: ["blocks", [[x,y,z,"id"]...]] (i bulk, uten hendelser), ["place", [x,y,z], "id"] (som spilleren,
## med hendelser til addonene), ["chest", [x,y,z], "id", antall], ["wait", sekunder], ["cmd", "linje"], ["stand", [x,y,z]].
## Det en spiller må gjøre selv: ["item", "id", [celle]] (holder gjenstanden og bruker den), ["lay", fra, til] (skinner),
## ["use", [celle]] (høyreklikk), ["answer", {..}] (svar i et addon-vindu), ["car", "navn", [x,z]] (kjøretøyet nærmest punktet),
## ["sub", "navn", [celle], "id"] (blokk om bord), ["sub_use", "navn", [celle]], ["connect", [celle], "id"] (en kabel med
## armer mot naboene), ["state", [celle]] (skriver blokkas tilstand i loggen), ["launch", "navn", "id", [stå]] (setter en
## båt på vannet østover).


func _go() -> void:
	var worlds = root.get_node("Worlds")
	var mods := {}
	for m in spec["mods"]:
		mods[m] = true
	var w: Dictionary = spec["world"]
	var extra := { "enabled_folders": mods, "world_type": w.get("type", "") }
	if w.has("flat"):
		extra["flat"] = w["flat"]
	# «open»: en verden som finnes fra før (tools/video bygger videre på promoverdenen)
	var id: String = w["open"] if w.has("open") else worlds.create(spec["name"], str(int(w["seed"])), w["rules"], extra)
	if not await start_game(id):
		return
	root.disable_3d = true
	await until(func() -> bool: return not main._host.game.server.players().is_empty(), 60.0)
	stand(v3(spec["stand"]))
	await quiet()
	await _steps(spec.get("steps", []))
	await quiet()
	for name in _cars: # hvor de står nå, så en kjøring som kjører dem kan sees i loggen
		for g: Dictionary in world.get_subgrids():
			if int(g["id"]) == _cars[name]:
				print("BENCH_CAR %s %d %.1f %.1f %.1f" % [name, _cars[name], g["position"].x, g["position"].y, g["position"].z])
	main._host.save()
	say("lagret, verden " + id)
	await wait(2.0)
	print("BENCH_WORLD " + id)
	quit()


## Gjør stegene etter tur.
func _steps(steps: Array) -> void:
	var done := 0
	for step in steps:
		done += 1
		if done % 50 == 0:
			say("steg %d av %d" % [done, steps.size()])
		match step[0]:
			"blocks":
				await _blocks(step[1])
			"place":
				world.set_block(v3i(step[1]), _block(step[2]))
				if done % 100 == 0:
					await process_frame
			"connect":
				var at := v3i(step[1])
				var server = main._host.game.containers_net.world
				server.set_block(at, load("res://scripts/block_connect.gd").connect_id(main.blocks, step[2], at, world.get_block))
				await wait(0.2)
			"state":
				print("BENCH_STATE %s %s %s" % [step[1], world.block_name(maxi(world.get_block(v3i(step[1])), 0)), world.get_block_state(v3i(step[1]))])
			"level":
				await _level(int(step[1]), int(step[2]), int(step[3]), int(step[4]), int(step[5]))
			"chest":
				_chest(v3i(step[1]), step[2], int(step[3]))
			"stand":
				stand(v3(step[1]))
				await wait(0.6)
			"item":
				await _item(step[1], v3i(step[2]))
			"lay":
				await _lay(v3(step[1]), v3(step[2]))
			"use":
				var cell := v3i(step[1])
				stand(Vector3(cell) + Vector3(0.5, 0.1, 3.0))
				await wait(0.6)
				player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
				await _click()
			"answer":
				load("res://scripts/mod_ui.gd").answer(1, step[1])
				await wait(0.3)
			"close":
				_close()
			"car":
				_find_car(step[1], Vector2(step[2][0], step[2][1]))
			"sub":
				if _cars.has(step[1]):
					world.subgrid_set_block(_cars[step[1]], v3i(step[2]), _block(step[3]))
					await wait(0.3)
			"sub_use":
				if _cars.has(step[1]):
					var car: int = _cars[step[1]]
					var cell := v3i(step[2])
					var t: Transform3D = player.query.vehicle_transform(car)
					stand(t * (Vector3(cell) + Vector3(0.5, 2.0, 0.5)))
					await wait(0.6)
					player.target = { "hit": true, "subgrid": car, "frame": car, "vehicle": car, "block": cell, "normal": Vector3i.UP, "distance": 2.0,
						"point": t * (Vector3(cell) + Vector3(0.5, 1.0, 0.5)), "transform": t }
					await _click()
			"launch":
				stand(v3(step[3]))
				player.body.flying = false
				player.yaw = -PI / 2.0
				player.pitch = -0.6
				await wait(1.0)
				var had: Array = world.get_subgrids().map(func(g: Dictionary) -> int: return g["id"])
				await _item(step[2], Vector3i.ZERO, false)
				await wait(3.0)
				for g: Dictionary in world.get_subgrids():
					if not int(g["id"]) in had:
						_cars[step[1]] = int(g["id"])
				if not _cars.has(step[1]):
					say("FEIL: båten %s ble ikke satt ut" % step[1])
			"wait":
				await wait(float(step[1]))
			"cmd":
				var g = main._host.game
				var me: Dictionary = g.server.players()[0]
				say("/%s -> %s" % [step[1], g.server.commands.run(int(me["cid"]), String(me.get("pid", "")), step[1])])
			_:
				await _extra(step)


## Steg som bare finnes i en utvidelse av dette skriptet (tools/video/bygg_film.gd).
func _extra(step: Array) -> void:
	say("FEIL: ukjent steg %s" % step[0])


var _ids := {}
var _cars := {}


func _click() -> void:
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await wait(0.6)


## Lukker vinduer som ellers ville stengt for neste klikk.
func _close() -> void:
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			n.close_all()
		elif n.get_script() == load("res://ui/structure_window.gd"):
			n.close()
	player.ui_open = false


func _item(id: String, cell: Vector3i, on_block := true) -> void:
	player.inventory.set_stack(player.selected, null)
	player.inventory.add(id, 1, 0, player.selected, player.selected + 1)
	await wait(0.5)
	player.item_used.emit(id, 1, on_block, cell, 0)
	await wait(1.5)


func _lay(from: Vector3, to: Vector3) -> void:
	const LAYER := "nordic_trains:track_layer"
	player.inventory.set_stack(player.selected, null)
	player.inventory.add(LAYER, 1, 0, player.selected, player.selected + 1)
	await wait(0.5)
	load("res://scripts/mod_ui.gd").answer(1, { "curve_place": { "item": LAYER, "frame": 0, "radius": 32.0,
		"from": { "x": from.x, "y": from.y, "z": from.z }, "to": { "x": to.x, "y": to.y, "z": to.z } } })
	await wait(1.0)


## Den største av dem innen 8 blokker: en boggi er også et eget kjøretøy.
func _find_car(name: String, at: Vector2) -> void:
	var best := 0
	for g: Dictionary in world.get_subgrids():
		if at.distance_to(Vector2(g["position"].x, g["position"].z)) < 8.0:
			var size: Vector3i = g["size"]
			if size.x * size.y * size.z > best:
				best = size.x * size.y * size.z
				_cars[name] = int(g["id"])
	if not _cars.has(name):
		say("FEIL: intet kjøretøy ved %s" % at)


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


## Flat tomt i en generert verden: fra `y` og opp tømmes, under fylles det til fast grunn, med gress øverst.
func _level(x0: int, z0: int, x1: int, z1: int, y: int) -> void:
	stand(Vector3((x0 + x1) / 2.0, y + 30, (z0 + z1) / 2.0))
	await quiet()
	var cells := PackedInt32Array()
	var air: int = 0
	var missing := 0
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			if world.get_block(Vector3i(x, y - 1, z)) < 0:
				missing += 1
				continue
			for cy in range(y, y + 40):
				if world.get_block(Vector3i(x, cy, z)) > air:
					cells.append_array([x, cy, z, air])
			cells.append_array([x, y - 1, z, _block("base:grass")])
			for cy in range(y - 2, y - 14, -1):
				var id: int = world.get_block(Vector3i(x, cy, z))
				if id > air and not world.block_name(id).begins_with("base:water"):
					break
				cells.append_array([x, cy, z, _block("base:dirt")])
	if missing > 0:
		say("FEIL: %d kolonner var ikke lastet i level %d,%d" % [missing, x0, z0])
	if not cells.is_empty():
		world.sys_set_blocks(cells, 0)
	await process_frame


func _chest(cell: Vector3i, item: String, count: int) -> void:
	var box = main._host.game.containers_net.containers.get_or_create(cell, "chest", 0)
	if box == null:
		say("ingen kiste i %s" % cell)
		return
	box.inv.add(item, count)
