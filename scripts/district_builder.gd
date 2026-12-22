extends RefCounted
## Construit le quartier de départ et le marché de Yopougon.

const LP = preload("res://scripts/lowpoly.gd")

const HALF := 70.0
const LOT := 12.0
const LOT_START := 9.0
const LOT_STEP := 17.0

const EARTH := Color(0.62, 0.36, 0.22)
const ROAD := Color(0.2, 0.2, 0.22)
const DOOR := Color(0.25, 0.14, 0.08)
const WINDOW := Color(0.15, 0.3, 0.4)
const WALL_COLORS := [
    Color(0.85, 0.62, 0.25), Color(0.93, 0.88, 0.75), Color(0.78, 0.38, 0.24),
    Color(0.35, 0.6, 0.8), Color(0.3, 0.6, 0.4), Color(0.95, 0.8, 0.3),
]
const ROOF_COLORS := [Color(0.45, 0.47, 0.5), Color(0.55, 0.3, 0.2), Color(0.35, 0.37, 0.4)]
const AWNING_COLORS := [
    Color(0.97, 0.5, 0.0), Color(0.85, 0.15, 0.15), Color(0.2, 0.45, 0.85),
    Color(0.0, 0.62, 0.38), Color(0.95, 0.8, 0.2), Color(0.55, 0.25, 0.7),
]


func build(root: Node3D) -> Dictionary:
    var stats := {"buildings": 0, "trees": 0, "stalls": 0, "vehicles": 0}
    var rng := RandomNumberGenerator.new()
    rng.seed = 2027
    _build_ground(root)
    _build_roads(root)
    stats["buildings"] = _build_buildings(root, rng)
    stats["stalls"] = _build_market(root)
    stats["trees"] = _build_trees(root, rng)
    stats["vehicles"] = _build_vehicles(root)
    return stats


func _build_ground(root: Node3D) -> void:
    var body := StaticBody3D.new()
    body.name = "Ground"
    root.add_child(body)
    var size := Vector3(HALF * 2.0, 1.0, HALF * 2.0)
    body.add_child(LP.box(size, EARTH, Vector3(0, -0.5, 0)))
    LP.add_box_collider(body, size, Vector3(0, -0.5, 0))


func _build_roads(root: Node3D) -> void:
    root.add_child(LP.box(Vector3(HALF * 2.0, 0.05, 8.0), ROAD, Vector3(0, 0.025, 0)))
    root.add_child(LP.box(Vector3(8.0, 0.05, HALF * 2.0), ROAD, Vector3(0, 0.025, 0)))


func _build_buildings(root: Node3D, rng: RandomNumberGenerator) -> int:
    var count := 0
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            for i in range(3):
                for j in range(3):
                    if sx == -1 and sz == -1 and i == 2 and j == 2:
                        continue  # terrain vague réservé
                    var cx: float = float(sx) * (LOT_START + float(i) * LOT_STEP + LOT / 2.0)
                    var cz: float = float(sz) * (LOT_START + float(j) * LOT_STEP + LOT / 2.0)
                    _make_building(root, cx, cz, sz, rng)
                    count += 1
    return count


func _make_building(root: Node3D, cx: float, cz: float, sz: int, rng: RandomNumberGenerator) -> void:
    var w := rng.randf_range(9.0, 11.5)
    var d := rng.randf_range(9.0, 11.5)
    var floors := rng.randi_range(1, 2)
    var h := 3.2 * float(floors)
    var wall: Color = WALL_COLORS[rng.randi() % WALL_COLORS.size()]
    var roof: Color = ROOF_COLORS[rng.randi() % ROOF_COLORS.size()]

    var body := StaticBody3D.new()
    body.position = Vector3(cx, 0, cz)
    root.add_child(body)
    body.add_child(LP.box(Vector3(w, h, d), wall, Vector3(0, h / 2.0, 0)))
    body.add_child(LP.box(Vector3(w + 0.6, 0.3, d + 0.6), roof, Vector3(0, h + 0.15, 0)))
    LP.add_box_collider(body, Vector3(w, h, d), Vector3(0, h / 2.0, 0))

    var fz := -float(sz) * (d / 2.0 + 0.03)
    body.add_child(LP.box(Vector3(1.3, 2.3, 0.1), DOOR, Vector3(0, 1.15, fz)))
    for k in range(floors):
        for wx in [-w * 0.3, w * 0.3]:
            body.add_child(LP.box(Vector3(1.2, 1.1, 0.1), WINDOW, Vector3(wx, 1.9 + 3.2 * float(k), fz)))


func _build_market(root: Node3D) -> int:
    # Marché de Yopougon, sur la berge (x de 112 à 188).
    root.add_child(LP.box(Vector3(76.0, 0.04, 88.0), EARTH, Vector3(150.0, 0.02, 62.0)))
    var sign := Label3D.new()
    sign.text = "YOPOUGON"
    sign.font_size = 256
    sign.outline_size = 48
    sign.modulate = Color(0.97, 0.5, 0.0)
    sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    sign.position = Vector3(132.0, 7.0, 22.0)
    root.add_child(sign)
    var count := 0
    for zi in range(3):
        for xi in range(6):
            var x := 126.0 + float(xi) * 8.0
            var z := 34.0 + float(zi) * 12.0
            _make_stall(root, x, z, AWNING_COLORS[(xi + zi) % AWNING_COLORS.size()])
            count += 1
    return count


func _make_stall(root: Node3D, x: float, z: float, awning: Color) -> void:
    var body := StaticBody3D.new()
    body.position = Vector3(x, 0, z)
    root.add_child(body)
    var wood := Color(0.4, 0.26, 0.14)
    body.add_child(LP.box(Vector3(2.4, 0.9, 1.2), wood, Vector3(0, 0.45, 0)))
    LP.add_box_collider(body, Vector3(2.4, 0.9, 1.2), Vector3(0, 0.45, 0))
    body.add_child(LP.box(Vector3(0.1, 2.2, 0.1), wood, Vector3(-1.3, 1.1, -0.7)))
    body.add_child(LP.box(Vector3(0.1, 2.2, 0.1), wood, Vector3(1.3, 1.1, -0.7)))
    body.add_child(LP.box(Vector3(3.0, 0.1, 2.0), awning, Vector3(0, 2.25, -0.1)))
    body.add_child(LP.box(Vector3(0.6, 0.3, 0.6), Color(0.95, 0.6, 0.1), Vector3(-0.6, 1.05, 0)))
    body.add_child(LP.box(Vector3(0.6, 0.3, 0.6), Color(0.3, 0.7, 0.2), Vector3(0.6, 1.05, 0)))


func _build_trees(root: Node3D, rng: RandomNumberGenerator) -> int:
    var count := 0
    var coords := [-54.0, -36.0, -18.0, 18.0, 36.0, 54.0]
    for c in coords:
        for side in [-6.5, 6.5]:
            _make_tree(root, Vector3(c, 0, side), rng.randf() < 0.5, rng)
            _make_tree(root, Vector3(side, 0, c), rng.randf() < 0.5, rng)
            count += 2
    _make_baobab(root, Vector3(24.0, 0, 15.0))
    return count + 1


func _make_tree(root: Node3D, pos: Vector3, palm: bool, rng: RandomNumberGenerator) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    root.add_child(body)
    LP.add_cylinder_collider(body, 0.3, 3.0, Vector3(0, 1.5, 0))
    var trunk := Color(0.38, 0.25, 0.14)
    if palm:
        body.add_child(LP.cylinder(0.18, 0.28, 5.5, trunk, Vector3(0, 2.75, 0)))
        var green := Color(0.15, 0.5, 0.2)
        for f in range(6):
            var pivot := Node3D.new()
            pivot.position = Vector3(0, 5.5, 0)
            pivot.rotation.y = float(f) * TAU / 6.0
            var frond := LP.box(Vector3(0.35, 0.08, 2.8), green, Vector3(0, 0, 1.3))
            frond.rotation.x = 0.35
            pivot.add_child(frond)
            body.add_child(pivot)
    else:
        body.add_child(LP.cylinder(0.25, 0.35, 2.6, trunk, Vector3(0, 1.3, 0)))
        var g := Color(0.18 + rng.randf() * 0.1, 0.5 + rng.randf() * 0.15, 0.2)
        body.add_child(LP.sphere(2.0, g, Vector3(0, 3.6, 0)))
        body.add_child(LP.sphere(1.4, g.lightened(0.1), Vector3(0.8, 4.4, 0.4)))


func _make_baobab(root: Node3D, pos: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = "Baobab"
    body.position = pos
    root.add_child(body)
    LP.add_cylinder_collider(body, 1.6, 6.0, Vector3(0, 3.0, 0))
    body.add_child(LP.cylinder(1.0, 1.6, 6.0, Color(0.5, 0.4, 0.33), Vector3(0, 3.0, 0), 8))
    var g := Color(0.25, 0.45, 0.2)
    body.add_child(LP.sphere(1.8, g, Vector3(-1.4, 7.0, 0.3)))
    body.add_child(LP.sphere(1.8, g, Vector3(1.4, 7.2, -0.3)))
    body.add_child(LP.sphere(1.5, g.lightened(0.1), Vector3(0, 8.0, 0)))


func _build_vehicles(root: Node3D) -> int:
    _make_car(root, Vector3(-18.0, 0, -2.6), Color(0.97, 0.5, 0.0))
    _make_car(root, Vector3(22.0, 0, 2.6), Color(0.95, 0.8, 0.2))
    return 2


func _make_car(root: Node3D, pos: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    root.add_child(body)
    body.add_child(LP.box(Vector3(4.2, 0.9, 1.9), color, Vector3(0, 0.75, 0)))
    body.add_child(LP.box(Vector3(2.2, 0.8, 1.7), Color(0.9, 0.9, 0.88), Vector3(-0.2, 1.55, 0)))
    LP.add_box_collider(body, Vector3(4.2, 1.6, 1.9), Vector3(0, 0.8, 0))
    for wx in [-1.4, 1.4]:
        for wz in [-0.95, 0.95]:
            var wheel := LP.cylinder(0.4, 0.4, 0.3, Color(0.08, 0.08, 0.08), Vector3(wx, 0.4, wz), 8)
            wheel.rotation.x = PI / 2.0
            body.add_child(wheel)
