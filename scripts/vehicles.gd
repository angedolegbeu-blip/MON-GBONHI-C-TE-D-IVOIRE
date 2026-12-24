extends Node3D
## Quinze véhicules low-poly qui roulent sur le pont et les routes.

const LP = preload("res://scripts/lowpoly.gd")
const Vehicule = preload("res://scripts/vehicule.gd")

var _data: Array = []
var _others: Array = []
var _waits := {}


func _ready() -> void:
    # [modèle, départ, arrivée, voie, sur le pont, position de départ sur le trajet]
    for v in [
        ["car_vip", Vector2(-290, 120), Vector2(290, 120), 3.0, true, 0.2],
        ["minicar", Vector2(60, -120), Vector2(290, -120), 3.0, false, 0.1],
        ["taxi", Vector2(-60, 0), Vector2(60, 0), 2.2, false, 0.1],
        ["gbaka", Vector2(-290, -120), Vector2(-60, -120), 3.0, false, 0.6],
        ["supercar", Vector2(100, -290), Vector2(100, 290), 3.0, false, 0.45],
        ["berline_futur", Vector2(-100, -290), Vector2(-100, 290), 3.0, false, 0.55],
        ["tout_terrain", Vector2(170, 120), Vector2(290, 120), 3.0, false, 0.1],
        ["coupe_luxe", Vector2(200, -290), Vector2(200, 290), 3.0, false, 0.5],
        ["gros_4x4", Vector2(-290, 120), Vector2(-170, 120), 3.0, false, 0.7],
        ["sportive", Vector2(-60, 0), Vector2(60, 0), 2.2, false, 0.75],
        ["gt_argent", Vector2(100, -290), Vector2(100, 290), 3.0, false, 0.9],
        ["suv_pagne", Vector2(-100, -290), Vector2(-100, 290), 3.0, false, 0.15],
        ["grand_coupe", Vector2(200, -290), Vector2(200, 290), 3.0, false, 0.05],
        ["solaire", Vector2(60, -120), Vector2(290, -120), 3.0, false, 0.65],
        ["camion_futur", Vector2(-290, 120), Vector2(290, 120), 3.0, true, 0.7],
    ]:
        var car := _vehicle(v[0])
        _route(car, car.get_meta("longueur"), v[1], v[2], v[3], v[4], v[5])

    var city := get_parent().get_node_or_null("City")
    if city != null:
        _others = city.get("_cars")
    for item in _data:
        _others.append(item[0])


func _vehicle(type: String) -> StaticBody3D:
    var car := StaticBody3D.new()
    add_child(car)
    var modele: Node3D = Vehicule.creer(type, null, false)
    modele.name = "Modele"
    modele.rotation.y = -PI / 2.0 # l'avant du modèle passe de -Z à +X
    car.add_child(modele)

    var taille := AABB()
    for n in modele.get_children():
        if n is MeshInstance3D:
            var bloc: AABB = n.transform * n.get_aabb()
            taille = bloc if taille.size == Vector3.ZERO else taille.merge(bloc)
    var longueur := taille.size.z
    var hauteur := taille.end.y
    car.set_meta("longueur", longueur)
    LP.add_box_collider(car, Vector3(longueur, hauteur, taille.size.x), Vector3(0, hauteur / 2.0, 0))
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
        car.get_node("Modele").faire_tourner_roues(8.0, delta)
        car.rotation.z = atan(_height(next.x + dir.x, bridge) - _height(next.x, bridge))
