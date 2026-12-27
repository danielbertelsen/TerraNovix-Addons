extends CanvasLayer
## Alt som legges oppå bildet: logoene og PC-en i hjørnet, pekertekst med strek, og tekstkort.
## Mål er oppgitt for den korteste siden = 1080 punkter, så stående og liggende får like stor skrift.

const LOGO := "res://ui/branding/terranovix_logo.png"
const BE := "res://ui/branding/bertelsen_engineering.png"

var s := 1.0
var size := Vector2.ZERO
var corner: Control
var caption: PanelContainer
var caption_text: Label
var line: Line2D
var dot: Panel
var dim: ColorRect
var scroll: Label
var card: VBoxContainer
var card_logo: TextureRect
var card_text: Label


func setup(spec_line: String) -> void:
	layer = 128
	size = get_viewport().get_visible_rect().size
	s = minf(size.x, size.y) / 1080.0
	dim = ColorRect.new()
	dim.size = size
	add_child(dim)

	scroll = Label.new()
	scroll.add_theme_font_size_override("font_size", int(30 * s))
	scroll.add_theme_color_override("font_color", Color(0.62, 0.85, 1.0, 0.45))
	scroll.position.x = size.x * 0.06
	add_child(scroll)

	line = Line2D.new()
	line.width = 4 * s
	line.default_color = Color.WHITE
	add_child(line)
	dot = Panel.new()
	dot.add_theme_stylebox_override("panel", _box(Color.WHITE, 12 * s, 0))
	dot.size = Vector2(22, 22) * s
	add_child(dot)

	caption = PanelContainer.new()
	caption.add_theme_stylebox_override("panel", _box(Color(0.04, 0.07, 0.12, 0.82), 14 * s, 26 * s))
	caption_text = _label(48, size.x * 0.8)
	caption.add_child(caption_text)
	add_child(caption)

	card = VBoxContainer.new()
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override("separation", int(40 * s))
	card.size = size
	card_logo = _picture(LOGO, Vector2(minf(1100 * s, size.x * 0.85), 320 * s))
	card_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(card_logo)
	card_text = _label(56, size.x * 0.78)
	card_text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(card_text)
	add_child(card)

	# hjørnet oppe til høyre: begge logoene på lys bunn (den ene er mørkeblå), PC-en under
	var box := VBoxContainer.new()
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.85), 10 * s, 8 * s))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(14 * s))
	row.add_child(_picture(LOGO, Vector2(230, 72) * s))
	row.add_child(_picture(BE, Vector2(106, 72) * s))
	plate.add_child(row)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(plate)
	var pc := _label(22, 0)
	pc.text = spec_line
	pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pc.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(pc)
	add_child(box)
	corner = box
	corner.reset_size()


## `t` er sekunder inn i opptaket, `mark` punktet i bildet teksten peker på (INF: ingen strek).
func show_shot(shot: Dictionary, t: float, mark: Vector2) -> void:
	var seconds := float(shot["seconds"])
	var wide_corner := corner.get_combined_minimum_size().x
	corner.position = Vector2(size.x - wide_corner - 24 * s, 24 * s)
	if shot.has("corner_at"): # midten og toppen av hjørnet, i andeler av bildet: opptak av vinduer har knapper oppe til høyre
		corner.position = Vector2(size.x * float(shot["corner_at"][0]) - wide_corner * 0.5, size.y * float(shot["corner_at"][1]))
	for c: Control in corner.get_children():
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if shot.has("corner_at") else Control.SIZE_SHRINK_END
	var fade := clampf(minf(t / 0.4, (seconds - t) / 0.4), 0.0, 1.0)
	var is_card: bool = shot.has("card") or shot.get("logo", false)
	dim.color = Color(0.02, 0.04, 0.08, float(shot.get("dim", 0.55 if is_card else 0.0)))
	scroll.visible = shot.has("scroll")
	if scroll.visible:
		var lines: Array = shot["scroll"]
		if scroll.text == "":
			scroll.text = "\n".join(PackedStringArray(lines))
		scroll.modulate.a = fade
		scroll.position.y = size.y * 0.1 - t * 260.0 * s
	card.visible = is_card
	card.modulate.a = fade
	card.position.y = size.y * float(shot.get("card_y", 0.0)) # opp eller ned fra midten, i andeler av bildet
	card_logo.visible = bool(shot.get("logo", false))
	card_text.visible = shot.has("card")
	card_text.text = str(shot.get("card", ""))
	var has_text := shot.has("text")
	caption.visible = has_text
	caption.modulate.a = fade
	if has_text:
		caption_text.text = shot["text"]
		var wide := caption_text.get_theme_font("font").get_string_size(shot["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, caption_text.get_theme_font_size("font_size")).x
		caption_text.custom_minimum_size.x = minf(wide + 8 * s, size.x * 0.8)
		caption.reset_size()
		var w := caption.get_combined_minimum_size()
		var at: Array = shot.get("text_at", [0.5, 0.84])
		caption.position = Vector2(size.x * float(at[0]) - w.x * 0.5, size.y * float(at[1]) - w.y * 0.5)
	var pointing := has_text and mark != Vector2.INF
	line.visible = pointing
	dot.visible = pointing
	if pointing:
		line.points = PackedVector2Array([Vector2(size.x * 0.5, caption.position.y), mark])
		dot.position = mark - dot.size * 0.5
		line.modulate.a = fade
		dot.modulate.a = fade


func _label(points: float, width: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", int(points * s))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", int(points * s / 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
	return l


func _picture(path: String, box: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = box
	return t


func _box(color: Color, radius: float, margin: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(int(radius))
	b.set_content_margin_all(margin)
	return b
