extends Node3D
## Grand panneau publicitaire, tourné vers +Z (vers le joueur qui arrive).

const TAILLE := 16.0  # côté de l'affiche en mètres
const PIED := 4.0     # hauteur des poteaux
const DECALAGE := 13.0  # déplacement vers la droite, hors de la route


func _ready() -> void:
	var milieu := PIED + TAILLE / 2
	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color(0.05, 0.05, 0.05)

	# Cadre et poteaux
	_boite(noir, Vector3(0, milieu, -0.6), Vector3(TAILLE + 1.0, TAILLE + 1.0, 1.1))
	for cote in [-1, 1]:
		_boite(noir, Vector3(cote * TAILLE * 0.4, PIED / 2, -0.6), Vector3(0.8, PIED, 0.8))

	# Affiche
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load("res://scripts/affiche.jpg")
	var quad := QuadMesh.new()
	quad.size = Vector2(TAILLE, TAILLE)
	_poser(quad, mat, Vector3(0, milieu, 0))


func _boite(mat: Material, pos: Vector3, taille: Vector3) -> void:
	var cube := BoxMesh.new()
	cube.size = taille
	_poser(cube, mat, pos)


func _poser(forme: PrimitiveMesh, mat: Material, pos: Vector3) -> void:
	forme.material = mat
	var objet := MeshInstance3D.new()
	objet.mesh = forme
	objet.position = pos + Vector3(DECALAGE, 0, 0)
	add_child(objet)
