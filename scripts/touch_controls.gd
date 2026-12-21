extends Control
## Commandes tactiles : joystick, caméra, boutons d'action, argent et menu.

const JOY_RADIUS := 110.0
const JUMP_RADIUS := 70.0
const BTN_RADIUS := 60.0

var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var jump_requested := false
var shoot_requested := false
var punch_requested := false
var sprint_held := false
var money := 0
var volume := 1.0
var menu_open := false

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


func _process(_delta: float) -> void:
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
    return Rect2(_screen_size().x - 180, 20, 160, 60)


func _minus_button() -> Rect2:
    return Rect2(_screen_size() / 2 + Vector2(-180, -90), Vector2(90, 70))


func _plus_button() -> Rect2:
    return Rect2(_screen_size() / 2 + Vector2(90, -90), Vector2(90, 70))


func _resume_button() -> Rect2:
    return Rect2(_screen_size() / 2 + Vector2(-180, 30), Vector2(360, 70))


func _set_menu(open: bool) -> void:
    menu_open = open
    get_tree().paused = open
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


func _change_volume(step: float) -> void:
    volume = clampf(volume + step, 0.0, 1.0)
    AudioServer.set_bus_mute(0, volume <= 0.01)
    AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))


func _press(index: int, pos: Vector2) -> void:
    if menu_open:
        if _minus_button().has_point(pos):
            _change_volume(-0.1)
        elif _plus_button().has_point(pos):
            _change_volume(0.1)
        elif _resume_button().has_point(pos):
            _set_menu(false)
        return
    var half := _screen_size().x * 0.5
    if _menu_button().has_point(pos):
        _set_menu(true)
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
        if d.index == _move_touch:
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


func _draw() -> void:
    _box(Rect2(20, 20, 320, 60), "ARGENT : %d FCFA" % money, Color(0, 0, 0, 0.5))

    if menu_open:
        var s := _screen_size()
        draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.6))
        _text(Rect2(s / 2 + Vector2(-180, -170), Vector2(360, 50)), "PAUSE")
        _box(_minus_button(), "-", Color(0.2, 0.2, 0.2))
        _text(Rect2(s / 2 + Vector2(-90, -90), Vector2(180, 70)), "Volume %d %%" % roundi(volume * 100.0))
        _box(_plus_button(), "+", Color(0.2, 0.2, 0.2))
        _box(_resume_button(), "REPRENDRE", Color(0.0, 0.5, 0.3))
        return

    _box(_menu_button(), "MENU", Color(0, 0, 0, 0.5))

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
