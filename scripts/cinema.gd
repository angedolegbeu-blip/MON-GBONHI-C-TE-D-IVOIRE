extends Node3D
## Grande salle de cinéma : entrée vers +Z, écran au fond, 4 vidéos en boucle.

var _lots := {}
var _murs := StaticBody3D.new()
var _lecteur := VideoStreamPlayer.new()
var _mat := StandardMaterial3D.new()
var _quad := QuadMesh.new()
var _numero := 0

const OR := Color(0.95, 0.72, 0.2)
const VELOURS := Color(0.5, 0.03, 0.08)
const MUR := Color(0.12, 0.05, 0.08)
const CUIR := Color(0.25, 0.13, 0.07)


func _ready() -> void:
	add_child(_murs)
	# Salle : 40 m x 56 m, hauteur 14 m
	_bloc(Color(0.3, 0.02, 0.05), Vector3(0, 0.03, 0), Vector3(40, 0.06, 56))
	_bloc(MUR, Vector3(0, 7, -28), Vector3(40, 14, 0.6), true)
	_bloc(MUR, Vector3(0, 14.2, 0), Vector3(40, 0.4, 56))
	for c in [-1, 1]:
		_bloc(MUR, Vector3(20 * c, 7, 0), Vector3(0.6, 14, 56), true)
		_bloc(MUR, Vector3(13 * c, 7, 28), Vector3(14, 14, 0.6), true)
		for i in 7:
			var z := -24.0 + i * 8.0
			_bloc(OR, Vector3(19.3 * c, 7, z), Vector3(0.7, 14, 0.7))
			_bloc(Color(1.0, 0.85, 0.5), Vector3(18.8 * c, 5, z), Vector3(0.3, 0.7, 0.3))
	_bloc(MUR, Vector3(0, 11, 28), Vector3(12, 6, 0.6))
	_bloc(OR, Vector3(0, 8, 28.4), Vector3(12.4, 0.4, 0.4))
	_texte("CINÉMA MON GBONHI", Vector3(0, 11, 28.5), 0.0, 130, OR)

	# Fauteuils de luxe face à l'écran
	for rang in 8:
		for i in 14:
			var x := -15.1 + i * 2.2 + (1.6 if i >= 7 else -0.0)
			_fauteuil(Vector3(x, 0, -12 + rang * 3.2))

	# Salon d'entrée : canapés, tables basses et lustres
	for c in [-1, 1]:
		_bloc(CUIR, Vector3(13 * c, 0.5, 19), Vector3(7, 0.6, 2.4), true)
		_bloc(CUIR, Vector3(13 * c, 1.3, 20), Vector3(7, 1.4, 0.6))
		for bout in [-1, 1]:
			_bloc(OR, Vector3(13 * c + 3.6 * bout, 0.9, 19), Vector3(0.4, 1, 2.4))
		_bloc(OR, Vector3(13 * c, 0.6, 16), Vector3(3, 0.15, 1.6))
		_bloc(CUIR, Vector3(13 * c, 0.3, 16), Vector3(0.4, 0.6, 0.4))
	for z in [-10.0, 6.0, 20.0]:
		_bloc(OR, Vector3(0, 13, z), Vector3(0.2, 2, 0.2))
		for taille in [4.0, 2.6, 1.2]:
			_bloc(Color(1.0, 0.85, 0.45), Vector3(0, 10.4 + taille * 0.4, z), Vector3(taille, 0.3, taille))

	# Tableaux des grands films africains
	var films := [
		["LA NOIRE DE…", "Ousmane Sembène\nSénégal, 1966", Color(0.1, 0.1, 0.1)],
		["TOUKI BOUKI", "Djibril Diop Mambéty\nSénégal, 1973", Color(0.85, 0.35, 0.05)],
		["YEELEN", "Souleymane Cissé\nMali, 1987", Color(0.6, 0.4, 0.05)],
		["BAL POUSSIÈRE", "Henri Duparc\nCôte d’Ivoire, 1989", Color(0.05, 0.4, 0.2)],
		["TILAÏ", "Idrissa Ouédraogo\nBurkina Faso, 1990", Color(0.45, 0.12, 0.05)],
		["TIMBUKTU", "Abderrahmane Sissako\nMauritanie, 2014", Color(0.05, 0.2, 0.45)]]
	for i in films.size():
		var c := -1.0 if i < 3 else 1.0
		var p := Vector3(19.5 * c, 6, -12 + (i % 3) * 12)
		_bloc(OR, p, Vector3(0.2, 6.6, 5.0))
		_bloc(films[i][2], p - Vector3(0.1 * c, 0, 0), Vector3(0.2, 6.0, 4.4))
		var face := p - Vector3(0.25 * c, 0, 0)
		_texte(films[i][0], face + Vector3.UP * 1.2, -c * PI / 2, 60, Color.WHITE)
		_texte(films[i][1], face + Vector3.DOWN * 1.2, -c * PI / 2, 40, Color.WHITE)

	_dessiner()
	_ecran()


func _fauteuil(p: Vector3) -> void:
	_bloc(VELOURS, p + Vector3(0, 0.6, 0), Vector3(1.5, 0.4, 1.3))
	_bloc(VELOURS, p + Vector3(0, 1.4, 0.65), Vector3(1.5, 1.6, 0.3))
	_bloc(OR, p + Vector3(0, 2.25, 0.65), Vector3(1.6, 0.12, 0.35))
	for c in [-1, 1]:
		_bloc(CUIR, p + Vector3(0.85 * c, 0.75, 0), Vector3(0.2, 0.7, 1.3))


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
		_murs.add_child(forme)


func _texte(texte: String, pos: Vector3, angle: float, taille: int, couleur: Color) -> void:
	var mot := Label3D.new()
	mot.text = texte
	mot.font_size = taille
	mot.pixel_size = 0.01
	mot.modulate = couleur
	mot.position = pos
	mot.rotation.y = angle
	add_child(mot)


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
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color.BLACK
	_quad.material = _mat
	_quad.size = Vector2(26, 12)
	var vue := MeshInstance3D.new()
	vue.mesh = _quad
	vue.position = Vector3(0, 7.2, -27.5)
	add_child(vue)
	_lecteur.position = Vector2(-5000, -5000)  # hors de l'écran du téléphone
	_lecteur.finished.connect(_suivante)
	add_child(_lecteur)
	_suivante()


func _suivante() -> void:
	for essai in 4:
		_numero = _numero % 4 + 1
		var chemin := "res://scripts/video%d.ogv" % _numero
		if ResourceLoader.exists(chemin):
			_lecteur.stream = load(chemin)
			_lecteur.play()
			return


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var ici := to_local(camera.global_position)
	var loin := Vector2(ici.x, ici.z).length()
	_lecteur.paused = loin > 90.0  # économise le téléphone
	var dedans := absf(ici.x) < 22.0 and absf(ici.z) < 34.0
	_lecteur.volume_db = 0.0 if dedans else -60.0

	var image := _lecteur.get_video_texture()
	if image == null or image.get_width() == 0:
		return
	_mat.albedo_color = Color.WHITE
	_mat.albedo_texture = image
	var taille := Vector2(image.get_width(), image.get_height())
	_quad.size = taille * minf(26.0 / taille.x, 12.0 / taille.y)
