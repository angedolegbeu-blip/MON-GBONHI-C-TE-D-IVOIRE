extends Node
# Amélioration générale de l'image (rendu gl_compatibility, téléphone).

func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X   # contours plus lisses
	for i in 5:
		await get_tree().process_frame
	var scene := get_tree().current_scene

	for soleil in scene.find_children("*", "DirectionalLight3D", true, false):
		soleil.directional_shadow_max_distance = 70.0

	for we in scene.find_children("*", "WorldEnvironment", true, false):
		we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		we.environment.fog_density = 0.0015

	for we in scene.find_children("*", "WorldEnvironment", true, false):
		we.environment.adjustment_enabled = true
		we.environment.adjustment_saturation = 1.12
		we.environment.adjustment_contrast = 1.05

	var textures := {
		"grain": _grain(),
		"terre": _matiere(0.035, 0.8, 1.0, 0.012),
		"goudron": _matiere(0.22, 0.6, 1.0, 0.03),
		"crepi": _matiere(0.012, 0.8, 1.0, 0.0),
	}
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		_texturer(m, textures)

func _grain() -> NoiseTexture2D:
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.05
	var teintes := Gradient.new()
	teintes.set_color(0, Color(0.72, 0.72, 0.72))
	teintes.set_color(1, Color.WHITE)
	var t := NoiseTexture2D.new()
	t.noise = bruit
	t.color_ramp = teintes
	t.width = 256
	t.height = 256
	t.seamless = true
	return t

# Bruit en niveaux de gris : grandes taches, plus des cailloux sombres si demandé
func _matiere(frequence: float, sombre: float, clair: float, cailloux: float) -> ImageTexture:
	var taches := FastNoiseLite.new()
	taches.frequency = frequence
	taches.fractal_octaves = 4
	var image := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var fond := taches.get_seamless_image(256, 256)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 225
	for x in 256:
		for y in 256:
			var v := lerpf(sombre, clair, fond.get_pixel(x, y).r)
			if hasard.randf() < cailloux:
				v *= 0.6
			image.set_pixel(x, y, Color(v, v, v))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# Choisit la matière d'après la forme : sol plat, route sombre ou grand mur
func _genre(m: MeshInstance3D, couleur: Color) -> String:
	var t: Vector3 = m.get_aabb().size * m.global_transform.basis.get_scale()
	if t.y < 0.3 and minf(t.x, t.z) >= 4.0:
		return "goudron" if couleur.v < 0.35 and couleur.s < 0.3 else "terre"
	if t.y >= 2.5 and maxf(t.x, t.z) >= 4.0:
		return "crepi"
	return "grain"

# Habille les matériaux unis, sans toucher aux images et aux écrans
func _texturer(m: MeshInstance3D, textures: Dictionary) -> void:
	if m.mesh == null:
		return
	var materiaux: Array = [m.material_override]
	for i in m.mesh.get_surface_count():
		materiaux.append(m.get_active_material(i))
	for mat in materiaux:
		if mat is StandardMaterial3D and mat.albedo_texture == null and mat.metallic < 0.1 \
				and mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
				and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			var genre := _genre(m, mat.albedo_color)
			# les matériaux sont partagés : on copie avant d'habiller une grande surface
			var cible: StandardMaterial3D = mat
			if genre != "grain" and mat == m.material_override:
				cible = mat.duplicate()
				m.material_override = cible
				if genre == "terre": # latérite plus claire
					cible.albedo_color = mat.albedo_color.lightened(0.22)
			cible.albedo_texture = textures[genre]
			cible.uv1_triplanar = true
			cible.uv1_world_triplanar = true
			var echelle: float = {"grain": 0.35, "terre": 0.12, "goudron": 0.3, "crepi": 0.18}[genre]
			cible.uv1_scale = Vector3.ONE * echelle
