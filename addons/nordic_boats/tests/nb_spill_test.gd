extends SceneTree
## Nordic Boats i det ekte spillet (main.tscn, intern server, flat verden med en dam): sette ut begge båtene, gå om bord, ro, kjøre med
## kull, bygge om bord og ta opp. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_boats:"
const Y := 8 # bakken og vannflata i dammen
var failures := 0
var out := ""
var main
var player
var world
var server


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	if not ok:
		failures += 1


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _wait(secs: float) -> void:
	# minst et visst antall bilder også: med programvaretegning går det bare et par i sekundet
	var last := Engine.get_process_frames() + int(secs * 12.0)
	await _until(func() -> bool: return false, secs)
	while Engine.get_process_frames() < last:
		await process_frame


func _stand(p: Vector3) -> void:
	player.body.pos = p
	player.body.vel = Vector3.ZERO
	await _wait(0.6)


func _hold(id: String) -> void:
	player.inventory.set_stack(player.selected, null)
	if id != "":
		player.inventory.add(id, 1, 0, player.selected, player.selected + 1)
	await _wait(0.4)


func _boat(tag: String) -> int:
	var mark: Array = { "rowboat": [Vector3i(2, 1, 1), "thwart"], "motorboat": [Vector3i(5, 1, 2), "helm"], "cutter": [Vector3i(4, 3, 3), "helm"],
		"barge": [Vector3i(1, 1, 5), "bilge_pump"] }[tag]
	for g: Dictionary in world.get_subgrids():
		if _block(int(g["id"]), mark[0]) == M + mark[1]:
			return int(g["id"])
	return 0


func _block(id: int, cell: Vector3i) -> String:
	return world.block_name(maxi(world.subgrid_get_block(id, cell), 0))


func _pose(id: int) -> Dictionary:
	for g: Dictionary in world.get_subgrids():
		if int(g["id"]) == id:
			return g
	return {}


func _aim(id: int, cell: Vector3i) -> void:
	var t: Transform3D = player.query.vehicle_transform(id)
	player.target = { "hit": true, "subgrid": id, "frame": id, "vehicle": id, "block": cell, "normal": Vector3i.UP, "distance": 2.0,
		"point": t * (Vector3(cell) + Vector3(0.5, 1.0, 0.5)), "transform": t }


## Høyreklikk på en blokk om bord, gjennom spillerens egen kode.
func _click(id: int, cell: Vector3i) -> void:
	_aim(id, cell)
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.6)


func _keys(forward: float, strafe: float, sneak := false, jump := false) -> void:
	load("res://scripts/mod_ui.gd").answer(1, { "seat": { "forward": forward, "strafe": strafe, "jump": jump, "sneak": sneak, "sprint": false } })
	await _wait(0.2)


func _shot(name: String, from: Vector3, at: Vector3) -> void:
	if out == "":
		return
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	cam.queue_free()
	player.camera.make_current()


## Bilde sett fra båten selv: `from` og `at` i båtens egne celler.
func _shot_at(name: String, id: int, from: Vector3, at: Vector3) -> void:
	var t: Transform3D = player.query.vehicle_transform(id)
	await _shot(name, t * from, t * at)


## Spilleren peker på vannet og bruker båten.
func _launch(tag: String, from: Vector3) -> int:
	await _stand(from)
	player.yaw = -PI / 2.0 # østover
	player.pitch = -0.6
	await _hold(M + tag)
	player.item_used.emit(M + tag, 1, false, Vector3i.ZERO, 0)
	await _until(func() -> bool: return _boat(tag) != 0, 8.0)
	await _wait(3.0)
	var id := _boat(tag)
	check("%s er satt ut og flyter: %s" % [tag, _pose(id).get("position", "?")], id != 0 and absf(_pose(id)["position"].y - (Y - (1.35 if tag == "cutter" else 1.17))) < 0.2)
	if id == 0:
		quit(1) # resten av testen trenger båten
	return id


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var wid: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_boats"])
	worlds.selected = wid
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 90.0))
	player = main.player
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	var game = main._host.game
	server = game.containers_net.world
	var water: int = world.find_block("base:water")
	for y in range(4, Y):
		for x in range(-20, 41):
			for z in range(-11, 35):
				server.set_block(Vector3i(x, y, z), water)
		await _wait(0.4)
	await _wait(3.0)

	var row := await _launch("rowboat", Vector3(-22.0, Y + 0.1, -7.5))
	await _hold("")
	await _click(row, Vector3i(1, 1, 0))
	check("klikk på siden tar spilleren om bord: %s" % player.body.pos, player.body.pos.x > -19.5 and player.body.pos.y > Y - 0.4)
	await _wait(1.0)
	check("spilleren står tørt på dørken", player.body.on_ground and not player.body.in_fluid)
	await _shot_at("1_robaat", row, Vector3(6.5, 4.2, 5.5), Vector3(2.4, 0.8, 1.5))
	await _click(row, Vector3i(2, 1, 1))
	var x0: float = _pose(row)["position"].x
	await _keys(1.0, 0.0)
	await _wait(4.0)
	var went: float = _pose(row)["position"].x - x0
	print("  baat: robåten gikk %.1f blokker på ca. 4 s" % went)
	check("robåten ros framover med spilleren", went > 3.0 and absf(player.body.pos.x - _pose(row)["position"].x) < 1.5)
	check("årene vises", main.addon_fx.active_ids().any(func(i: String) -> bool: return ":a" in i))
	await _shot_at("2_ror", row, Vector3(7.0, 3.6, 5.5), Vector3(2.4, 0.9, 1.5))
	await _keys(0.0, 0.0)
	await _keys(0.0, 0.0, true)
	await _keys(0.0, 0.0)

	# Kister i begge de åpne cellene: båten har ikke noe rom igjen, men vannet skal fortsatt ende ved skroget (core-punkt 595).
	for x in [1, 3]:
		world.subgrid_set_block(row, Vector3i(x, 1, 1), world.find_block("base:chest"))
	await _wait(3.0)
	var to_world: Transform3D = player.query.vehicle_transform(row)
	var wet := []
	for x in [1, 3]:
		for z in [0, 2]:
			if not world.dry_at(to_world * Vector3(x + 0.5, 1.1, z + 0.5), 0, false):
				wet.append(Vector3i(x, 1, z))
	check("tørt mellom kistene og skroget: %s" % [wet], wet.is_empty())
	await _shot_at("2b_kister", row, Vector3(2.5, 4.6, 4.2), Vector3(2.5, 0.9, 1.3))
	await _shot_at("2c_kister", row, Vector3(1.0, 3.2, -1.4), Vector3(1.6, 0.9, 1.0))
	for x in [1, 3]:
		world.subgrid_set_block(row, Vector3i(x, 1, 1), 0)

	var motor := await _launch("motorboat", Vector3(-22.0, Y + 0.1, 4.5))
	await _hold("")
	await _click(motor, Vector3i(0, 1, 2))
	await _wait(1.0)
	var deck: Vector3 = player.query.vehicle_transform(motor).affine_inverse() * player.body.pos
	check("om bord i motorbåten, tørt: %s" % deck, absf(deck.y - 1.0) < 0.1 and player.body.on_ground and not player.body.in_fluid)
	await _shot_at("3_motorbaat", motor, Vector3(12.0, 6.5, 9.5), Vector3(4.4, 1.6, 2.5))
	await _shot_at("4_dekk", motor, Vector3(-1.5, 5.5, 2.5), Vector3(5.5, 1.2, 2.5))
	# Kull i kassa, survival, og full gass.
	var chest = game.containers_net.containers.get_or_create(Vector3i(1, 1, 1), "chest", motor)
	check("brenselkassa har 9 plasser", chest.inv.size() == 9)
	chest.inv.add("base:coal", 3)
	var me: Dictionary = game.server.players()[0]
	game.server.commands.run(int(me["cid"]), String(me.get("pid", "")), "gamemode survival")
	await _wait(0.5)
	await _click(motor, Vector3i(5, 1, 2))
	x0 = _pose(motor)["position"].x
	for i in 4:
		await _keys(1.0, 0.0)
		await _keys(0.0, 0.0)
	await _wait(2.0)
	went = _pose(motor)["position"].x - x0
	print("  baat: motorbåten gikk %.1f blokker" % went)
	check("motorbåten går på kull", went > 5.0 and chest.inv.count("base:coal") == 2)
	await _shot_at("5_fart", motor, Vector3(-6.0, 6.0, 9.0), Vector3(3.0, 1.2, 2.5))
	await _keys(0.0, 0.0, false, true)
	await _keys(0.0, 0.0)
	await _wait(5.0)
	await _keys(0.0, 0.0, true)
	await _keys(0.0, 0.0)
	await _wait(1.0)
	# Spilleren bygger om bord: båten veier mer og ligger dypere.
	var y0: float = _pose(motor)["position"].y
	for z in [1, 2, 3]:
		for x in [2, 3, 4]:
			world.subgrid_set_block(motor, Vector3i(x, 1, z), world.find_block("base:oak_planks"))
	await _wait(4.0)
	var deeper: float = y0 - _pose(motor)["position"].y
	print("  baat: 9 planker senker båten %.2f" % deeper)
	check("last senker båten", deeper > 0.15 and deeper < 0.6)
	for z in [1, 2, 3]:
		for x in [2, 3, 4]:
			world.subgrid_set_block(motor, Vector3i(x, 1, z), 0)
	chest.inv.clear() if chest.inv.has_method("clear") else chest.inv.set_stack(0, null)
	await _big(row, game)
	await _stand(Vector3(_pose(row)["position"].x, Y + 0.1, -12.5))
	await _hold(M + "boat_hook")
	_aim(row, Vector3i(1, 1, 0))
	player.item_used.emit(M + "boat_hook", 1, true, Vector3i(1, 1, 0), row)
	check("båtshaken tar opp robåten", await _until(func() -> bool: return _pose(row).is_empty(), 5.0))
	var left := 0
	for x in range(-20, 41):
		for y in range(Y, Y + 12):
			for z in range(-11, 35):
				left += int(server.get_block(Vector3i(x, y, z)) > 0)
	check("ingen blokker ligger igjen (%d)" % left, left == 0)
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(wid)
	print("nb_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)


## Skøyta og lekteren: stå tørt i maskinrommet, slepe, tenne lanternene og fortøye. Til slutt alle fire skrogene samlet.
func _big(row: int, game) -> void:
	var me: Dictionary = game.server.players()[0]
	var cheat := func(line: String) -> void: game.server.commands.run(int(me["cid"]), String(me.get("pid", "")), line)
	cheat.call("gamemode creative")
	var barge := await _launch("barge", Vector3(-22.0, Y + 0.1, 28.5))
	var cutter := await _launch("cutter", Vector3(-9.0, Y + 0.1, 17.5))
	await _shot("0_alle", Vector3(22.0, Y + 17.0, 36.0), Vector3(1.0, Y - 1.0, 11.0))
	for pic in [["6_lekter", barge, Vector3(17.0, 10.0, 14.0), Vector3(6.0, 1.0, 3.5)], ["7_lekter_rom", barge, Vector3(-3.0, 10.0, 3.5), Vector3(6.5, 1.0, 3.5)],
			["8_skoyte", cutter, Vector3(21.0, 9.0, 15.0), Vector3(7.0, 2.8, 3.5)], ["9_skoyte_akter", cutter, Vector3(-7.0, 8.5, -6.0), Vector3(7.0, 2.8, 3.5)],
			["10_skoyte_rom", cutter, Vector3(13.5, 9.0, 3.5), Vector3(7.5, 1.5, 3.5)]]:
		await _shot_at(pic[0], pic[1], pic[2], pic[3])
	await _hold("")
	await _stand(player.query.vehicle_transform(cutter) * Vector3(3.5, 1.05, 3.5))
	await _wait(1.0)
	check("tørt i maskinrommet", player.body.on_ground and not player.body.in_fluid and player.body.pos.y < Y)
	await _shot_at("11_maskinrom", cutter, Vector3(4.6, 1.75, 3.6), Vector3(0.8, 1.3, 2.4))
	await _click(cutter, Vector3i(12, 7, 3))
	await _wait(1.0)
	check("lanternene er tent", _block(cutter, Vector3i(5, 6, 1)) == M + "lantern_red" and _block(cutter, Vector3i(5, 6, 5)) == M + "lantern_green")
	await _hold(M + "rope")
	await _click(cutter, Vector3i(0, 3, 3))
	await _click(barge, Vector3i(12, 2, 3))
	check("slepetauet vises", main.curves.active_ids().size() == 1)
	await _hold("")
	await _click(cutter, Vector3i(4, 3, 3))
	for i in 3:
		await _keys(1.0, 0.0)
		await _keys(0.0, 0.0)
	var x0: float = _pose(barge)["position"].x
	await _wait(6.0)
	var went: float = _pose(barge)["position"].x - x0
	print("  baat: lekteren gikk %.1f blokker på slep" % went)
	check("skøyta sleper lekteren", went > 4.0)
	await _shot_at("12_slep", cutter, Vector3(6.0, 15.0, 26.0), Vector3(-5.0, 1.0, 4.0))
	await _keys(0.0, 0.0, false, true)
	await _wait(6.0)
	await _keys(0.0, 0.0, true)
	await _keys(0.0, 0.0)
	# Fortøy robåten i kanten av dammen.
	await _stand(Vector3(_pose(row)["position"].x, Y + 0.1, -12.5))
	await _hold(M + "rope")
	await _click(row, Vector3i(1, 1, 0))
	var land := Vector3i(int(_pose(row)["position"].x) + 1, Y - 1, -12)
	player.target = { "hit": true, "block": land, "normal": Vector3i.UP, "distance": 2.0, "point": Vector3(land) + Vector3(0.5, 1.0, 0.5) }
	player.block_used.emit("base:grass", land, M + "rope", 0)
	await _wait(5.0)
	check("robåten er fortøyd", main.curves.active_ids().size() == 2)
	await _shot_at("13_fortoyd", row, Vector3(7.5, 3.5, -5.5), Vector3(2.0, 0.8, -1.5))
	cheat.call("time set night")
	await _wait(4.0)
	await _shot_at("15_natt", cutter, Vector3(23.0, 8.0, 15.0), Vector3(6.0, 2.8, 3.5))
	cheat.call("time set day")
	await _hold(M + "rope")
	await _click(row, Vector3i(1, 1, 0))
	await _click(row, Vector3i(1, 1, 0))
