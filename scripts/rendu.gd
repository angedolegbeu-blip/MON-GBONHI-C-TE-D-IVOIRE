extends Node
## Rendu plus réaliste : reflets du soleil sur les surfaces brillantes, vent dans le feuillage.

const FEUILLES := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 teinte : source_color = vec4(1.0);
uniform bool couleur_instance = false;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float poids = smoothstep(1.5, 5.0, w.y); // le bas ne bouge pas
	float rafale = 0.65 + 0.35 * sin(TIME * 0.6 + w.x * 0.05);
	float phase = TIME * 1.8 + w.x * 0.15 + w.z * 0.11;
	vec3 souffle = vec3(sin(phase) * 0.28, sin(TIME * 3.1 + w.x + w.z) * 0.12, cos(phase * 0.8) * 0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (souffle * poids * rafale);
}
void fragment() {
	ALBEDO = couleur_instance ? COLOR.rgb * teinte.rgb : teinte.rgb;
	ROUGHNESS = 0.65;
	SPECULAR = 0.35;
}
"""

var _shader := Shader.new()
var _feuillages := {} # un seul matériau par couleur
var _voitures: Array = []


func _ready() -> void:
	_shader.code = FEUILLES
	for i in 4: # on attend que tout le décor soit construit
		await get_tree().process_frame
	var jeu := get_parent()
	for enfant in jeu.get_children():
		if enfant is WorldEnvironment:
			enfant.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var ville := jeu.get_node_or_null("City")
	if ville != null:
		_voitures = ville.get("_cars")
	_parcourir(jeu)


func _parcourir(noeud: Node) -> void:
	if noeud.name == "Player":
		return
	var voiture: bool = noeud in _voitures
	if voiture:
		for objet in noeud.find_children("*", "MeshInstance3D", true, false):
			_voiture(objet)
		return
	if noeud is MeshInstance3D and noeud.mesh != null:
		_objet(noeud)
	elif noeud is MultiMeshInstance3D and noeud.multimesh != null:
		_lot(noeud)
	for enfant in noeud.get_children():
		_parcourir(enfant)


func _est_vert(c: Color) -> bool:
	return c.g > c.r * 1.25 and c.g > c.b * 1.2 and c.s > 0.4


func _feuillage(c: Color, instance: bool) -> ShaderMaterial:
	var cle := "%s%s" % [c.to_html(), instance]
	if not _feuillages.has(cle):
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("teinte", c)
		m.set_shader_parameter("couleur_instance", instance)
		_feuillages[cle] = m
	return _feuillages[cle]


func _objet(objet: MeshInstance3D) -> void:
	for i in objet.mesh.get_surface_count():
		var m := objet.get_active_material(i) as StandardMaterial3D
		if m == null or m.albedo_texture != null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue
		# feuillage : sphères et palmes fines (pas les murs verts)
		var mince: bool = objet.mesh is BoxMesh and objet.mesh.size.y < 0.6
		if _est_vert(m.albedo_color) and (mince or objet.mesh is SphereMesh):
			objet.set_surface_override_material(i, null)
			objet.material_override = _feuillage(m.albedo_color, false)
			return
		_briller(m)


func _lot(lot: MultiMeshInstance3D) -> void:
	var mm := lot.multimesh
	var m := lot.material_override as StandardMaterial3D
	if m == null:
		m = mm.mesh.surface_get_material(0) as StandardMaterial3D
	if m == null:
		return
	if mm.mesh is SphereMesh and mm.use_colors: # couronnes des arbres des quartiers
		lot.material_override = _feuillage(Color.WHITE, true)
	elif _est_vert(m.albedo_color) and not mm.use_colors:
		lot.material_override = _feuillage(m.albedo_color, false)
	else:
		_briller(m)


func _briller(m: StandardMaterial3D) -> void:
	var c := m.albedo_color
	var verre := c.b > c.r + 0.08 and c.v < 0.6
	var dore := c.r > 0.7 and c.b < 0.3 and c.g > c.r * 0.65 and c.g < c.r * 0.8
	if verre:
		m.metallic = 0.75
		m.roughness = 0.08
	elif dore:
		m.metallic = 0.8
		m.roughness = 0.25
	else:
		return
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL


# carrosseries et vitres des voitures
func _voiture(objet: MeshInstance3D) -> void:
	for i in objet.mesh.get_surface_count():
		var m := objet.get_active_material(i) as StandardMaterial3D
		if m == null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.albedo_color.v < 0.08:
			continue # les pneus restent mats
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.metallic = maxf(m.metallic, 0.45)
		m.roughness = minf(m.roughness, 0.18)
