extends Node3D
## La cité, au bout de la route de Marcory (X 200, Z 300) : une rue centrale,
## une rue transversale et les bâtiments de maisons_cite.gd.

const LP = preload("res://scripts/lowpoly.gd")

const NOM := "LA CITÉ"
const MUR := Color(0.93, 0.86, 0.68)
const ROUTE := Color(0.2, 0.2, 0.22)
const TOIT := Color(0.6, 0.22, 0.14)
const TROTTOIR := Color(0.75, 0.74, 0.7)
const Maisons = preload("res://scripts/maisons_cite.gd")


func _ready() -> void:
	# repère local : entrée en (0, 0), la cité s'étend vers +Z
	position = Vector3(200, 0, 300)
	add_to_group("lieux") # visible dans la boussole
	set_meta("nom", "La cité")
	set_meta("couleur", Color(1.0, 0.75, 0.2))

	_bloc(Vector3(0, 0.06, 77), Vector3(12, 0.1, 154), ROUTE)
	_bloc(Vector3(0, 0.07, 80), Vector3(130, 0.1, 10), ROUTE)
	for x in [-7.0, 7.0]:
		_bloc(Vector3(x, 0.08, 42), Vector3(2, 0.14, 66), TROTTOIR)
		_bloc(Vector3(x, 0.08, 119), Vector3(2, 0.14, 68), TROTTOIR)

	# clôture, ouverte à l'entrée
	_bloc(Vector3(-37, 1.25, 8), Vector3(58, 2.5, 0.5), MUR, true)
	_bloc(Vector3(37, 1.25, 8), Vector3(58, 2.5, 0.5), MUR, true)
	_bloc(Vector3(-66, 1.25, 103), Vector3(0.5, 2.5, 190), MUR, true)
	_bloc(Vector3(66, 1.25, 103), Vector3(0.5, 2.5, 190), MUR, true)
	_bloc(Vector3(0, 1.25, 198), Vector3(132, 2.5, 0.5), MUR, true)

	# portail d'entrée
	for x in [-8.0, 8.0]:
		_bloc(Vector3(x, 2.75, 8), Vector3(1.2, 5.5, 1.2), TOIT, true)
	_bloc(Vector3(0, 6.0, 8), Vector3(17.2, 1.4, 0.8), TOIT)
	var nom := Label3D.new()
	nom.text = NOM
	nom.font_size = 128
	nom.outline_size = 24
	nom.position = Vector3(0, 6.0, 7.5)
	nom.rotation.y = PI # lisible en arrivant
	add_child(nom)

	# les villas des photos, de part et d'autre de la rue centrale
	_placer("maison_toit", -22, 28, 1)
	_placer("villa_bois", 22, 28, -1)
	_placer("villa_claustra", -22, 57, 1)
	_placer("villa_etages", 22, 57, -1)
	_placer("villa_pierre", -22, 105, 1)
	_placer("villa_ronde", 22, 105, -1)
	_placer("villa_minimaliste", -22, 135, 1)
	_placer("pavillon", 22, 135, -1)
	# rangées de pavillons, comme sur la vue aérienne
	for z in [28.0, 57.0, 105.0, 135.0]:
		_placer("pavillon", -52, z, 1)
		_placer("pavillon", 52, z, -1)
	# l'immeuble ferme la rue centrale
	_placer("immeuble", 0, 172, 2)


# sens : 1 = façade vers +X, -1 = vers -X, 2 = vers l'entrée
func _placer(modele: String, x: float, z: float, sens: int) -> void:
	var maison := Maisons.new()
	maison.position = Vector3(x, 0, z)
	maison.rotation.y = PI if sens == 2 else sens * PI / 2
	add_child(maison)
	maison.call(modele)


func _bloc(pos: Vector3, taille: Vector3, couleur: Color, solide := false) -> void:
	var objet := LP.box(taille, couleur, pos)
	var corps := StaticBody3D.new() # vide pour le décor : évite une collision automatique
	if solide:
		LP.add_box_collider(corps, taille)
	objet.add_child(corps)
	add_child(objet)
