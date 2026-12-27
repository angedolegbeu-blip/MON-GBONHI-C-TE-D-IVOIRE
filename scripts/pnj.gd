extends Node3D
## Habitants autonomes (PNJ) : corps complet animé, petite intelligence artificielle
## (besoins + choix + hasard) et événements aléatoires. Fonctionne hors ligne.
## Tous les corps sont dessinés en trois lots, pour que le jeu reste fluide.

enum { ATTENDRE, MARCHER, ALLER, ACHETER, DISCUTER, ASSIS, DANSER, TRAVAILLER, SALUER, ACCLAMER, REGARDER, FUIR }

const VISIBLE_MAX := 70
const PORTEE_VUE := 95.0   # au-delà, le PNJ n'est pas dessiné
const PORTEE_VIE := 140.0  # au-delà, il est mis en pause

const PEAUX := [Color(0.36, 0.22, 0.14), Color(0.45, 0.28, 0.17), Color(0.27, 0.16, 0.1), Color(0.55, 0.36, 0.22)]
const HABITS := [Color(0.95, 0.5, 0.05), Color(0.1, 0.55, 0.3), Color(0.15, 0.4, 0.8), Color(0.85, 0.15, 0.1),
	Color(0.95, 0.75, 0.15), Color(0.94, 0.94, 0.9), Color(0.5, 0.2, 0.55), Color(0.05, 0.55, 0.6)]
const BAS := [Color(0.13, 0.14, 0.18), Color(0.2, 0.28, 0.45), Color(0.45, 0.35, 0.22), Color(0.3, 0.3, 0.32)]
const NOIR := Color(0.05, 0.04, 0.04)

const PHRASES_SALUT := ["Bonne arrivée !", "C'est comment ?", "Y'a quoi ?", "Akwaba !", "Ça dit quoi ?"]
const PHRASES_CAUSE := ["Tu as vu le match ?", "Le prix a monté hein !", "On est ensemble.", "Faut pas me dire !", "Ça va aller."]
const PHRASES_ACHAT := ["C'est combien ?", "Faut diminuer !", "Ajoute un peu."]


class Pnj:
	var zone: int
	var noeud := 0        # dernier point de passage
	var but := 0          # point à atteindre
	var suite := ATTENDRE # action à faire en arrivant
	var etat := ATTENDRE
	var t := 0.0          # temps restant dans l'action
	var pos := Vector3.ZERO
	var cible := Vector3.ZERO
	var ecart := Vector3.ZERO # chacun marche un peu à côté du tracé
	var cap := 0.0
	var vitesse := 1.4
	var phase := 0.0
	var faim := 0.0
	var fatigue := 0.0
	var envie := 0.0      # envie de parler
	var repos_salut := 0.0
	var taille := 1.0
	var femme := false
	var peau: Color
	var haut: Color
	var bas: Color


var _zones: Array = [] # {nom, centre, points, voisins, nombre}
var _pnj: Array[Pnj] = []
var _rng := RandomNumberGenerator.new()
var _lots := {}
var _bulles: Array = [] # [Label3D, Pnj, temps]
var _annonce: Label
var _annonce_t := 0.0
var _prochain := 12.0
var _conduite: Node
var _n := {} # nombre d'instances remplies dans chaque lot


func _ready() -> void:
	_rng.randomize()
	_creer_zones()
	_creer_lots()
	_peupler()
	_creer_textes()


# ---------- les lieux où l'on peut marcher ----------
func _creer_zones() -> void:
	_zone("marche", _serie(-560.0, 10.0, 24), _serie(-216.0, 12.0, 17), 90, 1.5)
	_zone("plage", [-646.0, -631.0, -616.0], _serie(-228.0, 16.0, 31), 32, 1.2)
	_zone("industrie", [-516.0, -508.0, -500.0], _serie(36.0, 12.0, 14), 18, 1.0)
	_zone("precaire", [-378.0, -374.0], _serie(18.0, 10.0, 26), 42, 0.8)
	_zone("cite", [193.0], _serie(312.0, 12.0, 12), 8, 0.4)
	_zone("cite", [207.0], _serie(312.0, 12.0, 12), 8, 0.4)


func _serie(debut: float, pas: float, nombre: int) -> Array:
	var s := []
	for i in nombre:
		s.append(debut + i * pas)
	return s


func _zone(nom: String, xs: Array, zs: Array, nombre: int, ecart: float) -> void:
	var points: Array[Vector3] = []
	var voisins: Array = []
	for i in xs.size():
		for j in zs.size():
			points.append(Vector3(xs[i], 0, zs[j]))
			var v: Array[int] = []
			if i > 0:
				v.append((i - 1) * zs.size() + j)
			if i < xs.size() - 1:
				v.append((i + 1) * zs.size() + j)
			if j > 0:
				v.append(i * zs.size() + j - 1)
			if j < zs.size() - 1:
				v.append(i * zs.size() + j + 1)
			voisins.append(v)
	var centre := Vector3((xs[0] + xs[-1]) / 2.0, 0, (zs[0] + zs[-1]) / 2.0)
	_zones.append({"nom": nom, "centre": centre, "points": points, "voisins": voisins, "nombre": nombre, "ecart": ecart})


func _peupler() -> void:
	for z in _zones.size():
		var zone: Dictionary = _zones[z]
		for i in zone.nombre:
			var p := Pnj.new()
			p.zone = z
			p.noeud = _rng.randi() % zone.points.size()
			p.but = p.noeud
			p.ecart = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * zone.ecart
			p.pos = zone.points[p.noeud] + p.ecart
			p.cible = p.pos
			p.cap = _rng.randf() * TAU
			p.faim = _rng.randf()
			p.fatigue = _rng.randf() * 0.6
			p.envie = _rng.randf()
			p.taille = _rng.randf_range(0.9, 1.1) * (0.7 if _rng.randf() < 0.1 else 1.0) # quelques enfants
			p.femme = _rng.randf() < 0.45
			p.peau = PEAUX[_rng.randi() % PEAUX.size()]
			p.haut = HABITS[_rng.randi() % HABITS.size()]
			p.bas = HABITS[_rng.randi() % HABITS.size()] if p.femme else BAS[_rng.randi() % BAS.size()]
			p.t = _rng.randf() * 3.0
			_pnj.append(p)


# ---------- intelligence : que faire maintenant ? ----------
func _decider(p: Pnj) -> void:
	var zone: Dictionary = _zones[p.zone]
	var choix := {MARCHER: 0.7 + _rng.randf()}
	choix[ATTENDRE] = 0.2 + _rng.randf() * 0.5
	choix[ASSIS] = p.fatigue * 1.8
	choix[DISCUTER] = p.envie * 1.5 + _rng.randf() * 0.3
	if zone.nom == "marche":
		choix[ACHETER] = p.faim * 1.8 + _rng.randf() * 0.4
	if zone.nom == "industrie":
		choix[TRAVAILLER] = 1.0 + _rng.randf()
	if zone.nom == "plage" or zone.nom == "precaire":
		choix[DANSER] = _rng.randf() * 1.2
	var meilleur := MARCHER
	for c in choix:
		if choix[c] > choix[meilleur]:
			meilleur = c

	if meilleur == DISCUTER:
		var ami := _voisin_libre(p)
		if ami != null:
			var sens := (ami.pos - p.pos).normalized()
			_commencer(p, DISCUTER, _rng.randf_range(5, 10))
			_commencer(ami, ALLER, 12.0)
			ami.suite = DISCUTER
			ami.cible = p.pos + sens * 1.1
			p.cap = atan2(sens.x, sens.z)
			_parler(p, PHRASES_CAUSE)
			return
		meilleur = MARCHER
	match meilleur:
		MARCHER:
			_partir(p, _rng.randi() % zone.points.size(), ATTENDRE)
		ACHETER: # se placer devant un étal voisin
			var n: Vector3 = zone.points[p.noeud]
			var sx := -1.0 if _rng.randf() < 0.5 else 1.0
			var sz := -1.0 if _rng.randf() < 0.5 else 1.0
			var etal := n + Vector3(5.0 * sx, 0, 6.0 * sz)
			if absf(etal.z + 120.0) < 11.0 or absf(etal.z) < 14.0 or etal.x < -566.0 or etal.x > -334.0 \
					or int(round((etal.x + 565.0) / 10.0)) % 8 == 4:
				_partir(p, _rng.randi() % zone.points.size(), ATTENDRE)
				return
			_commencer(p, ALLER, 15.0)
			p.suite = ACHETER
			p.cible = etal + Vector3(_rng.randf_range(-1, 1), 0, -1.8 * sz)
		ASSIS:
			_commencer(p, ASSIS, _rng.randf_range(8, 18))
		TRAVAILLER:
			_commencer(p, TRAVAILLER, _rng.randf_range(6, 14))
		DANSER:
			_commencer(p, DANSER, _rng.randf_range(5, 10))
		_:
			_commencer(p, ATTENDRE, _rng.randf_range(1, 4))


func _commencer(p: Pnj, etat: int, duree: float) -> void:
	p.etat = etat
	p.t = duree


func _partir(p: Pnj, but: int, suite: int, allure := 1.0) -> void:
	p.but = but
	p.suite = suite
	p.vitesse = _rng.randf_range(1.1, 1.8) * allure
	p.cible = _zones[p.zone].points[p.noeud] + p.ecart
	_commencer(p, MARCHER, 60.0)


func _voisin_libre(p: Pnj) -> Pnj:
	for autre in _pnj:
		if autre != p and autre.zone == p.zone and (autre.etat == ATTENDRE or autre.etat == MARCHER) \
				and autre.pos.distance_squared_to(p.pos) < 64.0:
			return autre
	return null


# prochain point de passage : le voisin le plus proche du but
func _avancer_trace(p: Pnj) -> bool:
	if p.noeud == p.but:
		return false
	var zone: Dictionary = _zones[p.zone]
	var vers: Vector3 = zone.points[p.but]
	var meilleur: int = p.noeud
	var d := 1e18
	for v in zone.voisins[p.noeud]:
		var dv: float = zone.points[v].distance_to(vers) + _rng.randf() * 2.0
		if dv < d:
			d = dv
			meilleur = v
	p.noeud = meilleur
	p.cible = zone.points[meilleur] + p.ecart
	return true


# va vers la cible ; renvoie vrai une fois arrivé
func _marcher(p: Pnj, delta: float, vitesse: float) -> bool:
	var d := p.cible - p.pos
	d.y = 0
	var reste := d.length()
	if reste < 0.15:
		return true
	var sens := d / reste
	p.pos += sens * minf(vitesse * delta, reste)
	p.cap = lerp_angle(p.cap, atan2(sens.x, sens.z), minf(1.0, 10.0 * delta))
	p.phase += delta * vitesse * 4.5
	return false


func _vivre(p: Pnj, delta: float) -> void:
	p.t -= delta
	p.faim = minf(1.0, p.faim + delta / 90.0)
	p.envie = minf(1.0, p.envie + delta / 60.0)
	p.repos_salut -= delta
	match p.etat:
		MARCHER, FUIR:
			if _marcher(p, delta, p.vitesse * (2.6 if p.etat == FUIR else 1.0)):
				p.fatigue = minf(1.0, p.fatigue + 0.03)
				if not _avancer_trace(p):
					_commencer(p, p.suite, _rng.randf_range(3, 9))
					p.suite = ATTENDRE
		ALLER:
			if _marcher(p, delta, p.vitesse) or p.t <= 0.0:
				var action := p.suite
				p.suite = ATTENDRE
				_commencer(p, action, _rng.randf_range(4, 8))
				if action == ACHETER: # face à l'étal (le long de Z)
					var n: Vector3 = _zones[p.zone].points[p.noeud]
					p.cap = 0.0 if p.pos.z > n.z else PI
					_parler(p, PHRASES_ACHAT)
		_:
			p.phase += delta * 5.0
			if p.etat == ASSIS:
				p.fatigue = maxf(0.0, p.fatigue - delta / 12.0)
			elif p.etat == ACHETER:
				p.faim = maxf(0.0, p.faim - delta / 5.0)
			elif p.etat == DISCUTER:
				p.envie = maxf(0.0, p.envie - delta / 6.0)
			if p.t <= 0.0:
				_decider(p)


# ---------- réactions au joueur et aux voitures ----------
func _reagir(p: Pnj, joueur: Node3D, voiture: Node3D, vitesse: float, delta: float) -> void:
	if voiture != null:
		var d := p.pos - voiture.global_position
		d.y = 0
		if absf(vitesse) > 3.0 and d.length_squared() < 81.0 and p.etat != FUIR:
			var cote := voiture.global_basis.z.cross(Vector3.UP).normalized()
			if cote.length() < 0.5:
				cote = Vector3.RIGHT
			cote *= signf(cote.dot(d) + 0.001)
			p.but = p.noeud
			p.suite = ATTENDRE
			p.vitesse = 1.8
			p.cible = p.pos + (cote + d.normalized() * 0.5).normalized() * 3.5
			_commencer(p, FUIR, 3.0)
		return
	if joueur == null:
		return
	var e := p.pos - joueur.global_position
	e.y = 0
	var dist := e.length()
	if dist < 0.9 and dist > 0.01: # s'écarter
		p.pos += e / dist * delta * 2.0
	elif dist < 3.5 and p.repos_salut <= 0.0 and (p.etat == MARCHER or p.etat == ATTENDRE):
		p.repos_salut = 40.0
		if _rng.randf() < 0.55:
			p.but = p.noeud
			p.cap = atan2(-e.x, -e.z)
			_commencer(p, SALUER, 2.5)
			_parler(p, PHRASES_SALUT)


# ---------- événements aléatoires ----------
func _evenement(ici: Vector3) -> void:
	var proches: Array = []
	for p in _pnj:
		if p.pos.distance_squared_to(ici) < 2500.0:
			proches.append(p)
	if proches.size() < 4:
		return
	var centre: Pnj = proches[_rng.randi() % proches.size()]
	var nom: String = _zones[centre.zone].nom
	var types := ["musique", "but", "attroupement", "course"]
	if nom == "marche":
		types.append("arrivage")
	var type: String = types[_rng.randi() % types.size()]
	_annoncer({"musique": "De la musique ! Les gens se mettent à danser.", "but": "But des Éléphants ! Tout le monde crie.",
		"attroupement": "Il se passe quelque chose… les curieux arrivent.", "course": "Les jeunes font la course !",
		"arrivage": "Arrivage au marché ! Les clients accourent."}[type])
	for p in proches:
		if type == "but":
			_commencer(p, ACCLAMER, _rng.randf_range(4, 7))
			continue
		if p.zone != centre.zone:
			continue
		match type:
			"musique":
				_partir(p, centre.noeud, DANSER, 1.4)
			"attroupement":
				_partir(p, centre.noeud, REGARDER, 1.3)
			"arrivage":
				_partir(p, centre.noeud, ATTENDRE, 2.0)
				p.faim = 1.0
			"course":
				if _rng.randf() < 0.5:
					_partir(p, _rng.randi() % _zones[p.zone].points.size(), ATTENDRE, 2.8)
	if type == "but":
		_parler(centre, ["BUUUT !!!"])


# ---------- boucle ----------
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	delta = minf(delta, 0.1)
	var ici := camera.global_position
	ici.y = 0
	var joueur: Node3D = get_parent().get_node_or_null("Player")
	if _conduite == null:
		for n in get_parent().get_children():
			if n.get_script() != null and n.get_script().resource_path.ends_with("/conduite.gd"):
				_conduite = n
	var voiture: Node3D = _conduite.get("_voiture") if _conduite != null else null
	var vitesse: float = _conduite.get("_vitesse") if voiture != null else 0.0

	_n = {"boite": 0, "boule": 0, "pagne": 0}
	var dessines := 0
	for p in _pnj:
		var d2 := p.pos.distance_squared_to(ici)
		if d2 > PORTEE_VIE * PORTEE_VIE:
			continue
		_vivre(p, delta)
		if d2 < 144.0 or voiture != null:
			_reagir(p, joueur, voiture, vitesse, delta)
		if d2 < PORTEE_VUE * PORTEE_VUE and dessines < VISIBLE_MAX:
			_dessiner(p)
			dessines += 1
	for cle in _lots:
		_lots[cle].visible_instance_count = _n[cle]

	_prochain -= delta
	if _prochain <= 0.0:
		_prochain = _rng.randf_range(25, 50)
		_evenement(ici)
	_annonce_t -= delta
	_annonce.visible = _annonce_t > 0.0
	for b in _bulles:
		b[2] -= delta
		var label: Label3D = b[0]
		label.visible = b[2] > 0.0
		if label.visible:
			label.position = (b[1] as Pnj).pos + Vector3(0, 2.4 * b[1].taille, 0)


# ---------- dessin du corps ----------
func _creer_lots() -> void:
	var boule := SphereMesh.new()
	boule.radius = 0.5
	boule.height = 1.0
	boule.radial_segments = 8
	boule.rings = 4
	var pagne := CylinderMesh.new()
	pagne.top_radius = 0.22
	pagne.bottom_radius = 0.34
	pagne.height = 1.0
	pagne.radial_segments = 8
	pagne.rings = 1
	var matiere := StandardMaterial3D.new()
	matiere.vertex_color_use_as_albedo = true
	matiere.vertex_color_is_srgb = true
	matiere.roughness = 1.0
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var formes := {"boite": [BoxMesh.new(), 8], "boule": [boule, 4], "pagne": [pagne, 1]}
	for cle in formes:
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.use_colors = true
		lot.mesh = formes[cle][0]
		lot.instance_count = VISIBLE_MAX * formes[cle][1]
		lot.visible_instance_count = 0
		var objet := MultiMeshInstance3D.new()
		objet.multimesh = lot
		objet.material_override = matiere
		objet.custom_aabb = AABB(Vector3(-800, -5, -400), Vector3(1200, 20, 1000))
		add_child(objet)
		_lots[cle] = lot


func _piece(forme: String, place: Transform3D, taille: Vector3, couleur: Color) -> void:
	var i: int = _n[forme]
	var lot: MultiMesh = _lots[forme]
	lot.set_instance_transform(i, Transform3D(place.basis * Basis.from_scale(taille), place.origin))
	lot.set_instance_color(i, couleur)
	_n[forme] = i + 1


func _dessiner(p: Pnj) -> void:
	var jambes := [0.0, 0.0]
	var bras := [0.0, 0.0]     # avant / arrière
	var ouvert := [0.06, 0.06] # écartés du corps
	var hanche := 0.85
	var saut := 0.0
	var tour := p.cap
	var s := sin(p.phase)
	match p.etat:
		MARCHER, ALLER, FUIR:
			var ample := 0.95 if p.etat == FUIR else 0.55
			jambes = [s * ample, -s * ample]
			bras = [-s * ample, s * ample]
		ASSIS:
			hanche = 0.48
			jambes = [-1.5, -1.5]
			bras = [-0.5, -0.5]
		DANSER:
			jambes = [s * 0.3, -s * 0.3]
			ouvert = [1.3 + s * 0.6, 1.3 - s * 0.6]
			bras = [s * 0.8, -s * 0.8]
			saut = absf(s) * 0.1
			tour += sin(p.phase * 0.35) * 1.2
		SALUER:
			ouvert[1] = 2.6 + sin(p.phase * 2.0) * 0.35
		DISCUTER, ACHETER:
			bras = [-0.3 - maxf(0.0, sin(p.phase * 0.7)) * 0.8, 0.0]
		TRAVAILLER:
			bras = [-1.1 + s * 0.6, -1.1 - s * 0.6]
		ACCLAMER:
			ouvert = [2.7 + s * 0.2, 2.7 - s * 0.2]
			saut = maxf(0.0, sin(p.phase * 1.6)) * 0.35
	var base := Transform3D(Basis(Vector3.UP, tour).scaled(Vector3.ONE * p.taille), p.pos + Vector3(0, saut, 0))
	var jambe: Color = p.peau if p.femme else p.bas
	for i in 2:
		var cote := -1.0 if i == 0 else 1.0
		var h := base * Transform3D(Basis(Vector3.RIGHT, jambes[i]), Vector3(cote * 0.13, hanche, 0))
		_piece("boite", h * Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)), Vector3(0.19, 0.8, 0.21), jambe)
		_piece("boite", h * Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0.06)), Vector3(0.21, 0.1, 0.32), NOIR)
		var epaule := base * Transform3D(Basis(Vector3.RIGHT, bras[i]) * Basis(Vector3.BACK, cote * ouvert[i]),
			Vector3(cote * 0.34, hanche + 0.6, 0))
		_piece("boite", epaule * Transform3D(Basis.IDENTITY, Vector3(0, -0.28, 0)), Vector3(0.13, 0.6, 0.15), p.haut)
		_piece("boule", epaule * Transform3D(Basis.IDENTITY, Vector3(0, -0.64, 0)), Vector3.ONE * 0.15, p.peau)
	_piece("boite", base * Transform3D(Basis.IDENTITY, Vector3(0, hanche + 0.33, 0)), Vector3(0.5, 0.66, 0.28), p.haut)
	_piece("boule", base * Transform3D(Basis.IDENTITY, Vector3(0, hanche + 0.87, 0)), Vector3(0.36, 0.4, 0.36), p.peau)
	# femmes : foulard assorti au pagne ; hommes : cheveux courts
	_piece("boule", base * Transform3D(Basis.IDENTITY, Vector3(0, hanche + 1.02, -0.04)),
		Vector3(0.42, 0.3, 0.42) if p.femme else Vector3(0.37, 0.2, 0.37), p.bas if p.femme else NOIR)
	if p.femme:
		var long := Basis(Vector3.RIGHT, -1.4) if p.etat == ASSIS else Basis.IDENTITY
		var milieu := Vector3(0, hanche, 0.22) if p.etat == ASSIS else Vector3(0, hanche - 0.24, 0)
		_piece("pagne", base * Transform3D(long, milieu), Vector3(1, 0.55, 1), p.bas)
	if p.etat == ASSIS:
		_piece("boite", base * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -0.05)), Vector3(0.45, 0.4, 0.4), Color(0.45, 0.3, 0.15))


# ---------- paroles et annonces ----------
func _creer_textes() -> void:
	for i in 8:
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 48
		label.pixel_size = 0.006
		label.outline_size = 14
		label.visible = false
		label.visibility_range_end = 35.0
		add_child(label)
		_bulles.append([label, null, 0.0])
	var calque := CanvasLayer.new()
	calque.layer = 4
	add_child(calque)
	_annonce = Label.new()
	_annonce.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_annonce.offset_top = 215
	_annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_annonce.add_theme_font_size_override("font_size", 28)
	_annonce.add_theme_color_override("font_outline_color", Color.BLACK)
	_annonce.add_theme_constant_override("outline_size", 8)
	_annonce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_annonce.visible = false
	calque.add_child(_annonce)


func _parler(p: Pnj, phrases: Array) -> void:
	var libre: Array = _bulles[0]
	for b in _bulles:
		if b[2] < libre[2]:
			libre = b
	(libre[0] as Label3D).text = phrases[_rng.randi() % phrases.size()]
	libre[1] = p
	libre[2] = 2.8


func _annoncer(texte: String) -> void:
	_annonce.text = texte
	_annonce_t = 5.0
