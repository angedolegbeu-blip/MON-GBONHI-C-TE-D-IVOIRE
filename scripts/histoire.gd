extends Node3D
## Mode histoire, chapitre 1 : l'histoire de Guy.
## Construit les lieux de l'histoire, affiche les dialogues et suit les missions.
## La progression est sauvegardée dans user://histoire.cfg.

const LP = preload("res://scripts/lowpoly.gd")
const Vehicule = preload("res://scripts/vehicule.gd")
const SAUVEGARDE := "user://histoire.cfg"

enum { AUCUNE, BELLE_VIE, SAISIE, BARAQUE, PATRON, LAVAGE, SAWADOGO, LIVRAISON, ARRESTATION, CELLULE, FINI }

const VILLA_PORTAIL := Vector3(72, 0, -30)
const BARAQUE_POS := Vector3(-360, 0, 42)
const LAVAGE_POS := Vector3(-309, 0, 62)
const PATRON_POS := Vector3(-316, 0, 50)
const SAWADOGO_POS := Vector3(-371, 0, 9)
const DEPOT_POS := Vector3(-470, 0, 107)
const COMMISSARIAT := Vector3(-309, 0, -62)
const VOITURES := [Vector3(-309, 0, 55), Vector3(-309, 0, 62), Vector3(-309, 0, 69)]
const PRIX_LAVAGE := 500
const PAIE_LIVRAISON := 50000

var etape := AUCUNE
var libre := false            # jeu libre : pas de mission affichée
var _lavees := [false, false, false]
var _joueur: CharacterBody3D
var _commandes: Control
var _conduite: Node
var _ui: Control

var _lignes: Array = []       # dialogue en cours : [qui, texte]
var _apres := Callable()      # à faire quand le dialogue est fini
var _panneau_ouvert := false  # choix histoire / jeu libre
var _choix: Array = []        # [texte, action]
var _action := ""             # texte du bouton d'action proposé
var _lavage_en_cours := -1
var _lavage_t := 0.0
var _temps := 0.0

var _saletes: Array = []
var _mousse := Node3D.new()
var _colis: MeshInstance3D
var _saisie := Node3D.new()
var _police := Node3D.new()
var _gyros: Array = []
var _faisceau: MeshInstance3D
var _repere := Node3D.new()


func _ready() -> void:
	_joueur = get_parent().get_node_or_null("Player")
	if _joueur == null:
		return
	_commandes = _joueur.controls
	_decor_baraque()
	_decor_lavage()
	_decor_depot()
	_decor_commissariat()
	_decor_saisie()
	_decor_police()
	_personnage(SAWADOGO_POS, Color(0.95, 0.75, 0.15), Color(0.13, 0.14, 0.18), PI * 0.8, "SAWADOGO")
	add_child(_mousse)

	_colis = LP.box(Vector3(0.45, 0.35, 0.3), Color(0.62, 0.45, 0.24), Vector3(0, 1.15, 0.32))
	_joueur.get("_model").add_child(_colis)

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


# ================= histoire =================
func _commencer() -> void:
	libre = false
	_lavees = [false, false, false]
	for i in 3:
		(_saletes[i] as Node3D).visible = true
	etape = BELLE_VIE
	_placer_joueur(Vector3(63.5, 0.3, -29), PI / 2)
	_sauver()
	_dire([
		["", "CHAPITRE 1 — LA CHUTE"],
		["", "Guy a grandi dans le confort. Une grande villa, des voitures, un nom que tout le monde respecte."],
		["", "Grâce à son père, il n'a jamais manqué de rien."],
		["Guy", "Belle journée. Je vais prendre l'air devant la maison."],
	])


func _appel_deces() -> void:
	_dire([
		["Téléphone", "Maman t'appelle…"],
		["Maman", "Guy… c'est ton père. Il vient de nous quitter."],
		["Guy", "Quoi ? Non… ce n'est pas possible."],
		["Maman", "Il y a des hommes devant le portail. Va voir, je t'en prie."],
	], func(): _passer(SAISIE))


func _saisie_des_biens() -> void:
	_dire([
		["Homme en costume", "Monsieur Guy ? Nous représentons les actionnaires de votre père."],
		["Guy", "Quels actionnaires ? Il ne m'en a jamais parlé."],
		["Homme en costume", "Ils préféraient rester discrets. La villa, les voitures, les comptes : tout est saisi."],
		["Homme en costume", "Vous avez une heure pour prendre vos affaires."],
		["", "En quelques jours, la famille se disperse. La mère part au village, la sœur chez une tante."],
		["", "Guy reste seul à Abidjan. Une connaissance lui prête une baraque au quartier précaire."],
	], func(): _passer(BARAQUE))


func _installation() -> void:
	_dire([
		["Guy", "C'est ici, maintenant… Des tôles et une natte."],
		["", "Les semaines passent. L'argent aussi."],
		["Guy", "Il faut manger. On dit que le lavage auto, près du marché, cherche du monde."],
	], func(): _passer(PATRON))


func _embauche() -> void:
	_dire([
		["Patron du lavage", "Tu veux travailler ? Ici, on ne fait pas le boss."],
		["Guy", "Je n'ai plus rien. Donnez-moi ma chance."],
		["Patron du lavage", "Trois voitures. %d francs chacune. Frotte bien !" % PRIX_LAVAGE],
	], func(): _passer(LAVAGE))


func _appel_sawadogo() -> void:
	_dire([
		["Téléphone", "Sawadogo t'appelle…"],
		["Sawadogo", "Guy ! C'est comment ? Il paraît que tu laves les voitures maintenant."],
		["Guy", "Il faut bien vivre."],
		["Sawadogo", "J'ai un job pour toi. Beaucoup plus rentable que le lavage."],
		["Sawadogo", "Viens me voir à l'entrée du quartier précaire."],
	], func(): _passer(SAWADOGO))


func _rencontre_sawadogo() -> void:
	_dire([
		["Sawadogo", "Tu vois ce carton ? Ce sont des pièces pour un client."],
		["Sawadogo", "Tu le déposes au dépôt, dans la zone industrielle. %s pour toi." % _fcfa(PAIE_LIVRAISON)],
		["Guy", "%s pour une livraison ? C'est tout ?" % _fcfa(PAIE_LIVRAISON)],
		["Sawadogo", "C'est tout. Tu n'ouvres pas, tu ne poses pas de questions."],
		["Guy", "D'accord. J'en ai vraiment besoin."],
	], func(): _passer(LIVRAISON))


func _livraison() -> void:
	_colis.visible = false
	_police.visible = true
	_police.process_mode = Node.PROCESS_MODE_INHERIT
	etape = ARRESTATION
	_sauver()
	_actualiser()
	_dire([
		["Réceptionnaire", "C'est bon, pose ça là."],
		["Police", "POLICE ! Personne ne bouge ! Les mains en l'air !"],
		["Guy", "Attendez ! Je livre juste des pièces !"],
		["Policier", "(Il ouvre le carton.) Des pièces ? C'est de la cocaïne, jeune homme."],
		["Guy", "De la cocaïne ?! Je ne savais pas ! Sawadogo… il m'a piégé !"],
		["Policier", "Tu expliqueras ça au commissariat."],
	], _en_cellule)


func _en_cellule() -> void:
	etape = CELLULE
	_police.visible = false
	_placer_joueur(COMMISSARIAT + Vector3(3, 0.3, 0), -PI / 2)
	_sauver()
	_actualiser()
	_dire([
		["", "La porte de la cellule se referme."],
		["Guy", "Papa… regarde où j'en suis."],
		["", "FIN DU CHAPITRE 1 — À suivre…"],
	], func():
		etape = FINI
		_placer_joueur(BARAQUE_POS + Vector3(-7, 0.3, 0), PI / 2)
		_sauver()
		_actualiser())


func _reprendre() -> void:
	match etape:
		BELLE_VIE:
			_placer_joueur(Vector3(63.5, 0.3, -29), PI / 2)
		SAISIE:
			_placer_joueur(Vector3(70, 0.3, -24), PI / 2)
		BARAQUE, PATRON, SAWADOGO, FINI:
			_placer_joueur(BARAQUE_POS + Vector3(-7, 0.3, 0), PI / 2)
		LAVAGE:
			_placer_joueur(PATRON_POS + Vector3(0, 0.3, -3), PI)
		LIVRAISON:
			_placer_joueur(SAWADOGO_POS + Vector3(-3, 0.3, 0), PI / 2)
		ARRESTATION, CELLULE:
			_en_cellule.call_deferred()


func _passer(nouvelle: int) -> void:
	etape = nouvelle
	_sauver()
	_actualiser()


# Met le décor, le repère et le colis en accord avec l'étape.
func _actualiser() -> void:
	var active := not libre
	_colis.visible = active and etape == LIVRAISON
	var apres_saisie := active and etape >= SAISIE
	_saisie.visible = apres_saisie
	_saisie.process_mode = Node.PROCESS_MODE_INHERIT if apres_saisie else Node.PROCESS_MODE_DISABLED
	if etape != ARRESTATION:
		_police.visible = false
		_police.process_mode = Node.PROCESS_MODE_DISABLED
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
		SAISIE: return VILLA_PORTAIL
		BARAQUE: return BARAQUE_POS + Vector3(-5, 0, 0)
		PATRON: return PATRON_POS
		LAVAGE:
			for i in 3:
				if not _lavees[i]:
					return VOITURES[i] + Vector3(-4, 0, 0)
		SAWADOGO: return SAWADOGO_POS
		LIVRAISON: return DEPOT_POS
	return null


func _objectif() -> String:
	match etape:
		BELLE_VIE: return "Sors devant la villa"
		SAISIE: return "Va parler aux hommes devant le portail"
		BARAQUE: return "Rejoins ta baraque au quartier précaire"
		PATRON: return "Va voir le patron du lavage auto"
		LAVAGE: return "Lave les voitures (%d / 3)" % _lavees.count(true)
		SAWADOGO: return "Va retrouver Sawadogo"
		LIVRAISON: return "Livre le carton au dépôt (zone industrielle)"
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
	for i in _gyros.size():
		(_gyros[i] as Node3D).visible = fmod(_temps * 3.0 + i, 2.0) < 1.0
	_action = ""
	if not libre and _lignes.is_empty() and not _panneau_ouvert and not _commandes.menu_open:
		_suivre(delta)
	_ui.queue_redraw()


func _pres(point: Vector3, rayon := 3.0) -> bool:
	var d := _joueur.global_position - point
	return Vector2(d.x, d.z).length() < rayon and not _voiture_conduite()


func _suivre(delta: float) -> void:
	match etape:
		BELLE_VIE:
			if _joueur.global_position.x > 67.5:
				_appel_deces()
		SAISIE:
			if _pres(VILLA_PORTAIL, 4.0):
				_action = "PARLER"
		BARAQUE:
			if _pres(BARAQUE_POS + Vector3(-5, 0, 0)):
				_action = "ENTRER"
		PATRON:
			if _pres(PATRON_POS):
				_action = "PARLER"
		LAVAGE:
			if _lavage_en_cours >= 0:
				_laver(delta)
				return
			for i in 3:
				if not _lavees[i] and _pres(VOITURES[i], 4.2):
					_action = "LAVER"
		SAWADOGO:
			if _pres(SAWADOGO_POS):
				_action = "PARLER"
		LIVRAISON:
			if _pres(DEPOT_POS):
				_action = "LIVRER"


func _agir() -> void:
	match etape:
		SAISIE: _saisie_des_biens()
		BARAQUE: _installation()
		PATRON: _embauche()
		LAVAGE:
			for i in 3:
				if not _lavees[i] and _pres(VOITURES[i], 4.2):
					_lavage_en_cours = i
					_lavage_t = 0.0
					_figer(true)
		SAWADOGO: _rencontre_sawadogo()
		LIVRAISON:
			_livraison()


func _laver(delta: float) -> void:
	_lavage_t += delta
	var centre: Vector3 = VOITURES[_lavage_en_cours]
	if _mousse.get_child_count() < 40:
		var bulle := LP.sphere(randf_range(0.1, 0.28), Color(0.92, 0.97, 1.0),
			centre + Vector3(randf_range(-2.3, 2.3), randf_range(0.4, 1.7), randf_range(-1.1, 1.1)), 6)
		_mousse.add_child(bulle)
	if _lavage_t < 4.0:
		return
	for b in _mousse.get_children():
		b.queue_free()
	(_saletes[_lavage_en_cours] as Node3D).visible = false
	_lavees[_lavage_en_cours] = true
	_lavage_en_cours = -1
	_figer(false)
	_commandes.add_money(PRIX_LAVAGE)
	_sauver()
	_actualiser()
	if not false in _lavees:
		_dire([["Patron du lavage", "Propre ! Tiens ton argent. Reviens demain."]], _appel_sawadogo)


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
	if etape != AUCUNE and etape != FINI and not libre:
		_choix.append(["Continuer l'histoire", _fermer_panneau])
	_choix.append(["Mode histoire : commencer" if etape == AUCUNE else "Recommencer le chapitre 1", func():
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
		_ecrire(Rect2(0, e.y / 2.0 - 155, e.x, 40), "L'histoire de Guy", 30)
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
	if _lavage_en_cours >= 0:
		var r := Rect2(e.x / 2.0 - 200, e.y - 280, 400, 34)
		_cadre(r, fond, Color.WHITE)
		_ui.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2((r.size.x - 12) * minf(_lavage_t / 4.0, 1.0), 22)), Color(0.2, 0.7, 1.0))


func _fcfa(n: int) -> String:
	return "%d 000 FCFA" % (n / 1000)


# ================= sauvegarde =================
func _sauver() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("histoire", "etape", etape)
	cfg.set_value("histoire", "libre", libre)
	cfg.set_value("histoire", "lavees", _lavees)
	cfg.save(SAUVEGARDE)


func _charger() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAUVEGARDE) != OK:
		return
	etape = cfg.get_value("histoire", "etape", AUCUNE)
	libre = cfg.get_value("histoire", "libre", false)
	_lavees = cfg.get_value("histoire", "lavees", [false, false, false])
	for i in 3:
		(_saletes[i] as Node3D).visible = not _lavees[i]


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
	_bloc(d, Vector3(8, 0.2, 9), Color(0.55, 0.3, 0.18), Vector3(0, 3.15, 0))
	_bloc(d, Vector3(0.15, 2.2, 1.4), Color(0.1, 0.35, 0.75), Vector3(-3.55, 1.1, 0))
	_bloc(d, Vector3(0.12, 0.9, 1.2), Color(0.25, 0.3, 0.35), Vector3(-3.55, 1.7, 2.4))
	_bloc(d, Vector3(1.4, 0.06, 2.0), Color(0.8, 0.2, 0.15), Vector3(-4.8, 0.14, 0)) # natte
	_bloc(d, Vector3(0.9, 1.1, 0.9), Color(0.2, 0.4, 0.55), Vector3(-4.3, 0.55, -3.2), true)
	_ecriteau(d, "CHEZ GUY", Vector3(-3.66, 2.6, 0), -PI / 2, 56)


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


func _decor_depot() -> void:
	var d := Node3D.new()
	d.position = DEPOT_POS + Vector3(0, 0, -8)
	add_child(d)
	_bloc(d, Vector3(10, 4.5, 6), Color(0.45, 0.4, 0.34), Vector3(0, 2.25, 0), true)
	_bloc(d, Vector3(10.6, 0.3, 6.6), Color(0.3, 0.3, 0.32), Vector3(0, 4.65, 0))
	_bloc(d, Vector3(3, 3, 0.15), Color(0.2, 0.2, 0.22), Vector3(0, 1.5, 3.05))
	_ecriteau(d, "DÉPÔT", Vector3(0, 3.8, 3.1), 0.0, 90)
	for i in 4:
		_bloc(d, Vector3(1.1, 1.1, 1.1), Color(0.62, 0.45, 0.24), Vector3(3.2 + (i % 2) * 1.2, 0.55 + (i / 2) * 1.1, 4.0), true)
	_personnage(DEPOT_POS + Vector3(1.6, 0, -2), Color(0.1, 0.1, 0.1), Color(0.13, 0.14, 0.18), 0.0)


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


# Ruban, camion et hommes en costume devant la villa.
func _decor_saisie() -> void:
	add_child(_saisie)
	var noir := Color(0.08, 0.08, 0.1)
	for i in 3:
		_personnage(VILLA_PORTAIL + Vector3(1.6, 0, -2.4 + i * 2.4), noir, noir, -PI / 2, "ACTIONNAIRES" if i == 1 else "", _saisie)
	for i in 20:
		_bloc(_saisie, Vector3(0.08, 0.22, 0.9), Color(0.95, 0.75, 0.1) if i % 2 == 0 else noir, Vector3(68.5, 1.0, -46 + i * 0.95))
	_bloc(_saisie, Vector3(0.15, 1.1, 2.6), Color(0.85, 0.1, 0.08), Vector3(68.6, 1.9, -40))
	_ecriteau(_saisie, "BIENS SAISIS", Vector3(68.72, 1.9, -40), PI / 2, 52)
	var camion: Node3D = Vehicule.creer("camion_futur")
	camion.position = Vector3(77, 0, -45)
	_saisie.add_child(camion)


func _decor_police() -> void:
	add_child(_police)
	for c in [-1.0, 1.0]:
		var voiture: Node3D = Vehicule.creer("police", null, false)
		voiture.position = DEPOT_POS + Vector3(c * 6.5, 0.1, 4)
		voiture.rotation.y = c * 0.7
		_police.add_child(voiture)
		var feu := OmniLight3D.new()
		feu.light_color = Color(1, 0.1, 0.1) if c < 0 else Color(0.15, 0.3, 1.0)
		feu.light_energy = 3.0
		feu.omni_range = 12.0
		feu.position = voiture.position + Vector3(0, 2.4, 0)
		_police.add_child(feu)
		_gyros.append(feu)
		_personnage(DEPOT_POS + Vector3(c * 2.6, 0, 1.8), Color(0.25, 0.32, 0.55), Color(0.1, 0.12, 0.25), PI + c * 0.6, "POLICE", _police)
