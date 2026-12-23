extends Node3D
## Voitures low-poly pour Mon Gbonhi (Godot 4.3). L'avant regarde vers -Z, unités en mètres.
##   const Vehicule = preload("res://scripts/vehicule.gd")
##   var v = Vehicule.creer("taxi")
##   v.position = Vector3(4, 0, -10)
##   add_child(v)

const TYPES := ["berline_futur", "coupe_luxe", "supercar", "sportive", "gros_4x4", "tout_terrain", "taxi", "gbaka", "car_vip", "minicar"]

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

# ---------- Outils de construction ----------

func _mat(c: Color, lumiere := false) -> StandardMaterial3D:
	var cle := c.to_html() + str(lumiere)
	if not _materiaux.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.35
		m.metallic = 0.15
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

func _coque(coupes: Array, c: Color) -> void:
	var m := _mat(c)
	for i in coupes.size() - 1:
		var a := _coupe(coupes[i])
		var b := _coupe(coupes[i + 1])
		var centre := Vector3.ZERO
		for p in a + b:
			centre += p / 8.0
		for k in 4:
			_face([a[k], a[(k+1)%4], b[(k+1)%4], b[k]], centre, m)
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
			_barre(a[k], b[k], couleur_toit)
	for i in range(1, coupes.size() - 1):
		var a := _coupe(coupes[i])
		_barre(a[1], a[2], peinture)
		_barre(a[0], a[3], peinture)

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
		for i in 16:
			var a: float = i * TAU / 16
			var v: Vector3 = Vector3(0, sin(a), cos(a)) * part[0]
			g.append(v - Vector3(part[1]/2, 0, 0))
			d.append(v + Vector3(part[1]/2, 0, 0))
		_face(g, Vector3.ZERO, part[2])
		_face(d, Vector3.ZERO, part[2])
		for i in 16:
			var j := (i+1) % 16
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
