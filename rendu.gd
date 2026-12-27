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

const CIEL := """
shader_type sky;
uniform vec3 horizon : source_color = vec3(0.96, 0.76, 0.56);
uniform vec3 milieu : source_color = vec3(0.45, 0.66, 0.86);
uniform vec3 zenith : source_color = vec3(0.13, 0.33, 0.68);
uniform float nuit = 0.0;
float alea(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1, 0)), f.x), mix(alea(i + vec2(0, 1)), alea(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 col = mix(horizon, milieu, smoothstep(0.0, 0.18, h));
	col = mix(col, zenith, smoothstep(0.15, 0.8, h));
	// nuages
	vec2 p = EYEDIR.xz / (h + 0.18) * 1.6;
	float n = bruit(p) * 0.55 + bruit(p * 2.3) * 0.28 + bruit(p * 5.1) * 0.17;
	float nuage = smoothstep(0.52, 0.78, n) * smoothstep(0.02, 0.2, h);
	col = mix(col, mix(mix(horizon, vec3(1.0), 0.6), horizon * 1.3, nuit), nuage * 0.85);
	// étoiles
	col += vec3(step(0.996, alea(floor(p * 90.0)))) * nuit * smoothstep(0.05, 0.3, h) * (1.0 - nuage);
	// soleil et son halo
	if (LIGHT0_ENABLED) {
		float a = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += LIGHT0_COLOR * pow(a, 12.0) * 0.3 * LIGHT0_ENERGY;
		col += mix(vec3(1.0, 0.9, 0.65) * 2.0, vec3(0.85, 0.9, 1.0), nuit) * smoothstep(0.9993, 0.9997, a);
	}
	COLOR = EYEDIR.y < 0.0 ? mix(horizon, horizon * 0.35, smoothstep(0.0, 0.3, -EYEDIR.y)) : col;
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
			_ambiance(enfant.environment)
	var ville := jeu.get_node_or_null("City")
	if ville != null:
		_voitures = ville.get("_cars")
	var optimiseur := load("res://scripts/optimiseur.gd")
	for enfant in jeu.get_children():
		var script: Script = enfant.get_script()
		if enfant == ville:
			optimiseur.regrouper(enfant)
		elif script != null and script.resource_path.ends_with("/cite.gd"):
			for maison in enfant.get_children(): # les maisons ont un script, mais sont immobiles
				if maison.get_script() != null:
					optimiseur.regrouper(maison, true, 260.0)
			optimiseur.regrouper(enfant)
	optimiseur.limiter_distance(jeu)
	_parcourir(jeu)
	jeu.add_child(load("res://scripts/jour_nuit.gd").new())


# lumière chaude de fin d'après-midi
func _ambiance(env: Environment) -> void:
	var shader := Shader.new()
	shader.code = CIEL
	var matiere := ShaderMaterial.new()
	matiere.shader = shader
	env.sky.sky_material = matiere
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_color = Color(0.62, 0.68, 0.86) # ombres légèrement bleutées
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC # évite les blancs brûlés
	env.tonemap_exposure = 0.9
	env.tonemap_white = 5.0
	env.fog_light_color = Color(0.9, 0.74, 0.6) # brume dorée au loin
	env.fog_density = 0.0022
	var soleil: DirectionalLight3D = get_parent().get_node("Sun")
	soleil.rotation_degrees = Vector3(-34.0, -35.0, 0.0)
	soleil.light_color = Color(1.0, 0.84, 0.62)
	soleil.light_energy = 1.0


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
		if _est_vert(m.albedo_color) and (mince or objet.mesh is SphereMesh or objet.mesh is ArrayMesh):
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
