extends SceneTree
## Lays every grid recipe in the real crafting grid (punkt 889) and checks that it gives its own thing.
## Loads the real game with every addon (as dump.gd), then for each shaped/shapeless recipe without time: a player with
## the ingredients, CraftGrid.fill (what ui.fill_recipe and Shift-click in Nordic Recipes use) and the result slot.
## Hand recipes are tried in 2 x 2 (the inventory) when they fit, everything in 3 x 3 at its station.
## Run by rutenett_test.sh.
const Inventory := preload("res://scripts/inventory.gd")
const CraftGrid := preload("res://ui/craft_grid.gd")
var main


class FakePlayer:
	var inventory
	func throw_item(_id: String, _n: int, _data = null) -> void:
		pass


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var folders := ["base"]
	folders.append_array(Array(DirAccess.get_directories_at("user://mods")))
	root.get_node("Worlds").selected = ww.ensure(folders)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.disable_3d = true
	var end := Time.get_ticks_msec() + 200000
	while main.player == null and Time.get_ticks_msec() < end:
		await process_frame
	for i in 120:
		await process_frame
	var screen = main.inventory_screen
	var wrong := PackedStringArray()
	var n := {2: 0, 3: 0}
	for id in screen.recipes.recipes:
		var r = screen.recipes.recipes[id]
		if not r.is_grid() or r.time > 0.0 or r.locked:
			continue
		var provides := {}
		for need in r.needs:
			provides[need] = true
		for size in [2, 3]:
			if size == 2 and (r.station != "hand" or r.width() > 2 or r.height() > 2 or r.grid.size() > 4):
				continue
			var got := _make(screen, r, size, { "station": "hand" if size == 2 else r.station, "tier": 99, "provides": provides })
			n[size] += 1
			if got != "%s x%d" % [r.result, r.count]:
				wrong.append("%s (%d x %d): %s" % [id, size, size, got])
	print("RUTENETT 2x2: %d  3x3: %d  feil: %d" % [n[2], n[3], wrong.size()])
	for w in wrong:
		print("RUTENETT FEIL ", w)
	print("RUTENETT_DONE")
	quit(1 if wrong.size() > 0 else 0)


## What the grid gives when the recipe is laid in by the game, as "id xN".
func _make(screen, r, size: int, ctx: Dictionary) -> String:
	var p := FakePlayer.new()
	p.inventory = Inventory.new(screen.registry, 36)
	var wanted: Array = r.grid.duplicate()
	for row in r.pattern:
		for ch in String(row):
			if ch != " " and ch != ".":
				wanted.append(r.key[ch])
	for sel in wanted:
		var item := String(sel)
		if item.begins_with("#"):
			var members: Array = screen.registry.tag_members(item.substr(1))
			if members.is_empty():
				return "tom merkelapp " + item
			item = String(members[0])
		p.inventory.add(item, 1)
	var g := CraftGrid.new()
	g.setup(screen.registry, screen.recipes, size, size, ctx)
	if not g.fill(r, p):
		return "fikk ikke plass"
	g.update()
	var out = g.result_inv.stack_at(0)
	return "ingenting" if out == null else "%s x%d" % [out.id, out.n]
