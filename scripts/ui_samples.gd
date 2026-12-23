extends "res://scripts/ui_shelves.gd"
## (koti) The samples for a room of her home: wallpapers, floors and curtains, each as a piece of the
## real thing. The page stands at the left, and beside it she sees the room, where every choice is
## on the walls at once. The first of each row is what the room had from the start.
##
##     Game.page_requested.emit("res://scripts/ui_samples.gd", {"room": room})      room.sample_book() does it

const Samples := preload("res://scripts/home/samples.gd")

const CELL := Vector2(98.0, 92.0)
const ACROSS := 6
const WIDTH := CELL.x * ACROSS + Shelf.ROOM * 2.0 + 44.0

var info := {}

var _room: Node3D


func _ready() -> void:
	_room = info["room"]
	# The room is seen in its own light: no veil over it.
	for one in get_parent().get_children():
		if one is ColorRect:
			one.visible = false
	var pieces := Samples.PARTS.filter(func(piece: String) -> bool: return piece != "cloth" or _room.has_curtains())
	var high := 0.0
	var at := []
	for piece: String in pieces:
		at.append(24.0 + high)
		high += (Samples.all(piece).size() + 1 + ACROSS - 1) / ACROSS * CELL.y + 18.0
	_make_frame(Vector2(WIDTH, 24.0 + high + WORDS_HIGH + 26.0), 0.0)
	_frame.offset_left = -606.0
	_frame.offset_right = -606.0 + WIDTH
	_frame.add_child(Sheet.new(_frame.size, at.slice(1)))
	_build_words(_frame.size, _frame.size.y - WORDS_HIGH - 22.0)
	_name.add_theme_font_size_override("font_size", 30)
	for piece: String in pieces:
		var rows := (Samples.all(piece).size() + ACROSS) / ACROSS
		var shelf := _add_shelf(Shelf.new(ACROSS, rows, CELL), Vector2(22.0, at[pieces.find(piece)] - 14.0))
		var list: Array[Tile] = []
		for id: String in [""] + Samples.all(piece).keys():
			var look: Dictionary = _room.own_look(piece) if id == "" else Samples.all(piece)[id]
			if id != "" and look["color"][0] == _room.own_look(piece)["color"][0]:
				continue  # (that is what the room has of its own)
			var tile := Swatch.new(piece, id, look, CELL)
			tile.title = look["name"] if id != "" else {"wall": "Huoneen oma tapetti", "floor": "Huoneen oma lattia", "cloth": "Huoneen omat verhot"}[piece]
			tile.pressed.connect(_take.bind(tile))
			list.append(tile)
			tiles.append(tile)
		shelf.fill(list)
	_mark()
	var first := 0
	for k in tiles.size():
		if (tiles[k] as Swatch).piece == "wall" and tiles[k].mark == "on":
			first = k
	_choose(first)


func _take(tile: Swatch) -> void:
	if tile.mark == "on":
		return
	Samples.choose(_room.id, tile.piece, tile.id)
	_room._dress()
	Sfx.play("cloth", -8.0, {"wall": 1.5, "floor": 0.8, "cloth": 1.1}[tile.piece])
	Sfx.play("pop", -12.0, 1.3)
	_mark()
	_show_words(tile)


func _mark() -> void:
	for tile: Swatch in tiles:
		tile.mark = "on" if Samples.chosen(_room.id, tile.piece) == tile.id else ""
		tile.does = "" if tile.mark == "on" else "Valitse"
		tile.queue_redraw()


func leaving() -> void:
	_room.home.space.rig.stop_showing(0.7)


## The paper everything lies on, with a line between the kinds.
class Sheet extends Control:
	var _lines: Array

	func _init(big: Vector2, lines: Array) -> void:
		size = big
		_lines = lines
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 24.0, 6, 2.4)
		Ink.shadow(item, edge, Vector2(4.0, 8.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 26.0)
		Ink.ink(item, edge, Vector2.ZERO, 3.4, Style.INK, 6)
		for y: float in _lines:
			Ink.stroke(item, Ink.by_hand(PackedVector2Array([Vector2(34.0, y - 9.0), Vector2(size.x - 34.0, y - 9.0)]), 1.2, int(y)), 1.8, Color(Style.INK, 0.35), 2)


## One sample: a piece cut out with zigzag scissors, or a little window with its curtains.
class Swatch extends "res://scripts/ui_tile.gd":
	const CUT := Vector2(74.0, 66.0)

	var piece: String
	var id: String
	var _look: Dictionary
	var _edge: PackedVector2Array

	func _init(what: String, name_of: String, look: Dictionary, cell: Vector2) -> void:
		super("", cell)
		piece = what
		id = name_of
		_look = look
		const TEETH := 9
		for k in 4:
			var many: int = TEETH + 1 if k % 2 == 0 else TEETH
			var corners := [Vector2.ZERO, Vector2(CUT.x, 0.0), CUT, Vector2(0.0, CUT.y)]
			var from: Vector2 = corners[k]
			var to: Vector2 = corners[(k + 1) % 4]
			var out := (to - from).normalized().orthogonal()
			for i in many:
				_edge.append(from.lerp(to, float(i) / many))
				_edge.append(from.lerp(to, (i + 0.5) / many) + out * 3.6)

	func _draw() -> void:
		var item := get_canvas_item()
		var lift := sin(_up * PI * 0.5) + sin(_up * PI) * 0.12
		if _up > 0.05:
			var card := Rect2(Vector2.ZERO, size).grow(-3.0)
			Ink.cut_out(item, Ink.outline(card.size, 14.0, 5, 1.2), card.position, Color(Style.PAGE, _up), Color(Style.PAPER_DEEP.lerp(Style.PAGE, 0.6), _up), 8.0)
			Ink.ring_round(item, card, 5.0, Color(Style.CHOSEN, _up), 3)
		var s := 1.0 + 0.06 * lift - 0.1 * sin(_press * PI)
		draw_set_transform(size * 0.5, deg_to_rad(-3.0) * lift, Vector2.ONE * s)
		draw_set_transform_matrix(Transform2D(deg_to_rad(-3.0) * lift, Vector2.ONE * s, 0.0, size * 0.5) * Transform2D(0.0, -CUT * 0.5))
		if piece == "cloth":
			_window()
		else:
			draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0)) * _edge, Style.SHADOW)
			draw_colored_polygon(_edge, _lit("color"))
			if piece == "wall":
				_paper_on()
			else:
				_boards()
			draw_polyline(_edge + PackedVector2Array([_edge[0]]), Style.INK, 1.6, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if mark == "on":
			Icon.paint(self, "ready", Rect2(Vector2(size.x - 34.0, 2.0), Vector2.ONE * 32.0))

	## The world outdoors is lighter than its paint; the samples are as they look at home.
	func _lit(what: String) -> Color:
		return _look[what][0] if _look.has(what) else Color.WHITE

	func _paper_on() -> void:
		var low := 18.0 if _look.has("panel") and float(_look.get("dado", 1.0)) > 0.0 else 0.0
		var high := CUT.y - low
		match int(_look["kind"]):
			1:
				for k in 4:
					var x := 3.0 + k * 19.0
					draw_rect(Rect2(x, 0.0, 9.0, high), _lit("a"))
					draw_line(Vector2(x + 14.0, 0.0), Vector2(x + 14.0, high), _lit("b"), 1.4)
			3:
				for x in range(1, 4):
					draw_line(Vector2(x * CUT.x / 4.0, 0.0), Vector2(x * CUT.x / 4.0, high), Color(_look["color"][1], 0.9), 1.6)
				for y in range(1, 4):
					if y * 17.0 < high:
						draw_line(Vector2(0.0, y * 17.0), Vector2(CUT.x, y * 17.0), Color(_look["color"][1], 0.9), 1.6)
				for at: Vector2 in [Vector2(1.5, 0.5), Vector2(3.5, 1.5), Vector2(0.5, 2.3)]:
					_figure(at * Vector2(CUT.x / 4.0, 17.0), 7.0)
			4:
				for k in range(1, 5):
					draw_line(Vector2(k * CUT.x / 5.0, 0.0), Vector2(k * CUT.x / 5.0, high), _look["color"][1], 2.0)
			0:
				pass
			_:
				for row in 3:
					for k in (3 if row % 2 == 0 else 2):
						var at := Vector2((k + (0.5 if row % 2 == 0 else 1.0)) * CUT.x / 3.0, 10.0 + row * (high - 6.0) / 2.75)
						if at.y < high - 5.0:
							_figure(at, 9.5)
		if low > 0.0:
			draw_rect(Rect2(0.0, high, CUT.x, low), _lit("panel"))
			for k in range(1, 6):
				draw_line(Vector2(k * CUT.x / 6.0, high), Vector2(k * CUT.x / 6.0, CUT.y), _look["panel"][1], 1.6)
			draw_line(Vector2(0.0, high), Vector2(CUT.x, high), Style.INK, 1.6)

	## The figures of home_wall.gdshaderinc, `r` from the middle to the edge.
	func _figure(at: Vector2, r: float) -> void:
		var one := _lit("a")
		var two := _lit("b")
		match int(_look.get("figure", 0)):
			1:
				var heart := PackedVector2Array()
				for k in 24:
					var a := k * TAU / 24.0
					heart.append(at + Vector2(pow(sin(a), 3.0) * 1.0, -(0.81 * cos(a) - 0.31 * cos(2.0 * a) - 0.12 * cos(3.0 * a) - 0.06 * cos(4.0 * a))) * r * 0.86)
				draw_colored_polygon(heart, one)
			2:
				var star := PackedVector2Array()
				for k in 10:
					star.append(at + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * r * (1.05 if k % 2 == 0 else 0.46))
				draw_colored_polygon(star, one)
			3:
				draw_line(at + Vector2(0.0, r), at - Vector2(0.0, r * 0.7), one, 1.6)
				for k in 5:
					var up := r * (0.6 - k * 0.38)
					var side := 0.0 if k == 4 else (1.0 if k % 2 == 0 else -1.0)
					draw_colored_polygon(Transform2D(side * 1.0, at + Vector2(side * r * 0.34, up - r * 0.12)) * Ink.egg(Vector2.ZERO, Vector2(r * 0.16, r * 0.34), 10), one)
				draw_circle(at + Vector2(r * 0.5, r * 0.75), r * 0.17, two)
			4:
				draw_colored_polygon(Ink.egg(at + Vector2(0.0, r * 0.36), Vector2(r * 0.58, r * 0.46), 14), one)
				for side: float in [-1.0, 1.0]:
					draw_colored_polygon(Ink.egg(at + Vector2(side * r * 0.26, -r * 0.50), Vector2(r * 0.19, r * 0.27), 10), one)
					draw_colored_polygon(Ink.egg(at + Vector2(side * r * 0.72, -r * 0.12), Vector2(r * 0.18, r * 0.25), 10), one)
			5:
				for k in 5:
					draw_circle(at + Vector2.from_angle(-PI * 0.5 + k * TAU / 5.0) * r * 0.55, r * 0.38, one)
				draw_circle(at, r * 0.30, two)
			6:
				var moon := PackedVector2Array()
				for k in 13:
					moon.append(at + Vector2.from_angle(PI * 0.35 + k * PI * 1.3 / 12.0) * r)
				for k in 9:
					moon.append(at + Vector2(r * 0.42, -r * 0.05) + Vector2.from_angle(PI * 1.52 - k * PI * 1.04 / 8.0) * r * 0.78)
				if Geometry2D.triangulate_polygon(moon).is_empty():
					draw_circle(at, r * 0.8, one)
				else:
					draw_colored_polygon(moon, one)
			7:
				draw_colored_polygon(Ink.egg(at + Vector2(0.0, r * 0.45), Vector2(r * 0.28, r * 0.50), 12), two)
				var cap := PackedVector2Array()
				for k in 13:
					cap.append(at + Vector2(-cos(k * PI / 12.0), -sin(k * PI / 12.0)) * r * 0.95 + Vector2(0.0, r * 0.15))
				draw_colored_polygon(cap, one)
				draw_circle(at + Vector2(-r * 0.36, -r * 0.18), r * 0.15, two)
				draw_circle(at + Vector2(r * 0.26, -r * 0.34), r * 0.18, two)
			_:
				draw_circle(at, r * 0.62, one)

	func _boards() -> void:
		var line: Color = (_look["color"][1] as Color).darkened(0.12)
		var other := _lit("a")
		match int(_look["kind"]):
			0:
				for row in 5:
					var y := row * CUT.y / 5.0
					var cut: float = CUT.x * [0.36, 0.72, 0.20, 0.58, 0.82][row]
					draw_rect(Rect2(0.0 if row % 2 == 0 else cut, y, cut if row % 2 == 0 else CUT.x - cut, CUT.y / 5.0), other)
					draw_line(Vector2(cut, y), Vector2(cut, y + CUT.y / 5.0), line, 1.5)
					if row > 0:
						draw_line(Vector2(0.0, y), Vector2(CUT.x, y), line, 1.5)
			1:
				var cell := CUT / Vector2(4.0, 4.0)
				for k in 16:
					if (k % 4 + k / 4) % 2 == 0:
						draw_rect(Rect2(Vector2(k % 4, k / 4) * cell, cell), other)
			2:
				for k in 9:
					var at := Vector2((k % 3 + 0.5 + 0.25 * (k / 3 % 2)) * CUT.x / 3.3, (k / 3 + 0.5) * CUT.y / 3.0)
					draw_colored_polygon(Ink.egg(at, Vector2(CUT.x / 7.2, CUT.y / 7.4), 9), other if k % 2 == 0 else _lit("color").darkened(0.10))
			_:
				var wide := CUT.x / 4.0
				for k in 4:
					for row in 6:
						var slant := 9.0 if k % 2 == 0 else -9.0
						var y := row * 13.0 - 6.0
						var from := Vector2(k * wide, clampf(y - slant * 0.5 + 4.5, 0.0, CUT.y))
						var to := Vector2((k + 1) * wide, clampf(y + slant * 0.5 + 4.5, 0.0, CUT.y))
						draw_line(from, to, line, 1.5)
					if k > 0:
						draw_line(Vector2(k * wide, 0.0), Vector2(k * wide, CUT.y), line, 1.3)

	func _window() -> void:
		var cloth := _lit("color")
		var deep: Color = _look["color"][1]
		draw_rect(Rect2(12.0, 6.0, CUT.x - 24.0, CUT.y - 16.0), Color("cfe8ea"))
		draw_rect(Rect2(12.0, 6.0, CUT.x - 24.0, CUT.y - 16.0), Color("9b6b47"), false, 4.0)
		draw_line(Vector2(CUT.x * 0.5, 6.0), Vector2(CUT.x * 0.5, CUT.y - 10.0), Color("9b6b47"), 3.0)
		for side: float in [0.0, 1.0]:
			var half := PackedVector2Array()
			for p: Vector2 in [Vector2(0.0, 1.0), Vector2(33.0, 1.0), Vector2(30.0, 14.0), Vector2(22.0, 28.0), Vector2(11.0, 38.0), Vector2(16.0, 50.0), Vector2(18.0, 63.0), Vector2(1.0, 64.0), Vector2(-1.0, 40.0)]:
				half.append(p if side == 0.0 else Vector2(CUT.x - p.x, p.y))
			draw_colored_polygon(half, cloth)
			for fold: Array in [[Vector2(8.0, 3.0), Vector2(5.0, 36.0)], [Vector2(17.0, 3.0), Vector2(7.0, 37.0)], [Vector2(25.0, 3.0), Vector2(10.0, 36.0)], [Vector2(6.0, 42.0), Vector2(6.0, 62.0)], [Vector2(9.0, 42.0), Vector2(12.0, 62.0)]]:
				var from: Vector2 = fold[0]
				var to: Vector2 = fold[1]
				if side == 1.0:
					from.x = CUT.x - from.x
					to.x = CUT.x - to.x
				draw_line(from, to, deep, 1.6, true)
			draw_polyline(half + PackedVector2Array([half[0]]), Style.INK, 1.6, true)
			draw_line(Vector2(-1.0, 39.0) if side == 0.0 else Vector2(CUT.x + 1.0, 39.0), Vector2(12.0, 39.0) if side == 0.0 else Vector2(CUT.x - 12.0, 39.0), _lit("tie"), 4.0)
		draw_line(Vector2(-4.0, 0.0), Vector2(CUT.x + 4.0, 0.0), Color("8a5b3c"), 4.0)
