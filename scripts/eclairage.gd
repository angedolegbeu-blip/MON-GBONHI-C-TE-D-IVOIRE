extends Node3D
## Lampadaires au bord des routes, feux tricolores et projecteurs du stade.

const PAS := 30.0 # distance entre deux lampadaires
const VERT := 9.0
const ORANGE := 2.0

var _routes: Array = []
var _carrefours: Array = [] # [centre, demi-largeur route X, demi-largeur route Z]
var _feux := {} # "x"/"z" -> [rouge, orange, vert]
var _temps := 0.0
var _phase := -1
var _ampoules := _lumineux(Color(1.0, 0.85, 0.55))
var _halos := StandardMaterial3D.new()
var _projecteurs: Array[SpotLight3D] = []
var _neon_rose := _lumineux(Color(1.0, 0.2, 0.45))
var _neon_or := _lumineux(Color(1.0, 0.75, 0.2))
var _dalles := _lumineux(Color(0.95, 0.98, 1.0))
var _solide := StaticBody3D.new()
var _metal := StandardMaterial3D.new()


func _ready() -> void:
	name = "Eclairage"
	add_child(_solide)
	_metal.albedo_color = Color(0.16, 0.17, 0.2)
	_metal.metallic = 0.6
	_metal.roughness = 0.35
	_preparer_halos()
	var jeu := get_tree().current_scene
	if jeu == null:
		jeu = get_parent().get_parent()
	var ville := jeu.get_node_or_null("City")
	if ville != null:
		_routes = ville.ROUTES
		_chercher_carrefours()
		_lampadaires()
		_poser_feux()
	for enfant in jeu.get_children():
		var script: Script = enfant.get_script()
		if script != null and script.resource_path.ends_with("/stadium.gd"):
			_stade(enfant)


func _lumineux(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.emission_enabled = true
	m.emission = couleur
	return m


func _preparer_halos() -> void:
	var degrade := GradientTexture2D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.colors = PackedColorArray([Color(1.0, 0.78, 0.45, 0.75), Color(1.0, 0.78, 0.45, 0.0)])
	degrade.fill = GradientTexture2D.FILL_RADIAL
	degrade.fill_from = Vector2(0.5, 0.5)
	degrade.fill_to = Vector2(1.0, 0.5)
	_halos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halos.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halos.albedo_texture = degrade


func _lot(mesh: Mesh, matiere: Material, places: Array) -> void:
	var lot := MultiMesh.new()
	lot.transform_format = MultiMesh.TRANSFORM_3D
	lot.mesh = mesh
	lot.instance_count = places.size()
	for i in places.size():
		lot.set_instance_transform(i, places[i])
	var objet := MultiMeshInstance3D.new()
	objet.multimesh = lot
	objet.material_override = matiere
	add_child(objet)


func _cube(taille: Vector3) -> BoxMesh:
	var cube := BoxMesh.new()
	cube.size = taille
	return cube


func _collision(position_: Vector3, taille: Vector3) -> void:
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	forme.position = position_
	_solide.add_child(forme)


func _horizontale(r: Array) -> bool:
	return absf(r[3] - r[1]) < 0.01


func _sur_une_route(p: Vector2, marge: float) -> bool:
	for r in _routes:
		var zone := Rect2(Vector2(r[0], r[1]), Vector2.ZERO).expand(Vector2(r[2], r[3]))
		if _horizontale(r):
			zone = zone.grow_individual(0, r[4] / 2.0, 0, r[4] / 2.0)
		else:
			zone = zone.grow_individual(r[4] / 2.0, 0, r[4] / 2.0, 0)
		if zone.grow(marge).has_point(p):
			return true
	return false


func _lampadaires() -> void:
	var mats: Array = []
	var bras: Array = []
	var tetes: Array = []
	var sols: Array = []
	for r in _routes:
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		var sens := a.direction_to(b)
		var travers := sens.orthogonal()
		var cote := 1.0
		var d := 12.0
		while d < a.distance_to(b) - 6.0:
			var pied: Vector2 = a + sens * d + travers * cote * (r[4] / 2.0 + 1.0)
			d += PAS
			cote = -cote
			if _sur_une_route(pied, 0.5): # pas au milieu d'un carrefour
				continue
			var vers := (a + sens * (d - PAS) - pied).normalized() # vers la chaussée
			var base := Basis(Vector3.UP, atan2(-vers.y, vers.x))
			var p := Vector3(pied.x, 0, pied.y)
			var avant := Vector3(vers.x, 0, vers.y)
			mats.append(Transform3D(base, p + Vector3.UP * 3.25))
			bras.append(Transform3D(base, p + Vector3.UP * 6.5 + avant))
			tetes.append(Transform3D(base, p + Vector3.UP * 6.35 + avant * 2.0))
			sols.append(Transform3D(Basis(), Vector3(p.x, 0.14, p.z) + avant * 3.0))
			_collision(p + Vector3.UP * 1.5, Vector3(0.3, 3.0, 0.3))
	_lot(_cube(Vector3(0.22, 6.5, 0.22)), _metal, mats)
	_lot(_cube(Vector3(2.2, 0.14, 0.14)), _metal, bras)
	_lot(_cube(Vector3(0.7, 0.22, 0.4)), _ampoules, tetes)
	var plan := PlaneMesh.new()
	plan.size = Vector2(11, 11)
	_lot(plan, _halos, sols)


func _chercher_carrefours() -> void:
	for h in _routes:
		if not _horizontale(h):
			continue
		for v in _routes:
			if _horizontale(v):
				continue
			var x: float = v[0]
			var z: float = h[1]
			if x >= minf(h[0], h[2]) - 1.0 and x <= maxf(h[0], h[2]) + 1.0 \
					and z >= minf(v[1], v[3]) and z <= maxf(v[1], v[3]):
				_carrefours.append([Vector2(x, z), h[4] / 2.0, v[4] / 2.0])


func _poser_feux() -> void:
	for axe in ["x", "z"]:
		var trio: Array = []
		for couleur in [Color(1.0, 0.08, 0.05), Color(1.0, 0.6, 0.0), Color(0.05, 1.0, 0.25)]:
			trio.append(_lumineux(couleur))
		_feux[axe] = trio
	var poteaux: Array = []
	var boitiers := {"x": [], "z": []}
	var lampes := {"x": [[], [], []], "z": [[], [], []]}
	for c in _carrefours:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				# deux coins en face pour chaque sens de circulation
				var axe: String = "x" if sx == sz else "z"
				var p := Vector3(c[0].x + sx * (c[2] + 0.9), 0, c[0].y + sz * (c[1] + 0.9))
				var base := Basis() if axe == "x" else Basis(Vector3.UP, PI / 2.0)
				poteaux.append(Transform3D(Basis(), p + Vector3.UP * 1.7))
				boitiers[axe].append(Transform3D(base, p + Vector3.UP * 4.0))
				for i in 3:
					for face in [-1.0, 1.0]:
						lampes[axe][i].append(Transform3D(base, p + Vector3.UP * (4.45 - i * 0.45) + base.x * face * 0.26))
				_collision(p + Vector3.UP * 1.5, Vector3(0.3, 3.0, 0.3))
	_lot(_cube(Vector3(0.18, 3.4, 0.18)), _metal, poteaux)
	var rond := SphereMesh.new()
	rond.radius = 0.17
	rond.height = 0.34
	rond.radial_segments = 8
	rond.rings = 4
	for axe in ["x", "z"]:
		_lot(_cube(Vector3(0.45, 1.45, 0.5)), _metal, boitiers[axe])
		for i in 3:
			_lot(rond, _feux[axe][i], lampes[axe][i])


# 0 = rouge, 1 = orange, 2 = vert
func _couleur(axe: String) -> int:
	var t := fposmod(_temps + (0.0 if axe == "x" else VERT + ORANGE), 2.0 * (VERT + ORANGE))
	if t < VERT:
		return 2
	return 1 if t < VERT + ORANGE else 0


## Vrai si une voiture doit attendre au feu (appelé par circulation.gd).
func arret(position_: Vector3, sens: Vector2, longueur: float) -> bool:
	if position_.y > 1.0:
		return false
	var axe := "x" if absf(sens.x) > absf(sens.y) else "z"
	if _couleur(axe) == 2:
		return false
	var p := Vector2(position_.x, position_.z)
	for c in _carrefours:
		var vers: Vector2 = c[0] - p
		var devant := vers.dot(sens)
		var ligne: float = (c[2] if axe == "x" else c[1]) + longueur / 2.0 + 1.2
		var propre: float = c[1] if axe == "x" else c[2]
		if devant > ligne - 1.0 and devant < ligne + 1.0 and absf(vers.cross(sens)) < propre:
			return true
	return false


func _process(delta: float) -> void:
	_temps += delta
	var phase := _couleur("x") * 3 + _couleur("z")
	if phase == _phase:
		return
	_phase = phase
	for axe in _feux:
		for i in 3: # ordre des lampes : rouge en haut
			var allume: bool = i == _couleur(axe)
			_feux[axe][i].emission_energy_multiplier = 2.5 if allume else 0.0
			var teinte: Color = _feux[axe][i].emission
			_feux[axe][i].albedo_color = teinte if allume else teinte.darkened(0.8)


func _stade(stade: Node3D) -> void:
	var rond := SphereMesh.new()
	rond.radius = 0.3
	rond.height = 0.6
	rond.radial_segments = 8
	rond.rings = 4
	var roses: Array = []
	var dores: Array = []
	for i in 72: # couronne lumineuse autour du toit
		var t := TAU * i / 72.0
		var p: Vector3 = stade.to_global(Vector3(35.6 * cos(t), 14.3, 27.6 * sin(t)))
		(roses if i % 2 == 0 else dores).append(Transform3D(Basis(), p))
	_lot(rond, _neon_rose, roses)
	_lot(rond, _neon_or, dores)
	var mats: Array = []
	var dalles: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pied: Vector3 = stade.to_global(Vector3(30.0 * sx, 0, 24.0 * sz))
			var haut := pied + Vector3.UP * 24.0
			var cible: Vector3 = stade.to_global(Vector3(4.0 * sx, 0, 3.0 * sz))
			var face := Basis.looking_at(cible - haut, Vector3.UP)
			mats.append(Transform3D(Basis(), pied + Vector3.UP * 12.0))
			for col in 4:
				for rang in 2:
					dalles.append(Transform3D(face, haut + face.x * (col - 1.5) * 1.1 + face.y * (rang - 0.5) * 1.0))
			var spot := SpotLight3D.new()
			spot.position = haut + face * Vector3(0, 0, -1.0)
			spot.basis = face
			spot.spot_range = 75.0
			spot.spot_angle = 48.0
			spot.spot_attenuation = 0.5
			spot.light_color = Color(0.93, 0.96, 1.0)
			add_child(spot)
			_projecteurs.append(spot)
			_collision(pied + Vector3.UP * 1.5, Vector3(0.8, 3.0, 0.8))
	# lampes du parking (mêmes places que dans decor_stade.gd, décalé de 18)
	var tetes: Array = []
	var sols: Array = []
	for cote in [-1.0, 1.0]:
		for z in [48.0, 64.0, 80.0]:
			tetes.append(Transform3D(Basis(), stade.to_global(Vector3(6.0 * cote, 6.2, z))))
			sols.append(Transform3D(Basis(), stade.to_global(Vector3(6.0 * cote, 0.15, z))))
	_lot(_cube(Vector3(1.0, 0.45, 1.0)), _ampoules, tetes)
	var plan := PlaneMesh.new()
	plan.size = Vector2(13, 13)
	_lot(plan, _halos, sols)
	_lot(_cube(Vector3(0.6, 24.0, 0.6)), _metal, mats)
	_lot(_cube(Vector3(0.9, 0.8, 0.25)), _dalles, dalles)


## Appelé par jour_nuit.gd : 0 = plein jour, 1 = nuit noire.
func regler(nuit: float) -> void:
	_ampoules.emission_energy_multiplier = nuit * 3.0
	_halos.albedo_color.a = nuit
	_dalles.emission_energy_multiplier = nuit * 4.0
	_neon_rose.emission_energy_multiplier = nuit * 2.5
	_neon_or.emission_energy_multiplier = nuit * 2.5
	for spot in _projecteurs:
		spot.light_energy = nuit * 14.0
		spot.visible = nuit > 0.05
