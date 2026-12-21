
extends Control

## Commandes tactiles : joystick flottant, caméra et bouton de saut.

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
    set_anchors_preset(Control.PRESET_FULL_RECT)


func consume_look() -> Vector2:
    var d := look_delta
    look_delta = Vector2.ZERO
    return d


func consume_jump() -> bool:
    var j := jump_requested
    jump_requested = false
    return j


func _jump_center() -> Vector2:
    return Vector2(size.x - 140.0, size.y - 150.0)


func _default_joy_center() -> Vector2:
    return Vector2(170.0, size.y - 160.0)


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var t: InputEventScreenTouch = event

        if t.pressed:
            if _jump_touch == -1 and _jump_center().distance_to(t.position) <= JUMP_RADIUS:
                _jump_touch = t.index
                jump_requested = true

            elif _move_touch == -1 and t.position.x < size.x * 0.5:
                _move_touch = t.index
                _joy_center = t.position
                _joy_pos = t.position

            elif _look_touch == -1 and t.position.x >= size.x * 0.5:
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

    queue_redraw()


func _draw() -> void:
    var base: Vector2 = _joy_center if _move_touch != -1 else _default_joy_center()
    var knob: Vector2 = base

    if _move_touch != -1:
        knob = base + (_joy_pos - _joy_center).limit_length(JOY_RADIUS)

    # Base du joystick
    draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
    draw_arc(base, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)

    # Bouton mobile du joystick
    draw_circle(knob, 38.0, Color(1, 1, 1, 0.35))
    draw_arc(knob, 38.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8), 2.0)

    # Bouton de saut
    var jump_pos := _jump_center()
    var jump_color := Color(0.1, 0.75, 0.3, 0.65)

    if _jump_touch != -1:
        jump_color = Color(0.2, 1.0, 0.4, 0.9)

    draw_circle(jump_pos, JUMP_RADIUS, jump_color)
    draw_arc(jump_pos, JUMP_RADIUS, 0.0, TAU, 48, Color.WHITE, 3.0)

    # Texte du bouton
    draw_string(
        ThemeDB.fallback_font,
        jump_pos + Vector2(0, 8),
        "SAUT",
        HORIZONTAL_ALIGNMENT_CENTER,
        -1,
        22,
        Color.WHITE
    )
