extends Node3D
# Personnage : models/perso.fbx (ou perso.gltf)
# Animations : chaque fichier .fbx ajouté dans models/animations est chargé tout seul.
# Noms reconnus : repos.fbx, marche.fbx, course.fbx, assis.fbx
# Les autres (danse.fbx, salut.fbx...) se jouent avec le bouton "Animation".

const DOSSIER := "res://models/animations/"
var decalage_y := 0.0   # ex. -0.9 si le personnage flotte

var joueur: CharacterBody3D
var anim: AnimationPlayer
var extras: Array[String] = []
var numero := -1
var en_extra := ""
var bouton: Button

func _ready() -> void:
	joueur = get_parent() as CharacterBody3D
	var chemin := ""
	for c in ["res://models/perso.fbx", "res://models/perso.gltf"]:
		if ResourceLoader.exists(c):
			chemin = c
			break
	if joueur == null or chemin == "":
		push_warning("perso_anime : joueur ou modèle introuvable")
		set_physics_process(false)
		return
	for m in joueur.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	var modele: Node3D = load(chemin).instantiate()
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

func _charger_animations() -> void:
	var lib := AnimationLibrary.new()
	anim.add_animation_library("extra", lib)
	var dossier := DirAccess.open(DOSSIER)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		var f := fichier.trim_suffix(".import").trim_suffix(".remap")
		var nom := f.get_basename().to_lower()
		if f.get_extension().to_lower() != "fbx" or lib.has_animation(nom):
			continue
		var scene: Node = load(DOSSIER + f).instantiate()
		var sources := scene.find_children("*", "AnimationPlayer", true, false)
		if not sources.is_empty():
			var liste: PackedStringArray = sources[0].get_animation_list()
			for a in liste:
				if a != "RESET":
					var copie: Animation = sources[0].get_animation(a).duplicate()
					copie.loop_mode = Animation.LOOP_LINEAR
					lib.add_animation(nom, copie)
					if not nom in ["repos", "marche", "course", "assis"]:
						extras.append(nom)
					break
		scene.free()

func _creer_bouton() -> void:
	if extras.is_empty():
		return
	var calque := CanvasLayer.new()
	calque.layer = 21
	add_child(calque)
	bouton = Button.new()
	bouton.text = "Animation"
	bouton.position = Vector2(20, 120)
	bouton.custom_minimum_size = Vector2(220, 70)
	bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(bouton)

func _input(event: InputEvent) -> void:
	if bouton and event is InputEventScreenTouch and event.pressed:
		if bouton.get_global_rect().has_point(event.position):
			numero = (numero + 1) % extras.size()
			en_extra = extras[numero]
			bouton.text = en_extra
			get_viewport().set_input_as_handled()

func _physics_process(_delta: float) -> void:
	var v := Vector2(joueur.velocity.x, joueur.velocity.z)
	var etat := "repos"
	if not joueur.is_physics_processing():
		etat = "assis"
	elif v.length() > 0.2:
		etat = "course" if v.length() > 4.0 else "marche"
		global_rotation.y = atan2(v.x, v.y)
		en_extra = ""
	elif en_extra != "":
		etat = en_extra
	var nom := "extra/" + etat
	if anim.has_animation(nom) and anim.current_animation != nom:
		anim.play(nom, 0.2)
