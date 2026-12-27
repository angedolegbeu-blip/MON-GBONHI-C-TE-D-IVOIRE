extends Node3D
## Limites de la zone de jeu : un mur invisible qui suit le contour des zones construites,
## avec derrière lui une brume de poussière (harmattan).
## Chaque point est un coin du mur (X, Z) ; les déplacer pour agrandir ou réduire.

const LP = preload("res://scripts/lowpoly.gd")

const CONTOUR: Array[Vector2] = [
	Vector2(-310, -310), Vector2(60, -310),
	Vector2(60, -390), Vector2(140, -390), Vector2(140, -310), # cinéma
	Vector2(310, -310), Vector2(310, -80),
	Vector2(435, -80), Vector2(435, 80), Vector2(310, 80), # stade
	Vector2(310, 310), Vector2(272, 310),
	Vector2(272, 505), Vector2(128, 505), Vector2(128, 310), # la cité
	Vector2(-310, 310),
	Vector2(-310, 290), Vector2(-730, 290), Vector2(-730, -270), Vector2(-310, -270), # marché, plage, industrie, quartier précaire
]

# rideaux de brume : [distance derrière le mur, opacité]
const RIDEAUX := [[3.0, 0.45], [18.0, 0.65], [50.0, 0.98]]
const HAUTEUR := 55.0
const BRUME := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 teinte : source_color = vec3(0.85, 0.74, 0.58);
uniform float force = 0.5;
float alea(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1, 0)), f.x), mix(alea(i + vec2(0, 1)), alea(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// UV.x = mètres le long du mur, UV.y = hauteur en mètres
	float volute = bruit(vec2(UV.x * 0.035 + TIME * 0.12, UV.y * 0.09)) * 0.65
		+ bruit(vec2(UV.x * 0.11 - TIME * 0.2, UV.y * 0.2)) * 0.35;
	float haut = 1.0 - smoothstep(10.0, 55.0, UV.y + (volute - 0.5) * 22.0);
	ALBEDO = teinte * (0.94 + volute * 0.12);
	ALPHA = clamp(force * haut * (0.75 + volute * 0.5), 0.0, 1.0);
}
"""

var _rideaux: Array[ShaderMaterial] = []
var _env: Environment


func _ready() -> void:
	for i in CONTOUR.size():
		_mur(CONTOUR[i], CONTOUR[(i + 1) % CONTOUR.size()])
	var shader := Shader.new()
	shader.code = BRUME
	for rideau in RIDEAUX:
		_rideau(shader, rideau[0], rideau[1])
	for enfant in get_parent().get_children():
		if enfant is WorldEnvironment:
			_env = enfant.environment


# la brume suit la couleur du ciel : dorée le jour, sombre la nuit
func _process(_delta: float) -> void:
	if _env == null:
		return
	var ciel := _env.fog_light_color
	var jour := clampf((ciel.get_luminance() - 0.1) / 0.6, 0.0, 1.0)
	var teinte := ciel.lerp(Color(0.86, 0.73, 0.55), 0.65 * jour)
	for m in _rideaux:
		m.set_shader_parameter("teinte", teinte)


func _mur(a: Vector2, b: Vector2) -> void:
	var longueur := a.distance_to(b)
	var horizontal := absf(a.y - b.y) < 0.01
	var milieu := (a + b) / 2.0

	# collision haute et continue, sans rien à l'écran
	var corps := StaticBody3D.new()
	corps.position = Vector3(milieu.x, 14.0, milieu.y)
	var taille := Vector3(longueur, 40.0, 1.0) if horizontal else Vector3(1.0, 40.0, longueur)
	LP.add_box_collider(corps, taille)
	add_child(corps)


func _rideau(shader: Shader, distance: float, force: float) -> void:
	var contour: PackedVector2Array = Geometry2D.offset_polygon(PackedVector2Array(CONTOUR), distance)[0]
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parcouru := distance * 7.0 # décale les volutes d'un rideau à l'autre
	for i in contour.size():
		var a := contour[i]
		var b := contour[(i + 1) % contour.size()]
		var fin := parcouru + a.distance_to(b)
		var coins := [
			[a, parcouru, 0.0], [b, fin, 0.0], [b, fin, HAUTEUR],
			[a, parcouru, 0.0], [b, fin, HAUTEUR], [a, parcouru, HAUTEUR],
		]
		for c in coins:
			outil.set_uv(Vector2(c[1], c[2]))
			outil.add_vertex(Vector3(c[0].x, c[2] - 0.5, c[0].y))
		parcouru = fin
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("force", force)
	_rideaux.append(m)
	var objet := MeshInstance3D.new()
	objet.mesh = outil.commit()
	objet.material_override = m
	objet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(objet)
