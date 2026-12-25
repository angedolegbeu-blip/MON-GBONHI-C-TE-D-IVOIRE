extends Node3D
## Cinéma R+1 : hall au rez-de-chaussée, salle à l'étage, parvis pavé relié à la route.
## Entrée vers +Z, écran au fond, 4 vidéos en boucle.

var _lots := {}
var _murs := StaticBody3D.new()
var _lecteur := VideoStreamPlayer.new()
var _mat := StandardMaterial3D.new()
var _quad := QuadMesh.new()
var _numero := 0
var _base := Vector3.ZERO # hauteur ajoutée à tout ce qui est construit

const H := 7.0 # hauteur du rez-de-chaussée

var _sieges: Array[Vector3] = [] # positions locales des fauteuils
var _menu := VBoxContainer.new()
var _cam_salle := Camera3D.new() # vue quand on est assis
var _assis := false
var _avant := Vector3.ZERO
var _proche := -1

const OR := Color(0.95, 0.72, 0.2)
const VELOURS := Color(0.5, 0.03, 0.08)
const MUR := Color(0.12, 0.05, 0.08)
const CUIR := Color(0.25, 0.13, 0.07)


func _ready() -> void:
	add_child(_murs)
	add_child(_cam_salle)
	var calque := CanvasLayer.new()
	calque.layer = 8
	add_child(calque)
	_menu.position = Vector2(20, 170)
	calque.add_child(_menu)
	_parvis()
	_rez_de_chaussee()
	_escaliers()
	_base = Vector3(0, H, 0) # tout ce qui suit est au premier étage
	_bloc(MUR, Vector3(0, -0.2, 0), Vector3(40, 0.4, 56), true) # plancher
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
	_texte("sooshny cinéma", Vector3(0, 11, 28.5), 0.0, 130, OR)

	# Fauteuils de luxe face à l'écran
	for rang in 8:
		for i in 14:
			var x := -15.1 + i * 2.2 + (1.6 if i >= 7 else -0.0)
			_fauteuil(Vector3(x, 0, -12 + rang * 3.2))

	# Salon d'entrée : canapés, tables basses et lustres
	for c in [-1, 1]:
		_bloc(CUIR, Vector3(13 * c, 0.5, 19), Vector3(7, 0.6, 2.4), true)
		_bloc(CUIR, Vector3(13 * c, 1.3, 20), Vector3(7, 1.4, 0.6), true)
		for bout in [-1, 1]:
			_bloc(OR, Vector3(13 * c + 3.6 * bout, 0.9, 19), Vector3(0.4, 1, 2.4), true)
		_bloc(OR, Vector3(13 * c, 0.6, 16), Vector3(3, 0.15, 1.6), true)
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

	_base = Vector3.ZERO
	_dessiner()
	_ecran()


func _rez_de_chaussee() -> void:
	var creme := Color(0.92, 0.85, 0.7)
	_bloc(Color(0.55, 0.12, 0.1), Vector3(0, 0.03, 0), Vector3(40, 0.06, 56))
	_bloc(creme, Vector3(0, H / 2, -28), Vector3(40, H, 0.6), true)
	for c in [-1, 1]:
		_bloc(creme, Vector3(20 * c, H / 2, 0), Vector3(0.6, H, 56), true)
		_bloc(creme, Vector3(12.5 * c, H / 2, 28), Vector3(15, H, 0.6), true)
		_bloc(OR, Vector3(5.2 * c, 2.75, 28.3), Vector3(0.4, 5.5, 0.4))
		for z in [-14.0, 6.0]:
			_bloc(OR, Vector3(12 * c, H / 2, z), Vector3(0.8, H, 0.8), true)
		# vitrines de la façade
		for x in [9.0, 15.0]:
			_bloc(OR, Vector3(x * c, 2.9, 28.35), Vector3(4.4, 3.4, 0.1))
			_bloc(Color(0.1, 0.2, 0.32), Vector3(x * c, 2.9, 28.42), Vector3(4.0, 3.0, 0.1))
	_bloc(creme, Vector3(0, 6.2, 28), Vector3(10, 1.6, 0.6))
	_bloc(OR, Vector3(0, H - 0.2, 28.35), Vector3(40.6, 0.4, 0.2))
	# guichet et comptoir pop-corn
	_bloc(CUIR, Vector3(-12, 0.7, -6), Vector3(8, 1.4, 1.6), true)
	_bloc(OR, Vector3(-12, 1.45, -6), Vector3(8.4, 0.12, 1.9))
	_texte("GUICHET", Vector3(-12, 3.2, -6), 0.0, 100, VELOURS)
	_bloc(VELOURS, Vector3(12, 0.7, -6), Vector3(8, 1.4, 1.6), true)
	for i in 6:
		_bloc(Color(1.0, 0.9, 0.35), Vector3(9.5 + i, 1.75, -6), Vector3(0.6, 0.7, 0.6))
	_texte("POP-CORN", Vector3(12, 3.2, -6), 0.0, 100, VELOURS)


# Balcon au-dessus de la porte et deux grands escaliers.
func _escaliers() -> void:
	var pierre := Color(0.86, 0.82, 0.74)
	_bloc(pierre, Vector3(0, H - 0.2, 32), Vector3(16, 0.4, 8), true)
	_bloc(VELOURS, Vector3(0, H + 0.01, 32), Vector3(5, 0.02, 8))
	_texte("CINÉMA  •  SALLE À L'ÉTAGE", Vector3(0, H - 0.2, 36.05), 0.0, 70, VELOURS)
	_rampe(Vector3(-8, H, 35.85), Vector3(8, H, 35.85))
	for c in [-1.0, 1.0]:
		_bloc(OR, Vector3(7.5 * c, (H - 0.4) / 2, 35.5), Vector3(0.6, H - 0.4, 0.6), true)
		_rampe(Vector3(8 * c, H, 28.4), Vector3(8 * c, H, 31))
		for i in 35: # marches
			var haut := (i + 1) * 0.2
			_bloc(pierre, Vector3((22.0 - i * 0.4 - 0.2) * c, haut / 2, 33.5), Vector3(0.4, haut, 5))
		# pente invisible : le personnage monte sans sauter
		var coin := PackedVector3Array()
		for z in [31.0, 36.0]:
			coin.append_array([Vector3(22 * c, 0, z), Vector3(8 * c, 0, z), Vector3(8 * c, H, z)])
		var pente := ConvexPolygonShape3D.new()
		pente.points = coin
		var forme := CollisionShape3D.new()
		forme.shape = pente
		_murs.add_child(forme)
		for z in [31.15, 35.85]:
			_rampe(Vector3(22 * c, 0, z), Vector3(8 * c, H, z))


# Garde-corps doré entre deux points (avec collision).
func _rampe(a: Vector3, b: Vector3) -> void:
	var axe := b - a
	var base := Basis(Quaternion(Vector3.RIGHT, axe.normalized()))
	var milieu := (a + b) / 2.0
	if not _lots.has(OR):
		_lots[OR] = []
	_lots[OR].append(Transform3D(base * Basis.from_scale(Vector3(axe.length(), 0.14, 0.18)), milieu + Vector3.UP * 1.1))
	var n := int(axe.length() / 1.6) + 1
	for i in n + 1:
		_bloc(OR, a.lerp(b, float(i) / n) + Vector3.UP * 0.55, Vector3(0.12, 1.1, 0.12))
	var boite := BoxShape3D.new()
	boite.size = Vector3(axe.length(), 1.2, 0.18)
	var forme := CollisionShape3D.new()
	forme.shape = boite
	forme.transform = Transform3D(base, milieu + Vector3.UP * 0.6)
	_murs.add_child(forme)


# Pavés autour du bâtiment, jusqu'au bout de la route (z local = 48).
func _parvis() -> void:
	var joint := Color(0.45, 0.4, 0.36)
	var teintes := [Color(0.78, 0.66, 0.52), Color(0.68, 0.55, 0.43)]
	var allee := [Color(0.72, 0.3, 0.18), Color(0.86, 0.45, 0.25)]
	_bloc(joint, Vector3(0, 0.01, 6), Vector3(60, 0.02, 84))
	for i in 30:
		for j in 42:
			var x := -29.0 + i * 2.0
			var z := -35.0 + j * 2.0
			if absf(x) < 20.0 and absf(z) < 28.0:
				continue # sous le bâtiment
			var motif: Array = allee if z > 28.0 and x > -5.0 and x < 9.0 else teintes
			_bloc(motif[(i + j) % 2], Vector3(x, 0.03, z), Vector3(1.88, 0.05, 1.88))
	# bordures (ouvertes côté route)
	for c in [-1, 1]:
		_bloc(Color(0.93, 0.93, 0.9), Vector3(30.2 * c, 0.15, 6), Vector3(0.4, 0.3, 84))
	_bloc(Color(0.93, 0.93, 0.9), Vector3(0, 0.15, -36.2), Vector3(60.8, 0.3, 0.4))
	_bloc(Color(0.93, 0.93, 0.9), Vector3(-17.4, 0.15, 48.2), Vector3(26, 0.3, 0.4))
	_bloc(Color(0.93, 0.93, 0.9), Vector3(19.4, 0.15, 48.2), Vector3(22, 0.3, 0.4))
	# palmiers en jardinières
	for c in [-1, 1]:
		for z in [-32.0, -16.0, 0.0, 16.0, 42.0]:
			_palmier(Vector3(26 * c, 0, z))
		# lampadaires et bancs le long de l'allée
		var x := -7.0 if c < 0 else 11.0
		for z in [39.0, 46.0]:
			_bloc(MUR, Vector3(x, 2.0, z), Vector3(0.2, 4.0, 0.2), true)
			_bloc(Color(1.0, 0.92, 0.6), Vector3(x, 4.2, z), Vector3(0.7, 0.5, 0.7))
		_bloc(CUIR, Vector3(x + 4.0 * c, 0.5, 43), Vector3(3.2, 0.2, 0.9), true)
		_bloc(CUIR, Vector3(x + 4.0 * c, 0.95, 43.5), Vector3(3.2, 0.7, 0.15), true)
		# massifs de fleurs
		for i in 8:
			var p := Vector3(x + 8.0 * c + (i % 4) * 1.2 * c, 0, 44.0 + (i / 4) * 1.4)
			_bloc(Color(0.1, 0.45, 0.15), p + Vector3.UP * 0.25, Vector3(1.0, 0.5, 1.0), true)
			_bloc([Color(0.95, 0.2, 0.4), Color(1.0, 0.75, 0.1)][i % 2], p + Vector3.UP * 0.6, Vector3(0.45, 0.25, 0.45))


func _palmier(p: Vector3) -> void:
	_bloc(Color(0.93, 0.93, 0.9), p + Vector3.UP * 0.35, Vector3(2.0, 0.7, 2.0), true)
	var arbre: Node3D = preload("res://scripts/palmier.gd").creer(5.6, p.x + p.z)
	arbre.position = p + _base + Vector3.UP * 0.6
	add_child(arbre)
	var tronc := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.6, 2.6, 0.6)
	tronc.shape = boite
	tronc.position = p + _base + Vector3.UP * 2.0
	_murs.add_child(tronc)


func _fauteuil(p: Vector3) -> void:
	_sieges.append(p + _base)
	# une seule collision par fauteuil (léger pour le téléphone)
	var boite := BoxShape3D.new()
	boite.size = Vector3(1.9, 2.3, 1.45)
	var forme := CollisionShape3D.new()
	forme.shape = boite
	forme.position = p + _base + Vector3(0, 1.15, 0.08)
	_murs.add_child(forme)
	_bloc(VELOURS, p + Vector3(0, 0.6, 0), Vector3(1.5, 0.4, 1.3))
	_bloc(VELOURS, p + Vector3(0, 1.4, 0.65), Vector3(1.5, 1.6, 0.3))
	_bloc(OR, p + Vector3(0, 2.25, 0.65), Vector3(1.6, 0.12, 0.35))
	for c in [-1, 1]:
		_bloc(CUIR, p + Vector3(0.85 * c, 0.75, 0), Vector3(0.2, 0.7, 1.3))


func _bloc(couleur: Color, pos: Vector3, taille: Vector3, dur := false) -> void:
	if not _lots.has(couleur):
		_lots[couleur] = []
	_lots[couleur].append(Transform3D(Basis.from_scale(taille), pos + _base))
	if dur:
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = taille
		forme.shape = boite
		forme.position = pos + _base
		_murs.add_child(forme)


func _texte(texte: String, pos: Vector3, angle: float, taille: int, couleur: Color) -> void:
	var mot := Label3D.new()
	mot.text = texte
	mot.font_size = taille
	mot.pixel_size = 0.01
	mot.modulate = couleur
	mot.position = pos + _base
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
	vue.position = Vector3(0, H + 7.2, -27.5)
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


func _bouton(texte: String, action: Callable) -> void:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(300, 70)
	b.add_theme_font_size_override("font_size", 24)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("action", action)
	_menu.add_child(b)


func _vider() -> void:
	for b in _menu.get_children():
		_menu.remove_child(b)
		b.queue_free()


func _input(event: InputEvent) -> void:
	if not _menu.visible or not (event is InputEventScreenTouch and event.pressed):
		return
	for b in _menu.get_children():
		if b.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			b.get_meta("action").call()
			return


func _asseoir(i: int) -> void:
	var joueur: Node3D = get_parent().get_node("Player")
	_assis = true
	_avant = joueur.global_position
	joueur.velocity = Vector3.ZERO
	joueur.set_physics_process(false)
	var s := _sieges[i]
	joueur.global_position = to_global(s + Vector3(0, 0.11, 0.25))
	joueur.get("_model").rotation.y = 0.0 # face à l'écran
	for jambe in joueur.get("_legs"):
		jambe.rotation.x = PI / 2
	for bras in joueur.get("_arms"):
		bras.rotation.x = 0.4
	_cam_salle.look_at_from_position(to_global(s + Vector3(0, 3.0, 3.6)), to_global(Vector3(s.x * 0.4, H + 6.0, -27.5)))
	_cam_salle.current = true
	_vider()
	_bouton("Se lever", _lever)


func _lever() -> void:
	var joueur: Node3D = get_parent().get_node("Player")
	_assis = false
	for membre in joueur.get("_legs") + joueur.get("_arms"):
		membre.rotation.x = 0.0
	joueur.global_position = _avant
	joueur.set_physics_process(true)
	joueur.get("_camera").current = true
	_proche = -1
	_vider()


func _chercher_siege() -> void:
	var joueur: Node3D = get_parent().get_node_or_null("Player")
	if joueur == null:
		return
	_menu.visible = joueur.controls == null or not joueur.controls.menu_open
	if _assis:
		return
	var p := to_local(joueur.global_position)
	var proche := -1
	var distance := 1.6
	if absf(p.y - H) < 1.5:
		for i in _sieges.size():
			var d := Vector2(p.x - _sieges[i].x, p.z - _sieges[i].z).length()
			if d < distance:
				distance = d
				proche = i
	if proche != _proche:
		_proche = proche
		_vider()
		if proche >= 0:
			_bouton("S'asseoir", _asseoir.bind(proche))


func _process(_delta: float) -> void:
	_chercher_siege()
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
