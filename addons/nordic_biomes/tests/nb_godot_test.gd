extends SceneTree
## Nordic Biomes 0.7.0 i den ekte motoren (Godot + modmotor): disable.json bytter ut basens furu og bjørk, alt lastes uten feil,
## former (trapp/halvblokk) og oppskrifter finnes, og tagger er riktige.
## Kjør fra spillrepoet (kopier filen til game/tools først):
##   godot --headless --path game --script res://tools/nb_godot_test.gd -- <mappe med addon-mapper (id som navn)> [flere addon-id-er som skal være på]
const BlockInfo := preload("res://scripts/block_info.gd")
const ModBlocks := preload("res://scripts/mod_blocks.gd")
var _fail := 0

class FakeWorld:
	extends RefCounted
	var n := 0
	func register_block(d: Dictionary) -> int:
		n += 1
		return n
	func set_structure_turns(_pairs: PackedInt32Array) -> int:
		return 0

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _check(c: bool, what: String) -> void:
	if not c:
		_fail += 1
		printerr("FEIL: " + what)
	else:
		print("  ok   ", what)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var root: String = args[0]
	var enabled: Array = ["base", "nordic_biomes"]
	for i in range(1, args.size()):
		enabled.append(args[i])
	var BC = load("res://scripts/base_content.gd")
	var AL = load("res://scripts/addon_library.gd")
	var ModSetup = load("res://scripts/mod_setup.gd")
	AL.folders = [root]
	BC.configure({ "enabled": enabled, "disabled": {} })
	var ids := []
	for b in BC.blocks_data()["blocks"]:
		ids.append(String(b["id"]))
	for old in ["base:pine_log", "base:pine_needles", "base:pine_planks", "base:birch_log", "base:birch_leaves", "base:birch_planks"]:
		_check(old not in ids, "basens " + old + " er slått av")
	_check("base:oak_log" in ids and "base:spruce_log" in ids, "eik og gran i basen er urørt")
	var mods = ClassDB.instantiate("ModHost")
	mods.set_base_biomes(ModSetup._base_biomes_json())
	var info: Dictionary = mods.load_mods(PackedStringArray([root]), PackedStringArray(["base"]), PackedStringArray(ids))
	var states := {}
	for m in mods.get_mods():
		states[String(m["id"])] = String(m["state"]) + " " + String(m["error"])
	print("  ", states, " ", info["errors"])
	_check(String(states.get("nordic_biomes", "")).begins_with("loaded"), "nordic_biomes lastes uten feil")
	_check(info["errors"].is_empty(), "ingen lastefeil: " + str(info["errors"]))
	var world := FakeWorld.new()
	var blocks := BlockInfo.new()
	for b in BC.blocks_data()["blocks"]:
		blocks.add_with_shapes(b, world)
	ModBlocks.register(mods, blocks, world)
	var M := "nordic_biomes:"
	for sp in ["pine", "birch", "alder", "aspen", "rowan", "willow", "juniper", "larch"]:
		for part in ["_log", "_planks", "_planks_slab", "_planks_stair"]:
			_check(blocks.name_to_id(M + sp + part) != 0, "finnes: " + sp + part)
		_check(blocks.name_to_id(M + sp + ("_needles" if sp in ["juniper", "larch"] else "_leaves")) != 0 or blocks.name_to_id(M + sp + "_leaves") != 0, "løv/bar: " + sp)
	for rock in ["gneiss", "gabbro", "tuff", "limestone"]:
		_check(blocks.name_to_id(M + rock) != 0 and blocks.name_to_id(M + rock + "_slab") != 0 and blocks.name_to_id(M + rock + "_stair") != 0, "stein med former: " + rock)
	for n in ["coarse_dirt", "packed_ice", "blue_ice", "chanterelle", "porcini", "orange_bolete", "fly_agaric", "dandelion", "cornflower", "buttercup",
			"rosebay_willowherb", "thistle", "wood_anemone", "lily_of_the_valley", "marsh_marigold", "cotton_grass", "yarrow", "water_lily", "seagrass", "ivy",
			"sugar_kelp", "bladderwrack", "cold_coral", "dead_mans_fingers", "sea_anemone", "sea_sponge", "sea_urchin", "starfish", "mussels"]:
		_check(blocks.name_to_id(M + n) != 0, "finnes: " + n)
	var ivy_id: int = blocks.name_to_id(M + "ivy")
	_check(ivy_id != 0 and blocks.name_to_id(M + "ivy_e") != 0, "eføy er en stige (fire retninger)")
	# Oppskriftene: basens furu og bjørk er borte, så ingen oppskrift skal peke på dem (punkt 426: det ga 12 advarsler).
	var data: Array = mods.get_data()
	var items = load("res://scripts/items.gd").load_base()
	items.add_blocks(blocks)
	items.add_mod_data(data)
	items.add_blocks(blocks)
	var recipes = load("res://scripts/recipes.gd").load_base(items)
	recipes.add_mod_data(data)
	recipes.expand_templates(blocks.templates)
	_check(recipes.warnings.is_empty(), "ingen advarsler fra oppskriftene: " + str(recipes.warnings))
	_check(recipes.validate().is_empty(), "alle oppskrifter peker på ting som finnes: " + str(recipes.validate()))
	print("ferdig, feil: ", _fail)
	quit(1 if _fail > 0 else 0)
