extends RefCounted
## Palmier à tronc courbé et palmes arquées.

static var _cache := {}


static func _mat(couleur: Color) -> StandardMaterial3D:
	if not _cache.has(couleur):
		var m := StandardMaterial3D.new()
		m.albedo_color = couleur
		m.roughness = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[couleur] = m
	return _cache[couleur]


# Palme : part vers +X, monte puis retombe, bords dentelés.
static func _palme() -> ArrayMesh:
	if _cache.has("palme"):
		return _cache["palme"]
	const N := 14
	const L := 3.2
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rangs := []
	for i in N + 1:
		var t := float(i) / N
		var centre := Vector3(L * t * (1.0 - 0.12 * t), L * (0.6 * t - 0.9 * t * t), 0)
		var large := 0.55 * sin(PI * (0.08 + 0.92 * t)) * (1.0 if i % 2 == 0 else 0.6)
		var bas := Vector3(0, -large * 0.45, 0) # palme pliée en V
		rangs.append([centre + bas + Vector3(0, 0, -large), centre, centre + bas + Vector3(0, 0, large)])
	for i in N:
		for k in 2:
			for p in [rangs[i][k], rangs[i + 1][k], rangs[i + 1][k + 1], rangs[i][k], rangs[i + 1][k + 1], rangs[i][k + 1]]:
				outil.add_vertex(p)
	outil.generate_normals()
	_cache["palme"] = outil.commit()
	return _cache["palme"]


static func _objet(parent: Node3D, mesh: Mesh, couleur: Color) -> MeshInstance3D:
	var objet := MeshInstance3D.new()
	objet.mesh = mesh
	objet.material_override = _mat(couleur)
	parent.add_child(objet)
	return objet


static func creer(hauteur := 6.0, graine := 0.0) -> Node3D:
	var arbre := Node3D.new()
	arbre.rotation.y = fposmod(graine * 2.399, TAU) # chacun penche de son côté
	var courbe := hauteur * 0.26
	const N := 8
	var bas := Vector3.ZERO
	for i in N:
		var t := float(i + 1) / N
		var haut := Vector3(courbe * t * t, hauteur * t, 0)
		var axe := haut - bas
		var tronc := CylinderMesh.new()
		tronc.bottom_radius = lerpf(0.34, 0.18, float(i) / N) # anneaux de l'écorce
		tronc.top_radius = tronc.bottom_radius * 0.82
		tronc.height = axe.length() * 1.04
		tronc.radial_segments = 8
		tronc.rings = 0
		var morceau := _objet(arbre, tronc, Color(0.45, 0.3, 0.16) if i % 2 == 0 else Color(0.38, 0.25, 0.13))
		morceau.position = (bas + haut) / 2.0
		morceau.rotation.z = -atan2(axe.x, axe.y)
		bas = haut
	for i in 10:
		var palme := _objet(arbre, _palme(), Color(0.14, 0.52, 0.18) if i % 2 == 0 else Color(0.2, 0.6, 0.2))
		palme.position = bas
		palme.rotation = Vector3(0, TAU * i / 10.0, 0.35 if i % 2 == 0 else -0.05)
	for i in 3:
		var coco := SphereMesh.new()
		coco.radius = 0.2
		coco.height = 0.4
		coco.radial_segments = 8
		coco.rings = 4
		var noix := _objet(arbre, coco, Color(0.35, 0.22, 0.08))
		noix.position = bas + Vector3(cos(TAU * i / 3.0) * 0.25, -0.2, sin(TAU * i / 3.0) * 0.25)
	return arbre
