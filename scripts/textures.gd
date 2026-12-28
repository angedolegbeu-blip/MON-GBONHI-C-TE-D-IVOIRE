extends RefCounted
# Textures créées par le code : aucune image à télécharger.

const TAILLE := 128
static var _cache := {}

static func appliquer(objet: GeometryInstance3D, type: String) -> void:
	objet.material_override = materiau(type)

static func materiau(type: String) -> StandardMaterial3D:
	if _cache.has(type):
		return _cache[type]
	var img := Image.create(TAILLE, TAILLE, false, Image.FORMAT_RGB8)
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.15
	for y in TAILLE:
		for x in TAILLE:
			img.set_pixel(x, y, _couleur(type, x, y, bruit.get_noise_2d(x, y)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5
	m.roughness = 0.6 if type == "toit" else 0.95
	_cache[type] = m
	return m

static func _couleur(type: String, x: int, y: int, n: float) -> Color:
	match type:
		"route":
			return Color(0.18, 0.18, 0.19).lightened(max(n, 0.0) * 0.2)
		"mur":
			var rang := y / 16
			var decalage := 16 if rang % 2 == 1 else 0
			if y % 16 < 2 or (x + decalage) % 32 < 2:
				return Color(0.75, 0.70, 0.62)
			return Color(0.72, 0.42, 0.28).darkened(absf(n) * 0.25)
		"toit":
			var onde := sin(x * TAU / 16.0) * 0.12
			return Color(0.55 + onde, 0.33 + onde, 0.26 + onde).darkened(absf(n) * 0.3)
		"terre":
			return Color(0.66, 0.36, 0.20).darkened(absf(n) * 0.35)
	return Color.WHITE
