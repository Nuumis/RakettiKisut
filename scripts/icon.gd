extends Control
## A small picture of a thing, a button or something in a menu. The shapes are
## drawn here with circles and lines; ui/make_ui.py paints them with watercolour
## and ink, and what is on the screen is the painted one (ui/icons.png). A new
## picture is shown as it is drawn here until that script has been run again.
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
const Build := preload("res://scripts/build.gd")
const Style := preload("res://scripts/ui_style.gd")
const Painted := preload("res://ui/icons.gd")
const PAINTED := preload("res://ui/icons.png")
## A painted picture has this much of its square left empty round it.
const MARGIN := 0.06

## The pictures that are not of things in items.gd.
const EXTRA := ["coin", "mystery", "no_lure", "ps_square", "ps_cross", "ps_circle", "ps_triangle", "ps_l1", "ps_r1", "ps_stick_l", "ps_stick_r", "ps_up", "ps_l2", "ps_r2", "ps_options",
		"paw", "book", "looks", "keys", "friend", "go_friend", "swap_pads", "screen", "secret", "tasks", "music", "ready", "take", "hanger",
		"maker_kind", "maker_hair", "maker_face", "maker_ears", "maker_own", "dice"]  # (area sankari: this row, for ui_maker.gd)

## What each kind of fish looks like: half of its length, half of its height, its
## tail, the fin on its back and the marks on its side.
const FISH_SHAPES := {
	"fish": [0.34, 0.2, "fork", "spiky", "stripes"], "roach": [0.33, 0.18, "fork", "point", "scales"], "ruffe": [0.28, 0.16, "round", "spiky", "spots"],
	"trout": [0.36, 0.17, "square", "point", "spots"], "bream": [0.31, 0.27, "fork", "point", "scales"], "pike": [0.4, 0.13, "fork", "back", "bars"],
	"glowfish": [0.3, 0.19, "flowing", "round", "glow"], "goldfish": [0.27, 0.2, "flowing", "flowing", "scales"], "herring": [0.34, 0.12, "fork", "point", "line"],
	"mackerel": [0.38, 0.14, "fork", "point", "waves"], "flounder": [0.34, 0.3, "round", "around", "spots"], "salmon": [0.4, 0.18, "square", "point", "line"],
	"marsfish": [0.28, 0.23, "fork", "feelers", "stripes"], "piranha": [0.3, 0.24, "fork", "round", "teeth"], "neonfish": [0.27, 0.13, "fork", "point", "line"],
}

var kind := "coin":
	set(value):
		kind = value
		queue_redraw()
## Draw it here and now, without the paint (for ui/bake.gd).
var flat := false


## Everything there is a picture of.
static func all_kinds() -> Array:
	return EXTRA + Items.ITEMS.keys()


func _init(what := "coin", side := 0.0) -> void:
	kind = what
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0.0:
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER


## The painted picture `what` in this square of something that draws by itself.
static func paint(on: CanvasItem, what: String, square: Rect2, tint := Color.WHITE) -> void:
	var number := Painted.NAMES.find(what)
	if number < 0:
		return
	@warning_ignore("integer_division")
	var from := Rect2(Vector2(number % Painted.COLUMNS, number / Painted.COLUMNS) * Painted.CELL, Vector2.ONE * Painted.CELL)
	on.draw_texture_rect_region(PAINTED, square.grow(square.size.x * MARGIN / (1.0 - 2.0 * MARGIN)), from, tint)


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	if not flat and kind in Painted.NAMES:
		paint(self, kind, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)))
		return
	if Items.ITEMS.get(kind, {}).has("wear"):
		_garment(s, c, Items.ITEMS[kind])
		return
	match kind:
		"coin":
			# A gold coin with a paw print on it.
			draw_circle(c, s * 0.46, Pal.COFFEE)
			draw_circle(c, s * 0.4, Pal.GOLD)
			draw_arc(c, s * 0.335, 0.0, TAU, 32, Color("d9a843"), s * 0.035)
			_paw(c + Vector2(0.0, 0.03) * s, s * 0.46, Pal.WOOD[0])
		"fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish", "herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish":
			_fish(s, c, Decor.FISH_LOOKS[kind], FISH_SHAPES[kind])
		"mystery":
			# A fish in shadow, with a question mark: not caught yet.
			_fish(s, c, [["b9a57c"], ["b9a57c"], [], ["b9a57c"]], [0.36, 0.2, "fork", "", ""])
		"rod_good", "rod_best":
			var grip := c + Vector2(-s * 0.34, s * 0.36)
			var tip := c + Vector2(s * 0.32, -s * 0.38)
			draw_line(grip, tip, Pal.COFFEE, s * 0.1)
			draw_line(grip, tip, Pal.GOLD if kind == "rod_best" else Pal.SCARLET, s * 0.05)
			draw_circle(grip + (tip - grip) * 0.2, s * 0.09, Pal.COFFEE)
			draw_circle(grip + (tip - grip) * 0.2, s * 0.06, Pal.LEMON)
			draw_line(tip, tip + Vector2(0.0, s * 0.5), Pal.COFFEE, s * 0.03)
		"lure_spoon":
			_hook_below(s, c + Vector2(0.0, 0.2) * s)
			draw_arc(c + Vector2(0.0, -0.41) * s, s * 0.05, 0.0, TAU, 14, Pal.COFFEE, s * 0.04)
			_shape(s, c, _egg(Vector2(0.0, -0.08), 0.17, 0.26), Color("d8dccf"))
			_flat(s, c, _egg(Vector2(0.06, -0.04), 0.07, 0.19), Color("aab2a6"))
			draw_circle(c + Vector2(-0.05, -0.17) * s, s * 0.04, Pal.SCARLET)
		"lure_fly":
			_hook_below(s, c + Vector2(0.0, 0.14) * s)
			for side: float in [-1.0, 1.0]:
				_shape(s, c, _egg(Vector2(0.23 * side, -0.14), 0.19, 0.1), Color("a9cdf0"))
			_shape(s, c, _egg(Vector2(0.0, 0.0), 0.085, 0.25), Pal.GRASS[0])
			for y: float in [-0.08, 0.02, 0.12]:
				draw_line(c + Vector2(-0.075, y) * s, c + Vector2(0.075, y) * s, Pal.LEAF[1], s * 0.04)
			_shape(s, c, _egg(Vector2(0.0, -0.29), 0.1, 0.1), Pal.SCARLET)
		"no_lure":
			# A bare hook on its line.
			draw_line(c + Vector2(0.06, -0.44) * s, c + Vector2(0.06, 0.12) * s, Pal.COFFEE, s * 0.07)
			draw_arc(c + Vector2(-0.1, 0.12) * s, s * 0.16, 0.0, PI, 14, Pal.COFFEE, s * 0.07)
			draw_line(c + Vector2(-0.26, 0.12) * s, c + Vector2(-0.16, 0.02) * s, Pal.COFFEE, s * 0.06)
			draw_circle(c + Vector2(0.06, -0.2) * s, s * 0.1, Pal.COFFEE)
			draw_circle(c + Vector2(0.06, -0.2) * s, s * 0.065, Pal.SCARLET)
		"lure_glow":
			_hook_below(s, c + Vector2(0.0, 0.18) * s)
			for k in 8:
				var way := Vector2.from_angle(k * TAU / 8.0)
				draw_line(c + Vector2(0.0, -0.1) * s + way * s * 0.3, c + Vector2(0.0, -0.1) * s + way * s * 0.37, Pal.GOLD, s * 0.05)
			_shape(s, c, _egg(Vector2(0.0, -0.1), 0.23, 0.23), Color("7fe0d0"))
			_flat(s, c, _egg(Vector2(-0.03, -0.14), 0.12, 0.12), Color("e0fff8"))
		"lure_banana":
			# A little banana with a hook under it.
			_hook_below(s, c + Vector2(0.02, 0.2) * s)
			var skin := []
			for i in 9:
				var a := lerpf(0.3, PI - 0.3, i / 8.0)
				skin.append(Vector2(cos(a) * 0.36, -0.24 + sin(a) * 0.4))
			for i in 9:
				var a := lerpf(PI - 0.3, 0.3, i / 8.0)
				skin.append(Vector2(cos(a) * 0.32, -0.26 + sin(a) * 0.15))
			_shape(s, c, skin, Color("f2d24c"))
			draw_circle(c + Vector2(0.34, -0.15) * s, s * 0.05, Pal.COFFEE)
			draw_circle(c + Vector2(-0.12, -0.02) * s, s * 0.05, Pal.SCARLET)
		"cooked_fish":
			_fish(s, c, [["ea9550"], ["f0c75e"], ["9a5a30"], ["9a6845"]], [0.36, 0.2, "fork", "round", "grill"])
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
		"surfboard":
			_shape(s, c, [Vector2(0.3, -0.44), Vector2(0.36, -0.2), Vector2(0.2, 0.14), Vector2(-0.1, 0.4), Vector2(-0.34, 0.42), Vector2(-0.34, 0.16), Vector2(-0.12, -0.16), Vector2(0.12, -0.38)], Color("8fd8e8"))
			draw_line(c + Vector2(-0.3, 0.38) * s, c + Vector2(0.29, -0.4) * s, Pal.WHITE[0], s * 0.07)
			_flat(s, c, [Vector2(-0.13, -0.03), Vector2(-0.02, -0.15), Vector2(0.2, 0.08), Vector2(0.09, 0.18)], Pal.SCARLET)
		"paw":
			_paw(c, s, Pal.COFFEE)
		"book":
			# The fish book, open, with a fish on one page.
			_shape(s, c, [Vector2(-0.46, -0.24), Vector2(0.0, -0.18), Vector2(0.46, -0.24), Vector2(0.46, 0.34), Vector2(0.0, 0.4), Vector2(-0.46, 0.34)], Pal.SCARLET)
			_flat(s, c, [Vector2(-0.41, -0.3), Vector2(-0.2, -0.32), Vector2(0.0, -0.22), Vector2(0.2, -0.32), Vector2(0.41, -0.3), Vector2(0.41, 0.26), Vector2(0.0, 0.33), Vector2(-0.41, 0.26)], Pal.WHITE[0])
			draw_line(c + Vector2(0.0, -0.22) * s, c + Vector2(0.0, 0.33) * s, Pal.COFFEE, s * 0.035)
			for y: float in [-0.12, 0.0, 0.12]:
				draw_line(c + Vector2(0.1, y - 0.02) * s, c + Vector2(0.32, y - 0.04) * s, Pal.SAND[1], s * 0.035)
			_shape(s, c, [Vector2(-0.16, -0.02), Vector2(-0.07, -0.1), Vector2(-0.07, 0.08)], Pal.SCARLET)
			_shape(s, c, _egg(Vector2(-0.22, 0.0), 0.11, 0.075), Pal.LEAF[0])
		"looks":
			# A box of watercolours with a brush.
			_shape(s, c, [Vector2(-0.44, -0.14), Vector2(0.44, -0.14), Vector2(0.44, 0.36), Vector2(-0.44, 0.36)], Pal.WHITE[0])
			var paints := [Pal.SCARLET, Pal.GOLD, Pal.WILLOW, Pal.DENIM[0], Pal.PLUM[0], Pal.GINGER[0]]
			for k in 6:
				@warning_ignore("integer_division")
				_shape(s, c, _egg(Vector2(-0.27 + (k % 3) * 0.27, 0.0 + (k / 3) * 0.22), 0.085, 0.07), paints[k])
			draw_line(c + Vector2(-0.4, -0.3) * s, c + Vector2(0.2, -0.3) * s, Pal.COFFEE, s * 0.1)
			draw_line(c + Vector2(-0.39, -0.3) * s, c + Vector2(0.19, -0.3) * s, Pal.GINGER[0], s * 0.045)
			_shape(s, c, [Vector2(0.16, -0.37), Vector2(0.3, -0.38), Vector2(0.45, -0.3), Vector2(0.3, -0.22), Vector2(0.16, -0.23)], Pal.SCARLET)
		"keys":
			# A game controller.
			_shape(s, c, [Vector2(-0.3, -0.24), Vector2(0.3, -0.24), Vector2(0.42, -0.1), Vector2(0.48, 0.24), Vector2(0.4, 0.34), Vector2(0.3, 0.3), Vector2(0.18, 0.1),
					Vector2(-0.18, 0.1), Vector2(-0.3, 0.3), Vector2(-0.4, 0.34), Vector2(-0.48, 0.24), Vector2(-0.42, -0.1)], Pal.DENIM[0])
			draw_line(c + Vector2(-0.35, -0.08) * s, c + Vector2(-0.17, -0.08) * s, Pal.COFFEE, s * 0.07)
			draw_line(c + Vector2(-0.26, -0.17) * s, c + Vector2(-0.26, 0.01) * s, Pal.COFFEE, s * 0.07)
			for k in 4:
				draw_circle(c + (Vector2(0.26, -0.08) + Vector2.from_angle(k * PI * 0.5) * 0.085) * s, s * 0.042, [Pal.SCARLET, Pal.GOLD, Pal.WHITE[0], Pal.WILLOW][k])
		"friend":
			# Two girls with cat's ears.
			for who in 2:
				var at := Vector2(0.17, -0.08) if who == 0 else Vector2(-0.14, 0.08)
				var hair: Color = Pal.WOOD[0] if who == 0 else Pal.DARK[0]
				for side: float in [-1.0, 1.0]:
					_shape(s, c, [at + Vector2(0.06 * side, -0.2), at + Vector2(0.22 * side, -0.36), at + Vector2(0.26 * side, -0.06)], hair)
				_shape(s, c, _egg(at, 0.27, 0.26), hair)
				_flat(s, c, _egg(at + Vector2(0.0, 0.06), 0.2, 0.17), Pal.SKIN[0])
				for side: float in [-1.0, 1.0]:
					draw_circle(c + (at + Vector2(0.09 * side, 0.05)) * s, s * 0.028, Pal.COFFEE)
					draw_circle(c + (at + Vector2(0.135 * side, 0.115)) * s, s * 0.03, Pal.PINK[0])
				draw_arc(c + (at + Vector2(0.0, 0.1)) * s, s * 0.045, 0.2, PI - 0.2, 8, Pal.COFFEE, s * 0.025)
		"go_friend":
			# A girl with cat's ears, and footprints on the way to her.
			var at := Vector2(0.16, -0.1)
			for side: float in [-1.0, 1.0]:
				_shape(s, c, [at + Vector2(0.06 * side, -0.2), at + Vector2(0.2 * side, -0.34), at + Vector2(0.25 * side, -0.06)], Pal.WOOD[0])
			_shape(s, c, _egg(at, 0.26, 0.25), Pal.WOOD[0])
			_flat(s, c, _egg(at + Vector2(0.0, 0.06), 0.19, 0.16), Pal.SKIN[0])
			for side: float in [-1.0, 1.0]:
				draw_circle(c + (at + Vector2(0.08 * side, 0.05)) * s, s * 0.028, Pal.COFFEE)
			for spot: Vector2 in [Vector2(-0.36, 0.32), Vector2(-0.14, 0.28), Vector2(-0.3, 0.06)]:
				_paw(c + spot * s, s * 0.22, Pal.SCARLET)
		"swap_pads":
			for half in 2:
				var turn := PI * half
				var around := PackedVector2Array()
				for i in 12:
					around.append(c + Vector2.from_angle(turn + lerpf(0.5, PI - 0.25, i / 11.0)) * s * 0.33)
				draw_polyline(around, Pal.COFFEE, s * 0.17)
				var tip := Vector2.from_angle(turn + 0.42) * 0.33
				var way := Vector2.from_angle(turn + 0.42 - PI * 0.5)
				_shape(s, c, [tip + way * 0.2, tip + way.orthogonal() * 0.16 - way * 0.04, tip - way.orthogonal() * 0.16 - way * 0.04], Pal.SCARLET if half == 0 else Pal.WILLOW)
				draw_polyline(around, Pal.SCARLET if half == 0 else Pal.WILLOW, s * 0.09)
		"screen":
			# A picture that grows to fill the whole screen.
			_shape(s, c, [Vector2(-0.46, -0.32), Vector2(0.46, -0.32), Vector2(0.46, 0.3), Vector2(-0.46, 0.3)], Color("9ed2e0"))
			_flat(s, c, [Vector2(-0.43, 0.27), Vector2(-0.43, 0.06), Vector2(-0.1, -0.04), Vector2(0.2, 0.05), Vector2(0.43, -0.02), Vector2(0.43, 0.27)], Pal.WILLOW)
			for k in 4:
				var way := Vector2(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0)
				var tip := way * Vector2(0.34, 0.22) + Vector2(0.0, -0.01)
				_shape(s, c, [tip, tip - Vector2(way.x * 0.17, 0.0), tip - Vector2(0.0, way.y * 0.15)], Pal.WHITE[0])
		"secret":
			# A magnifying glass with a star in it.
			draw_line(c + Vector2(0.14, 0.14) * s, c + Vector2(0.4, 0.4) * s, Pal.COFFEE, s * 0.2)
			draw_line(c + Vector2(0.16, 0.16) * s, c + Vector2(0.385, 0.385) * s, Pal.GINGER[0], s * 0.11)
			_shape(s, c, _egg(Vector2(-0.08, -0.08), 0.33, 0.33), Pal.GOLD)
			_shape(s, c, _egg(Vector2(-0.08, -0.08), 0.24, 0.24), Color("cfeef0"))
			_flat(s, c, Build.star(5, 0.17, 0.075).map(func(v: Vector2) -> Vector2: return Vector2(-0.08, -0.08) + Vector2(v.x, -v.y)), Pal.SCARLET)
		"tasks":
			# A note with a tick and two lines.
			_shape(s, c, [Vector2(-0.32, -0.4), Vector2(0.3, -0.42), Vector2(0.34, 0.4), Vector2(-0.3, 0.42)], Pal.WHITE[0])
			for y: float in [-0.2, 0.02, 0.24]:
				draw_line(c + Vector2(-0.04, y) * s, c + Vector2(0.22, y - 0.01) * s, Pal.SAND[1], s * 0.055)
			draw_polyline(PackedVector2Array([c + Vector2(-0.24, -0.21) * s, c + Vector2(-0.17, -0.13) * s, c + Vector2(-0.09, -0.3) * s]), Pal.TURF, s * 0.06)
			for y: float in [0.02, 0.24]:
				draw_circle(c + Vector2(-0.17, y) * s, s * 0.04, Pal.SCARLET)
		"music":
			for x: float in [-0.2, 0.22]:
				draw_line(c + Vector2(x + 0.1, 0.22) * s, c + Vector2(x + 0.1, -0.32) * s, Pal.COFFEE, s * 0.07)
				_shape(s, c, _egg(Vector2(x, 0.24), 0.14, 0.11), Pal.SCARLET)
			_shape(s, c, [Vector2(-0.13, -0.28), Vector2(0.35, -0.38), Vector2(0.35, -0.24), Vector2(-0.13, -0.14)], Pal.SCARLET)
		"ready":
			_shape(s, c, _egg(Vector2.ZERO, 0.42, 0.42), Pal.WILLOW)
			draw_polyline(PackedVector2Array([c + Vector2(-0.2, 0.0) * s, c + Vector2(-0.05, 0.17) * s, c + Vector2(0.23, -0.18) * s]), Pal.COFFEE, s * 0.17)
			draw_polyline(PackedVector2Array([c + Vector2(-0.2, 0.0) * s, c + Vector2(-0.05, 0.17) * s, c + Vector2(0.23, -0.18) * s]), Pal.WHITE[0], s * 0.09)
		"take":
			# A dustbin.
			_shape(s, c, [Vector2(-0.26, -0.16), Vector2(0.26, -0.16), Vector2(0.21, 0.42), Vector2(-0.21, 0.42)], Pal.SCARLET)
			for x: float in [-0.11, 0.0, 0.11]:
				draw_line(c + Vector2(x * 1.1, -0.06) * s, c + Vector2(x * 0.95, 0.33) * s, Pal.RED[1], s * 0.045)
			_shape(s, c, [Vector2(-0.09, -0.4), Vector2(0.09, -0.4), Vector2(0.09, -0.3), Vector2(-0.09, -0.3)], Pal.ROSE[0])
			_shape(s, c, [Vector2(-0.33, -0.3), Vector2(0.33, -0.3), Vector2(0.33, -0.18), Vector2(-0.33, -0.18)], Pal.ROSE[0])
		# (area sankari) The pages where the hero is made: who, the hair, the face, the ears and the tail, the clothes; and the dice.
		"maker_kind":
			for who in 2:
				var at := Vector2(0.18, 0.02) if who == 0 else Vector2(-0.17, 0.02)
				var hair: Color = Pal.WOOD[0] if who == 0 else Pal.DARK[0]
				if who == 1:
					for side: float in [-1.0, 1.0]:
						_shape(s, c, _egg(at + Vector2(0.235 * side, 0.13), 0.075, 0.13), hair)
				for side: float in [-1.0, 1.0]:
					_shape(s, c, [at + Vector2(0.06 * side, -0.2), at + Vector2(0.2 * side, -0.37), at + Vector2(0.23 * side, -0.06)], hair)
				_shape(s, c, _egg(at, 0.235, 0.245), hair)
				_flat(s, c, _egg(at + Vector2(0.0, 0.06), 0.18, 0.165), Pal.SKIN[0])
				if who == 0:
					_flat(s, c, [at + Vector2(-0.19, -0.02), at + Vector2(-0.12, -0.12), at + Vector2(0.14, -0.13), at + Vector2(0.19, 0.0), at + Vector2(0.11, -0.05), at + Vector2(0.03, -0.01), at + Vector2(-0.05, -0.055), at + Vector2(-0.12, 0.0)], hair)
				for side: float in [-1.0, 1.0]:
					draw_circle(c + (at + Vector2(0.08 * side, 0.06)) * s, s * 0.027, Pal.COFFEE)
				draw_arc(c + (at + Vector2(0.0, 0.11)) * s, s * 0.045, 0.2, PI - 0.2, 8, Pal.COFFEE, s * 0.025)
		"maker_hair":
			# A comb and a curl.
			var teeth := [Vector2(-0.42, -0.30), Vector2(0.40, -0.30), Vector2(0.42, -0.08)]
			for k in 6:
				var x := 0.38 - k * 0.135
				teeth.append_array([Vector2(x, -0.06), Vector2(x - 0.018, 0.17), Vector2(x - 0.066, 0.17), Vector2(x - 0.084, -0.06)])
			teeth.append(Vector2(-0.42, -0.08))
			_shape(s, c, teeth, Pal.SCARLET)
			draw_line(c + Vector2(-0.33, -0.21) * s, c + Vector2(0.31, -0.21) * s, Pal.ROSE[0], s * 0.045)
			draw_arc(c + Vector2(0.02, 0.30) * s, s * 0.12, -0.4, PI + 0.6, 16, Pal.COFFEE, s * 0.13)
			draw_arc(c + Vector2(0.02, 0.30) * s, s * 0.12, -0.4, PI + 0.6, 16, Pal.WOOD[0], s * 0.065)
		"maker_face":
			_shape(s, c, _egg(Vector2(0.0, 0.0), 0.40, 0.38), Pal.SKIN[0])
			for side: float in [-1.0, 1.0]:
				_flat(s, c, _egg(Vector2(0.16 * side, -0.03), 0.072, 0.105), Pal.COFFEE)
				draw_circle(c + Vector2(0.16 * side + 0.025, -0.075) * s, s * 0.026, Pal.WHITE[0])
				_flat(s, c, _egg(Vector2(0.26 * side, 0.12), 0.075, 0.048), Pal.PINK[0])
			draw_arc(c + Vector2(0.0, 0.09) * s, s * 0.10, 0.25, PI - 0.25, 12, Pal.COFFEE, s * 0.045)
		"maker_ears":
			# A pair of ears, and a tail behind them.
			var tail := PackedVector2Array()
			for k in 15:
				var t := k / 14.0
				tail.append(c + Vector2(0.10 + 0.30 * sin(t * PI * 0.95), 0.42 - 0.62 * t + 0.10 * sin(t * TAU)) * s)
			draw_polyline(tail, Pal.COFFEE, s * 0.17)
			draw_polyline(tail, Pal.GINGER[0], s * 0.09)
			for side: float in [-1.0, 1.0]:
				_shape(s, c, [Vector2(-0.14 + 0.06 * side, 0.10), Vector2(-0.14 + 0.25 * side, -0.38), Vector2(-0.14 + 0.29 * side, 0.12)], Pal.GINGER[0])
				_flat(s, c, [Vector2(-0.14 + 0.12 * side, 0.02), Vector2(-0.14 + 0.225 * side, -0.24), Vector2(-0.14 + 0.24 * side, 0.04)], Pal.PINK[0])
			_shape(s, c, _egg(Vector2(-0.14, 0.22), 0.29, 0.19), Pal.GINGER[0])
		"maker_own":
			_shape(s, c, [Vector2(-0.16, -0.36), Vector2(0.0, -0.27), Vector2(0.16, -0.36), Vector2(0.44, -0.16), Vector2(0.32, 0.04), Vector2(0.22, -0.02), Vector2(0.24, 0.38), Vector2(-0.24, 0.38),
					Vector2(-0.22, -0.02), Vector2(-0.32, 0.04), Vector2(-0.44, -0.16)], Pal.WHITE[0])
			for y: float in [-0.03, 0.12, 0.27]:
				draw_line(c + Vector2(-0.215, y) * s, c + Vector2(0.215, y) * s, Pal.SCARLET, s * 0.07)
		"dice":
			# One dice with a cat's paws on it.
			_shape(s, c, [Vector2(0.0, -0.43), Vector2(0.38, -0.23), Vector2(0.38, 0.21), Vector2(0.0, 0.43), Vector2(-0.38, 0.21), Vector2(-0.38, -0.23)], Pal.WHITE[0])
			_flat(s, c, [Vector2(0.0, -0.02), Vector2(0.36, -0.21), Vector2(0.36, 0.20), Vector2(0.0, 0.41)], Pal.CREAM[1])
			_flat(s, c, [Vector2(0.0, -0.02), Vector2(-0.36, -0.21), Vector2(-0.36, 0.20), Vector2(0.0, 0.41)], Pal.CREAM[0])
			for line: Array in [[Vector2(0.0, -0.02), Vector2(0.0, 0.42)], [Vector2(0.0, -0.02), Vector2(0.37, -0.22)], [Vector2(0.0, -0.02), Vector2(-0.37, -0.22)]]:
				draw_line(c + line[0] * s, c + line[1] * s, Pal.COFFEE, s * 0.035)
			_paw(c + Vector2(0.0, -0.215) * s, s * 0.24, Pal.SCARLET)
			_paw(c + Vector2(-0.185, 0.10) * s, s * 0.27, Pal.SCARLET)
			_paw(c + Vector2(0.185, 0.10) * s, s * 0.27, Pal.SCARLET)
		"hanger":
			# An empty hanger of the coat rack.
			draw_arc(c + Vector2(0.0, -0.3) * s, s * 0.09, PI, TAU + 1.2, 14, Pal.COFFEE, s * 0.05)
			draw_line(c + Vector2(0.03, -0.22) * s, c + Vector2(0.0, -0.1) * s, Pal.COFFEE, s * 0.05)
			_shape(s, c, [Vector2(0.0, -0.1), Vector2(0.42, 0.14), Vector2(0.4, 0.21), Vector2(0.0, 0.02), Vector2(-0.4, 0.21), Vector2(-0.42, 0.14)], Pal.WOOD[0])
		"ps_l2", "ps_r2":
			# The big buttons at the back, rounder at the top.
			_shape(s, c, [Vector2(-0.4, 0.28), Vector2(-0.42, -0.08), Vector2(-0.3, -0.3), Vector2(0.0, -0.36), Vector2(0.3, -0.3), Vector2(0.42, -0.08), Vector2(0.4, 0.28)], Pal.COFFEE)
			_letters(s, c + Vector2(0.0, 0.16) * s, "L2" if kind == "ps_l2" else "R2", 0.42)
		"ps_options":
			# The little button for a pause: three lines.
			_shape(s, c, [Vector2(-0.22, -0.4), Vector2(0.22, -0.4), Vector2(0.3, -0.28), Vector2(0.3, 0.28), Vector2(0.22, 0.4), Vector2(-0.22, 0.4), Vector2(-0.3, 0.28), Vector2(-0.3, -0.28)], Pal.COFFEE)
			for y: float in [-0.17, 0.0, 0.17]:
				draw_line(c + Vector2(-0.15, y) * s, c + Vector2(0.15, y) * s, Pal.LEMON, s * 0.07)
		"rod":
			var grip := c + Vector2(-s * 0.34, s * 0.36)
			var tip := c + Vector2(s * 0.32, -s * 0.38)
			draw_line(grip, tip, Pal.COFFEE, s * 0.1)
			draw_line(grip, tip, Pal.WOOD[0], s * 0.05)
			draw_line(tip, tip + Vector2(0.0, s * 0.5), Pal.COFFEE, s * 0.03)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.09, Pal.COFFEE)
			draw_circle(tip + Vector2(0.0, s * 0.54), s * 0.055, Pal.SCARLET)
		"chanterelle":
			_funnel(s, c, Color("f2b33d"), Color("ffd98a"))
		"false_chanterelle":
			# Nearly the same as a chanterelle: only a touch more orange.
			_funnel(s, c, Color("ee9a30"), Color("ffc27a"))
		"cooked_chanterelle", "cooked_false_chanterelle":
			_funnel(s, c, Color("c07430"), Color("e0a868"))
		"magic_mushroom":
			draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.02), Vector2(s * 0.2, s * 0.42)), Pal.COFFEE)
			draw_rect(Rect2(c + Vector2(-s * 0.06, 0.0), Vector2(s * 0.12, s * 0.38)), Pal.LEMON)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.04), s * 0.42), Pal.COFFEE)
			draw_colored_polygon(_dome(c + Vector2(0.0, s * 0.02), s * 0.36), Color("9b5fc0"))
			for spot in [Vector2(-0.16, -0.12), Vector2(0.1, -0.2), Vector2(0.2, -0.05)]:
				draw_circle(c + spot * s, s * 0.05, Pal.LEMON)
		"banana":
			# A bent banana with a ridge along it, and a star, for it is magic.
			var outer := []
			var inner := []
			for i in 13:
				var a := lerpf(0.1, PI - 0.35, i / 12.0)
				outer.append(Vector2(0.02 + cos(a) * 0.4, -0.2 + sin(a) * 0.46))
				inner.append(Vector2(0.02 + cos(a) * 0.36, -0.22 + sin(a) * 0.2))
			inner.reverse()
			_shape(s, c, [Vector2(0.36, -0.2), Vector2(0.34, -0.36), Vector2(0.43, -0.38), Vector2(0.44, -0.18)], Pal.WOOD[0])
			_shape(s, c, outer + inner, Color("f2d24c"))
			var ridge := PackedVector2Array()
			for i in 11:
				var a := lerpf(0.35, PI - 0.55, i / 10.0)
				ridge.append(c + Vector2(0.02 + cos(a) * 0.37, -0.21 + sin(a) * 0.34) * s)
			draw_polyline(ridge, Color("c9a52e"), s * 0.025)
			draw_circle(c + Vector2(-0.33, -0.07) * s, s * 0.045, Pal.COFFEE)
			_shape(s, c, Build.star(5, 0.15, 0.065).map(func(v: Vector2) -> Vector2: return Vector2(-0.16, -0.28) + Vector2(v.x, -v.y)), Pal.WHITE[0])
		"ps_square", "ps_cross", "ps_circle", "ps_triangle":
			_ps_button(s, c)
		"ps_l1", "ps_r1":
			var box := Rect2(c - Vector2(s * 0.48, s * 0.3), Vector2(s * 0.96, s * 0.6))
			draw_style_box(_rounded(Pal.COFFEE, s * 0.16), box)
			_letters(s, c + Vector2(0.0, 0.17) * s, "L1" if kind == "ps_l1" else "R1", 0.46)
		"ps_up":
			# The four arrows, with the upper one lit.
			draw_circle(c, s * 0.48, Pal.COFFEE)
			draw_circle(c, s * 0.42, Pal.COFFEE)
			var arm := s * 0.1
			draw_rect(Rect2(c - Vector2(arm, s * 0.3), Vector2(arm * 2.0, s * 0.6)), Color("77777f"))
			draw_rect(Rect2(c - Vector2(s * 0.3, arm), Vector2(s * 0.6, arm * 2.0)), Color("77777f"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s * 0.36), c + Vector2(arm * 1.9, -s * 0.1), c + Vector2(-arm * 1.9, -s * 0.1)]), Pal.LEMON)
		"ps_stick_l", "ps_stick_r":
			# A stick seen from above, with its letter.
			draw_circle(c, s * 0.46, Color("2b2b33"))
			draw_circle(c, s * 0.34, Color("55555f"))
			_letters(s, c + Vector2(0.0, 0.17) * s, "L" if kind == "ps_stick_l" else "R", 0.46)
		"grapple":
			# The plum-coloured launcher: golden claws in front, its reel under it.
			for claw: Array in [[Vector2(0.24, -0.2), Vector2(0.42, -0.34), Vector2(0.49, -0.2)], [Vector2(0.24, -0.06), Vector2(0.42, 0.1), Vector2(0.49, -0.04)]]:
				var line := PackedVector2Array(claw.map(func(v: Vector2) -> Vector2: return c + v * s))
				draw_polyline(line, Pal.COFFEE, s * 0.14)
				draw_polyline(line, Pal.GOLD, s * 0.07)
			_shape(s, c, [Vector2(-0.34, 0.04), Vector2(-0.16, 0.04), Vector2(-0.2, 0.36), Vector2(-0.36, 0.36)], Pal.NIGHT[0])
			_shape(s, c, [Vector2(-0.46, -0.26), Vector2(0.28, -0.26), Vector2(0.28, 0.02), Vector2(-0.04, 0.06), Vector2(-0.44, 0.04)], Pal.PLUM[0])
			_flat(s, c, [Vector2(0.14, -0.26), Vector2(0.22, -0.26), Vector2(0.22, 0.01), Vector2(0.14, 0.02)], Pal.GOLD)
			draw_circle(c + Vector2(-0.24, -0.1) * s, s * 0.055, Pal.ROSE[0])
			draw_circle(c + Vector2(0.05, 0.16) * s, s * 0.18, Pal.COFFEE)
			draw_circle(c + Vector2(0.05, 0.16) * s, s * 0.135, Pal.GOLD)
			draw_circle(c + Vector2(0.05, 0.16) * s, s * 0.05, Pal.NIGHT[0])
		"blaster":
			# Red, with a green drum, a star and a cream barrel with a golden mouth.
			_shape(s, c, [Vector2(-0.34, 0.06), Vector2(-0.14, 0.06), Vector2(-0.2, 0.4), Vector2(-0.38, 0.4)], Pal.DARK[0])
			_shape(s, c, [Vector2(0.06, 0.06), Vector2(0.3, 0.06), Vector2(0.28, 0.2), Vector2(0.08, 0.2)], Pal.TURF)
			_shape(s, c, [Vector2(0.28, -0.16), Vector2(0.42, -0.16), Vector2(0.42, 0.0), Vector2(0.28, 0.0)], Pal.LEMON)
			_shape(s, c, [Vector2(0.4, -0.21), Vector2(0.49, -0.21), Vector2(0.49, 0.05), Vector2(0.4, 0.05)], Pal.GOLD)
			_shape(s, c, [Vector2(-0.42, -0.26), Vector2(0.28, -0.26), Vector2(0.28, 0.08), Vector2(-0.3, 0.1), Vector2(-0.46, -0.02)], Pal.SCARLET)
			_flat(s, c, [Vector2(-0.06, -0.21), Vector2(0.11, -0.21), Vector2(0.11, 0.06), Vector2(-0.06, 0.06)], Pal.WILLOW)
			_flat(s, c, Build.star(5, 0.115, 0.05).map(func(v: Vector2) -> Vector2: return Vector2(-0.22, -0.08) + Vector2(v.x, -v.y)), Pal.GOLD)
		"snow_cannon":
			# Ice blue, with a red scarf, a globe of snow under it and a wide furry mouth.
			_shape(s, c, [Vector2(-0.32, 0.06), Vector2(-0.14, 0.06), Vector2(-0.19, 0.4), Vector2(-0.36, 0.4)], Color("5a9fd0"))
			draw_circle(c + Vector2(0.06, 0.14) * s, s * 0.17, Pal.COFFEE)
			draw_circle(c + Vector2(0.06, 0.14) * s, s * 0.125, Color.WHITE)
			_shape(s, c, [Vector2(0.14, -0.2), Vector2(0.38, -0.32), Vector2(0.38, 0.14), Vector2(0.14, 0.02)], Color("5a9fd0"))
			_shape(s, c, [Vector2(-0.34, -0.25), Vector2(0.16, -0.25), Vector2(0.16, 0.08), Vector2(-0.34, 0.08), Vector2(-0.46, -0.08)], Color("9edcf0"))
			_flat(s, c, [Vector2(-0.01, -0.24), Vector2(0.09, -0.24), Vector2(0.09, 0.07), Vector2(-0.01, 0.07)], Pal.SCARLET)
			for k in 3:
				var way := Vector2.from_angle(PI * 0.5 + k * PI / 3.0) * s * 0.11
				draw_line(c + Vector2(-0.18, -0.085) * s - way, c + Vector2(-0.18, -0.085) * s + way, Color.WHITE, s * 0.04)
			for pass_number in 2:
				for k in 4:
					draw_circle(c + Vector2(0.39, -0.28 + k * 0.126) * s, s * (0.105 if pass_number == 0 else 0.07), Pal.COFFEE if pass_number == 0 else Color.WHITE)
		"rocket_engine":
			# An iron bell that flares, with golden rings, red stripes and fire in its mouth.
			_shape(s, c, [Vector2(-0.18, -0.36), Vector2(0.18, -0.36), Vector2(0.22, -0.06), Vector2(0.4, 0.28), Vector2(-0.4, 0.28), Vector2(-0.22, -0.06)], Color("6e5a50"))
			for k: float in [-0.66, 0.0, 0.66]:
				draw_line(c + Vector2(0.22 * k, -0.06) * s, c + Vector2(0.4 * k, 0.24) * s, Pal.SCARLET, s * 0.05)
			_flat(s, c, [Vector2(-0.2, -0.4), Vector2(0.2, -0.4), Vector2(0.2, -0.3), Vector2(-0.2, -0.3)], Pal.GOLD)
			_flat(s, c, [Vector2(-0.22, -0.12), Vector2(0.22, -0.12), Vector2(0.26, -0.02), Vector2(-0.26, -0.02)], Pal.GOLD)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.28) * s, s * 0.46, s * 0.17), Pal.COFFEE)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.28) * s, s * 0.42, s * 0.13), Pal.GOLD)
			draw_colored_polygon(_ellipse(c + Vector2(0.0, 0.28) * s, s * 0.34, s * 0.085), Pal.GINGER[0])
		"rocket_window":
			# Blue glass in a golden ring with rivets.
			draw_circle(c, s * 0.45, Pal.COFFEE)
			draw_circle(c, s * 0.385, Pal.GOLD)
			for k in 8:
				draw_circle(c + Vector2.from_angle(k * TAU / 8.0) * s * 0.33, s * 0.035, Pal.COFFEE)
			draw_circle(c, s * 0.285, Pal.COFFEE)
			draw_circle(c, s * 0.24, Color("8fd8e8"))
			draw_line(c + Vector2(-0.12, 0.04) * s, c + Vector2(0.02, -0.14) * s, Color.WHITE, s * 0.06)
			draw_line(c + Vector2(-0.02, 0.1) * s, c + Vector2(0.09, -0.04) * s, Color.WHITE, s * 0.04)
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
			var moon := (at - c) / s
			var crescent := Geometry2D.clip_polygons(PackedVector2Array(_egg(moon, 0.2, 0.2)), PackedVector2Array(_egg(moon + Vector2(0.11, -0.05), 0.155, 0.155)))
			_shape(s, c, Array(crescent[0]), main)
			_flat(s, c, Build.star(5, 0.075, 0.035).map(func(v: Vector2) -> Vector2: return moon + Vector2(0.09 + v.x, -0.04 - v.y)), trim)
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


## A chanterelle-like mushroom: a wavy funnel, with gills running down its stem.
func _funnel(s: float, c: Vector2, cap: Color, under: Color) -> void:
	_shape(s, c, [Vector2(-0.38, -0.14), Vector2(0.38, -0.16), Vector2(0.2, 0.04), Vector2(0.1, 0.18), Vector2(0.09, 0.42), Vector2(-0.08, 0.42), Vector2(-0.09, 0.18), Vector2(-0.2, 0.04)], under)
	for x: float in [-0.2, -0.07, 0.07, 0.2]:
		draw_line(c + Vector2(x, -0.06) * s, c + Vector2(x * 0.35, 0.2) * s, cap, s * 0.03)
	_shape(s, c, [Vector2(-0.42, -0.16), Vector2(-0.4, -0.28), Vector2(-0.22, -0.3), Vector2(-0.1, -0.37), Vector2(0.08, -0.32), Vector2(0.24, -0.38), Vector2(0.4, -0.3), Vector2(0.42, -0.17),
			Vector2(0.26, -0.1), Vector2(0.1, -0.14), Vector2(-0.08, -0.08), Vector2(-0.26, -0.12)], cap)


## A round PlayStation-style face button: a dark disc with the symbol in its colour.
func _ps_button(s: float, c: Vector2) -> void:
	draw_circle(c, s * 0.48, Pal.COFFEE)
	draw_circle(c, s * 0.42, Pal.COFFEE)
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


## A fish facing left. `look` is its colours (Decor.FISH_LOOKS: body, belly, marks,
## fins) and `shape` one of FISH_SHAPES.
func _fish(s: float, c: Vector2, look: Array, shape: Array) -> void:
	var body := Color(look[0][0])
	var belly := Color(look[1][0])
	var fins := Color(look[3][0])
	var dark := Color(look[2][0]) if not look[2].is_empty() else body.darkened(0.28)
	var long: float = shape[0]
	var tall: float = shape[1]
	var root := long - 0.1  # where the tail begins
	match shape[2]:
		"fork":
			_shape(s, c, [Vector2(root - 0.02, -0.03), Vector2(root + 0.2, -0.04 - tall * 0.75), Vector2(root + 0.13, 0.0), Vector2(root + 0.2, 0.04 + tall * 0.75), Vector2(root - 0.02, 0.03)], fins)
		"square":
			_shape(s, c, [Vector2(root - 0.02, -0.03), Vector2(root + 0.16, -0.17), Vector2(root + 0.19, 0.0), Vector2(root + 0.16, 0.17), Vector2(root - 0.02, 0.03)], fins)
		"round":
			_shape(s, c, _egg(Vector2(root + 0.08, 0.0), 0.11, 0.1 + tall * 0.2), fins)
		"flowing":
			_shape(s, c, [Vector2(root - 0.04, -0.03), Vector2(root + 0.14, -0.26), Vector2(root + 0.27, -0.28), Vector2(root + 0.2, -0.08), Vector2(root + 0.26, 0.02),
					Vector2(root + 0.18, 0.1), Vector2(root + 0.22, 0.28), Vector2(root + 0.1, 0.24), Vector2(root - 0.04, 0.03)], fins)
	match shape[3]:
		"spiky":
			_shape(s, c, [Vector2(-0.16, -tall * 0.7), Vector2(-0.13, -tall - 0.13), Vector2(-0.07, -tall - 0.06), Vector2(-0.02, -tall - 0.13), Vector2(0.04, -tall - 0.05),
					Vector2(0.1, -tall - 0.09), Vector2(0.14, -tall * 0.5)], fins)
		"point":
			_shape(s, c, [Vector2(-0.1, -tall * 0.7), Vector2(-0.01, -tall - 0.12), Vector2(0.1, -tall * 0.6)], fins)
		"back":
			_shape(s, c, [Vector2(0.08, -tall * 0.5), Vector2(0.15, -tall - 0.11), Vector2(0.26, -tall - 0.04), Vector2(0.25, -tall * 0.2)], fins)
		"round":
			_shape(s, c, _egg(Vector2(0.0, -tall * 0.8), 0.17, 0.12), fins)
		"flowing":
			_shape(s, c, [Vector2(-0.15, -tall * 0.7), Vector2(-0.1, -tall - 0.15), Vector2(0.06, -tall - 0.11), Vector2(0.17, -tall - 0.14), Vector2(0.13, -tall * 0.4)], fins)
		"around":
			_shape(s, c, _egg(Vector2(-0.02, 0.0), long + 0.02, tall + 0.07), fins)
		"feelers":
			for x: float in [-0.14, 0.0]:
				draw_line(c + Vector2(x, -tall * 0.8) * s, c + Vector2(x - 0.04, -tall - 0.14) * s, Pal.COFFEE, s * 0.06)
				_shape(s, c, _egg(Vector2(x - 0.04, -tall - 0.15), 0.05, 0.05), fins)
	_shape(s, c, _side(long, tall, 0.0, 1.0), body)
	_flat(s, c, _side(long, tall, 0.35, 1.0), belly)
	match shape[4]:
		"stripes":
			for x: float in [-0.08, 0.04, 0.15]:
				var high := tall * (0.86 - absf(x - 0.02) * 1.6)
				_flat(s, c, [Vector2(x - 0.03, -high), Vector2(x + 0.035, -high), Vector2(x + 0.015, high * 0.35), Vector2(x - 0.012, high * 0.35)], dark)
		"bars":
			for x: float in [-0.12, -0.02, 0.08, 0.18]:
				draw_line(c + Vector2(x, -tall * 0.62) * s, c + Vector2(x - 0.03, 0.02) * s, dark, s * 0.04)
		"grill":
			for x: float in [-0.1, 0.02, 0.14]:
				draw_line(c + Vector2(x + 0.04, -tall * 0.6) * s, c + Vector2(x - 0.05, tall * 0.5) * s, dark, s * 0.045)
		"spots":
			for at: Vector2 in [Vector2(-0.08, -0.45), Vector2(0.02, -0.1), Vector2(0.06, -0.55), Vector2(0.15, -0.2), Vector2(-0.1, 0.05)]:
				draw_circle(c + Vector2(at.x, at.y * tall) * s, s * 0.026, dark if kind != "trout" else Pal.SCARLET)
		"scales":
			for at: Vector2 in [Vector2(-0.06, -0.35), Vector2(0.04, -0.4), Vector2(0.14, -0.25), Vector2(0.0, 0.0), Vector2(0.1, 0.02)]:
				draw_arc(c + Vector2(at.x, at.y * tall) * s, s * 0.045, -1.2, 1.2, 8, dark, s * 0.026)
		"waves":
			for x: float in [-0.12, -0.03, 0.06, 0.15]:
				draw_polyline(PackedVector2Array([c + Vector2(x, -tall * 0.75) * s, c + Vector2(x + 0.03, -tall * 0.45) * s, c + Vector2(x - 0.01, -tall * 0.2) * s]), dark, s * 0.035)
		"line":
			draw_line(c + Vector2(-long * 0.45, -0.005) * s, c + Vector2(root - 0.02, -0.005) * s, dark if kind != "neonfish" else Pal.WHITE[0], s * 0.035)
		"glow":
			for at: Vector2 in [Vector2(-0.06, -0.3), Vector2(0.04, 0.0), Vector2(0.13, -0.3)]:
				draw_circle(c + Vector2(at.x, at.y * tall) * s, s * 0.035, Color("fffbe2"))
		"teeth":
			for x: float in [-0.25, -0.19]:
				_flat(s, c, [Vector2(x - 0.025, 0.06), Vector2(x + 0.025, 0.065), Vector2(x, 0.125)], Pal.WHITE[0])
	if kind == "mystery":
		_letters(s, c + Vector2(-0.03, 0.14) * s, "?", 0.36, Pal.COFFEE)
		return
	# The cheek, the eye and a little smile.
	draw_arc(c + Vector2(-long * 0.62, 0.0) * s, s * 0.14, -0.75, 0.75, 10, dark, s * 0.026)
	var eye := c + Vector2(-long * 0.68, -tall * 0.2) * s
	draw_circle(eye, s * 0.055, Pal.COFFEE)
	draw_circle(eye + Vector2(-0.016, -0.018) * s, s * 0.02, Color.WHITE)
	draw_arc(c + Vector2(-long * 0.88, tall * 0.16) * s, s * 0.05, 0.1, 1.7, 8, Pal.COFFEE, s * 0.026)


## The side of a fish, nose to the left. `from` and `to` pick a part of it, from
## its back (-1) over the middle (0) to its belly (1).
func _side(long: float, tall: float, from: float, to: float) -> Array:
	var up := []
	var down := []
	for i in 15:
		var t := i / 14.0
		var high := tall * pow(maxf(0.0, sin(PI * pow(t, 0.72))), 0.75) + 0.03 * t
		var x := lerpf(-long, long - 0.08, t)
		if from == 0.0:
			up.append(Vector2(x, -high))
			down.append(Vector2(x, high))
		elif t > 0.1 and t < 0.94:
			up.append(Vector2(x, high * from))
			down.append(Vector2(x, high * to))
	down.reverse()
	return up + down


func _egg(middle: Vector2, rx: float, ry: float) -> Array:
	var corners := []
	for i in 24:
		corners.append(middle + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	return corners


## A cat's paw print.
func _paw(c: Vector2, s: float, ink: Color) -> void:
	_flat(s, c, [Vector2(0.0, -0.06), Vector2(0.11, -0.01), Vector2(0.23, 0.13), Vector2(0.25, 0.25), Vector2(0.16, 0.33), Vector2(0.0, 0.29),
			Vector2(-0.16, 0.33), Vector2(-0.25, 0.25), Vector2(-0.23, 0.13), Vector2(-0.11, -0.01)], ink)
	for toe: Array in [[Vector2(-0.31, -0.03), 0.085], [Vector2(-0.12, -0.25), 0.1], [Vector2(0.12, -0.25), 0.1], [Vector2(0.31, -0.03), 0.085]]:
		_flat(s, c, _egg(toe[0], toe[1], toe[1] * 1.3), ink)


## The hook that hangs under a lure.
func _hook_below(s: float, at: Vector2) -> void:
	draw_line(at, at + Vector2(0.0, 0.14) * s, Pal.COFFEE, s * 0.045)
	draw_arc(at + Vector2(-0.07, 0.14) * s, s * 0.07, 0.0, PI, 12, Pal.COFFEE, s * 0.045)
	draw_line(at + Vector2(-0.14, 0.14) * s, at + Vector2(-0.09, 0.08) * s, Pal.COFFEE, s * 0.04)


## Letters on a button, with `at` in the middle of their foot.
func _letters(s: float, at: Vector2, text: String, big: float, ink := Pal.LEMON) -> void:
	var font := Style.font_names()
	var dots := int(s * big)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, dots).x
	draw_string(font, at - Vector2(wide * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, dots, ink)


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
