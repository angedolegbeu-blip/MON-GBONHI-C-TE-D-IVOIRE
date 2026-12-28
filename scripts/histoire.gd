extends Node3D
## Mode histoire « La Chute et le Trône » : l'histoire de Koffi.
## Mission 1, « La dernière nuit » : fête, panne de courant, infiltration contre la montre.
## La progression est sauvegardée dans user://koffi.cfg.

const LP = preload("res://scripts/lowpoly.gd")
const Vehicule = preload("res://scripts/vehicule.gd")
const SAUVEGARDE := "user://koffi.cfg"

enum { AUCUNE, FETE, EVASION, SUITE }

const BARAQUE_POS := Vector3(-360, 0, 42)
const LAVAGE_POS := Vector3(-309, 0, 62)
const PATRON_POS := Vector3(-316, 0, 50)
const COMMISSARIAT := Vector3(-309, 0, -62)
const VOITURES := [Vector3(-309, 0, 55), Vector3(-309, 0, 62), Vector3(-309, 0, 69)]

# mission 1 : le jardin de la villa
const DEPART := Vector3(70, 0.3, -28)
const DJ := Vector3(76, 0, -28)
const CLE := Vector3(86, 0, -45)
const SORTIE := Vector3(89, 0, -9)
const DUREE := 90.0
const PORTEE := 8.5          # portée des lampes des vigiles
const DEMI_ANGLE := 0.56     # demi-ouverture de leur regard (radians)
const RONDES := [
	[Vector3(73, 0, -39), Vector3(87, 0, -39)],
	[Vector3(86, 0, -31), Vector3(72, 0, -21)],
	[Vector3(76, 0, -14), Vector3(88, 0, -18)],
]
const ABRIS := [Vector3(79, 0, -34), Vector3(84, 0, -25), Vector3(76, 0, -20), Vector3(83, 0, -13), Vector3(81, 0, -43)]

var etape := AUCUNE
var libre := false            # jeu libre : pas de mission affichée
var _joueur: CharacterBody3D
var _commandes: Control
var _conduite: Node
var _ui: Control

var _lignes: Array = []       # dialogue en cours : [qui, texte]
var _apres := Callable()      # à faire quand le dialogue est fini
var _panneau_ouvert := false  # choix histoire / jeu libre
var _choix: Array = []        # [texte, action]
var _action := ""             # texte du bouton d'action proposé

var _saletes: Array = []
var _faisceau: MeshInstance3D
var _repere := Node3D.new()
var _fete := Node3D.new()
var _mission := Node3D.new()
var _vigiles: Array = []      # {noeud, a, b, sens, cone}
var _cle_prise := false
var _cle: MeshInstance3D
var _reste := DUREE
var _soupcon := 0.0           # 1 = repéré
var _temps := 0.0


func _ready() -> void:
	_joueur = get_parent().get_node_or_null("Player")
	if _joueur == null:
		return
	_commandes = _joueur.controls
	_decor_baraque()
	_decor_lavage()
	_decor_commissariat()
	_decor_mission1()

	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.7
	cylindre.bottom_radius = 0.7
	cylindre.height = 40.0
	cylindre.radial_segments = 8
	cylindre.cap_top = false
	cylindre.cap_bottom = false
	var lueur := StandardMaterial3D.new()
	lueur.albedo_color = Color(1.0, 0.8, 0.2, 0.3)
	lueur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lueur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lueur.cull_mode = BaseMaterial3D.CULL_DISABLED
	_faisceau = MeshInstance3D.new()
	_faisceau.mesh = cylindre
	_faisceau.material_override = lueur
	_faisceau.add_child(Node.new()) # évite que circulation.gd le rende solide
	add_child(_faisceau)
	_repere.set_meta("nom", "★ Mission")
	_repere.set_meta("couleur", Color(1.0, 0.85, 0.1))
	add_child(_repere)

	var calque := CanvasLayer.new()
	calque.layer = 8
	add_child(calque)
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.draw.connect(_dessiner)
	calque.add_child(_ui)

	_charger()
	if etape == AUCUNE and not libre:
		_ouvrir_panneau()
	elif not libre:
		_reprendre()
	_actualiser()


# ================= histoire : mission 1 =================
func _commencer() -> void:
	libre = false
	etape = FETE
	_preparer_mission()
	_placer_joueur(DEPART, -PI / 2)
	_heure(22.0)
	_sauver()
	_dire([
		["", "MISSION 1 — LA DERNIÈRE NUIT"],
		["", "Cocody. La villa de Koffi est pleine. La musique est forte, les verres sont chers, tout le gbonhi rit."],
		["Serge", "Au patron ! Sans toi, on n'est rien, Koffi."],
		["Koffi", "Buvez ! Ce soir, c'est moi qui régale. Je vais saluer le DJ."],
	])


func _coupure() -> void:
	_dire([
		["", "La musique s'arrête net. Toutes les lumières s'éteignent."],
		["Téléphone", "Numéro masqué : « Tes comptes sont vides. Ne fais confiance à personne. La clé USB. Maintenant. »"],
		["Koffi", "C'est quoi ça ?… Et ces hommes avec des lampes, ce ne sont pas mes vigiles."],
		["", "Récupère la clé USB au fond du jardin, puis sors par le portail de service. Reste hors des faisceaux. Tu as %d secondes." % int(DUREE)],
	], func():
		_passer(EVASION))


func _preparer_mission() -> void:
	_cle_prise = false
	_reste = DUREE
	_soupcon = 0.0
	for v in _vigiles:
		(v.noeud as Node3D).position = v.a
		v.sens = 1.0


func _echec(raison: String) -> void:
	_dire([["", raison], ["", "Reprends ton souffle. On recommence l'évasion."]], func():
		_preparer_mission()
		_placer_joueur(DJ + Vector3(-3, 0.3, 0), -PI / 2)
		_actualiser())


func _victoire() -> void:
	etape = SUITE
	_commandes.add_money(500)
	_actualiser()
	_dire([
		["", "Par la fenêtre du salon, une dernière image : Serge, assis dans TON fauteuil, qui lève son verre."],
		["Koffi", "Serge… Toi ?"],
		["", "Au matin, les portes se ferment. Les téléphones ne répondent plus. Il reste 500 F dans ta poche."],
		["Koffi", "Hier, ils m'appelaient patron. Aujourd'hui, ils ne connaissent plus mon nom."],
		["", "Djorobiter. Une maison sans toit."],
		["Téléphone", "Numéro masqué : « Regarde qui sourit sur la photo. »"],
		["", "MISSION RÉUSSIE  +500 F — À suivre : « Les portes fermées »"],
	], func():
		_heure(7.0)
		_placer_joueur(BARAQUE_POS + Vector3(-7, 0.3, 0), PI / 2)
		_sauver())
	_sauver()


func _reprendre() -> void:
	match etape:
		FETE, EVASION:
			_commencer.call_deferred()
		SUITE:
			_placer_joueur(BARAQUE_POS + Vector3(-7, 0.3, 0), PI / 2)


func _passer(nouvelle: int) -> void:
	etape = nouvelle
	_sauver()
	_actualiser()


func _heure(h: float) -> void:
	for n in get_parent().find_children("*", "Node", false, false):
		if n.get_script() != null and n.get_script().resource_path.ends_with("/jour_nuit.gd"):
			n.set("heure", h)
			n.call("_appliquer")


# Met le décor et le repère en accord avec l'étape.
func _actualiser() -> void:
	var fete := not libre and etape == FETE
	var evasion := not libre and etape == EVASION
	_fete.visible = fete
	_mission.visible = evasion
	_cle.visible = evasion and not _cle_prise
	# hors mission, abris et vigiles ne gênent personne
	for forme in _mission.find_children("*", "CollisionShape3D", true, false):
		forme.set_deferred("disabled", not evasion)
	for forme in _fete.find_children("*", "CollisionShape3D", true, false):
		forme.set_deferred("disabled", not fete)
	var cible: Variant = _cible()
	_faisceau.visible = cible != null
	if cible != null:
		_faisceau.position = cible + Vector3(0, 22, 0)
		_repere.position = cible
		_repere.add_to_group("lieux")
	else:
		_repere.remove_from_group("lieux")


func _cible() -> Variant:
	if libre:
		return null
	match etape:
		FETE: return DJ
		EVASION: return SORTIE if _cle_prise else CLE
		SUITE: return BARAQUE_POS + Vector3(-5, 0, 0)
	return null


func _objectif() -> String:
	match etape:
		FETE: return "Va saluer le DJ"
		EVASION: return "Sors par le portail de service" if _cle_prise else "Récupère la clé USB"
		SUITE: return "Mission 2 bientôt : explore Djorobiter"
	return ""


# ================= suivi =================
func _voiture_conduite() -> bool:
	if _conduite == null:
		for n in get_parent().get_children():
			if n.get_script() != null and n.get_script().resource_path.ends_with("/conduite.gd"):
				_conduite = n
	return _conduite != null and _conduite.get("_voiture") != null


func _process(delta: float) -> void:
	if _joueur == null:
		return
	_temps += delta
	_action = ""
	if not libre and _lignes.is_empty() and not _panneau_ouvert and not _commandes.menu_open:
		_suivre(delta)
	_ui.queue_redraw()


func _pres(point: Vector3, rayon := 3.0) -> bool:
	var d := _joueur.global_position - point
	return Vector2(d.x, d.z).length() < rayon and not _voiture_conduite()


func _suivre(delta: float) -> void:
	match etape:
		FETE:
			if _pres(DJ, 3.5):
				_coupure()
		EVASION:
			_evasion(delta)


func _evasion(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0:
		_echec("Trop tard : les hommes de Serge ont bouclé le jardin.")
		return
	var vu := false
	for v in _vigiles:
		_patrouiller(v, delta)
		if _voit(v):
			vu = true
	# la jauge monte en une seconde environ, et redescend quand on se cache
	_soupcon = clampf(_soupcon + (delta * 1.1 if vu else -delta * 0.6), 0.0, 1.0)
	if _soupcon >= 1.0:
		_echec("Une lampe en plein visage : « Le voilà ! »")
		return
	if not _cle_prise and _pres(CLE, 1.8):
		_action = "PRENDRE LA CLÉ"
	elif _cle_prise and _pres(SORTIE, 2.5):
		_victoire()


func _patrouiller(v: Dictionary, delta: float) -> void:
	var n: Node3D = v.noeud
	var but: Vector3 = v.b if v.sens > 0.0 else v.a
	var ecart := but - n.position
	# après la clé, les vigiles accélèrent
	var pas := (3.0 if _cle_prise else 2.0) * delta
	if ecart.length() <= pas:
		v.sens = -v.sens
		return
	n.position += ecart.normalized() * pas
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-ecart.x, -ecart.z), minf(delta * 4.0, 1.0))


func _voit(v: Dictionary) -> bool:
	var n: Node3D = v.noeud
	var ecart := _joueur.global_position - n.global_position
	ecart.y = 0.0
	if ecart.length() < 1.3:
		return true
	if ecart.length() > PORTEE or (-n.global_basis.z).angle_to(ecart) > DEMI_ANGLE:
		return false
	# un abri entre le vigile et Koffi le cache
	var rayon := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.3,
			_joueur.global_position + Vector3.UP * 0.9)
	var exclus: Array[RID] = [_joueur.get_rid()]
	for c in n.find_children("*", "StaticBody3D", true, false):
		exclus.append(c.get_rid())
	rayon.exclude = exclus
	return get_world_3d().direct_space_state.intersect_ray(rayon).is_empty()


func _agir() -> void:
	if etape == EVASION and not _cle_prise:
		_cle_prise = true
		_soupcon = 0.0
		_actualiser()
		_dire([["Téléphone", "Numéro masqué : « Bien. Maintenant cours. Ils savent que tu l'as. »"]])


func _figer(oui: bool) -> void:
	if _voiture_conduite():
		return
	_joueur.velocity = Vector3.ZERO
	_joueur.set_physics_process(not oui)


func _placer_joueur(pos: Vector3, lacet: float) -> void:
	_joueur.global_position = pos
	_joueur.velocity = Vector3.ZERO
	_joueur.set("_yaw", lacet)
	var pivot: Node3D = _joueur.get("_pivot")
	if pivot != null:
		pivot.rotation.y = lacet


# ================= dialogues et boutons =================
func _dire(lignes: Array, apres := Callable()) -> void:
	_lignes = lignes.duplicate()
	_apres = apres
	_commandes.dialogue = true
	_commandes.move_vector = Vector2.ZERO
	_commandes.sprint_held = false
	_figer(true)


func _suite() -> void:
	_lignes.pop_front()
	if not _lignes.is_empty():
		return
	_commandes.dialogue = false
	_figer(false)
	var apres := _apres
	_apres = Callable()
	if apres.is_valid():
		apres.call()


func _ouvrir_panneau() -> void:
	_panneau_ouvert = true
	_commandes.dialogue = true
	_choix = []
	if etape != AUCUNE and etape != SUITE and not libre:
		_choix.append(["Continuer l'histoire", _fermer_panneau])
	_choix.append(["Mode histoire : commencer" if etape == AUCUNE else "Recommencer la mission 1", func():
		_fermer_panneau()
		_commencer()
		_actualiser()])
	_choix.append(["Jeu libre", func():
		_fermer_panneau()
		libre = true
		_sauver()
		_actualiser()])


func _fermer_panneau() -> void:
	_panneau_ouvert = false
	_commandes.dialogue = false


func _rect_histoire() -> Rect2:
	return Rect2(30, 130, 170, 54)


func _rect_action() -> Rect2:
	var e := _ui.get_viewport_rect().size
	return Rect2(e.x / 2.0 - 130, e.y - 300, 260, 76)


func _rect_choix(i: int) -> Rect2:
	var e := _ui.get_viewport_rect().size
	return Rect2(e.x / 2.0 - 280, e.y / 2.0 - 90 + i * 96, 560, 78)


func _input(event: InputEvent) -> void:
	if _joueur == null or _commandes.menu_open:
		return
	var toucher: bool = event is InputEventScreenTouch and event.pressed
	var touche := 0
	if event is InputEventKey and event.pressed and not event.echo:
		touche = event.keycode
	if _panneau_ouvert:
		for i in _choix.size():
			if (toucher and _rect_choix(i).has_point(event.position)) or touche == KEY_1 + i:
				_choix[i][1].call()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
	elif not _lignes.is_empty():
		if toucher or touche in [KEY_ENTER, KEY_SPACE, KEY_E]:
			_suite()
		if event is InputEventScreenTouch or event is InputEventScreenDrag or touche in [KEY_ENTER, KEY_SPACE, KEY_E]:
			get_viewport().set_input_as_handled()
	elif _action != "" and ((toucher and _rect_action().has_point(event.position)) or touche == KEY_E):
		_agir()
		get_viewport().set_input_as_handled()
	elif (toucher and _rect_histoire().has_point(event.position)) or touche == KEY_H:
		_ouvrir_panneau()
		get_viewport().set_input_as_handled()


func _cadre(r: Rect2, fond: Color, bord: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fond
	style.border_color = bord
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	_ui.draw_style_box(style, r)


func _ecrire(r: Rect2, texte: String, taille: int, couleur := Color.WHITE) -> void:
	_ui.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.get_center().y + taille * 0.35),
		texte, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, taille, couleur)


func _dessiner() -> void:
	if _commandes.menu_open:
		return
	var e := _ui.get_viewport_rect().size
	var police := ThemeDB.fallback_font
	var or_ := Color(1.0, 0.8, 0.25)
	var fond := Color(0.07, 0.08, 0.13, 0.94)
	if _panneau_ouvert:
		_ui.draw_rect(Rect2(Vector2.ZERO, e), Color(0, 0, 0, 0.65))
		_ecrire(Rect2(0, e.y / 2.0 - 220, e.x, 60), "MON GBONHI", 56, or_)
		_ecrire(Rect2(0, e.y / 2.0 - 155, e.x, 40), "La Chute et le Trône", 30)
		for i in _choix.size():
			_cadre(_rect_choix(i), fond, or_)
			_ecrire(_rect_choix(i), _choix[i][0], 30)
		return
	if not _lignes.is_empty():
		var r := Rect2(e.x / 2.0 - 500, e.y - 250, 1000, 220)
		_cadre(r, fond, or_)
		var qui: String = _lignes[0][0]
		if qui != "":
			_ui.draw_string(police, r.position + Vector2(36, 46), qui, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, or_)
		_ui.draw_multiline_string(police, r.position + Vector2(36, 92 if qui != "" else 70), _lignes[0][1],
			HORIZONTAL_ALIGNMENT_LEFT if qui != "" else HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 72, 28)
		_ui.draw_string(police, r.position + Vector2(0, r.size.y - 16), "Toucher pour continuer  ›",
			HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 30, 20, Color(0.7, 0.72, 0.8))
		return
	_cadre(_rect_histoire(), fond, or_)
	_ecrire(_rect_histoire(), "HISTOIRE", 24)
	if libre:
		return
	var texte := _objectif()
	if texte != "":
		var cible: Variant = _cible()
		if cible != null:
			var d := _joueur.global_position - (cible as Vector3)
			texte += "  —  %d m" % int(Vector2(d.x, d.z).length())
		var large := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 50
		var r := Rect2(e.x / 2.0 - large / 2.0, 105, large, 50)
		_cadre(r, fond, or_)
		_ecrire(r, texte, 24)
	if _action != "":
		_cadre(_rect_action(), Color(0.02, 0.45, 0.28, 0.95), Color.WHITE)
		_ecrire(_rect_action(), _action + ("  (E)" if _commandes.pc else ""), 32)
	if etape == EVASION:
		_ecrire(Rect2(0, 165, e.x, 44), "%d s" % ceili(_reste), 40, Color(1.0, 0.35, 0.3) if _reste < 20.0 else Color.WHITE)
		var r := Rect2(e.x / 2.0 - 150, 218, 300, 22)
		_cadre(r, fond, Color.WHITE)
		_ui.draw_rect(Rect2(r.position + Vector2(5, 5), Vector2((r.size.x - 10) * _soupcon, 12)), Color(1.0, 0.25, 0.15))
		if _soupcon > 0.0:
			_ecrire(Rect2(0, 244, e.x, 30), "ON T'A VU !", 24, Color(1.0, 0.35, 0.3))


# ================= sauvegarde =================
func _sauver() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("histoire", "etape", etape)
	cfg.set_value("histoire", "libre", libre)
	cfg.save(SAUVEGARDE)


func _charger() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAUVEGARDE) != OK:
		return
	etape = cfg.get_value("histoire", "etape", AUCUNE)
	libre = cfg.get_value("histoire", "libre", false)


# ================= décors =================
func _bloc(parent: Node3D, taille: Vector3, couleur: Color, pos: Vector3, solide := false) -> MeshInstance3D:
	var objet := LP.box(taille, couleur, pos)
	parent.add_child(objet)
	if solide:
		var corps := StaticBody3D.new()
		LP.add_box_collider(corps, taille)
		objet.add_child(corps)
	return objet


func _ecriteau(parent: Node3D, texte: String, pos: Vector3, lacet: float, taille := 64) -> void:
	var label := Label3D.new()
	label.text = texte
	label.font_size = taille
	label.pixel_size = 0.01
	label.outline_size = 12
	label.double_sided = false
	label.position = pos
	label.rotation.y = lacet
	label.visibility_range_end = 90.0
	parent.add_child(label)


func _personnage(pos: Vector3, haut: Color, bas: Color, lacet: float, nom := "", parent: Node3D = self) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = lacet
	parent.add_child(p)
	var peau := Color(0.36, 0.22, 0.14)
	for c in [-0.14, 0.14]:
		_bloc(p, Vector3(0.2, 0.85, 0.22), bas, Vector3(c, 0.43, 0))
		_bloc(p, Vector3(0.22, 0.1, 0.32), Color(0.05, 0.04, 0.04), Vector3(c, 0.05, 0.05))
		_bloc(p, Vector3(0.14, 0.65, 0.16), haut, Vector3(c * 2.6, 1.17, 0))
	_bloc(p, Vector3(0.54, 0.68, 0.3), haut, Vector3(0, 1.19, 0))
	p.add_child(LP.sphere(0.19, peau, Vector3(0, 1.72, 0), 8))
	p.add_child(LP.sphere(0.17, Color(0.05, 0.04, 0.04), Vector3(0, 1.82, -0.04), 8))
	if nom != "":
		var label := Label3D.new()
		label.text = nom
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 40
		label.pixel_size = 0.006
		label.outline_size = 12
		label.position = Vector3(0, 2.3, 0)
		label.visibility_range_end = 40.0
		p.add_child(label)
	var corps := StaticBody3D.new()
	LP.add_box_collider(corps, Vector3(0.6, 1.8, 0.4), Vector3(0, 0.9, 0))
	p.add_child(corps)
	return p


func _decor_baraque() -> void:
	var d := Node3D.new()
	d.position = BARAQUE_POS
	add_child(d)
	var tole := Color(0.5, 0.5, 0.52)
	_bloc(d, Vector3(7, 3, 8), tole, Vector3(0, 1.5, 0), true)
	_bloc(d, Vector3(0.15, 2.2, 1.4), Color(0.1, 0.35, 0.75), Vector3(-3.55, 1.1, 0))
	_bloc(d, Vector3(0.12, 0.9, 1.2), Color(0.25, 0.3, 0.35), Vector3(-3.55, 1.7, 2.4))
	_bloc(d, Vector3(1.4, 0.06, 2.0), Color(0.8, 0.2, 0.15), Vector3(-4.8, 0.14, 0)) # natte
	_bloc(d, Vector3(0.9, 1.1, 0.9), Color(0.2, 0.4, 0.55), Vector3(-4.3, 0.55, -3.2), true)
	_ecriteau(d, "CHEZ KOFFI", Vector3(-3.66, 2.6, 0), -PI / 2, 56)


func _decor_lavage() -> void:
	var d := Node3D.new()
	d.position = LAVAGE_POS
	add_child(d)
	var bleu := Color(0.1, 0.45, 0.8)
	_bloc(d, Vector3(17, 0.1, 28), Color(0.55, 0.55, 0.55), Vector3(0, 0.08, 0))
	for x in [-5.0, 5.0]:
		for z in [-12.0, 0.0, 12.0]:
			_bloc(d, Vector3(0.3, 3.8, 0.3), Color(0.9, 0.9, 0.9), Vector3(x, 1.9, z), true)
	_bloc(d, Vector3(11, 0.25, 25), bleu, Vector3(0, 3.95, 0))
	_bloc(d, Vector3(0.3, 1.3, 14), bleu, Vector3(-5.6, 4.6, 0))
	_ecriteau(d, "LAVAGE AUTO", Vector3(-5.77, 4.6, 0), -PI / 2, 110)
	for z in [-10.0, -3.5, 3.5, 10.0]:
		var baril := LP.cylinder(0.45, 0.45, 1.1, bleu, Vector3(5.8, 0.6, z), 8)
		d.add_child(baril)
		_bloc(d, Vector3(0.45, 0.4, 0.45), Color(0.9, 0.2, 0.15), Vector3(4.4, 0.3, z + 1.0))
	for i in 3:
		var voiture: Node3D = Vehicule.creer(["taxi", "sportive", "gros_4x4"][i])
		voiture.position = VOITURES[i] + Vector3(0, 0.1, 0)
		voiture.rotation.y = PI / 2
		add_child(voiture)
		var sale := Node3D.new() # boue sur la carrosserie
		sale.position = VOITURES[i]
		add_child(sale)
		for k in 14:
			var cote := -1.0 if k % 2 == 0 else 1.0
			_bloc(sale, Vector3(0.25 + (k % 3) * 0.12, 0.18 + (k % 4) * 0.06, 0.06), Color(0.45, 0.25, 0.12),
				Vector3(-1.9 + (k / 2) * 0.62, 0.55 + (k % 3) * 0.18, cote * 1.08))
		_saletes.append(sale)
	_personnage(PATRON_POS, bleu, Color(0.13, 0.14, 0.18), PI, "PATRON")


func _decor_commissariat() -> void:
	var d := Node3D.new()
	d.position = COMMISSARIAT
	add_child(d)
	var mur := Color(0.9, 0.87, 0.75)
	var vert := Color(0.05, 0.4, 0.22)
	_bloc(d, Vector3(15, 0.1, 19), Color(0.6, 0.6, 0.58), Vector3(0, 0.08, 0))
	_bloc(d, Vector3(0.4, 4.4, 19), mur, Vector3(7, 2.2, 0), true)
	for z in [-9.3, 9.3]:
		_bloc(d, Vector3(14, 4.4, 0.4), mur, Vector3(0, 2.2, z), true)
	for z in [-6.0, 6.0]:
		_bloc(d, Vector3(0.4, 4.4, 7), mur, Vector3(-7, 2.2, z), true)
	_bloc(d, Vector3(0.6, 1.4, 19.4), vert, Vector3(-7, 5.0, 0))
	_ecriteau(d, "COMMISSARIAT DE POLICE", Vector3(-7.35, 5.0, 0), -PI / 2, 80)
	# cellule : murs au fond et barreaux devant
	for z in [-2.6, 2.6]:
		_bloc(d, Vector3(5.6, 3, 0.25), mur.darkened(0.25), Vector3(4, 1.5, z), true)
	for i in 14:
		_bloc(d, Vector3(0.09, 3, 0.09), Color(0.15, 0.15, 0.17), Vector3(1.2, 1.5, -2.45 + i * 0.377))
	_bloc(d, Vector3(0.14, 0.14, 5.2), Color(0.15, 0.15, 0.17), Vector3(1.2, 3.0, 0))
	var barriere := StaticBody3D.new()
	barriere.position = Vector3(1.2, 1.5, 0)
	LP.add_box_collider(barriere, Vector3(0.2, 3, 5.2))
	d.add_child(barriere)
	_bloc(d, Vector3(1.2, 0.5, 3.5), Color(0.4, 0.3, 0.2), Vector3(6, 0.35, 0), true)
	_personnage(Vector3(-2, 0, 4), Color(0.25, 0.32, 0.55), Color(0.1, 0.12, 0.25), -PI / 2, "", d)


# Fête, abris, vigiles et clé USB de la mission 1.
func _decor_mission1() -> void:
	add_child(_fete)
	add_child(_mission)
	_personnage(DJ + Vector3(1.4, 0, 0), Color(0.55, 0.2, 0.6), Color(0.1, 0.1, 0.12), PI / 2, "DJ", _fete)
	_bloc(_fete, Vector3(0.8, 1.0, 2.2), Color(0.08, 0.08, 0.1), DJ + Vector3(0.4, 0.5, 0), true)
	var habits := [Color(0.95, 0.5, 0.05), Color(0.1, 0.55, 0.3), Color(0.85, 0.15, 0.1), Color(0.94, 0.94, 0.9)]
	for i in 9:
		var angle := i * TAU / 9.0
		_personnage(Vector3(79, 0, -28) + Vector3(cos(angle) * 6.0, 0, sin(angle) * 9.0), habits[i % 4],
				Color(0.13, 0.14, 0.18), -angle, "SERGE" if i == 4 else "", _fete)

	for p in ABRIS: # caisses de boissons et buffets : on se cache derrière
		_bloc(_mission, Vector3(2.4, 1.7, 1.2), Color(0.35, 0.22, 0.12), p + Vector3(0, 0.85, 0), true)

	var secteur := SurfaceTool.new()
	secteur.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := lerpf(-DEMI_ANGLE, DEMI_ANGLE, i / 8.0)
		var b := lerpf(-DEMI_ANGLE, DEMI_ANGLE, (i + 1) / 8.0)
		secteur.add_vertex(Vector3.ZERO)
		secteur.add_vertex(Vector3(sin(a), 0, -cos(a)) * PORTEE)
		secteur.add_vertex(Vector3(sin(b), 0, -cos(b)) * PORTEE)
	var forme := secteur.commit()
	var lumiere := StandardMaterial3D.new()
	lumiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lumiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lumiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	lumiere.albedo_color = Color(1.0, 0.92, 0.4, 0.28)
	for ronde in RONDES:
		var noir := Color(0.07, 0.07, 0.09)
		var vigile := _personnage(ronde[0], noir, noir, 0.0, "VIGILE", _mission)
		var cone := MeshInstance3D.new()
		cone.mesh = forme
		cone.material_override = lumiere
		cone.position.y = 0.2
		vigile.add_child(cone)
		_vigiles.append({"noeud": vigile, "a": ronde[0], "b": ronde[1], "sens": 1.0})

	_cle = LP.box(Vector3(0.35, 0.12, 0.18), Color(1.0, 0.8, 0.15), CLE + Vector3(0, 0.9, 0))
	add_child(_cle)
	_bloc(_mission, Vector3(0.9, 0.8, 0.9), Color(0.2, 0.2, 0.24), CLE + Vector3(0, 0.4, 0), true)
	_ecriteau(_mission, "PORTAIL DE SERVICE", SORTIE + Vector3(0, 2.6, 0.6), PI, 56)
	for c in [-1.6, 1.6]:
		_bloc(_mission, Vector3(0.3, 3.0, 0.3), Color(0.8, 0.65, 0.2), SORTIE + Vector3(c, 1.5, 0.5), true)
