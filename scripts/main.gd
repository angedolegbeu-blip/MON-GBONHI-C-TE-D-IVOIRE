extends Node3D
## Point d'entrée du jeu MON-GBONHI de Dolegbeu.
## Construit le quartier, instancie le joueur et ajoute les commandes tactiles.

const DistrictBuilder = preload("res://scripts/district_builder.gd")
const PlayerScript = preload("res://scripts/player.gd")
const TouchControlsScript = preload("res://scripts/touch_controls.gd")

var player: CharacterBody3D
var touch_controls: Control
var district_stats: Dictionary = {}


func _ready() -> void:
	_setup_environment()
	_build_district()
	_build_city()
	_create_player()
	_build_quartier()
	_create_touch_controls()
	var stade = load("res://scripts/stadium.gd").new()
	stade.position = Vector3(379, 0, 1)
	stade.rotation.y = -PI / 2
	add_child(stade)
	var panneau = load("res://scripts/panneau.gd").new()
	panneau.position = Vector3(226, 0, 5)
	panneau.rotation.y = -PI / 2
	add_child(panneau)
	stade.add_child(load("res://scripts/ambiance_stade.gd").new())
	var cinema = load("res://scripts/cinema.gd").new()
	cinema.position = Vector3(98, 0, -348)
	add_child(cinema)
	var ecran = load("res://scripts/ecran.gd").new()
	ecran.mur = Vector2(247, -36.8)
	ecran.devant = Vector2(247, -16)
	add_child(ecran)
	add_child(load("res://scripts/conduite.gd").new())
	stade.add_child(load("res://scripts/decor_stade.gd").new())
	add_child(load("res://scripts/maison.gd").new())
	add_child(load("res://scripts/cite.gd").new())
	add_child(load("res://scripts/zones.gd").new())
	add_child(load("res://scripts/pnj.gd").new())
	add_child(load("res://scripts/parking_marche.gd").new())
	add_child(load("res://scripts/etals.gd").new())
	add_child(load("res://scripts/fanions.gd").new())
	add_child(load("res://scripts/limites.gd").new())
	add_child(load("res://scripts/circulation.gd").new())
	add_child(load("res://scripts/rendu.gd").new())
	add_child(load("res://scripts/pc.gd").new())
	add_child(load("res://scripts/histoire.gd").new()) # après les commandes : il reçoit les touchers avant elles
	add_child(load("res://scripts/carte.gd").new()) # en dernier : la grande carte passe devant tout
	player.add_child(load("res://scripts/perso_anime.gd").new())
	add_child(load("res://scripts/graphismes.gd").new())
	
func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.47, 0.82)
	sky_material.sky_horizon_color = Color(0.8, 0.82, 0.83)
	sky_material.ground_horizon_color = Color(0.8, 0.82, 0.83)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.76, 0.88)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.82, 0.83)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.0
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-45.0, -35.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _build_district() -> void:
	var builder = DistrictBuilder.new()
	district_stats = builder.build(self)
	print("MON-GBONHI : quartier construit - ", district_stats)


func _build_city() -> void:
	var city: Node = load("res://scenes/city.tscn").instantiate()
	city.name = "City"
	add_child(city)
	add_child(load("res://scripts/vehicles.gd").new())
	add_child(load("res://scripts/nature.gd").new())


func _create_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.position = Vector3(2.0, 0.3, 6.0)
	add_child(player)


func _create_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControlsLayer"
	add_child(layer)

	touch_controls = TouchControlsScript.new()
	touch_controls.name = "TouchControls"
	layer.add_child(touch_controls)

	player.controls = touch_controls


func _build_quartier() -> void:
	# L'ancien nom flottant est remplacé par l'affiche du carrefour.
	for child in get_children():
		if child is Label3D and child.text == "YOPOUGON":
			child.queue_free()
	var quartier: Node3D = load("res://scripts/quartier_marche.gd").new()
	quartier.name = "Quartier"
	quartier.player = player
	add_child(quartier)
var gps: Label
func _process(_delta):
	if gps == null:
		var calque := CanvasLayer.new()
		add_child(calque)
		gps = Label.new()
		gps.position = Vector2(30, 88)
		gps.add_theme_font_size_override("font_size", 26)
		calque.add_child(gps)
	gps.text = "X %d   Z %d" % [player.position.x, player.position.z]
