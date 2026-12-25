extends RefCounted
## Plaques en or métallique avec motifs (losanges et triangles), dessinées par le code.

const TEXTE := Color(0.22, 0.12, 0.02)
static var _cache := {}


static func plaque(l: int, h: int) -> ImageTexture:
	var cle := Vector2i(l, h)
	if _cache.has(cle):
		return _cache[cle]
	var image := Image.create(l, h, false, Image.FORMAT_RGBA8)
	var bandes := Gradient.new() # reflets du métal, de haut en bas
	bandes.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.55, 0.8, 1.0])
	bandes.colors = PackedColorArray([Color(1.0, 0.95, 0.68), Color(0.97, 0.79, 0.32), Color(1.0, 0.9, 0.55),
			Color(0.83, 0.6, 0.15), Color(0.98, 0.8, 0.34), Color(0.6, 0.41, 0.08)])
	const RAYON := 14.0
	for y in h:
		for x in l:
			# distance au bord d'un rectangle arrondi (négative à l'intérieur)
			var q := Vector2(absf(x + 0.5 - l / 2.0) - l / 2.0 + RAYON, absf(y + 0.5 - h / 2.0) - h / 2.0 + RAYON)
			var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - RAYON
			if d > 0.0:
				continue
			var c := bandes.sample(float(y) / h)
			c = c.lightened(0.25 * pow(maxf(0.0, sin((x + y * 1.6) * 0.035)), 8.0)) # éclat en biais
			if d > -3.0:
				c = Color(0.42, 0.27, 0.04) # contour sombre
			elif d > -5.0:
				c = Color(1.0, 0.96, 0.75) # biseau clair
			elif y < 15 or y >= h - 15:
				var u := posmod(x, 16) - 8
				var v := (y - 10) if y < 15 else (y - (h - 11))
				var losange := absi(u) + absi(v)
				if losange <= 4:
					c = Color(0.45, 0.28, 0.03) if losange > 1 else Color(1.0, 0.97, 0.8)
			image.set_pixel(x, y, c)
	_cache[cle] = ImageTexture.create_from_image(image)
	return _cache[cle]
