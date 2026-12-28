extends RefCounted
# Charge un modèle .glb, le met à la bonne hauteur et lance son animation.

static func charger(parent: Node3D, chemin: String, hauteur: float) -> Node3D:
	if not ResourceLoader.exists(chemin):
		push_warning("Modèle introuvable : " + chemin)
		return null
	var modele: Node3D = (load(chemin) as PackedScene).instantiate()
	parent.add_child(modele)
	var boite := AABB()
	var premier := true
	for mesh in modele.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = mesh.transform
		var p: Node = mesh.get_parent()
		while p != modele:
			if p is Node3D:
				t = p.transform * t
			p = p.get_parent()
		var b: AABB = t * mesh.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	if boite.size.y > 0.0:
		var echelle := hauteur / boite.size.y
		modele.scale *= echelle
		modele.position.y = -boite.position.y * echelle
	for anim in modele.find_children("*", "AnimationPlayer", true, false):
		var noms: PackedStringArray = anim.get_animation_list()
		if noms.size() > 0:
			var choix := noms[0]
			for nom in noms:
				if "idle" in nom.to_lower():
					choix = nom
					break
			anim.get_animation(choix).loop_mode = Animation.LOOP_LINEAR
			anim.play(choix)
	return modele
