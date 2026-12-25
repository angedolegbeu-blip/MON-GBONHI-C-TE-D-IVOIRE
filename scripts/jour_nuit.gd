extends Node
## Cycle jour / nuit : soleil, lune, ciel, fenêtres, lampadaires et pont illuminé.

const DUREE := 480.0 # secondes réelles pour 24 h (8 minutes)

var heure := 16.5
var _env: Environment
var _soleil: DirectionalLight3D
var _ciel: ShaderMaterial
var _fenetres := {} # matériaux des immeubles
var _lampe_mat: StandardMaterial3D
var _pont_mats := {} # matériau -> force de l'éclairage
var _halos := StandardMaterial3D.new()
var _torche := OmniLight3D.new()
var _bouton := Button.new()
var _attente := 0.0
var _eclairage := preload("res://scripts/eclairage.gd").new()


func _ready() -> void:
	var jeu := get_parent()
	for enfant in jeu.get_children():
		if enfant is WorldEnvironment:
			_env = enfant.environment
	_soleil = jeu.get_node("Sun")
	_ciel = _env.sky.sky_material
	for objet in jeu.find_children("*", "MeshInstance3D", true, false):
		var m := objet.material_override as ShaderMaterial
		if m != null and m.shader.code.contains("uniform float nuit"):
			_fenetres[m] = true
	var ville := jeu.get_node_or_null("City")
	if ville != null:
		_lampe_mat = ville.get("_light_mat")
		_preparer_pont(ville)
	_torche.omni_range = 14.0
	_torche.light_color = Color(1.0, 0.86, 0.65)
	_torche.position = Vector3(0, 3.0, 0)
	var joueur := jeu.get_node_or_null("Player")
	if joueur != null:
		joueur.add_child(_torche)
	var calque := CanvasLayer.new()
	calque.layer = 8
	add_child(calque)
	_bouton.custom_minimum_size = Vector2(200, 60)
	_bouton.add_theme_font_size_override("font_size", 22)
	_bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bouton.position = Vector2(get_viewport().get_visible_rect().size.x / 2.0 - 100.0, 20.0)
	var or_metal := preload("res://scripts/or_metal.gd")
	var fond := StyleBoxTexture.new()
	fond.texture = or_metal.plaque(200, 60)
	for etat in ["normal", "hover", "pressed", "focus"]:
		_bouton.add_theme_stylebox_override(etat, fond)
	for nom in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_bouton.add_theme_color_override(nom, or_metal.TEXTE)
	calque.add_child(_bouton)
	add_child(_eclairage)
	_appliquer()


func _preparer_pont(ville: Node) -> void:
	var pont := ville.get_node_or_null("Pont")
	if pont == null:
		return
	for objet in pont.find_children("*", "MeshInstance3D", true, false):
		var m := objet.material_override as StandardMaterial3D
		if m == null:
			continue
		if m.albedo_color.is_equal_approx(Color(0.97, 0.96, 0.9)):
			_pont_mats[m] = 0.9 # haubans dorés
		elif m.albedo_color.is_equal_approx(Color(0.86, 0.85, 0.8)):
			_pont_mats[m] = 0.3 # pylône et bordures
	# taches de lumière sous les lampadaires (bien plus légères que de vraies lampes)
	var degrade := GradientTexture2D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.colors = PackedColorArray([Color(1.0, 0.75, 0.4, 0.8), Color(1.0, 0.75, 0.4, 0.0)])
	degrade.fill = GradientTexture2D.FILL_RADIAL
	degrade.fill_from = Vector2(0.5, 0.5)
	degrade.fill_to = Vector2(1.0, 0.5)
	_halos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halos.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halos.albedo_texture = degrade
	var plan := PlaneMesh.new()
	plan.size = Vector2(9, 9)
	for i in 7:
		for cote in [-1.0, 1.0]:
			var halo := MeshInstance3D.new()
			halo.mesh = plan
			halo.material_override = _halos
			halo.position = Vector3(-86.0 + i * 30.0, ville.BRIDGE_Y + 0.08, cote * (ville.DECK_W / 2.0 - 1.7))
			pont.add_child(halo)


func _input(event: InputEvent) -> void:
	if _bouton.visible and event is InputEventScreenTouch and event.pressed \
			and _bouton.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		heure = fmod(heure + 3.0, 24.0) # avance de 3 h
		_appliquer()


func _process(delta: float) -> void:
	heure = fmod(heure + delta * 24.0 / DUREE, 24.0)
	var joueur := get_parent().get_node_or_null("Player")
	if joueur != null:
		_bouton.visible = joueur.controls == null or not joueur.controls.menu_open
	_attente += delta
	if _attente >= 0.5: # deux mises à jour par seconde suffisent
		_attente = 0.0
		_appliquer()


func _appliquer() -> void:
	var angle := (heure - 6.0) / 12.0 * PI # 6 h lever, 18 h coucher
	var hauteur := sin(angle) * 65.0
	var jour := smoothstep(-8.0, 12.0, hauteur)
	var nuit := 1.0 - jour
	var dore := 1.0 - smoothstep(6.0, 40.0, absf(hauteur))

	if hauteur >= 0.0: # soleil
		_soleil.rotation_degrees = Vector3(-maxf(hauteur, 3.0), 90.0 - rad_to_deg(angle), 0.0)
		_soleil.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.62, 0.34), dore)
		_soleil.light_energy = clampf(hauteur / 12.0, 0.0, 1.0)
	else: # lune
		_soleil.rotation_degrees = Vector3(-45.0, 40.0, 0.0)
		_soleil.light_color = Color(0.55, 0.68, 1.0)
		_soleil.light_energy = clampf(-hauteur / 12.0, 0.0, 1.0) * 0.28

	var horizon := Color(0.09, 0.11, 0.22).lerp(Color(0.74, 0.83, 0.92), jour).lerp(Color(1.0, 0.6, 0.38), dore * 0.85)
	_ciel.set_shader_parameter("horizon", horizon)
	_ciel.set_shader_parameter("milieu", Color(0.05, 0.07, 0.17).lerp(Color(0.45, 0.66, 0.86), jour))
	_ciel.set_shader_parameter("zenith", Color(0.01, 0.02, 0.07).lerp(Color(0.13, 0.33, 0.68), jour))
	_ciel.set_shader_parameter("nuit", nuit)
	_env.fog_light_color = horizon
	_env.ambient_light_color = Color(0.3, 0.38, 0.62).lerp(Color(0.62, 0.68, 0.86), jour)
	_env.ambient_light_energy = lerpf(0.38, 0.45, jour)

	for m in _fenetres:
		m.set_shader_parameter("nuit", nuit)
	if _lampe_mat != null:
		_lampe_mat.emission_energy_multiplier = lerpf(0.15, 3.0, nuit)
	for m in _pont_mats:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.72, 0.36)
		m.emission_energy_multiplier = nuit * _pont_mats[m]
	_halos.albedo_color.a = nuit
	_eclairage.regler(nuit)
	_torche.light_energy = nuit * 0.8
	_torche.visible = nuit > 0.05

	var h := int(heure)
	_bouton.text = "%02d h %02d  >>" % [h, int((heure - h) * 60.0)]
