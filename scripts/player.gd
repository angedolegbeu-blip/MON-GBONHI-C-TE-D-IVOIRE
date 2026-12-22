extends CharacterBody3D
## Personnage provisoire à la troisième personne (modèle low-poly construit en code).

const LP = preload("res://scripts/lowpoly.gd")

const SPEED := 5.5
const JUMP_VELOCITY := 6.5
const GRAVITY := 20.0
const LOOK_SENS := 0.005
const PAD_DEADZONE := 0.2
const PAD_LOOK_SPEED := 2.8

var controls = null
## Pour les tests automatisés : force un déplacement / un saut sans entrée tactile.
var debug_move := Vector2.ZERO
var debug_jump := false

var _yaw := 0.0
var _pitch := -0.3
var _pivot: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _model: Node3D
var _legs: Array = []
var _arms: Array = []
var _walk_t := 0.0


func _ready() -> void:
    collision_layer = 2
    collision_mask = 1

    var cs := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.35
    cap.height = 1.7
    cs.shape = cap
    cs.position = Vector3(0, 0.85, 0)
    add_child(cs)

    _build_model()

    _pivot = Node3D.new()
    _pivot.position = Vector3(0, 1.5, 0)
    add_child(_pivot)

    _arm = SpringArm3D.new()
    _arm.spring_length = 6.0
    _arm.collision_mask = 1
    _arm.margin = 0.2
    var sph := SphereShape3D.new()
    sph.radius = 0.3
    _arm.shape = sph
    _pivot.add_child(_arm)

    _camera = Camera3D.new()
    _camera.far = 160.0
    _camera.fov = 70.0
    _arm.add_child(_camera)
    _camera.current = true
    _pivot.rotation = Vector3(_pitch, _yaw, 0.0)


func _build_model() -> void:
    _model = Node3D.new()
    add_child(_model)
    var skin := Color(0.42, 0.26, 0.17)
    var shirt := Color(0.97, 0.5, 0.0)
    var shorts := Color(0.95, 0.95, 0.92)
    var hair := Color(0.08, 0.06, 0.05)
    _model.add_child(LP.box(Vector3(0.6, 0.75, 0.35), shirt, Vector3(0, 1.15, 0)))
    _model.add_child(LP.sphere(0.22, skin, Vector3(0, 1.78, 0)))
    _model.add_child(LP.box(Vector3(0.38, 0.1, 0.38), hair, Vector3(0, 1.98, 0)))
    _model.add_child(LP.box(Vector3(0.08, 0.08, 0.1), skin.darkened(0.2), Vector3(0, 1.76, -0.22)))
    for x in [-0.16, 0.16]:
        var leg := Node3D.new()
        leg.position = Vector3(x, 0.8, 0)
        leg.add_child(LP.box(Vector3(0.22, 0.8, 0.22), shorts, Vector3(0, -0.4, 0)))
        _model.add_child(leg)
        _legs.append(leg)
    for x in [-0.4, 0.4]:
        var arm := Node3D.new()
        arm.position = Vector3(x, 1.5, 0)
        arm.add_child(LP.box(Vector3(0.16, 0.65, 0.16), skin, Vector3(0, -0.3, 0)))
        _model.add_child(arm)
        _arms.append(arm)


func _pad_id() -> int:
    var pads := Input.get_connected_joypads()
    if pads.size() > 0:
        return pads[0]
    return -1


func _read_move() -> Vector2:
    if debug_move != Vector2.ZERO:
        return debug_move
    var v := Vector2.ZERO
    if controls != null:
        v = controls.move_vector
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP):
        v.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        v.y += 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT):
        v.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        v.x += 1.0
    var pad := _pad_id()
    if pad != -1:
        var pv := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
        if pv.length() > PAD_DEADZONE:
            v += pv
        if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP):
            v.y -= 1.0
        if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN):
            v.y += 1.0
        if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT):
            v.x -= 1.0
        if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT):
            v.x += 1.0
    return v.limit_length(1.0)


func _read_look(delta: float) -> Vector2:
    var look := Vector2.ZERO
    if controls != null:
        look = controls.consume_look()
    var pad := _pad_id()
    if pad != -1:
        var rs := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
        if rs.length() > PAD_DEADZONE:
            look += rs * PAD_LOOK_SPEED * delta / LOOK_SENS
    return look


func _wants_jump() -> bool:
    var j := debug_jump or Input.is_key_pressed(KEY_SPACE)
    if controls != null and controls.consume_jump():
        j = true
    var pad := _pad_id()
    if pad != -1 and Input.is_joy_button_pressed(pad, JOY_BUTTON_A):
        j = true
    return j


func _physics_process(delta: float) -> void:
    var look := _read_look(delta)
    _yaw -= look.x * LOOK_SENS
    _pitch = clampf(_pitch - look.y * LOOK_SENS, -1.2, 0.1)
    _pivot.rotation = Vector3(_pitch, _yaw, 0.0)

    var move := _read_move()
    var dir := Basis(Vector3.UP, _yaw) * Vector3(move.x, 0.0, move.y)
    var speed := SPEED
    if controls != null and controls.sprint_held:
        speed = SPEED * 1.7
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    if is_on_floor():
        velocity.y = 0.0
        if _wants_jump():
            velocity.y = JUMP_VELOCITY
    else:
        velocity.y -= GRAVITY * delta
    move_and_slide()

    var moving := dir.length() > 0.1
    if moving:
        _model.rotation.y = lerp_angle(_model.rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
        _walk_t += delta * 10.0
        var s := sin(_walk_t)
        _legs[0].rotation.x = s * 0.7
        _legs[1].rotation.x = -s * 0.7
        _arms[0].rotation.x = -s * 0.6
        _arms[1].rotation.x = s * 0.6
    else:
        for n in _legs + _arms:
            n.rotation.x = lerpf(n.rotation.x, 0.0, 10.0 * delta)
