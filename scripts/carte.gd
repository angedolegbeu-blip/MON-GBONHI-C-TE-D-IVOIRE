extends CanvasLayer
## Carte de navigation : mini-carte en haut à droite (nord en haut).
## La toucher (ou touche M) l'agrandit pour voir toute la ville ; toucher à nouveau la referme.

const Ville = preload("res://scripts/city.gd")
const Limites = preload("res://scripts/limites.gd")

const TAILLE := 220.0   # côté de la mini-carte à l'écran
const RAYON := 130.0    # mètres visibles du centre au bord
const MONDE := Rect2(-760, -370, 1090, 890) # tout ce que montre la grande carte
const OR := Color(1.0, 0.8, 0.25)
const HERBE := Color(0.22, 0.36, 0.2)
const ROUTE := Color(0.13, 0.13, 0.15)

var _commandes: Control
var _joueur: Node3D
var _fond: Control      # rectangle de la carte, qui coupe ce qui dépasse
var _dessin: Control
var _grande := false
var _echelle := 1.0
var _centre := Vector2.ZERO # point du monde au milieu de la carte
var _attente := 0.0


func _ready() -> void:
	layer = 7
	_joueur = get_parent().get_node_or_null("Player")
	if _joueur == null:
		return
	_commandes = _joueur.controls
	_fond = Control.new()
	_fond.clip_contents = true
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fond)
	_dessin = Control.new()
	_dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessin.draw.connect(_dessiner)
	_fond.add_child(_dessin)


func _cadre() -> Rect2:
	var e := _fond.get_viewport_rect().size
	if _grande:
		var k := minf((e.x - 120.0) / MONDE.size.x, (e.y - 120.0) / MONDE.size.y)
		var t := MONDE.size * k
		return Rect2(Vector2((e.x - t.x) / 2.0, 100.0), t) # sous l'argent et l'heure
	return Rect2(e.x - TAILLE - 20.0, 116.0, TAILLE, TAILLE)


func _visible_maintenant() -> bool:
	return not _commandes.menu_open and not _commandes.dialogue


func _process(delta: float) -> void:
	if _joueur == null:
		return
	_fond.visible = _visible_maintenant()
	if not _fond.visible:
		return
	layer = 9 if _grande else 7 # la grande carte cache l'objectif
	var r := _cadre()
	_fond.position = r.position
	_fond.size = r.size
	_dessin.size = r.size
	_attente -= delta
	if _attente <= 0.0: # 15 images par seconde suffisent
		_attente = 0.066
		_dessin.queue_redraw()


func _input(event: InputEvent) -> void:
	if _joueur == null or not _visible_maintenant():
		return
	var touche: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M
	var doigt: bool = event is InputEventScreenTouch and event.pressed \
		and (_grande or _cadre().has_point(event.position))
	if touche or doigt:
		_grande = not _grande
		_attente = 0.0
		get_viewport().set_input_as_handled()


# monde (x, z) -> point sur la carte
func _p(m: Vector2) -> Vector2:
	return _dessin.size / 2.0 + (m - _centre) * _echelle


func _zone(x0: float, z0: float, x1: float, z1: float, couleur: Color) -> void:
	_dessin.draw_rect(Rect2(_p(Vector2(x0, z0)), Vector2(x1 - x0, z1 - z0) * _echelle), couleur)


func _ligne(a: Vector2, b: Vector2, largeur: float, couleur := ROUTE) -> void:
	_dessin.draw_line(_p(a), _p(b), couleur, maxf(largeur * _echelle, 2.0))


func _dessiner() -> void:
	var t := _dessin.size
	var ici := Vector2(_joueur.global_position.x, _joueur.global_position.z)
	if _grande:
		_centre = MONDE.get_center()
		_echelle = t.x / MONDE.size.x
	else:
		_centre = ici
		_echelle = t.x / (RAYON * 2.0)
	_dessin.draw_rect(Rect2(Vector2.ZERO, t), HERBE)

	# mer, plage, lagune et quartiers
	_zone(-852, -290, -650, 330, Color(0.08, 0.42, 0.62))
	_zone(-664, -250, -589, 290, Color(0.86, 0.74, 0.48))
	_zone(-50, -520, 50, 620, Color(0.08, 0.38, 0.55))
	_zone(-573, -229, -323, -16, Color(0.72, 0.42, 0.24))  # marché
	_zone(-574, 17, -438, 272, Color(0.48, 0.48, 0.47))    # industrie
	_zone(-432, 17, -320, 272, Color(0.46, 0.24, 0.14))    # quartier précaire

	# routes
	for r in Ville.ROUTES:
		_ligne(Vector2(r[0], r[1]), Vector2(r[2], r[3]), r[4])
	_ligne(Vector2(-170, Ville.BRIDGE_Z), Vector2(170, Ville.BRIDGE_Z), Ville.DECK_W, Color(0.45, 0.45, 0.48))
	for z in [-120.0, 0.0, 120.0]:
		_ligne(Vector2(-586, z), Vector2(-298, z), 10.0)
	_ligne(Vector2(-583, -235), Vector2(-583, 275), 10.0)
	_ligne(Vector2(200, 300), Vector2(200, 454), 12.0)     # la cité
	_ligne(Vector2(135, 380), Vector2(265, 380), 10.0)

	var contour := PackedVector2Array()
	for point in Limites.CONTOUR:
		contour.append(_p(point))
	contour.append(contour[0])
	_dessin.draw_polyline(contour, Color(1, 1, 1, 0.45), 2.0)

	_lieux(ici)

	# le joueur : flèche dans le sens de la caméra
	var c := _p(ici)
	var a: float = _commandes._heading()
	var avant: Vector2 = _commandes._dir(a)
	var cote := avant.orthogonal()
	var fleche := PackedVector2Array([c + avant * 13.0, c - avant * 9.0 + cote * 9.0, c - avant * 4.0, c - avant * 9.0 - cote * 9.0])
	_dessin.draw_colored_polygon(fleche, Color.WHITE)
	fleche.append(fleche[0])
	_dessin.draw_polyline(fleche, Color(0.05, 0.05, 0.08), 2.0, true)

	_dessin.draw_rect(Rect2(Vector2.ZERO, t).grow(-2), OR, false, 4.0)
	var police := ThemeDB.fallback_font
	_texte(police, Vector2(t.x / 2.0 - 7, 24), "N", 22, Color.WHITE)
	if _grande:
		_texte(police, Vector2(16, t.y - 16), "Toucher pour fermer", 20, Color.WHITE)


func _texte(police: Font, pos: Vector2, texte: String, taille: int, couleur: Color) -> void:
	_dessin.draw_string_outline(police, pos, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 6, Color.BLACK)
	_dessin.draw_string(police, pos, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _lieux(ici: Vector2) -> void:
	var police := ThemeDB.fallback_font
	var mission: Array = []
	for lieu in _commandes._places_near(ici):
		if (lieu[0] as String).begins_with("★"):
			mission = lieu
			continue
		var p := _p(lieu[1])
		_dessin.draw_circle(p, 6.0, Color(0.05, 0.05, 0.08))
		_dessin.draw_circle(p, 4.5, lieu[2])
		if _grande:
			var large := police.get_string_size(lieu[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var dy := 24.0 if lieu[0] == "Quartier précaire" else -10.0 # sinon les noms se chevauchent
			_texte(police, p + Vector2(-large / 2.0, dy), lieu[0], 18, Color.WHITE)
	if mission.is_empty():
		return
	# l'objectif reste au bord de la mini-carte quand il est loin
	var but := _p(mission[1]).clamp(Vector2(14, 14), _dessin.size - Vector2(14, 14))
	var etoile := PackedVector2Array()
	for i in 10:
		var rayon := 12.0 if i % 2 == 0 else 5.0
		etoile.append(but + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * rayon)
	_dessin.draw_colored_polygon(etoile, OR)
	etoile.append(etoile[0])
	_dessin.draw_polyline(etoile, Color.BLACK, 2.0, true)
