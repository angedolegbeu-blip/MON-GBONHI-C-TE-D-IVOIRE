extends Node3D

const Vehicule = preload("res://scripts/vehicule.gd")

const DEMO_CAMERA := false
const WITH_ENVIRONMENT := false
const SEED := 2026

const BRIDGE_Y := 8.0
const FLAT_HALF := 110.0
const RAMP_END := 170.0
const DECK_W := 16.0
const BRIDGE_Z := 120.0 # le pont relie les deux routes coupées par la lagune

# x1, z1, x2, z2, largeur
const ROADS := [
	[-300.0, -120.0, -60.0, -120.0, 12.0],
	[60.0, -120.0, 300.0, -120.0, 12.0],
	[-300.0, 120.0, -60.0, 120.0, 12.0],
	[60.0, 120.0, 300.0, 120.0, 12.0],
	[-200.0, -300.0, -200.0, 300.0, 12.0],
	[200.0, -300.0, 200.0, 300.0, 12.0],
	[-300.0, 0.0, -170.0, 0.0, 16.0],
	[170.0, 0.0, 300.0, 0.0, 16.0],
	[-100.0, -300.0, -100.0, 300.0, 12.0],
	[100.0, -300.0, 100.0, 300.0, 12.0],
]

# Routes dessinées. ROADS ci-dessus reste le plan des immeubles : ne pas le changer.
const ROUTES := [
	[-300.0, -120.0, -60.0, -120.0, 12.0],
	[60.0, -120.0, 300.0, -120.0, 12.0],
	[-300.0, 120.0, -170.0, 120.0, 16.0],
	[170.0, 120.0, 300.0, 120.0, 16.0],
	[-200.0, -300.0, -200.0, 300.0, 12.0],
	[200.0, -300.0, 200.0, 300.0, 12.0],
	[-300.0, 0.0, -100.0, 0.0, 16.0],
	[100.0, 0.0, 300.0, 0.0, 16.0],
	[-100.0, -300.0, -100.0, 300.0, 12.0],
	[100.0, -300.0, 100.0, 300.0, 12.0],
]

# couleur du mur, couleur des vitres
const PALETTE := [
	[Color(0.92, 0.9, 0.85), Color(0.15, 0.25, 0.35)],
	[Color(0.85, 0.85, 0.88), Color(0.1, 0.18, 0.28)],
	[Color(0.9, 0.55, 0.3), Color(0.15, 0.15, 0.2)],
	[Color(0.95, 0.95, 0.95), Color(0.12, 0.3, 0.4)],
	[Color(0.3, 0.45, 0.55), Color(0.65, 0.8, 0.9)],
	[Color(0.7, 0.62, 0.5), Color(0.2, 0.2, 0.22)],
]

const BUILDING_SHADER := """
shader_type spatial;
uniform vec4 wall_color : source_color = vec4(0.85, 0.82, 0.75, 1.0);
uniform vec4 glass_color : source_color = vec4(0.12, 0.2, 0.3, 1.0);
uniform float nuit = 0.0;
varying vec3 v_pos;
varying vec3 v_nrm;
void vertex() {
	v_pos = VERTEX;
	v_nrm = NORMAL;
}
void fragment() {
	vec3 col = wall_color.rgb;
	float win = 0.0;
	float allume = 0.0;
	if (abs(v_nrm.y) < 0.5) {
		float u = abs(v_nrm.x) > 0.5 ? v_pos.z : v_pos.x;
		vec2 f = fract(vec2(u / 3.2, v_pos.y / 3.6));
		win = step(0.18, f.x) * step(f.x, 0.82) * step(0.28, f.y) * step(f.y, 0.78);
		col = mix(wall_color.rgb, glass_color.rgb, win);
		// la nuit, une partie des fenêtres s'allume
		vec2 case_f = floor(vec2(u / 3.2, v_pos.y / 3.6));
		allume = win * step(0.55, fract(sin(dot(case_f, vec2(12.9898, 78.233))) * 43758.5453));
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.06, win);
	METALLIC = win * 0.75;
	EMISSION = glass_color.rgb * win * 0.06 * (1.0 - nuit) + vec3(1.0, 0.72, 0.36) * allume * nuit * 1.3;
}
"""


class AutoCar extends Node3D:
	const BRIDGE_Y := 8.0
	const FLAT_HALF := 110.0
	const RAMP_END := 170.0
	var path: Array = []
	var idx := 1
	var top_speed := 12.0
	var cur_speed := 0.0
	var on_bridge := false
	var lidar: Node3D
	var peers: Array = []

	static func ground_h(x: float) -> float:
		var ax := absf(x)
		if ax <= FLAT_HALF:
			return BRIDGE_Y
		if ax >= RAMP_END:
			return 0.08
		return lerpf(BRIDGE_Y, 0.08, (ax - FLAT_HALF) / (RAMP_END - FLAT_HALF))

	func _process(delta: float) -> void:
		if path.is_empty():
			return
		var tgt: Vector3 = path[idx]
		var p2 := Vector2(position.x, position.z)
		var to := Vector2(tgt.x, tgt.z) - p2
		if to.length() < 2.0:
			idx = (idx + 1) % path.size()
			return
		var dir := to.normalized()
		var want := top_speed
		for c in peers:
			if c == self:
				continue
			var rel := Vector2(c.position.x, c.position.z) - p2
			var ahead := rel.dot(dir)
			if ahead > 0.0 and ahead < 11.0 and absf(rel.x * dir.y - rel.y * dir.x) < 2.4:
				want = 0.0
				break
		cur_speed = move_toward(cur_speed, want, 18.0 * delta)
		position.x += dir.x * cur_speed * delta
		position.z += dir.y * cur_speed * delta
		var slope := 0.0
		if on_bridge:
			position.y = ground_h(position.x)
			slope = ground_h(position.x + dir.x) - ground_h(position.x)
		else:
			position.y = 0.08
		var dir3 := Vector3(dir.x, slope, dir.y).normalized()
		var tb := Basis.looking_at(dir3, Vector3.UP)
		basis = Basis(Quaternion(basis).slerp(Quaternion(tb), clampf(7.0 * delta, 0.0, 1.0)))
		if lidar:
			lidar.rotate_y(9.0 * delta)


var _rng := RandomNumberGenerator.new()
var _bmats: Array[ShaderMaterial] = []
var _road_mat: StandardMaterial3D
var _line_mat: StandardMaterial3D
var _white_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _tire_mat: StandardMaterial3D
var _light_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _lidar_mat: StandardMaterial3D
var _teal_mat: StandardMaterial3D
var _cars: Array = []
var _placed: Array = []
var _cam: Camera3D
var _cam_angle := 0.0


func _ready() -> void:
	_rng.seed = SEED
	_road_mat = _mat(Color(0.14, 0.14, 0.15), 0.95)
	_line_mat = _mat(Color(0.95, 0.85, 0.3))
	_white_mat = _mat(Color(0.93, 0.93, 0.92), 0.6)
	_glass_mat = _mat(Color(0.05, 0.07, 0.1), 0.1, 0.5)
	_tire_mat = _mat(Color(0.03, 0.03, 0.03))
	_light_mat = _emit(Color(1.0, 0.95, 0.7))
	_tail_mat = _emit(Color(1.0, 0.1, 0.1))
	_lidar_mat = _mat(Color(0.1, 0.1, 0.12))
	_teal_mat = _emit(Color(0.0, 1.0, 0.9))
	if WITH_ENVIRONMENT:
		_setup_environment()
	_build_ground()
	_build_roads()
	_build_bridge()
	_build_buildings()
	_spawn_cars()
	if DEMO_CAMERA:
		_cam = Camera3D.new()
		_cam.near = 0.5
		_cam.far = 3000.0
		_cam.fov = 65.0
		add_child(_cam)
		_cam.current = true


func _process(delta: float) -> void:
	if _cam:
		_cam_angle += delta * 0.07
		_cam.position = Vector3(cos(_cam_angle) * 300.0, 150.0, sin(_cam_angle) * 300.0)
		_cam.look_at(Vector3(0.0, 20.0, 0.0))


func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _emit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.0
	return m


func _box(pos: Vector3, size: Vector3, mat: Material, collide := true, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	var p: Node = parent if parent else self
	p.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.4, 0.5, 0.4)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = false
	add_child(sun)


func _build_ground() -> void:
	var grass := _mat(Color(0.28, 0.5, 0.22))
	_box(Vector3(-775.0, -1.0, 0.0), Vector3(1450.0, 2.0, 3000.0), grass)
	_box(Vector3(775.0, -1.0, 0.0), Vector3(1450.0, 2.0, 3000.0), grass)
	_box(Vector3(0.0, -5.0, 0.0), Vector3(100.0, 2.0, 3000.0), _mat(Color(0.2, 0.18, 0.15)))
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(100.0, 3000.0)
	water.mesh = pm
	water.material_override = _mat(Color(0.08, 0.33, 0.45), 0.1, 0.3)
	water.position = Vector3(0.0, -1.2, 0.0)
	add_child(water)


func _build_roads() -> void:
	for r in ROUTES:
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		var w: float = r[4]
		var length := a.distance_to(b)
		var mid := (a + b) / 2.0
		var horizontal := absf(b.y - a.y) < 0.01
		var top := 0.06 if horizontal else 0.10
		var size := Vector3(length, 0.2, w) if horizontal else Vector3(w, 0.2, length)
		_box(Vector3(mid.x, top - 0.1, mid.y), size, _road_mat)
		var lsize := Vector3(length, 0.02, 0.3) if horizontal else Vector3(0.3, 0.02, length)
		_box(Vector3(mid.x, top + 0.01, mid.y), lsize, _line_mat, false)


func _build_bridge() -> void:
	var pont := Node3D.new()
	pont.name = "Pont"
	pont.position.z = BRIDGE_Z
	add_child(pont)
	var beton := _mat(Color(0.86, 0.85, 0.8), 0.8)
	var ombre := _mat(Color(0.6, 0.6, 0.58))
	var ramp_x := RAMP_END - FLAT_HALF
	# tablier, bordures claires et garde-corps
	_box(Vector3(0.0, BRIDGE_Y - 0.6, 0.0), Vector3(FLAT_HALF * 2.0, 1.2, DECK_W), _road_mat, true, pont)
	_box(Vector3(0.0, BRIDGE_Y + 0.02, 0.0), Vector3(FLAT_HALF * 2.0, 0.04, 0.3), _line_mat, false, pont)
	for sz in [-1.0, 1.0]:
		_box(Vector3(0.0, BRIDGE_Y - 0.6, sz * (DECK_W / 2.0 + 0.2)), Vector3(FLAT_HALF * 2.0, 1.5, 0.4), beton, false, pont)
		_box(Vector3(0.0, BRIDGE_Y + 0.4, sz * (DECK_W / 2.0 - 0.25)), Vector3(FLAT_HALF * 2.0, 0.8, 0.5), beton, true, pont)
	# rampes d'accès avec rambardes
	var ang := atan2(BRIDGE_Y, ramp_x)
	var rlen := sqrt(ramp_x * ramp_x + BRIDGE_Y * BRIDGE_Y)
	for s in [-1.0, 1.0]:
		var rot: float = -s * ang
		var up := Vector3(-sin(rot), cos(rot), 0.0)
		var top_center := Vector3(s * (FLAT_HALF + ramp_x / 2.0), BRIDGE_Y / 2.0, 0.0)
		var ramp := _box(top_center - up * 0.6, Vector3(rlen, 1.2, DECK_W), _road_mat, true, pont)
		ramp.rotation.z = rot
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.0, 1.0, sz * (DECK_W / 2.0 - 0.25)), Vector3(rlen, 0.8, 0.5), beton, true, ramp)
		var fill := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(ramp_x, BRIDGE_Y, DECK_W - 0.4)
		prism.left_to_right = 0.0 if s > 0.0 else 1.0
		fill.mesh = prism
		fill.material_override = ombre
		fill.position = Vector3(top_center.x, BRIDGE_Y / 2.0 - 0.7, 0.0)
		pont.add_child(fill)
	# piles rondes
	for sx in [-85.0, -55.0, 55.0, 85.0]:
		for sz in [-4.5, 4.5]:
			var pile := MeshInstance3D.new()
			var forme := CylinderMesh.new()
			forme.top_radius = 1.4
			forme.bottom_radius = 1.4
			forme.height = BRIDGE_Y + 3.0
			forme.radial_segments = 10
			forme.rings = 0
			pile.mesh = forme
			pile.material_override = beton
			pile.position = Vector3(sx, (BRIDGE_Y - 1.2) / 2.0 - 2.0, sz)
			pont.add_child(pile)
	# pylône en A : deux jambes autour de la route, puis un mât unique
	var pied := 17.0      # écartement des jambes au niveau de l'eau
	var jonction := 36.0
	for sz in [-1.0, 1.0]:
		var bas := Vector3(0.0, -5.0, sz * pied)
		var haut := Vector3(0.0, jonction, sz * 1.4)
		var axe := haut - bas
		var jambe := _box((bas + haut) / 2.0, Vector3(5.0, axe.length(), 3.2), beton, true, pont)
		jambe.rotation.x = atan2(axe.z, axe.y)
	_box(Vector3(0.0, jonction, 0.0), Vector3(5.0, 6.0, 5.6), beton, false, pont)
	_box(Vector3(0.0, 54.0, 0.0), Vector3(4.6, 32.0, 4.0), beton, false, pont)
	_box(Vector3(0.0, 76.0, 0.0), Vector3(4.0, 12.0, 3.2), beton, false, pont)
	for i in 6:
		_box(Vector3(0.0, 66.0 + i * 2.6, 0.0), Vector3(4.2, 1.0, 3.4), _glass_mat, false, pont)
	_box(Vector3(0.0, -3.0, 0.0), Vector3(9.0, 3.0, 40.0), ombre, false, pont)
	# haubans en éventail, des deux côtés du mât
	var cable_mat := _mat(Color(0.97, 0.96, 0.9), 0.5)
	for side in [-1.0, 1.0]:
		for i in 11:
			var ax: float = side * (12.0 + i * 9.0)
			var top := Vector3(side * 2.0, 56.0 + i * 2.4, 0.0)
			for az in [-7.6, 7.6]:
				_cable(top, Vector3(ax, BRIDGE_Y + 0.5, az), cable_mat, pont)
	# lampadaires
	for i in 7:
		var x := -90.0 + i * 30.0
		for sz in [-1.0, 1.0]:
			_box(Vector3(x + 4.0, BRIDGE_Y + 3.5, sz * (DECK_W / 2.0 - 0.3)), Vector3(0.18, 7.0, 0.18), _tire_mat, false, pont)
			_box(Vector3(x + 4.0, BRIDGE_Y + 7.0, sz * (DECK_W / 2.0 - 1.1)), Vector3(0.5, 0.2, 1.6), _tire_mat, false, pont)
			_box(Vector3(x + 4.0, BRIDGE_Y + 6.85, sz * (DECK_W / 2.0 - 1.7)), Vector3(0.4, 0.12, 0.5), _light_mat, false, pont)


func _cable(a: Vector3, b: Vector3, mat: Material, parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	cm.rings = 0
	mi.mesh = cm
	mi.material_override = mat
	var y := (b - a).normalized()
	var helper := Vector3.UP if absf(y.y) < 0.99 else Vector3.RIGHT
	var x := helper.cross(y).normalized()
	var z := x.cross(y).normalized()
	mi.basis = Basis(x, y, z)
	mi.position = (a + b) / 2.0
	parent.add_child(mi)


func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _is_free(px: float, pz: float, w: float, d: float) -> bool:
	if absf(px) - w * 0.5 < 56.0:
		return false
	if absf(px) < 180.0 + w * 0.5 and absf(pz) - d * 0.5 < 14.0:
		return false
	if px + w * 0.5 > 110.0 and px - w * 0.5 < 190.0 and pz + d * 0.5 > 16.0 and pz - d * 0.5 < 110.0:
		return false
	var p := Vector2(px, pz)
	for r in ROADS:
		var dist := _dist_seg(p, Vector2(r[0], r[1]), Vector2(r[2], r[3]))
		var rw: float = r[4]
		if dist < rw * 0.5 + maxf(w, d) * 0.71 + 4.0:
			return false
	for q in _placed:
		if absf(px - q[0]) < (w + q[2]) * 0.5 + 4.0 and absf(pz - q[1]) < (d + q[3]) * 0.5 + 4.0:
			return false
	return true


func _build_buildings() -> void:
	var shader := Shader.new()
	shader.code = BUILDING_SHADER
	for pal in PALETTE:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("wall_color", pal[0])
		m.set_shader_parameter("glass_color", pal[1])
		_bmats.append(m)
	var count := 0
	var tries := 0
	while count < 95 and tries < 4000:
		tries += 1
		var w := _rng.randf_range(14.0, 30.0)
		var d := _rng.randf_range(14.0, 30.0)
		var px := _rng.randf_range(-290.0, 290.0)
		var pz := _rng.randf_range(-290.0, 290.0)
		if not _is_free(px, pz, w, d):
			continue
		var roll := _rng.randf()
		var h := 0.0
		if roll < 0.65:
			h = _rng.randf_range(12.0, 34.0)
		elif roll < 0.93:
			h = _rng.randf_range(34.0, 70.0)
		else:
			h = _rng.randf_range(70.0, 115.0)
		var mat: Material = _bmats[_rng.randi() % _bmats.size()]
		_box(Vector3(px, h / 2.0, pz), Vector3(w, h, d), mat)
		if h > 34.0 and _rng.randf() < 0.6:
			var h2 := h * 0.3
			_box(Vector3(px, h + h2 / 2.0, pz), Vector3(w * 0.62, h2, d * 0.62), mat)
		_placed.append([px, pz, w, d])
		count += 1


# Modèles utilisés pour la circulation (voir vehicule.gd).
const MODELES := ["taxi", "gros_4x4", "sportive", "berline_futur", "coupe_luxe", "gbaka", "supercar", "tout_terrain", "minicar", "taxi"]

var _modeles := {} # un seul maillage par modèle, partagé entre les voitures


func _make_car(type: String) -> AutoCar:
	var car := AutoCar.new()
	if not _modeles.has(type):
		_modeles[type] = _fusionner(Vehicule.creer(type, null, false))
	var copie: Node3D = _modeles[type].duplicate()
	car.add_child(copie)
	return car


# Réunit carrosserie et roues en un seul maillage : beaucoup plus léger pour le téléphone.
func _fusionner(source: Node3D) -> Node3D:
	var outils := {}
	var resultat := Node3D.new()
	_ajouter_maillages(source, Transform3D.IDENTITY, outils, resultat)
	var maillage := ArrayMesh.new()
	for materiau in outils:
		outils[materiau].set_material(materiau)
		outils[materiau].commit(maillage)
	var instance := MeshInstance3D.new()
	instance.mesh = maillage
	instance.visibility_range_end = 220.0
	resultat.add_child(instance)
	source.free()
	return resultat


func _ajouter_maillages(noeud: Node3D, place: Transform3D, outils: Dictionary, resultat: Node3D) -> void:
	for enfant in noeud.get_children():
		var t: Transform3D = place * enfant.transform
		if enfant is MeshInstance3D:
			for i in enfant.mesh.get_surface_count():
				var materiau: Material = enfant.mesh.surface_get_material(i)
				if not outils.has(materiau):
					outils[materiau] = SurfaceTool.new()
				outils[materiau].append_from(enfant.mesh, i, t)
		elif enfant is Label3D:
			var texte: Label3D = enfant.duplicate()
			texte.transform = t
			texte.visibility_range_end = 60.0
			resultat.add_child(texte)
		else:
			_ajouter_maillages(enfant, t, outils, resultat)


func _spawn_cars() -> void:
	var lines: Array = [[Vector2(-292.0, BRIDGE_Z), Vector2(292.0, BRIDGE_Z), true, 7]]
	for i in ROUTES.size():
		if i == 2 or i == 3:
			continue
		var r = ROUTES[i]
		var ra := Vector2(r[0], r[1])
		var rb := Vector2(r[2], r[3])
		var rd := (rb - ra).normalized()
		var n := 2 if ra.distance_to(rb) < 300.0 else 3
		lines.append([ra + rd * 10.0, rb - rd * 10.0, false, n])
	for ln in lines:
		var a: Vector2 = ln[0]
		var b: Vector2 = ln[1]
		var n: int = ln[3]
		var d := (b - a).normalized()
		var right := Vector2(-d.y, d.x)
		var path := [
			Vector3(a.x + right.x * 3.0, 0.0, a.y + right.y * 3.0),
			Vector3(b.x + right.x * 3.0, 0.0, b.y + right.y * 3.0),
			Vector3(b.x - right.x * 3.0, 0.0, b.y - right.y * 3.0),
			Vector3(a.x - right.x * 3.0, 0.0, a.y - right.y * 3.0),
		]
		for k in n:
			var car := _make_car(MODELES[_rng.randi() % MODELES.size()])
			car.path = path
			car.on_bridge = ln[2]
			car.peers = _cars
			car.top_speed = _rng.randf_range(9.0, 15.0)
			var t := (float(k) + _rng.randf() * 0.5) / float(n)
			var start: Vector3
			if k % 2 == 0:
				car.idx = 1
				start = path[0].lerp(path[1], t)
			else:
				car.idx = 3
				start = path[2].lerp(path[3], t)
			car.position = start
			var head: Vector3 = path[car.idx] - start
			head.y = 0.0
			car.basis = Basis.looking_at(head.normalized(), Vector3.UP)
			add_child(car)
			_cars.append(car)
