extends Control
## Introduction (au premier lancement) puis écran de chargement.

const GAME := "res://scenes/main.tscn"
const DIR := "res://assets/"
const SEEN := "user://intro_vue"
const SLIDE := 3.5
const PHRASES := [
    "Bienvenue dans le gbonhi !",
    "Abidjan ne dort jamais.",
    "Le quartier a ses propres règles.",
    "Chaque personnage a son histoire.",
    "Prépare-toi à vivre l'aventure.",
]

var _picture: TextureRect
var _music: AudioStreamPlayer
var _skip: Button
var _credit: Control
var _bar: ProgressBar
var _label: Label
var _slide := 0
var _time := 0.0
var _load_time := 0.0
var _loading := false


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var back := ColorRect.new()
    back.color = Color.BLACK
    add_child(back)
    back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _picture = TextureRect.new()
    _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(_picture)
    _picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    if FileAccess.file_exists(SEEN):
        _start_loading()
        return

    _music = AudioStreamPlayer.new()
    add_child(_music)
    if ResourceLoader.exists(DIR + "intro_musique.ogg"):
        _music.stream = load(DIR + "intro_musique.ogg")
        _music.play()

    _skip = Button.new()
    _skip.text = "  PASSER  "
    _skip.add_theme_font_size_override("font_size", 30)
    add_child(_skip)
    _skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
    _skip.pressed.connect(_start_loading)
    _show_slide(1)


func _show_picture(number: int) -> void:
    var path := DIR + "intro_%d.jpg" % number
    if ResourceLoader.exists(path):
        _picture.texture = load(path)
    _picture.modulate = Color(0, 0, 0)
    create_tween().tween_property(_picture, "modulate", Color(1.05, 1.0, 0.94), 0.6)


func _show_slide(number: int) -> void:
    _slide = number
    _time = 0.0
    _show_picture(number)
    if number == 7:
        _show_credit()


func _show_credit() -> void:
    _credit = Control.new()
    _credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_credit)

    # Flou : huit copies pâles se rejoignent, puis le texte net apparaît.
    var target := Vector2(0, size.y - 110)
    for i in 9:
        var text := Label.new()
        text.text = "Créé par Dole"
        text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        text.add_theme_font_size_override("font_size", 56)
        text.add_theme_color_override("font_color", Color(1.0, 0.55, 0.1))
        _credit.add_child(text)
        text.size = Vector2(size.x, 90)
        text.modulate.a = 0.0
        var tween := text.create_tween()
        if i < 8:
            text.position = target + Vector2.from_angle(TAU * i / 8.0) * 45.0
            tween.tween_interval(0.4)
            tween.tween_property(text, "modulate:a", 0.3, 0.2)
            tween.tween_property(text, "position", target, 1.0)
            tween.parallel().tween_property(text, "modulate:a", 0.0, 1.0)
        else:
            text.position = target
            text.add_theme_color_override("font_outline_color", Color.BLACK)
            text.add_theme_constant_override("outline_size", 12)
            tween.tween_interval(1.0)
            tween.tween_property(text, "modulate:a", 1.0, 0.7)

    var flash := ColorRect.new()
    flash.color = Color.WHITE
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _credit.add_child(flash)
    flash.size = size
    flash.modulate.a = 0.0
    var blink := flash.create_tween()
    blink.tween_interval(0.3)
    blink.tween_property(flash, "modulate:a", 1.0, 0.08)
    blink.tween_property(flash, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
    _time += delta
    var zoom := 1.04 + 0.02 * minf(_time, 6.0)
    var side := 1.0 if _slide % 2 == 0 else -1.0
    _picture.pivot_offset = size / 2.0
    _picture.scale = Vector2(zoom, zoom)
    _picture.position.x = side * size.x * 0.004 * (minf(_time, 6.0) - 2.0)

    if _loading:
        _update_loading(delta)
    elif _slide < 7 and _time >= SLIDE:
        _show_slide(_slide + 1)
    elif _slide == 7 and _time >= 5.0:
        _start_loading()


func _start_loading() -> void:
    if _loading:
        return
    _loading = true
    if _music != null:
        _music.stop()
    if _skip != null:
        _skip.queue_free()
    if _credit != null:
        _credit.queue_free()
    var file := FileAccess.open(SEEN, FileAccess.WRITE)
    if file != null:
        file.store_string("1")

    _slide = randi_range(1, 6)
    _time = 0.0
    _show_picture(_slide)

    if ResourceLoader.exists(DIR + "logo.jpg"):
        var logo := TextureRect.new()
        logo.texture = load(DIR + "logo.jpg")
        logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        add_child(logo)
        logo.position = Vector2(30, 30)
        logo.size = Vector2(360, 170)

    var box := VBoxContainer.new()
    add_child(box)
    box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    box.offset_left = 80
    box.offset_right = -80
    box.offset_top = -150
    box.offset_bottom = -40

    _label = Label.new()
    _label.text = PHRASES.pick_random()
    _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label.add_theme_font_size_override("font_size", 34)
    _label.add_theme_color_override("font_outline_color", Color.BLACK)
    _label.add_theme_constant_override("outline_size", 10)
    box.add_child(_label)

    _bar = ProgressBar.new()
    _bar.custom_minimum_size = Vector2(0, 30)
    box.add_child(_bar)

    ResourceLoader.load_threaded_request(GAME)


func _update_loading(delta: float) -> void:
    _load_time += delta
    var progress := []
    var status := ResourceLoader.load_threaded_get_status(GAME, progress)
    if status == ResourceLoader.THREAD_LOAD_LOADED:
        _bar.value = 100.0
        if _load_time > 2.0:
            set_process(false)
            var scene: PackedScene = ResourceLoader.load_threaded_get(GAME)
            get_tree().change_scene_to_packed(scene)
    elif status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        _bar.value = progress[0] * 100.0
    else:
        set_process(false)
        _label.text = "Erreur de chargement du jeu."
