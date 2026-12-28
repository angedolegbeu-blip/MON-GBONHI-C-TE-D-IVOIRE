extends Node
## Commandes PC : clavier pour se déplacer, souris pour regarder.
## Tab libère la souris pour cliquer sur les boutons, Échap ouvre le menu, F11 plein écran.

var _commandes: Control
var _souris_libre := false # demandé avec Tab
var _aide: Label


func _ready() -> void:
	if OS.has_feature("mobile"):
		queue_free() # sur téléphone, on garde les commandes tactiles
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rythme := DisplayServer.screen_get_refresh_rate()
	if rythme > 60.0: # sinon la voiture avance par à-coups sur les écrans rapides
		Engine.physics_ticks_per_second = mini(roundi(rythme), 165)
	_commandes = get_parent().get_node("Player").controls
	_commandes.pc = true # masque le joystick et les boutons ronds

	var calque := CanvasLayer.new()
	calque.layer = 6
	add_child(calque)
	_aide = Label.new()
	_aide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	_aide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aide.add_theme_color_override("font_outline_color", Color.BLACK)
	_aide.add_theme_constant_override("outline_size", 6)
	_aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(_aide)


func _capturee() -> bool:
	return not _souris_libre and not _commandes.menu_open and not _commandes.dialogue


func _process(_delta: float) -> void:
	var capture := _capturee()
	var mode := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	# souris capturée : un clic n'est pas un "doigt" sur l'écran
	Input.emulate_touch_from_mouse = not capture
	_commandes.sprint_held = Input.is_key_pressed(KEY_SHIFT) and not _commandes.menu_open
	_aide.visible = not _commandes.menu_open
	_aide.text = "ZQSD/WASD : marcher · Maj : courir · Espace : saut/frein · E : voiture\n" \
		+ ("Souris : regarder · Tab : libérer la souris · Échap : menu · F11 : plein écran" if capture \
		else "Souris libre : clique sur les boutons · Tab : reprendre la caméra")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_commandes._set_menu(not _commandes.menu_open)
			KEY_TAB:
				_souris_libre = not _souris_libre
			KEY_F11:
				var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)
			_:
				return
		get_viewport().set_input_as_handled()
	elif not _capturee():
		return
	elif event is InputEventMouseMotion:
		_commandes.look_delta += event.relative * 0.6
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_commandes.punch_requested = true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_commandes.shoot_requested = true
