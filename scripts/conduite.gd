extends Node
## Permet de monter dans les voitures et de les conduire.
## Joystick : haut = avancer, bas = freiner puis reculer, gauche/droite = tourner.
## VITESSE = accélérer plus fort, SAUT = freiner.

const Icones = preload("res://scripts/icones.gd")
const VITESSE_MAX := 16.0
const VITESSE_BOOST := 26.0
const VITESSE_RECUL := 6.0

var _joueur: CharacterBody3D
var _commandes: Control

var _voiture: Node3D          # voiture conduite (null = à pied)
var _proche: Node3D           # voiture à portée
var _chassis: CharacterBody3D # sert aux collisions avec les murs
var _camera: Camera3D
var _bouton: Control
var _decalage := 0.0          # sens du modèle (vehicles.gd regarde vers +X)
var _cap := 0.0
var _vitesse := 0.0
var _taille := Vector3(2, 1.6, 4.4)


func _ready() -> void:
	_joueur = get_parent().get_node("Player")
	_commandes = _joueur.controls

	var calque := CanvasLayer.new()
	calque.layer = 5
	add_child(calque)
	_bouton = Control.new()
	_bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bouton.draw.connect(_dessiner)
	calque.add_child(_bouton)

	_camera = Camera3D.new()
	_camera.far = 220.0
	_camera.fov = 70.0
	add_child(_camera)


func _rect_bouton() -> Rect2:
	var ecran := _bouton.get_viewport_rect().size
	return Rect2(ecran.x / 2.0 - 50.0, 100.0, 100.0, 100.0)


func _dessiner() -> void:
	if _commandes.menu_open:
		return
	if _voiture != null:
		var ecran := _bouton.get_viewport_rect().size
		Icones.compteur(_bouton, Vector2(ecran.x / 2.0, ecran.y - 115.0),
			absf(_vitesse) * 3.6, VITESSE_BOOST * 3.6, _vitesse < -0.3)
	elif _proche == null:
		return
	var r := _rect_bouton()
	Icones.voiture(_bouton, r, _voiture != null)
	if _commandes.pc: # rappel de la touche du clavier
		_bouton.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y + 26),
			"E", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color.WHITE)


func _input(event: InputEvent) -> void:
	var appui: bool = event is InputEventScreenTouch and event.pressed and _rect_bouton().has_point(event.position)
	var clavier: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	if not (appui or clavier):
		return
	if _voiture != null:
		_descendre()
	elif _proche != null:
		_monter(_proche)
	else:
		return
	get_viewport().set_input_as_handled()


func _toutes_les_voitures() -> Array:
	var ville := get_parent().get_node_or_null("City")
	return ville.get("_cars") if ville != null else []


func _process(_delta: float) -> void:
	_proche = null
	if _voiture == null:
		var meilleure := 4.5
		for v in _toutes_les_voitures():
			var d: float = _joueur.global_position.distance_to(v.global_position)
			var portee := 4.5 if not v.has_meta("longueur") else float(v.get_meta("longueur")) / 2.0 + 2.5
			if d < portee and d - portee + 4.5 < meilleure:
				meilleure = d - portee + 4.5
				_proche = v
	_bouton.queue_redraw()


func _mesurer(noeud: Node3D, place: Transform3D, total: Array) -> void:
	for enfant in noeud.get_children():
		if not enfant is Node3D:
			continue
		var t: Transform3D = place * enfant.transform
		if enfant is MeshInstance3D:
			var bloc: AABB = t * enfant.get_aabb()
			total[0] = bloc if total[0] == null else total[0].merge(bloc)
		_mesurer(enfant, t, total)


func _monter(voiture: Node3D) -> void:
	_voiture = voiture
	_proche = null
	_vitesse = 0.0

	# La voiture n'obéit plus à la circulation automatique.
	_decalage = -PI / 2.0 if voiture.has_node("Modele") else 0.0
	voiture.set_process(false)
	for enfant in get_parent().get_children():
		var script: Script = enfant.get_script()
		if script != null and script.resource_path.ends_with("vehicles.gd"):
			var trajets: Array = enfant.get("_data")
			for i in range(trajets.size() - 1, -1, -1):
				if trajets[i][0] == voiture:
					trajets.remove_at(i)
	_cap = voiture.rotation.y + _decalage

	var total := [null]
	_mesurer(voiture, Transform3D(Basis(Vector3.UP, -_decalage), Vector3.ZERO), total)
	if total[0] != null:
		_taille = total[0].size

	_chassis = CharacterBody3D.new()
	_chassis.collision_layer = 4
	_chassis.collision_mask = 1
	_chassis.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(_taille.x * 0.9, 0.8, _taille.z * 0.95)
	forme.shape = boite
	forme.position.y = 1.0
	_chassis.add_child(forme)
	add_child(_chassis)
	_chassis.global_position = voiture.global_position
	_chassis.rotation.y = _cap
	if voiture is PhysicsBody3D:
		_chassis.add_collision_exception_with(voiture)

	_joueur.visible = false
	_joueur.set_physics_process(false)
	_joueur.collision_layer = 0
	_joueur.collision_mask = 0

	_camera.global_position = voiture.global_position + _position_camera()
	_camera.current = true


func _position_camera() -> Vector3:
	var recul := 5.0 + _taille.z * 0.8
	return Basis(Vector3.UP, _cap) * Vector3(0, 0, recul) + Vector3(0, 2.0 + _taille.y, 0)


## Hauteur du sol sous un point (null s'il n'y a rien).
func _sol(point: Vector3) -> Variant:
	var rayon := PhysicsRayQueryParameters3D.create(point + Vector3(0, 1.6, 0), point + Vector3(0, -12, 0), 1)
	var exclus: Array[RID] = [_chassis.get_rid()]
	if _voiture is PhysicsBody3D:
		exclus.append(_voiture.get_rid())
	rayon.exclude = exclus
	var touche := _chassis.get_world_3d().direct_space_state.intersect_ray(rayon)
	return touche.position.y if touche else null


func _physics_process(delta: float) -> void:
	if _voiture == null:
		return

	var manche: Vector2 = _joueur._read_move()
	var gaz := -manche.y
	var maxi := VITESSE_BOOST if _commandes.sprint_held else VITESSE_MAX
	var frein: bool = _commandes._jump_touch != -1 or Input.is_key_pressed(KEY_SPACE)
	_commandes.consume_jump()

	if frein:
		_vitesse = move_toward(_vitesse, 0.0, 30.0 * delta)
	elif gaz > 0.15:
		_vitesse = move_toward(_vitesse, maxi * gaz, (26.0 if _vitesse < 0.0 else 9.0) * delta)
	elif gaz < -0.15:
		_vitesse = move_toward(_vitesse, VITESSE_RECUL * gaz, (22.0 if _vitesse > 0.0 else 6.0) * delta)
	else:
		_vitesse = move_toward(_vitesse, 0.0, 6.0 * delta)

	# On ne tourne que si la voiture roule.
	var volant := -manche.x if absf(manche.x) > 0.12 else 0.0
	_cap += volant * 1.8 * clampf(_vitesse / 6.0, -1.0, 1.0) * delta

	var avant := Basis(Vector3.UP, _cap) * Vector3.FORWARD
	var depart := _chassis.global_position
	_chassis.rotation.y = _cap
	_chassis.velocity = avant * _vitesse
	_chassis.move_and_slide()
	if _chassis.get_slide_collision_count() > 0:
		var reel := (_chassis.global_position - depart).dot(avant) / delta
		_vitesse = reel if absf(reel) < absf(_vitesse) else _vitesse

	var position := _chassis.global_position
	var hauteur = _sol(position)
	if hauteur == null or hauteur < -0.5 or hauteur - depart.y > 0.9: # eau ou obstacle
		position = depart
		_vitesse = 0.0
		hauteur = depart.y
	position.y = move_toward(depart.y, hauteur, 14.0 * delta)
	_chassis.global_position = position

	# Inclinaison dans les pentes du pont
	var demi := _taille.z * 0.4
	var devant = _sol(position + avant * demi)
	var derriere = _sol(position - avant * demi)
	var pente := 0.0
	if devant != null and derriere != null and absf(devant - derriere) < demi:
		pente = atan2(devant - derriere, demi * 2.0)

	_voiture.global_transform = Transform3D(
		Basis(Vector3.UP, _cap) * Basis(Vector3.RIGHT, pente) * Basis(Vector3.UP, -_decalage), position)
	var modele := _voiture.get_node_or_null("Modele")
	if modele != null:
		modele.faire_tourner_roues(_vitesse, delta)

	_joueur.global_position = position
	var souple := 1.0 - exp(-7.0 * delta)
	_camera.global_position = _camera.global_position.lerp(position + _position_camera(), souple)
	_camera.look_at(position + Vector3(0, 1.4, 0))


func _descendre() -> void:
	if absf(_vitesse) > 4.0: # trop vite pour descendre
		return
	var base := Basis(Vector3.UP, _cap)
	var cote := _taille.x / 2.0 + 0.9
	var essais := [Vector3(-cote, 0, 0), Vector3(cote, 0, 0), Vector3(0, 0, _taille.z / 2.0 + 1.0), Vector3(0, 0, -_taille.z / 2.0 - 1.0)]
	var sortie := _voiture.global_position + Vector3(0, _taille.y + 0.5, 0) # à défaut : sur le toit

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = capsule
	test.collision_mask = 1
	for e in essais:
		var p: Vector3 = _voiture.global_position + base * e
		var h = _sol(p)
		if h == null or h < -0.5:
			continue
		p.y = h
		test.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
		if _chassis.get_world_3d().direct_space_state.intersect_shape(test, 1).is_empty():
			sortie = p + Vector3(0, 0.15, 0)
			break

	_chassis.queue_free()
	_chassis = null
	_voiture = null

	_joueur.global_position = sortie
	_joueur.velocity = Vector3.ZERO
	_joueur.set("_yaw", _cap)
	_joueur.visible = true
	_joueur.collision_layer = 2
	_joueur.collision_mask = 1
	_joueur.set_physics_process(true)
	_joueur.get("_camera").current = true
