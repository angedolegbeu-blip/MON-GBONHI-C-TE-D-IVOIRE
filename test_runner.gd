extends SceneTree
## Tests automatisés (headless) :
##   godot --headless --path . --script res://tests/test_runner.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
    if cond:
        print("PASS: ", msg)
    else:
        failures += 1
        printerr("FAIL: ", msg)


func _initialize() -> void:
    var scene: PackedScene = load("res://scenes/main.tscn")
    check(scene != null, "main.tscn se charge")
    if scene == null:
        quit(1)
        return

    var main = scene.instantiate()
    root.add_child(main)
    current_scene = main  # comme en jeu
    await process_frame

    check(main.district_stats.get("buildings", 0) >= 20, "le quartier contient au moins 20 bâtiments")
    check(main.district_stats.get("trees", 0) >= 10, "le quartier contient au moins 10 arbres")
    check(main.district_stats.get("stalls", 0) >= 6, "le marché contient au moins 6 étals")

    var player = main.get_node_or_null("Player")
    check(player != null, "le joueur existe")
    check(main.get_node_or_null("TouchControlsLayer/TouchControls") != null, "les commandes tactiles existent")
    if player == null:
        quit(1)
        return

    for i in range(90):
        await physics_frame
    check(player.is_on_floor(), "le joueur se pose au sol")
    check(absf(player.position.y) < 0.2, "le joueur est à la hauteur du sol")

    # Déplacement vers l'avant
    var start: Vector3 = player.position
    player.debug_move = Vector2(0, -1)
    for i in range(60):
        await physics_frame
    player.debug_move = Vector2.ZERO
    check(player.position.distance_to(start) > 2.0, "le joueur avance")

    # Saut
    var max_y: float = player.position.y
    player.debug_jump = true
    for i in range(30):
        await physics_frame
        max_y = maxf(max_y, player.position.y)
    player.debug_jump = false
    check(max_y > 0.3, "le joueur peut sauter")
    for i in range(90):
        await physics_frame

    # Collision avec un bâtiment
    player.position = Vector3(0, 0.2, -15)
    for i in range(10):
        await physics_frame
    player.debug_move = Vector2(1, 0)
    for i in range(180):
        await physics_frame
    player.debug_move = Vector2.ZERO
    check(player.position.x < 12.0, "le joueur est bloqué par un bâtiment (x=%.2f)" % player.position.x)

    print("Échecs : ", failures)
    quit(1 if failures > 0 else 0)
