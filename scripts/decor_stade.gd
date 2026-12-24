extends Node3D
## Parking, éclairage, palmiers et écran du stade (enfant du stade, entrée vers +Z).

var _lots := {}
var _solide := StaticBody3D.new()
var _mat := StandardMaterial3D.new()
var _quad := QuadMesh.new()
var _images: Array[Texture2D] = []
var _index := 0


func _ready() -> void:
	position.z = 18.0  # devant le grand stade
	add_child(_solide)
	var blanc := Color.WHITE
	var gris := Color(0.18, 0.18, 0.2)
	var couleurs := [Color(0.9, 0.2, 0.2), Color(0.15, 0.4, 0.9), Color(0.95, 0.95, 0.95), Color(1.0, 0.55, 0.05)]

	# Allée centrale orange et deux grands parkings
	_bloc(Color(0.85, 0.4, 0.15), Vector3(0, 0.04, 46), Vector3(10, 0.06, 36))
	for cote in [-1, 1]:
		_bloc(gris, Vector3(22 * cote, 0.03, 46), Vector3(32, 0.06, 36))
		for i in 9:
			var x: float = cote * (8.0 + i * 3.5)
			for z in [34.0, 58.0]:
				_bloc(blanc, Vector3(x, 0.08, z), Vector3(0.15, 0.03, 6))
				if i < 8 and (i + int(z)) % 3 != 0:
					_voiture(couleurs[(i + int(z)) % 4], Vector3(x + cote * 1.75, 0, z))
		# Lampadaires et palmiers
		for z in [30.0, 46.0, 62.0]:
			_bloc(gris, Vector3(6 * cote, 3, z), Vector3(0.25, 6, 0.25), true)
			_bloc(Color(1.0, 0.9, 0.5), Vector3(6 * cote, 6.2, z), Vector3(0.9, 0.4, 0.9))
			var p := Vector3(40 * cote, 0, z)
			_bloc(Color(0.45, 0.28, 0.12), p + Vector3.UP * 3, Vector3(0.5, 6, 0.5), true)
			_bloc(Color(0.1, 0.6, 0.2), p + Vector3.UP * 6.2, Vector3(4, 0.3, 1))
			_bloc(Color(0.1, 0.6, 0.2), p + Vector3.UP * 6.3, Vector3(1, 0.3, 4))

	_dessiner()
	_ecran()


func _voiture(couleur: Color, p: Vector3) -> void:
	_bloc(couleur, p + Vector3.UP * 0.8, Vector3(2, 0.8, 4.2), true)
	_bloc(Color(0.1, 0.15, 0.22), p + Vector3(0, 1.5, -0.3), Vector3(1.8, 0.7, 2))
	for x in [-1.0, 1.0]:
		for z in [-1.4, 1.4]:
			_bloc(Color(0.03, 0.03, 0.03), p + Vector3(x, 0.4, z), Vector3(0.35, 0.8, 0.8))


func _bloc(couleur: Color, pos: Vector3, taille: Vector3, dur := false) -> void:
	if not _lots.has(couleur):
		_lots[couleur] = []
	_lots[couleur].append(Transform3D(Basis.from_scale(taille), pos))
	if dur:
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = taille
		forme.shape = boite
		forme.position = pos
		_solide.add_child(forme)


func _dessiner() -> void:
	for couleur in _lots:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = couleur
		var cube := BoxMesh.new()
		cube.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = _lots[couleur].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _lots[couleur][i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		add_child(inst)


func _ecran() -> void:
	var cadre := BoxMesh.new()
	cadre.size = Vector3(12.6, 7.6, 0.3)
	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color.BLACK
	cadre.material = noir
	var fond := MeshInstance3D.new()
	fond.mesh = cadre
	fond.position = Vector3(0, 9.2, 28.5)
	add_child(fond)

	for i in [1, 2, 3, 4, 5]:
		var chemin := "res://scripts/stade%d.jpg" % i
		if ResourceLoader.exists(chemin):
			_images.append(load(chemin))
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_quad.material = _mat
	var vue := MeshInstance3D.new()
	vue.mesh = _quad
	vue.position = Vector3(0, 9.2, 28.7)
	add_child(vue)
	_afficher()

	var minuterie := Timer.new()
	minuterie.wait_time = 5.0
	minuterie.autostart = true
	minuterie.timeout.connect(_suivante)
	add_child(minuterie)


func _suivante() -> void:
	_index += 1
	_afficher()


func _afficher() -> void:
	if _images.is_empty():
		return
	var image := _images[_index % _images.size()]
	_mat.albedo_texture = image
	var taille := Vector2(image.get_width(), image.get_height())
	_quad.size = taille * minf(12.0 / taille.x, 7.0 / taille.y)
