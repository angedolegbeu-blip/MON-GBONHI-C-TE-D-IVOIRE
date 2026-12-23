extends Node3D
## Dix véhicules low-poly qui roulent sur la route du quartier.

const LP = preload("res://scripts/lowpoly.gd")

const BLACK := Color(0.05, 0.05, 0.06)
const GLASS := Color(0.12, 0.2, 0.28)
const WHITE := Color(0.93, 0.93, 0.92)
const GOLD := Color(0.78, 0.6, 0.2)
const LENGTHS := [11.0, 7.0, 4.3, 5.6, 4.8, 4.6, 4.4, 5.2, 4.9, 4.5]


func _ready() -> void:
    _vehicle(-48.0, 2.2, 11.0, 2.6, BLACK, BLACK, 1.3, 10.4, 0.0, 1.5, 0.55, false)  # autocar
    _vehicle(-37.0, 2.2, 7.0, 2.3, Color(0.75, 0.68, 0.55), WHITE, 0.9, 6.2, 0.0, 1.2, 0.45, false)  # minibus
    var taxi := _vehicle(-28.0, 2.2, 4.3, 1.8, Color(0.98, 0.7, 0.02), Color(0.98, 0.7, 0.02), 0.7, 2.3, -0.3, 0.65, 0.38, false)
    taxi.add_child(LP.box(Vector3(0.6, 0.25, 0.35), WHITE, Vector3(-0.3, 1.95, 0)))
    taxi.add_child(LP.box(Vector3(4.35, 0.14, 1.83), BLACK, Vector3(0, 0.82, 0)))
    _vehicle(-20.0, 2.2, 5.6, 2.1, Color(0.2, 0.22, 0.25), BLACK, 0.8, 4.0, -0.3, 0.9, 0.5, true)  # pick-up anguleux
    _vehicle(-11.0, 2.2, 4.8, 2.1, BLACK, GOLD, 0.45, 3.2, -0.3, 0.5, 0.4, true)  # bolide noir
    _vehicle(11.0, -2.2, 4.6, 2.0, WHITE, BLACK, 0.7, 3.8, 0.0, 0.75, 0.4, true)  # berline bulle
    _vehicle(18.0, -2.2, 4.4, 2.0, Color(0.98, 0.5, 0.02), BLACK, 0.8, 2.4, -0.4, 0.9, 0.6, false)  # 4x4 orange
    _vehicle(28.0, -2.2, 5.2, 2.0, WHITE, GOLD, 0.75, 2.6, -0.5, 0.65, 0.45, false)  # coupé de luxe
    _vehicle(35.0, -2.2, 4.9, 2.1, WHITE, WHITE, 0.95, 3.2, -0.6, 0.85, 0.48, false)  # grand SUV
    _vehicle(43.0, -2.2, 4.5, 2.0, Color(0.7, 0.03, 0.05), Color(0.7, 0.03, 0.05), 0.5, 2.8, -0.3, 0.55, 0.4, true)  # sportive


func _vehicle(x: float, z: float, length: float, width: float, paint: Color, roof: Color, body_h: float, cab_l: float, cab_x: float, cab_h: float, wheel: float, pointed: bool) -> StaticBody3D:
    var car := StaticBody3D.new()
    car.position = Vector3(x, 0, z)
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


func _physics_process(delta: float) -> void:
    var player: Node3D = get_parent().get_node_or_null("Player")
    for i in get_child_count():
        var car: Node3D = get_child(i)
        var dir := 1.0 if car.position.z > 0.0 else -1.0
        # Les phares avant suivent le sens de marche.
        car.rotation.y = 0.0 if dir > 0.0 else PI
        var free := true
        # S'arrête devant le joueur.
        if player != null and absf(player.position.z - car.position.z) < 5.0:
            var ahead := (player.position.x - car.position.x) * dir
            if ahead > -1.0 and ahead < LENGTHS[i] / 2.0 + 6.0:
                free = false
        # Garde ses distances avec la voiture de devant.
        for j in get_child_count():
            var other: Node3D = get_child(j)
            if j != i and other.position.z * car.position.z > 0.0:
                var gap := fposmod((other.position.x - car.position.x) * dir, 124.0)
                if gap < (LENGTHS[i] + LENGTHS[j]) / 2.0 + 1.5:
                    free = false
        if free:
            car.position.x = wrapf(car.position.x + dir * 6.0 * delta, -62.0, 62.0)
