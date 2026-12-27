extends Node3D
## Quatre grandes zones à l'ouest : marché, plage, secteur industriel, quartier précaire.

const LP = preload("res://scripts/lowpoly.gd")
const Palmier = preload("res://scripts/palmier.gd")
const Optimiseur = preload("res://scripts/optimiseur.gd")

const GOUDRON := Color(0.2, 0.2, 0.22)
const TERRE := Color(0.66, 0.34, 0.18)
const BETON := Color(0.55, 0.55, 0.53)
const SABLE := Color(0.93, 0.8, 0.52)
const MER := Color(0.05, 0.45, 0.65)
const BOIS := Color(0.45, 0.3, 0.15)
const PEAU := Color(0.36, 0.22, 0.14)
const BLANC := Color(0.94, 0.94, 0.9)
const VIVES := [Color(0.95, 0.5, 0.05), Color(0.1, 0.55, 0.3), Color(0.15, 0.4, 0.8), Color(0.85, 0.15, 0.1), Color(0.95, 0.75, 0.15)]
const TOLES := [Color(0.55, 0.3, 0.18), Color(0.5, 0.5, 0.52), Color(0.4, 0.22, 0.14), Color(0.62, 0.45, 0.3), Color(0.3, 0.42, 0.5)]
const CASE := 130.0 # les objets sont dessinés par groupes, pour la fluidité

var _lots := {} # [forme, couleur, case] -> positions
var _solide := StaticBody3D.new()
var _palmiers := Node3D.new()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 225
	add_child(_solide)
	add_child(_palmiers)
	_routes()
	_marche()
	_plage()
	_industrie()
	_precaire()
	_dessiner_lots()
	Optimiseur.regrouper(_palmiers, true, 220.0)


func _routes() -> void:
	# les trois routes de la ville continuent jusqu'au bord de mer
	for z in [-120.0, 0.0, 120.0]:
		_boite(Vector3(289, 0.1, 10), GOUDRON, Vector3(-442, 0.11, z))
	_boite(Vector3(10, 0.1, 510), GOUDRON, Vector3(-583, 0.12, 20))


# ---------- 1. Le grand marché ----------
func _marche() -> void:
	_boite(Vector3(250, 0.1, 213), TERRE.lightened(0.2), Vector3(-448, 0.05, -122))
	for i in 24:
		var x := -565.0 + i * 10.0
		if i % 8 == 4:
			continue # grande allée nord-sud
		for j in 17:
			var z := -222.0 + j * 12.0
			if absf(z + 120.0) < 11.0 or absf(z) < 14.0:
				continue
			_etal(Vector3(x, 0, z), VIVES[(i / 4 + j / 3) % VIVES.size()])
	# deux halles couvertes
	for x in [-525.0, -365.0]:
		for px in [-20.0, 0.0, 20.0]:
			for pz in [-9.0, 9.0]:
				_boite(Vector3(0.6, 6, 0.6), BETON, Vector3(x + px, 3, -247 + pz), true)
		_toit(Vector3(46, 4, 24), VIVES[2] if x < -400.0 else VIVES[1], Vector3(x, 8, -247))
		for k in 8:
			_etal(Vector3(x - 17.5 + k * 5.0, 0, -247), VIVES[k % VIVES.size()], false)
	for i in 130:
		_personne(Vector3(_rng.randf_range(-566, -330), 0, _rng.randf_range(-215, -25)))
	_panneau(Vector3(-318, 0, -120), "LE GRAND MARCHÉ", PI / 2)
	_repere("Grand marché", Vector3(-440, 0, -100), VIVES[0])


func _etal(p: Vector3, toile: Color, parasol := true) -> void:
	_boite(Vector3(3.6, 1, 1.8), BOIS, p + Vector3(0, 0.5, 0), true)
	for k in 4: # marchandises
		_boule(Vector3(0.7, 0.55, 0.7), VIVES[_rng.randi() % VIVES.size()], p + Vector3(-1.3 + k * 0.85, 1.2, 0))
	if parasol:
		_boite(Vector3(0.12, 3, 0.12), BOIS, p + Vector3(0, 1.5, -1.0))
		_toit(Vector3(4.6, 0.8, 3.4), toile, p + Vector3(0, 3.2, -0.2))


# ---------- 2. La plage ----------
func _plage() -> void:
	_boite(Vector3(75, 0.1, 540), SABLE, Vector3(-626, 0.07, 20))
	_boite(Vector3(190, 0.1, 620), MER, Vector3(-757, 0.1, 20))
	_boite(Vector3(2.5, 0.1, 540), BLANC, Vector3(-664, 0.14, 20)) # écume
	for k in 4: # vagues
		for z in range(-240, 280, 34):
			_boite(Vector3(0.8, 0.05, _rng.randf_range(8, 20)), Color(0.55, 0.82, 0.9), Vector3(-676 - k * 17 + _rng.randf_range(-4, 4), 0.17, z + _rng.randf_range(-10, 10)))
	for z in range(-235, 275, 13):
		var palmier := Palmier.creer(_rng.randf_range(5.5, 8.5), z)
		palmier.position = Vector3(-594 + _rng.randf_range(-2, 2), 0, z)
		_palmiers.add_child(palmier)
	for z in range(-220, 270, 24):
		if absf(z) < 9 or absf(z - 120) < 9 or absf(z + 120) < 9:
			continue
		var p := Vector3(-636 + _rng.randf_range(-8, 8), 0, z)
		_boite(Vector3(0.12, 2.6, 0.12), BOIS, p + Vector3(0, 1.3, 0))
		_toit(Vector3(4, 0.7, 4), VIVES[_rng.randi() % VIVES.size()], p + Vector3(0, 2.8, 0))
		for c in [-1.8, 1.8]:
			_boite(Vector3(2.4, 0.3, 0.9), BLANC, p + Vector3(-0.4, 0.45, c))
		_personne(p + Vector3(_rng.randf_range(-12, 8), 0, _rng.randf_range(-8, 8)))
	for z in [-180, -60, 60, 200]: # maquis au bord de l'eau
		var p := Vector3(-606, 0, z + 20)
		_boite(Vector3(7, 3, 9), Color(0.75, 0.55, 0.3), p + Vector3(0, 1.5, 0), true)
		_toit(Vector3(10, 2.6, 12), Color(0.62, 0.5, 0.22), p + Vector3(0, 4.2, 0))
		_texte("MAQUIS", p + Vector3(3.6, 2.2, 0), PI / 2)
	for z in [-150, -90, 40, 160, 230]: # pirogues sur le sable
		var p := Vector3(-655, 0.5, z)
		var couleur: Color = VIVES[_rng.randi() % VIVES.size()]
		_boite(Vector3(8, 0.9, 1.6), couleur, p, true)
		for c in [-4.6, 4.6]:
			_boite(Vector3(1.6, 0.5, 0.9), couleur, p + Vector3(c, 0.3, 0))
		_boite(Vector3(8.2, 0.2, 1.7), BLANC, p + Vector3(0, 0.45, 0))
	_panneau(Vector3(-571, 0, 0), "LA PLAGE", PI / 2)
	_repere("La plage", Vector3(-625, 0, 0), SABLE)


# ---------- 3. Le secteur industriel ----------
func _industrie() -> void:
	_boite(Vector3(137, 0.1, 255), BETON, Vector3(-506, 0.05, 145))
	for z in [40.0, 82.0, 165.0]: # entrepôts
		var p := Vector3(-545, 0, z)
		var couleur: Color = [BLANC.darkened(0.15), Color(0.35, 0.45, 0.6), Color(0.7, 0.5, 0.35)][int(z) % 3]
		_boite(Vector3(42, 9, 28), couleur, p + Vector3(0, 4.5, 0), true)
		_toit(Vector3(43, 4, 29), Color(0.42, 0.44, 0.47), p + Vector3(0, 11, 0))
		_boite(Vector3(0.3, 5.5, 7), GOUDRON, p + Vector3(21.1, 2.75, 0))
	# usine et cheminées
	_boite(Vector3(34, 12, 34), Color(0.62, 0.34, 0.26), Vector3(-465, 6, 60), true)
	for i in 3:
		var p := Vector3(-477 + i * 12, 0, 88)
		_cylindre(1.8, 26, Color(0.68, 0.66, 0.62), p + Vector3(0, 13, 0), true)
		_cylindre(1.95, 2.5, VIVES[3], p + Vector3(0, 24, 0))
		for k in 5:
			_boule(Vector3.ONE * (3.0 + k * 1.3), Color(0.72, 0.72, 0.74), p + Vector3(k * 2.2, 29 + k * 3.0, k * 0.8))
	for i in 3: # cuves
		for j in 2:
			var p := Vector3(-480 + i * 17, 0, 145 + j * 18)
			_cylindre(6.5, 10, BLANC, p + Vector3(0, 5, 0), true)
			_cylindre(6.6, 0.6, VIVES[3], p + Vector3(0, 7.5, 0))
	for i in 8: # conteneurs
		for j in 5:
			var p := Vector3(-560 + i * 8.0, 0, 198 + j * 13.0)
			for k in _rng.randi_range(1, 3):
				_boite(Vector3(2.6, 2.6, 11), VIVES[_rng.randi() % VIVES.size()].darkened(0.2), p + Vector3(0, 1.35 + k * 2.65, 0), true)
	# grue
	for x in [-470.0, -446.0]:
		_boite(Vector3(1.2, 22, 1.2), VIVES[4], Vector3(x, 11, 230), true)
	_boite(Vector3(40, 1.4, 2), VIVES[4], Vector3(-462, 22.5, 230))
	_boite(Vector3(0.15, 9, 0.15), GOUDRON, Vector3(-477, 17.5, 230))
	_boite(Vector3(3, 1.5, 6), VIVES[2], Vector3(-477, 12.5, 230))
	_panneau(Vector3(-444, 0, 120), "ZONE INDUSTRIELLE", PI / 2)
	_repere("Zone industrielle", Vector3(-505, 0, 140), BETON)


# ---------- 4. Le quartier précaire ----------
func _precaire() -> void:
	_boite(Vector3(112, 0.1, 255), TERRE.darkened(0.25), Vector3(-376, 0.06, 145))
	var z := 20.0
	while z < 268.0:
		var x := -428.0
		while x < -326.0:
			if absf(z - 120.0) > 11.0 and absf(x + 376.0) > 4.0 and _rng.randf() > 0.08:
				_baraque(Vector3(x + _rng.randf_range(-1, 1), 0, z + _rng.randf_range(-1, 1)))
			x += 8.5
		z += 9.5
	for i in 45:
		_personne(Vector3(-376 + _rng.randf_range(-3, 3), 0, _rng.randf_range(18, 268)))
	for i in 60: # barriques et pneus
		var p := Vector3(_rng.randf_range(-430, -322), 0.55, _rng.randf_range(18, 268))
		if absf(p.x + 376.0) > 4.0:
			_cylindre(0.45, 1.1, TOLES[4] if i % 2 else GOUDRON, p)
	_panneau(Vector3(-376, 0, 14), "QUARTIER PRÉCAIRE", 0.0)
	_repere("Quartier précaire", Vector3(-376, 0, 145), TERRE)


func _baraque(p: Vector3) -> void:
	var l := _rng.randf_range(4.5, 6.5)
	var h := _rng.randf_range(2.2, 3.0)
	var prof := _rng.randf_range(4.5, 6.5)
	var tour := Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2))
	_placer("boite", TOLES[_rng.randi() % TOLES.size()], tour, Vector3(l, h, prof), p + Vector3(0, h / 2.0, 0))
	_placer("boite", TOLES[_rng.randi() % TOLES.size()], tour * Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12)),
		Vector3(l + 0.9, 0.18, prof + 0.9), p + Vector3(0, h + 0.2, 0))
	_placer("boite", BOIS.darkened(0.3), tour, Vector3(1.1, 1.9, 0.15), p + tour * Vector3(0, 0.95, prof / 2.0 + 0.02))
	LP.add_box_collider(_solide, Vector3(l, h, prof), p + Vector3(0, h / 2.0, 0))


# ---------- outils ----------
func _personne(p: Vector3) -> void:
	_boite(Vector3(0.35, 0.8, 0.25), GOUDRON.lightened(0.1), p + Vector3(0, 0.4, 0))
	_boite(Vector3(0.6, 0.75, 0.35), VIVES[_rng.randi() % VIVES.size()], p + Vector3(0, 1.17, 0))
	_boule(Vector3.ONE * 0.38, PEAU, p + Vector3(0, 1.73, 0))


func _repere(nom: String, pos: Vector3, couleur: Color) -> void:
	var n := Node3D.new() # visible dans la boussole
	n.position = pos
	n.add_to_group("lieux")
	n.set_meta("nom", nom)
	n.set_meta("couleur", couleur)
	add_child(n)


func _boite(taille: Vector3, couleur: Color, pos: Vector3, solide := false) -> void:
	_placer("boite", couleur, Basis.IDENTITY, taille, pos)
	if solide:
		LP.add_box_collider(_solide, taille, pos)


func _toit(taille: Vector3, couleur: Color, pos: Vector3) -> void:
	_placer("toit", couleur, Basis.IDENTITY, taille, pos)


func _boule(taille: Vector3, couleur: Color, pos: Vector3) -> void:
	_placer("boule", couleur, Basis.IDENTITY, taille, pos)


func _cylindre(rayon: float, h: float, couleur: Color, pos: Vector3, solide := false) -> void:
	_placer("cylindre", couleur, Basis.IDENTITY, Vector3(rayon * 2.0, h, rayon * 2.0), pos)
	if solide:
		LP.add_cylinder_collider(_solide, rayon, h, pos)


func _placer(forme: String, couleur: Color, tour: Basis, taille: Vector3, pos: Vector3) -> void:
	# les grandes surfaces restent ensemble, quelle que soit la case
	var cle := [forme, couleur, Vector2i(floori(pos.x / CASE), floori(pos.z / CASE))]
	if not _lots.has(cle):
		_lots[cle] = []
	_lots[cle].append(Transform3D(tour * Basis.from_scale(taille), pos))


func _dessiner_lots() -> void:
	var boule := SphereMesh.new()
	boule.radius = 0.5
	boule.height = 1.0
	boule.radial_segments = 6
	boule.rings = 3
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.5
	cylindre.bottom_radius = 0.5
	cylindre.height = 1.0
	cylindre.radial_segments = 10
	cylindre.rings = 1
	var formes := {"boite": BoxMesh.new(), "toit": PrismMesh.new(), "boule": boule, "cylindre": cylindre}
	for cle in _lots:
		var places: Array = _lots[cle]
		var centre := Vector3((cle[2].x + 0.5) * CASE, 0, (cle[2].y + 0.5) * CASE)
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.mesh = formes[cle[0]]
		lot.instance_count = places.size()
		for i in places.size():
			var t: Transform3D = places[i]
			t.origin -= centre
			lot.set_instance_transform(i, t)
		var objet := MultiMeshInstance3D.new()
		objet.multimesh = lot
		objet.material_override = LP.material(cle[1])
		objet.position = centre
		add_child(objet)


# Portique avec une inscription ; les poteaux sont de part et d'autre du passage.
func _panneau(pos: Vector3, texte: String, angle: float) -> void:
	var largeur := maxf(texte.length() * 0.62 + 2.0, 12.0)
	var tour := Basis(Vector3.UP, angle)
	_placer("boite", Color(0.02, 0.35, 0.2), tour, Vector3(largeur, 1.6, 0.3), pos + Vector3(0, 5.2, 0))
	for x in [-largeur / 2.0, largeur / 2.0]:
		var poteau: Vector3 = pos + tour * Vector3(x, 3.0, 0)
		_boite(Vector3(0.3, 6.0, 0.3), BLANC, poteau, true)
	for cote in [0.0, PI]:
		_texte(texte, pos + Vector3(0, 5.2, 0) + Basis(Vector3.UP, angle + cote) * Vector3(0, 0, 0.17), angle + cote)


func _texte(texte: String, pos: Vector3, angle: float) -> void:
	var label := Label3D.new()
	label.text = texte
	label.font_size = 96
	label.pixel_size = 0.01
	label.outline_size = 12
	label.double_sided = false
	label.position = pos
	label.rotation.y = angle
	label.visibility_range_end = 200.0
	add_child(label)
