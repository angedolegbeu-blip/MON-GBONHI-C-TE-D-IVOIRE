extends Node3D
## Deux villes (ouest / est) séparées par la lagune et le pont, avec leurs quartiers.
## S'ajoute par-dessus city.gd sans le modifier.

const City = preload("res://scripts/city.gd")
const SHORE := 58.0
const CITY_NAMES := ["VILLE OUEST", "VILLE EST"]

# Zones à ne jamais toucher : départ, Yopougon, écran, stade.
const RESERVED := [
	[-78.0, 78.0, -78.0, 78.0],
	[100.0, 200.0, 8.0, 118.0],
	[210.0, 265.0, -48.0, 14.0],
	[320.0, 430.0, -70.0, 70.0],
]

const YARD := [112.0, 188.0, -112.0, -8.0]

# couleur du mur, couleur des vitres (s'ajoutent aux 6 de la ville : numéros 6 à 9)
const EXTRA_PAL := [
	[Color(0.96, 0.8, 0.25), Color(0.2, 0.2, 0.25)],
	[Color(0.25, 0.55, 0.8), Color(0.9, 0.95, 1.0)],
	[Color(0.35, 0.65, 0.4), Color(0.15, 0.2, 0.2)],
	[Color(0.9, 0.45, 0.4), Color(0.2, 0.15, 0.15)],
]

const STYLES := {
	"affaires": {"keep": true, "n": 8, "w": [18.0, 28.0], "h": [60.0, 130.0], "pal": [1, 3, 4], "roof": false, "trees": 14, "stalls": 0, "containers": 0, "cranes": false, "gap": 10.0, "label": Color(0.6, 0.85, 1.0), "label_y": 150.0},
	"marche": {"keep": false, "n": 36, "w": [10.0, 18.0], "h": [8.0, 16.0], "pal": [2, 5, 6, 7, 9], "roof": false, "trees": 8, "stalls": 80, "containers": 0, "cranes": false, "gap": 5.0, "label": Color(1.0, 0.7, 0.3), "label_y": 60.0},
	"residentiel": {"keep": false, "n": 30, "w": [10.0, 16.0], "h": [6.0, 10.0], "pal": [0, 3, 5, 8], "roof": true, "trees": 90, "stalls": 0, "containers": 0, "cranes": false, "gap": 12.0, "label": Color(0.6, 1.0, 0.6), "label_y": 50.0},
	"port": {"keep": false, "n": 10, "w": [24.0, 36.0], "h": [10.0, 14.0], "pal": [1, 5], "roof": false, "trees": 4, "stalls": 0, "containers": 70, "cranes": true, "gap": 8.0, "label": Color(1.0, 0.85, 0.4), "label_y": 70.0},
	"commerce": {"keep": true, "n": 10, "w": [14.0, 22.0], "h": [20.0, 40.0], "pal": [6, 7, 2, 9], "roof": false, "trees": 16, "stalls": 0, "containers": 0, "cranes": false, "gap": 8.0, "label": Color(1.0, 0.6, 0.8), "label_y": 80.0},
}

# rect = x min, x max, z min, z max
const QUARTIERS := [
	{"name": "PLATEAU", "sub": "Quartier des affaires", "style": "affaires", "rect": [-300.0, -56.0, -300.0, -120.0]},
	{"name": "ADJAMÉ", "sub": "Grand marché", "style": "marche", "rect": [-300.0, -56.0, -120.0, 120.0]},
	{"name": "COCODY", "sub": "Quartier résidentiel", "style": "residentiel", "rect": [-300.0, -56.0, 120.0, 300.0]},
	{"name": "ZONE 4", "sub": "Commerces et loisirs", "style": "commerce", "rect": [56.0, 300.0, -300.0, -120.0]},
	{"name": "TREICHVILLE", "sub": "Port et vie populaire", "style": "port", "rect": [56.0, 300.0, -120.0, 120.0], "at": [150.0, -60.0]},
	{"name": "MARCORY", "sub": "Quartier résidentiel", "style": "residentiel", "rect": [56.0, 300.0, 120.0, 300.0]},
]

var _city: Node3D
var _rng := RandomNumberGenerator.new()
var _pal: Array = []
var _boxes: Array = []
var _unit: BoxMesh
var _trunk_mesh: CylinderMesh
var _crown_mesh: SphereMesh
var _vc: StandardMaterial3D
var _roof_mat: StandardMaterial3D
var _table_mat: StandardMaterial3D


func _ready() -> void:
	_city = get_parent().get_node_or_null("City")
	if _city == null:
		return
	_rng.seed = 4242
	_unit = BoxMesh.new()
	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.25
	_trunk_mesh.bottom_radius = 0.35
	_trunk_mesh.height = 3.0
	_trunk_mesh.radial_segments = 6
	_trunk_mesh.rings = 0
	_crown_mesh = SphereMesh.new()
	_crown_mesh.radius = 3.0
	_crown_mesh.height = 5.0
	_crown_mesh.radial_segments = 8
	_crown_mesh.rings = 4
	_vc = StandardMaterial3D.new()
	_vc.vertex_color_use_as_albedo = true
	_vc.roughness = 0.9
	_roof_mat = _flat(Color(0.55, 0.22, 0.15))
	_table_mat = _flat(Color(0.35, 0.22, 0.12))
	_prepare_palette()
	_clear_old_buildings()
	_build_pyramid()
	for q in QUARTIERS:
		_build_quartier(q)
	_build_labels()


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _prepare_palette() -> void:
	var base: Array = _city.get("_bmats")
	_pal = base.duplicate()
	var shader: Shader = (base[0] as ShaderMaterial).shader
	for pair in EXTRA_PAL:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("wall_color", pair[0])
		m.set_shader_parameter("glass_color", pair[1])
		_pal.append(m)


func _quartier_at(px: float, pz: float) -> Variant:
	for q in QUARTIERS:
		var r: Array = q["rect"]
		if px >= r[0] and px <= r[1] and pz >= r[2] and pz <= r[3]:
			return q
	return null


func _clear_old_buildings() -> void:
	for c in _city.get_children():
		if not (c is MeshInstance3D and c.mesh is BoxMesh and c.material_override is ShaderMaterial):
			continue
		var s: Vector3 = c.mesh.size
		var q = _quartier_at(c.position.x, c.position.z)
		if q != null and not STYLES[q["style"]]["keep"]:
			c.queue_free()
		else:
			_boxes.append([c.position.x, c.position.z, s.x, s.z, c])


func _free(px: float, pz: float, w: float, d: float, gap: float) -> bool:
	if absf(px) - w * 0.5 < SHORE:
		return false
	if absf(px) < 190.0 + w * 0.5 and absf(pz - 120.0) - d * 0.5 < 14.0:
		return false
	for r in RESERVED:
		if px + w * 0.5 > r[0] and px - w * 0.5 < r[1] and pz + d * 0.5 > r[2] and pz - d * 0.5 < r[3]:
			return false
	for r in City.ROUTES:
		var m: float = float(r[4]) * 0.5 + 3.0
		if px + w * 0.5 > minf(r[0], r[2]) - m and px - w * 0.5 < maxf(r[0], r[2]) + m and pz + d * 0.5 > minf(r[1], r[3]) - m and pz - d * 0.5 < maxf(r[1], r[3]) + m:
			return false
	for q in _boxes:
		if absf(px - q[0]) < (w + q[2]) * 0.5 + gap and absf(pz - q[1]) < (d + q[3]) * 0.5 + gap:
			return false
	return true


func _build_pyramid() -> void:
	var cx := -150.0
	var cz := -210.0
	var keep: Array = []
	for b in _boxes:
		if absf(b[0] - cx) < b[2] * 0.5 + 24.0 and absf(b[1] - cz) < b[3] * 0.5 + 24.0:
			b[4].queue_free()
		else:
			keep.append(b)
	_boxes = keep
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 26.0
	cm.height = 60.0
	cm.radial_segments = 4
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _flat(Color(0.86, 0.83, 0.72))
	mi.position = Vector3(cx, 30.0, cz)
	mi.rotation.y = PI / 4.0
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = cm.create_convex_shape()
	body.add_child(cs)
	mi.add_child(body)
	_boxes.append([cx, cz, 40.0, 40.0])


func _build_quartier(q: Dictionary) -> void:
	var st: Dictionary = STYLES[q["style"]]
	var rect: Array = q["rect"]
	if st["cranes"]:
		_build_cranes()
	if int(st["containers"]) > 0:
		_build_containers(int(st["containers"]))
	if int(st["n"]) > 0:
		_build_buildings(rect, st)
	if int(st["stalls"]) > 0:
		_build_stalls(rect, int(st["stalls"]))
	_scatter_trees(rect, int(st["trees"]))


func _build_buildings(rect: Array, st: Dictionary) -> void:
	var wr: Array = st["w"]
	var hr: Array = st["h"]
	var pal: Array = st["pal"]
	var n: int = st["n"]
	var gap: float = st["gap"]
	var roofs: Array = []
	var count := 0
	var tries := 0
	while count < n and tries < n * 60:
		tries += 1
		var w := _rng.randf_range(wr[0], wr[1])
		var d := _rng.randf_range(wr[0], wr[1])
		var px := _rng.randf_range(rect[0] + w * 0.5, rect[1] - w * 0.5)
		var pz := _rng.randf_range(rect[2] + d * 0.5, rect[3] - d * 0.5)
		if not _free(px, pz, w, d, gap):
			continue
		var h := _rng.randf_range(hr[0], hr[1])
		var mat: Material = _pal[pal[_rng.randi() % pal.size()]]
		_city.call("_box", Vector3(px, h * 0.5, pz), Vector3(w, h, d), mat)
		if st["roof"]:
			roofs.append(Transform3D(Basis.from_scale(Vector3(w + 1.2, 0.8, d + 1.2)), Vector3(px, h + 0.4, pz)))
		_boxes.append([px, pz, w, d])
		count += 1
	_multi(_unit, _roof_mat, roofs, [])


func _build_stalls(rect: Array, count: int) -> void:
	var canopies: Array = []
	var ccols: Array = []
	var tables: Array = []
	var colors := [Color(0.85, 0.15, 0.15), Color(0.15, 0.35, 0.85), Color(0.95, 0.8, 0.15), Color(0.15, 0.6, 0.35), Color(0.95, 0.5, 0.1)]
	var tries := 0
	while canopies.size() < count and tries < count * 40:
		tries += 1
		var px := snappedf(_rng.randf_range(rect[0] + 6.0, rect[1] - 6.0), 7.0)
		var pz := snappedf(_rng.randf_range(rect[2] + 6.0, rect[3] - 6.0), 6.0)
		if not _free(px, pz, 5.0, 4.0, 1.5):
			continue
		_boxes.append([px, pz, 5.0, 4.0])
		canopies.append(Transform3D(Basis.from_scale(Vector3(5.0, 0.2, 4.0)), Vector3(px, 2.6, pz)))
		ccols.append(colors[_rng.randi() % colors.size()])
		tables.append(Transform3D(Basis.from_scale(Vector3(4.2, 1.0, 1.6)), Vector3(px, 0.55, pz)))
		_collider(Vector3(px, 0.55, pz), Vector3(4.2, 1.0, 1.6))
	_multi(_unit, _vc, canopies, ccols)
	_multi(_unit, _table_mat, tables, [])


func _build_containers(count: int) -> void:
	var xf: Array = []
	var cols: Array = []
	var palette := [Color(0.1, 0.3, 0.7), Color(0.75, 0.15, 0.1), Color(0.9, 0.55, 0.1), Color(0.15, 0.5, 0.3), Color(0.55, 0.55, 0.58)]
	var stacks := 0
	var tries := 0
	while stacks < count and tries < count * 40:
		tries += 1
		var px := snappedf(_rng.randf_range(YARD[0] + 7.0, YARD[1] - 7.0), 14.0)
		var pz := snappedf(_rng.randf_range(YARD[2] + 4.0, YARD[3] - 4.0), 6.0)
		if not _free(px, pz, 12.0, 2.4, 0.4):
			continue
		_boxes.append([px, pz, 12.0, 2.4])
		var levels := 1 + _rng.randi() % 3
		var color: Color = palette[_rng.randi() % palette.size()]
		for l in levels:
			xf.append(Transform3D(Basis.from_scale(Vector3(12.0, 2.6, 2.4)), Vector3(px, 1.3 + 2.6 * l, pz)))
			cols.append(color)
		_collider(Vector3(px, 1.3 * levels, pz), Vector3(12.0, 2.6 * levels, 2.4))
		stacks += 1
	_multi(_unit, _vc, xf, cols)


func _build_cranes() -> void:
	var red := _flat(Color(0.85, 0.3, 0.1))
	for cz in [-104.0, -92.0, 88.0, 98.0]:
		_city.call("_box", Vector3(66.0, 14.0, cz - 6.0), Vector3(2.0, 28.0, 2.0), red)
		_city.call("_box", Vector3(66.0, 14.0, cz + 6.0), Vector3(2.0, 28.0, 2.0), red)
		_city.call("_box", Vector3(66.0, 29.0, cz), Vector3(3.0, 3.0, 16.0), red, false)
		_city.call("_box", Vector3(52.0, 30.0, cz), Vector3(32.0, 1.8, 2.0), red, false)
		_boxes.append([66.0, cz, 6.0, 16.0])


func _scatter_trees(rect: Array, count: int) -> void:
	if count <= 0:
		return
	var trunks: Array = []
	var crowns: Array = []
	var tcols: Array = []
	var ccols: Array = []
	var tries := 0
	while trunks.size() < count and tries < count * 15:
		tries += 1
		var px := _rng.randf_range(rect[0] + 5.0, rect[1] - 5.0)
		var pz := _rng.randf_range(rect[2] + 5.0, rect[3] - 5.0)
		if not _free(px, pz, 5.0, 5.0, 1.5):
			continue
		var s := _rng.randf_range(0.8, 1.6)
		trunks.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(px, 1.5 * s, pz)))
		crowns.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(px, 4.8 * s, pz)))
		tcols.append(Color(0.35, 0.22, 0.12))
		_collider(Vector3(px, 1.5 * s, pz), Vector3(0.6 * s, 3.0 * s, 0.6 * s))
		ccols.append(Color(0.15 + _rng.randf() * 0.1, 0.45 + _rng.randf() * 0.25, 0.15))
	_multi(_trunk_mesh, _vc, trunks, tcols)
	_multi(_crown_mesh, _vc, crowns, ccols)


func _multi(mesh: Mesh, mat: Material, xforms: Array, colors: Array) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)


func _collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	add_child(body)


func _build_labels() -> void:
	for q in QUARTIERS:
		var st: Dictionary = STYLES[q["style"]]
		var rect: Array = q["rect"]
		var at: Array = q.get("at", [(rect[0] + rect[1]) * 0.5, (rect[2] + rect[3]) * 0.5])
		_label("%s\n%s" % [q["name"], q["sub"]], Vector3(at[0], st["label_y"], at[1]), st["label"], 0.12)
	_label(CITY_NAMES[0], Vector3(-230.0, 230.0, 0.0), Color(1.0, 1.0, 1.0), 0.3)
	_label(CITY_NAMES[1], Vector3(230.0, 230.0, 0.0), Color(1.0, 1.0, 1.0), 0.3)


func _label(text: String, pos: Vector3, color: Color, pixel: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.pixel_size = pixel
	l.outline_size = 16
	l.modulate = color
	l.no_depth_test = true
	l.position = pos
	add_child(l)
