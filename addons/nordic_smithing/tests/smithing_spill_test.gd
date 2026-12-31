extends SceneTree
## Nordic Smithing i det ekte spillet (main.tscn, intern server, flat verden) med Nordic Ores og Nordic Machines: oppskriftene for støpte
## hoder, utstyret over stål, reparasjon av rustning, og vinduet til hammerverket. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_smithing:"
const Y := 8 # overflaten i den flate verdenen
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
	failures += int(not ok)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _wait(secs: float) -> void:
	await _until(func() -> bool: return false, secs)


func _put(id: String, cell: Vector3i) -> void:
	server.set_block(cell, world.find_block(id))


func _state(cell: Vector3i, type: String) -> Dictionary:
	var s = world.get_block_state(cell)
	return s.get(type, {}) if s is Dictionary else {}


func _use(cell: Vector3i) -> void:
	player.ui_open = false
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(1.0)


func _picture(name: String) -> void:
	if out != "":
		await process_frame
		root.get_texture().get_image().save_png(out.path_join(name + ".png"))


# Et bilde uten skjermbildene, sett fra `from`.
func _shot(name: String, from: Vector3, at: Vector3) -> void:
	if out == "":
		return
	var hidden: Array = main.find_children("*", "CanvasLayer", true, false).filter(func(n) -> bool: return n.visible)
	for n in hidden:
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	for n in hidden:
		n.visible = true
	cam.queue_free()
	player.camera.make_current()


func _answer(window: String, button: String, row := "") -> void:
	var a := { "window": window, "button": button, "values": {} }
	if row != "":
		a["row"] = row
	load("res://scripts/mod_ui.gd").answer(1, a)
	await _wait(0.8)


func _close() -> void:
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			n.close_all()
	player.ui_open = false


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_machines", "nordic_ores", "nordic_smithing", "nordic_logistics"])
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 40.0))
	if main.player == null:
		quit(1)
		return
	player = main.player
	server = main._host.game.containers_net.world
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)

	_gear()
	await _repair()
	await _hammer()
	await _pipes()

	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("smithing_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)


# Rutenettet på verktøybenken: et støpt hode og kvister.
func _crafts(head: String, sticks: int, station := P + "tool_bench") -> String:
	var bag = load("res://scripts/inventory.gd").new(main.items, 9)
	bag.add(head, 1, 0, 0, 1)
	for i in sticks:
		bag.add("base:stick", 1, 0, (i + 1) * 3, (i + 1) * 3 + 1)
	var cells := []
	for i in 9:
		cells.append(bag.stack_at(i))
	var r = main.recipes.find_craft(cells, 3, 3, { "station": station, "tier": 2 })
	return r.result if r != null else ""


func _gear() -> void:
	var made := { "iron_pickaxe": "base:iron_pickaxe", "copper_axe": "base:copper_axe", "steel_shovel": P + "steel_shovel", "bronze_sword": P + "bronze_sword",
		"cobalt_pickaxe": P + "cobalt_pickaxe", "titanium_sword": P + "titanium_sword", "tungsten_axe": P + "tungsten_axe" }
	for k: String in made:
		var tool := k.get_slice("_", 1)
		var head := P + "cast_" + k + ("_head" if tool != "sword" else "_blade")
		var got := _crafts(head, 1 if tool == "sword" else 2)
		check("støpt hode blir %s (%s)" % [made[k], got], got == made[k])
	check("den vanlige arbeidsbenken setter ikke sammen støpte hoder", _crafts(P + "cast_iron_pickaxe_head", 2, "base:workbench") == "")
	check("tinn har ingen verktøyhoder", not main.items.has_item(P + "cast_tin_axe_head"))
	for l: String in ["cobalt", "titanium", "tungsten"]:
		var by_hand: Array = main.recipes.recipes_for(P + l + "_pickaxe")
		check("%s-hakka må støpes" % l, by_hand.size() == 1 and by_hand[0].station == P + "tool_bench" and by_hand[0].type == "shaped")
	for piece: String in ["helmet", "chestplate", "leggings", "boots"]:
		var d = main.items.get_def(P + "tungsten_" + piece)
		var r: Array = main.recipes.recipes_for(P + "tungsten_" + piece)
		check("wolframrustning: %s heter «%s»" % [piece, main.items.display_name(P + "tungsten_" + piece)], d.armor > 0 and r.size() == 1 and r[0].station == P + "armor_bench")
	print("  ok   navn: ", main.items.display_name(P + "cobalt_axe"), ", ", main.items.display_name(P + "titanium_sword"))


# En slitt titanbrynje repareres på benken for én barre.
func _repair() -> void:
	var bench := Vector3i(6, Y, 0)
	_put(P + "repair_bench", bench)
	player.body.pos = Vector3(6.5, Y + 0.1, 2.5)
	player.inventory.set_stack(player.selected, null)
	player.inventory.add(P + "titanium_chestplate", 1, { "wear": 600 }, player.selected, player.selected + 1)
	player.inventory.add("nordic_ores:titanium_ingot", 2)
	await _wait(1.0)
	await _use(bench)
	await _wait(1.0)
	var s = player.inventory.stack_at(player.selected)
	var wear := int(s.data.get("wear", 0)) if s != null else -1
	check("titanbrynja repareres: slitasje 600 blir %d, %d barre igjen" % [wear, player.inventory.count("nordic_ores:titanium_ingot")],
		wear == 350 and player.inventory.count("nordic_ores:titanium_ingot") == 1)


func _hammer() -> void:
	var at := Vector3i(0, Y, -4)
	_put(P + "press_anvil", at)
	player.body.pos = Vector3(0.5, Y + 0.1, -0.5)
	await _wait(1.0)
	player.inventory.set_stack(player.selected, null)
	await _use(at)
	await _picture("1_vindu_ubygget")
	await _answer(P + "nordic_smithing_press", "preview")
	_close()
	await _wait(0.5)
	await _shot("2_byggetegning", Vector3(3, Y + 2.6, 1), Vector3(0.5, Y + 1.2, -3.5))
	for y in 3:
		for x in [-1, 1]:
			_put(P + "press_frame", at + Vector3i(x, y, 0))
	_put(P + "press_hammer", at + Vector3i(0, 2, 0))
	check("hammerverket er bygget", await _until(func() -> bool: return bool(_state(at, "tnx:multiblock").get("formed", false)), 5.0))
	player.inventory.add("base:iron_ingot", 8)
	player.inventory.add("base:coal", 8)
	await _wait(0.5)
	await _use(at)
	await _answer(P + "nordic_smithing_press", "work", "rod_iron")
	check("valget står på stenger", String(_state(at, "tnx:machine").get("selected", "")) == P + "press_rod_iron")
	await _picture("3_vindu")
	_close()
	_put("nordic_smithing:bellows", at + Vector3i(3, 0, 0))
	_put("nordic_smithing:steel_blower", at + Vector3i(4, 0, 0))
	await _wait(1.0)
	await _shot("4_hammerverk", Vector3(4.5, Y + 2.6, 1), Vector3(1.8, Y + 1.2, -3.5))


# Kiste > extractor > rør > ambolt > rør > inserter > kiste: alle 64 barrene blir stenger, og ingen går tilbake i materøret.
func _pipes() -> void:
	const L := "nordic_logistics:"
	var at := Vector3i(0, Y, -4)
	var chests = main._host.game.containers_net.containers
	var line := ["base:chest", L + "extractor", L + "vacuum_pipe", "", L + "vacuum_pipe", L + "inserter", "base:chest"]
	for i in line.size():
		if line[i] != "":
			_put(line[i], at + Vector3i(0, 0, i - 3))
	var from = chests.get_or_create(at + Vector3i(0, 0, -3), "chest")
	var to = chests.get_or_create(at + Vector3i(0, 0, 3), "chest")
	from.inv.add("base:iron_ingot", 64) # the ingots first: the extractor still lets the coal through (core 850)
	await _wait(8.0)
	from.inv.add("base:coal", 16)
	var rods := func() -> int: return to.inv.count("nordic_machines:rod_iron")
	await _until(func() -> bool: return rods.call() >= 192, 200.0)
	check("rør gjennom ambolten: %d av 192 stenger, %d barrer igjen" % [rods.call(), from.inv.count("base:iron_ingot")], rods.call() == 192)
	await _shot("5_ror_inn", Vector3(3.5, Y + 2.6, -8), Vector3(0.5, Y + 0.8, -4))
	await _shot("6_ror_ut", Vector3(3.5, Y + 2.6, 0), Vector3(0.5, Y + 0.8, -4))
