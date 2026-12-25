extends Node3D
## Textures du sol, eau animée et feuilles dans le vent.

const WATER := """
shader_type spatial;
varying vec3 monde;
void vertex() {
    monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float a = VERTEX.x * 0.25 + TIME * 1.5;
    float b = VERTEX.z * 0.18 + TIME;
    VERTEX.y += (sin(a) + cos(b)) * 0.15;
    NORMAL = normalize(vec3(-cos(a) * 0.12, 1.0, sin(b) * 0.09));
}
void fragment() {
    ALBEDO = vec3(0.05, 0.3, 0.42);
    // vaguelettes : le soleil scintille sur la lagune
    float u = sin(monde.x * 1.3 + TIME * 1.7) + sin(monde.z * 0.7 - TIME * 1.1);
    float v = sin(monde.z * 1.1 + TIME * 1.4) + sin((monde.x + monde.z) * 0.6 + TIME);
    NORMAL = normalize((VIEW_MATRIX * vec4(u * 0.07, 1.0, v * 0.07, 0.0)).xyz);
    ROUGHNESS = 0.12;
    METALLIC = 0.5;
}
"""

var _wind: CPUParticles3D


func _ready() -> void:
    var city := get_parent().get_node_or_null("City")
    if city != null:
        var grass := _textured(Color(0.2, 0.38, 0.14), Color(0.38, 0.6, 0.26))
        for child in city.get_children():
            if child is MeshInstance3D and child.mesh is PlaneMesh:
                var shader := Shader.new()
                shader.code = WATER
                var water := ShaderMaterial.new()
                water.shader = shader
                child.mesh.subdivide_width = 24
                child.mesh.subdivide_depth = 300
                child.material_override = water
            elif child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.x > 1000.0:
                child.material_override = grass

    var ground := get_parent().get_node_or_null("Ground")
    if ground != null:
        var earth := _textured(Color(0.5, 0.28, 0.16), Color(0.7, 0.43, 0.26))
        for child in ground.get_children():
            if child is MeshInstance3D:
                child.material_override = earth

    _make_wind()


func _textured(dark: Color, light: Color) -> StandardMaterial3D:
    var ramp := Gradient.new()
    ramp.set_color(0, dark)
    ramp.set_color(1, light)
    var texture := NoiseTexture2D.new()
    texture.width = 256
    texture.height = 256
    texture.seamless = true
    texture.noise = FastNoiseLite.new()
    texture.color_ramp = ramp
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.uv1_triplanar = true
    mat.uv1_world_triplanar = true
    mat.uv1_scale = Vector3(0.12, 0.12, 0.12)
    mat.roughness = 0.95
    return mat


func _make_wind() -> void:
    var leaf_mat := StandardMaterial3D.new()
    leaf_mat.albedo_color = Color(0.75, 0.6, 0.15)
    leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var leaf := QuadMesh.new()
    leaf.size = Vector2(0.14, 0.09)
    leaf.material = leaf_mat
    _wind = CPUParticles3D.new()
    _wind.mesh = leaf
    _wind.amount = 60
    _wind.lifetime = 8.0
    _wind.preprocess = 8.0
    _wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    _wind.emission_box_extents = Vector3(20, 3, 20)
    _wind.direction = Vector3(1, 0, 0.3)
    _wind.spread = 20.0
    _wind.gravity = Vector3(0, -0.15, 0)
    _wind.initial_velocity_min = 1.0
    _wind.initial_velocity_max = 2.5
    _wind.angle_max = 360.0
    add_child(_wind)


func _process(_delta: float) -> void:
    var player: Node3D = get_parent().get_node_or_null("Player")
    if player != null:
        _wind.position = player.position + Vector3(0, 3, 0)
        # pas de vent dans le cinéma (bâtiment placé en 98, 0, -348)
        _wind.visible = not (absf(player.position.x - 98.0) < 22.0 and absf(player.position.z + 348.0) < 30.0)
