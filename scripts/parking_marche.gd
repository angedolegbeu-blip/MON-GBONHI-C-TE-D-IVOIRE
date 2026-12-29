extends Node3D
## Véhicules garés au bord du marché : du tricycle de livraison à la voiture de luxe.

const LP = preload("res://scripts/lowpoly.gd")
const Vehicule = preload("res://scripts/vehicule.gd")

# [modèle, x, z, angle en degrés]
const GARES := [
	["tricycle", 117.0, 30.0, 90.0],
	["gbaka", 117.0, 37.0, 4.0],
	["taxi", 117.0, 45.0, -3.0],
	["pickup", 117.0, 53.0, 2.0],
	["citadine", 117.0, 61.0, -5.0],
	["gros_4x4", 117.0, 69.0, 0.0],
	["coupe_luxe", 117.0, 77.0, 6.0],
]


func _ready() -> void:
	for g in GARES:
		var corps := StaticBody3D.new()
		corps.name = g[0]
		corps.position = Vector3(g[1], 0, g[2])
		corps.rotation_degrees.y = g[3]
		add_child(corps)
		var modele: Node3D = Vehicule.creer(g[0], null, false)
		corps.add_child(modele)
		var taille := AABB()
		for n in modele.get_children():
			if n is MeshInstance3D:
				var bloc: AABB = n.transform * n.get_aabb()
				taille = bloc if taille.size == Vector3.ZERO else taille.merge(bloc)
		LP.add_box_collider(corps, taille.size, taille.get_center())
