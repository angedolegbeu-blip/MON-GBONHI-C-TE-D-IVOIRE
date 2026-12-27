extends RefCounted
## Icônes et compteur de vitesse, dessinés par le code sur une interface (Control).

const OR := Color(1.0, 0.78, 0.25)
const FOND := Color(0.05, 0.065, 0.11, 0.85)
const VERT := Color(0.0, 0.62, 0.38)
const ROUGE := Color(0.85, 0.2, 0.15)


static func _rond(c: Control, centre: Vector2, rayon: float, fond: Color) -> void:
	c.draw_circle(centre, rayon, fond)
	c.draw_arc(centre, rayon, 0.0, TAU, 48, OR, 4.0, true)


static func menu(c: Control, rect: Rect2) -> void:
	var m := rect.get_center()
	var r := rect.size.x / 2.0
	_rond(c, m, r, FOND)
	for dy in [-0.32, 0.0, 0.32]:
		c.draw_line(m + Vector2(-0.45, dy) * r, m + Vector2(0.45, dy) * r, Color.WHITE, r * 0.14, true)


# Voiture + flèche vers la voiture (monter) ou porte + flèche vers dehors (descendre).
static func voiture(c: Control, rect: Rect2, descendre: bool) -> void:
	var m := rect.get_center()
	var r := rect.size.x / 2.0
	_rond(c, m, r, Color(ROUGE if descendre else VERT, 0.92))
	if descendre:
		var porte := PackedVector2Array([Vector2(0.05, -0.5), Vector2(-0.45, -0.5),
				Vector2(-0.45, 0.5), Vector2(0.05, 0.5)])
		for i in porte.size():
			porte[i] = m + porte[i] * r
		c.draw_polyline(porte, Color.WHITE, r * 0.12, true)
		_fleche(c, m + Vector2(-0.2, 0.0) * r, m + Vector2(0.62, 0.0) * r, r)
		return
	_fleche(c, m + Vector2(0.0, -0.72) * r, m + Vector2(0.0, -0.22) * r, r)
	var toit := PackedVector2Array([Vector2(-0.42, 0.12), Vector2(-0.26, -0.14),
			Vector2(0.26, -0.14), Vector2(0.42, 0.12)])
	for i in toit.size():
		toit[i] = m + toit[i] * r
	c.draw_colored_polygon(toit, Color.WHITE)
	c.draw_rect(Rect2(m + Vector2(-0.6, 0.1) * r, Vector2(1.2, 0.34) * r), Color.WHITE)
	for dx in [-0.36, 0.36]:
		c.draw_circle(m + Vector2(dx, 0.46) * r, r * 0.16, Color.WHITE)
		c.draw_circle(m + Vector2(dx, 0.46) * r, r * 0.07, VERT)


static func _fleche(c: Control, depart: Vector2, bout: Vector2, r: float) -> void:
	var sens := (bout - depart).normalized()
	var cote := sens.orthogonal() * r * 0.2
	var base := bout - sens * r * 0.24
	c.draw_line(depart, base, Color.WHITE, r * 0.13, true)
	c.draw_colored_polygon(PackedVector2Array([bout, base + cote, base - cote]), Color.WHITE)


static func compteur(c: Control, centre: Vector2, kmh: float, maxi: float, recul: bool) -> void:
	const R := 95.0
	var debut := PI * 0.75
	var tour := PI * 1.5
	_rond(c, centre, R, FOND)
	var part := clampf(kmh / maxi, 0.0, 1.0)
	c.draw_arc(centre, R - 16, debut, debut + tour, 48, Color(1, 1, 1, 0.15), 10.0, true)
	if part > 0.01:
		var couleur := VERT if part < 0.6 else (Color(0.97, 0.5, 0.0) if part < 0.85 else ROUGE)
		c.draw_arc(centre, R - 16, debut, debut + tour * part, 48, couleur, 10.0, true)
	var angle := debut + tour * part
	c.draw_line(centre + Vector2.from_angle(angle) * 52.0, centre + Vector2.from_angle(angle) * 72.0, Color.WHITE, 4.0, true)
	var police := ThemeDB.fallback_font
	c.draw_string(police, centre + Vector2(-R, 14), str(roundi(kmh)), HORIZONTAL_ALIGNMENT_CENTER, R * 2, 46, Color.WHITE)
	c.draw_string(police, centre + Vector2(-R, 42), "km/h", HORIZONTAL_ALIGNMENT_CENTER, R * 2, 20, OR)
	if recul:
		c.draw_string(police, centre + Vector2(-R, 68), "R", HORIZONTAL_ALIGNMENT_CENTER, R * 2, 24, ROUGE)
