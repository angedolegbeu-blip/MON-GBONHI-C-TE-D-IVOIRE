extends Node3D
## Quartier festif autour du marché de Yopougon : rues, carrefour avec affiche,
## maisons où l'on peut entrer, grand maquis animé.

const LP = preload("res://scripts/lowpoly.gd")

const ROAD := Color(0.2, 0.2, 0.22)
const WOOD := Color(0.4, 0.24, 0.12)
const WHITE := Color(0.95, 0.94, 0.9)
const BLACK := Color(0.08, 0.08, 0.09)
const ORANGE := Color(0.97, 0.5, 0.0)
const GREEN := Color(0.0, 0.55, 0.35)
const PARTY := [
	Color(1.0, 0.2, 0.3), Color(1.0, 0.75, 0.1), Color(0.1, 0.8, 0.4),
	Color(0.2, 0.5, 1.0), Color(0.8, 0.3, 0.9),
]
const SONGS := [
	["res://assets/mauvais_djo.ogg", "Fior 2 Bior - Mauvais Djo"],
	["res://assets/freestyle_sgl_2.ogg", "La B7 - Freestyle SGL 2"],
	["res://assets/number_one.ogg", "Himra ft. Minz - Number One"],
	["res://assets/abobolais_mignon.ogg", "Bad X55 - Abobolais Mignon"],
]
const WALLS := [
	Color(0.93, 0.88, 0.75), Color(0.85, 0.62, 0.25), Color(0.45, 0.68, 0.82),
	Color(0.55, 0.75, 0.55), Color(0.88, 0.55, 0.42),
]

var player: CharacterBody3D
var _houses: Array[Rect2] = []
var _dancers: Array[Node3D] = []
var _tiles: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _time := 0.0
var _beat := -1
var _playlist: Array = []
var _song := 0
var _speaker: AudioStreamPlayer3D
var _title: Label3D


func _ready() -> void:
	_build_streets()
	_build_billboard(Vector3(120, 0, 70))
	var i := 0
	for z in [28.0, 42.0, 56.0, 86.0, 100.0]:
		_build_house(Vector3(111, 0, z), 1.0, WALLS[i % WALLS.size()])
		_build_house(Vector3(181, 0, z), -1.0, WALLS[(i + 2) % WALLS.size()])
		i += 1
	_build_maquis(Vector3(150, 0, 90))
	_limit_draw_distance(self)


func _process(delta: float) -> void:
	_time += delta
	# Caméra rapprochée quand le joueur est dans une maison.
	if player != null and player._arm != null:
		var p := Vector2(player.position.x, player.position.z)
		var inside := false
		for r in _houses:
			if r.has_point(p):
				inside = true
				break
		player._arm.spring_length = move_toward(player._arm.spring_length, 2.8 if inside else 6.0, 12.0 * delta)
	for k in _dancers.size():
		var d := _dancers[k]
		d.position.y = float(d.get_meta("base")) + absf(sin(_time * 6.0 + k)) * 0.18
		d.rotation.y = sin(_time * 1.5 + k * 1.7) * 1.2
	var beat := int(_time * 2.0)
	if beat != _beat:
		_beat = beat
		for k in _tiles.size():
			_tiles[k].material_override = _glow(PARTY[(k + beat) % PARTY.size()])
		for k in _lights.size():
			_lights[k].light_color = PARTY[(k * 2 + beat) % PARTY.size()]


var _glows := {}


func _glow(color: Color) -> StandardMaterial3D:
	if not _glows.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glows[color] = m
	return _glows[color]


func _add(size: Vector3, color: Color, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := LP.box(size, color, pos)
	(parent if parent else self).add_child(mi)
	return mi


## Boîte visible et solide.
func _solid(size: Vector3, color: Color, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	body.add_child(LP.box(size, color))
	LP.add_box_collider(body, size)


func _text(value: String, pos: Vector3, size: int, color: Color, yaw: float) -> void:
	var l := Label3D.new()
	l.text = value
	l.font_size = size
	l.outline_size = 16
	l.pixel_size = 0.01
	l.modulate = color
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	add_child(l)


func _build_streets() -> void:
	_add(Vector3(84, 0.04, 6), ROAD, Vector3(150, 0.05, 70))
	_add(Vector3(6, 0.04, 94), ROAD, Vector3(120, 0.06, 61))
	for x in range(130, 190, 6):
		_add(Vector3(2.5, 0.02, 0.2), WHITE, Vector3(x, 0.08, 70))
	for z in range(18, 64, 6):
		_add(Vector3(0.2, 0.02, 2.5), WHITE, Vector3(120, 0.09, z))


## Affiche « BIENVENUE / YOPOUGON » au milieu du carrefour, lisible des deux côtés.
func _build_billboard(c: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = c
	add_child(body)
	body.add_child(LP.cylinder(2.2, 2.4, 0.3, WHITE, Vector3(0, 0.15, 0), 12))
	LP.add_cylinder_collider(body, 2.2, 0.6, Vector3(0, 0.15, 0))
	var yaw := -3.0 * PI / 4.0
	var pivot := Node3D.new()
	pivot.position = c
	pivot.rotation.y = yaw
	add_child(pivot)
	for x in [-1.6, 1.6]:
		_add(Vector3(0.25, 4.0, 0.25), BLACK, Vector3(x, 2.0, 0), pivot)
	_add(Vector3(7.4, 3.4, 0.2), ORANGE, Vector3(0, 5.4, 0), pivot)
	_add(Vector3(6.9, 2.9, 0.24), GREEN, Vector3(0, 5.4, 0), pivot)
	for side in [0.0, PI]:
		var n := Vector3(0, 0, 0.14).rotated(Vector3.UP, yaw + side)
		_text("BIENVENUE", c + n + Vector3(0, 6.2, 0), 90, WHITE, yaw + side)
		_text("YOPOUGON", c + n + Vector3(0, 4.9, 0), 140, Color(1.0, 0.85, 0.2), yaw + side)


## Maison creuse de 9 x 9 m. face = +1 : porte à l'est ; -1 : porte à l'ouest.
func _build_house(c: Vector3, face: float, wall: Color) -> void:
	var h := 3.6
	_houses.append(Rect2(c.x - 4.5, c.z - 4.5, 9.0, 9.0))
	_add(Vector3(9, 0.04, 9), Color(0.7, 0.66, 0.6), c + Vector3(0, 0.07, 0))
	_solid(Vector3(0.3, h, 9), wall, c + Vector3(-4.35 * face, h / 2, 0))
	for s in [-1.0, 1.0]:
		_solid(Vector3(8.4, h, 0.3), wall, c + Vector3(0, h / 2, 4.35 * s))
		# façade : deux pans autour d'une porte de 2,2 m
		_solid(Vector3(0.3, h, 3.4), wall, c + Vector3(4.35 * face, h / 2, 2.8 * s))
		_add(Vector3(0.34, 1.0, 1.4), Color(0.15, 0.3, 0.4), c + Vector3(4.35 * face, 1.9, 2.8 * s))
	_add(Vector3(0.3, 0.8, 2.2), wall, c + Vector3(4.35 * face, h - 0.4, 0))
	_add(Vector3(9.6, 0.25, 9.6), Color(0.55, 0.3, 0.2), c + Vector3(0, h + 0.12, 0))
	# mobilier : lit, table, canapé, télévision
	_solid(Vector3(2.0, 0.5, 3.0), WHITE, c + Vector3(-3.0 * face, 0.3, -2.5))
	_add(Vector3(1.8, 0.2, 0.7), PARTY[3], c + Vector3(-3.0 * face, 0.65, -3.5))
	_solid(Vector3(1.4, 0.8, 1.4), WOOD, c + Vector3(0, 0.4, -2.8))
	_solid(Vector3(1.0, 0.7, 2.8), PARTY[0].darkened(0.3), c + Vector3(-3.5 * face, 0.4, 2.2))
	_solid(Vector3(2.0, 0.6, 0.8), WOOD, c + Vector3(0, 0.3, 3.6))
	_add(Vector3(1.6, 1.0, 0.15), BLACK, c + Vector3(0, 1.2, 3.6))


func _person(pos: Vector3, shirt: Color, dancing: bool) -> void:
	var n := Node3D.new()
	n.position = pos
	n.set_meta("base", pos.y)
	add_child(n)
	var skin := Color(0.42, 0.26, 0.17)
	_add(Vector3(0.55, 0.75, 0.32), shirt, Vector3(0, 1.15, 0), n)
	n.add_child(LP.sphere(0.21, skin, Vector3(0, 1.76, 0), 6))
	for x in [-0.15, 0.15]:
		_add(Vector3(0.2, 0.8, 0.2), BLACK, Vector3(x, 0.4, 0), n)
		var arm := _add(Vector3(0.15, 0.65, 0.15), skin, Vector3(x * 2.8, 1.55 if dancing else 1.15, 0), n)
		if dancing:
			arm.rotation.z = -x * 4.0
	if dancing:
		_dancers.append(n)


func _table(pos: Vector3, color: Color) -> void:
	_solid(Vector3(1.1, 0.1, 1.1), WHITE, pos + Vector3(0, 0.8, 0))
	_add(Vector3(0.12, 2.5, 0.12), BLACK, pos + Vector3(0, 1.25, 0))
	add_child(LP.cylinder(0.05, 1.5, 0.6, color, pos + Vector3(0, 2.7, 0), 8))
	for x in [-1.0, 1.0]:
		_add(Vector3(0.6, 0.45, 0.6), color, pos + Vector3(x, 0.25, 0))
		_add(Vector3(0.1, 0.6, 0.6), color, pos + Vector3(x * 1.3, 0.75, 0))
	for x in [-0.25, 0.2]:
		add_child(LP.cylinder(0.04, 0.08, 0.35, Color(0.3, 0.18, 0.05), pos + Vector3(x, 1.02, x), 6))


func _build_maquis(c: Vector3) -> void:
	_add(Vector3(40, 0.05, 28), Color(0.55, 0.5, 0.45), c + Vector3(0, 0.04, 0))
	# clôture basse, grande entrée au nord face à la rue
	var fence := Color(0.75, 0.3, 0.15)
	for x in [-20.0, 20.0]:
		_solid(Vector3(0.4, 1.0, 28), fence, c + Vector3(x, 0.5, 0))
	_solid(Vector3(40, 1.0, 0.4), fence, c + Vector3(0, 0.5, 14))
	for s in [-1.0, 1.0]:
		_solid(Vector3(15, 1.0, 0.4), fence, c + Vector3(12.5 * s, 0.5, -14))
		_solid(Vector3(0.6, 5.0, 0.6), GREEN, c + Vector3(5.3 * s, 2.5, -14))
	_add(Vector3(11.2, 1.6, 0.3), BLACK, c + Vector3(0, 5.2, -14))
	for side in [[-0.18, PI], [0.18, 0.0]]:
		_text("MAQUIS LE GBONHI", c + Vector3(0, 5.2, -14 + side[0]), 100, ORANGE, side[1])
	# scène, artiste, DJ et enceintes au fond
	_solid(Vector3(14, 0.4, 5), BLACK, c + Vector3(0, 0.2, 11))
	_add(Vector3(14, 4.5, 0.3), Color(0.25, 0.1, 0.35), c + Vector3(0, 2.6, 13.4))
	_text("SHOW CE SOIR", c + Vector3(0, 4.0, 13.2), 110, Color(1.0, 0.85, 0.2), PI)
	_solid(Vector3(2.6, 1.0, 0.8), PARTY[4], c + Vector3(3.5, 0.9, 11.5))
	_person(c + Vector3(3.5, 0.4, 12.3), PARTY[3], true)
	_person(c + Vector3(-1.5, 0.4, 10.0), PARTY[1], true)
	_add(Vector3(0.08, 1.5, 0.08), WHITE, c + Vector3(-1.5, 1.15, 9.5))
	for s in [-1.0, 1.0]:
		_solid(Vector3(1.6, 2.8, 1.2), BLACK, c + Vector3(8.2 * s, 1.4, 11.5))
		for y in [0.8, 2.0]:
			var cone := LP.cylinder(0.45, 0.45, 0.1, Color(0.35, 0.35, 0.38), c + Vector3(8.2 * s, y, 10.85), 10)
			cone.rotation.x = PI / 2.0
			add_child(cone)
	# piste de danse
	for i in 6:
		for j in 4:
			var tile := _add(Vector3(1.9, 0.03, 1.9), WHITE, c + Vector3(-5.0 + i * 2.0, 0.09, 1.0 + j * 2.0))
			_tiles.append(tile)
	for i in 10:
		var pos := c + Vector3(-4.5 + (i % 5) * 2.2 + (i / 5) * 0.8, 0.1, 2.0 + (i / 5) * 4.0)
		_person(pos, PARTY[i % PARTY.size()], true)
	# comptoir et grillades
	_solid(Vector3(1.2, 1.1, 8), WOOD, c + Vector3(-16.0, 0.55, 6))
	_person(c + Vector3(-17.3, 0.0, 6), WHITE, false)
	_add(Vector3(2.0, 0.9, 1.0), BLACK, c + Vector3(-16.0, 0.45, -1))
	for k in 4:
		var fish := _add(Vector3(0.3, 0.1, 0.7), ORANGE, c + Vector3(-16.7 + k * 0.45, 0.96, -1))
		fish.material_override = _glow(Color(0.9, 0.4, 0.1))
	_text("POISSON BRAISÉ • ALLOCO", c + Vector3(-19.7, 2.4, 3), 60, WHITE, PI / 2.0)
	# tables avec parasols
	var k := 0
	for p in [Vector2(-11, -8), Vector2(-11, -1), Vector2(-11, 6), Vector2(11, -8),
			Vector2(11, -1), Vector2(11, 6), Vector2(16, -5), Vector2(16, 3)]:
		_table(c + Vector3(p.x, 0, p.y), PARTY[k % PARTY.size()])
		if k % 2 == 0:
			_person(c + Vector3(p.x, 0, p.y + 1.1), PARTY[(k + 2) % PARTY.size()], false)
		k += 1
	# guirlandes lumineuses
	for z in [-7.0, 0.0, 7.0]:
		_add(Vector3(36, 0.03, 0.03), BLACK, c + Vector3(0, 4.3, z))
		for i in 19:
			var bulb := LP.sphere(0.12, WHITE, c + Vector3(-18.0 + i * 2.0, 4.15, z), 4)
			bulb.material_override = _glow(PARTY[i % PARTY.size()])
			add_child(bulb)
	for x in [-18.0, 18.0]:
		for z in [-7.0, 0.0, 7.0]:
			_add(Vector3(0.15, 4.4, 0.15), BLACK, c + Vector3(x, 2.2, z))
	for x in [-7.0, 7.0]:
		var light := OmniLight3D.new()
		light.position = c + Vector3(x, 4.0, 6)
		light.omni_range = 14.0
		light.light_energy = 1.5
		add_child(light)
		_lights.append(light)
	_play_music(c + Vector3(0, 2.0, 11))


## Les morceaux du maquis (joués avec l'accord des artistes), dans l'ordre, en boucle.
func _play_music(pos: Vector3) -> void:
	for song in SONGS:
		if ResourceLoader.exists(song[0]):
			_playlist.append(song)
	if _playlist.is_empty():
		return
	_speaker = AudioStreamPlayer3D.new()
	_speaker.position = pos
	_speaker.unit_size = 12.0
	_speaker.max_distance = 80.0
	add_child(_speaker)
	_title = Label3D.new()
	_title.font_size = 56
	_title.outline_size = 12
	_title.pixel_size = 0.01
	_title.double_sided = false
	_title.rotation.y = PI
	_title.position = pos + Vector3(0, 1.0, 2.2)
	add_child(_title)
	_speaker.finished.connect(_next_song)
	_next_song()


func _next_song() -> void:
	var song: Array = _playlist[_song % _playlist.size()]
	_song += 1
	var stream: AudioStreamOggVorbis = load(song[0])
	stream.loop = false
	_speaker.stream = stream
	_title.text = song[1]
	_speaker.play()


## Économie pour les téléphones modestes : on ne dessine pas les petits objets lointains.
func _limit_draw_distance(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 130.0
		_limit_draw_distance(child)
