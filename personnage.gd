extends RefCounted
## Le personnage du logo MON-GBONHI. Il regarde vers -Z, les pieds en (0, 0, 0).
## Les pièces marquées "haut" changent de couleur avec l'armoire de la maison.

const LP = preload("res://scripts/lowpoly.gd")
const Optimiseur = preload("res://scripts/optimiseur.gd")

const PEAU := Color(0.55, 0.31, 0.18)
const CHEVEUX := Color(0.07, 0.05, 0.045)
const BLANC := Color(0.95, 0.94, 0.91)
const ORANGE := Color(0.97, 0.5, 0.05)
const OR := Color(0.98, 0.72, 0.18)


static func _bloc(p: Node3D, taille: Vector3, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := LP.box(taille, c, pos)
	p.add_child(m)
	return m


static func _cyl(p: Node3D, haut: float, bas: float, h: float, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := LP.cylinder(haut, bas, h, c, pos, 14)
	p.add_child(m)
	return m


static func _boule(p: Node3D, r: float, c: Color, pos: Vector3, echelle := Vector3.ONE) -> MeshInstance3D:
	var m := LP.sphere(r, c, pos, 12)
	m.scale = echelle
	p.add_child(m)
	return m


# Remplit le modèle et renvoie les jambes et les bras (pour l'animation de marche).
static func construire(modele: Node3D) -> Dictionary:
	# le buste doit rester le premier enfant
	var buste := _cyl(modele, 0.34, 0.25, 0.66, BLANC, Vector3(0, 1.15, 0))
	buste.scale.z = 0.62
	buste.set_meta("haut", true)
	var bassin := _cyl(modele, 0.255, 0.26, 0.14, BLANC, Vector3(0, 0.8, 0))
	bassin.scale.z = 0.66
	_cyl(modele, 0.262, 0.262, 0.05, ORANGE, Vector3(0, 0.85, 0)).scale.z = 0.66

	# bande brodée devant, avec ses triangles dorés
	var bande := Node3D.new()
	bande.position = Vector3(0, 1.14, -0.19)
	bande.rotation.x = -0.085
	modele.add_child(bande)
	_bloc(bande, Vector3(0.17, 0.6, 0.03), ORANGE, Vector3.ZERO)
	for x in [-0.1, 0.1]:
		_bloc(bande, Vector3(0.018, 0.6, 0.032), OR, Vector3(x, 0, 0))
	for i in 5:
		var t := MeshInstance3D.new()
		var prisme := PrismMesh.new()
		prisme.size = Vector3(0.11, 0.075, 0.012)
		t.mesh = prisme
		t.material_override = LP.material(BLANC if i % 2 == 0 else OR)
		t.position = Vector3(0, -0.24 + i * 0.11, -0.022)
		bande.add_child(t)

	# cou, col montant et collier de perles
	_cyl(modele, 0.09, 0.1, 0.14, PEAU, Vector3(0, 1.52, 0))
	var col := _cyl(modele, 0.12, 0.14, 0.09, BLANC, Vector3(0, 1.49, 0))
	col.set_meta("haut", true)
	for i in 18:
		var a := TAU * i / 18.0
		var devant := maxf(cos(a), 0.0)
		_boule(modele, 0.044, ORANGE if i % 3 else OR,
			Vector3(sin(a) * 0.2, 1.485 - devant * devant * 0.14, -cos(a) * (0.14 + devant * 0.125)))

	_tete(modele)

	var jambes := []
	for x in [-0.135, 0.135]:
		var jambe := Node3D.new()
		jambe.position = Vector3(x, 0.8, 0)
		modele.add_child(jambe)
		_cyl(jambe, 0.125, 0.1, 0.66, BLANC, Vector3(0, -0.34, 0))
		_cyl(jambe, 0.108, 0.108, 0.05, ORANGE, Vector3(0, -0.65, 0))
		_bloc(jambe, Vector3(0.2, 0.1, 0.32), ORANGE, Vector3(0, -0.73, -0.05))
		_bloc(jambe, Vector3(0.21, 0.035, 0.33), BLANC, Vector3(0, -0.782, -0.05))
		_boule(jambe, 0.1, ORANGE, Vector3(0, -0.73, -0.2), Vector3(1, 0.55, 0.8))
		jambes.append(jambe)

	var bras := []
	for cote in [-1.0, 1.0]:
		var membre := Node3D.new()
		membre.position = Vector3(cote * 0.39, 1.4, 0)
		modele.add_child(membre)
		_boule(membre, 0.12, BLANC, Vector3.ZERO).set_meta("haut", true)
		var manche := _cyl(membre, 0.11, 0.085, 0.48, BLANC, Vector3(cote * 0.03, -0.24, 0))
		manche.rotation.z = cote * 0.12
		manche.set_meta("haut", true)
		_cyl(membre, 0.094, 0.094, 0.07, ORANGE, Vector3(cote * 0.06, -0.48, 0)).rotation.z = cote * 0.12
		_boule(membre, 0.11, PEAU, Vector3(cote * 0.075, -0.59, 0), Vector3(1, 1.05, 1.1))
		_boule(membre, 0.045, PEAU, Vector3(cote * 0.03, -0.58, -0.11))
		bras.append(membre)

	# moins d'objets à dessiner : chaque membre devient une poignée de pièces
	for partie in modele.get_children():
		if partie.get_child_count() > 0 and not partie is MeshInstance3D:
			Optimiseur.regrouper(partie, false)
	return {"jambes": jambes, "bras": bras}


static func _tete(modele: Node3D) -> void:
	var t := Node3D.new()
	t.position = Vector3(0, 1.76, 0)
	modele.add_child(t)
	_boule(t, 0.22, PEAU, Vector3.ZERO, Vector3(1, 1.08, 0.98))
	for cote in [-1.0, 1.0]:
		_boule(t, 0.05, PEAU, Vector3(cote * 0.22, 0, 0.01), Vector3(0.7, 1.1, 0.9))
		_boule(t, 0.042, BLANC, Vector3(cote * 0.08, 0.025, -0.196), Vector3(1.1, 0.95, 0.5))
		_boule(t, 0.024, CHEVEUX, Vector3(cote * 0.078, 0.022, -0.218), Vector3(1, 1, 0.5))
		var sourcil := _bloc(t, Vector3(0.095, 0.024, 0.02), CHEVEUX, Vector3(cote * 0.085, 0.085, -0.208))
		sourcil.rotation.z = cote * 0.16
	_boule(t, 0.035, PEAU.darkened(0.1), Vector3(0, -0.025, -0.22), Vector3(1.15, 0.9, 0.9))

	# barbe taillée, moustache et sourire
	for i in 11:
		var a := -1.25 + i * 0.25
		_boule(t, 0.055, CHEVEUX, Vector3(sin(a) * 0.19, -0.11 - cos(a) * 0.085, -cos(a) * 0.15),
			Vector3(1, 0.9, 0.8))
	_bloc(t, Vector3(0.11, 0.022, 0.02), CHEVEUX, Vector3(0, -0.068, -0.215))
	_bloc(t, Vector3(0.09, 0.032, 0.012), BLANC, Vector3(0, -0.098, -0.21))
	for cote in [-1.0, 1.0]: # coins relevés : il sourit
		var coin := _bloc(t, Vector3(0.04, 0.02, 0.012), BLANC, Vector3(cote * 0.056, -0.088, -0.207))
		coin.rotation.z = cote * 0.6

	# cheveux : calotte et boucles
	_boule(t, 0.215, CHEVEUX, Vector3(0, 0.07, 0.035), Vector3(1.04, 0.95, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		# répartition régulière sur le dessus et l'arrière de la tête
		var y := 1.0 - 1.35 * (i + 0.5) / 90.0
		var r := sqrt(1.0 - y * y)
		var a := i * 2.39996
		var d := Vector3(cos(a) * r, y, sin(a) * r)
		if d.z < -0.45 and d.y < 0.75: # visage dégagé
			continue
		var pos := d * 0.232 + Vector3(0, 0.055, 0.02)
		pos.y += 0.06 * maxf(d.y - 0.55, 0.0) / 0.45 # plus de volume sur le dessus
		_boule(t, rng.randf_range(0.046, 0.058), CHEVEUX, pos)
