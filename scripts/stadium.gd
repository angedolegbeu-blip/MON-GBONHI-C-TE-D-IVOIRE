extends Node3D
## Grand stade ovale : façade rose, toit clair, pelouse, gradins.

const RX := 35.0       # demi-largeur
const RZ := 27.0       # demi-profondeur
const HAUTEUR := 13.0
const N := 64          # nombre de segments

var _lots := {}        # couleur -> liste de transforms
var _murs: StaticBody3D


func _ready() -> void:
	_murs = StaticBody3D.new()
	add_child(_murs)

	var rose := Color(1.0, 0.15, 0.35)
	var noir := Color(0.05, 0.05, 0.09)
	var blanc := Color(0.55, 0.65, 0.95)
	var jaune := Color(1.0, 0.75, 0.1)
	var rouge := Color(0.65, 0.08, 0.08)

	for i in N:
		var t := TAU * i / N
		var p := Vector3(RX * cos(t), 0, RZ * sin(t))
		var x := Vector3(-RX * sin(t), 0, RZ * cos(t))
		var long := x.length() * TAU / N + 0.15
		x = x.normalized()
		var z := x.cross(Vector3.UP)  # vers l'intérieur
		var entree: bool = absf(angle_difference(t, PI / 2)) < 0.2

		# Mur (ouvert en bas côté entrée, face +Z)
		var bas := 5.0 if entree else 0.0
		var h := HAUTEUR - bas
		var centre := p + Vector3.UP * (bas + h / 2)
		_bloc(noir, x, z, centre, Vector3(long, h, 0.8))
		_collision(x, z, centre, Vector3(long, h, 0.8))

		# Lames roses en relief sur la façade
		for etage in 4:
			var y := 2.0 + etage * 2.6
			if entree and y < 6.0:
				continue
			for k in [-1, 1]:
				var xr := x.rotated(Vector3.UP, 0.5 * k)
				var pos: Vector3 = p - z * 0.8 + x * (k * long / 4) + Vector3.UP * y
				_bloc(rose, xr, xr.cross(Vector3.UP), pos, Vector3(long / 2, 2.2, 0.2))

		# Toit : anneau clair puis anneau jaune
		_bloc(noir, x, z, p + Vector3.UP * (HAUTEUR + 0.5), Vector3(long, 1.0, 2.0))
		_bloc(blanc, x, z, p + z * 4.0 + Vector3.UP * (HAUTEUR + 1.0), Vector3(long * 0.92, 0.3, 7.0))
		_bloc(jaune, x, z, p + z * 9.0 + Vector3.UP * (HAUTEUR + 1.0), Vector3(long * 0.75, 0.3, 3.0))

		# Gradins
		if not entree:
			for rang in 4:
				var hr := 4.0 - rang
				var place := p + z * (2.0 + rang * 1.8) + Vector3.UP * (hr / 2)
				_bloc(rouge, x, z, place, Vector3(long * 0.82, hr, 1.8))
				_collision(x, z, place, Vector3(long * 0.82, hr, 1.8))

	# Pelouse et lignes
	_plat(Color(0.1, 0.45, 0.15), Vector3(0, 0.05, 0), Vector3(36, 0.1, 24))
	_plat(Color.WHITE, Vector3(0, 0.11, 0), Vector3(0.25, 0.02, 24))
	for cote in [-1, 1]:
		_plat(Color.WHITE, Vector3(18 * cote, 0.11, 0), Vector3(0.25, 0.02, 24))
		_plat(Color.WHITE, Vector3(0, 0.11, 12 * cote), Vector3(36, 0.02, 0.25))
		# Buts
		_plat(Color.WHITE, Vector3(18 * cote, 2.4, 0), Vector3(0.2, 0.2, 7))
		for poteau in [-1, 1]:
			_plat(Color.WHITE, Vector3(18 * cote, 1.2, 3.5 * poteau), Vector3(0.2, 2.4, 0.2))
			_collision(Vector3.RIGHT, Vector3.BACK, Vector3(18 * cote, 1.2, 3.5 * poteau), Vector3(0.2, 2.4, 0.2))

	# Sol solide sous le stade
	_collision(Vector3.RIGHT, Vector3.BACK, Vector3(0, -0.5, 0), Vector3(RX * 2, 1, RZ * 2))

	_dessiner()


func _bloc(couleur: Color, x: Vector3, z: Vector3, pos: Vector3, taille: Vector3) -> void:
	if not _lots.has(couleur):
		_lots[couleur] = []
	var base := Basis(x * taille.x, Vector3.UP * taille.y, z * taille.z)
	_lots[couleur].append(Transform3D(base, pos))


func _plat(couleur: Color, pos: Vector3, taille: Vector3) -> void:
	_bloc(couleur, Vector3.RIGHT, Vector3.BACK, pos, taille)


func _collision(x: Vector3, z: Vector3, pos: Vector3, taille: Vector3) -> void:
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	forme.transform = Transform3D(Basis(x, Vector3.UP, z), pos)
	_murs.add_child(forme)


func _dessiner() -> void:
	for couleur in _lots:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = couleur
		if couleur.v > 0.7:  # couleurs vives : elles brillent
			mat.emission_enabled = true
			mat.emission = couleur
			mat.emission_energy_multiplier = 0.4

		var cube := BoxMesh.new()
		cube.material = mat

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = _lots[couleur].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _lots[couleur][i])

		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		add_child(inst)
