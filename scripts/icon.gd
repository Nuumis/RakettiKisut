extends Control
## Small pictures drawn with circles and lines, so the game needs no image files.
## Set `kind` to an item id ("coin", "fish", "candy", "jacket_rain" ...) or to a
## controller button ("ps_square", "ps_cross", "ps_circle", "ps_triangle",
## "ps_l1", "ps_r1", "ps_stick_l", "ps_stick_r", "ps_up").
##
## Every piece of clothing gets a picture of exactly that piece: its "style" in
## items.gd picks the shape (the same styles as in outfit.gd) and its "color"
## and "trim" the colours. See _garment().

const Pal := preload("res://scripts/pal.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")

var kind := "coin":
	set(value):
		kind = value
		queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	if Items.ITEMS.get(kind, {}).has("wear"):
		_garment(s, c, Items.ITEMS[kind])
		return
	match kind:
		"coin":
			draw_circle(c, s * 0.46, Pal.COFFEE)
			draw_circle(c, s * 0.38, Pal.GOLD)
			draw_arc(c, s * 0.27, 0.0, TAU, 24, Pal.WOOD[0], s * 0.05)
			draw_circle(c, s * 0.09, Pal.WOOD[0])
		"fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish", "herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish":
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
		"no_lure":
			# A bare hook on its line.
			draw_line(c + Vector2(0.06, -0.44) * s, c + Vector2(0.06, 0.12) * s, Pal.COFFEE, s * 0.07)
			draw_arc(c + Vector2(-0.1, 0.12) * s, s * 0.16, 0.0, PI, 14, Pal.COFFEE, s * 0.07)
			draw_line(c + Vector2(-0.26, 0.12) * s, c + Vector2(-0.16, 0.02) * s, Pal.COFFEE, s * 0.06)
			draw_circle(c + Vector2(0.06, -0.2) * s, s * 0.1, Pal.COFFEE)
			draw_circle(c + Vector2(0.06, -0.2) * s, s * 0.065, Pal.SCARLET)
		"lure_glow":
			draw_circle(c, s * 0.3, Pal.COFFEE)
			draw_circle(c, s * 0.24, Color("7fe0d0"))
			draw_circle(c, s * 0.1, Pal.LEMON)
		"lure_banana":
			# A little banana with a hook under it.
			var fruit := PackedVector2Array()
			for i in 11:
				fruit.append(c + Vector2.from_angle(lerpf(2.2, 4.2, i / 10.0)) * Vector2(s * 0.34, s * 0.36) + Vector2(s * 0.2, -s * 0.04))
			draw_polyline(fruit, Pal.COFFEE, s * 0.24)
			draw_polyline(fruit, Color("f2d24c"), s * 0.15)
			draw_circle(fruit[10], s * 0.07, Pal.COFFEE)
			draw_arc(c + Vector2(s * 0.1, s * 0.3), s * 0.1, -0.2, PI, 10, Pal.COFFEE, s * 0.05)
			draw_circle(fruit[0], s * 0.05, Pal.SCARLET)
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
		"magic_yarn":
			# A red ball of yarn with its end hanging out.
			draw_arc(c + Vector2(0.2, 0.22) * s, s * 0.2, -0.2, 1.9, 12, Pal.COFFEE, s * 0.1)
			draw_arc(c + Vector2(0.2, 0.22) * s, s * 0.2, -0.2, 1.9, 12, Pal.SCARLET, s * 0.05)
			draw_circle(c + Vector2(-0.04, -0.04) * s, s * 0.36, Pal.COFFEE)
			draw_circle(c + Vector2(-0.04, -0.04) * s, s * 0.31, Pal.SCARLET)
			for k in 3:
				draw_arc(c + Vector2(-0.3 + k * 0.05, -0.28 + k * 0.02) * s, s * (0.24 + k * 0.1), 0.1, 1.5, 14, Pal.ROSE[0], s * 0.035)
		"builder_hammer":
			# A hammer with a blue head, and a star beside it.
			draw_line(c + Vector2(-0.3, 0.4) * s, c + Vector2(0.1, -0.1) * s, Pal.COFFEE, s * 0.18)
			draw_line(c + Vector2(-0.28, 0.375) * s, c + Vector2(0.1, -0.1) * s, Pal.GINGER[0], s * 0.1)
			_shape(s, c, [Vector2(-0.2, -0.26), Vector2(0.03, -0.46), Vector2(0.42, -0.02), Vector2(0.2, 0.18)], Pal.DENIM[0])
			_flat(s, c, [Vector2(-0.12, -0.25), Vector2(0.02, -0.37), Vector2(0.08, -0.3), Vector2(-0.06, -0.18)], Pal.WHITE[0])
			for k in 2:
				var at: Vector2 = c + [Vector2(0.34, 0.34), Vector2(-0.36, -0.12)][k] * s
				for way: Vector2 in [Vector2(0.1, 0.0), Vector2(0.0, 0.1)]:
					draw_line(at - way * s, at + way * s, Pal.GOLD, s * 0.05)
		"bike_remote":
			# A yellow handlebar with a button: two grips, a board in the middle and a feeler.
			draw_line(c + Vector2(0.0, -0.12) * s, c + Vector2(0.14, -0.4) * s, Pal.COFFEE, s * 0.07)
			draw_circle(c + Vector2(0.14, -0.4) * s, s * 0.085, Pal.COFFEE)
			draw_circle(c + Vector2(0.14, -0.4) * s, s * 0.05, Color("ffe98a"))
			draw_line(c + Vector2(-0.44, -0.06) * s, c + Vector2(0.44, -0.06) * s, Pal.COFFEE, s * 0.15)
			for side: float in [-1.0, 1.0]:
				draw_line(c + Vector2(0.24 * side, -0.06) * s, c + Vector2(0.42 * side, -0.06) * s, Pal.ROSE[0], s * 0.09)
			_shape(s, c, [Vector2(-0.2, -0.18), Vector2(0.2, -0.18), Vector2(0.16, 0.36), Vector2(-0.16, 0.36)], Pal.GOLD)
			draw_circle(c + Vector2(0.0, 0.1) * s, s * 0.13, Pal.COFFEE)
			draw_circle(c + Vector2(0.0, 0.1) * s, s * 0.09, Pal.SCARLET)
		"rover_remote":
			# A white box with a big red button, two small ones and a feeler.
			draw_line(c + Vector2(0.17, -0.2) * s, c + Vector2(0.28, -0.4) * s, Pal.COFFEE, s * 0.07)
			draw_circle(c + Vector2(0.28, -0.4) * s, s * 0.085, Pal.COFFEE)
			draw_circle(c + Vector2(0.28, -0.4) * s, s * 0.05, Color("ffe98a"))
			_shape(s, c, [Vector2(-0.25, -0.22), Vector2(0.25, -0.22), Vector2(0.25, 0.42), Vector2(-0.25, 0.42)], Pal.WHITE[0])
			draw_circle(c + Vector2(0.0, 0.2) * s, s * 0.15, Pal.COFFEE)
			draw_circle(c + Vector2(0.0, 0.2) * s, s * 0.11, Pal.SCARLET)
			for side: float in [-1.0, 1.0]:
				draw_circle(c + Vector2(0.11 * side, -0.08) * s, s * 0.06, Pal.COFFEE)
				draw_circle(c + Vector2(0.11 * side, -0.08) * s, s * 0.035, Pal.GOLD)
		"rod":
			var grip := c + Vector2(-s * 0.34, s * 0.36)
			var tip := c + Vector2(s * 0.32, -s * 0.38)
			draw_line(grip, tip, Pal.COFFEE, s * 0.1)
			draw_line(grip, tip, Pal.WOOD[0], s * 0.05)
			draw_line(tip, tip + Vector2(0.0, s * 0.5), Pal.COFFEE, s * 0.03)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.09, Pal.COFFEE)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.055, Pal.SCARLET)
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
		"ps_up":
			# The four arrows, with the upper one lit.
			draw_circle(c, s * 0.48, Pal.COFFEE)
			draw_circle(c, s * 0.42, Color("3a2a26"))
			var arm := s * 0.1
			draw_rect(Rect2(c - Vector2(arm, s * 0.3), Vector2(arm * 2.0, s * 0.6)), Color("77777f"))
			draw_rect(Rect2(c - Vector2(s * 0.3, arm), Vector2(s * 0.6, arm * 2.0)), Color("77777f"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s * 0.36), c + Vector2(arm * 1.9, -s * 0.1), c + Vector2(-arm * 1.9, -s * 0.1)]), Pal.LEMON)
		"ps_stick_l", "ps_stick_r":
			# A stick seen from above, with its letter.
			draw_circle(c, s * 0.46, Color("2b2b33"))
			draw_circle(c, s * 0.34, Color("55555f"))
			var letter_font := get_theme_default_font()
			var letter := "L" if kind == "ps_stick_l" else "R"
			var letter_size := int(s * 0.46)
			var letter_wide := letter_font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
			draw_string(letter_font, c + Vector2(-letter_wide * 0.5, s * 0.17), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, Pal.LEMON)
		"grapple":
			# A golden hook with three claws on a rope.
			for pass_number in 2:
				var ink: Color = Pal.COFFEE if pass_number == 0 else Pal.PLUM[0]
				draw_polyline(PackedVector2Array([c + Vector2(-0.4, 0.42) * s, c + Vector2(-0.22, 0.12) * s, c + Vector2(-0.12, 0.22) * s, c + Vector2(0.06, -0.06) * s]), ink, s * (0.16 if pass_number == 0 else 0.08))
			for claw: Array in [[Vector2(0.04, -0.06), Vector2(-0.2, -0.14), Vector2(-0.14, -0.4)], [Vector2(0.08, -0.08), Vector2(0.24, -0.26), Vector2(0.18, -0.46)], [Vector2(0.06, -0.04), Vector2(0.16, 0.18), Vector2(0.42, 0.1)]]:
				var line := PackedVector2Array(claw.map(func(v: Vector2) -> Vector2: return c + v * s))
				draw_polyline(line, Pal.COFFEE, s * 0.17)
				draw_polyline(line, Pal.YELLOW[0], s * 0.09)
			draw_circle(c + Vector2(0.06, -0.06) * s, s * 0.11, Pal.COFFEE)
			draw_circle(c + Vector2(0.06, -0.06) * s, s * 0.07, Pal.YELLOW[0])
		"blaster":
			_shape(s, c, [Vector2(-0.4, -0.18), Vector2(0.2, -0.18), Vector2(0.2, 0.06), Vector2(-0.4, 0.06)], Color("4a8fd0"))
			_shape(s, c, [Vector2(0.2, -0.12), Vector2(0.46, -0.12), Vector2(0.46, 0.0), Vector2(0.2, 0.0)], Color("f08a3c"))
			_shape(s, c, [Vector2(-0.3, 0.06), Vector2(-0.1, 0.06), Vector2(-0.16, 0.38), Vector2(-0.34, 0.38)], Color("f08a3c"))
		"snow_cannon":
			_shape(s, c, [Vector2(-0.42, -0.2), Vector2(0.16, -0.2), Vector2(0.16, 0.08), Vector2(-0.42, 0.08)], Color("8fd3ea"))
			_shape(s, c, [Vector2(0.12, -0.26), Vector2(0.3, -0.26), Vector2(0.3, 0.14), Vector2(0.12, 0.14)], Pal.WHITE[0])
			_shape(s, c, [Vector2(-0.3, 0.08), Vector2(-0.1, 0.08), Vector2(-0.16, 0.38), Vector2(-0.34, 0.38)], Color("4a8fd0"))
			draw_circle(c + Vector2(0.38, -0.06) * s, s * 0.12, Pal.COFFEE)
			draw_circle(c + Vector2(0.38, -0.06) * s, s * 0.085, Color.WHITE)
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
		"furn_rug":
			draw_colored_polygon(_ellipse(c, s * 0.48, s * 0.3), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c, s * 0.43, s * 0.255), Pal.ROSE[0])
			draw_colored_polygon(_ellipse(c, s * 0.3, s * 0.175), Pal.CREAM[0])
			draw_colored_polygon(_ellipse(c, s * 0.15, s * 0.09), Pal.SCARLET)
		"furn_lamp":
			draw_line(c + Vector2(0.0, -s * 0.1), c + Vector2(0.0, s * 0.4), Pal.COFFEE, s * 0.07)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, s * 0.4), s * 0.2, s * 0.06), Pal.COFFEE)
			_shape(s, c, [Vector2(-0.15, -0.42), Vector2(0.15, -0.42), Vector2(0.3, -0.06), Vector2(-0.3, -0.06)], Pal.YELLOW[0])
		"furn_plant":
			for leaf in [Vector2(-0.2, -0.1), Vector2(0.2, -0.1), Vector2(-0.1, -0.27), Vector2(0.12, -0.27)]:
				draw_circle(c + leaf * s, s * 0.19, Pal.COFFEE)
			for leaf in [Vector2(-0.2, -0.1), Vector2(0.2, -0.1), Vector2(-0.1, -0.27), Vector2(0.12, -0.27)]:
				draw_circle(c + leaf * s, s * 0.145, Pal.LEAF[0])
			_shape(s, c, [Vector2(-0.23, 0.08), Vector2(0.23, 0.08), Vector2(0.16, 0.42), Vector2(-0.16, 0.42)], Pal.GINGER[0])
		"furn_chair":
			_shape(s, c, [Vector2(-0.26, -0.38), Vector2(0.26, -0.38), Vector2(0.28, 0.1), Vector2(-0.28, 0.1)], Pal.LEAF[0])
			_shape(s, c, [Vector2(-0.3, 0.06), Vector2(0.3, 0.06), Vector2(0.3, 0.34), Vector2(-0.3, 0.34)], Pal.GRASS[0])
			for side in [-1.0, 1.0]:
				_shape(s, c, [Vector2(0.28 * side, -0.1), Vector2(0.43 * side, -0.1), Vector2(0.43 * side, 0.38),
						Vector2(0.28 * side, 0.38)], Pal.LEAF[0])


# ------------------------------------------------------------ clothes

## One piece of clothing, in its own shape and colours.
func _garment(s: float, c: Vector2, item: Dictionary) -> void:
	var main: Color = Pal.pair_named(item.get("color", "RED"))[0]
	var dark: Color = Pal.pair_named(item.get("color", "RED"))[1]
	var trim: Color = Pal.pair_named(item.get("trim", "CREAM"))[0]
	var style: String = item.get("style", "")
	match item["wear"]:
		"jacket":
			_jacket(s, c, style, main, dark, trim)
		"head":
			_hat(s, c, style, main, dark, trim)
		"neck":
			_scarf(s, c, main, dark, trim)
		"necklace":
			_necklace(s, c, style, main, trim)
		"dress":
			# Little sleeves, a wide skirt with a pale hem, and a collar.
			for side in [-1.0, 1.0]:
				_shape(s, c, [Vector2(0.08 * side, -0.36), Vector2(0.28 * side, -0.24), Vector2(0.21 * side, -0.11),
						Vector2(0.1 * side, -0.16)], main)
			_shape(s, c, [Vector2(-0.12, -0.38), Vector2(0.12, -0.38), Vector2(0.13, -0.08), Vector2(0.4, 0.4),
					Vector2(-0.4, 0.4), Vector2(-0.13, -0.08)], main)
			_flat(s, c, [Vector2(-0.35, 0.31), Vector2(0.35, 0.31), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)], trim)
			_flat(s, c, [Vector2(-0.12, -0.38), Vector2(0.12, -0.38), Vector2(0.0, -0.25)], trim)
			draw_line(c + Vector2(-0.13, -0.08) * s, c + Vector2(0.13, -0.08) * s, dark, s * 0.04)
		"feet":
			# A pair of boots, one a little behind the other.
			for at in [Vector2(0.1, -0.05), Vector2(-0.14, 0.04)]:
				_shape(s, c, [at + Vector2(-0.16, -0.36), at + Vector2(0.06, -0.36), at + Vector2(0.06, 0.08),
						at + Vector2(0.28, 0.16), at + Vector2(0.29, 0.32), at + Vector2(-0.16, 0.32)], main)
				draw_line(c + (at + Vector2(-0.16, -0.27)) * s, c + (at + Vector2(0.06, -0.27)) * s, dark, s * 0.045)
				draw_line(c + (at + Vector2(-0.17, 0.31)) * s, c + (at + Vector2(0.3, 0.31)) * s, Pal.COFFEE, s * 0.06)


		"back" when style == "baby_monkey":
			# The face of the baby monkey.
			for side: float in [-1.0, 1.0]:
				draw_circle(c + Vector2(0.33 * side, 0.02) * s, s * 0.15, Pal.COFFEE)
				draw_circle(c + Vector2(0.33 * side, 0.02) * s, s * 0.11, main)
				draw_circle(c + Vector2(0.33 * side, 0.02) * s, s * 0.06, trim)
			draw_circle(c, s * 0.35, Pal.COFFEE)
			draw_circle(c, s * 0.31, main)
			for side: float in [-1.0, 1.0]:
				draw_circle(c + Vector2(0.1 * side, -0.03) * s, s * 0.13, trim)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.12) * s, s * 0.2, s * 0.14), trim)
			for side: float in [-1.0, 1.0]:
				draw_circle(c + Vector2(0.1 * side, -0.02) * s, s * 0.04, Pal.COFFEE)
			draw_arc(c + Vector2(0.0, 0.1) * s, s * 0.08, 0.3, PI - 0.3, 10, Pal.COFFEE, s * 0.035)
		"pack" when style == "wings":
			# Butterfly wings.
			for side: float in [-1.0, 1.0]:
				_shape(s, c, [Vector2(0.02 * side, 0.04), Vector2(0.14 * side, -0.24), Vector2(0.34 * side, -0.4), Vector2(0.45 * side, -0.3), Vector2(0.4 * side, -0.06), Vector2(0.2 * side, 0.06)], main)
				_shape(s, c, [Vector2(0.02 * side, 0.0), Vector2(0.24 * side, 0.02), Vector2(0.36 * side, 0.14), Vector2(0.3 * side, 0.34), Vector2(0.14 * side, 0.26)], main)
				draw_circle(c + Vector2(0.29 * side, -0.2) * s, s * 0.08, trim)
				draw_circle(c + Vector2(0.22 * side, 0.14) * s, s * 0.06, trim)
			draw_line(c + Vector2(0.0, -0.14) * s, c + Vector2(0.0, 0.2) * s, Pal.COFFEE, s * 0.09)
		"pack":
			# A jetpack: two little tanks side by side, with flames.
			for x: float in [-0.17, 0.17]:
				_flat(s, c, [Vector2(x - 0.09, 0.26), Vector2(x + 0.09, 0.26), Vector2(x, 0.48)], Color("f7a83c"))
				_flat(s, c, [Vector2(x - 0.045, 0.26), Vector2(x + 0.045, 0.26), Vector2(x, 0.38)], Pal.LEMON)
				_shape(s, c, [Vector2(x - 0.08, 0.16), Vector2(x + 0.08, 0.16), Vector2(x + 0.11, 0.28), Vector2(x - 0.11, 0.28)], dark)
				_shape(s, c, [Vector2(x - 0.14, -0.2), Vector2(x, -0.42), Vector2(x + 0.14, -0.2), Vector2(x + 0.14, 0.18), Vector2(x - 0.14, 0.18)], main)
				_flat(s, c, [Vector2(x - 0.14, -0.2), Vector2(x, -0.42), Vector2(x + 0.14, -0.2)], trim)
			draw_circle(c, s * 0.08, Pal.COFFEE)
			draw_circle(c, s * 0.05, Pal.GOLD)


func _jacket(s: float, c: Vector2, style: String, main: Color, dark: Color, trim: Color) -> void:
	# Raincoats and winter coats are long, the others stop at the waist.
	var long := style == "rain" or style == "fur"
	var hem := 0.42 if long else 0.3
	var wide := 0.29 if long else 0.23
	if style == "rain" or style == "hood":
		# The hood stands up behind the neck.
		draw_circle(c + Vector2(0.0, -0.28) * s, s * 0.2, Pal.COFFEE)
		draw_circle(c + Vector2(0.0, -0.28) * s, s * 0.155, dark)
	if style == "puffer":
		# Fat sleeves and a body quilted in three fat rolls, with a high collar.
		for side in [-1.0, 1.0]:
			_shape(s, c, [Vector2(0.14 * side, -0.32), Vector2(0.3 * side, -0.28), Vector2(0.44 * side, 0.06),
					Vector2(0.43 * side, 0.2), Vector2(0.3 * side, 0.22), Vector2(0.2 * side, 0.0)], main)
			draw_line(c + Vector2(0.24 * side, -0.07) * s, c + Vector2(0.38 * side, -0.13) * s, dark, s * 0.04)
			draw_line(c + Vector2(0.29 * side, 0.08) * s, c + Vector2(0.43 * side, 0.03) * s, dark, s * 0.04)
		_shape(s, c, [Vector2(-0.11, -0.42), Vector2(0.11, -0.42), Vector2(0.13, -0.28), Vector2(-0.13, -0.28)], dark)
		_shape(s, c, [Vector2(-0.19, -0.31), Vector2(0.19, -0.31), Vector2(0.27, -0.16), Vector2(0.23, -0.08),
				Vector2(0.28, 0.04), Vector2(0.24, 0.13), Vector2(0.27, 0.24), Vector2(0.21, 0.34), Vector2(-0.21, 0.34),
				Vector2(-0.27, 0.24), Vector2(-0.24, 0.13), Vector2(-0.28, 0.04), Vector2(-0.23, -0.08), Vector2(-0.27, -0.16)], main)
		for y in [-0.08, 0.13]:
			draw_line(c + Vector2(-0.23, y) * s, c + Vector2(0.23, y) * s, dark, s * 0.045)
		draw_line(c + Vector2(0.0, -0.34) * s, c + Vector2(0.0, 0.38) * s, trim, s * 0.05)
		return
	for side in [-1.0, 1.0]:
		_shape(s, c, [Vector2(0.15 * side, -0.33), Vector2(0.45 * side, 0.12), Vector2(0.31 * side, 0.22),
				Vector2(0.12 * side, -0.02)], main)
		if style == "fur" or style == "stripe" or style == "buttons":
			# The cuff.
			_flat(s, c, [Vector2(0.39 * side, 0.03), Vector2(0.45 * side, 0.12), Vector2(0.31 * side, 0.22),
					Vector2(0.25 * side, 0.12)], trim)
	_shape(s, c, [Vector2(-0.18, -0.34), Vector2(0.18, -0.34), Vector2(wide, hem), Vector2(-wide, hem)], main)
	match style:
		"rain":
			draw_line(c + Vector2(0.0, -0.32) * s, c + Vector2(0.0, hem) * s, dark, s * 0.035)
			for y in [-0.18, 0.0, 0.18]:
				draw_circle(c + Vector2(0.07, y) * s, s * 0.04, Pal.COFFEE)
			for side in [-1.0, 1.0]:
				_flat(s, c, [Vector2(0.1 * side, 0.12), Vector2(0.23 * side, 0.12), Vector2(0.23 * side, 0.19),
						Vector2(0.1 * side, 0.19)], dark)
		"collar":
			draw_line(c + Vector2(0.0, -0.3) * s, c + Vector2(0.0, hem) * s, Pal.COFFEE, s * 0.035)
			for side in [-1.0, 1.0]:
				_shape(s, c, [Vector2(0.02 * side, -0.2), Vector2(0.17 * side, -0.36), Vector2(0.2 * side, -0.22)], trim)
				_flat(s, c, [Vector2(0.06 * side, -0.06), Vector2(0.17 * side, -0.06), Vector2(0.17 * side, 0.05),
						Vector2(0.06 * side, 0.05)], dark)
		"buttons":
			# A cardigan: a deep V at the neck and buttons down the front.
			_shape(s, c, [Vector2(-0.12, -0.36), Vector2(0.12, -0.36), Vector2(0.0, -0.12)], dark)
			draw_line(c + Vector2(0.0, -0.1) * s, c + Vector2(0.0, hem) * s, dark, s * 0.035)
			for y in [-0.02, 0.1, 0.22]:
				draw_circle(c + Vector2(0.0, y) * s, s * 0.045, trim)
		"hood":
			# The pocket across the tummy and two strings.
			_shape(s, c, [Vector2(-0.1, 0.04), Vector2(0.1, 0.04), Vector2(0.15, 0.22), Vector2(-0.15, 0.22)], trim)
			for side in [-1.0, 1.0]:
				draw_line(c + Vector2(0.06 * side, -0.3) * s, c + Vector2(0.06 * side, -0.1) * s, trim, s * 0.04)
		"fur":
			draw_line(c + Vector2(0.0, -0.3) * s, c + Vector2(0.0, hem) * s, dark, s * 0.035)
			for i in 6:
				draw_circle(c + Vector2(-0.27 + i * 0.108, hem) * s, s * 0.075, trim)
			for i in 5:
				draw_circle(c + Vector2(-0.16 + i * 0.08, -0.33) * s, s * 0.075, trim)
		"stripe":
			_flat(s, c, [Vector2(-0.195, -0.16), Vector2(0.195, -0.16), Vector2(0.205, -0.03), Vector2(-0.205, -0.03)], trim)
			draw_line(c + Vector2(0.0, -0.32) * s, c + Vector2(0.0, hem) * s, dark, s * 0.035)


func _hat(s: float, c: Vector2, style: String, main: Color, dark: Color, trim: Color) -> void:
	match style:
		"bow":
			_shape(s, c, [Vector2(0.0, 0.0), Vector2(-0.44, -0.28), Vector2(-0.44, 0.28)], main)
			_shape(s, c, [Vector2(0.0, 0.0), Vector2(0.44, -0.28), Vector2(0.44, 0.28)], main)
			draw_circle(c, s * 0.15, Pal.COFFEE)
			draw_circle(c, s * 0.1, dark)
		"beanie":
			draw_circle(c + Vector2(0.0, -0.3) * s, s * 0.14, Pal.COFFEE)
			draw_circle(c + Vector2(0.0, -0.3) * s, s * 0.1, trim)
			draw_colored_polygon(_dome(c + Vector2(0.0, 0.2) * s, s * 0.39), Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(0.0, 0.2) * s, s * 0.34), main)
			for x in [-0.17, 0.0, 0.17]:
				draw_line(c + Vector2(x * 0.5, -0.1) * s, c + Vector2(x, 0.1) * s, dark, s * 0.035)
			_shape(s, c, [Vector2(-0.36, 0.1), Vector2(0.36, 0.1), Vector2(0.36, 0.26), Vector2(-0.36, 0.26)], trim)
		"santa":
			_shape(s, c, [Vector2(-0.32, 0.16), Vector2(-0.2, -0.18), Vector2(0.06, -0.38), Vector2(0.36, -0.14), Vector2(0.18, -0.12), Vector2(0.32, 0.16)], main)
			draw_circle(c + Vector2(0.36, -0.08) * s, s * 0.12, Pal.COFFEE)
			draw_circle(c + Vector2(0.36, -0.08) * s, s * 0.08, trim)
			_shape(s, c, [Vector2(-0.38, 0.12), Vector2(0.38, 0.12), Vector2(0.38, 0.3), Vector2(-0.38, 0.3)], trim)
		"straw":
			# A wide brim with a ribbon round the crown.
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.14) * s, s * 0.48, s * 0.17), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.13) * s, s * 0.43, s * 0.125), main)
			_shape(s, c, [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(0.24, 0.12), Vector2(-0.24, 0.12)], main)
			_flat(s, c, [Vector2(-0.23, 0.02), Vector2(0.23, 0.02), Vector2(0.24, 0.13), Vector2(-0.24, 0.13)], trim)
		"cap":
			# Seen from the side, the peak to the right.
			draw_circle(c + Vector2(-0.1, -0.22) * s, s * 0.07, Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(-0.1, 0.2) * s, s * 0.39), Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(-0.1, 0.15) * s, s * 0.31), main)
			_shape(s, c, [Vector2(0.06, 0.1), Vector2(0.3, 0.11), Vector2(0.47, 0.21), Vector2(0.06, 0.19)], dark)
			_flat(s, c, [Vector2(-0.4, 0.07), Vector2(0.04, 0.07), Vector2(0.04, 0.15), Vector2(-0.4, 0.15)], trim)
			draw_circle(c + Vector2(-0.1, -0.22) * s, s * 0.04, trim)
		"flowers":
			# A ring of leaves with flowers all the way round.
			draw_arc(c, s * 0.3, 0.0, TAU, 28, Pal.COFFEE, s * 0.19)
			draw_arc(c, s * 0.3, 0.0, TAU, 28, main, s * 0.11)
			var petals := [trim, Pal.SCARLET, Pal.WHITE[0]]
			for i in 9:
				var at := c + Vector2.from_angle(i * TAU / 9.0 - PI * 0.5) * s * 0.3
				draw_circle(at, s * 0.1, petals[i % 3])
				draw_circle(at, s * 0.035, Pal.GOLD)


		"feelers":
			# A green band with two glowing balls on bent stalks.
			for side: float in [-1.0, 1.0]:
				var stalk := PackedVector2Array([c + Vector2(0.1 * side, 0.18) * s, c + Vector2(0.13 * side, -0.1) * s, c + Vector2(0.27 * side, -0.3) * s])
				draw_polyline(stalk, Pal.COFFEE, s * 0.12)
				draw_polyline(stalk, main, s * 0.06)
				draw_circle(c + Vector2(0.27 * side, -0.3) * s, s * 0.14, Pal.COFFEE)
				draw_circle(c + Vector2(0.27 * side, -0.3) * s, s * 0.1, Color("ffe98a"))
			draw_arc(c + Vector2(0.0, 0.46) * s, s * 0.34, PI + 0.35, TAU - 0.35, 16, Pal.COFFEE, s * 0.15)
			draw_arc(c + Vector2(0.0, 0.46) * s, s * 0.34, PI + 0.4, TAU - 0.4, 16, main, s * 0.09)
		"helmet":
			# A crash helmet with cat's ears, seen from the side.
			for x: float in [-0.2, 0.1]:
				_shape(s, c, [Vector2(x - 0.11, -0.2), Vector2(x, -0.44), Vector2(x + 0.11, -0.2)], main)
				_flat(s, c, [Vector2(x - 0.05, -0.23), Vector2(x, -0.36), Vector2(x + 0.05, -0.23)], trim)
			draw_circle(c + Vector2(-0.04, 0.02) * s, s * 0.35, Pal.COFFEE)
			draw_circle(c + Vector2(-0.04, 0.02) * s, s * 0.31, main)
			_shape(s, c, [Vector2(0.02, 0.2), Vector2(0.4, 0.2), Vector2(0.36, 0.36), Vector2(0.04, 0.36)], main)
			_shape(s, c, [Vector2(0.02, -0.08), Vector2(0.32, -0.08), Vector2(0.35, 0.18), Vector2(0.02, 0.18)], Color("8fe4ea"))
			_shape(s, c, [Vector2(0.06, -0.17), Vector2(0.46, -0.25), Vector2(0.44, -0.16), Vector2(0.06, -0.08)], dark)
			_flat(s, c, [Vector2(-0.33, -0.06), Vector2(-0.02, -0.06), Vector2(-0.02, 0.03), Vector2(-0.34, 0.03)], trim)
		"band":
			# A red band with a golden paw, tied at one side.
			_shape(s, c, [Vector2(0.28, -0.1), Vector2(0.48, 0.16), Vector2(0.4, 0.24), Vector2(0.24, 0.04)], main)
			_shape(s, c, [Vector2(0.26, 0.0), Vector2(0.36, 0.36), Vector2(0.24, 0.38), Vector2(0.2, 0.06)], main)
			_shape(s, c, [Vector2(-0.44, -0.2), Vector2(0.0, -0.1), Vector2(0.32, -0.2), Vector2(0.32, 0.06), Vector2(0.0, 0.16), Vector2(-0.44, 0.06)], main)
			draw_circle(c + Vector2(-0.07, 0.06) * s, s * 0.085, trim)
			for k in 3:
				draw_circle(c + Vector2(-0.07 + (k - 1) * 0.09, -0.06 - (0.02 if k == 1 else 0.0)) * s, s * 0.04, trim)
		"builder":
			# A yellow helmet with a peak and three white ridges.
			draw_circle(c + Vector2(0.0, 0.08) * s, s * 0.36, Pal.COFFEE)
			draw_circle(c + Vector2(0.0, 0.08) * s, s * 0.31, main)
			_shape(s, c, [Vector2(-0.46, 0.1), Vector2(0.46, 0.1), Vector2(0.42, 0.24), Vector2(-0.42, 0.24)], main)
			_flat(s, c, [Vector2(-0.42, 0.25), Vector2(0.42, 0.25), Vector2(0.42, 0.5), Vector2(-0.42, 0.5)], Color(0.0, 0.0, 0.0, 0.0))
			for x: float in [-0.15, 0.0, 0.15]:
				draw_line(c + Vector2(x, -0.2 + absf(x) * 0.4) * s, c + Vector2(x * 1.2, 0.07) * s, trim, s * 0.06)
		"antlers":
			# A pink band with a pair of glowing antlers.
			for pass_number in 2:
				var ink: Color = Pal.COFFEE if pass_number == 0 else Color("ffb3dc")
				var wide := s * (0.13 if pass_number == 0 else 0.07)
				for side: float in [-1.0, 1.0]:
					var stem := PackedVector2Array([c + Vector2(0.12 * side, 0.2) * s, c + Vector2(0.26 * side, -0.04) * s, c + Vector2(0.24 * side, -0.4) * s])
					draw_polyline(stem, ink, wide)
					draw_line(c + Vector2(0.26 * side, -0.04) * s, c + Vector2(0.43 * side, -0.2) * s, ink, wide)
					draw_line(c + Vector2(0.25 * side, -0.2) * s, c + Vector2(0.09 * side, -0.33) * s, ink, wide)
			draw_arc(c + Vector2(0.0, 0.46) * s, s * 0.34, PI + 0.35, TAU - 0.35, 16, Pal.COFFEE, s * 0.15)
			draw_arc(c + Vector2(0.0, 0.46) * s, s * 0.34, PI + 0.4, TAU - 0.4, 16, main, s * 0.09)


func _scarf(s: float, c: Vector2, main: Color, dark: Color, trim: Color) -> void:
	var striped := trim != main
	# One end hangs down in front, with a fringe; the rest is wound round the neck.
	_shape(s, c, [Vector2(-0.02, -0.05), Vector2(0.18, -0.05), Vector2(0.21, 0.38), Vector2(0.01, 0.38)], main)
	for i in 3:
		draw_line(c + Vector2(0.05 + i * 0.065, 0.38) * s, c + Vector2(0.05 + i * 0.065, 0.46) * s, trim if striped else dark, s * 0.04)
	if striped:
		for y in [0.1, 0.24]:
			_flat(s, c, [Vector2(0.0, y), Vector2(0.195, y), Vector2(0.2, y + 0.07), Vector2(0.005, y + 0.07)], trim)
	draw_colored_polygon(_ellipse(c + Vector2(0.0, -0.16) * s, s * 0.4, s * 0.23), Pal.COFFEE)
	draw_colored_polygon(_ellipse(c + Vector2(0.0, -0.16) * s, s * 0.35, s * 0.18), main)
	if striped:
		for x in [-0.24, 0.0, 0.2]:
			_flat(s, c, [Vector2(x, -0.1), Vector2(x + 0.08, -0.1), Vector2(x + 0.08, 0.01), Vector2(x, 0.01)], trim)
	draw_colored_polygon(_ellipse(c + Vector2(0.0, -0.21) * s, s * 0.21, s * 0.08), Pal.COFFEE)
	draw_colored_polygon(_ellipse(c + Vector2(0.0, -0.2) * s, s * 0.18, s * 0.06), dark)


## A chain that hangs in a loop, with its charm in the middle.
func _necklace(s: float, c: Vector2, style: String, main: Color, trim: Color) -> void:
	var loop := PackedVector2Array()
	for i in 25:
		var a := lerpf(-0.62, PI + 0.62, i / 24.0)
		loop.append(c + Vector2(cos(a) * 0.36, -0.14 + sin(a) * 0.36) * s)
	if style == "beads" or style == "candy":
		var sweets := [main, trim, Pal.WILLOW, Pal.WHITE[0], Pal.DENIM[0]]
		for pass_number in 2:
			for i in range(0, 25, 2):
				var big := (0.05 + 0.035 * (1.0 - absf(i - 12) / 12.0)) * s
				if pass_number == 0:
					draw_circle(loop[i], big + s * 0.035, Pal.COFFEE)
				else:
					@warning_ignore("integer_division")
					draw_circle(loop[i], big, sweets[(i / 2) % 5] if style == "candy" else main)
		return
	if style == "lights":
		var bulbs := [Color("ff5a4e"), Color("ffd84a"), Color("6fe07a"), Color("6fb8ff"), Color("ff8fd0")]
		draw_polyline(loop, Pal.COFFEE, s * 0.07)
		draw_polyline(loop, main, s * 0.035)
		for i in range(1, 25, 3):
			draw_circle(loop[i], s * 0.085, Pal.COFFEE)
			@warning_ignore("integer_division")
			draw_circle(loop[i], s * 0.055, bulbs[(i / 3) % 5])
		return
	draw_polyline(loop, Pal.COFFEE, s * 0.11)
	draw_polyline(loop, Pal.GOLD, s * 0.05)
	var at := c + Vector2(0.0, 0.27) * s
	match style:
		"heart":
			for pass_number in 2:
				var ink: Color = Pal.COFFEE if pass_number == 0 else main
				var fat := s * (0.04 if pass_number == 0 else 0.0)
				for side: float in [-1.0, 1.0]:
					draw_circle(at + Vector2(0.085 * side, -0.05) * s, s * 0.1 + fat, ink)
				var tip := PackedVector2Array([at + Vector2(-s * 0.165 - fat, -s * 0.005), at + Vector2(s * 0.165 + fat, -s * 0.005), at + Vector2(0.0, s * 0.18 + fat * 1.5)])
				draw_colored_polygon(tip, ink)
		"star":
			var corners := []
			for k in 10:
				var r := 0.21 if k % 2 == 0 else 0.095
				corners.append((at - c) / s + Vector2(sin(k * PI / 5.0), -cos(k * PI / 5.0)) * r)
			_shape(s, c, corners, main)
			draw_circle(at, s * 0.045, trim)
		"moon":
			var crescent := []
			for k in 11:
				var a := lerpf(0.7, TAU - 0.7, k / 10.0)
				crescent.append((at - c) / s + Vector2(cos(a), sin(a)) * 0.19)
			for k in range(1, 10):
				var a := lerpf(TAU - 1.0, 1.0, k / 10.0)
				crescent.append((at - c) / s + Vector2(0.07 + cos(a) * 0.13, sin(a) * 0.13))
			_shape(s, c, crescent, main)
			draw_circle(at + Vector2(0.08, 0.0) * s, s * 0.045, trim)
		"flower":
			for pass_number in 2:
				for k in 5:
					var petal := at + Vector2(sin(k * TAU / 5.0), -cos(k * TAU / 5.0)) * s * 0.11
					draw_circle(petal, s * (0.12 if pass_number == 0 else 0.085), Pal.COFFEE if pass_number == 0 else main)
			draw_circle(at, s * 0.065, Pal.GOLD)
		"paw":
			draw_circle(at, s * 0.21, Pal.COFFEE)
			draw_circle(at, s * 0.17, main)
			draw_colored_polygon(_ellipse(at + Vector2(0.0, 0.05) * s, s * 0.08, s * 0.06), trim)
			for k in 4:
				var a := (k - 1.5) * 0.55
				draw_circle(at + Vector2(sin(a) * 0.115, 0.03 - cos(a) * 0.12) * s, s * 0.032, trim)
		"crystal":
			draw_circle(at, s * 0.24, Color("7ff0d8", 0.35))
			_shape(s, c, [Vector2(0.0, 0.06), Vector2(0.11, 0.17), Vector2(0.09, 0.32), Vector2(0.0, 0.46), Vector2(-0.09, 0.32), Vector2(-0.11, 0.17)], Color("7ff0d8"))
			_flat(s, c, [Vector2(0.0, 0.09), Vector2(0.03, 0.2), Vector2(0.0, 0.42), Vector2(-0.07, 0.19)], Color("d6fff4"))


## A shape without an outline, for details on top of another shape.
func _flat(s: float, c: Vector2, corners: Array, fill: Color) -> void:
	var points := PackedVector2Array()
	for corner in corners:
		points.append(c + corner * s)
	draw_colored_polygon(points, fill)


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
	for corner in corners:
		points.append(c + corner * s)
	for outline in Geometry2D.offset_polygon(points, s * 0.04, Geometry2D.JOIN_MITER):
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
