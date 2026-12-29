extends Node3D
## Guirlandes de fanions qui flottent au vent au-dessus du marché.
## Un seul maillage : le mouvement est calculé par la carte graphique.

const COULEURS := [Color(0.97, 0.5, 0.0), Color(0.95, 0.95, 0.92), Color(0.0, 0.6, 0.35), Color(0.95, 0.8, 0.15), Color(0.8, 0.12, 0.2)]
const VENT := """
shader_type spatial;
render_mode cull_disabled, unshaded;
void vertex() {
	float libre = UV.y; // 0 sur la corde, 1 à la pointe
	VERTEX.x += sin(TIME * 3.0 + VERTEX.x * 0.7 + VERTEX.z) * 0.18 * libre;
	VERTEX.z += sin(TIME * 4.1 + VERTEX.x * 1.3) * 0.28 * libre;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}
"""


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# entre les rangées d'étals
	for z in [40.0, 52.0, 64.0]:
		for k in 110:
			var x := 122.0 + k * 0.45
			var y := 4.2 - sin(fmod(k, 27.0) / 27.0 * PI) * 0.5
			var couleur: Color = COULEURS[k % COULEURS.size()]
			for sommet in [[Vector3(x, y, z), 0.0], [Vector3(x + 0.34, y, z), 0.0], [Vector3(x + 0.17, y - 0.45, z), 1.0]]:
				st.set_color(couleur)
				st.set_uv(Vector2(0, sommet[1]))
				st.add_vertex(sommet[0])
	var forme := MeshInstance3D.new()
	forme.mesh = st.commit()
	var shader := Shader.new()
	shader.code = VENT
	var matiere := ShaderMaterial.new()
	matiere.shader = shader
	forme.material_override = matiere
	add_child(forme)
	for x in [122.0, 134.0, 146.0, 158.0, 171.5]:
		for z in [40.0, 52.0, 64.0]:
			var mat := MeshInstance3D.new()
			var tige := CylinderMesh.new()
			tige.top_radius = 0.06
			tige.bottom_radius = 0.08
			tige.height = 4.3
			tige.radial_segments = 6
			mat.mesh = tige
			mat.position = Vector3(x, 2.15, z)
			add_child(mat)
