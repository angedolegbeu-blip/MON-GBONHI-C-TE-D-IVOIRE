extends Node3D
## Les bâtiments de la cité, d'après les photos de référence.
## Repère local : façade vers +Z, centre au sol en (0, 0).

const LP = preload("res://scripts/lowpoly.gd")

const BLANC := Color(0.95, 0.95, 0.93)
const CREME := Color(0.88, 0.85, 0.78)
const GRIS := Color(0.62, 0.64, 0.67)
const ANTHRACITE := Color(0.17, 0.18, 0.21)
const NOIR := Color(0.08, 0.08, 0.1)
const BOIS := Color(0.6, 0.36, 0.17)
const BRIQUE := Color(0.66, 0.34, 0.22)
const BORDEAUX := Color(0.38, 0.07, 0.1)
const PIERRE := Color(0.5, 0.47, 0.43)
const VERT := Color(0.16, 0.42, 0.14)

static var _verre: StandardMaterial3D
static var _lumiere: StandardMaterial3D


func _verre_mat() -> StandardMaterial3D:
	if _verre == null:
		_verre = StandardMaterial3D.new()
		_verre.albedo_color = Color(0.2, 0.4, 0.55)
		_verre.metallic = 0.6
		_verre.roughness = 0.15
	return _verre


func _lumiere_mat() -> StandardMaterial3D:
	if _lumiere == null:
		_lumiere = StandardMaterial3D.new()
		_lumiere.albedo_color = Color(1.0, 0.82, 0.5)
		_lumiere.emission_enabled = true
		_lumiere.emission = Color(1.0, 0.72, 0.35)
		_lumiere.emission_energy_multiplier = 0.8
	return _lumiere


func _poser(objet: MeshInstance3D, taille: Vector3, solide: bool) -> MeshInstance3D:
	var corps := StaticBody3D.new() # vide pour le décor : pas de collision automatique
	if solide:
		LP.add_box_collider(corps, taille)
	objet.add_child(corps)
	objet.visibility_range_end = 450.0 # pas dessiné de très loin
	add_child(objet)
	return objet


func _b(x: float, y: float, z: float, l: float, h: float, p: float, c: Color, solide := false) -> MeshInstance3D:
	var t := Vector3(l, h, p)
	return _poser(LP.box(t, c, Vector3(x, y, z)), t, solide)


func _cyl(x: float, y: float, z: float, r: float, h: float, c: Color, solide := false) -> MeshInstance3D:
	return _poser(LP.cylinder(r, r, h, c, Vector3(x, y, z), 20), Vector3(r * 1.7, h, r * 1.7), solide)


# Vitre avec cadre noir et montants.
func _vitre(x: float, y: float, z: float, l: float, h: float, n := 2, allumee := false) -> void:
	_b(x, y, z, l + 0.24, h + 0.24, 0.08, NOIR)
	_b(x, y, z + 0.05, l, h, 0.06, BLANC).material_override = _lumiere_mat() if allumee else _verre_mat()
	for i in range(1, n):
		_b(x - l / 2.0 + l * i / n, y, z + 0.1, 0.08, h, 0.05, NOIR)


# La même vitre sur un côté de la maison (cote = -1 ou 1).
func _vitre_cote(x: float, y: float, z: float, p: float, h: float) -> void:
	var cote := signf(x)
	_b(x, y, z, 0.08, h + 0.24, p + 0.24, NOIR)
	_b(x + cote * 0.05, y, z, 0.06, h, p, BLANC).material_override = _verre_mat()


func _balcon(x: float, y: float, z: float, l: float) -> void:
	_b(x, y + 0.55, z, l, 0.9, 0.06, BLANC).material_override = _verre_mat()
	_b(x, y + 1.05, z, l, 0.08, 0.1, NOIR)


func _lames(x: float, y: float, z: float, n: int, h: float, c: Color) -> void:
	for i in n:
		_b(x + i * 0.55, y, z, 0.25, h, 0.35, c)


func _lampes(x: float, y: float, z: float, l: float, n: int) -> void:
	for i in n:
		_b(x - l / 2.0 + l * (i + 0.5) / n, y, z, 0.25, 0.06, 0.25, BLANC).material_override = _lumiere_mat()


func _buisson(x: float, z: float) -> void:
	_poser(LP.sphere(0.6, VERT, Vector3(x, 0.55, z)), Vector3.ONE, false)


func _palmier(x: float, z: float, h: float) -> void:
	var p := preload("res://scripts/palmier.gd").creer(h, x + z)
	p.position = Vector3(x, 0, z)
	add_child(p)


func _toit_pignon(x: float, base: float, z: float, l: float, h: float, p: float, mur: Color) -> void:
	# pignon (triangle) puis deux pans de toit ; le faîtage va d'avant en arrière
	var tri := PrismMesh.new()
	tri.size = Vector3(l, h, p)
	var m := MeshInstance3D.new()
	m.mesh = tri
	m.material_override = LP.material(mur)
	m.position = Vector3(x, base + h / 2.0, z)
	add_child(m)
	var angle := atan2(h, l / 2.0)
	var long := Vector2(l / 2.0, h).length() + 0.6
	for s in [-1.0, 1.0]:
		var pan := _b(x + s * l / 4.0, base + h / 2.0 + 0.15, z, long, 0.3, p + 0.8, ANTHRACITE)
		pan.rotation.z = -s * angle


func immeuble() -> void: # photo 1 : immeuble de bureaux arrondi
	_b(0, 11, -2, 20, 22, 10, BLANC, true)
	for cote in [-1.0, 1.0]:
		_cyl(cote * 10, 11, 0, 5, 22, BLANC, true)
		for etage in 6:
			var y := 5.2 + etage * 2.9
			_cyl(cote * 10, y, 0, 5.08, 1.6, Color(0.2, 0.4, 0.55)).material_override = _verre_mat()
		_vitre(cote * 6.2, 1.8, 3.05, 6.0, 2.2, 5)
		for etage in 6:
			_vitre(cote * 6.2, 5.2 + etage * 2.9, 3.05, 7.0, 1.6, 6)
		_b(cote * 2.4, 12, 3.6, 1.0, 20, 1.4, GRIS)
		_buisson(cote * 14, 4.5)
	_vitre(0, 13, 3.2, 3.6, 18, 3)
	_cyl(0, 22.0, 3.0, 2.4, 0.5, GRIS).rotation.x = PI / 2
	_cyl(0, 23.2, -2, 8, 2.4, Color(0.25, 0.32, 0.36))
	_b(0, 3.5, 4.8, 8, 0.5, 4, BLANC)
	_b(0, 3.5, 6.85, 8, 0.25, 0.1, NOIR)
	_b(-3.6, 1.75, 6.4, 0.7, 3.5, 0.7, BLANC, true)
	_b(3.6, 1.75, 6.4, 0.7, 3.5, 0.7, BLANC, true)
	_vitre(0, 1.6, 3.1, 3.4, 3.0, 4)


func maison_toit() -> void: # photo 2 : maison blanche à toit noir pentu
	_b(0, 0.3, 0, 14.4, 0.6, 10.4, ANTHRACITE, true)
	_b(0, 2.5, 0, 14, 3.8, 10, BLANC, true)
	_toit_pignon(2.5, 4.4, 0, 9.6, 4.4, 10, BLANC)
	_toit_pignon(-4.4, 4.4, -0.5, 6.0, 2.4, 8, BLANC)
	_b(-4.4, 5.4, 2.6, 3.4, 2.0, 1.8, BLANC)
	_toit_pignon(-4.4, 6.4, 2.8, 4.0, 1.4, 2.4, BRIQUE)
	_b(-0.8, 8.0, -2, 1.1, 3.6, 1.1, BRIQUE)
	_vitre(-4.4, 5.4, 3.55, 1.6, 1.4, 2)
	_vitre(2.5, 5.9, 5.05, 3.6, 1.6, 4)
	_vitre(3.2, 2.4, 5.05, 4.2, 1.8, 4)
	_vitre(-0.8, 2.4, 5.05, 1.2, 1.8, 2)
	_b(-4.4, 1.9, 5.05, 1.4, 2.6, 0.1, NOIR)
	# véranda, colonnes et marches
	_toit_pignon(-4.4, 3.7, 6.2, 5.6, 1.4, 2.4, BRIQUE)
	_b(-4.4, 0.3, 6.2, 5.6, 0.6, 2.4, ANTHRACITE, true)
	for x in [-6.9, -5.6, -3.2, -1.9]:
		_b(x, 2.15, 7.1, 0.3, 3.1, 0.3, BLANC, true)
	_b(-4.4, 0.2, 7.7, 2.2, 0.4, 0.6, GRIS, true)
	for i in 8:
		_buisson(0.2 + i * 0.95, 5.8)


func pavillon() -> void: # photo 3 : pavillons sombres du lotissement
	_b(-3.5, 3.0, 0, 8, 6, 9, ANTHRACITE, true)
	_b(3.8, 2.0, 0.5, 6.6, 4, 9, Color(0.3, 0.31, 0.34), true)
	_toit_pignon(-3.5, 6.0, 0, 8.2, 1.4, 9, ANTHRACITE)
	_toit_pignon(3.8, 4.0, 0.5, 6.8, 1.4, 9, ANTHRACITE)
	_b(-6.2, 3.0, 4.55, 1.6, 6, 0.1, BOIS)
	_vitre(-3.2, 4.4, 4.55, 2.8, 1.5, 3)
	_vitre(-3.2, 1.6, 4.55, 2.8, 2.0, 3)
	_vitre(4.6, 2.0, 5.05, 3.6, 2.4, 4, true)
	_b(1.6, 1.4, 5.05, 1.2, 2.8, 0.1, BOIS)
	_b(1.6, 0.05, 6.5, 1.8, 0.1, 3, CREME)


func villa_bois() -> void: # photo 4 : terrasses, plafonds en bois, garde-corps en verre
	_b(0, 2.0, -1, 14, 4, 9, CREME, true)
	_b(1, 5.8, -1.5, 12, 3.6, 8, CREME, true)
	_b(-5.5, 5.0, 0.5, 4, 10, 8, ANTHRACITE, true)
	for y in [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0]:
		_b(-5.5, y, 4.53, 4, 0.05, 0.04, NOIR)
	_vitre(-5.0, 6.0, 4.55, 1.8, 6.5, 2, true)
	_b(1.5, 4.1, 1.5, 11, 0.6, 7, BLANC, true)
	_balcon(1.5, 4.4, 4.95, 11)
	_b(1.5, 7.5, 0.5, 11.4, 0.45, 6, BLANC)
	_b(1.5, 7.22, 0.6, 11, 0.1, 5.6, BOIS)
	_b(1.0, 10.0, 0, 15, 0.6, 10.5, ANTHRACITE)
	_b(1.0, 9.65, 0.1, 14.6, 0.1, 10.1, BOIS)
	_lampes(2.5, 9.57, 4.6, 10, 6)
	_b(1.0, 8.5, -2, 8, 2.4, 5, CREME)
	_vitre(2.0, 5.9, 2.55, 7.5, 2.4, 6, true)
	_vitre(1.6, 1.7, 3.55, 2.4, 2.8, 3, true)
	_b(5.0, 2.0, 3.55, 3.4, 4, 0.1, BOIS)
	_b(3.4, 1.9, 4.6, 0.6, 3.8, 0.6, BLANC, true)
	_b(0, 0.1, 5.5, 14, 0.2, 3, BOIS)
	for x in [-6.0, -3.5, 4.0, 6.0]:
		_buisson(x, 6.6)


func villa_claustra() -> void: # photo 5 : cadres blancs, bois et claustra
	_b(-2, 4.0, -1.5, 11, 8, 7, CREME, true)
	_b(5.2, 6.0, 0, 3.6, 12, 9, BLANC, true)
	_b(5.6, 6.2, 4.55, 1.8, 10.5, 0.15, ANTHRACITE)
	for y in [3.4, 8.4]:
		_vitre(5.6, y, 4.65, 1.0, 3.0, 2)
	_b(5.6, 5.9, 4.7, 1.8, 1.4, 0.1, BOIS)
	for y in [4.0, 8.0]:
		_b(-2, y, 1.0, 11.6, 0.5, 8, BLANC, true)
		_b(-2, y - 0.3, 1.1, 11, 0.08, 7.6, BOIS)
		_lampes(-2, y - 0.37, 4.4, 9, 5)
	_balcon(-3.2, 4.25, 4.9, 6)
	for x in [-7.6, -0.2, 3.2]:
		_b(x, 4.0, 4.7, 0.5, 8, 0.5, ANTHRACITE, true)
	_lames(1.2, 6.0, 4.6, 4, 3.6, NOIR)
	_lames(1.3, 10.4, 4.0, 5, 2.8, BOIS)
	for y in [2.0, 6.0]:
		_vitre(-4.6, y, 2.05, 2.4, 1.8, 2, true)
		_vitre(-1.2, y, 2.05, 2.0, 1.8, 2, true)
	# clôture et portail
	_b(-5.0, 1.2, 6.5, 5.6, 2.4, 0.4, BLANC, true)
	_lames(-6.5, 1.2, 6.75, 6, 1.6, BOIS)
	_b(0.2, 1.1, 6.5, 4.4, 2.2, 0.2, Color(0.2, 0.14, 0.11), true)
	_b(0.2, 1.0, 6.65, 4.2, 0.5, 0.05, BLANC)
	_b(5.0, 1.2, 6.5, 4.6, 2.4, 0.4, CREME, true)
	_palmier(8.2, 5.5, 6.0)


func villa_etages() -> void: # photo 6 : trois niveaux, brique et clôture en pierre
	_b(0, 6.0, -1.5, 12, 12, 7, GRIS, true)
	_b(-5.6, 6.0, 0, 2.8, 10, 8, ANTHRACITE, true)
	_b(0, 9.0, 2.05, 8.4, 5.6, 0.2, BRIQUE)
	for y in [3.8, 7.2]:
		_b(-0.6, y, 3.3, 10, 0.55, 3.4, BLANC, true)
		_balcon(-0.6, y + 0.25, 4.9, 10)
	_b(-0.6, 12.1, 2.0, 10.6, 0.7, 6, BLANC)
	for x in [-5.6, 4.4]:
		_b(x, 9.6, 3.6, 0.6, 5.2, 2.8, BLANC)
	_lampes(-0.6, 11.72, 4.2, 9, 4)
	_lampes(-0.6, 6.9, 4.4, 9, 5)
	_vitre(-2.8, 7.4, 2.2, 2.2, 7.6, 2)
	_vitre(1.4, 9.0, 2.2, 3.6, 2.6, 3)
	_vitre(1.4, 5.4, 2.05, 3.6, 2.6, 3)
	_b(6.6, 7.6, 1.0, 3.0, 4.6, 5, BLANC, true)
	_vitre(6.6, 7.6, 3.55, 1.8, 3.4, 2)
	_vitre_cote(8.15, 7.6, 1.0, 3.0, 3.4)
	_b(-4.5, 1.5, 6.5, 7, 3, 0.4, PIERRE, true)
	_b(-4.5, 3.15, 6.5, 7.4, 0.35, 0.6, BLANC)
	_b(-3.5, 1.3, 6.75, 2.0, 2.4, 0.1, NOIR)
	for x in [0.3, 3.0, 5.7]:
		_b(x, 1.4, 6.5, 2.4, 2.8, 0.45, BLANC, true)
		_b(x, 1.5, 6.75, 0.9, 1.6, 0.06, NOIR)
	_b(7.8, 1.3, 6.5, 1.8, 2.6, 0.3, ANTHRACITE, true)
	_palmier(1.6, 5.4, 6.5)
	_palmier(3.6, 5.2, 5.5)


func villa_pierre() -> void: # photo 7 : colonne en pierre, deux garages avec voitures
	_b(0, 4.2, -3, 16, 8.4, 6, Color(0.68, 0.65, 0.66), true)
	for y in [4.3, 8.6]:
		_b(0, y, 0.6, 17, 0.5, 7.4, BLANC, true)
	for x in [-8.0, -2.8, 2.8, 8.0]:
		_b(x, 2.1, 3.6, 0.6, 4.2, 0.6, BLANC, true)
	_b(0.6, 6.5, 0.1, 5, 4.0, 0.2, BORDEAUX)
	_cyl(-2.6, 5.4, 2.6, 1.15, 10.8, PIERRE, true)
	_cyl(-2.6, 11.0, 2.6, 1.9, 0.6, BLANC)
	for i in 14: # ruban blanc autour de la colonne
		var a := i * 0.45
		_b(-2.6 + sin(a) * 1.2, 1.0 + i * 0.65, 2.6 + cos(a) * 1.2, 0.7, 0.45, 0.25, BLANC).rotation.y = a
	_vitre(-5.6, 6.4, 0.05, 3.4, 3.4, 3)
	_vitre(0.6, 6.4, 0.3, 3.0, 3.4, 3, true)
	_vitre(5.4, 6.2, 0.05, 2.0, 5.0, 2)
	_balcon(-5.6, 4.55, 4.0, 4.2)
	_balcon(0.6, 4.55, 4.0, 4.4)
	_b(0.4, 1.7, 0.1, 1.4, 3.2, 0.15, BORDEAUX)
	_vitre(2.0, 1.7, 0.1, 1.0, 3.0, 1, true)
	_lampes(0, 8.3, 3.8, 15, 8)
	for s in [-1.0, 1.0]:
		var pan := _b(s * 5.4, 9.5, -0.6, 7.0, 0.3, 7.4, NOIR)
		pan.rotation.z = -s * 0.22
	_auto(-5.4, 1.6, NOIR)
	_auto(5.4, 1.6, Color(0.7, 0.06, 0.08))
	_b(0.2, 0.25, 5.6, 4.6, 0.5, 1.6, BLANC)
	for x in [-1.4, 0.2, 1.8]:
		_buisson(x, 5.6)


func villa_ronde() -> void: # photo 8 : rotonde vitrée, noir et blanc
	_b(0, 4.4, -2, 16, 8.8, 7, ANTHRACITE, true)
	_cyl(0, 6.4, 1.2, 4.0, 3.4, Color(0.2, 0.4, 0.55), true).material_override = _verre_mat()
	for y in [4.3, 8.6]:
		_cyl(0, y, 1.2, 4.3, 0.9, BLANC)
	_cyl(0, 9.6, 0.4, 3.0, 1.2, NOIR)
	_cyl(0, 10.4, 0.4, 4.0, 0.45, BLANC)
	for i in 5:
		var a := -0.9 + i * 0.45
		_b(sin(a) * 4.03, 6.4, 1.2 + cos(a) * 4.03, 0.1, 3.4, 0.1, NOIR).rotation.y = a
	_b(-7.8, 6.6, 1.8, 0.6, 4.6, 0.8, BLANC)
	_b(-6.0, 9.0, 1.8, 4.2, 0.6, 0.8, BLANC)
	_b(-5.8, 4.0, 2.6, 5.0, 0.9, 2.4, NOIR, true)
	_b(-3.6, 1.8, 3.6, 0.8, 3.6, 0.6, BLANC, true)
	_vitre(-5.4, 6.6, 1.55, 1.4, 2.6, 2, true)
	_vitre(0, 1.9, 1.55, 4.4, 3.4, 5, true)
	_lames(3.0, 4.4, 1.7, 5, 8.0, BOIS)
	_b(6.4, 4.4, 1.7, 0.9, 8.8, 0.6, BLANC, true)
	for y in [2.4, 6.6]:
		_vitre(7.6, y, 1.6, 1.4, 3.0, 3, true)
		_b(7.6, y + 2.0, 1.9, 2.0, 0.8, 1.2, NOIR)
	for y in [0.15, 0.3]:
		_b(0, y, 5.4 - y * 4.0, 4.6, 0.15, 0.7, ANTHRACITE)
	_auto(-6.0, 3.6, BLANC)
	for x in [3.0, 4.8, 6.6]:
		_buisson(x, 4.4)


func villa_minimaliste() -> void: # photo 9 : cadres blancs, lames noires, garage
	_b(-6.2, 4.2, -0.5, 5, 8.4, 8, ANTHRACITE, true)
	_b(0.5, 4.0, -1.5, 9, 8, 7, ANTHRACITE, true)
	_b(-6.4, 8.55, 0.4, 5.8, 0.6, 9.4, BLANC)
	_b(-9.0, 4.2, 3.9, 0.6, 8.4, 1.0, BLANC, true)
	_vitre(-7.4, 4.2, 3.55, 2.2, 6.6, 3)
	_lames(-5.6, 4.1, 3.8, 5, 8.0, NOIR)
	for y in [4.3, 7.7]:
		_b(1.4, y, 2.6, 11.2, 0.55, 3.4, BLANC, true)
	_b(6.7, 6.0, 2.6, 0.55, 3.9, 3.4, BLANC, true)
	_vitre(1.0, 6.0, 2.1, 8.4, 2.6, 5)
	_b(-2.6, 1.7, 2.05, 1.7, 3.4, 0.15, BOIS)
	_lames(-1.2, 2.0, 2.3, 4, 4.0, NOIR)
	_b(3.0, 2.0, 2.05, 4.2, 4, 0.15, PIERRE)
	_lames(7.4, 6.2, 2.0, 4, 3.6, NOIR)
	_b(9.6, 6.0, 1.0, 0.6, 4.0, 5, BLANC)
	_b(7.4, 4.1, 1.5, 5.2, 0.4, 6, ANTHRACITE)
	_b(9.8, 2.0, 1.5, 0.4, 4, 6, ANTHRACITE, true)
	_b(7.4, 2.0, -1.6, 4.8, 4, 0.3, NOIR, true)
	_auto(7.4, 2.2, GRIS)
	for i in 3:
		_b(-2.6, 0.3 - i * 0.1, 3.0 + i * 1.1, 2.4, 0.15, 0.9, CREME)
	_palmier(-9.0, 6.0, 5.5)
	_buisson(1.0, 4.0)
	_buisson(3.5, 4.0)


# Voiture garée, avant tourné vers la rue.
func _auto(x: float, z: float, c: Color) -> void:
	_b(x, 0.7, z, 2.0, 0.7, 4.2, c, true)
	_b(x, 1.3, z - 0.3, 1.8, 0.6, 2.2, NOIR)
	_b(x, 1.65, z - 0.4, 1.6, 0.12, 1.6, c)
	for dx in [-1.0, 1.0]:
		for dz in [-1.4, 1.4]:
			_cyl(x + dx, 0.42, z + dz, 0.42, 0.3, NOIR).rotation.z = PI / 2
		_b(x + dx * 0.65, 0.8, z + 2.12, 0.4, 0.18, 0.05, BLANC).material_override = _lumiere_mat()
