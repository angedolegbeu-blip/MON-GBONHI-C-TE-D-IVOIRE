extends Node3D
## Ma maison : villa moderne entre X 57 à 66 et Z -49 à -11, façade vers la grande route (+X).
## Repère local : x = largeur de la façade (-19 à 19), z = profondeur (+4.5 = façade).

const LP = preload("res://scripts/lowpoly.gd")

const BLANC := Color(0.95, 0.95, 0.94)
const NOIR := Color(0.11, 0.12, 0.14)
const PIERRE := Color(0.55, 0.53, 0.5)
const BOIS := Color(0.55, 0.33, 0.16)
const VITRE := Color(0.25, 0.4, 0.55)
const ROUGE := Color(0.55, 0.08, 0.1)
const MUR_INT := Color(0.9, 0.85, 0.74)

var joueur: CharacterBody3D
var tele: VideoStreamPlayer
var ecran_mat := StandardMaterial3D.new()
var vue_tele: SubViewport
var porte_frigo: Node3D
var menu: VBoxContainer
var zones := [] # [position locale, nom]
var zone_actuelle := ""
var assis := false
var avant_assise := Vector3.ZERO
var camera_salon := Camera3D.new() # vue fixe quand on est assis
var blanc_mat := StandardMaterial3D.new()


func _ready() -> void:
	position = Vector3(61.5, 0, -30)
	rotation.y = PI / 2 # la façade regarde vers +X
	add_to_group("lieux") # visible dans la boussole
	set_meta("nom", "Ma maison")
	set_meta("couleur", Color(0.3, 1.0, 0.5))
	blanc_mat.albedo_color = BLANC
	blanc_mat.emission_enabled = true # la façade est à l'ombre : on l'éclaircit
	blanc_mat.emission = Color(0.28, 0.28, 0.28)
	camera_salon.fov = 70.0
	add_child(camera_salon)
	_structure()
	_facade()
	_garage()
	_jardin()
	_meubles()
	_creer_menu()
	joueur = get_parent().get_node_or_null("Player")
	if joueur == null:
		return
	joueur.global_position = to_global(Vector3(-1, 0.3, 2.0))
	joueur.set("_yaw", PI / 2) # la caméra regarde vers la télé


# Bloc de taille et centre donnés ; solide = infranchissable.
func _bloc(x: float, y: float, z: float, l: float, h: float, p: float, couleur: Color, solide := false) -> MeshInstance3D:
	var objet := LP.box(Vector3(l, h, p), couleur, Vector3(x, y, z))
	if couleur == BLANC:
		objet.material_override = blanc_mat
	add_child(objet)
	if solide:
		var corps := StaticBody3D.new()
		LP.add_box_collider(corps, Vector3(l, h, p))
		objet.add_child(corps)
	return objet


func _structure() -> void:
	_bloc(-7, 0.04, 0, 24, 0.08, 9, Color(0.62, 0.45, 0.3)) # parquet
	_bloc(0, 2.1, -4.3, 38, 4.2, 0.4, MUR_INT, true) # mur arrière
	_bloc(-18.8, 2.1, 0, 0.4, 4.2, 9, MUR_INT, true)
	_bloc(5, 2.1, 0, 0.4, 4.2, 9, MUR_INT, true)
	_bloc(-13.9, 2.1, 4.3, 10.2, 4.2, 0.4, MUR_INT, true) # façade, à gauche de la porte
	_bloc(-0.4, 2.1, 4.3, 10.8, 4.2, 0.4, MUR_INT, true) # à droite de la porte
	_bloc(-7.3, 3.7, 4.3, 3.0, 1.0, 0.4, MUR_INT, true) # au-dessus de la porte
	_bloc(-7, 4.35, 0, 24, 0.3, 9, BLANC, true) # plafond
	_bloc(-7, 6.5, -4.3, 24, 4.0, 0.4, BLANC, true) # étage (décor extérieur)
	_bloc(-18.8, 6.5, 0, 0.4, 4.0, 9, BLANC, true)
	_bloc(14.6, 6.5, -0.5, 0.4, 4.0, 8, BLANC, true)
	_bloc(-2.1, 8.6, -0.3, 33.4, 0.3, 8.4, NOIR) # toit
	for x in [-13.0, -5.0, 1.0]:
		var lampe := OmniLight3D.new()
		lampe.position = Vector3(x, 3.6, 0)
		lampe.omni_range = 9.0
		lampe.light_energy = 0.7
		lampe.light_color = Color(1.0, 0.9, 0.72)
		add_child(lampe)


func _facade() -> void:
	# tour de gauche : cadre blanc, grande baie vitrée et lames noires
	_bloc(-18.0, 4.9, 4.75, 2.0, 9.8, 0.5, BLANC, true)
	_bloc(-13.9, 9.45, 4.75, 10.2, 0.8, 0.9, BLANC)
	_bloc(-13.0, 6.65, 4.3, 8.4, 4.8, 0.3, NOIR)
	_bloc(-15.2, 4.5, 4.6, 3.6, 8.2, 0.15, VITRE)
	for y in [2.6, 4.6, 6.6]:
		_bloc(-15.2, y, 4.7, 3.6, 0.1, 0.1, NOIR)
	for i in 5:
		_bloc(-12.9 + i * 0.75, 4.55, 4.75, 0.4, 9.0, 0.5, NOIR)
	# entrée : porte en bois ouverte, lames noires et mur en pierre
	_bloc(-9.1, 1.6, 5.3, 0.15, 3.2, 1.9, BOIS, true)
	_bloc(-7.3, 3.45, 4.6, 3.4, 0.5, 0.2, NOIR)
	for i in 6:
		_bloc(-5.4 + i * 0.6, 2.1, 4.65, 0.35, 4.2, 0.3, NOIR)
	_bloc(1.35, 2.1, 4.55, 7.3, 4.2, 0.1, PIERRE)
	for y in [1.0, 2.0, 3.0]:
		_bloc(1.35, y, 4.62, 7.3, 0.05, 0.02, NOIR)
	# balcon blanc et grande fenêtre de l'étage
	_bloc(0.5, 4.6, 5.2, 21.0, 0.8, 1.8, BLANC)
	_bloc(1.7, 6.65, 4.4, 18.6, 3.3, 0.3, NOIR)
	for i in 4:
		_bloc(-3.9 + i * 3.3, 6.5, 4.6, 3.1, 2.8, 0.1, VITRE)
	_bloc(1.7, 8.55, 5.0, 18.6, 0.6, 1.4, BLANC)
	_bloc(10.7, 6.7, 5.0, 0.6, 3.6, 1.4, BLANC)
	_bloc(-7.3, 6.7, 5.0, 0.5, 3.6, 1.4, BLANC)
	_bloc(2.2, 9.45, 0.5, 11.3, 1.2, 7.0, NOIR)
	# à droite : lames noires et pilier blanc
	for i in 4:
		_bloc(11.4 + i * 0.8, 6.8, 4.6, 0.45, 4.2, 0.4, NOIR)
	_bloc(12.8, 6.7, 4.2, 3.6, 4.0, 0.2, BLANC)
	_bloc(15.4, 7.0, 4.6, 1.8, 5.0, 0.8, BLANC)


func _garage() -> void:
	_bloc(12, 0.05, 0.3, 14, 0.1, 9, Color(0.75, 0.75, 0.73))
	_bloc(12, 2.1, -3.9, 13.6, 4.2, 0.4, NOIR, true)
	_bloc(18.8, 2.1, 0.5, 0.4, 4.2, 9, BLANC, true)
	_bloc(19.1, 2.3, 4.9, 0.5, 4.6, 0.5, NOIR, true)
	_bloc(12.1, 4.45, 4.9, 14.5, 0.5, 0.5, NOIR)
	_bloc(12, 4.3, 0.3, 14, 0.2, 9, BLANC, true)
	_voiture_concept(Vector3(12, 0.06, 0.6))


# Devanture pavée jusqu'à la route goudronnée (z local 32.5 = bord de la route).
func _jardin() -> void:
	var herbe := Color(0.22, 0.52, 0.18)
	var bordure := Color(0.93, 0.93, 0.9)
	_paves(5.2, 19.0, 4.5, 29.4, Color(0.62, 0.62, 0.63), Color(0.72, 0.71, 0.69)) # allée du garage
	_paves(-9.6, -5.0, 4.5, 29.4, Color(0.75, 0.5, 0.36), Color(0.83, 0.62, 0.45)) # allée de la porte
	_paves(-21.0, 21.0, 29.4, 32.6, Color(0.55, 0.55, 0.57), Color(0.66, 0.66, 0.67)) # trottoir
	for pelouse in [[-21.0, -9.9], [-4.7, 4.9], [19.3, 21.0]]:
		var milieu: float = (pelouse[0] + pelouse[1]) / 2.0
		var large: float = pelouse[1] - pelouse[0]
		_bloc(milieu, 0.04, 17.0, large, 0.08, 24.6, herbe)
		for x in pelouse:
			_bloc(x, 0.11, 17.0, 0.2, 0.22, 24.8, bordure)
	for x in [-16.5, -11.8, -2.6, 2.6]:
		_boule(Vector3(x, 0.45, 6.2), Vector3(1.8, 0.9, 1.1), herbe.darkened(0.15))
		for i in 5:
			_boule(Vector3(x - 0.6 + i * 0.3, 0.9, 6.3 + 0.25 * (i % 2)), Vector3(0.28, 0.28, 0.28), Color(0.62, 0.4, 0.8))
	for place in [Vector3(-18.5, 0, 9), Vector3(-15, 0, 23), Vector3(0, 0, 23), Vector3(20.1, 0, 12), Vector3(20.1, 0, 25)]:
		_palmier(place)
	for z in [9.0, 16.0, 23.0, 28.6]:
		for x in [-10.3, -4.3, 4.6]:
			_bloc(x, 0.55, z, 0.14, 1.0, 0.14, NOIR, true)
			_lumiere(Vector3(x, 1.18, z), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.86, 0.55))


func _paves(x0: float, x1: float, z0: float, z1: float, a: Color, b: Color) -> void:
	_bloc((x0 + x1) / 2.0, 0.035, (z0 + z1) / 2.0, x1 - x0, 0.07, z1 - z0, a.darkened(0.45)) # joints
	var colonnes := int(round((x1 - x0) / 1.15))
	var rangs := int(round((z1 - z0) / 1.15))
	var pas := Vector2((x1 - x0) / colonnes, (z1 - z0) / rangs)
	for teinte in 2:
		var cube := BoxMesh.new()
		cube.size = Vector3(pas.x - 0.07, 0.04, pas.y - 0.07)
		cube.material = LP.material(a if teinte == 0 else b)
		var places: Array[Vector3] = []
		for i in colonnes:
			for j in rangs:
				if (i + j) % 2 == teinte:
					places.append(Vector3(x0 + (i + 0.5) * pas.x, 0.072, z0 + (j + 0.5) * pas.y))
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.mesh = cube
		lot.instance_count = places.size()
		for i in places.size():
			lot.set_instance_transform(i, Transform3D(Basis(), places[i]))
		var objet := MultiMeshInstance3D.new()
		objet.multimesh = lot
		add_child(objet)


func _palmier(p: Vector3) -> void:
	_bloc(p.x, 3.0, p.z, 0.4, 6.0, 0.4, BOIS.darkened(0.2), true)
	for i in 7:
		var palme := Node3D.new()
		palme.position = p + Vector3(0, 6.0, 0)
		palme.rotation.y = TAU * i / 7.0
		add_child(palme)
		var feuille := LP.box(Vector3(2.4, 0.08, 0.6), Color(0.16, 0.5, 0.2), Vector3(1.05, -0.2, 0))
		feuille.rotation.z = -0.35
		palme.add_child(feuille)
	_boule(p + Vector3(0, 6.05, 0), Vector3(0.8, 0.6, 0.8), Color(0.2, 0.42, 0.15))


func _boule(pos: Vector3, taille: Vector3, couleur: Color) -> void:
	var objet := LP.sphere(0.5, couleur, pos, 14)
	objet.scale = taille
	add_child(objet)


func _lumiere(pos: Vector3, taille: Vector3, couleur: Color, parent: Node3D = self) -> void:
	var objet := LP.sphere(0.5, couleur, pos, 14)
	objet.scale = taille
	objet.material_override = _matiere(couleur, 0.0, 0.4, 1.6)
	parent.add_child(objet)


func _matiere(couleur: Color, metal: float, rugosite: float, eclat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.metallic = metal
	m.roughness = rugosite
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if eclat > 0.0:
		m.emission_enabled = true
		m.emission = couleur
		m.emission_energy_multiplier = eclat
	return m


# Carrosserie lisse : des coupes [z, demi-largeur, bas, haut] reliées entre elles.
func _galbe(parent: Node3D, coupes: Array, matiere: Material, decalage_x := 0.0) -> void:
	# coupes intermédiaires (courbe de Catmull-Rom) pour des lignes bien rondes
	var fines: Array = []
	for i in coupes.size() - 1:
		for k in 5:
			var coupe := []
			for c in 4:
				coupe.append(cubic_interpolate(coupes[i][c], coupes[i + 1][c],
					coupes[maxi(i - 1, 0)][c], coupes[mini(i + 2, coupes.size() - 1)][c], k / 5.0))
			fines.append(coupe)
	fines.append(coupes[-1])
	const N := 28
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for coupe in fines:
		var centre: float = (coupe[2] + coupe[3]) / 2.0
		var demi: float = maxf((coupe[3] - coupe[2]) / 2.0, 0.01)
		for j in N:
			var angle := TAU * j / N
			var cx := cos(angle)
			var cy := sin(angle)
			outil.add_vertex(Vector3(decalage_x + signf(cx) * pow(absf(cx), 0.75) * maxf(coupe[1], 0.01),
				centre + signf(cy) * pow(absf(cy), 0.75) * demi, coupe[0]))
	for i in fines.size() - 1:
		for j in N:
			var a := i * N + j
			var b := i * N + (j + 1) % N
			for sommet in [a, a + N, b, b, a + N, b + N]:
				outil.add_index(sommet)
	for bout in [0, fines.size() - 1]: # on ferme les deux extrémités
		var coupe: Array = fines[bout]
		var milieu_i: int = fines.size() * N + (0 if bout == 0 else 1)
		outil.add_vertex(Vector3(decalage_x, (coupe[2] + coupe[3]) / 2.0, coupe[0]))
		for j in N:
			var a: int = bout * N + j
			var b: int = bout * N + (j + 1) % N
			for sommet in ([milieu_i, a, b] if bout == 0 else [milieu_i, b, a]):
				outil.add_index(sommet)
	outil.generate_normals()
	var objet := MeshInstance3D.new()
	objet.mesh = outil.commit()
	objet.material_override = matiere
	parent.add_child(objet)


# Voiture futuriste d'après la photo, sans logo. Avant vers +z.
func _voiture_concept(pos: Vector3) -> void:
	var auto := Node3D.new()
	auto.position = pos
	add_child(auto)
	var blanc := _matiere(Color(0.9, 0.91, 0.96), 0.35, 0.22)
	var verre := _matiere(Color(0.03, 0.035, 0.06), 0.7, 0.08)
	var violet := _matiere(Color(0.36, 0.06, 0.62), 0.2, 0.15, 0.9)
	# caisse basse et grande bulle vitrée
	_galbe(auto, [[-2.75, 0.55, 0.5, 0.85], [-2.35, 1.0, 0.32, 1.2], [-1.0, 1.3, 0.25, 1.2], [1.0, 1.3, 0.25, 1.14], [2.2, 1.05, 0.3, 1.0], [2.62, 0.75, 0.42, 0.75]], blanc)
	_galbe(auto, [[-2.55, 0.3, 0.85, 1.05], [-1.8, 0.95, 0.7, 1.62], [-0.5, 1.2, 0.55, 1.95], [0.6, 1.15, 0.55, 1.9], [1.7, 0.95, 0.6, 1.45], [2.55, 0.8, 0.55, 1.02], [2.78, 0.6, 0.6, 0.85]], verre)
	# grandes vitres latérales noires entre les roues
	for c in [-1.0, 1.0]:
		_galbe(auto, [[-1.15, 0.03, 0.85, 1.05], [-0.6, 0.1, 0.72, 1.48], [0.4, 0.11, 0.7, 1.52], [1.15, 0.03, 0.82, 1.08]], verre, 1.25 * c)
		_galbe(auto, [[-1.3, 0.05, 0.35, 0.6], [-0.7, 0.14, 0.26, 0.74], [0.7, 0.14, 0.26, 0.74], [1.3, 0.05, 0.35, 0.6]], blanc, 1.27 * c) # bas de caisse
	# jupe noire et panneau violet lumineux à l'avant
	_galbe(auto, [[-2.3, 1.0, 0.18, 0.4], [2.3, 1.0, 0.18, 0.4], [2.7, 0.7, 0.24, 0.42]], verre)
	_galbe(auto, [[2.45, 0.93, 0.4, 1.0], [2.75, 0.9, 0.4, 0.96], [2.84, 0.78, 0.46, 0.9]], violet)
	for c in [-1.0, 1.0]:
		# ailes rondes au-dessus des roues
		for essieu in [-1.75, 1.75]:
			_galbe(auto, [[essieu - 1.05, 0.05, 0.55, 0.7], [essieu - 0.75, 0.3, 0.55, 1.2], [essieu, 0.36, 0.62, 1.42], [essieu + 0.75, 0.33, 0.45, 1.22], [essieu + 1.08, 0.08, 0.5, 0.75]], blanc, 1.25 * c)
			# roues à flasques blancs et moyeu violet
			var roue := Node3D.new()
			roue.position = Vector3(1.38 * c, 0.6, essieu)
			auto.add_child(roue)
			for disque in [[0.6, 0.34, 0.0, verre], [0.52, 0.1, 0.19, blanc], [0.16, 0.08, 0.25, violet], [0.07, 0.06, 0.3, blanc]]:
				var forme := CylinderMesh.new()
				forme.top_radius = disque[0]
				forme.bottom_radius = disque[0]
				forme.height = disque[1]
				forme.radial_segments = 32
				var objet := MeshInstance3D.new()
				objet.mesh = forme
				objet.material_override = disque[3]
				objet.rotation.z = PI / 2
				objet.position.x = disque[2] * c
				roue.add_child(objet)
		_lumiere(Vector3(1.27 * c, 0.98, 2.74), Vector3(0.2, 0.2, 0.12), Color(1.0, 0.88, 0.95), auto)
	var lampe := OmniLight3D.new() # éclaire le garage
	lampe.position = Vector3(-1.5, 3.3, 3.0)
	lampe.omni_range = 7.0
	lampe.light_energy = 0.9
	auto.add_child(lampe)
	var corps := StaticBody3D.new()
	LP.add_box_collider(corps, Vector3(3.2, 1.6, 5.6), Vector3(0, 0.9, 0))
	auto.add_child(corps)


func _meubles() -> void:
	# salon : meuble télé, écran et deux fauteuils
	_bloc(-1, 0.4, -3.7, 3.4, 0.7, 0.7, BOIS, true)
	_creer_tele()
	for x in [-2.5, 0.5]:
		_bloc(x, 0.35, -0.6, 1.3, 0.5, 1.1, ROUGE, true)
		_bloc(x, 0.9, 0.05, 1.3, 1.0, 0.25, ROUGE, true)
		for c in [-0.75, 0.75]:
			_bloc(x + c, 0.6, -0.5, 0.2, 0.55, 1.2, ROUGE.darkened(0.3), true)
		zones.append([Vector3(x, 0, -1.6), "fauteuil%s" % x])
	zones.append([Vector3(-1, 0, -2.8), "tele"])
	# cuisine : frigo (la porte s'ouvre) et table
	_bloc(-16.5, 1.2, -3.75, 1.5, 2.3, 0.7, Color(0.8, 0.85, 0.9), true)
	for i in 3:
		_bloc(-16.5, 0.6 + i * 0.6, -3.38, 1.1, 0.25, 0.05, [Color.ORANGE, Color.SEA_GREEN, ROUGE][i])
	porte_frigo = Node3D.new()
	porte_frigo.position = Vector3(-17.25, 1.2, -3.3)
	add_child(porte_frigo)
	porte_frigo.add_child(LP.box(Vector3(1.5, 2.3, 0.1), BLANC, Vector3(0.75, 0, 0)))
	porte_frigo.add_child(LP.box(Vector3(0.08, 0.8, 0.08), NOIR, Vector3(1.3, 0, 0.09)))
	zones.append([Vector3(-16.5, 0, -2.4), "frigo"])
	_bloc(-14.5, 0.8, 0.5, 2.4, 0.15, 1.4, BOIS, true)
	_bloc(-14.5, 0.4, 0.5, 0.3, 0.75, 0.3, BOIS)
	# chambre : armoire
	_bloc(-11, 1.45, -3.7, 2.6, 2.8, 0.8, BOIS.darkened(0.3), true)
	_bloc(-11, 1.45, -3.28, 0.06, 2.6, 0.02, NOIR)
	zones.append([Vector3(-11, 0, -2.4), "armoire"])


func _creer_tele() -> void:
	vue_tele = SubViewport.new()
	vue_tele.size = Vector2i(640, 360)
	add_child(vue_tele)
	tele = VideoStreamPlayer.new()
	tele.size = Vector2(640, 360)
	tele.expand = true
	vue_tele.add_child(tele)
	if ResourceLoader.exists("res://scripts/video1.ogv"):
		tele.stream = load("res://scripts/video1.ogv")
		tele.finished.connect(tele.play)
	_bloc(-1, 1.9, -4.05, 3.4, 2.0, 0.08, NOIR)
	ecran_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ecran_mat.albedo_color = Color.BLACK
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 1.8)
	quad.material = ecran_mat
	var ecran := MeshInstance3D.new()
	ecran.mesh = quad
	ecran.position = Vector3(-1, 1.9, -3.99)
	add_child(ecran)


func _creer_menu() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 8
	add_child(calque)
	menu = VBoxContainer.new()
	menu.position = Vector2(20, 170)
	calque.add_child(menu)


func _bouton(texte: String, action: Callable) -> void:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(300, 70)
	b.add_theme_font_size_override("font_size", 24)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("action", action)
	menu.add_child(b)


# Toucher direct (et clic de souris, grâce à l'émulation tactile du projet).
func _input(event: InputEvent) -> void:
	if not menu.visible or not (event is InputEventScreenTouch and event.pressed):
		return
	for b in menu.get_children():
		if b.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			b.get_meta("action").call()
			return


func _vider() -> void:
	for b in menu.get_children():
		menu.remove_child(b)
		b.queue_free()


func _afficher(nom: String) -> void:
	_vider()
	porte_frigo.rotation.y = 0.0
	if nom.begins_with("fauteuil"):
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
		ecran_mat.albedo_texture = null
		ecran_mat.albedo_color = Color.BLACK
	else:
		tele.play()
		ecran_mat.albedo_texture = vue_tele.get_texture()
		ecran_mat.albedo_color = Color.WHITE


func _ouvrir_frigo() -> void:
	_vider()
	porte_frigo.rotation.y = -1.9
	for plat in ["Attiéké poisson", "Alloco", "Riz sauce graine", "Bissap"]:
		_bouton(plat, _manger.bind(plat))


func _manger(plat: String) -> void:
	_vider()
	_bouton("Miam : %s ! (fermer)" % plat, _afficher.bind("frigo"))


func _ouvrir_armoire() -> void:
	_vider()
	var tenues := {"Orange": Color(0.97, 0.5, 0.0), "Blanc": Color.WHITE, "Vert": Color.SEA_GREEN, "Noir": Color(0.05, 0.05, 0.05)}
	for nom in tenues:
		_bouton("Tenue " + nom, _habiller.bind(tenues[nom]))


func _habiller(couleur: Color) -> void:
	var modele: Node3D = joueur.get("_model")
	modele.get_child(0).material_override = LP.material(couleur) # le haut


func _asseoir(x: float) -> void:
	assis = true
	avant_assise = joueur.global_position
	joueur.velocity = Vector3.ZERO
	joueur.set_physics_process(false)
	joueur.global_position = to_global(Vector3(x, -0.08, -0.55))
	joueur.get("_model").rotation.y = PI / 2 # face à la télé
	for jambe in joueur.get("_legs"):
		jambe.rotation.x = PI / 2
	camera_salon.look_at_from_position(to_global(Vector3(3.6, 2.7, 1.6)), to_global(Vector3(-1.2, 1.1, -2.2)))
	camera_salon.current = true
	_vider()
	_bouton("Allumer / éteindre la télé", _basculer_tele)
	_bouton("Se lever", _lever)


func _lever() -> void:
	assis = false
	for jambe in joueur.get("_legs"):
		jambe.rotation.x = 0.0
	joueur.global_position = avant_assise
	joueur.set_physics_process(true)
	joueur.get("_camera").current = true
	zone_actuelle = "?"


func _process(_delta: float) -> void:
	if joueur == null:
		return
	menu.visible = joueur.controls == null or not joueur.controls.menu_open
	if assis:
		return
	var p := to_local(joueur.global_position)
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
