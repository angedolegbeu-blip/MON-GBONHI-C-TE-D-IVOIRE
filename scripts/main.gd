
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
    _build_city()
    _create_player()
    _create_touch_controls()


func _setup_environment() -> void:
    var world_environment := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.78, 0.86)
    environment.ambient_light_energy = 0.8
    world_environment.environment = environment
    add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
    sun.light_energy = 1.1
    sun.shadow_enabled = false
    add_child(sun)


func _build_district() -> void:
    var builder = DistrictBuilder.new()
    district_stats = builder.build(self)
    print("MON-GBONHI : quartier construit - ", district_stats)


func _create_player() -> void:
    player = PlayerScript.new()
    player.name = "Player"
    player.position = Vector3(230.0, 0.3, 6.0)
    add_child(player)


func _create_touch_controls() -> void:
    var layer := CanvasLayer.new()
    layer.name = "TouchControlsLayer"
    add_child(layer)

    touch_controls = TouchControlsScript.new()
    touch_controls.name = "TouchControls"
    layer.add_child(touch_controls)

    player.controls = touch_controls


func _build_city() -> void:
    var city: Node = load("res://scenes/city.tscn").instantiate()
    city.name = "City"
    add_child(city)
