extends RefCounted
# Voiture profilée. L'avant regarde vers -Z, les roues touchent y = 0.

static func creer(couleur: Color) -> Node3D:
	var racine := Node3D.new()
	var v := Node3D.new()
	v.rotation.y = PI / 2.0
	racine.add_child(v)
	var peinture := _mat(couleur, 0.6, 0.25)
	var verre := _mat(Color(0.08, 0.12, 0.18), 0.8, 0.05)
	var noir := _mat(Color(0.05, 0.05, 0.05), 0.0, 0.9)
	var chrome := _mat(Color(0.8, 0.8, 0.82), 1.0, 0.3)
	_profil(v, [Vector2(-2.1,0.35), Vector2(2.05,0.35), Vector2(2.15,0.65), Vector2(1.9,0.85),
		Vector2(0.9,0.98), Vector2(-1.7,1.02), Vector2(-2.15,0.85)], 1.8, peinture)
	_profil(v, [Vector2(-1.45,1.0), Vector2(0.95,0.96), Vector2(0.3,1.5), Vector2(-0.9,1.52)], 1.62, verre)
	_profil(v, [Vector2(-0.95,1.49), Vector2(0.33,1.47), Vector2(0.15,1.58), Vector2(-0.8,1.6)], 1.66, peinture)
	for x in [-1.35, 1.35]:
		for z in [-0.88, 0.88]:
			_roue(v, Vector3(x, 0.38, z), 0.38, 0.28, noir)
			_roue(v, Vector3(x, 0.38, z * 1.02), 0.22, 0.29, chrome)
	for z in [-0.6, 0.6]:
		_boite(v, Vector3(2.12, 0.66, z), Vector3(0.08, 0.14, 0.38), _lumiere(Color(1, 0.95, 0.8)))
		_boite(v, Vector3(-2.15, 0.76, z), Vector3(0.08, 0.14, 0.42), _lumiere(Color(0.9, 0.05, 0.05)))
		_boite(v, Vector3(0.8, 1.08, z * 1.65), Vector3(0.16, 0.12, 0.2), peinture)
	return racine

static func _profil(p: Node3D, points: Array, largeur: float, m: Material) -> void:
	var c := CSGPolygon3D.new()
	c.polygon = PackedVector2Array(points)
	c.depth = largeur
	c.position.z = largeur / 2.0
	c.material = m
	p.add_child(c)

static func _roue(p: Node3D, pos: Vector3, rayon: float, epaisseur: float, m: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = rayon
	mesh.bottom_radius = rayon
	mesh.height = epaisseur
	mesh.radial_segments = 16
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	n.rotation.x = PI / 2.0
	p.add_child(n)

static func _boite(p: Node3D, pos: Vector3, taille: Vector3, m: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = taille
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	p.add_child(n)

static func _mat(c: Color, metal: float, rugosite: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rugosite
	return m

static func _lumiere(c: Color) -> StandardMaterial3D:
	var m := _mat(c, 0.0, 0.3)
	m.emission_enabled = true
	m.emission = c
	return m
