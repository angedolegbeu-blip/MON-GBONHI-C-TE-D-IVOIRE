extends Node3D
## Murs solides, circulation sans traversée et portes automatiques.

var _cars: Array = []
var _doors: Array = []
var _drive: Node
var _feux: Node # eclairage.gd


func _ready() -> void:
    process_physics_priority = -10  # avant la conduite
    await get_tree().process_frame
    await get_tree().process_frame
    var city := get_parent().get_node_or_null("City")
    var city_cars: Array = city.get("_cars") if city != null else []
    _solidify(get_parent(), city_cars)
    _take_over(city_cars)
    for child in get_parent().get_children():
        var script: Script = child.get_script()
        if script == null:
            continue
        if script.resource_path.ends_with("conduite.gd"):
            _drive = child
        elif script.resource_path.ends_with("stadium.gd"):
            _door(child, 18.0, 5.0, 28.0)
        elif script.resource_path.ends_with("cinema.gd"):
            _door(child, 10.0, 5.4, 28.65)


func _box_body(size: Vector3, pos: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    shape.position = pos
    body.add_child(shape)
    return body


# Ajoute une collision aux murs et gros objets qui n'en ont pas.
func _solidify(node: Node, cars: Array) -> void:
    if node is CollisionObject3D or node in cars:
        return
    if node is MeshInstance3D and node.mesh is BoxMesh:
        var size: Vector3 = node.mesh.size
        var has_body := false
        for child in node.get_children():
            if child is CollisionObject3D:
                has_body = true
        var large := size.y >= 0.5 and maxf(size.x, size.z) >= 1.0
        var poteau := size.y >= 1.5 and minf(size.x, size.z) >= 0.2
        if not has_body and (large or poteau):
            node.add_child(_box_body(size, Vector3.ZERO))
    # poteaux, troncs et colonnes ronds
    if node is MeshInstance3D and node.mesh is CylinderMesh and node.get_child_count() == 0:
        var rayon: float = maxf(node.mesh.top_radius, node.mesh.bottom_radius)
        if node.mesh.height >= 1.5 and rayon >= 0.1:
            node.add_child(_box_body(Vector3(rayon * 2.0, node.mesh.height, rayon * 2.0), Vector3.ZERO))
    for child in node.get_children():
        _solidify(child, cars)


func _add_car(node: Node3D, length: float, path: Array, i: int, bridge: bool, plus_x: bool, body: CollisionObject3D) -> void:
    _cars.append({"node": node, "len": length, "path": path, "i": i, "bridge": bridge,
        "plus_x": plus_x or node.has_node("Modele"), "body": body,
        "dir": Vector2.ZERO, "parked": false})


func _take_over(city_cars: Array) -> void:
    for c in city_cars:
        if c.get("path") == null:
            continue
        var path: Array = []
        for p in c.path:
            path.append(Vector2(p.x, p.z))
        c.set_process(false)
        var body := _box_body(Vector3(1.9, 1.6, 4.4), Vector3(0, 1.0, 0))
        if c.has_node("Modele"):
            body.rotation.y = PI / 2.0
        c.add_child(body)
        _add_car(c, 4.4, path, c.idx, c.on_bridge, false, body)
    for child in get_parent().get_children():
        var data = child.get("_data")
        if data is Array:
            child.set_physics_process(false)
            for item in data:
                _add_car(item[0], item[1], item[2], item[3], item[4], true, item[0])


# Deux battants vitrés qui coulissent sur la façade.
func _door(building: Node3D, width: float, height: float, z: float) -> void:
    var panels: Array = []
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.1, 0.25, 0.35, 0.75)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.metallic = 0.5
    mat.roughness = 0.1
    for side in [-1.0, 1.0]:
        var size := Vector3(width / 2.0, height, 0.2)
        var panel := _box_body(size, Vector3.ZERO)
        var mesh := MeshInstance3D.new()
        var cube := BoxMesh.new()
        cube.size = size
        cube.material = mat
        mesh.mesh = cube
        panel.add_child(mesh)
        panel.position = Vector3(side * width / 4.0, height / 2.0, z)
        building.add_child(panel)
        panels.append(panel)
    _doors.append({"building": building, "panels": panels, "width": width, "z": z, "open": 0.0})


func _move_doors(who: Node3D, delta: float) -> void:
    for door in _doors:
        var p: Vector3 = door.building.to_local(who.global_position)
        var near: bool = absf(p.x) < door.width / 2.0 + 2.0 and absf(p.z - door.z) < 8.0 and p.y < 6.0
        door.open = move_toward(door.open, 1.0 if near else 0.0, delta * 1.2)
        var slide: float = smoothstep(0.0, 1.0, door.open) * door.width / 2.0
        for s in 2:
            var side := -1.0 if s == 0 else 1.0
            door.panels[s].position.x = side * (door.width / 4.0 + slide)


func _height(x: float) -> float:
    return lerpf(8.0, 0.08, clampf((absf(x) - 110.0) / 60.0, 0.0, 1.0))


func _blocked(n: int, player: Node3D) -> bool:
    var me: Dictionary = _cars[n]
    var pos: Vector3 = me.node.position
    var dir: Vector2 = me.dir
    if _feux == null:
        _feux = get_parent().find_child("Eclairage", true, false)
    if _feux != null and _feux.arret(pos, dir, me.len):
        return true
    if player != null and player.visible and absf(player.position.y - pos.y) < 3.0:
        var to := Vector2(player.position.x - pos.x, player.position.z - pos.z)
        if to.dot(dir) > 0.0 and to.dot(dir) < me.len / 2.0 + 5.0 and absf(to.cross(dir)) < 2.2:
            return true
    for j in _cars.size():
        var other: Dictionary = _cars[j]
        var at: Vector3 = other.node.position
        if j == n or absf(at.y - pos.y) > 3.0:
            continue
        var rel := Vector2(at.x - pos.x, at.z - pos.z)
        var ahead := rel.dot(dir)
        var side := absf(rel.cross(dir))
        if ahead <= 0.0:
            continue
        var reach: float = (me.len + other.len) / 2.0
        var same: float = dir.dot(other.dir)
        if same > 0.7:
            if ahead < reach + 2.0 and side < 2.4:
                return true
        elif ahead < me.len / 2.0 + 2.0 and side < 2.0:
            return true
        elif same > -0.7 and j < n and rel.length() < reach + 4.0 and side < other.len / 2.0 + 1.5:
            return true
    return false


func _physics_process(delta: float) -> void:
    var player: Node3D = get_parent().get_node_or_null("Player")
    if player != null:
        _move_doors(player, delta)  # le joueur suit aussi la voiture conduite
    var driven = _drive.get("_voiture") if _drive != null else null

    for n in _cars.size():
        var car: Dictionary = _cars[n]
        var node: Node3D = car.node
        if node == driven:
            car.parked = true
            car.dir = Vector2.ZERO
            car.body.collision_layer = 0
            continue
        car.body.collision_layer = 1
        if car.parked:  # une voiture que tu as garée reste à sa place
            continue
        var here := Vector2(node.position.x, node.position.z)
        var target: Vector2 = car.path[car.i]
        if here.distance_to(target) < 1.0:
            car.i = (car.i + 1) % car.path.size()
            continue
        var dir := here.direction_to(target)
        car.dir = dir
        var slope := 0.0
        if car.bridge:
            slope = atan(_height(here.x + dir.x) - _height(here.x))
        if car.plus_x:
            node.rotation = Vector3(0, atan2(-dir.y, dir.x), slope)
        else:
            node.rotation = Vector3(slope, atan2(-dir.x, -dir.y), 0)
        if _blocked(n, player):
            continue
        var next := here.move_toward(target, 8.0 * delta)
        var y: float = _height(next.x) if car.bridge else node.position.y
        node.position = Vector3(next.x, y, next.y)
