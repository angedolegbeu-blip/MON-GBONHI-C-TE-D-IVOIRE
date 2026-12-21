extends Control

const NEXT_SCENE := "res://scenes/main.tscn"
const BG_COLOR := Color(0, 0, 0, 1)
const CREDIT_TEXT := "Créé par Dole"
const CREDIT_COLOR := Color(1.0, 0.55, 0.1, 1.0)

var _done := false

func _ready() -> void:
	var vp := get_viewport_rect().size

	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.size = vp
	add_child(bg)

	var logo := TextureRect.new()
	logo.texture = load("res://icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side: float = minf(vp.x, vp.y) * 0.62
	logo.size = Vector2(side, side)
	logo.position = Vector2((vp.x - side) / 2.0, vp.y * 0.5 - side / 2.0 - vp.y * 0.06)
	logo.pivot_offset = logo.size / 2.0
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.6, 0.6)
	add_child(logo)

	var credit := Label.new()
	credit.text = CREDIT_TEXT
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", int(vp.y * 0.06))
	credit.add_theme_color_override("font_color", CREDIT_COLOR)
	credit.size = Vector2(vp.x, vp.y * 0.1)
	credit.position = Vector2(0.0, logo.position.y + side + vp.y * 0.02)
	credit.modulate.a = 0.0
	add_child(credit)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(logo, "modulate:a", 1.0, 1.2)
	tw.tween_property(logo, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(credit, "modulate:a", 1.0, 1.0).set_delay(1.2)
	tw.chain().tween_property(logo, "scale", Vector2(1.08, 1.08), 1.8)
	tw.chain().tween_property(logo, "modulate:a", 0.0, 0.8)
	tw.tween_property(credit, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(_go_next)

func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_go_next()

func _go_next() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file(NEXT_SCENE)
