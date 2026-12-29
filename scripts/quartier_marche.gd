extends Node3D
## Maquis de Yopougon : bar, bouteilles, danseurs, boutons DANSER et BOIRE.

const LP = preload("res://scripts/lowpoly.gd")
const COLORS := [
    Color(0.95, 0.15, 0.35), Color(0.98, 0.75, 0.1), Color(0.15, 0.8, 0.4),
    Color(0.2, 0.45, 0.95), Color(0.7, 0.2, 0.85),
]
# nom, couleur du liquide, couleur de l'étiquette
const DRINKS := [
    ["BIÈRE", Color(0.35, 0.18, 0.03), Color(0.95, 0.8, 0.3)],
    ["BISSAP", Color(0.45, 0.02, 0.1), Color(0.95, 0.95, 0.9)],
    ["SODA", Color(0.95, 0.45, 0.05), Color(0.1, 0.3, 0.8)],
    ["EAU", Color(0.55, 0.8, 0.95), Color(0.1, 0.5, 0.9)],
    ["GINGEMBRE", Color(0.85, 0.7, 0.3), Color(0.2, 0.55, 0.2)],
]
const SKIN := Color(0.4, 0.24, 0.16)
const WOOD := Color(0.35, 0.2, 0.1)
const CENTER := Vector3(147, 0, 92)

var player: Node3D
var _dancers: Array = []
var _time := 0.0
var _dancing := false
var _blend := 0.0
var _drink := 0.0
var _next := 0
var _held: Node3D
var _ui: CanvasLayer
var _buttons: Array = []


func _ready() -> void:
    process_physics_priority = 10  # anime le joueur après son propre script
    _sign("YOPOUGON", Vector3(132, 7, 20), 220)
    _sign("MAQUIS LE GBONHI", Vector3(147, 4.6, 80), 120)
    for x in [140.0, 154.0]:
        _solid(Vector3(0.5, 4, 0.5), Color(0.1, 0.6, 0.35), Vector3(x, 2, 80))
    for x in range(6):
        for z in range(4):
            _box(Vector3(2.45, 0.06, 2.45), COLORS[(x + z) % 5], Vector3(140.75 + x * 2.5, 0.05, 88.25 + z * 2.5))
    for i in range(10):
        _dancer(Vector3(141.5 + (i % 5) * 2.8, 0, 90.0 + (i / 5) * 4.5), COLORS[i % 5])
    _solid(Vector3(12, 4, 0.3), Color(0.2, 0.1, 0.3), Vector3(147, 2.0, 102.6))
    _sign("SHOW CE SOIR", Vector3(147, 3.2, 102.3), 128)
    for x in [139.5, 154.5]:
        _solid(Vector3(1.6, 3, 1.4), Color(0.05, 0.05, 0.05), Vector3(x, 1.5, 101))

    # Bar et étagère de bouteilles
    _solid(Vector3(1.2, 1.1, 10), WOOD, Vector3(132, 0.55, 91))
    _box(Vector3(0.5, 0.1, 10), WOOD, Vector3(129.8, 1.8, 91))
    _solid(Vector3(0.2, 3.2, 10.4), Color(0.25, 0.13, 0.07), Vector3(129.4, 1.6, 91))
    for i in range(20):
        _bottle(Vector3(129.8, 1.85, 86.4 + i * 0.48), i / 4)
    for i in range(5):
        _bottle(Vector3(132, 1.1, 87.0 + i * 2.0), i)
        var label := _sign(DRINKS[i][0], Vector3(129.6, 2.7, 87.0 + i * 2.0), 48)
        label.rotation.y = PI / 2.0

    # Tables, parasols, verres
    var n := 0
    for z in [84.0, 92.0, 100.0]:
        _solid(Vector3(1.6, 0.9, 1.6), WOOD, Vector3(163, 0.45, z))
        _box(Vector3(0.12, 2.6, 0.12), WOOD, Vector3(163, 1.3, z))
        _box(Vector3(3.2, 0.15, 3.2), COLORS[n], Vector3(163, 2.65, z))
        _bottle(Vector3(162.6, 0.9, z - 0.4), n)
        _bottle(Vector3(163.4, 0.9, z + 0.4), n + 1)
        n += 1

    _make_buttons()


func _box(size: Vector3, color: Color, pos: Vector3) -> void:
    add_child(LP.box(size, color, pos))


func _solid(size: Vector3, color: Color, pos: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    add_child(body)
    body.add_child(LP.box(size, color, Vector3.ZERO))
    LP.add_box_collider(body, size, Vector3.ZERO)


func _sign(text: String, pos: Vector3, font: int) -> Label3D:
    var label := Label3D.new()
    label.text = text
    label.font_size = font
    label.outline_size = 16
    label.modulate = Color(1.0, 0.75, 0.15)
    label.position = pos
    label.rotation.y = PI
    add_child(label)
    return label


# Corps, étiquette, goulot et capsule.
func _bottle(pos: Vector3, kind: int, parent: Node3D = null) -> Node3D:
    var d: Array = DRINKS[kind % DRINKS.size()]
    var bottle := Node3D.new()
    bottle.position = pos
    (parent if parent != null else self).add_child(bottle)
    bottle.add_child(LP.cylinder(0.11, 0.11, 0.34, d[1], Vector3(0, 0.17, 0), 10))
    bottle.add_child(LP.cylinder(0.115, 0.115, 0.14, d[2], Vector3(0, 0.17, 0), 10))
    bottle.add_child(LP.cylinder(0.04, 0.11, 0.12, d[1], Vector3(0, 0.4, 0), 10))
    bottle.add_child(LP.cylinder(0.04, 0.04, 0.1, d[1], Vector3(0, 0.5, 0), 8))
    bottle.add_child(LP.cylinder(0.05, 0.05, 0.04, Color(0.85, 0.7, 0.2), Vector3(0, 0.57, 0), 8))
    return bottle


func _joint(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> Node3D:
    var joint := Node3D.new()
    joint.position = pos
    parent.add_child(joint)
    joint.add_child(LP.box(size, color, Vector3(0, -size.y / 2.0, 0)))
    return joint


# Tissu pagne dessiné par le code : un motif original par couleur.
var _pagnes := {}

func _pagne(fond: Color) -> StandardMaterial3D:
    if _pagnes.has(fond):
        return _pagnes[fond]
    var image := Image.create(64, 64, true, Image.FORMAT_RGB8)
    var motif := Color.from_hsv(fmod(fond.h + 0.5, 1.0), 0.8, 0.95)
    for x in 64:
        for y in 64:
            var d := Vector2(x % 32 - 16, y % 32 - 16).length()
            var c := fond
            if d < 4.0 or (d > 9.0 and d < 12.0):
                c = motif
            elif (x + y) % 16 < 2:
                c = Color(0.98, 0.85, 0.3)
            image.set_pixel(x, y, c)
    image.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(image)
    m.uv1_scale = Vector3(3, 2, 1)
    _pagnes[fond] = m
    return m


func _rond(parent: Node3D, rayon: float, longueur: float, pos: Vector3, color: Color, tissu: Material = null) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = rayon
    mesh.height = maxf(longueur, rayon * 2.0)
    mesh.radial_segments = 10
    mesh.rings = 3
    mi.mesh = mesh
    mi.material_override = tissu if tissu else LP.material(color)
    mi.position = pos
    parent.add_child(mi)
    return mi


func _membre(parent: Node3D, pos: Vector3, rayon: float, longueur: float, color: Color) -> Node3D:
    var joint := Node3D.new()
    joint.position = pos
    parent.add_child(joint)
    _rond(joint, rayon, longueur + rayon, Vector3(0, -longueur / 2.0, 0), color)
    return joint


func _dancer(pos: Vector3, shirt: Color) -> void:
    var corps := StaticBody3D.new()
    corps.position = pos
    LP.add_box_collider(corps, Vector3(0.6, 1.8, 0.5), Vector3(0, 0.9, 0))
    add_child(corps)
    var root := Node3D.new()
    root.position = pos
    add_child(root)
    var hips := Node3D.new()
    hips.position.y = 0.85
    root.add_child(hips)
    var femme := _dancers.size() % 2 == 0
    var tissu := _pagne(shirt)
    var pantalon := Color(0.14, 0.15, 0.22)

    var buste := _rond(hips, 0.2, 0.68, Vector3(0, 0.37, 0), shirt, tissu)
    buste.scale = Vector3(1.1, 1.0, 0.75)
    _rond(hips, 0.065, 0.18, Vector3(0, 0.74, 0), SKIN)
    hips.add_child(LP.sphere(0.165, SKIN, Vector3(0, 0.93, 0), 14))
    for oeil in [-0.06, 0.06]:
        hips.add_child(LP.sphere(0.022, Color(0.06, 0.04, 0.03), Vector3(oeil, 0.95, 0.152), 6))
    if femme:
        var foulard := _rond(hips, 0.17, 0.36, Vector3(0, 1.08, -0.03), shirt, tissu)
        foulard.rotation.x = -0.35
        var jupe := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius = 0.19
        cone.bottom_radius = 0.3
        cone.height = 0.55
        cone.radial_segments = 12
        jupe.mesh = cone
        jupe.material_override = tissu
        jupe.position.y = -0.18
        hips.add_child(jupe)
    else:
        hips.add_child(LP.sphere(0.168, Color(0.04, 0.03, 0.03), Vector3(0, 0.99, -0.035), 12))
        _rond(hips, 0.19, 0.4, Vector3(0, 0.02, 0), pantalon).scale = Vector3(1.05, 0.7, 0.75)

    var arms: Array = []
    var elbows: Array = []
    var legs: Array = []
    for side in [-1.0, 1.0]:
        var arm := _membre(hips, Vector3(side * 0.28, 0.6, 0), 0.07, 0.3, shirt)
        arm.get_child(0).material_override = tissu
        var coude := _membre(arm, Vector3(0, -0.31, 0), 0.052, 0.3, SKIN)
        coude.add_child(LP.sphere(0.065, SKIN, Vector3(0, -0.34, 0), 8))
        elbows.append(coude)
        arms.append(arm)
        var jambe := _membre(hips, Vector3(side * 0.11, 0, 0), 0.075, 0.78, SKIN if femme else pantalon)
        var pied := LP.box(Vector3(0.14, 0.09, 0.26), Color(0.07, 0.05, 0.04), Vector3(0, -0.8, 0.05))
        jambe.add_child(pied)
        legs.append(jambe)
    _dancers.append([root, hips, arms, elbows, legs])


func _make_buttons() -> void:
    _ui = CanvasLayer.new()
    _ui.layer = 5
    _ui.visible = false
    add_child(_ui)
    var x := get_viewport().get_visible_rect().size.x / 2.0
    for data in [["DANSER", -230.0], ["BOIRE", 30.0]]:
        var button := Label.new()
        button.text = data[0]
        button.position = Vector2(x + data[1], 110)
        button.size = Vector2(200, 80)
        button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        button.add_theme_font_size_override("font_size", 30)
        var style := StyleBoxFlat.new()
        style.bg_color = Color(0.1, 0.1, 0.15, 0.75)
        style.set_corner_radius_all(20)
        button.add_theme_stylebox_override("normal", style)
        _ui.add_child(button)
        _buttons.append(button)


func _input(event: InputEvent) -> void:
    if not _ui.visible or not event is InputEventScreenTouch or not event.pressed:
        return
    if _buttons[0].get_global_rect().has_point(event.position):
        _dancing = not _dancing
    elif _buttons[1].get_global_rect().has_point(event.position) and _drink <= 0.0:
        _dancing = false
        _drink = 2.5
        var arms: Array = player.get("_arms")
        _held = _bottle(Vector3(0, -0.75, -0.05), _next, arms[1])
        _next += 1


func _process(delta: float) -> void:
    _time += delta
    var beat := _time * TAU * 1.6
    for i in _dancers.size():
        var d: Array = _dancers[i]
        var p := beat + i * 0.9
        d[0].rotation.y = sin(p * 0.25) * 0.8
        d[1].position = Vector3(sin(p * 0.5) * 0.12, 0.83 + absf(sin(p)) * 0.08, 0)
        d[1].rotation = Vector3(sin(p) * 0.08, sin(p * 0.5) * 0.3, sin(p * 0.5) * 0.12)
        for s in 2:
            var side := -1.0 if s == 0 else 1.0
            d[2][s].rotation = Vector3(0.6 + sin(p * 0.5 + s * PI) * 0.8, 0, side * (0.5 + sin(p) * 0.25))
            d[3][s].rotation.x = 1.0 + sin(p + s * PI) * 0.6
            d[4][s].rotation.x = sin(p * 0.5 + s * PI) * 0.25


func _physics_process(delta: float) -> void:
    if player == null:
        return
    _ui.visible = player.position.distance_to(CENTER) < 22.0
    var speed: Vector3 = player.get("velocity")
    if Vector2(speed.x, speed.z).length() > 0.5 or not _ui.visible:
        _dancing = false

    var model: Node3D = player.get("_model")
    var arms: Array = player.get("_arms")
    var was_moving := _blend > 0.0
    _blend = move_toward(_blend, 1.0 if _dancing else 0.0, delta * 3.0)
    if _blend > 0.0 or was_moving:
        var p := _time * TAU * 1.6
        model.position = Vector3(sin(p * 0.5) * 0.15, absf(sin(p)) * 0.12, 0) * _blend
        model.rotation.z = sin(p * 0.5) * 0.12 * _blend
        for s in 2:
            var side := -1.0 if s == 0 else 1.0
            arms[s].rotation.x = (1.6 + sin(p * 0.5 + s * PI)) * _blend
            arms[s].rotation.z = side * (0.5 + sin(p) * 0.3) * _blend

    if _drink > 0.0:
        _drink -= delta
        var lift := smoothstep(0.0, 0.6, 2.5 - _drink) * smoothstep(0.0, 0.6, _drink)
        arms[1].rotation.x = 2.3 * lift
        arms[1].rotation.z = -0.35 * lift
        _held.rotation.x = -1.0 * lift
        if _drink <= 0.0:
            arms[1].rotation.z = 0.0
            _held.queue_free()
