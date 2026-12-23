extends Node3D
## Dix véhicules low-poly qui roulent sur le pont et les routes.

const LP = preload("res://scripts/lowpoly.gd")

const BLACK := Color(0.05, 0.05, 0.06)
const GLASS := Color(0.12, 0.2, 0.28)
const WHITE := Color(0.93, 0.93, 0.92)
const GOLD := Color(0.78, 0.6, 0.2)

var _data: Array = []
var _others: Array = []
var _waits := {}


func _ready() -> void:
    var bus := _vehicle(11.0, 2.6, BLACK, BLACK, 1.3, 10.4, 0.0, 1.5, 0.55, false)
    _route(bus, 11.0, Vector2(-290, 0), Vector2(290, 0), 3.0, true, 0.2)
    var mini := _vehicle(7.0, 2.3, Color(0.75, 0.68, 0.55), WHITE, 0.9, 6.2, 0.0, 1.2, 0.45, false)
    _route(mini, 7.0, Vector2(60, -120), Vector2(290, -120), 3.0, false, 0.1)
    var taxi := _vehicle(4.3, 1.8, Color(0.98, 0.7, 0.02), Color(0.98, 0.7, 0.02), 0.7, 2.3, -0.3, 0.65, 0.38, false)
    taxi.add_child(LP.box(Vector3(0.6, 0.25, 0.35), WHITE, Vector3(-0.3, 1.95, 0)))
    taxi.add_child(LP.box(Vector3(4.35, 0.14, 1.83), BLACK, Vector3(0, 0.82, 0)))
    _route(taxi, 4.3, Vector2(-60, 0), Vector2(60, 0), 2.2, false, 0.1)
    var pickup := _vehicle(5.6, 2.1, Color(0.2, 0.22, 0.25), BLACK, 0.8, 4.0, -0.3, 0.9, 0.5, true)
    _route(pickup, 5.6, Vector2(-290, -120), Vector2(-60, -120), 3.0, false, 0.6)
    var bolide := _vehicle(4.8, 2.1, BLACK, GOLD, 0.45, 3.2, -0.3, 0.5, 0.4, true)
    _route(bolide, 4.8, Vector2(100, -290), Vector2(100, 290), 3.0, false, 0.45)
    var bulle := _vehicle(4.6, 2.0, WHITE, BLACK, 0.7, 3.8, 0.0, 0.75, 0.4, true)
    _route(bulle, 4.6, Vector2(-100, -290), Vector2(-100, 290), 3.0, false, 0.55)
    var jeep := _vehicle(4.4, 2.0, Color(0.98, 0.5, 0.02), BLACK, 0.8, 2.4, -0.4, 0.9, 0.6, false)
    _route(jeep, 4.4, Vector2(60, 120), Vector2(290, 120), 3.0, false, 0.1)
    var coupe := _vehicle(5.2, 2.0, WHITE, GOLD, 0.75, 2.6, -0.5, 0.65, 0.45, false)
    _route(coupe, 5.2, Vector2(200, -290), Vector2(200, 290), 3.0, false, 0.5)
    var suv := _vehicle(4.9, 2.1, WHITE, WHITE, 0.95, 3.2, -0.6, 0.85, 0.48, false)
    _route(suv, 4.9, Vector2(-290, 120), Vector2(-60, 120), 3.0, false, 0.7)
    var sport := _vehicle(4.5, 2.0, Color(0.7, 0.03, 0.05), Color(0.7, 0.03, 0.05), 0.5, 2.8, -0.3, 0.55, 0.4, true)
    _route(sport, 4.5, Vector2(-60, 0), Vector2(60, 0), 2.2, false, 0.75)

    var city := get_parent().get_node_or_null("City")
    if city != null:
        _others = city.get("_cars")
    for item in _data:
        _others.append(item[0])


func _vehicle(length: float, width: float, paint: Color, roof: Color, body_h: float, cab_l: float, cab_x: float, cab_h: float, wheel: float, pointed: bool) -> StaticBody3D:
    var car := StaticBody3D.new()
    add_child(car)

    var base := wheel * 0.8
    var top := base + body_h
    car.add_child(LP.box(Vector3(length, body_h, width), paint, Vector3(0, base + body_h / 2.0, 0)))

    if pointed:
        var wedge := MeshInstance3D.new()
        var prism := PrismMesh.new()
        prism.size = Vector3(cab_l, cab_h, width * 0.9)
        prism.left_to_right = 0.4
        var mat := StandardMaterial3D.new()
        mat.albedo_color = GLASS
        mat.roughness = 0.15
        wedge.mesh = prism
        wedge.material_override = mat
        wedge.position = Vector3(cab_x, top + cab_h / 2.0, 0)
        car.add_child(wedge)
    else:
        car.add_child(LP.box(Vector3(cab_l, cab_h, width * 0.92), GLASS, Vector3(cab_x, top + cab_h / 2.0, 0)))
        car.add_child(LP.box(Vector3(cab_l * 1.02, 0.14, width * 0.95), roof, Vector3(cab_x, top + cab_h, 0)))

    for wx in [-length * 0.33, length * 0.33]:
        for wz in [-width / 2.0, width / 2.0]:
            var tire := LP.cylinder(wheel, wheel, 0.35, BLACK, Vector3(wx, wheel, wz), 10)
            tire.rotation.x = PI / 2.0
            car.add_child(tire)

    var light_y := top - 0.18
    car.add_child(LP.box(Vector3(0.08, 0.1, width * 0.85), Color(1.0, 0.97, 0.8), Vector3(length / 2.0, light_y, 0)))
    car.add_child(LP.box(Vector3(0.08, 0.1, width * 0.85), Color(1.0, 0.1, 0.1), Vector3(-length / 2.0, light_y, 0)))

    var height := top + cab_h
    LP.add_box_collider(car, Vector3(length, height, width), Vector3(0, height / 2.0, 0))
    return car


func _route(car: Node3D, length: float, a: Vector2, b: Vector2, lane: float, bridge: bool, t: float) -> void:
    var d := (b - a).normalized()
    var r := Vector2(-d.y, d.x) * lane
    var path := [a + r, b + r, b - r, a - r]
    var start: Vector2 = (a + r).lerp(b + r, t)
    car.position = Vector3(start.x, _height(start.x, bridge), start.y)
    _data.append([car, length, path, 1, bridge])


func _height(x: float, bridge: bool) -> float:
    if not bridge:
        return 0.0
    return lerpf(8.0, 0.08, clampf((absf(x) - 110.0) / 60.0, 0.0, 1.0))


func _ahead(car: Node3D, other: Node3D, dir: Vector2, reach: float) -> bool:
    if other == car or absf(other.position.y - car.position.y) > 3.0:
        return false
    var rel := Vector2(other.position.x - car.position.x, other.position.z - car.position.z)
    var ahead := rel.dot(dir)
    return ahead > 0.0 and ahead < reach and absf(rel.cross(dir)) < 2.4


# Compte l'attente : entre 4 et 6 secondes, la voiture force le passage.
func _wait(car: Node3D, stopped: bool, delta: float) -> bool:
    var w: float = _waits.get(car, 0.0)
    w = w + delta if stopped or w > 4.0 else 0.0
    if w > 6.0:
        w = 0.0
    _waits[car] = w
    return w > 4.0


func _physics_process(delta: float) -> void:
    var player: Node3D = get_parent().get_node_or_null("Player")

    # Débloque aussi les voitures de la ville.
    for c in _others:
        var speed = c.get("cur_speed")
        if speed != null:
            c.set("peers", [] if _wait(c, speed < 0.5, delta) else _others)

    for item in _data:
        var car: Node3D = item[0]
        var length: float = item[1]
        var path: Array = item[2]
        var bridge: bool = item[4]
        var here := Vector2(car.position.x, car.position.z)
        var target: Vector2 = path[item[3]]
        if here.distance_to(target) < 0.5:
            item[3] = (item[3] + 1) % path.size()
            continue
        var dir := here.direction_to(target)
        var reach := length / 2.0 + 6.0

        var blocked := false
        for other in _others:
            if _ahead(car, other, dir, reach):
                blocked = true
                break
        var forced := _wait(car, blocked, delta)
        var free := forced or not blocked
        if player != null and _ahead(car, player, dir, reach):
            free = false

        car.rotation.y = atan2(-dir.y, dir.x)
        if not free:
            continue
        var next := here.move_toward(target, 8.0 * delta)
        car.position = Vector3(next.x, _height(next.x, bridge), next.y)
        car.rotation.z = atan(_height(next.x + dir.x, bridge) - _height(next.x, bridge))
