extends Control
## Commandes tactiles : joystick flottant (moitié gauche), caméra (moitié droite), bouton de saut.

const JOY_RADIUS := 110.0
const JUMP_RADIUS := 70.0

var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var jump_requested := false

var _move_touch := -1
var _look_touch := -1
var _jump_touch := -1
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
    queue_redraw()


func _screen_size() -> Vector2:
    return get_viewport_rect().size


func consume_look() -> Vector2:
    var d := look_delta
    look_delta = Vector2.ZERO
    return d


func consume_jump() -> bool:
    var j := jump_requested
    jump_requested = false
    return j


func _jump_center() -> Vector2:
    var s := _screen_size()
    return Vector2(s.x - 140.0, s.y - 150.0)


func _default_joy_center() -> Vector2:
    var s := _screen_size()
    return Vector2(170.0, s.y - 160.0)


func _input(event: InputEvent) -> void:
    var s := _screen_size()
    if event is InputEventScreenTouch:
        var t: InputEventScreenTouch = event
        if t.pressed:
            if _jump_touch == -1 and _jump_center().distance_to(t.position) <= JUMP_RADIUS:
                _jump_touch = t.index
                jump_requested = true
            elif _move_touch == -1 and t.position.x < s.x * 0.5:
                _move_touch = t.index
                _joy_center = t.position
                _joy_pos = t.position
            elif _look_touch == -1 and t.position.x >= s.x * 0.5:
                _look_touch = t.index
        else:
            if t.index == _move_touch:
                _move_touch = -1
                move_vector = Vector2.ZERO
            elif t.index == _look_touch:
                _look_touch = -1
            elif t.index == _jump_touch:
                _jump_touch = -1
    elif event is InputEventScreenDrag:
        var d: InputEventScreenDrag = event
        if d.index == _move_touch:
            _joy_pos = d.position
            move_vector = ((_joy_pos - _joy_center) / JOY_RADIUS).limit_length(1.0)
        elif d.index == _look_touch:
            look_delta += d.relative


func _draw() -> void:
    var base := _joy_center if _move_touch != -1 else _default_joy_center()
    var knob := base
    if _move_touch != -1:
        knob = base + (_joy_pos - _joy_center).limit_length(JOY_RADIUS)
    draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
    draw_arc(base, JOY_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.45), 3.0)
    draw_circle(knob, 45.0, Color(0.97, 0.5, 0.0, 0.6))

    var jc := _jump_center()
    draw_circle(jc, JUMP_RADIUS, Color(0.0, 0.62, 0.38, 0.5))
    draw_arc(jc, JUMP_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 3.0)
    draw_string(ThemeDB.fallback_font, jc + Vector2(-60, 8), "SAUT", HORIZONTAL_ALIGNMENT_CENTER, 120, 24, Color(1, 1, 1, 0.95))

    var s := _screen_size()
    var info := "Commandes %dx%d  move=(%.2f, %.2f)" % [int(s.x), int(s.y), move_vector.x, move_vector.y]
    draw_string(ThemeDB.fallback_font, Vector2(20, 40), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.9))
