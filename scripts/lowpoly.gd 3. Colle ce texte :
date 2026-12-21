extends RefCounted
## Utilitaires pour fabriquer des formes low-poly avec des matériaux partagés.

static var _mats: Dictionary = {}


static func material(color: Color) -> StandardMaterial3D:
    var key: String = color.to_html()
    if _mats.has(key):
        return _mats[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 1.0
    m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
    _mats[key] = m
    return m


static func box(size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.material_override = material(color)
    mi.position = pos
    return mi


static func cylinder(top_r: float, bottom_r: float, height: float, color: Color, pos: Vector3 = Vector3.ZERO, segments: int = 6) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = top_r
    mesh.bottom_radius = bottom_r
    mesh.height = height
    mesh.radial_segments = segments
    mesh.rings = 1
    mi.mesh = mesh
    mi.material_override = material(color)
    mi.position = pos
    return mi


static func sphere(radius: float, color: Color, pos: Vector3 = Vector3.ZERO, segments: int = 8) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = segments
    mesh.rings = maxi(segments / 2, 2)
    mi.mesh = mesh
    mi.material_override = material(color)
    mi.position = pos
    return mi


static func add_box_collider(body: Node3D, size: Vector3, pos: Vector3 = Vector3.ZERO) -> void:
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    cs.position = pos
    body.add_child(cs)


static func add_cylinder_collider(body: Node3D, radius: float, height: float, pos: Vector3 = Vector3.ZERO) -> void:
    var cs := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = radius
    shape.height = height
    cs.shape = shape
    cs.position = pos
    body.add_child(cs)
