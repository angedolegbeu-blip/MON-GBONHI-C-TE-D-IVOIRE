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

	var texture := _grain()
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		_texturer(m, texture)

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

# Ajoute du grain aux matériaux unis, sans toucher aux images et aux écrans
func _texturer(m: MeshInstance3D, texture: Texture2D) -> void:
	if m.mesh == null:
		return
	var materiaux: Array = [m.material_override]
	for i in m.mesh.get_surface_count():
		materiaux.append(m.get_active_material(i))
	for mat in materiaux:
		if mat is StandardMaterial3D and mat.albedo_texture == null \
				and mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
				and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			mat.albedo_texture = texture
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
