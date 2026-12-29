extends Node3D
## Voitures low-poly pour Mon Gbonhi (Godot 4.3). L'avant regarde vers -Z, unités en mètres.
##   const Vehicule = preload("res://scripts/vehicule.gd")
##   var v = Vehicule.creer("taxi")
##   v.position = Vector3(4, 0, -10)
##   add_child(v)

const TYPES := ["berline_futur", "coupe_luxe", "supercar", "sportive", "gros_4x4", "tout_terrain", "taxi", "gbaka", "car_vip", "minicar", "gt_argent", "baroudeur", "camion_futur", "solaire", "grand_coupe", "suv_pagne", "pickup", "car_voyage", "navette", "buggy", "limousine", "citadine", "ambulance", "police", "tricycle"]

const NOIR := Color(0.05, 0.05, 0.06)
const VITRE := Color(0.10, 0.16, 0.22)
const BLANC := Color(0.93, 0.93, 0.94)
const OR := Color(0.83, 0.62, 0.20)
const CHROME := Color(0.72, 0.74, 0.77)
const PHARE := Color(1.0, 0.97, 0.85)
const FEU := Color(0.9, 0.05, 0.05)

static var _materiaux := {}

var roues: Array[Node3D] = []
var rayon_roue := 0.36
var _outils := {}

static func creer(type: String, couleur = null, collision := true) -> Node3D:
	var v := new()
	v.name = type
	v._construire(type, couleur)
	if collision:
		v._ajouter_collision()
	return v

## À appeler si la voiture roule : vitesse en m/s.
func faire_tourner_roues(vitesse: float, delta: float) -> void:
	for r in roues:
		r.rotate_x(-vitesse * delta / rayon_roue)

func _construire(type: String, c) -> void:
	match type:
		"berline_futur": _berline_futur(c if c != null else BLANC)
		"coupe_luxe": _coupe_luxe(c if c != null else BLANC)
		"supercar": _supercar(c if c != null else Color(0.07, 0.07, 0.09))
		"sportive": _sportive(c if c != null else Color(0.75, 0.02, 0.05))
		"gros_4x4": _gros_4x4(c if c != null else BLANC)
		"tout_terrain": _tout_terrain(c if c != null else Color(1.0, 0.47, 0.03))
		"taxi": _taxi(c if c != null else Color(1.0, 0.72, 0.02))
		"gbaka": _gbaka(c if c != null else Color(0.95, 0.66, 0.03))
		"car_vip": _car_vip(c if c != null else Color(0.06, 0.05, 0.05))
		"minicar": _minicar(c if c != null else Color(0.72, 0.64, 0.48))
		"gt_argent": _gt_argent(c if c != null else Color(0.66, 0.74, 0.82))
		"baroudeur": _baroudeur(c if c != null else Color(0.025, 0.025, 0.03))
		"camion_futur": _camion_futur(c if c != null else Color(0.66, 0.60, 0.52))
		"solaire": _solaire(c if c != null else Color(0.30, 0.33, 0.37))
		"grand_coupe": _grand_coupe(c if c != null else BLANC)
		"suv_pagne": _suv_pagne(c if c != null else BLANC)
		"pickup": _pickup(c if c != null else Color(0.72, 0.05, 0.08))
		"car_voyage": _car_voyage(c if c != null else Color(0.03, 0.38, 0.24))
		"navette": _navette(c if c != null else Color(0.10, 0.62, 0.72))
		"buggy": _buggy(c if c != null else Color(0.55, 0.82, 0.05))
		"limousine": _limousine(c if c != null else Color(0.16, 0.03, 0.22))
		"citadine": _citadine(c if c != null else Color(1.0, 0.45, 0.6))
		"ambulance": _ambulance(c if c != null else BLANC)
		"police": _police(c if c != null else Color(0.04, 0.10, 0.38))
		"tricycle": _tricycle(c if c != null else Color(1.0, 0.72, 0.02))
		_: push_error("Type de véhicule inconnu : " + type)
	_valider(self)

# ---------- Les 8 modèles ----------
# Une carrosserie est une suite de coupes [z, y_bas, y_haut, demi_largeur_bas, demi_largeur_haut].

func _berline_futur(c: Color) -> void:
	_coque([[-2.35,.34,.62,.70,.62], [-1.7,.26,.86,.99,.88], [-.6,.26,1.0,1.0,.90], [1.4,.28,1.02,1.0,.90], [2.25,.45,.90,.85,.72]], c)
	_coque([[-2.37,.33,.64,.72,.64], [-1.7,.25,.87,1.0,.89], [-.95,.26,.97,1.005,.91]], NOIR)
	_habitacle([[-1.2,.96,.98,.86,.82], [-.2,.96,1.55,.90,.55], [.7,.98,1.58,.90,.55], [1.9,.96,1.02,.84,.70]], NOIR)
	_boite(Vector3(1.3,.04,.03), Vector3(0,.60,-2.37), PHARE, true)
	_boite(Vector3(1.5,.05,.03), Vector3(0,.80,2.27), FEU, true)
	_roues(.95, -1.45, 1.45, .40, NOIR, 0)

func _coupe_luxe(c: Color) -> void:
	_coque([[-2.45,.35,.98,.90,.86], [-2.25,.30,1.02,1.0,.94], [-.7,.30,1.08,1.02,.95], [1.2,.30,1.08,1.02,.95], [2.4,.42,.92,.90,.80]], c)
	_coque([[-2.43,.99,1.05,.62,.55], [-.75,1.07,1.14,.70,.62]], OR)
	_habitacle([[-.75,1.07,1.09,.90,.86], [-.1,1.07,1.62,.92,.68], [.85,1.07,1.62,.92,.68], [1.85,1.06,1.10,.86,.76]], c, OR)
	_boite(Vector3(.90,.42,.06), Vector3(0,.72,-2.47), OR)
	for i in 5:
		_boite(Vector3(.04,.36,.02), Vector3(-.32+i*.16,.72,-2.51), NOIR)
	for s in [-1, 1]:
		_boite(Vector3(.30,.07,.04), Vector3(s*.66,.86,-2.46), PHARE, true)
		_boite(Vector3(.26,.14,.04), Vector3(s*.66,.53,-2.44), NOIR)
		_boite(Vector3(.20,.20,.04), Vector3(s*.66,.72,2.41), FEU, true)
		_boite(Vector3(.03,.05,2.6), Vector3(s*1.025,.52,.1), OR)
	_roues(.95, -1.55, 1.5, .42, OR, 14)

func _supercar(c: Color) -> void:
	_coque([[-2.4,.22,.34,.80,.70], [-1.5,.20,.68,1.05,.86], [-.4,.20,.82,1.0,.78], [1.0,.22,.95,1.08,.84], [2.2,.38,.86,1.02,.86]], c)
	_habitacle([[-1.25,.68,.72,.74,.70], [-.1,.80,1.22,.78,.46], [.6,.86,1.22,.78,.44], [2.0,.86,.89,.74,.66]], c)
	var orange := Color(1.0, 0.45, 0.05)
	for s in [-1, 1]:
		_boite(Vector3(.46,.035,.04), Vector3(s*.50,.42,-2.14), orange, true, Vector3(0, -s*14, s*9))
		_boite(Vector3(.025,.04,2.3), Vector3(s*1.055,.30,0), orange, true)
		_boite(Vector3(.55,.04,.03), Vector3(s*.48,.72,2.22), FEU, true)
	_boite(Vector3(1.7,.06,.30), Vector3(0,.20,-2.3), NOIR)
	_roues(.98, -1.5, 1.45, .39, orange, 5)

func _sportive(c: Color) -> void:
	_coque([[-2.25,.24,.50,.82,.72], [-1.6,.22,.74,1.0,.88], [-.6,.22,.88,.96,.84], [1.1,.24,1.0,1.04,.88], [2.15,.34,.95,.98,.86]], c)
	_habitacle([[-.95,.82,.86,.80,.76], [-.05,.86,1.30,.84,.56], [.65,.90,1.30,.84,.56], [1.7,.95,.99,.80,.70]], VITRE, c)
	for s in [-1, 1]:
		_boite(Vector3(.42,.07,.05), Vector3(s*.55,.56,-2.06), PHARE, true, Vector3(0, -s*12, s*12))
		_boite(Vector3(.42,.07,.04), Vector3(s*.55,.78,2.17), FEU, true)
		_boite(Vector3(.07,.25,.10), Vector3(s*.6,1.05,1.95), NOIR)
		_boite(Vector3(.20,.12,.22), Vector3(s*1.02,.96,-.55), c)
	_boite(Vector3(1.8,.05,.36), Vector3(0,1.20,2.0), NOIR)
	_boite(Vector3(1.2,.16,.05), Vector3(0,.32,-2.25), NOIR)
	_roues(.93, -1.42, 1.38, .38, NOIR, 5)

func _gros_4x4(c: Color) -> void:
	_coque([[-2.4,.52,1.18,.94,.90], [-2.15,.45,1.28,1.02,.98], [-1.0,.45,1.34,1.02,1.0], [2.35,.48,1.34,1.02,1.0]], c)
	_habitacle([[-1.15,1.33,1.35,.98,.95], [-.65,1.33,2.02,.98,.84], [2.05,1.33,2.02,.98,.84], [2.33,1.33,1.6,.98,.90]], c)
	for s in [-1, 1]:
		for z in [.1, 1.15]:
			_barre(Vector3(s*.985,1.33,z), Vector3(s*.845,2.02,z), c)
	_boite(Vector3(1.05,.40,.05), Vector3(0,.93,-2.41), NOIR)
	for i in 3:
		_boite(Vector3(1.0,.05,.03), Vector3(0,.81+i*.12,-2.45), CHROME)
	for s in [-1, 1]:
		_boite(Vector3(.36,.14,.05), Vector3(s*.72,1.08,-2.40), PHARE, true)
		_boite(Vector3(.12,.45,.05), Vector3(s*.88,1.05,2.36), FEU, true)
		_boite(Vector3(.22,.08,2.0), Vector3(s*1.08,.48,.1), CHROME)
		_boite(Vector3(.06,.06,2.4), Vector3(s*.70,2.10,.7), CHROME)
		_boite(Vector3(.20,.20,.28), Vector3(s*1.12,1.45,-.95), c)
	_roues(.95, -1.55, 1.5, .48, CHROME, 6)

func _tout_terrain(c: Color) -> void:
	_coque([[-1.95,.75,1.30,.68,.68], [-.8,.70,1.40,.82,.80]], c)
	_coque([[-.8,.70,1.45,.98,.98], [1.85,.70,1.45,.98,.98]], c)
	var gris := Color(0.16, 0.16, 0.18)
	# Pare-brise, arceaux et sièges (toit ouvert)
	_boite(Vector3(1.75,.55,.04), Vector3(0,1.73,-.72), VITRE)
	_boite(Vector3(1.9,.09,.10), Vector3(0,2.03,-.72), c)
	for s in [-1, 1]:
		_boite(Vector3(.10,.60,.10), Vector3(s*.91,1.73,-.72), c)
		for z in [.45, 1.75]:
			_boite(Vector3(.11,.65,.11), Vector3(s*.88,1.77,z), gris)
		_boite(Vector3(.11,.11,2.5), Vector3(s*.88,2.10,.53), gris)
		for z in [.15, 1.15]:
			_boite(Vector3(.52,.75,.16), Vector3(s*.45,1.70,z), CHROME)
		_boite(Vector3(.30,.12,1.0), Vector3(s*.95,1.12,-1.35), gris)
		_boite(Vector3(.30,.12,.95), Vector3(s*1.05,1.12,1.35), gris)
		_boite(Vector3(.24,.10,1.7), Vector3(s*1.05,.68,0), gris)
		_cylindre(.14, .06, Vector3(s*.45,1.12,-1.97), PHARE, true)
		_boite(Vector3(.10,.20,.04), Vector3(s*.82,1.22,1.87), FEU, true)
	_boite(Vector3(1.8,.11,.11), Vector3(0,2.10,.45), gris)
	_boite(Vector3(1.8,.11,.11), Vector3(0,2.10,1.75), gris)
	_boite(Vector3(.62,.30,.04), Vector3(0,1.07,-1.96), gris)
	_boite(Vector3(2.0,.24,.28), Vector3(0,.74,-2.05), gris)
	var secours := _roue_mesh(.46, .28, OR, 6)
	secours.rotation_degrees.y = 90
	secours.position = Vector3(0,1.35,2.02)
	add_child(secours)
	_roues(1.03, -1.35, 1.35, .54, OR, 6)

func _taxi(c: Color) -> void:
	_coque([[-2.15,.38,.80,.78,.70], [-1.8,.32,.95,.88,.82], [-.95,.32,1.06,.90,.86], [1.35,.32,1.10,.90,.86], [2.1,.42,1.05,.84,.80]], c)
	_habitacle([[-1.05,1.05,1.07,.84,.82], [-.3,1.07,1.64,.85,.66], [.85,1.09,1.64,.85,.66], [1.6,1.09,1.12,.82,.76]], c)
	for s in [-1, 1]:
		for i in 18:
			for j in 2:
				_boite(Vector3(.012,.07,.14), Vector3(s*.905,.78+j*.07,-1.25+i*.14), NOIR if (i+j)%2 == 0 else BLANC)
		_boite(Vector3(.34,.16,.05), Vector3(s*.52,.74,-2.14), PHARE, true)
		_boite(Vector3(.22,.24,.05), Vector3(s*.64,.88,2.11), FEU, true)
		_boite(Vector3(.16,.12,.18), Vector3(s*.95,1.14,-.75), c)
	_boite(Vector3(.70,.16,.05), Vector3(0,.60,-2.16), NOIR)
	_boite(Vector3(.55,.18,.22), Vector3(0,1.73,.2), BLANC, true)
	_boite(Vector3(.10,.12,.10), Vector3(0,1.89,.2), Color(1.0, 0.7, 0.0), true)
	for s in [-1, 1]:
		_boite(Vector3(.02,.26,.42), Vector3(s*.915,.70,.62), BLANC)
		_texte("ABJ 225", Vector3(s*.93,.70,.62), s*90, .0026)
	_boite(Vector3(.52,.15,.03), Vector3(0,.43,-2.17), BLANC)
	_texte("ABJ 225", Vector3(0,.43,-2.19), 180, .0028)
	_texte("TAXI", Vector3(0,1.73,.08), 180, .0035)
	_texte("TAXI", Vector3(0,1.73,.32), 0, .0035)
	_roues(.84, -1.38, 1.38, .35, CHROME, 8)

func _gbaka(c: Color) -> void:
	_coque([[-2.3,.50,1.20,.90,.90], [-2.15,.45,1.32,.98,.98], [2.3,.45,1.32,.98,.98]], c)
	_habitacle([[-2.18,1.31,1.33,.97,.95], [-1.75,1.31,2.22,.97,.88], [2.18,1.31,2.22,.97,.89], [2.28,1.31,2.14,.97,.91]], c)
	for s in [-1, 1]:
		for y in [.93, 1.12]:
			_boite(Vector3(.015,.06,4.35), Vector3(s*.99,y,0), NOIR)
		_boite(Vector3(.015,.85,.03), Vector3(s*.99,.95,-.55), NOIR)
		_boite(Vector3(.30,.20,.05), Vector3(s*.66,.90,-2.31), PHARE, true)
		_boite(Vector3(.14,.34,.05), Vector3(s*.80,1.0,2.32), FEU, true)
		_boite(Vector3(.10,.28,.14), Vector3(s*1.07,1.52,-1.85), NOIR)
		_boite(Vector3(.05,.05,3.4), Vector3(s*.75,2.28,.3), NOIR)
	for s in [-1, 1]:
		for z in [-.75, .25, 1.25]:
			_barre(Vector3(s*.975,1.31,z), Vector3(s*.89,2.22,z), c)
			_barre(Vector3(s*.975,1.31,z+.07), Vector3(s*.89,2.22,z+.07), c)
	# bagages sur le toit
	_boite(Vector3(.8,.28,.9), Vector3(-.2,2.42,.2), Color(0.45,0.25,0.12))
	_boite(Vector3(.6,.36,.6), Vector3(.35,2.46,1.2), Color(0.1,0.35,0.7))
	for z in [-2.33, 2.33]:
		_boite(Vector3(1.98,.18,.14), Vector3(0,.56,z), NOIR)
	_texte("DIEU EST GRAND", Vector3(0,2.06,2.29), 0, .003)
	_roues(.90, -1.55, 1.55, .40, CHROME, 4)

## Grand car de tournée, avec deux essieux arrière.
func _car_vip(c: Color, enseigne := "GBONHI ENTERTAINMENT") -> void:
	var lumiere := Color(1.0, 0.80, 0.48)
	_coque([[-4.6,.45,1.55,1.15,1.15], [-4.4,.38,1.62,1.25,1.25], [4.5,.38,1.62,1.25,1.25], [4.6,.50,1.55,1.18,1.18]], c)
	_habitacle([[-4.55,1.60,1.62,1.20,1.18], [-4.2,1.60,3.25,1.22,1.10], [4.35,1.60,3.25,1.22,1.12], [4.55,1.60,3.10,1.18,1.12]], c)
	_coque([[-4.33,3.05,3.36,1.16,1.08], [4.36,3.05,3.36,1.16,1.10]], c) # bandeau et toit
	for s in [-1, 1]:
		_boite(Vector3(.025,.05,8.8), Vector3(s*1.262,1.28,0), lumiere, true)
		_boite(Vector3(.025,.05,6.0), Vector3(s*1.262,.48,.2), lumiere, true)
		_boite(Vector3(.025,.04,8.4), Vector3(s*1.135,3.22,.05), lumiere, true)
		_boite(Vector3(.025,.05,1.0), Vector3(s*1.265,1.64,-3.55), lumiere, true, Vector3(-42,0,0))
		for z in [-2.6, -1.0, .6, 2.2]:
			_barre(Vector3(s*1.228,1.60,z), Vector3(s*1.11,3.08,z), c)
		# face avant : phares et ligne lumineuse
		_cylindre(.15, .06, Vector3(s*.92,1.0,-4.61), PHARE, true)
		_boite(Vector3(.34,.04,.03), Vector3(s*.98,1.27,-4.61), lumiere, true)
		_boite(Vector3(.04,.34,.03), Vector3(s*.66,1.11,-4.61), lumiere, true, Vector3(0,0,-s*28))
		_boite(Vector3(.20,.10,.04), Vector3(s*.90,.64,-4.61), PHARE, true)
		_boite(Vector3(.20,.50,.04), Vector3(s*.98,1.15,4.61), FEU, true)
		_boite(Vector3(.10,.55,.16), Vector3(s*1.38,2.25,-4.50), c)
		_boite(Vector3(.22,.07,.07), Vector3(s*1.28,2.55,-4.40), c)
		_texte("GBONHI", Vector3(s*1.265,.90,.2), s*90, .010, lumiere)
	_boite(Vector3(1.16,.04,.03), Vector3(0,.95,-4.61), lumiere, true)
	_boite(Vector3(1.4,.04,.03), Vector3(0,.48,-4.61), lumiere, true)
	_texte(enseigne, Vector3(0,3.19,-4.36), 180, .0030, lumiere)
	_roues(1.14, -3.1, 2.35, .55, CHROME, 10)
	_essieu(1.14, 3.55, .55, CHROME, 10)

## Minibus d'environ 22 places.
func _minicar(c: Color) -> void:
	_coque([[-3.3,.55,1.38,.98,.98], [-3.1,.45,1.45,1.08,1.08], [3.2,.45,1.45,1.08,1.08], [3.3,.55,1.40,1.02,1.02]], c)
	_habitacle([[-3.25,1.43,1.45,1.05,1.03], [-2.85,1.43,2.65,1.06,.96], [3.1,1.43,2.65,1.06,.97], [3.28,1.43,2.52,1.02,.97]], c)
	for s in [-1, 1]:
		for z in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			_barre(Vector3(s*1.062,1.43,z), Vector3(s*.965,2.65,z), c)
		_boite(Vector3(.015,1.05,.03), Vector3(s*1.085,.98,-1.0), NOIR)
		_boite(Vector3(.015,.05,6.1), Vector3(s*1.085,1.05,0), BLANC)
		_boite(Vector3(.42,.22,.05), Vector3(s*.76,.98,-3.31), PHARE, true)
		_boite(Vector3(.16,.45,.05), Vector3(s*.86,1.05,3.31), FEU, true)
		_boite(Vector3(.10,.38,.14), Vector3(s*1.20,1.80,-3.05), NOIR)
		_boite(Vector3(.20,.05,.05), Vector3(s*1.11,1.90,-2.98), NOIR)
	_boite(Vector3(1.94,.38,.04), Vector3(0,1.25,-3.27), NOIR)
	_boite(Vector3(1.8,.24,.05), Vector3(0,2.60,-2.92), NOIR)
	_boite(Vector3(.95,.18,.04), Vector3(0,.98,-3.32), NOIR)
	_boite(Vector3(1.4,.14,.04), Vector3(0,.68,-3.31), NOIR)
	_roues(.98, -2.25, 2.0, .45, CHROME, 6)

## GT argentée aux ailes larges, bandeau rouge à l'arrière.
func _gt_argent(c: Color) -> void:
	_coque([[-2.45,.22,.55,.90,.74], [-1.7,.22,.82,1.04,.80], [-.5,.22,.92,.86,.72], [.9,.24,1.02,.90,.76], [1.6,.26,1.08,1.08,.92], [2.35,.42,.98,1.0,.86]], c)
	_habitacle([[-.75,.90,.93,.66,.62], [.1,.94,1.30,.72,.46], [.85,1.0,1.30,.72,.46], [1.95,1.0,1.05,.66,.56]], c)
	for s in [-1, 1]:
		_boite(Vector3(.46,.04,.04), Vector3(s*.55,.54,-2.47), PHARE, true)
		_boite(Vector3(.04,.26,.04), Vector3(s*.80,.40,-2.47), PHARE, true, Vector3(0,0,s*18))
		_boite(Vector3(.05,.22,.9), Vector3(s*.93,.46,.25), NOIR, false, Vector3(18,0,0))
		_boite(Vector3(.26,.08,.04), Vector3(s*.45,.36,2.36), NOIR)
	_boite(Vector3(1.72,.05,.04), Vector3(0,.86,2.36), FEU, true)
	_boite(Vector3(1.7,.14,.20), Vector3(0,.34,2.30), NOIR)
	_boite(Vector3(1.7,.07,.28), Vector3(0,.22,-2.38), NOIR)
	for x in [-.24, -.12, 0.0, .12, .24]:
		_boite(Vector3(.035,.22,.03), Vector3(x,.37,-2.47), CHROME)
	_roues(.98, -1.55, 1.55, .42, NOIR, 10)

## Grand 4x4 noir carré.
func _baroudeur(c: Color) -> void:
	_coque([[-2.2,.55,1.20,.94,.92], [-1.0,.52,1.34,.96,.95], [2.15,.52,1.34,.96,.95]], c)
	_habitacle([[-1.0,1.33,1.35,.94,.92], [-.72,1.33,2.12,.94,.86], [2.05,1.33,2.12,.94,.86], [2.14,1.33,2.02,.94,.88]], c)
	for s in [-1, 1]:
		for z in [.1, 1.1]:
			_barre(Vector3(s*.945,1.33,z), Vector3(s*.865,2.12,z), c)
		for y in [.94, 1.08]:
			_boite(Vector3(.34,.06,.04), Vector3(s*.68,y,-2.21), PHARE, true)
		_boite(Vector3(.14,.30,.04), Vector3(s*.82,1.05,2.16), FEU, true)
		_boite(Vector3(.26,.12,1.05), Vector3(s*.98,1.12,-1.45), NOIR)
		_boite(Vector3(.26,.12,1.05), Vector3(s*.98,1.12,1.4), NOIR)
		_boite(Vector3(.22,.07,1.7), Vector3(s*1.03,.50,0), CHROME)
		_boite(Vector3(.20,.18,.22), Vector3(s*1.07,1.46,-.85), c)
	for y in [.86, .98, 1.10]:
		_boite(Vector3(.86,.04,.04), Vector3(0,y,-2.22), CHROME)
	_boite(Vector3(2.0,.22,.22), Vector3(0,.62,-2.28), NOIR)
	_boite(Vector3(1.96,.22,.18), Vector3(0,.62,2.22), NOIR)
	_roues(.94, -1.45, 1.4, .47, Color(0.12,0.12,0.13), 10)

## Camion électrique à façade lumineuse.
func _camion_futur(c: Color) -> void:
	var menthe := Color(0.45, 1.0, 0.82)
	var vert := Color(0.02, 0.16, 0.13)
	_coque([[-2.6,1.02,3.50,1.22,1.16], [4.3,1.02,3.50,1.22,1.16]], c)
	_coque([[-4.3,1.0,2.55,1.10,1.10], [-4.0,1.0,3.25,1.20,1.12], [-2.6,1.0,3.50,1.22,1.16]], vert)
	_coque([[-4.35,.45,1.02,1.12,1.12], [-2.6,.42,1.02,1.22,1.22]], CHROME)
	_coque([[-2.6,.50,1.02,1.16,1.16], [4.2,.50,1.02,1.16,1.16]], NOIR)
	for s in [-1, 1]:
		_boite(Vector3(.07,2.42,.07), Vector3(s*1.21,2.22,-2.66), menthe, true)
		_boite(Vector3(.03,.03,6.7), Vector3(s*1.195,2.85,.85), BLANC)
	_boite(Vector3(2.36,.08,.08), Vector3(0,3.46,-2.66), menthe, true)
	for i in 14:
		_boite(Vector3(.07,.12,.04), Vector3(-.91+i*.14,.76,-4.37), menthe, true)
	_roues(1.10, -3.2, 2.7, .50, CHROME, 3)
	_essieu(1.10, 3.75, .50, CHROME, 3)

## Voiture solaire aux lignes vertes.
func _solaire(c: Color) -> void:
	var neon := Color(0.25, 1.0, 0.3)
	_coque([[-2.5,.24,.46,.90,.80], [-1.8,.22,.72,1.06,.84], [-.6,.22,.66,.82,.70], [1.0,.22,.74,.84,.72], [1.7,.24,.92,1.08,.90], [2.4,.36,.70,.92,.78]], c)
	_habitacle([[-1.45,.65,.68,.72,.66], [-.4,.66,1.22,.78,.56], [.8,.72,1.22,.78,.56], [2.05,.80,.90,.70,.60]], NOIR)
	var bleu := Color(0.03, 0.09, 0.28)
	_boite(Vector3(1.0,.03,1.2), Vector3(0,1.29,.2), bleu)
	_boite(Vector3(.92,.03,1.0), Vector3(0,1.09,1.45), bleu, false, Vector3(14,0,0))
	for x in [-.25, 0.0, .25]:
		_boite(Vector3(.015,.012,1.2), Vector3(x,1.312,.2), CHROME)
	for z in [-.2, .2, .6]:
		_boite(Vector3(1.0,.012,.015), Vector3(0,1.312,z), CHROME)
	for s in [-1, 1]:
		_boite(Vector3(.04,.04,2.3), Vector3(s*.86,.24,0), neon, true)
		_boite(Vector3(.62,.035,.04), Vector3(s*.45,.50,-2.51), neon, true)
		_boite(Vector3(.04,.22,.04), Vector3(s*.80,.38,-2.51), neon, true)
		_boite(Vector3(.50,.04,.03), Vector3(s*.45,.64,2.41), FEU, true)
	_boite(Vector3(1.6,.035,.04), Vector3(0,.27,-2.51), neon, true)
	_roues(.98, -1.6, 1.65, .43, neon, 5)

## Grand coupé blanc et orange, long capot.
func _grand_coupe(c: Color) -> void:
	var orange := Color(1.0, 0.42, 0.02)
	_coque([[-2.65,.30,.78,.96,.86], [-2.3,.28,.95,1.04,.90], [-.3,.28,1.02,.98,.86], [1.2,.28,1.06,1.0,.86], [1.8,.30,1.04,1.06,.90], [2.5,.45,.90,.90,.78]], c)
	_habitacle([[-.25,1.01,1.03,.80,.76], [.45,1.03,1.48,.84,.60], [1.3,1.05,1.48,.84,.60], [2.2,1.0,1.04,.76,.66]], c, c)
	for s in [-1, 1]:
		_boite(Vector3(.54,.05,.04), Vector3(s*.60,.70,-2.66), PHARE, true, Vector3(0,0,s*7))
		_boite(Vector3(.035,.07,3.0), Vector3(s*1.045,.34,0), orange)
		_boite(Vector3(.30,.06,.05), Vector3(s*.72,.34,-2.66), orange)
		_boite(Vector3(.40,.07,.04), Vector3(s*.50,.80,2.51), FEU, true)
		_boite(Vector3(.20,.12,.22), Vector3(s*.96,1.14,-.05), c)
		_boite(Vector3(.10,.012,1.0), Vector3(s*.20,1.545,.88), orange)
	_boite(Vector3(.05,.012,2.0), Vector3(0,1.02,-1.30), orange, false, Vector3(-2,0,0))
	_boite(Vector3(.80,.34,.04), Vector3(0,.55,-2.67), NOIR)
	for y in [.44, .55, .66]:
		_boite(Vector3(.90,.035,.03), Vector3(0,y,-2.70), orange)
	_boite(Vector3(1.8,.08,.22), Vector3(0,.28,-2.58), orange)
	_roues(.96, -1.65, 1.65, .43, orange, 9)

## SUV habillé d'un motif pagne (dessin géométrique inventé).
func _suv_pagne(c: Color) -> void:
	_coque([[-2.25,.50,.98,.94,.90], [-1.95,.45,1.06,1.0,.98], [-.85,.45,1.18,1.0,1.0], [2.2,.48,1.18,1.0,1.0]], c)
	_habitacle([[-1.0,1.16,1.18,.94,.90], [-.25,1.17,1.76,.95,.76], [1.55,1.17,1.76,.95,.76], [2.18,1.17,1.22,.95,.88]], c, c)
	var teintes := [Color(0.05,0.2,0.72), Color(0.1,0.55,0.9), Color(1.0,0.5,0.05), Color(0.8,0.08,0.08)]
	for s in [-1, 1]:
		for i in 11:
			for j in 2:
				var z := -1.75 + i*.36
				var y := .66 + j*.34
				var x: float = s*1.012
				var fond: Color = teintes[(i + j*2) % 4]
				var centre := Vector3(0, y, z)
				if (i + j) % 2 == 0:
					_face([Vector3(x,y-.16,z), Vector3(x,y,z+.17), Vector3(x,y+.16,z), Vector3(x,y,z-.17)], centre, _mat(fond))
				else:
					for k in 3:
						_boite(Vector3(.008,.06,.32), Vector3(x, y-.11+k*.11, z), fond)
		_boite(Vector3(.40,.10,.05), Vector3(s*.66,.90,-2.23), PHARE, true)
		_boite(Vector3(.14,.34,.05), Vector3(s*.84,.95,2.21), FEU, true)
		_boite(Vector3(.06,.06,1.7), Vector3(s*.62,1.85,.65), NOIR)
		_boite(Vector3(.18,.14,.20), Vector3(s*1.07,1.30,-.80), teintes[0])
	for i in 4:
		_boite(Vector3(.34,.012,.40), Vector3(-.54+i*.36,1.185,-1.25), teintes[i], false, Vector3(-6,0,0))
	_boite(Vector3(.90,.30,.05), Vector3(0,.74,-2.24), NOIR)
	_boite(Vector3(1.9,.18,.12), Vector3(0,.52,-2.24), NOIR)
	_roues(.94, -1.45, 1.45, .46, CHROME, 5)

## Feux avant et arrière.
func _feux(x: float, y_av: float, z_av: float, y_ar: float, z_ar: float) -> void:
	for s in [-1, 1]:
		_boite(Vector3(.32,.13,.05), Vector3(s*x,y_av,z_av), PHARE, true)
		_boite(Vector3(.16,.26,.05), Vector3(s*x,y_ar,z_ar), FEU, true)

func _pickup(c: Color) -> void:
	_coque([[-2.45,.50,1.02,.90,.86], [-2.1,.46,1.16,.98,.94], [-1.0,.46,1.22,.98,.96], [.75,.48,1.22,.98,.96]], c)
	_habitacle([[-1.05,1.20,1.22,.92,.88], [-.6,1.21,1.90,.93,.76], [.55,1.21,1.90,.93,.76], [.75,1.21,1.84,.93,.78]], c, c)
	_boite(Vector3(1.9,.12,1.75), Vector3(0,.66,1.63), NOIR)
	for s in [-1, 1]:
		_boite(Vector3(.12,.52,1.75), Vector3(s*.92,.97,1.63), c)
		_boite(Vector3(.18,.07,1.9), Vector3(s*1.02,.48,-.1), NOIR)
		_barre(Vector3(s*.82,1.22,.85), Vector3(s*.72,1.88,1.0), NOIR)
	_boite(Vector3(1.96,.52,.10), Vector3(0,.97,2.52), c)
	_boite(Vector3(1.55,.08,.08), Vector3(0,1.88,1.0), NOIR)
	_boite(Vector3(1.0,.36,.05), Vector3(0,.86,-2.46), NOIR)
	_boite(Vector3(1.9,.22,.20), Vector3(0,.56,-2.46), CHROME)
	_feux(.66, 1.0, -2.47, 1.0, 2.58)
	_roues(.92, -1.55, 1.55, .47, CHROME, 6)

func _car_voyage(c: Color) -> void:
	_coque([[-5.0,.55,1.55,1.18,1.20], [5.0,.55,1.55,1.20,1.22]], c)
	_habitacle([[-5.05,1.53,1.55,1.18,1.16], [-4.7,1.53,3.25,1.18,1.10], [4.8,1.53,3.25,1.18,1.10], [5.0,1.53,3.0,1.18,1.12]], c, BLANC)
	var or_clair := Color(1.0, 0.62, 0.05)
	for s in [-1, 1]:
		for i in 7:
			var z := -3.6 + i*1.25
			_barre(Vector3(s*1.20,1.55,z), Vector3(s*1.12,3.2,z), c)
		_boite(Vector3(.03,.16,9.6), Vector3(s*1.215,1.28,0), or_clair)
		_boite(Vector3(.03,.08,8.0), Vector3(s*1.215,1.06,.6), BLANC)
		_boite(Vector3(.20,.34,.16), Vector3(s*1.32,2.3,-4.75), NOIR)
		_texte("GBONHI VOYAGES", Vector3(s*1.235,.85,.3), s*90, .008, BLANC)
	_texte("ABIDJAN - BOUAKÉ", Vector3(0,1.36,-5.03), 180, .0052, BLANC)
	_feux(.86, .92, -5.02, 1.1, 5.02)
	_roues(1.08, -3.5, 3.0, .55, CHROME, 8)
	_essieu(1.08, 4.0, .55, CHROME, 8)

## Petite navette électrique toute vitrée.
func _navette(c: Color) -> void:
	_coque([[-2.0,.42,1.0,.80,.88], [-1.7,.34,1.05,.98,.98], [1.7,.34,1.05,.98,.98], [2.0,.42,1.0,.80,.88]], c)
	_habitacle([[-1.98,1.03,1.05,.86,.80], [-1.55,1.04,2.30,.95,.82], [1.55,1.04,2.30,.95,.82], [1.98,1.03,1.05,.86,.80]], BLANC, BLANC)
	for s in [-1, 1]:
		for z in [-.55, .55]:
			_barre(Vector3(s*.96,1.05,z), Vector3(s*.83,2.28,z), BLANC)
		_boite(Vector3(.04,.05,3.2), Vector3(s*.99,.72,0), Color(0.6,1.0,0.95), true)
	_boite(Vector3(1.1,.12,1.8), Vector3(0,2.36,0), c)
	_feux(.55, .82, -2.02, .82, 2.02)
	_roues(.90, -1.3, 1.3, .38, BLANC, 4)

## Buggy de plage à arceaux.
func _buggy(c: Color) -> void:
	_coque([[-1.8,.55,.78,.50,.44], [-.8,.48,.98,.82,.66], [.6,.45,.80,.82,.80], [1.6,.55,1.02,.74,.62]], c)
	for s in [-1, 1]:
		_barre(Vector3(s*.74,.82,-.6), Vector3(s*.62,1.75,-.15), NOIR)
		_barre(Vector3(s*.62,1.75,-.15), Vector3(s*.62,1.75,.95), NOIR)
		_barre(Vector3(s*.62,1.75,.95), Vector3(s*.70,.95,1.55), NOIR)
		_boite(Vector3(.40,.60,.16), Vector3(s*.34,1.02,.55), NOIR, false, Vector3(10,0,0))
		_boite(Vector3(.20,.20,.06), Vector3(s*.30,.76,-1.81), PHARE, true)
		_boite(Vector3(.16,.10,.05), Vector3(s*.50,.90,1.62), FEU, true)
	for z in [-.15, .95]:
		_barre(Vector3(-.62,1.75,z), Vector3(.62,1.75,z), NOIR)
	for x in [-.45, -.15, .15, .45]:
		_boite(Vector3(.18,.14,.08), Vector3(x,1.84,-.15), PHARE, true)
	_roues(.98, -1.2, 1.25, .50, c, 5)

func _limousine(c: Color) -> void:
	_coque([[-3.1,.32,.78,.84,.76], [-2.7,.28,.95,.94,.86], [-1.6,.28,1.05,.94,.88], [2.4,.28,1.08,.94,.88], [3.1,.42,.96,.86,.78]], c)
	_habitacle([[-1.7,1.03,1.05,.86,.82], [-1.0,1.05,1.58,.86,.66], [1.9,1.07,1.58,.86,.66], [2.55,1.06,1.10,.84,.76]], c, c)
	for s in [-1, 1]:
		for z in [-.25, .5, 1.25]:
			_barre(Vector3(s*.865,1.06,z), Vector3(s*.665,1.57,z), c)
		_boite(Vector3(.025,.05,5.4), Vector3(s*.945,.80,0), OR)
	_boite(Vector3(.90,.28,.04), Vector3(0,.62,-3.11), OR)
	_feux(.60, .68, -3.11, .82, 3.11)
	_roues(.88, -2.15, 2.15, .40, OR, 12)

## Citadine ronde à deux places.
func _citadine(c: Color) -> void:
	_coque([[-1.35,.36,.72,.66,.60], [-1.1,.30,.92,.80,.74], [-.55,.30,1.02,.82,.78], [1.05,.30,1.06,.82,.78], [1.35,.40,.98,.70,.66]], c)
	_habitacle([[-.72,1.01,1.03,.76,.72], [-.2,1.03,1.66,.76,.56], [.75,1.04,1.66,.76,.56], [1.22,1.02,1.08,.72,.62]], c, BLANC)
	for s in [-1, 1]:
		_cylindre(.13, .06, Vector3(s*.44,.74,-1.33), PHARE, true)
		_boite(Vector3(.14,.22,.05), Vector3(s*.52,.78,1.36), FEU, true)
		_boite(Vector3(.14,.10,.14), Vector3(s*.86,1.10,-.45), BLANC)
	_boite(Vector3(.60,.08,.04), Vector3(0,.52,-1.36), BLANC)
	_roues(.76, -.88, .90, .32, BLANC, 5)

func _ambulance(c: Color) -> void:
	_coque([[-2.6,.45,1.0,.88,.84], [-2.2,.42,1.25,1.0,.94], [-1.4,.42,1.35,1.02,1.0], [2.5,.42,1.35,1.02,1.0]], c)
	_habitacle([[-1.8,1.33,1.35,.94,.90], [-1.25,1.34,2.10,.96,.84], [-.45,1.34,2.10,.96,.84], [-.43,1.34,2.08,.96,.84]], c, c)
	_coque([[-.45,1.34,2.55,1.05,1.05], [2.5,1.34,2.55,1.05,1.05]], c)
	for s in [-1, 1]:
		_boite(Vector3(.02,.20,4.8), Vector3(s*1.055,1.05,0), FEU)
		_boite(Vector3(.02,.60,.18), Vector3(s*1.065,1.95,1.3), FEU)
		_boite(Vector3(.02,.18,.60), Vector3(s*1.065,1.95,1.3), FEU)
		_texte("AMBULANCE", Vector3(s*1.07,1.62,.2), s*90, .0050, FEU)
		_boite(Vector3(.32,.14,.24), Vector3(s*.45,2.17,-.9), Color(0.1,0.4,1.0), true)
	_texte("AMBULANCE", Vector3(0,1.14,-2.45), 180, .0038, FEU)
	_feux(.66, .86, -2.61, .95, 2.52)
	_roues(.94, -1.75, 1.65, .42, CHROME, 6)

func _police(c: Color) -> void:
	_coque([[-2.3,.36,.80,.82,.74], [-1.9,.30,.96,.92,.86], [-1.0,.30,1.06,.94,.90], [1.4,.30,1.10,.94,.90], [2.3,.42,1.02,.86,.80]], c)
	_habitacle([[-1.1,1.04,1.07,.86,.84], [-.3,1.06,1.60,.87,.66], [.8,1.08,1.60,.87,.66], [1.6,1.08,1.12,.84,.76]], BLANC, BLANC)
	for s in [-1, 1]:
		_boite(Vector3(.02,.40,1.9), Vector3(s*.945,.74,.05), BLANC)
		_texte("POLICE", Vector3(s*.96,.74,.05), s*90, .0062, c)
		_boite(Vector3(.34,.14,.24), Vector3(s*.30,1.69,.2), Color(1.0,0.05,0.05) if s < 0 else Color(0.05,0.3,1.0), true)
	_boite(Vector3(1.6,.10,.14), Vector3(0,.50,-2.36), NOIR)
	_feux(.60, .72, -2.31, .84, 2.31)
	_roues(.88, -1.48, 1.48, .38, CHROME, 6)

## Taxi tricycle à trois roues.
func _tricycle(c: Color) -> void:
	var vert := Color(0.0, 0.45, 0.2)
	_coque([[-1.5,.55,.95,.18,.14], [-.9,.42,1.15,.55,.48], [-.4,.34,.75,.66,.66], [1.45,.34,.95,.72,.72]], c)
	_habitacle([[-.9,1.13,1.15,.48,.44], [-.6,1.13,1.62,.50,.46], [-.55,1.13,1.64,.50,.46], [-.52,1.13,1.15,.50,.46]], c, c)
	for s in [-1, 1]:
		for z in [-.55, .45, 1.38]:
			_barre(Vector3(s*.68,.90,z), Vector3(s*.62,1.80,z), vert)
		_boite(Vector3(.02,.18,1.6), Vector3(s*.735,.62,.6), vert)
		_boite(Vector3(.16,.12,.05), Vector3(s*.55,.70,1.47), FEU, true)
	_boite(Vector3(1.38,.10,2.05), Vector3(0,1.86,.42), vert)
	_boite(Vector3(1.2,.16,.46), Vector3(0,.95,.90), NOIR)
	_boite(Vector3(1.2,.55,.12), Vector3(0,1.25,1.18), NOIR)
	_cylindre(.12, .08, Vector3(0,.82,-1.50), PHARE, true)
	rayon_roue = .34
	var avant := _roue_mesh(.34, .18, CHROME, 5)
	avant.position = Vector3(0, .34, -1.28)
	add_child(avant)
	roues.append(avant)
	_essieu(.72, .95, .34, CHROME, 5)

# ---------- Outils de construction ----------

func _mat(c: Color, lumiere := false) -> StandardMaterial3D:
	var cle := c.to_html() + str(lumiere)
	if not _materiaux.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		if c == VITRE: # vitre qui reflète le ciel
			m.roughness = 0.05
			m.metallic = 0.7
		elif c == CHROME or c == OR:
			m.roughness = 0.2
			m.metallic = 0.9
		elif c == NOIR:
			m.roughness = 0.8
		else: # peinture vernie
			m.roughness = 0.3
			m.metallic = 0.25
			m.clearcoat_enabled = true
		if lumiere:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 0.7
		_materiaux[cle] = m
	return _materiaux[cle]

func _outil(m: Material) -> SurfaceTool:
	if not _outils.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		_outils[m] = st
	return _outils[m]

## Face plane, orientée automatiquement à l'opposé de "centre".
func _face(pts: Array, centre: Vector3, m: Material) -> void:
	var st := _outil(m)
	var milieu := Vector3.ZERO
	for p in pts:
		milieu += p / pts.size()
	for i in range(1, pts.size() - 1):
		var a: Vector3 = pts[0]
		var b: Vector3 = pts[i]
		var d: Vector3 = pts[i + 1]
		var n := (b - a).cross(d - a)
		if n.length_squared() < 1e-10:
			continue
		if n.dot(milieu - centre) > 0: # Godot : face avant = sens horaire
			var t := b
			b = d
			d = t
		for p in [a, b, d]:
			st.add_vertex(p)

func _coupe(s: Array) -> Array:
	return [Vector3(-s[3], s[1], s[0]), Vector3(s[3], s[1], s[0]), Vector3(s[4], s[2], s[0]), Vector3(-s[4], s[2], s[0])]

# Coupe aux angles arrondis (16 points).
func _profil(s: Array) -> Array:
	var h: float = s[2] - s[1]
	var r: float = minf(0.18, minf(h * 0.42, minf(s[3], s[4]) * 0.3))
	r = maxf(r, 0.005)
	var pts := []
	var coins := [[s[3] - r, s[1] + r, -PI / 2.0], [s[4] - r, s[2] - r, 0.0],
		[-(s[4] - r), s[2] - r, PI / 2.0], [-(s[3] - r), s[1] + r, PI]]
	for c in coins:
		for i in 4:
			var a: float = c[2] + i * PI / 6.0
			pts.append(Vector3(c[0] + cos(a) * r, c[1] + sin(a) * r, s[0]))
	return pts

func _coque(coupes: Array, c: Color) -> void:
	var m := _mat(c)
	for i in coupes.size() - 1:
		var a := _profil(coupes[i])
		var b := _profil(coupes[i + 1])
		var n := a.size()
		var centre := Vector3.ZERO
		for p in a + b:
			centre += p / (n * 2.0)
		_outil(m).set_smooth_group(0) # flancs lissés
		for k in n:
			_face([a[k], a[(k+1)%n], b[(k+1)%n], b[k]], centre, m)
		_outil(m).set_smooth_group(-1)
		if i == 0:
			_face(a, centre, m)
		if i == coupes.size() - 2:
			_face(b, centre, m)

## Partie vitrée avec toit et montants.
func _habitacle(coupes: Array, peinture: Color, toit = null) -> void:
	_coque(coupes, VITRE)
	var couleur_toit: Color = toit if toit != null else peinture
	for i in range(1, coupes.size() - 2):
		var a: Array = coupes[i]
		var b: Array = coupes[i + 1]
		_coque([[a[0], a[2]-.02, a[2]+.05, a[4]+.02, a[4]], [b[0], b[2]-.02, b[2]+.05, b[4]+.02, b[4]]], couleur_toit)
	for i in coupes.size() - 1:
		var a := _coupe(coupes[i])
		var b := _coupe(coupes[i + 1])
		for k in [2, 3]:
			var dedans := Vector3(-signf(a[k].x) * .045, -.04, 0)
			_barre(a[k] + dedans, b[k] + dedans, couleur_toit)
	for i in range(1, coupes.size() - 1):
		var a := _coupe(coupes[i])
		var bas := Vector3(-.04, .03, 0)
		var hautp := Vector3(-.045, -.04, 0)
		var mir := Vector3(-1, 1, 1)
		_barre(a[1] + bas, a[2] + hautp, peinture)
		_barre(a[0] + bas * mir, a[3] + hautp * mir, peinture)

func _barre(a: Vector3, b: Vector3, c: Color) -> void:
	var d := b - a
	var z := d.normalized()
	var x := Vector3.UP.cross(z)
	x = Vector3.RIGHT if x.length() < .01 else x.normalized()
	_pave(Transform3D(Basis(x, z.cross(x), z), (a + b) / 2), Vector3(.06, .06, d.length()), _mat(c))

func _pave(t: Transform3D, taille: Vector3, m: Material) -> void:
	var h := taille / 2
	for axe in 3:
		for s in [-1, 1]:
			var pts := []
			for coin in [[-1,-1], [1,-1], [1,1], [-1,1]]:
				var p := Vector3.ZERO
				p[axe] = s * h[axe]
				p[(axe+1)%3] = coin[0] * h[(axe+1)%3]
				p[(axe+2)%3] = coin[1] * h[(axe+2)%3]
				pts.append(t * p)
			_face(pts, t.origin, m)

func _boite(taille: Vector3, pos: Vector3, c: Color, lumiere := false, rot := Vector3.ZERO) -> void:
	_pave(Transform3D(Basis.from_euler(rot * PI / 180.0), pos), taille, _mat(c, lumiere))

## Disque épais dont l'axe suit Z (phares ronds).
func _cylindre(r: float, ep: float, pos: Vector3, c: Color, lumiere := false) -> void:
	var m := _mat(c, lumiere)
	var devant := []
	var derriere := []
	for i in 12:
		var v := Vector3(cos(i*TAU/12), sin(i*TAU/12), 0) * r
		devant.append(pos + v - Vector3(0,0,ep/2))
		derriere.append(pos + v + Vector3(0,0,ep/2))
	_face(devant, pos, m)
	_face(derriere, pos, m)
	for i in 12:
		var j := (i+1) % 12
		_face([devant[i], devant[j], derriere[j], derriere[i]], pos, m)

func _valider(parent: Node3D) -> void:
	if _outils.is_empty():
		return
	var mesh := ArrayMesh.new()
	for m in _outils:
		var st: SurfaceTool = _outils[m]
		st.generate_normals()
		st.set_material(m)
		st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)
	_outils.clear()

## Roue d'axe X, centrée sur son origine.
func _roue_mesh(r: float, larg: float, jante: Color, rayons: int) -> Node3D:
	var n := Node3D.new()
	var en_cours := _outils
	_outils = {}
	var pneu := _mat(NOIR)
	var mj := _mat(jante)
	for part in [[r, larg, pneu], [r*.68, larg+.02, mj], [r*.54, larg+.03, pneu]]:
		var g := []
		var d := []
		for i in 24:
			var a: float = i * TAU / 24
			var v: Vector3 = Vector3(0, sin(a), cos(a)) * part[0]
			g.append(v - Vector3(part[1]/2, 0, 0))
			d.append(v + Vector3(part[1]/2, 0, 0))
		_face(g, Vector3.ZERO, part[2])
		_face(d, Vector3.ZERO, part[2])
		for i in 24:
			var j := (i+1) % 24
			_face([g[i], g[j], d[j], d[i]], Vector3.ZERO, part[2])
	for i in rayons:
		_pave(Transform3D(Basis(Vector3.RIGHT, i*TAU/rayons), Vector3.ZERO), Vector3(larg+.05, r*1.22, r*.09), mj)
	_pave(Transform3D(Basis(Vector3.RIGHT, PI/4), Vector3.ZERO), Vector3(larg+.08, r*.22, r*.22), mj)
	_valider(n)
	_outils = en_cours
	return n

func _roues(x: float, z_av: float, z_ar: float, r: float, jante: Color, rayons: int) -> void:
	rayon_roue = r
	for z in [z_av, z_ar]:
		_essieu(x, z, r, jante, rayons)

func _essieu(x: float, z: float, r: float, jante: Color, rayons: int) -> void:
		for s in [-1, 1]:
			# passage de roue sombre
			var fond := []
			for i in 9:
				var a := i * PI / 8
				fond.append(Vector3(s*(x+.085), r + sin(a)*r*1.18, z + cos(a)*r*1.18))
			_face(fond, Vector3(0, r, z), _mat(NOIR))
			var roue := _roue_mesh(r, .28, jante, rayons)
			roue.position = Vector3(s*x, r, z)
			add_child(roue)
			roues.append(roue)

func _texte(t: String, pos: Vector3, angle: float, taille: float, couleur := NOIR) -> void:
	var l := Label3D.new()
	l.text = t
	l.pixel_size = taille
	l.font_size = 40
	l.outline_size = 0
	l.modulate = couleur
	l.double_sided = false
	l.position = pos
	l.rotation_degrees.y = angle
	add_child(l)

func _ajouter_collision() -> void:
	var boite := AABB()
	var premier := true
	for n in get_children():
		if n is MeshInstance3D:
			var a: AABB = n.transform * n.get_aabb()
			boite = a if premier else boite.merge(a)
			premier = false
	if premier:
		return
	boite = boite.expand(Vector3(boite.position.x, 0, boite.position.z))
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = boite.size
	forme.shape = f
	forme.position = boite.get_center()
	corps.add_child(forme)
	add_child(corps)
