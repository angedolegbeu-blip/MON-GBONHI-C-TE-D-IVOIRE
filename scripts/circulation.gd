extends Node3D
## Rend les murs solides et pilote toutes les voitures sans qu'elles se traversent.

var _cars: Array = []


func _ready() -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    _solidify(get_parent())
    _take_over()


# Ajoute une collision à chaque mur ou gros objet qui n'en a pas.
func _solidify(node: Node) -> void:
    if node is CollisionObject3D:
        return
    if node is MeshInstance3D and node.mesh is BoxMesh:
        var size: Vector3 = node.mesh.size
        var has_body := false
        for child in node.get_children():
            if child is CollisionObject3D:
                has_body = true
        if not has_body and size.y >= 0.5 and maxf(size.x, size.z) >= 1.0:
            var body := StaticBody3D.new()
            var shape := CollisionShape3D.new()
            var box := BoxShape3D.new()
            box.size = size
            shape.shape = box
            body.add_child(shape)
            node.add_child(body)
    for child in node.get_children():
        _solidify(child)


func _take_over() -> void:
    var city := get_parent().get_node_or_null("City")
    if city != null:
        for c in city.get("_cars"):
            if c.get("path") == null:
                continue
            var path: Array = []
            for p in c.path:
                path.append(Vector2(p.x, p.z))
            c.set_process(false)
            _cars.append({"node": c, "len": 4.4, "path": path, "i": c.idx,
                "bridge": c.on_bridge, "city": true, "dir": Vector2.ZERO})
    for child in get_parent().get_children():
        var data = child.get("_data")
        if data is Array:
            child.set_physics_process(false)
            for item in data:
                _cars.append({"node": item[0], "len": item[1], "path": item[2], "i": item[3],
                    "bridge": item[4], "city": false, "dir": Vector2.ZERO})


func _height(x: float) -> float:
    return lerpf(8.0, 0.08, clampf((absf(x) - 110.0) / 60.0, 0.0, 1.0))


func _blocked(n: int, player: Node3D) -> bool:
    var me: Dictionary = _cars[n]
    var pos: Vector3 = me.node.position
    var dir: Vector2 = me.dir
    if player != null and absf(player.position.y - pos.y) < 3.0:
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
        if same > 0.7:  # même sens : garder ses distances
            if ahead < reach + 2.0 and side < 2.4:
                return true
        elif ahead < me.len / 2.0 + 2.0 and side < 2.0:  # obstacle juste devant
            return true
        elif same > -0.7 and j < n and rel.length() < reach + 4.0 and side < other.len / 2.0 + 1.5:
            return true  # carrefour : la voiture prioritaire passe
    return false


func _physics_process(delta: float) -> void:
    var player: Node3D = get_parent().get_node_or_null("Player")
    for n in _cars.size():
        var car: Dictionary = _cars[n]
        var node: Node3D = car.node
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
        if car.city:
            node.rotation = Vector3(slope, atan2(-dir.x, -dir.y), 0)
        else:
            node.rotation = Vector3(0, atan2(-dir.y, dir.x), slope)
        if _blocked(n, player):
            continue
        var next := here.move_toward(target, 8.0 * delta)
        var y: float = _height(next.x) if car.bridge else node.position.y
        node.position = Vector3(next.x, y, next.y)
