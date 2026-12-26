extends Node3D
## Limites de la zone de jeu : un mur tout autour de la carte.
## Pour agrandir ou réduire la zone, changer les 4 valeurs ci-dessous.

const LP = preload("res://scripts/lowpoly.gd")

const X_MIN := -320.0
const X_MAX := 450.0
const Z_MIN := -400.0
const Z_MAX := 530.0
const PAN := 10.0 # longueur d'un pan de mur


func _ready() -> void:
	_mur(Vector2(X_MIN, Z_MIN), Vector2(X_MAX, Z_MIN))
	_mur(Vector2(X_MIN, Z_MAX), Vector2(X_MAX, Z_MAX))
	_mur(Vector2(X_MIN, Z_MIN), Vector2(X_MIN, Z_MAX))
	_mur(Vector2(X_MAX, Z_MIN), Vector2(X_MAX, Z_MAX))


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
