extends Node3D
# Maison du personnage : apparition, murs solides, fauteuils, frigo, télé, armoire.

var position_maison := Vector3(60, 0, 60)  # à changer selon votre carte
var hauteur_assise := 0.3                  # à ajuster si le personnage flotte ou s'enfonce

var joueur: CharacterBody3D
var toit: MeshInstance3D
var habit: MeshInstance3D
var tele: VideoStreamPlayer
var menu: VBoxContainer
var zones := []          # [position locale, nom]
var zone_actuelle := "?"
var assis := false
var avant_assise := Vector3.ZERO
var ouvrants := {}       # nom -> [noeud, propriete, ferme, ouvert, est_ouvert]
var relief: NoiseTexture2D
var grain: NoiseTexture2D

func _ready() -> void:
	position = position_maison
	_construire()
	_creer_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	for c in get_tree().current_scene.find_children("*", "CharacterBody3D", true, false):
		var s = c.get_script()
		if s and s.resource_path.ends_with("player.gd"):
			joueur = c
	if joueur == null:
		push_warning("Maison : joueur (player.gd) introuvable")
		return
	joueur.global_position = to_global(Vector3(0, 1, 1))
	habit = _bloc(Vector3(0.65, 0.65, 0.45), Vector3(0, 1.1, 0), Color.ORANGE, false, joueur)
	habit.visible = false

func _bloc(taille: Vector3, pos: Vector3, couleur: Color, solide := true, parent: Node = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = taille
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	if relief == null:
		_creer_textures()
	mat.albedo_texture = grain
	mat.normal_enabled = true
	mat.normal_texture = relief
	mat.normal_scale = 0.4
	mat.roughness = 0.85
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	boite.material = mat
	mesh.mesh = boite
	mesh.position = pos
	parent.add_child(mesh)
	if solide:
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = taille
		forme.shape = b
		corps.add_child(forme)
		mesh.add_child(corps)
	return mesh

func _creer_textures() -> void:
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.05
	var teintes := Gradient.new()
	teintes.set_color(0, Color(0.75, 0.75, 0.75))
	teintes.set_color(1, Color.WHITE)
	grain = NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.noise = bruit
	grain.color_ramp = teintes
	relief = NoiseTexture2D.new()
	relief.width = 256
	relief.height = 256
	relief.seamless = true
	relief.as_normal_map = true
	relief.noise = bruit

func _porte_et_fenetres(mur: Color) -> void:
	# Porte en bois sur charnière
	_bloc(Vector3(2.4, 0.9, 0.3), Vector3(0, 3.05, 5), mur)
	var charniere := Node3D.new()
	charniere.position = Vector3(-1.2, 0, 5)
	add_child(charniere)
	_bloc(Vector3(2.4, 2.5, 0.15), Vector3(1.2, 1.35, 0), Color(0.45, 0.25, 0.1), true, charniere)
	_bloc(Vector3(0.12, 0.12, 0.3), Vector3(2.15, 1.3, 0), Color.GOLD, false, charniere)
	ouvrants["porte"] = [charniere, "rotation:y", 0.0, -PI * 0.55, false]
	zones.append([Vector3(0, 0, 5), "porte"])

	# Murs latéraux avec une fenêtre coulissante
	for cote in [-1, 1]:
		var x: float = 6.0 * cote
		_bloc(Vector3(0.3, 3.5, 2), Vector3(x, 1.75, -4), mur)
		_bloc(Vector3(0.3, 3.5, 6), Vector3(x, 1.75, 2), mur)
		_bloc(Vector3(0.3, 1.1, 2), Vector3(x, 0.55, -2), mur)
		_bloc(Vector3(0.3, 1.0, 2), Vector3(x, 3.0, -2), mur)
		var vitre := _bloc(Vector3(0.06, 1.4, 2), Vector3(x - 0.2 * cote, 1.8, -2), Color.WHITE)
		var verre := StandardMaterial3D.new()
		verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		verre.albedo_color = Color(0.6, 0.8, 1.0, 0.3)
		verre.roughness = 0.05
		vitre.mesh.material = verre
		var nom: String = "fenetre%d" % cote
		ouvrants[nom] = [vitre, "position:z", -2.0, 0.0, false]
		zones.append([Vector3(x - 1.0 * cote, 0, -2), nom])

func _actionner(nom: String) -> void:
	var o: Array = ouvrants[nom]
	o[4] = not o[4]
	create_tween().tween_property(o[0], o[1], o[3] if o[4] else o[2], 0.6)

func _construire() -> void:
	var mur := Color(0.93, 0.85, 0.65)
	_bloc(Vector3(12, 0.1, 10), Vector3(0, 0.05, 0), Color(0.5, 0.35, 0.25))
	_bloc(Vector3(12, 3.5, 0.3), Vector3(0, 1.75, -5), mur)
	_bloc(Vector3(4.8, 3.5, 0.3), Vector3(-3.6, 1.75, 5), mur)
	_bloc(Vector3(4.8, 3.5, 0.3), Vector3(3.6, 1.75, 5), mur)
	_porte_et_fenetres(mur)
	toit = _bloc(Vector3(12.6, 0.3, 10.6), Vector3(0, 3.65, 0), Color(0.6, 0.15, 0.1), false)

	# Télé et deux fauteuils
	_bloc(Vector3(2.6, 0.6, 0.6), Vector3(-2.5, 0.4, -4.4), Color(0.3, 0.2, 0.1))
	for x in [-3.5, -1.5]:
		_bloc(Vector3(1.2, 0.5, 1.1), Vector3(x, 0.35, -1), Color.DARK_RED)
		_bloc(Vector3(1.2, 1.1, 0.3), Vector3(x, 0.65, -0.3), Color.DARK_RED)
		zones.append([Vector3(x, 0, -1.9), "fauteuil%s" % x])
	_creer_tele()
	zones.append([Vector3(-2.5, 0, -3.4), "tele"])

	# Frigo et armoire
	_bloc(Vector3(1.1, 2.2, 0.9), Vector3(4.8, 1.2, -4.3), Color.WHITE_SMOKE)
	zones.append([Vector3(4.8, 0, -3.2), "frigo"])
	_bloc(Vector3(0.8, 2.4, 2.2), Vector3(5.4, 1.3, 1.5), Color(0.4, 0.22, 0.1))
	zones.append([Vector3(4.3, 0, 1.5), "armoire"])

func _creer_tele() -> void:
	var vue := SubViewport.new()
	vue.size = Vector2i(640, 360)
	add_child(vue)
	tele = VideoStreamPlayer.new()
	tele.size = Vector2(640, 360)
	tele.expand = true
	vue.add_child(tele)
	var chemin := "res://scripts/video1.ogv"
	if ResourceLoader.exists(chemin):
		tele.stream = load(chemin)
		tele.finished.connect(tele.play)
	var ecran := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 1.46)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vue.get_texture()
	quad.material = mat
	ecran.mesh = quad
	ecran.position = Vector3(-2.5, 1.55, -4.6)
	add_child(ecran)

func _creer_menu() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 20
	add_child(calque)
	menu = VBoxContainer.new()
	menu.position = Vector2(500, 120)
	calque.add_child(menu)

func _bouton(texte: String, action: Callable) -> void:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(280, 70)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("action", action)
	menu.add_child(b)

# Gestion directe du toucher (l'émulation souris est désactivée dans le projet)
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for b in menu.get_children():
			if not b.is_queued_for_deletion() and b.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				b.get_meta("action").call()
				return

func _vider() -> void:
	for b in menu.get_children():
		menu.remove_child(b)
		b.queue_free()

func _afficher(nom: String) -> void:
	_vider()
	if nom == "porte" or nom.begins_with("fenetre"):
		_bouton("Ouvrir / fermer", _actionner.bind(nom))
	elif nom.begins_with("fauteuil"):
		_bouton("S'asseoir", _asseoir.bind(float(nom.trim_prefix("fauteuil"))))
	elif nom == "tele":
		_bouton("Allumer / éteindre la télé", _basculer_tele)
	elif nom == "frigo":
		_bouton("Ouvrir le frigo", _ouvrir_frigo)
	elif nom == "armoire":
		_bouton("Changer de vêtements", _ouvrir_armoire)

func _basculer_tele() -> void:
	if tele.is_playing():
		tele.stop()
	else:
		tele.play()

func _ouvrir_frigo() -> void:
	_vider()
	for plat in ["Attiéké poisson", "Alloco", "Riz sauce graine", "Bissap"]:
		_bouton(plat, _manger.bind(plat))

func _manger(plat: String) -> void:
	_vider()
	_bouton("Miam : " + plat + " (fermer)", _afficher.bind("frigo"))

func _ouvrir_armoire() -> void:
	_vider()
	var tenues := {"Orange": Color.ORANGE, "Blanc": Color.WHITE, "Vert": Color.SEA_GREEN, "Noir": Color(0.05, 0.05, 0.05)}
	for nom in tenues:
		_bouton("Tenue " + nom, _habiller.bind(tenues[nom]))

func _habiller(couleur: Color) -> void:
	habit.mesh.material.albedo_color = couleur
	habit.visible = true

func _asseoir(x: float) -> void:
	assis = true
	avant_assise = joueur.global_position
	joueur.velocity = Vector3.ZERO
	joueur.set_physics_process(false)
	joueur.global_position = to_global(Vector3(x, hauteur_assise, -0.9))
	_vider()
	_bouton("Allumer / éteindre la télé", _basculer_tele)
	_bouton("Se lever", _lever)

func _lever() -> void:
	assis = false
	joueur.global_position = avant_assise
	joueur.set_physics_process(true)
	zone_actuelle = "?"

func _process(_delta: float) -> void:
	if joueur == null or assis:
		return
	var p := to_local(joueur.global_position)
	toit.visible = not (abs(p.x) < 6 and abs(p.z) < 5)
	var proche := ""
	var distance := 1.3
	for z in zones:
		var d := Vector2(p.x - z[0].x, p.z - z[0].z).length()
		if d < distance:
			distance = d
			proche = z[1]
	if proche != zone_actuelle:
		zone_actuelle = proche
		_afficher(proche)
