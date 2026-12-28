extends Control
## Commandes tactiles : joystick, caméra, boutons d'action, argent et menu pause.

const SAVE_PATH := "user://sauvegarde.cfg"
const ORANGE := Color(0.97, 0.5, 0.0)
const GREEN := Color(0.0, 0.62, 0.38)
const GOLD := Color(1.0, 0.8, 0.25)
const CARD := Color(0.09, 0.11, 0.17, 0.97)
const SOFT := Color(0.68, 0.72, 0.82)
## Lieux fixes. Les nouvelles constructions se déclarent dans le groupe "lieux".
const PLACES := [
    ["Yopougon", Vector2(150, 70), ORANGE],
]

const JOY_RADIUS := 110.0
const JUMP_RADIUS := 70.0
const BTN_RADIUS := 60.0

var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var jump_requested := false
var shoot_requested := false
var punch_requested := false
var sprint_held := false
var pc := false        # vrai sur ordinateur (voir pc.gd)
var money := 0
var volume := 1.0
var menu_open := false
var dialogue := false  # un dialogue ou un choix de l'histoire est affiché
var total_money := 0   # somme cumulée de tout l'argent gagné
var friends := 0       # augmentera avec add_friend()
var brightness := 1.0

var _viewport: SubViewport
var _avatar: Node3D
var _spin := 0.0
var _spin_touch := -1
var _slider_touch := -1
var _slider := ""

var _move_touch := -1
var _look_touch := -1
var _jump_touch := -1
var _shoot_touch := -1
var _punch_touch := -1
var _sprint_touch := -1
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if get_parent() is CanvasLayer:
        get_parent().layer = 10  # le menu passe au-dessus des autres textes
    _load()
    _apply_volume()


func _process(delta: float) -> void:
    if menu_open and _avatar != null and _spin_touch == -1:
        _spin += delta * 0.6
    if _avatar != null:
        _avatar.rotation.y = _spin
    queue_redraw()


func consume_look() -> Vector2:
    var d := look_delta
    look_delta = Vector2.ZERO
    return d


func consume_jump() -> bool:
    var j := jump_requested
    jump_requested = false
    return j


func consume_shoot() -> bool:
    var v := shoot_requested
    shoot_requested = false
    return v


func consume_punch() -> bool:
    var v := punch_requested
    punch_requested = false
    return v


func add_money(amount: int) -> void:
    money += amount
    total_money += maxi(amount, 0)
    _save()


func add_friend() -> void:
    friends += 1
    _save()


func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("joueur", "argent", money)
    cfg.set_value("joueur", "cumul", total_money)
    cfg.set_value("joueur", "amis", friends)
    cfg.set_value("reglages", "volume", volume)
    cfg.set_value("reglages", "luminosite", brightness)
    cfg.save(SAVE_PATH)


func _load() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    money = cfg.get_value("joueur", "argent", 0)
    total_money = cfg.get_value("joueur", "cumul", 0)
    friends = cfg.get_value("joueur", "amis", 0)
    volume = cfg.get_value("reglages", "volume", 1.0)
    brightness = cfg.get_value("reglages", "luminosite", 1.0)


func _screen_size() -> Vector2:
    return get_viewport_rect().size


func _jump_center() -> Vector2:
    return _screen_size() - Vector2(140, 150)


func _shoot_center() -> Vector2:
    return _screen_size() - Vector2(300, 120)


func _punch_center() -> Vector2:
    return _screen_size() - Vector2(140, 310)


func _sprint_center() -> Vector2:
    return _screen_size() - Vector2(290, 270)


func _menu_button() -> Rect2:
    return Rect2(_screen_size().x - 100, 20, 80, 80)


func _panel() -> Rect2:
    return Rect2(_screen_size() / 2 - Vector2(600, 330), Vector2(1200, 660))


func _at(x: float, y: float, w: float, h: float) -> Rect2:
    return Rect2(_panel().position + Vector2(x, y), Vector2(w, h))


func _avatar_card() -> Rect2:
    return _at(24, 96, 340, 540)


func _money_card() -> Rect2:
    return _at(384, 96, 390, 150)


func _friends_card() -> Rect2:
    return _at(384, 262, 390, 100)


func _settings_card() -> Rect2:
    return _at(384, 378, 390, 258)


func _compass_card() -> Rect2:
    return _at(794, 96, 382, 540)


func _volume_bar() -> Rect2:
    return _at(410, 466, 338, 16)


func _light_bar() -> Rect2:
    return _at(410, 566, 338, 16)


func _resume_button() -> Rect2:
    return _at(906, 20, 270, 60)


func _player() -> Node3D:
    var layer := get_parent()
    if layer == null or layer.get_parent() == null:
        return null
    return layer.get_parent().get_node_or_null("Player")


## Petite scène à part qui affiche une copie du personnage.
func _make_preview() -> void:
    var player := _player()
    if player == null or player.get("_model") == null:
        return
    if _viewport == null:
        _viewport = SubViewport.new()
        _viewport.size = Vector2i(340, 440)
        _viewport.own_world_3d = true
        _viewport.transparent_bg = true
        add_child(_viewport)
        var cam := Camera3D.new()
        cam.position = Vector3(0, 1.15, 3.1)
        cam.fov = 45.0
        _viewport.add_child(cam)
        var sun := DirectionalLight3D.new()
        sun.rotation_degrees = Vector3(-30, 25, 0)
        sun.light_energy = 1.4
        _viewport.add_child(sun)
    if _avatar != null:
        _avatar.queue_free()
    _avatar = Node3D.new()
    _viewport.add_child(_avatar)
    var model: Node3D = player.get("_model").duplicate()
    model.rotation = Vector3(0, PI, 0)
    model.visible = true
    for limb in model.get_children():
        if not limb is MeshInstance3D:
            limb.rotation = Vector3.ZERO
    _avatar.add_child(model)
    _spin = 0.0


func _set_menu(open: bool) -> void:
    menu_open = open
    get_tree().paused = open
    _spin_touch = -1
    _slider_touch = -1
    if open:
        _make_preview()
    else:
        _save()
    if _viewport != null:
        _viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open else SubViewport.UPDATE_DISABLED
    _move_touch = -1
    _look_touch = -1
    _jump_touch = -1
    _shoot_touch = -1
    _punch_touch = -1
    _sprint_touch = -1
    move_vector = Vector2.ZERO
    look_delta = Vector2.ZERO
    sprint_held = false
    jump_requested = false
    shoot_requested = false
    punch_requested = false


func _apply_volume() -> void:
    AudioServer.set_bus_mute(0, volume <= 0.01)
    AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))


func _move_slider(x: float) -> void:
    var bar := _volume_bar() if _slider == "volume" else _light_bar()
    var value := clampf((x - bar.position.x) / bar.size.x, 0.0, 1.0)
    if _slider == "volume":
        volume = value
        _apply_volume()
    else:
        brightness = lerpf(0.4, 1.0, value)


func _press(index: int, pos: Vector2) -> void:
    if menu_open:
        if _resume_button().has_point(pos):
            _set_menu(false)
        elif _volume_bar().grow(28).has_point(pos):
            _slider = "volume"
            _slider_touch = index
            _move_slider(pos.x)
        elif _light_bar().grow(28).has_point(pos):
            _slider = "lumiere"
            _slider_touch = index
            _move_slider(pos.x)
        elif _avatar_card().has_point(pos):
            _spin_touch = index
        return
    var half := _screen_size().x * 0.5
    if _menu_button().has_point(pos):
        _set_menu(true)
    elif pc:
        if _look_touch == -1:
            _look_touch = index
    elif _jump_center().distance_to(pos) <= JUMP_RADIUS:
        _jump_touch = index
        jump_requested = true
    elif _shoot_center().distance_to(pos) <= BTN_RADIUS:
        _shoot_touch = index
        shoot_requested = true
    elif _punch_center().distance_to(pos) <= BTN_RADIUS:
        _punch_touch = index
        punch_requested = true
    elif _sprint_center().distance_to(pos) <= BTN_RADIUS:
        _sprint_touch = index
        sprint_held = true
    elif _move_touch == -1 and pos.x < half:
        _move_touch = index
        _joy_center = pos
        _joy_pos = pos
    elif _look_touch == -1 and pos.x >= half:
        _look_touch = index


func _release(index: int) -> void:
    if index == _spin_touch:
        _spin_touch = -1
    if index == _slider_touch:
        _slider_touch = -1
        _save()
    if index == _move_touch:
        _move_touch = -1
        move_vector = Vector2.ZERO
    elif index == _look_touch:
        _look_touch = -1
    elif index == _jump_touch:
        _jump_touch = -1
    elif index == _shoot_touch:
        _shoot_touch = -1
    elif index == _punch_touch:
        _punch_touch = -1
    elif index == _sprint_touch:
        _sprint_touch = -1
        sprint_held = false


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var t: InputEventScreenTouch = event
        if t.pressed:
            _press(t.index, t.position)
        else:
            _release(t.index)
    elif event is InputEventScreenDrag:
        var d: InputEventScreenDrag = event
        if d.index == _spin_touch:
            _spin += d.relative.x * 0.012
        elif d.index == _slider_touch:
            _move_slider(d.position.x)
        elif d.index == _move_touch:
            _joy_pos = d.position
            move_vector = ((_joy_pos - _joy_center) / JOY_RADIUS).limit_length(1.0)
        elif d.index == _look_touch:
            look_delta += d.relative


func _text(rect: Rect2, label: String) -> void:
    var pos := Vector2(rect.position.x, rect.get_center().y + 9)
    draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, Color.WHITE)


func _box(rect: Rect2, label: String, color: Color) -> void:
    draw_rect(rect, color)
    _text(rect, label)


func _round(center: Vector2, radius: float, label: String, color: Color, held: bool) -> void:
    draw_circle(center, radius, Color(color, 0.85 if held else 0.5))
    draw_arc(center, radius, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 3.0)
    _text(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), label)


func _card(rect: Rect2, color: Color, border: Color, radius := 22) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)
    draw_style_box(style, rect)


func _write(pos: Vector2, label: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
    draw_string(ThemeDB.fallback_font, pos, label, align, width, size, color)


func _money_text(value: int) -> String:
    var digits := str(value)
    var out := ""
    for i in digits.length():
        if i > 0 and (digits.length() - i) % 3 == 0:
            out += " "
        out += digits[i]
    return out + " FCFA"


func _draw_slider(bar: Rect2, label: String, value: float, shown: int, color: Color) -> void:
    _write(bar.position + Vector2(0, -20), label, 22, Color.WHITE)
    _write(bar.position + Vector2(0, -20), "%d %%" % shown, 22, color, bar.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
    _card(bar, Color(1, 1, 1, 0.12), Color.TRANSPARENT, 8)
    _card(Rect2(bar.position, Vector2(maxf(bar.size.x * value, 16.0), bar.size.y)), color, Color.TRANSPARENT, 8)
    var knob := bar.position + Vector2(bar.size.x * value, bar.size.y / 2)
    draw_circle(knob, 19.0, Color.WHITE)
    draw_circle(knob, 10.0, color)


## Cap de la caméra : 0 = nord (-Z), 90° = est (+X).
func _heading() -> float:
    var cam := get_viewport().get_camera_3d()
    if cam == null:
        return 0.0
    var f := -cam.global_transform.basis.z
    return atan2(f.x, -f.z)


func _dir(angle: float) -> Vector2:
    return Vector2(sin(angle), -cos(angle))


func _draw_compass_icon(c: Vector2, r: float) -> void:
    draw_arc(c, r, 0.0, TAU, 24, GOLD, 3.0, true)
    draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r + 3), c + Vector2(5, 0), c + Vector2(-5, 0)]), Color(0.95, 0.25, 0.2))
    draw_colored_polygon(PackedVector2Array([c + Vector2(0, r - 3), c + Vector2(5, 0), c + Vector2(-5, 0)]), Color.WHITE)


## Tous les lieux connus, du plus proche au plus lointain.
func _places_near(here: Vector2) -> Array:
    var list: Array = PLACES.duplicate()
    # constructions déclarées : meta "nom" (et "couleur" si voulu)
    for node in get_tree().get_nodes_in_group("lieux"):
        if node is Node3D and node.has_meta("nom"):
            var p: Vector3 = node.global_position
            list.append([node.get_meta("nom"), Vector2(p.x, p.z), node.get_meta("couleur", Color(0.2, 0.7, 1.0))])
    # le stade est reconnu automatiquement, où qu'on le déplace
    var main := get_parent().get_parent()
    for node in main.get_children():
        var script: Script = node.get_script()
        if script != null and script.resource_path.ends_with("/stadium.gd"):
            list.append(["Stade", Vector2(node.global_position.x, node.global_position.z), Color(1.0, 0.25, 0.5)])
    list.sort_custom(func(a, b): return here.distance_squared_to(a[1]) < here.distance_squared_to(b[1]))
    return list


func _draw_compass() -> void:
    var card := _compass_card()
    _card(card, CARD, Color(1, 1, 1, 0.08))
    _draw_compass_icon(card.position + Vector2(36, 36), 17.0)
    _write(card.position + Vector2(66, 45), "BOUSSOLE", 24, Color.WHITE)
    var c := card.position + Vector2(card.size.x / 2, 242)
    var r := 150.0
    draw_circle(c, r + 12, Color(GOLD, 0.9))
    draw_circle(c, r + 5, Color(0.05, 0.06, 0.1))
    for i in 72:
        var d := _dir(TAU * i / 72.0)
        var long := 16.0 if i % 9 == 0 else 7.0
        draw_line(c + d * (r - long), c + d * r, Color(1, 1, 1, 0.55), 2.0, true)
    var names := ["N", "E", "S", "O"]
    for i in 4:
        var p := c + _dir(TAU * i / 4.0) * (r - 42)
        _write(p + Vector2(-30, 14), names[i], 40, Color(1.0, 0.35, 0.3) if i == 0 else Color.WHITE, 60, HORIZONTAL_ALIGNMENT_CENTER)
    var h := _heading()
    var tip := _dir(h)
    var side := tip.orthogonal() * 14.0
    draw_colored_polygon(PackedVector2Array([c + tip * 82, c + side, c - side]), ORANGE)
    draw_colored_polygon(PackedVector2Array([c - tip * 60, c + side, c - side]), Color(0.75, 0.78, 0.86))
    draw_circle(c, 11.0, GOLD)
    var player := _player()
    var words := ["NORD", "NORD-EST", "EST", "SUD-EST", "SUD", "SUD-OUEST", "OUEST", "NORD-OUEST"]
    var sector := posmod(roundi(h / (TAU / 8.0)), 8)
    _write(card.position + Vector2(0, 440), "Tu regardes vers : " + words[sector], 24, GOLD, card.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    if player == null:
        return
    var here := Vector2(player.global_position.x, player.global_position.z)
    var y := 470.0
    for place in _places_near(here).slice(0, 3):
        var to: Vector2 = place[1] - here
        var p := c + _dir(atan2(to.x, -to.y)) * (r + 8)
        draw_circle(p, 9.0, Color.WHITE)
        draw_circle(p, 6.0, place[2])
        draw_circle(card.position + Vector2(96, y - 7), 7.0, place[2])
        _write(card.position + Vector2(114, y), "%s : %d m" % [place[0], roundi(to.length())], 22, Color.WHITE)
        y += 30.0


func _draw_menu() -> void:
    draw_rect(Rect2(Vector2.ZERO, _screen_size()), Color(0.01, 0.02, 0.06, 0.78))
    var panel := _panel()
    _card(panel, Color(0.05, 0.065, 0.11, 0.97), Color(GOLD, 0.5), 30)
    _write(panel.position + Vector2(30, 64), "MON GBONHI  •  PAUSE", 36, Color.WHITE)

    _card(_resume_button(), GREEN, Color(1, 1, 1, 0.5), 30)
    _write(_resume_button().position + Vector2(0, 40), "▶  REPRENDRE", 26, Color.WHITE, _resume_button().size.x, HORIZONTAL_ALIGNMENT_CENTER)

    var avatar := _avatar_card()
    _card(avatar, CARD, Color(ORANGE, 0.6))
    var feet := avatar.position + Vector2(avatar.size.x / 2, 420)
    draw_set_transform(feet, 0.0, Vector2(1.0, 0.28))
    draw_circle(Vector2.ZERO, 120.0, Color(ORANGE, 0.25))
    draw_arc(Vector2.ZERO, 120.0, 0.0, TAU, 48, ORANGE, 5.0, true)
    draw_set_transform(Vector2.ZERO)
    if _viewport != null:
        draw_texture_rect(_viewport.get_texture(), Rect2(avatar.position + Vector2(0, 30), Vector2(340, 440)), false)
    _write(avatar.position + Vector2(0, 42), "MON PERSONNAGE", 24, Color.WHITE, avatar.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    _write(avatar.position + Vector2(0, 512), "◀  Glisse pour tourner à 360°  ▶", 20, SOFT, avatar.size.x, HORIZONTAL_ALIGNMENT_CENTER)

    var cash := _money_card()
    _card(cash, CARD, Color(GOLD, 0.6))
    var coin := cash.position + Vector2(52, 62)
    draw_circle(coin, 30.0, GOLD)
    draw_arc(coin, 22.0, 0.0, TAU, 32, Color(0.7, 0.5, 0.05), 3.0, true)
    _write(coin + Vector2(-20, 11), "F", 30, Color(0.45, 0.3, 0.0), 40, HORIZONTAL_ALIGNMENT_CENTER)
    _write(cash.position + Vector2(98, 48), "ARGENT CUMULÉ", 20, SOFT)
    _write(cash.position + Vector2(98, 90), _money_text(total_money), 34, GOLD)
    _write(cash.position + Vector2(24, 132), "En poche : " + _money_text(money), 20, Color.WHITE)

    var pals := _friends_card()
    _card(pals, CARD, Color(GREEN, 0.7))
    for x in [40.0, 66.0]:
        draw_circle(pals.position + Vector2(x, 38), 13.0, GREEN)
        _card(Rect2(pals.position + Vector2(x - 17, 53), Vector2(34, 24)), GREEN, Color(0.05, 0.06, 0.1), 12)
    _write(pals.position + Vector2(104, 60), "MES AMIS", 24, Color.WHITE)
    _write(pals.position + Vector2(0, 68), str(friends), 48, GREEN, pals.size.x - 30, HORIZONTAL_ALIGNMENT_RIGHT)

    var settings := _settings_card()
    _card(settings, CARD, Color(1, 1, 1, 0.08))
    _write(settings.position + Vector2(24, 36), "RÉGLAGES", 24, Color.WHITE)
    _draw_slider(_volume_bar(), "Volume", volume, roundi(volume * 100.0), ORANGE)
    _draw_slider(_light_bar(), "Luminosité", (brightness - 0.4) / 0.6, roundi(brightness * 100.0), GOLD)

    _draw_compass()


func _plaque_or(rect: Rect2, texte: String) -> void:
    var or_metal := preload("res://scripts/or_metal.gd")
    draw_texture_rect(or_metal.plaque(int(rect.size.x), int(rect.size.y)), rect, false)
    var pos := Vector2(rect.position.x, rect.position.y + rect.size.y / 2.0 + 9)
    draw_string(ThemeDB.fallback_font, pos + Vector2(1, 1), texte, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, Color(1, 0.97, 0.8))
    draw_string(ThemeDB.fallback_font, pos, texte, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, or_metal.TEXTE)


func _draw() -> void:
    if brightness < 0.999:
        draw_rect(Rect2(Vector2.ZERO, _screen_size()), Color(0, 0, 0, 1.0 - brightness))
    if menu_open:
        _draw_menu()
        return
    _plaque_or(Rect2(20, 20, 320, 60), "ARGENT : %d FCFA" % money)

    preload("res://scripts/icones.gd").menu(self, _menu_button())
    if pc:
        return

    var base := _joy_center if _move_touch != -1 else Vector2(170, _screen_size().y - 160)
    var knob := base
    if _move_touch != -1:
        knob = base + (_joy_pos - _joy_center).limit_length(JOY_RADIUS)
    draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
    draw_arc(base, JOY_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.45), 3.0)
    draw_circle(knob, 45.0, Color(0.97, 0.5, 0.0, 0.6))

    _round(_jump_center(), JUMP_RADIUS, "SAUT", Color(0.0, 0.62, 0.38), _jump_touch != -1)
    _round(_shoot_center(), BTN_RADIUS, "TIR", Color(0.85, 0.15, 0.15), _shoot_touch != -1)
    _round(_punch_center(), BTN_RADIUS, "POING", Color(0.97, 0.5, 0.0), _punch_touch != -1)
    _round(_sprint_center(), BTN_RADIUS, "VITESSE", Color(0.2, 0.45, 0.85), sprint_held)
