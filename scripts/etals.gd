extends Node3D
## Marchandises des étals. Un seul MultiMesh par produit, pour rester léger sur téléphone.

const LP = preload("res://scripts/lowpoly.gd")

var _lots := {} # nom -> [maillage, couleur, positions]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 225
	var produits := ["tomate", "orange", "banane", "ananas", "attieke", "tissu"]
	var i := 0
	# mêmes positions que les étals de district_builder.gd
	for zi in 3:
		for xi in 6:
			var centre := Vector3(126.0 + xi * 8.0, 0.9, 34.0 + zi * 12.0)
			for k in 3:
				_remplir(produits[(i + k * 2) % produits.size()], centre + Vector3(-0.75 + k * 0.75, 0, 0), rng)
			i += 1
	for nom in _lots:
		_afficher(_lots[nom])


func _poser(nom: String, forme: Mesh, couleur: Color, t: Transform3D) -> void:
	if not _lots.has(nom):
		_lots[nom] = [forme, couleur, []]
	_lots[nom][2].append(t)


func _boule(r: float, h: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 8
	m.rings = 4
	return m


func _tube(haut: float, bas: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = haut
	m.bottom_radius = bas
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	return m


func _remplir(produit: String, p: Vector3, rng: RandomNumberGenerator) -> void:
	_poser("bassine", _tube(0.34, 0.26, 0.14), Color(0.75, 0.6, 0.38), Transform3D(Basis(), p + Vector3(0, 0.07, 0)))
	var haut := p + Vector3(0, 0.17, 0)
	match produit:
		"tomate", "orange":
			var couleur := Color(0.85, 0.08, 0.04) if produit == "tomate" else Color(1.0, 0.55, 0.03)
			for etage in 3:
				var n := 3 - etage
				for a in n:
					for b in n:
						var d := Vector3((a - (n - 1) / 2.0) * 0.16, etage * 0.12, (b - (n - 1) / 2.0) * 0.16)
						_poser(produit, _boule(0.085, 0.16), couleur, Transform3D(Basis(), haut + d))
		"banane":
			for n in 9:
				var base := Basis.from_euler(Vector3(PI / 2.0, rng.randf_range(-0.5, 0.5), 0))
				var d := Vector3(-0.2 + (n % 5) * 0.1, (n / 5) * 0.08, 0)
				_poser(produit, _tube(0.025, 0.045, 0.34), Color(0.86, 0.75, 0.1), Transform3D(base, haut + d))
		"ananas":
			for n in 4:
				var d := Vector3((n % 2) * 0.24 - 0.12, 0.1, (n / 2) * 0.24 - 0.12)
				_poser(produit, _boule(0.11, 0.3), Color(0.8, 0.55, 0.08), Transform3D(Basis(), haut + d))
				_poser("feuille", _tube(0.0, 0.07, 0.18), Color(0.15, 0.45, 0.12), Transform3D(Basis(), haut + d + Vector3(0, 0.22, 0)))
		"attieke":
			_poser(produit, _boule(0.3, 0.34), Color(0.95, 0.91, 0.72), Transform3D(Basis(), haut + Vector3(0, -0.03, 0)))
		"tissu":
			var teintes := [Color(0.1, 0.35, 0.8), Color(0.75, 0.1, 0.45), Color(0.05, 0.55, 0.35)]
			for n in 3:
				var base := Basis.from_euler(Vector3(PI / 2.0, 0, 0))
				var d := Vector3(-0.19 + n * 0.19, 0.04, 0)
				_poser("tissu%d" % n, _tube(0.09, 0.09, 0.75), teintes[n], Transform3D(base, haut + d))


func _afficher(lot: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lot[0]
	mm.instance_count = lot[2].size()
	for i in lot[2].size():
		mm.set_instance_transform(i, lot[2][i])
	var noeud := MultiMeshInstance3D.new()
	noeud.multimesh = mm
	noeud.material_override = LP.material(lot[1])
	add_child(noeud)
