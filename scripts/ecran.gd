extends Node3D
## Écrans géants sur les deux façades de l'immeuble visibles depuis le goudron.

var mur := Vector2.ZERO    # donné par main.gd, plus utilisé
var devant := Vector2.ZERO # donné par main.gd, plus utilisé

const IMAGES := ["ecran1.jpg", "ecran2.jpg", "ecran3.jpg", "ecran4.jpg", "ecran5.jpg"]
const DUREE := 5.0   # secondes par image
const BAS := 0.8     # distance entre le sol et le bas de l'écran
const HAUT := 31.0   # haut de l'écran

# [milieu de la façade, rotation en degrés, largeur de l'écran]
const FACES := [
	[Vector3(238.71, 0, -36.48), 0.0, 27.6],  # façade avant
	[Vector3(224.61, 0, -48.52), -90.0, 23.6], # façade côté gauche
]

var _textures: Array[Texture2D] = []
var _quads: Array[QuadMesh] = []
var _mat := StandardMaterial3D.new()
var _temps := 0.0
var _numero := 0


func _ready() -> void:
	for nom in IMAGES:
		var t = load("res://scripts/" + nom)
		if t != null:
			_textures.append(t)
	if _textures.is_empty():
		return

	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color(0.02, 0.02, 0.02)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.disable_fog = true

	for face in FACES:
		var support := Node3D.new()
		support.position = face[0]
		support.rotation_degrees.y = face[1]
		add_child(support)

		var fond := BoxMesh.new()
		fond.size = Vector3(face[2], HAUT - BAS, 0.2)
		fond.material = noir
		_poser(support, fond, Vector3(0, (BAS + HAUT) / 2.0, 0.25))

		var quad := QuadMesh.new()
		quad.material = _mat
		quad.set_meta("largeur_max", face[2] - 0.6)
		_quads.append(quad)
		_poser(support, quad, Vector3(0, (BAS + HAUT) / 2.0, 0.45))

	_montrer(0)


func _poser(parent: Node3D, forme: Mesh, pos: Vector3) -> void:
	var objet := MeshInstance3D.new()
	objet.mesh = forme
	objet.position = pos
	parent.add_child(objet)


# L'image est agrandie au maximum sans être déformée.
func _montrer(n: int) -> void:
	_numero = n
	var t := _textures[n]
	var ratio := float(t.get_width()) / t.get_height()
	_mat.albedo_texture = t
	for quad in _quads:
		var hauteur := minf(HAUT - BAS - 0.6, quad.get_meta("largeur_max") / ratio)
		quad.size = Vector2(hauteur * ratio, hauteur)


func _process(delta: float) -> void:
	if _textures.size() < 2:
		return
	_temps += delta
	if _temps >= DUREE:
		_temps = 0.0
		_montrer((_numero + 1) % _textures.size())
