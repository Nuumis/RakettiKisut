extends RefCounted
## Each place of the picnics as a small painting, for the album before she has a photograph of it (ui_picnics.gd).
##
##     Place.paint(self, Rect2(...), "farm")        in a _draw()

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")

## The sky, the far hill and the ground.
const LAND := {
	"village": ["f8f0c8", "b9d6a0", "a4cf97"], "home": ["f8f0c8", "a9cd9a", "97c890"], "playground": ["fbeec2", "b4d39c", "e6cf95"],
	"park": ["f5f2cf", "9cc793", "8fc78b"], "meadow": ["fbf0be", "c3d68c", "b2d27f"], "spruces": ["dde3bb", "6a9272", "7ba36a"],
	"birches": ["f6f2d0", "b5d08f", "a5cd86"], "magic": ["e9cfe6", "9a80bd", "6c9c94"], "lake": ["fbe9c0", "86ac8c", "eadba4"],
	"farm": ["fbeebd", "c9d58a", "a5cd86"], "mill": ["f6f0c6", "a9cf92", "bcd886"], "night": ["4d4a85", "34325f", "4a6a74"],
}


static func paint(on: CanvasItem, room: Rect2, place: String) -> void:
	var item := on.get_canvas_item()
	var at := room.position
	var w := room.size.x
	var h := room.size.y
	var u := h / 100.0
	var sky := Color(String(LAND[place][0]))
	var hill := Color(String(LAND[place][1]))
	var land := Color(String(LAND[place][2]))
	var edge := Ink.outline(room.size, 5.0, 5, 0.8)
	Ink.cut_out(item, edge, at, sky, sky.darkened(0.07), 12.0)
	_hill(on, at, w, h, h * 0.56, u * 13.0, 0.9, hill, 0.6)
	var c := at + Vector2(w * 0.5, h * 0.72)
	match place:
		"village":
			_house(on, c + Vector2(-34.0, -4.0) * u, 25.0 * u, Pal.RED[0], Style.PAGE)
			_house(on, c + Vector2(33.0, -5.0) * u, 23.0 * u, Pal.DENIM[0], Color("f3dca0"))
			_house(on, c + Vector2(0.0, -8.0) * u, 30.0 * u, Pal.GINGER[0], Style.PAGE)
		"home":
			_tree(on, c + Vector2(-42.0, 0.0) * u, 46.0 * u, Pal.LEAF[0])
			_house(on, c + Vector2(6.0, -2.0) * u, 40.0 * u, Pal.RED[0], Color("fbe4b8"))
			_flowers(on, c + Vector2(46.0, 6.0) * u, u, Pal.ROSE[0])
		"playground":
			_slide(on, c, u)
		"park":
			_tree(on, c + Vector2(-46.0, -2.0) * u, 54.0 * u, Pal.LEAF[0])
			_pavilion(on, c + Vector2(4.0, -6.0) * u, u)
			_tree(on, c + Vector2(50.0, -1.0) * u, 42.0 * u, Pal.GRASS[1])
		"meadow":
			_tree(on, c + Vector2(20.0, -4.0) * u, 66.0 * u, Pal.LEAF[0])
		"spruces":
			for k in 9:
				_spruce(on, c + Vector2(-68.0 + 17.0 * k, 2.0 + 5.0 * (k % 3)) * u, (44.0 + 12.0 * sin(k * 2.4)) * u, Pal.PINE[k % 2])
		"birches":
			for k in 7:
				_birch(on, c + Vector2(-60.0 + 20.0 * k, 3.0 + 4.0 * (k % 2)) * u, (50.0 + 10.0 * sin(k * 1.7)) * u)
		"magic":
			for k in 3:
				_toadstool(on, c + Vector2([-38.0, 6.0, 44.0][k], [4.0, 0.0, 8.0][k]) * u, [40.0, 56.0, 28.0][k] * u, [Color("e88ab4"), Color("b98ae0"), Color("7fd0d0")][k])
			for k in 9:
				_dot(on, c + Vector2(-66.0 + 16.6 * k, -30.0 + 17.0 * sin(k * 2.1)) * u, 1.8 * u, Color("fff2b0"))
		"lake":
			var sea := PackedVector2Array([at + Vector2(3.0, h * 0.55), at + Vector2(w - 3.0, h * 0.55), at + Vector2(w - 3.0, h * 0.76), at + Vector2(3.0, h * 0.80)])
			on.draw_colored_polygon(sea, Pal.WATER[0])
			_boat(on, c + Vector2(16.0, -10.0) * u, u)
			for k in 5:
				Ink.stroke(item, PackedVector2Array([c + Vector2(-60.0 + 24.0 * k, -8.0 + 6.0 * (k % 2)) * u, c + Vector2(-52.0 + 24.0 * k, -9.5 + 6.0 * (k % 2)) * u, c + Vector2(-44.0 + 24.0 * k, -8.0 + 6.0 * (k % 2)) * u]), 2.4 * u, Color("d7f0e2", 0.85), k + 1)
		"farm":
			_barn(on, c + Vector2(-14.0, -2.0) * u, u)
			for k in 5:
				var x := 24.0 + 11.0 * k
				on.draw_line(c + Vector2(x, 6.0) * u, c + Vector2(x, -10.0) * u, Style.PAGE, 3.0 * u, true)
			on.draw_line(c + Vector2(20.0, -5.0) * u, c + Vector2(74.0, -5.0) * u, Style.PAGE, 2.4 * u, true)
			on.draw_line(c + Vector2(20.0, 1.0) * u, c + Vector2(74.0, 1.0) * u, Style.PAGE, 2.4 * u, true)
		"mill":
			_mill(on, c + Vector2(0.0, -2.0) * u, u)
		"night":
			on.draw_circle(c + Vector2(46.0, -48.0) * u, 11.0 * u, Color("fff0b4"), true, -1.0, true)
			for k in 10:
				_dot(on, c + Vector2(-70.0 + 13.0 * k, -58.0 + 9.0 * sin(k * 2.7)) * u, 1.3 * u, Color("fff6d0"))
			_house(on, c + Vector2(-30.0, -3.0) * u, 26.0 * u, Pal.PLUM[0], Color("6b6698"), Color("ffe08a"))
			_house(on, c + Vector2(4.0, -5.0) * u, 30.0 * u, Pal.PLUM[1], Color("5c5788"), Color("ffe08a"))
	_hill(on, at, w, h, h * 0.76, u * 5.0, 2.3, land, 0.0)
	if place == "meadow":
		for k in 5:
			_flowers(on, c + Vector2(-64.0 + 30.0 * k, 12.0 + 6.0 * (k % 2)) * u, u, [Pal.RED[0], Pal.YELLOW[0], Pal.DENIM[0], Pal.WHITE[0], Pal.ROSE[0]][k])
	elif not place in ["night", "lake", "playground"]:
		_flowers(on, c + Vector2(-52.0, 17.0) * u, u, Pal.YELLOW[0])
		_flowers(on, c + Vector2(48.0, 19.0) * u, u, Pal.WHITE[0])
	Ink.ink(item, edge, at, 2.4, Style.INK, 7)


static func _hill(on: CanvasItem, at: Vector2, w: float, h: float, top: float, wave: float, phase: float, color: Color, _air: float) -> void:
	var line := PackedVector2Array()
	for k in 25:
		var x := lerpf(2.5, w - 2.5, k / 24.0)
		line.append(at + Vector2(x, top - wave * (0.5 + 0.5 * sin(x / w * 5.2 + phase))))
	line.append_array([at + Vector2(w - 2.5, h - 6.0), at + Vector2(w - 7.0, h - 2.5), at + Vector2(7.0, h - 2.5), at + Vector2(2.5, h - 6.0)])
	on.draw_colored_polygon(line, color)


static func _shape(on: CanvasItem, points: Array, at: Vector2, size: float, color: Color, line := 1.7) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(at + p * size)
	on.draw_colored_polygon(out, color)
	out.append(out[0])
	on.draw_polyline(out, Style.INK, line, true)


static func _dot(on: CanvasItem, at: Vector2, big: float, color: Color) -> void:
	on.draw_circle(at, big, color, true, -1.0, true)


static func _house(on: CanvasItem, foot: Vector2, big: float, roof: Color, wall: Color, light := Color("f7d98a")) -> void:
	_shape(on, [Vector2(-0.42, 0.1), Vector2(-0.40, -0.55), Vector2(0.40, -0.55), Vector2(0.42, 0.1)], foot, big, wall)
	_shape(on, [Vector2(-0.56, -0.48), Vector2(-0.34, -0.80), Vector2(0.0, -1.12), Vector2(0.34, -0.80), Vector2(0.56, -0.48), Vector2(0.0, -0.55)], foot, big, roof)
	_shape(on, [Vector2(-0.10, 0.1), Vector2(-0.10, -0.24), Vector2(0.0, -0.32), Vector2(0.10, -0.24), Vector2(0.10, 0.1)], foot, big, roof.darkened(0.25), 1.2)
	for side: float in [-0.27, 0.27]:
		_shape(on, [Vector2(side - 0.07, -0.18), Vector2(side - 0.07, -0.36), Vector2(side + 0.07, -0.36), Vector2(side + 0.07, -0.18)], foot, big, light, 1.2)


static func _crown(on: CanvasItem, at: Vector2, half: Vector2, color: Color) -> void:
	var line := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		var bump := 1.0 + 0.09 * sin(a * 7.0)
		line.append(at + Vector2(cos(a) * half.x, sin(a) * half.y) * bump)
	on.draw_colored_polygon(line, color)
	line.append(line[0])
	on.draw_polyline(line, Style.INK, 1.7, true)
	_dot(on, at + Vector2(-0.30, -0.34) * half, half.x * 0.26, color.lightened(0.16))
	_dot(on, at + Vector2(0.24, -0.12) * half, half.x * 0.17, color.lightened(0.12))


static func _tree(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	_shape(on, [Vector2(-0.09, 0.08), Vector2(-0.045, -0.45), Vector2(0.045, -0.45), Vector2(0.09, 0.08)], foot, tall, Pal.WOOD[0])
	_crown(on, foot + Vector2(0.0, -0.68 * tall), Vector2(0.36, 0.33) * tall, color)


static func _birch(on: CanvasItem, foot: Vector2, tall: float) -> void:
	_shape(on, [Vector2(-0.045, 0.06), Vector2(-0.028, -0.62), Vector2(0.028, -0.62), Vector2(0.045, 0.06)], foot, tall, Style.PAGE)
	for k in 4:
		on.draw_line(foot + Vector2(-0.035 if k % 2 == 0 else 0.0, -0.06 - 0.10 * k) * tall, foot + Vector2(0.0 if k % 2 == 0 else 0.035, -0.055 - 0.10 * k) * tall, Style.INK, 1.8, true)
	_crown(on, foot + Vector2(0.0, -0.76 * tall), Vector2(0.17, 0.29) * tall, Pal.GRASS[0])


static func _spruce(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	_shape(on, [Vector2(-0.30, 0.0), Vector2(-0.16, -0.30), Vector2(-0.23, -0.30), Vector2(-0.10, -0.62), Vector2(-0.15, -0.62), Vector2(0.0, -1.0), Vector2(0.15, -0.62), Vector2(0.10, -0.62),
			Vector2(0.23, -0.30), Vector2(0.16, -0.30), Vector2(0.30, 0.0)], foot, tall, color)


static func _toadstool(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	_shape(on, [Vector2(-0.12, 0.05), Vector2(-0.08, -0.55), Vector2(0.08, -0.55), Vector2(0.12, 0.05)], foot, tall, Style.PAGE)
	var cap := []
	for k in 13:
		var a := PI + PI * k / 12.0
		cap.append(Vector2(cos(a) * 0.46, -0.50 + sin(a) * 0.48))
	_shape(on, cap, foot, tall, color)
	for spot: Vector2 in [Vector2(-0.2, -0.66), Vector2(0.06, -0.82), Vector2(0.24, -0.62)]:
		_dot(on, foot + spot * tall, tall * 0.06, Style.PAGE)


static func _slide(on: CanvasItem, c: Vector2, u: float) -> void:
	for x: float in [-26.0, -8.0]:
		on.draw_line(c + Vector2(x, 6.0) * u, c + Vector2(x + 2.0, -44.0) * u, Pal.WOOD[0], 3.6 * u, true)
	for k in 4:
		on.draw_line(c + Vector2(-26.0, -4.0 - 9.0 * k) * u, c + Vector2(-7.0, -4.0 - 9.0 * k) * u, Pal.GINGER[0], 2.6 * u, true)
	_shape(on, [Vector2(-32.0, -42.0), Vector2(-17.0, -58.0), Vector2(0.0, -42.0)], c, u, Pal.RED[0])
	var ramp := []
	for k in 11:
		var t := k / 10.0
		ramp.append(Vector2(lerpf(-8.0, 44.0, t), lerpf(-34.0, 3.0, smoothstep(0.0, 0.85, t))))
	for k in range(10, -1, -1):
		var t := k / 10.0
		ramp.append(Vector2(lerpf(-8.0, 44.0, t), lerpf(-34.0, 3.0, smoothstep(0.0, 0.85, t)) + 6.0))
	_shape(on, ramp, c, u, Pal.YELLOW[0])


static func _pavilion(on: CanvasItem, foot: Vector2, u: float) -> void:
	_shape(on, [Vector2(-25.0, 8.0), Vector2(-23.0, 1.0), Vector2(23.0, 1.0), Vector2(25.0, 8.0)], foot, u, Pal.WOOD[0])
	for x: float in [-20.0, -7.0, 7.0, 20.0]:
		on.draw_line(foot + Vector2(x, 1.0) * u, foot + Vector2(x, -27.0) * u, Style.PAGE, 2.6 * u, true)
	_shape(on, [Vector2(-29.0, -25.0), Vector2(-15.0, -35.0), Vector2(0.0, -46.0), Vector2(15.0, -35.0), Vector2(29.0, -25.0), Vector2(0.0, -28.0)], foot, u, Pal.RED[0])
	_dot(on, foot + Vector2(0.0, -48.0) * u, 2.6 * u, Pal.YELLOW[0])


static func _boat(on: CanvasItem, at: Vector2, u: float) -> void:
	_shape(on, [Vector2(-17.0, 0.0), Vector2(18.0, 0.0), Vector2(11.0, 9.0), Vector2(-11.0, 9.0)], at, u, Pal.RED[0])
	_shape(on, [Vector2(1.0, -3.0), Vector2(1.0, -34.0), Vector2(19.0, -4.0)], at, u, Style.PAGE)
	_shape(on, [Vector2(-2.0, -3.0), Vector2(-2.0, -26.0), Vector2(-14.0, -4.0)], at, u, Pal.YELLOW[0])


static func _barn(on: CanvasItem, foot: Vector2, u: float) -> void:
	_shape(on, [Vector2(-25.0, 6.0), Vector2(-25.0, -20.0), Vector2(-16.0, -36.0), Vector2(0.0, -44.0), Vector2(16.0, -36.0), Vector2(25.0, -20.0), Vector2(25.0, 6.0)], foot, u, Pal.RED[0])
	_shape(on, [Vector2(-10.0, 6.0), Vector2(-10.0, -14.0), Vector2(10.0, -14.0), Vector2(10.0, 6.0)], foot, u, Style.PAGE)
	on.draw_line(foot + Vector2(-10.0, 6.0) * u, foot + Vector2(10.0, -14.0) * u, Pal.RED[0], 2.2 * u, true)
	on.draw_line(foot + Vector2(10.0, 6.0) * u, foot + Vector2(-10.0, -14.0) * u, Pal.RED[0], 2.2 * u, true)
	_shape(on, [Vector2(-5.0, -22.0), Vector2(-5.0, -30.0), Vector2(5.0, -30.0), Vector2(5.0, -22.0)], foot, u, Style.PAGE, 1.3)


static func _mill(on: CanvasItem, foot: Vector2, u: float) -> void:
	_shape(on, [Vector2(-15.0, 4.0), Vector2(-9.0, -40.0), Vector2(9.0, -40.0), Vector2(15.0, 4.0)], foot, u, Style.PAGE)
	_shape(on, [Vector2(-12.0, -38.0), Vector2(0.0, -53.0), Vector2(12.0, -38.0)], foot, u, Pal.RED[0])
	_shape(on, [Vector2(-4.0, 4.0), Vector2(-4.0, -9.0), Vector2(4.0, -9.0), Vector2(4.0, 4.0)], foot, u, Pal.WOOD[0], 1.3)
	var hub := foot + Vector2(0.0, -40.0) * u
	for k in 4:
		var a := 0.5 + k * PI * 0.5
		var way := Vector2(cos(a), sin(a))
		var side := Vector2(-way.y, way.x)
		_shape(on, [way * 4.0, way * 4.0 + side * 7.0, way * 30.0 + side * 8.0, way * 30.0], hub, u, Color("f6e3b0"))
	_dot(on, hub, 3.0 * u, Pal.WOOD[1])


static func _flowers(on: CanvasItem, at: Vector2, u: float, color: Color) -> void:
	for spot: Vector2 in [Vector2(-7.0, 0.0), Vector2(0.0, -4.0), Vector2(7.0, 1.0)]:
		var top := at + (spot + Vector2(0.0, -5.0)) * u
		on.draw_line(at + (spot + Vector2(0.0, 4.0)) * u, top, Pal.LEAF[1], 1.4 * u, true)
		for k in 5:
			_dot(on, top + Vector2(cos(k * 1.257), sin(k * 1.257)) * 2.2 * u, 1.5 * u, color)
		_dot(on, top, 1.2 * u, Pal.GINGER[0])
