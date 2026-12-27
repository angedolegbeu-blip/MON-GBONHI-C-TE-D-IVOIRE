extends RefCounted
## Fluidité : réunit les petites pièces immobiles de même matière en un seul objet par zone,
## pour que la carte graphique ait beaucoup moins d'objets à dessiner.

const ZONE := 60.0 # taille d'une zone en mètres


# racine : le décor à regrouper. Les éléments qui ont leur propre script (voitures...) sont laissés.
static func regrouper(racine: Node3D, recursif := true, portee := 0.0) -> void:
	var pieces: Array = []
	_chercher(racine, Transform3D.IDENTITY, pieces, recursif)
	var groupes := {}
	for piece in pieces:
		var objet: MeshInstance3D = piece[0]
		var place: Transform3D = piece[1]
		var zone := Vector2i((place.origin.x / ZONE) as int, (place.origin.z / ZONE) as int)
		var cle := [objet.material_override, zone]
		if not groupes.has(cle):
			groupes[cle] = []
		groupes[cle].append(piece)
	for cle in groupes:
		var liste: Array = groupes[cle]
		if liste.size() < 2:
			continue
		var outil := SurfaceTool.new()
		for piece in liste:
			outil.append_from(piece[0].mesh, 0, piece[1])
		var ensemble := MeshInstance3D.new()
		ensemble.mesh = outil.commit()
		ensemble.material_override = cle[0]
		ensemble.visibility_range_end = portee
		racine.add_child(ensemble)
		for piece in liste:
			_retirer(racine, piece[0], piece[1])


static func _chercher(noeud: Node3D, place: Transform3D, pieces: Array, recursif: bool) -> void:
	for enfant in noeud.get_children():
		if not enfant is Node3D or enfant.get_script() != null or not enfant.visible:
			continue
		var t: Transform3D = place * enfant.transform
		if enfant is MeshInstance3D and _regroupable(enfant):
			pieces.append([enfant, t])
		if recursif:
			_chercher(enfant, t, pieces, true)


static func _regroupable(objet: MeshInstance3D) -> bool:
	if objet.mesh == null or objet.mesh.get_surface_count() != 1 or objet.has_meta("haut"):
		return false
	var m := objet.material_override as StandardMaterial3D # les vitres animées (shader) restent à part
	if m == null or m.albedo_texture != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	var taille := objet.mesh.get_aabb().size
	return maxf(taille.x, taille.z) < ZONE # sol et eau restent à part


# Supprime la pièce d'origine, mais garde ce qu'elle portait (collisions).
static func _retirer(racine: Node3D, objet: MeshInstance3D, place: Transform3D) -> void:
	for enfant in objet.get_children():
		if enfant is Node3D:
			var t: Transform3D = place * enfant.transform
			objet.remove_child(enfant)
			if enfant is CollisionObject3D and enfant.get_child_count() == 0:
				enfant.queue_free() # corps vide, inutile
				continue
			enfant.transform = t
			racine.add_child(enfant)
	objet.mesh = null
	if objet.get_child_count() == 0 and objet.get_parent() != null:
		objet.get_parent().remove_child(objet)
		objet.queue_free()


# Les petits objets ne sont plus dessinés quand ils sont loin (on ne les distingue pas).
static func limiter_distance(racine: Node) -> void:
	if racine.name == "Player":
		return
	var objet := racine as MeshInstance3D
	if objet != null and objet.mesh != null and objet.visibility_range_end == 0.0:
		var taille := (objet.global_transform * objet.mesh.get_aabb()).size
		var grand := maxf(taille.x, maxf(taille.y, taille.z))
		if grand < 1.5:
			objet.visibility_range_end = 90.0
		elif grand < 5.0:
			objet.visibility_range_end = 170.0
	for enfant in racine.get_children():
		limiter_distance(enfant)
