extends Node3D
# Personnage : models/perso.fbx, sinon le premier fichier 3D trouvé dans models.
# Ses animations Idle / Walk / Run servent de repos, marche et course.
# Chaque .fbx de models/animations (Mixamo) est adapté tout seul à son squelette ;
# ils se jouent avec le bouton "Animation".

const DOSSIER := "res://models/animations/"
const IMAGES_PAR_SECONDE := 30.0
const DE_BASE := {"idle": "repos", "walk": "marche", "run": "course"}
# fichiers déjà couverts par le personnage lui-même
const DOUBLONS := ["idle", "walking"]
const ASSIS := "sitting talking"
const TITRES := {"rumba dancing": "Danser", "sitting talking": "Discuter assis", "sitting rubbing arm": "Se frotter le bras",
	"falling": "Tomber", "hit by car": "Renversé", "laying breathless": "Allongé", "standing": "Debout",
	"gathering objects": "Ramasser", "grabbing pistol": "Dégainer", "carrying turn": "Porter",
	"climbing down": "Descendre", "jumping down": "Sauter en bas", "action idle to standing idle": "Se détendre"}
var decalage_y := 0.0   # ex. -0.9 si le personnage flotte

var joueur: CharacterBody3D
var anim: AnimationPlayer
var squelette: Skeleton3D
var extras: Array[String] = []
var numero := -1
var en_extra := ""
var bouton: Button
var _maison: Node


func _ready() -> void:
	joueur = get_parent() as CharacterBody3D
	var chemin := _trouver_modele()
	if joueur == null or chemin == "":
		push_warning("perso_anime : joueur ou modèle introuvable")
		set_physics_process(false)
		return
	var modele: Node3D = load(chemin).instantiate()
	var squelettes := modele.find_children("*", "Skeleton3D", true, false)
	if squelettes.is_empty():
		push_warning("perso_anime : le modèle n'a pas de squelette")
		modele.free()
		set_physics_process(false)
		return
	squelette = squelettes[0]
	for m in joueur.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	add_child(modele)
	position.y = decalage_y
	var lecteurs := modele.find_children("*", "AnimationPlayer", true, false)
	if lecteurs.is_empty():
		anim = AnimationPlayer.new()
		modele.add_child(anim)
	else:
		anim = lecteurs[0]
	_charger_animations()
	_creer_bouton()


func _trouver_modele() -> String:
	if ResourceLoader.exists("res://models/perso.fbx"):
		return "res://models/perso.fbx"
	var dossier := DirAccess.open("res://models/")
	if dossier == null:
		return ""
	for fichier in dossier.get_files():
		var f := fichier.trim_suffix(".import").trim_suffix(".remap")
		if f.get_extension().to_lower() in ["fbx", "gltf", "glb"]:
			return "res://models/" + f
	return ""


func _charger_animations() -> void:
	var lib := AnimationLibrary.new()
	anim.add_animation_library("extra", lib)
	# les animations livrées avec le personnage
	for a in anim.get_animation_list():
		var cle := String(a).to_lower()
		if DE_BASE.has(cle):
			var copie: Animation = anim.get_animation(a).duplicate()
			copie.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(DE_BASE[cle], copie)
	var dossier := DirAccess.open(DOSSIER)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		var f := fichier.trim_suffix(".import").trim_suffix(".remap")
		var nom := f.get_basename().to_lower()
		if f.get_extension().to_lower() != "fbx" or nom in DOUBLONS or lib.has_animation(nom):
			continue
		var scene: Node = load(DOSSIER + f).instantiate()
		var copie := _adapter(scene)
		scene.free()
		if copie == null:
			continue
		if nom == ASSIS:
			lib.add_animation("assis", copie)
		lib.add_animation(nom, copie)
		extras.append(nom)


# transformation d'un nœud par rapport à la racine de sa scène
func _jusqu_a(noeud: Node3D, racine: Node) -> Transform3D:
	var t := noeud.transform
	var p := noeud.get_parent()
	while p != racine and p != null:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t


# Recopie une animation d'un squelette sur un autre : on reproduit, os par os,
# la rotation par rapport à la pose de repos.
func _adapter(scene: Node) -> Animation:
	var lecteurs := scene.find_children("*", "AnimationPlayer", true, false)
	var squelettes := scene.find_children("*", "Skeleton3D", true, false)
	if lecteurs.is_empty() or squelettes.is_empty():
		return null
	var source: Skeleton3D = squelettes[0]
	var origine: Animation = null
	for a in lecteurs[0].get_animation_list():
		if a != "RESET":
			origine = lecteurs[0].get_animation(a)
			break
	if origine == null:
		return null

	var pistes_rot := {} # os de la source -> piste
	var piste_hanches := -1
	for i in origine.get_track_count():
		var os := source.find_bone(String(origine.track_get_path(i).get_concatenated_subnames()))
		if os < 0:
			continue
		if origine.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			pistes_rot[os] = i
		elif origine.track_get_type(i) == Animation.TYPE_POSITION_3D and source.get_bone_name(os).ends_with("Hips"):
			piste_hanches = i

	var n_s := _jusqu_a(source, scene)
	var n_t := _jusqu_a(squelette, anim.get_parent())
	var base_s := n_s.basis.get_rotation_quaternion()
	var base_t := n_t.basis.get_rotation_quaternion()
	var paire := {} # os du personnage -> os de la source
	for i in squelette.get_bone_count():
		var nom := squelette.get_bone_name(i).trim_prefix("mixamorig_")
		for essai in ["mixamorig_" + nom, "mixamorig:" + nom, nom]:
			var os := source.find_bone(essai)
			if os >= 0:
				paire[i] = os
				break
	if paire.is_empty():
		return null

	var resultat := Animation.new()
	resultat.length = origine.length
	resultat.loop_mode = Animation.LOOP_LINEAR
	var chemin := String(anim.get_node(anim.root_node).get_path_to(squelette))
	var pistes := {}
	for i in paire:
		var piste := resultat.add_track(Animation.TYPE_ROTATION_3D)
		resultat.track_set_path(piste, NodePath(chemin + ":" + squelette.get_bone_name(i)))
		pistes[i] = piste

	var hanches := -1
	var piste_pos := -1
	for i in paire:
		if squelette.get_bone_name(i).ends_with("Hips"):
			hanches = i
	if hanches >= 0 and piste_hanches >= 0:
		piste_pos = resultat.add_track(Animation.TYPE_POSITION_3D)
		resultat.track_set_path(piste_pos, NodePath(chemin + ":" + squelette.get_bone_name(hanches)))

	var images := int(ceil(origine.length * IMAGES_PAR_SECONDE)) + 1
	for k in images:
		var temps := minf(k / IMAGES_PAR_SECONDE, origine.length)
		var glob_s: Array[Quaternion] = []
		for os in source.get_bone_count():
			var local := source.get_bone_rest(os).basis.get_rotation_quaternion()
			if pistes_rot.has(os):
				local = origine.rotation_track_interpolate(pistes_rot[os], temps)
			var parent := source.get_bone_parent(os)
			glob_s.append((base_s if parent < 0 else glob_s[parent]) * local)
		var glob_t: Array[Quaternion] = []
		for os in squelette.get_bone_count():
			var parent := squelette.get_bone_parent(os)
			var du_parent := base_t if parent < 0 else glob_t[parent]
			var monde := du_parent * squelette.get_bone_rest(os).basis.get_rotation_quaternion()
			if paire.has(os):
				var s: int = paire[os]
				var repos_s := base_s * source.get_bone_global_rest(s).basis.get_rotation_quaternion()
				var repos_t := base_t * squelette.get_bone_global_rest(os).basis.get_rotation_quaternion()
				monde = glob_s[s] * repos_s.inverse() * repos_t
				resultat.rotation_track_insert_key(pistes[os], temps, (du_parent.inverse() * monde).normalized())
			glob_t.append(monde.normalized())
		if piste_pos >= 0: # hauteur des hanches, à l'échelle du personnage
			var s: int = paire[hanches]
			var repos_s := n_s * source.get_bone_rest(s).origin
			var repos_t := n_t * squelette.get_bone_rest(hanches).origin
			var ecart: Vector3 = n_s * origine.position_track_interpolate(piste_hanches, temps) - repos_s
			ecart.x = 0.0 # sur place : c'est le joueur qui se déplace
			ecart.z = 0.0
			resultat.position_track_insert_key(piste_pos, temps,
				n_t.affine_inverse() * (repos_t + ecart * (repos_t.y / repos_s.y)))
	return resultat


func _creer_bouton() -> void:
	if extras.is_empty():
		return
	var calque := CanvasLayer.new()
	calque.layer = 6
	add_child(calque)
	bouton = Button.new()
	bouton.text = "Animation"
	bouton.position = Vector2(30, 196) # sous le bouton HISTOIRE
	bouton.custom_minimum_size = Vector2(170, 54)
	bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(bouton)


func _input(event: InputEvent) -> void:
	if bouton and bouton.visible and event is InputEventScreenTouch and event.pressed:
		if bouton.get_global_rect().has_point(event.position):
			numero = (numero + 1) % extras.size()
			en_extra = extras[numero]
			bouton.text = TITRES.get(en_extra, en_extra)
			get_viewport().set_input_as_handled()


func _assis_a_la_maison() -> bool:
	if _maison == null:
		for n in joueur.get_parent().get_children():
			if n.get_script() != null and n.get_script().resource_path.ends_with("/maison.gd"):
				_maison = n
	return _maison != null and _maison.get("assis") == true


func _physics_process(_delta: float) -> void:
	var commandes = joueur.get("controls")
	if bouton and commandes != null:
		bouton.visible = not commandes.menu_open and not commandes.get("dialogue")
	var v := Vector2(joueur.velocity.x, joueur.velocity.z)
	var etat := "repos"
	if _assis_a_la_maison():
		etat = "assis"
	elif v.length() > 0.2 and joueur.is_physics_processing():
		etat = "course" if v.length() > 4.0 else "marche"
		global_rotation.y = atan2(v.x, v.y)
		en_extra = ""
	elif en_extra != "":
		etat = en_extra
	var nom := "extra/" + etat
	if anim.has_animation(nom) and anim.current_animation != nom:
		anim.play(nom, 0.2)
