extends RefCounted
# Immeuble avec fenêtres, balcons, porte et collision. La façade regarde vers +Z.

const Textures := preload("res://scripts/textures.gd")
const Outils := preload("res://scripts/voiture.gd")

static func creer(etages: int, largeur: float, profondeur: float, teinte: Color) -> StaticBody3D:
	var corps := StaticBody3D.new()
	var h := etages * 3.0
	var mur := Outils._mat(teinte, 0.0, 0.9)
	var cadre := Outils._mat(Color(0.95, 0.93, 0.88), 0.0, 0.8)
	var verre := Outils._mat(Color(0.12, 0.2, 0.28), 0.7, 0.1)
	var bois := Outils._mat(Color(0.35, 0.2, 0.1), 0.0, 0.7)
	Outils._boite(corps, Vector3(0, h / 2.0, 0), Vector3(largeur, h, profondeur), mur)
	Outils._boite(corps, Vector3(0, 0.25, 0), Vector3(largeur + 0.1, 0.5, profondeur + 0.1), Textures.materiau("mur"))
	Outils._boite(corps, Vector3(0, h + 0.15, 0), Vector3(largeur + 0.4, 0.3, profondeur + 0.4), cadre)
	var colonnes := maxi(1, int(largeur / 2.5))
	var pas := largeur / colonnes
	for e in etages:
		var y := e * 3.0 + 1.7
		for i in colonnes:
			var x := -largeur / 2.0 + pas * (i + 0.5)
			for face in [-1.0, 1.0]:
				var z: float = face * profondeur / 2.0
				if e == 0 and face > 0 and i == colonnes / 2:
					Outils._boite(corps, Vector3(x, 1.2, z), Vector3(1.3, 2.4, 0.12), bois)
					continue
				Outils._boite(corps, Vector3(x, y, z), Vector3(1.3, 1.4, 0.08), cadre)
				Outils._boite(corps, Vector3(x, y, z), Vector3(1.1, 1.2, 0.12), verre)
				Outils._boite(corps, Vector3(x, y, z), Vector3(0.06, 1.2, 0.14), cadre)
		if e > 0:
			var zb := profondeur / 2.0 + 0.45
			Outils._boite(corps, Vector3(0, e * 3.0 + 0.1, zb), Vector3(largeur, 0.15, 0.9), cadre)
			Outils._boite(corps, Vector3(0, e * 3.0 + 1.05, zb + 0.42), Vector3(largeur, 0.08, 0.06), bois)
			for k in int(largeur / 0.5) + 1:
				Outils._boite(corps, Vector3(-largeur / 2.0 + k * 0.5, e * 3.0 + 0.6, zb + 0.42), Vector3(0.04, 0.9, 0.04), bois)
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(largeur, h, profondeur)
	forme.shape = boite
	forme.position.y = h / 2.0
	corps.add_child(forme)
	return corps
