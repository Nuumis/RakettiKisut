extends Control
## Small pictures drawn with circles and lines, so the game needs no image files.
## Set `kind` to an item id ("coin", "fish", "candy", "banana" ...), to a part
## of her that clothes go on ("jacket", "head", "neck", "dress", "feet"), or to
## a controller button ("ps_square", "ps_cross", "ps_circle", "ps_triangle",
## "ps_l1", "ps_r1"). Clothes pictures are drawn in `tint`.

const Pal := preload("res://scripts/pal.gd")
const Decor := preload("res://scripts/decor.gd")

var kind := "coin":
	set(value):
		kind = value
		queue_redraw()

var tint := Pal.SCARLET:
	set(value):
		tint = value
		queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	match kind:
		"coin":
			draw_circle(c, s * 0.46, Pal.COFFEE)
			draw_circle(c, s * 0.38, Pal.GOLD)
			draw_arc(c, s * 0.27, 0.0, TAU, 24, Pal.WOOD[0], s * 0.05)
			draw_circle(c, s * 0.09, Pal.WOOD[0])
		"fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish":
			var look: Array = Decor.FISH_LOOKS[kind]
			_fish(s, c, Color(look[0][0]), Color(look[1][0]), Color(look[3][0]))
		"mystery":
			# A fish shape in shadow, with a question mark: not caught yet.
			_fish(s, c, Color(Pal.COFFEE, 0.35), Color(Pal.COFFEE, 0.25), Color(Pal.COFFEE, 0.35))
			var font := get_theme_default_font()
			draw_string(font, c + Vector2(-s * 0.12, s * 0.16), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.5), Pal.COFFEE)
		"rod_good", "rod_best":
			var grip := c + Vector2(-s * 0.34, s * 0.36)
			var tip := c + Vector2(s * 0.32, -s * 0.38)
			draw_line(grip, tip, Pal.COFFEE, s * 0.1)
			draw_line(grip, tip, Pal.GOLD if kind == "rod_best" else Pal.SCARLET, s * 0.05)
			draw_circle(grip + (tip - grip) * 0.2, s * 0.09, Pal.COFFEE)
			draw_circle(grip + (tip - grip) * 0.2, s * 0.06, Pal.LEMON)
			draw_line(tip, tip + Vector2(0.0, s * 0.5), Pal.COFFEE, s * 0.03)
		"lure_spoon":
			draw_colored_polygon(_ellipse(c, s * 0.2, s * 0.36), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c, s * 0.15, s * 0.3), Color("d8d8c8"))
			draw_circle(c + Vector2(0.0, s * 0.36), s * 0.06, Pal.SCARLET)
		"lure_fly":
			draw_line(c + Vector2(0.0, -s * 0.3), c + Vector2(0.0, s * 0.3), Pal.COFFEE, s * 0.08)
			for side in [-1.0, 1.0]:
				draw_colored_polygon(_ellipse(c + Vector2(s * 0.18 * side, -s * 0.05), s * 0.18, s * 0.09), Color("8fb8e8"))
			draw_circle(c + Vector2(0.0, -s * 0.3), s * 0.07, Pal.SCARLET)
		"lure_glow":
			draw_circle(c, s * 0.3, Pal.COFFEE)
			draw_circle(c, s * 0.24, Color("7fe0d0"))
			draw_circle(c, s * 0.1, Pal.LEMON)
		"cooked_fish":
			_fish(s, c, Pal.GINGER[0], Pal.GOLD, Pal.WOOD[0])
		"candy":
			var left := PackedVector2Array([
				c + Vector2(-s * 0.2, 0.0), c + Vector2(-s * 0.46, -s * 0.2), c + Vector2(-s * 0.46, s * 0.2)])
			var right := PackedVector2Array([
				c + Vector2(s * 0.2, 0.0), c + Vector2(s * 0.46, -s * 0.2), c + Vector2(s * 0.46, s * 0.2)])
			draw_colored_polygon(left, Pal.COFFEE)
			draw_colored_polygon(right, Pal.COFFEE)
			draw_colored_polygon(_grow(left, c + Vector2(-s * 0.37, 0.0), 0.7), Pal.LEMON)
			draw_colored_polygon(_grow(right, c + Vector2(s * 0.37, 0.0), 0.7), Pal.LEMON)
			draw_circle(c, s * 0.27, Pal.COFFEE)
			draw_circle(c, s * 0.2, Pal.SCARLET)
			draw_arc(c, s * 0.1, 0.4, 3.6, 12, Pal.LEMON, s * 0.05)
		"soda":
			# A bottle with a pale label and a cap.
			_shape(s, c, [Vector2(-0.17, 0.42), Vector2(0.17, 0.42), Vector2(0.17, -0.04), Vector2(0.075, -0.2),
					Vector2(0.075, -0.34), Vector2(-0.075, -0.34), Vector2(-0.075, -0.2), Vector2(-0.17, -0.04)],
					Pal.SCARLET)
			draw_rect(Rect2(c + Vector2(-s * 0.17, s * 0.1), Vector2(s * 0.34, s * 0.16)), Pal.LEMON)
			draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.44), Vector2(s * 0.2, s * 0.1)), Pal.COFFEE)
		"lollipop":
			draw_line(c + Vector2(0.0, s * 0.05), c + Vector2(0.0, s * 0.46), Pal.COFFEE, s * 0.1)
			draw_line(c + Vector2(0.0, s * 0.05), c + Vector2(0.0, s * 0.44), Pal.LEMON, s * 0.05)
			var sweet := c + Vector2(0.0, -s * 0.13)
			draw_circle(sweet, s * 0.32, Pal.COFFEE)
			draw_circle(sweet, s * 0.26, Pal.SCARLET)
			draw_arc(sweet, s * 0.14, 0.0, TAU, 20, Pal.LEMON, s * 0.06)
			draw_circle(sweet, s * 0.05, Pal.LEMON)
		"rod":
			var grip := c + Vector2(-s * 0.34, s * 0.36)
			var tip := c + Vector2(s * 0.32, -s * 0.38)
			draw_line(grip, tip, Pal.COFFEE, s * 0.1)
			draw_line(grip, tip, Pal.WOOD[0], s * 0.05)
			draw_line(tip, tip + Vector2(0.0, s * 0.5), Pal.COFFEE, s * 0.03)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.09, Pal.COFFEE)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.055, Pal.SCARLET)
		"bow":
			_shape(s, c, [Vector2(0.0, 0.0), Vector2(-0.44, -0.28), Vector2(-0.44, 0.28)], Pal.SCARLET)
			_shape(s, c, [Vector2(0.0, 0.0), Vector2(0.44, -0.28), Vector2(0.44, 0.28)], Pal.SCARLET)
			draw_circle(c, s * 0.15, Pal.COFFEE)
			draw_circle(c, s * 0.1, Pal.RED[1])
		"chanterelle":
			_funnel(s, c, Color("f2b33d"), Color("e09a2a"))
		"false_chanterelle":
			# Nearly the same as a chanterelle: only a touch more orange.
			_funnel(s, c, Color("f0a032"), Color("de8422"))
		"cooked_chanterelle", "cooked_false_chanterelle":
			_funnel(s, c, Color("c97e2e"), Color("a5602a"))
		"magic_mushroom":
			draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.02), Vector2(s * 0.2, s * 0.42)), Pal.COFFEE)
			draw_rect(Rect2(c + Vector2(-s * 0.06, 0.0), Vector2(s * 0.12, s * 0.38)), Pal.LEMON)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.04), s * 0.42), Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.02), s * 0.36), Color("9b5fc0"))
			for spot in [Vector2(-0.16, -0.12), Vector2(0.1, -0.2), Vector2(0.2, -0.05)]:
				draw_circle(c + spot * s, s * 0.05, Pal.LEMON)
		"banana":
			var outline := PackedVector2Array()
			var fill := PackedVector2Array()
			for i in 13:
				var a := lerpf(0.35, PI - 0.35, i / 12.0)
				fill.append(c + Vector2(cos(a), sin(a) - 0.55) * s * 0.42)
			for i in 13:
				var a := lerpf(PI - 0.35, 0.35, i / 12.0)
				fill.append(c + Vector2(cos(a) * 0.85, sin(a) * 0.6 - 0.48) * s * 0.42)
			for point in fill:
				outline.append(c + (point - c) * 1.12 + Vector2(0.0, -s * 0.01))
			draw_colored_polygon(outline, Pal.COFFEE)
			draw_colored_polygon(fill, Color("f2d24c"))
			draw_circle(c + Vector2(-s * 0.36, -s * 0.12), s * 0.05, Pal.COFFEE)
			draw_circle(c + Vector2(s * 0.3, -s * 0.36), s * 0.06, Pal.LEMON)
		"ps_square", "ps_cross", "ps_circle", "ps_triangle":
			_ps_button(s, c)
		"ps_l1", "ps_r1":
			var box := Rect2(c - Vector2(s * 0.48, s * 0.3), Vector2(s * 0.96, s * 0.6))
			draw_style_box(_rounded(Pal.COFFEE, s * 0.16), box)
			var font := get_theme_default_font()
			var label := "L1" if kind == "ps_l1" else "R1"
			var size_px := int(s * 0.42)
			var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			draw_string(font, c + Vector2(-width * 0.5, s * 0.15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Pal.LEMON)
		"blaster":
			_shape(s, c, [Vector2(-0.4, -0.18), Vector2(0.2, -0.18), Vector2(0.2, 0.06), Vector2(-0.4, 0.06)], Color("4a8fd0"))
			_shape(s, c, [Vector2(0.2, -0.12), Vector2(0.46, -0.12), Vector2(0.46, 0.0), Vector2(0.2, 0.0)], Color("f08a3c"))
			_shape(s, c, [Vector2(-0.3, 0.06), Vector2(-0.1, 0.06), Vector2(-0.16, 0.38), Vector2(-0.34, 0.38)], Color("f08a3c"))
		"rocket_engine":
			_shape(s, c, [Vector2(-0.22, -0.36), Vector2(0.22, -0.36), Vector2(0.32, 0.2), Vector2(-0.32, 0.2)], Pal.SCARLET)
			_shape(s, c, [Vector2(-0.2, 0.2), Vector2(0.2, 0.2), Vector2(0.12, 0.42), Vector2(-0.12, 0.42)], Pal.COFFEE)
		"rocket_window":
			draw_circle(c, s * 0.42, Pal.COFFEE)
			draw_circle(c, s * 0.34, Pal.LEMON)
			draw_circle(c, s * 0.26, Color("3fa08a"))
			draw_circle(c + Vector2(-s * 0.08, -s * 0.08), s * 0.07, Pal.LEMON)
		"magic_stone":
			_shape(s, c, [Vector2(0.0, -0.44), Vector2(0.26, -0.05), Vector2(0.0, 0.44), Vector2(-0.26, -0.05)], Color("8ff0ff"))
			draw_line(c + Vector2(0.0, -s * 0.3), c + Vector2(0.0, s * 0.3), Pal.LEMON, s * 0.04)
		"furn_rug", "furn_lamp", "furn_plant", "furn_chair":
			var colour: Color = {"furn_rug": Pal.SCARLET, "furn_lamp": Pal.GOLD, "furn_plant": Pal.WILLOW, "furn_chair": Pal.TURF}[kind]
			_shape(s, c, [Vector2(-0.36, -0.2), Vector2(0.36, -0.2), Vector2(0.36, 0.34), Vector2(-0.36, 0.34)], colour)
			_shape(s, c, [Vector2(-0.4, -0.2), Vector2(0.0, -0.44), Vector2(0.4, -0.2)], Pal.COFFEE)
		"jacket":
			# Two sleeves behind, the body in front, and a line down the middle.
			_shape(s, c, [Vector2(-0.18, -0.32), Vector2(-0.46, 0.12), Vector2(-0.3, 0.22), Vector2(-0.12, -0.02)], tint)
			_shape(s, c, [Vector2(0.18, -0.32), Vector2(0.46, 0.12), Vector2(0.3, 0.22), Vector2(0.12, -0.02)], tint)
			_shape(s, c, [Vector2(-0.2, -0.34), Vector2(0.2, -0.34), Vector2(0.27, 0.38), Vector2(-0.27, 0.38)], tint)
			draw_line(c + Vector2(0.0, -s * 0.3), c + Vector2(0.0, s * 0.36), Pal.COFFEE, s * 0.035)
		"head":
			# A hat: a wide brim and a round top.
			draw_colored_polygon(_ellipse(c + Vector2(0.0, s * 0.14), s * 0.47, s * 0.15), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, s * 0.14), s * 0.41, s * 0.1), tint)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.12), s * 0.3), Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.12), s * 0.24), tint)
		"neck":
			# A scarf: a loop with one end hanging down.
			_shape(s, c, [Vector2(-0.06, -0.05), Vector2(0.14, -0.05), Vector2(0.14, 0.42), Vector2(-0.06, 0.42)], tint)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, -s * 0.14), s * 0.38, s * 0.22), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, -s * 0.14), s * 0.32, s * 0.16), tint)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, -s * 0.17), s * 0.16, s * 0.06), Pal.COFFEE)
		"dress":
			_shape(s, c, [Vector2(-0.11, -0.38), Vector2(0.11, -0.38), Vector2(0.15, -0.1), Vector2(0.38, 0.38),
					Vector2(-0.38, 0.38), Vector2(-0.15, -0.1)], tint)
		"feet":
			# One boot seen from the side.
			_shape(s, c, [Vector2(-0.2, -0.38), Vector2(0.04, -0.38), Vector2(0.04, 0.12), Vector2(0.32, 0.2),
					Vector2(0.32, 0.38), Vector2(-0.2, 0.38)], tint)


## A chanterelle-like mushroom: a wavy funnel-shaped cap on a short stem.
func _funnel(s: float, c: Vector2, cap: Color, under: Color) -> void:
	_shape(s, c, [Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2(0.07, 0.42), Vector2(-0.07, 0.42)], under)
	_shape(s, c, [Vector2(-0.42, -0.2), Vector2(-0.2, -0.32), Vector2(0.0, -0.26), Vector2(0.22, -0.34),
			Vector2(0.42, -0.2), Vector2(0.1, 0.04), Vector2(-0.1, 0.04)], cap)


## A round PlayStation-style face button: a dark disc with the symbol in its colour.
func _ps_button(s: float, c: Vector2) -> void:
	draw_circle(c, s * 0.48, Pal.COFFEE)
	draw_circle(c, s * 0.42, Color("3a2a26"))
	var w := s * 0.08
	match kind:
		"ps_square":
			var r := s * 0.17
			var color := Color("e889c2")
			draw_polyline(PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r),
					c + Vector2(-r, r), c + Vector2(-r, -r)]), color, w)
		"ps_cross":
			var r := s * 0.18
			var color := Color("8fb8e8")
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), color, w)
			draw_line(c + Vector2(r, -r), c + Vector2(-r, r), color, w)
		"ps_circle":
			draw_arc(c, s * 0.19, 0.0, TAU, 24, Color("ec6f6f"), w)
		"ps_triangle":
			var r := s * 0.22
			var color := Color("6fd0b0")
			draw_polyline(PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r * 0.95, r * 0.65),
					c + Vector2(-r * 0.95, r * 0.65), c + Vector2(0.0, -r)]), color, w)


func _rounded(fill: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	return style


## A fish facing left: body, belly, tail and an eye.
func _fish(s: float, c: Vector2, body: Color, belly: Color, tail_color: Color) -> void:
	var tail := PackedVector2Array([
		c + Vector2(s * 0.18, 0.0), c + Vector2(s * 0.44, -s * 0.2), c + Vector2(s * 0.44, s * 0.2)])
	draw_colored_polygon(_grow(tail, c + Vector2(s * 0.35, 0.0), 1.25), Pal.COFFEE)
	draw_colored_polygon(_ellipse(c + Vector2(-s * 0.06, 0.0), s * 0.36, s * 0.25), Pal.COFFEE)
	draw_colored_polygon(tail, tail_color)
	draw_colored_polygon(_ellipse(c + Vector2(-s * 0.06, 0.0), s * 0.3, s * 0.19), body)
	draw_colored_polygon(_ellipse(c + Vector2(-s * 0.06, s * 0.08), s * 0.22, s * 0.08), belly)
	draw_circle(c + Vector2(-s * 0.2, -s * 0.04), s * 0.045, Pal.COFFEE)


## Draws a shape given by corner points (in units of the icon's size, measured
## from its middle) with a dark outline round it.
func _shape(s: float, c: Vector2, corners: Array, fill: Color) -> void:
	var points := PackedVector2Array()
	var middle := Vector2.ZERO
	for corner in corners:
		var point: Vector2 = c + corner * s
		points.append(point)
		middle += point
	middle /= float(corners.size())
	var outline := PackedVector2Array()
	for point in points:
		var away := point - middle
		outline.append(point + away.normalized() * s * 0.045)
	draw_colored_polygon(outline, Pal.COFFEE)
	draw_colored_polygon(points, fill)


func _ellipse(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		points.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return points


## The top half of a circle, standing on `centre`.
func _dome(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		points.append(centre + Vector2(cos(a), sin(a)) * radius)
	return points


## The same shape made bigger or smaller around a point: used to draw dark outlines.
func _grow(points: PackedVector2Array, around: Vector2, factor: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(around + (p - around) * factor)
	return out
