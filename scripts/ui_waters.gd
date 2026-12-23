extends RefCounted
## (kalat) The nine kinds of water as small paintings: the bands and bookmarks of the fish book, and
## the marks that tell where a fish lives.
##
##     Waters.paint(self, Rect2(0, 0, 476, 104), "lake")        in a _draw(); `small` leaves the little things out
##     add_child(Waters.Mark.new("lake"))                       a picture with its name under it

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Fishes := preload("res://scripts/fishes.gd")

## The sky and the far shore of each: light, then the hill.
const SKY := {"pond": ["f6f0c4", "9cc08a"], "river": ["f3f0cf", "a7c98f"], "lake": ["fbe9c0", "86ac8c"], "forest": ["cfd9b0", "56765a"], "magic": ["f3d4e6", "a884c4"],
	"night": ["4d4a85", "34325f"], "sea": ["fdf0c8", "ecd9a0"], "mars": ["f7c69c", "c9704c"], "jungle": ["eef0b4", "5f9a5c"]}


static func paint(on: CanvasItem, room: Rect2, water: String, small := false) -> void:
	var item := on.get_canvas_item()
	var at := room.position
	var w := room.size.x
	var h := room.size.y
	var unit := h / 100.0
	var sky := Color(String(SKY[water][0]))
	var hill := Color(String(SKY[water][1]))
	var light := Color(String(Fishes.WATER_PAINT[water][0]))
	var deep := Color(String(Fishes.WATER_PAINT[water][1]))
	var edge := Ink.outline(room.size, 7.0 if small else 13.0, 5, 0.7 if small else 1.4)
	Ink.cut_out(item, edge, at, sky, sky.darkened(0.08), 10.0)
	var shore := h * 0.46
	# The far shore: soft hills, and the water in front of it.
	var hills := PackedVector2Array([Vector2(3.0, shore + 4.0)])
	var steps := 10 if small else 26
	for k in steps + 1:
		var x := lerpf(3.0, w - 3.0, float(k) / steps)
		var up := {"lake": 10.0, "sea": 0.0, "mars": 20.0, "night": 12.0}.get(water, 15.0) as float
		hills.append(Vector2(x, shore - unit * up * (0.62 + 0.38 * sin(x / unit * 0.041 + 1.0) + 0.14 * sin(x / unit * 0.13))))
	hills.append(Vector2(w - 3.0, shore + 4.0))
	if water != "sea":
		on.draw_colored_polygon(_moved(hills, at), hill)
		on.draw_polyline(_moved(hills.slice(1, hills.size() - 1), at), hill, 2.0, true)
	var sea := PackedVector2Array()
	for k in steps + 1:
		var x := lerpf(2.0, w - 2.0, float(k) / steps)
		sea.append(Vector2(x, shore + unit * 1.6 * sin(x / unit * 0.21)))
	sea.append_array(PackedVector2Array([Vector2(w - 2.5, h - 7.0), Vector2(w - 8.0, h - 2.5), Vector2(8.0, h - 2.5), Vector2(2.5, h - 7.0)]))
	on.draw_colored_polygon(_moved(sea, at), deep.lerp(light, 0.45))
	on.draw_polyline(_moved(sea.slice(0, steps + 1), at), deep.lerp(light, 0.45), 2.0, true)
	var waves := 3 if small else 13
	for k in waves:
		var x := w * fposmod(k * 0.382 + 0.12, 1.0)
		var y := shore + unit * (12.0 + 36.0 * fposmod(k * 0.618, 1.0))
		var long := unit * (16.0 + 12.0 * fposmod(k * 0.27, 1.0))
		x = clampf(x, 8.0, w - long - 10.0)
		Ink.stroke(item, PackedVector2Array([at + Vector2(x, y), at + Vector2(x + long * 0.5, y - unit * 2.4), at + Vector2(x + long, y)]), maxf(2.0, unit * 3.2), Color(light.lerp(Color.WHITE, 0.45), 0.8), k + 1)
	# What one knows it by.
	var c := at + (Vector2(w * 0.5, 0.0) if small else Vector2(-64.0 * unit, 0.0))
	match water:
		"pond":
			for spot: Vector3 in ([Vector3(-13.0, 72.0, 17.0), Vector3(20.0, 82.0, 11.0)] if small else [Vector3(330.0, 70.0, 19.0), Vector3(378.0, 82.0, 13.0), Vector3(296.0, 84.0, 11.0), Vector3(424.0, 66.0, 11.0)]):
				_pad(on, c + Vector2(spot.x, spot.y) * unit, spot.z * unit, Color("6fa862"))
			_flower(on, c + Vector2(-12.0 if small else 334.0, 63.0) * unit, 11.0 * unit, Color("fbe4ec"))
		"river":
			for spot: Vector3 in ([Vector3(-18.0, 76.0, 15.0), Vector3(14.0, 66.0, 11.0)] if small else [Vector3(250.0, 78.0, 16.0), Vector3(300.0, 66.0, 11.0), Vector3(400.0, 80.0, 18.0), Vector3(440.0, 68.0, 10.0), Vector3(340.0, 86.0, 9.0)]):
				_stone(on, c + Vector2(spot.x, spot.y) * unit, spot.z * unit, Color("b9b3a2"))
		"lake":
			for k in 5 if small else 11:
				var x := (-30.0 + 9.0 * k if small else (392.0 + 8.0 * k)) * unit
				_reed(on, c + Vector2(x, 96.0 * unit), (46.0 + 12.0 * sin(k * 2.0)) * unit, 0.10 * sin(k * 1.3), Color("6f8f4e"), k % 2 == 0)
			if not small:
				on.draw_circle(c + Vector2(250.0, 22.0) * unit, 12.0 * unit, Color("fff3b8"), true, -1.0, true)
		"forest":
			for k in 4 if small else 14:
				var x := (-33.0 + 21.0 * k if small else (80.0 + 31.0 * k)) * unit
				_spruce(on, c + Vector2(x, 50.0 * unit), (34.0 + 10.0 * sin(k * 2.4)) * unit, hill.darkened(0.14 + 0.10 * (k % 2)))
		"magic":
			for spot: Vector3 in ([Vector3(-20.0, 24.0, 8.0), Vector3(18.0, 66.0, 10.0), Vector3(24.0, 20.0, 5.0)] if small else [Vector3(270.0, 26.0, 7.0), Vector3(330.0, 68.0, 10.0), Vector3(388.0, 20.0, 9.0), Vector3(436.0, 74.0, 7.0), Vector3(210.0, 18.0, 5.0)]):
				_sparkle(on, c + Vector2(spot.x, spot.y) * unit, spot.z * unit, Color("fff2b0"))
			_toadstool(on, c + Vector2(-14.0 if small else 300.0, 52.0) * unit, 24.0 * unit, Color("e88ab4"))
			if not small:
				_toadstool(on, c + Vector2(322.0, 54.0) * unit, 16.0 * unit, Color("b98ae0"))
		"night":
			on.draw_circle(c + Vector2(4.0 if small else 380.0, 24.0) * unit, 15.0 * unit, Color("fff0b4"), true, -1.0, true)
			for k in 4:
				var y := (56.0 + k * 10.0) * unit
				var half := (17.0 - k * 3.0) * unit
				Ink.stroke(item, PackedVector2Array([c + Vector2((4.0 if small else 380.0) * unit - half, y), c + Vector2((4.0 if small else 380.0) * unit + half, y)]), 5.0 * unit, Color("fff0b4", 0.75), k)
			for k in 3 if small else 9:
				_sparkle(on, c + Vector2((-28.0 + k * 27.0 if small else 200.0 + 41.0 * fposmod(k * 2.6, 6.0)), 12.0 + 9.0 * (k % 3)) * unit, 3.4 * unit, Color("fff6d0"))
		"sea":
			var boat := c + Vector2(0.0 if small else 372.0, 50.0) * unit
			var hull := PackedVector2Array([Vector2(-22.0, 0.0), Vector2(24.0, 0.0), Vector2(15.0, 13.0), Vector2(-14.0, 13.0)])
			var sail := PackedVector2Array([Vector2(1.0, -3.0), Vector2(1.0, -40.0), Vector2(24.0, -5.0)])
			var little := PackedVector2Array([Vector2(-3.0, -3.0), Vector2(-3.0, -32.0), Vector2(-19.0, -4.0)])
			for part: Array in [[hull, Pal.SCARLET], [sail, Style.PAGE], [little, Color("ffe3a0")]]:
				var shape := _moved(part[0], Vector2.ZERO, unit)
				on.draw_colored_polygon(_moved(shape, boat), part[1])
				Ink.ink(item, shape, boat, maxf(1.4, 2.2 * unit))
			if not small:
				for k in 3:
					var gull := c + Vector2(250.0 + 34.0 * k, 22.0 - 7.0 * (k % 2)) * unit
					on.draw_polyline(PackedVector2Array([gull + Vector2(-8.0, -3.0), gull + Vector2(-3.0, -5.0), gull, gull + Vector2(3.0, -5.0), gull + Vector2(8.0, -3.0)]), Style.INK, 1.8, true)
		"mars":
			on.draw_circle(c + Vector2(20.0 if small else 400.0, 19.0) * unit, 10.0 * unit, Color("fff0d0"), true, -1.0, true)
			on.draw_circle(c + Vector2(-2.0 if small else 360.0, 13.0) * unit, 5.0 * unit, Color("ffe0b0"), true, -1.0, true)
			for spot: Vector3 in ([Vector3(-22.0, 50.0, 15.0), Vector3(-4.0, 53.0, 9.0)] if small else [Vector3(250.0, 50.0, 16.0), Vector3(280.0, 52.0, 10.0), Vector3(440.0, 52.0, 13.0), Vector3(210.0, 53.0, 8.0)]):
				_stone(on, c + Vector2(spot.x, spot.y) * unit, spot.z * unit, Color("b4573a"))
		"jungle":
			for spot: Array in ([[Vector2(-34.0, 6.0), 0.5], [Vector2(34.0, 4.0), 2.6]] if small else [[Vector2(440.0, 4.0), 2.6], [Vector2(390.0, 2.0), 2.0], [Vector2(72.0, 4.0), 0.5], [Vector2(290.0, 2.0), 1.3]]):
				for k in 3:
					_leaf(on, c + (spot[0] as Vector2) * unit, 42.0 * unit, float(spot[1]) + (k - 1) * 0.50, Color("4f9a55") if k != 1 else Color("77b85c"))
	Ink.ink(item, edge, at, 1.8 if small else 2.6, Style.INK, 7)


static func _moved(line: PackedVector2Array, by: Vector2, times := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in line:
		out.append(p * times + by)
	return out


static func _pad(on: CanvasItem, at: Vector2, big: float, color: Color) -> void:
	var line := PackedVector2Array([at])
	for k in 17:
		var a := -0.35 + (TAU - 0.55) * k / 16.0
		line.append(at + Vector2(cos(a), sin(a) * 0.42) * big)
	on.draw_colored_polygon(line, color)
	line.append(at)
	on.draw_polyline(line, Style.INK, maxf(1.3, big * 0.09), true)


static func _flower(on: CanvasItem, at: Vector2, big: float, color: Color) -> void:
	for k: int in [0, 4, 1, 3, 2]:
		var a := -PI * 0.5 + (k - 2) * 0.62
		var tip := at + Vector2(cos(a), sin(a)) * big
		var side := Vector2(-sin(a), cos(a)) * big * 0.30
		var petal := PackedVector2Array([at, at.lerp(tip, 0.5) + side, tip, at.lerp(tip, 0.5) - side])
		on.draw_colored_polygon(petal, color.darkened(0.05 * (k % 2)))
		petal.append(at)
		on.draw_polyline(petal, Style.INK, maxf(1.0, big * 0.09), true)


static func _stone(on: CanvasItem, at: Vector2, big: float, color: Color) -> void:
	var line := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		line.append(at + Vector2(cos(a) * big, sin(a) * big * (0.72 + 0.10 * sin(k * 1.7))))
	on.draw_colored_polygon(line, color)
	on.draw_colored_polygon(PackedVector2Array([line[2], line[4], line[6], at + Vector2(-big * 0.2, -big * 0.42)]), color.lightened(0.22))
	line.append(line[0])
	on.draw_polyline(line, Style.INK, maxf(1.3, big * 0.10), true)


static func _reed(on: CanvasItem, foot: Vector2, tall: float, lean: float, color: Color, club: bool) -> void:
	var tip := foot + Vector2(sin(lean), -cos(lean)) * tall
	on.draw_line(foot, tip, color.darkened(0.12), maxf(1.6, tall * 0.05), true)
	if club:
		var from := foot.lerp(tip, 0.72)
		on.draw_line(from, foot.lerp(tip, 0.97), Color("7a4b2e"), maxf(3.4, tall * 0.13), true)


static func _spruce(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	for k in 3:
		var y := foot.y - tall * (0.08 + 0.27 * k)
		var half := tall * (0.30 - 0.075 * k)
		on.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - half, y), Vector2(foot.x, y - tall * 0.42), Vector2(foot.x + half, y)]), color.lightened(0.04 * k))


static func _sparkle(on: CanvasItem, at: Vector2, big: float, color: Color) -> void:
	var line := PackedVector2Array()
	for k in 8:
		var a := k * TAU / 8.0
		line.append(at + Vector2(cos(a), sin(a)) * big * (1.0 if k % 2 == 0 else 0.30))
	on.draw_colored_polygon(line, color)


static func _toadstool(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	var stem := PackedVector2Array([foot + Vector2(-0.14, 0.0) * tall, foot + Vector2(-0.10, -0.6) * tall, foot + Vector2(0.10, -0.6) * tall, foot + Vector2(0.14, 0.0) * tall])
	on.draw_colored_polygon(stem, Style.PAGE)
	var cap := PackedVector2Array()
	for k in 11:
		var a := PI + PI * k / 10.0
		cap.append(foot + Vector2(cos(a) * 0.48, -0.52 + sin(a) * 0.52) * tall)
	on.draw_colored_polygon(cap, color)
	cap.append(cap[0])
	on.draw_polyline(cap, Style.INK, maxf(1.2, tall * 0.06), true)
	for spot: Vector2 in [Vector2(-0.18, -0.70), Vector2(0.12, -0.82), Vector2(0.24, -0.62)]:
		on.draw_circle(foot + spot * tall, tall * 0.065, Style.PAGE, true, -1.0, true)


static func _leaf(on: CanvasItem, from: Vector2, long: float, way: float, color: Color) -> void:
	var ahead := Vector2(cos(way), sin(way))
	var side := Vector2(-ahead.y, ahead.x)
	var line := PackedVector2Array()
	for k in 7:
		var t := k / 6.0
		line.append(from + ahead * long * t + side * long * 0.20 * sin(t * PI) + Vector2(0.0, long * 0.16 * t * t))
	for k in range(5, 0, -1):
		var t := k / 6.0
		line.append(from + ahead * long * t - side * long * 0.20 * sin(t * PI) + Vector2(0.0, long * 0.16 * t * t))
	on.draw_colored_polygon(line, color)
	on.draw_polyline(PackedVector2Array([from, from + ahead * long * 0.5 + Vector2(0.0, long * 0.04), from + ahead * long + Vector2(0.0, long * 0.16)]), color.darkened(0.25), maxf(1.0, long * 0.03), true)


## A small picture of a water with its name.
class Mark extends Control:
	var water := ""

	func _init(which: String) -> void:
		water = which
		size = Vector2(112.0, 82.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		load("res://scripts/ui_waters.gd").paint(self, Rect2(20.0, 0.0, 72.0, 50.0), water, true)
		var words: String = Fishes.WATER_NAMES[water]
		var font := Style.font_read()
		var big := Style.SMALL
		while font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 114.0 and big > 16:
			big -= 1
		draw_multiline_string(font, Vector2(-6.0, 70.0), words, HORIZONTAL_ALIGNMENT_CENTER, 124.0, big, 1, Style.INK, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY)
