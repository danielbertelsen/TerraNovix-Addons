extends SceneTree
## Nordic Building Blocks i den ekte motoren (Godot + modmotor): lasting uten feil, materialvarianter, former, farger og oppskrifter.
## Kjør fra spillrepoet: godot --headless --path game --script <denne filen> -- <mappe med addon-mapper (id som navn)>
const BlockInfo := preload("res://scripts/block_info.gd")
const ModBlocks := preload("res://scripts/mod_blocks.gd")
const ItemRegistry := preload("res://scripts/items.gd")
const RecipeRegistry := preload("res://scripts/recipes.gd")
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

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var root: String = args[0]
	var base_blocks: Array = load("res://scripts/base_content.gd").blocks_data()["blocks"]
	var names := PackedStringArray()
	for b in base_blocks:
		names.append(String(b["id"]))
	var mods = ClassDB.instantiate("ModHost")
	var info: Dictionary = mods.load_mods(PackedStringArray([root]), PackedStringArray(), names)
	_check(info["errors"].is_empty(), "ingen lastefeil: " + str(info["errors"]))
	var world := FakeWorld.new()
	var blocks := BlockInfo.new()
	for b in base_blocks:
		blocks.add_with_shapes(b, world)
	ModBlocks.register(mods, blocks, world)
	var M := "nordic_building_blocks:"
	var ids := func(n: String) -> int: return blocks.name_to_id(M + n)
	# tre: malene blir én blokk per treslag
	for t in ["hatch", "gate", "bark_block", "stripped_log"]:
		var tpl: Dictionary = blocks.templates.get(M + t, {})
		_check(tpl.get("variants", {}).size() == 4, t + ": fire treslag: " + str(tpl.get("variants", {}).keys()))
	for n in ["hatch_oak", "hatch_spruce", "gate_birch", "gate_pine", "stripped_log_oak", "stripped_log_pine", "bark_block_spruce"]:
		_check(ids.call(n) != 0, "finnes: " + n)
	var grind = blocks.get_info(ids.call("gate_birch")) # punkt 900
	_check(grind != null and grind.gate and grind.boxes.size() > 1, "grinda er en grind, ikke en dør")
	for n in ["sign_oak", "wall_sign_pine", "painting", "large_painting", "item_frame"]: # punkt 808
		_check(ids.call(n) != 0, "finnes: " + n)
	var Dis = load("res://scripts/disable.gd") # punkt 808: addonens utgaver erstatter basens
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("nordic_building_blocks/disable.json")))
	_check("base:sign" in own.get("blocks", []) and "base:item_frame_item" in own.get("items", []), "basens skilt og ramme er slått av")
	var sl := blocks.get_info(ids.call("stripped_log_oak"))
	var lg := blocks.get_info(blocks.name_to_id("base:oak_log"))
	if sl != null and lg != null:
		_check(sl.tex_ids == [lg.tex_ids[1] if lg.tex_ids.size() > 1 else lg.tex_ids[0]] or sl.tex_ids.size() >= 1, "avbarket stokk har tekstur: " + str(sl.tex_ids) + " mot " + str(lg.tex_ids))
		print("stripped tex ", sl.tex_ids, " log tex ", lg.tex_ids)
	# stein: form, trapp, halvblokk og mur
	for s in ["cobblestone", "mossy_cobblestone", "polished_stone", "polished_granite", "polished_slate", "polished_basalt", "bricks", "mossy_stone_bricks",
			"cracked_stone_bricks", "chiseled_stone_bricks", "granite_bricks", "basalt_bricks", "smooth_sandstone", "cut_sandstone", "chiseled_sandstone", "slate_tiles"]:
		_check(ids.call(s) != 0, "finnes: " + s)
		_check(ids.call(s + "_slab") != 0, "halvblokk: " + s)
		_check(ids.call(s + "_stair") != 0, "trapp: " + s)
		_check(ids.call(s + "_wall") != 0, "mur: " + s)
		_check(ids.call(s + "_wall_cn") != 0, "mur kobler: " + s)
	var cb := blocks.get_info(ids.call("cobblestone"))
	_check(cb != null and cb.tint != Color.WHITE, "kampestein har tint " + str(cb.tint if cb != null else "?"))
	var sw := blocks.get_info(ids.call("cobblestone_slab"))
	_check(sw != null and sw.tint == cb.tint, "halvblokka arver tint")
	for m in ["stone", "granite", "slate", "basalt", "sandstone"]:
		_check(ids.call("rock_wall_" + m) != 0, "bergartsmur: " + m)
	# farger
	var dyes := ["red", "orange", "yellow", "lime", "green", "cyan", "light_blue", "blue", "purple", "magenta", "pink", "brown", "black", "gray", "light_gray", "white"]
	for k in ["wool", "carpet", "glass", "pane", "terracotta", "concrete"]:
		for d in dyes:
			_check(ids.call(k + "_" + d) != 0, "finnes: " + k + "_" + d)
	var gl := blocks.get_info(ids.call("glass_red"))
	_check(gl != null and gl.tint.a < 1.0, "farget glass er delvis gjennomsiktig: " + str(gl.tint if gl != null else "?"))
	var cp := blocks.get_info(ids.call("carpet_red"))
	_check(cp != null and cp.boxes.size() == 1, "teppe er en flat boks")
	_check(ids.call("pane_red_cn") != 0, "glassrute kobler")
	# møbler og yrkesblokker (punkt 405)
	for t in ["table", "bench", "shelf"]:
		var tp: Dictionary = blocks.templates.get(M + t, {})
		_check(tp.get("variants", {}).size() == 4, t + ": ett sett per treslag: " + str(tp.get("variants", {}).keys()))
		_check(ids.call(t + "_oak") != 0 and ids.call(t + "_spruce") != 0, "finnes: " + t + "_oak, " + t + "_spruce")
	for n in ["bookshelf", "hay_bale", "scaffolding", "iron_bars", "chain", "candle", "stonecutter_bench", "spinning_wheel", "lectern"]:
		_check(ids.call(n) != 0, "finnes: " + n)
	var tb := blocks.get_info(ids.call("table_oak"))
	_check(tb != null and tb.boxes.size() == 5, "bordet er fem bokser (plate og fire bein)")
	var sc := blocks.get_info(ids.call("scaffolding"))
	_check(sc != null and sc.climb, "stillaset kan klatres")
	_check(ids.call("iron_bars_cn") != 0, "jernrist kobler")
	# karmvinduene kan snus: øst/vest står på tvers av nord/sør
	for n in ["framed_window", "framed_window_muntins", "framed_window_sill", "framed_window_complete"]:
		for turn in ["", "_rw", "_rn", "_re"]:
			var fw := blocks.get_info(ids.call(n + turn))
			_check(fw != null, "finnes: " + n + turn)
			if fw != null:
				var b: Array = fw.boxes[0]
				var size: Vector3 = Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2])
				_check((size.x < 0.1) == (turn in ["_rw", "_re"]) and (size.z < 0.1) == (turn in ["", "_rn"]), "retning: " + n + turn + " " + str(size))
	# senger, bannere og lykter (punkt 792)
	for d in dyes:
		var bed := blocks.get_info(ids.call("bed_" + d))
		_check(bed != null and bed.bed_group == M + "bed_" + d and ids.call("bed_" + d + "_hs") != 0, "seng i to deler: " + d)
		for n in ["banner_" + d, "wall_banner_" + d]:
			_check(ids.call(n) != 0 and ids.call(n + "_rw") != 0 and ids.call(n + "_rn") != 0, "banner som kan snus: " + n)
	_check(ids.call("lantern") != 0 and ids.call("hanging_lantern") != 0, "lyktene finnes")
	# oppskrifter og merkelapper
	var items = ItemRegistry.load_base()
	items.add_blocks(blocks)
	var data: Array = mods.get_data()
	items.add_mod_data(data)
	items.add_blocks(blocks)
	for tid in blocks.templates:
		items.add_tags({ tid: blocks.templates[tid]["variants"].values() })
	var recipes = RecipeRegistry.load_base(items)
	recipes.add_mod_data(data)
	recipes.expand_templates(blocks.templates)
	var bad: Array = recipes.validate()
	_check(bad.is_empty(), "oppskriftene er gyldige: " + str(bad))
	_check(recipes.recipes.has(M + "hatch/oak_planks") or recipes.recipes.has(M + "hatch/oak"), "falluke-oppskrift per treslag: " + str(recipes.recipes.keys().filter(func(k): return k.begins_with(M + "hatch"))))
	print("oppskrifter totalt: ", recipes.recipes.size(), " lasteinfo: ", info.keys(), " ", info.get("warnings", []))
	var with_farming: bool = recipes.recipes.has(M + "dye_wool_red")
	print("fargeoppskrifter (krever Nordic Farming): ", with_farming)
	if with_farming:
		var rr = recipes.recipes[M + "dye_wool_red"]
		_check(rr.result == M + "wool_red" and rr.count == 4, "ullfarging: " + str(rr.result))
	for r in ["wool_white", "carpet_white", "glass_white", "pane_white", "terracotta_white", "cobblestone", "chiseled_stone_bricks", "rock_wall", "bark_block", "gate"]:
		var found := false
		for k in recipes.recipes.keys():
			if String(k).begins_with(M + r) or String(k).begins_with(M + "smelt_" + r):
				found = true
		_check(found, "oppskrift finnes: " + r)
	for r in ["bed_red", "banner_red", "wall_banner_red", "lantern", "hanging_lantern", "table", "bench", "shelf", "bookshelf", "hay_bale", "scaffolding", "iron_bars", "chain", "stonecutter_bench", "spinning_wheel", "lectern", "cut_polished_stone", "cut_stone_bricks"]:
		var f2 := false
		for k in recipes.recipes.keys():
			if String(k).begins_with(M + r):
				f2 = true
		_check(f2, "oppskrift finnes: " + r)
	var cut = recipes.recipes.get(M + "cut_polished_stone")
	_check(cut != null and cut.needs.has("stonecutting"), "stenhogging krever modulen stonecutting")
	if recipes.recipes.has(M + "candle"):
		print("stearin og rokke-oppskrifter lastet (Animals er med)")
	_check(items.tag_members("#nordic_building_blocks:wool").size() == 16, "ullmerkelapp har 16: " + str(items.tag_members("#nordic_building_blocks:wool").size()))
	for l in mods.get_log() if mods.has_method("get_log") else []:
		print("mod-logg: ", l)
	print("FEIL: " + str(_fail) if _fail > 0 else "OK")
	quit(1 if _fail > 0 else 0)
