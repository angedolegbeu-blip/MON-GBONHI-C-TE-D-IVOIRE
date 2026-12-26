extends Node3D
## Limites de la zone de jeu : un mur qui suit le contour des zones construites.
## Chaque point est un coin du mur (X, Z) ; les déplacer pour agrandir ou réduire.

const LP = preload("res://scripts/lowpoly.gd")

const CONTOUR: Array[Vector2] = [
	Vector2(-310, -310), Vector2(60, -310),
	Vector2(60, -390), Vector2(140, -390), Vector2(140, -310), # cinéma
	Vector2(310, -310), Vector2(310, -80),
	Vector2(435, -80), Vector2(435, 80), Vector2(310, 80), # stade
	Vector2(310, 310), Vector2(272, 310),
	Vector2(272, 505), Vector2(128, 505), Vector2(128, 310), # la cité
	Vector2(-310, 310),
]
const PAN := 10.0 # longueur d'un pan de mur


func _ready() -> void:
	for i in CONTOUR.size():
		_mur(CONTOUR[i], CONTOUR[(i + 1) % CONTOUR.size()])


func _mur(a: Vector2, b: Vector2) -> void:
	var longueur := a.distance_to(b)
	var horizontal := absf(a.y - b.y) < 0.01
	var milieu := (a + b) / 2.0

	# collision haute et continue : impossible de sauter ou de rouler au travers
	var corps := StaticBody3D.new()
	corps.position = Vector3(milieu.x, 14.0, milieu.y)
	var taille := Vector3(longueur, 40.0, 1.0) if horizontal else Vector3(1.0, 40.0, longueur)
	LP.add_box_collider(corps, taille)
	add_child(corps)

	# mur visible, pans orange, blanc et vert
	var n := int(ceil(longueur / PAN))
	var pas := longueur / n
	var couleurs := [Color(0.97, 0.5, 0.0), Color(0.95, 0.95, 0.93), Color(0.0, 0.62, 0.38)]
	for i in n:
		var p := a.move_toward(b, pas * (i + 0.5))
		var s := Vector3(pas, 3.0, 0.8) if horizontal else Vector3(0.8, 3.0, pas)
		var pan := LP.box(s, couleurs[i % 3], Vector3(p.x, 1.5, p.y))
		# la collision est déjà assurée par le grand mur
		pan.add_child(StaticBody3D.new())
		add_child(pan)
