extends Node3D
## Musique + supporters, entendus en s'approchant du stade.


func _ready() -> void:
	_jouer("res://audio/supporters.wav", 0.0)
	_jouer("res://audio/musique_stade.mp3", -6.0)


func _jouer(chemin: String, volume: float) -> void:
	if not ResourceLoader.exists(chemin):
		print("Son introuvable : ", chemin)
		return
	var son := AudioStreamPlayer3D.new()
	son.stream = load(chemin)
	son.volume_db = volume
	son.unit_size = 30.0
	son.max_distance = 150.0
	son.position = Vector3(0, 5, 0)
	add_child(son)
	son.finished.connect(son.play)  # rejoue en boucle
	son.play()
