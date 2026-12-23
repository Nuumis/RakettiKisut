extends Control
## One paper note from the notice board (village/notices.gd): a drawing, a few words, and the face of the cat who wrote it.
## □ turns to the next note, ○ puts it back.
##
## `info`: "notes": [[drawing, colour of the writer, words], ...], "first": which one is on top.
##
## The drawings are made here with ink and scissors (ui_ink.gd), on a field 340 wide and 200 high.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Block := preload("res://scripts/ui_button.gd")
const Face := preload("res://scripts/ui_cat_face.gd")

const BIG := Vector2(470.0, 400.0)
const PAPERS := [Color("fffbe6"), Color("fdeec2"), Color("fbe3d3"), Color("e6f0d2"), Color("dfeceb")]

var hud: Node
var info := {}

var _at := 0
var _sheet: Sheet
var _under: Sheet
var _words: Label


func _ready() -> void:
	theme = Style.theme()
	_at = int(info.get("first", 0))
	var middle := Control.new()
	middle.set_anchors_preset(Control.PRESET_CENTER)
	add_child(middle)
	_under = Sheet.new()
	_sheet = Sheet.new()
	for sheet: Sheet in [_under, _sheet]:
		sheet.size = BIG
		sheet.position = Vector2(-BIG.x * 0.5, -BIG.y * 0.5 - 34.0)
		sheet.pivot_offset = Vector2(BIG.x * 0.5, 20.0)
		middle.add_child(sheet)
	_words = Style.words("", 30)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.position = Vector2(40.0, 262.0)
	_words.size = Vector2(BIG.x - 80.0, 112.0)
	_sheet.add_child(_words)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(-220.0, BIG.y * 0.5 - 14.0)
	row.size = Vector2(440.0, 56.0)
	middle.add_child(row)
	var next := Block.new("Seuraava", "ps_square", "press", 34.0)
	var shut := Block.new("Sulje", "ps_circle", "quiet", 34.0)
	next.pressed.connect(_next)
	shut.pressed.connect(func() -> void: hud.close_window())
	shut.focus_mode = Control.FOCUS_NONE
	row.add_child(next)
	row.add_child(shut)
	next.focus_neighbor_top = next.get_path()
	next.grab_focus()
	_show()


func _show() -> void:
	var notes: Array = info["notes"]
	for k in 2:
		var sheet: Sheet = [_sheet, _under][k]
		var i := (_at + k) % notes.size()
		sheet.what = notes[i][0]
		sheet.fur = Color(String(notes[i][1]))
		sheet.paper = PAPERS[i % PAPERS.size()]
		sheet.rotation_degrees = [-1.6, 1.4, -0.8, 2.0][i % 4]
		sheet.number = i + 2
		sheet.queue_redraw()
	_under.rotation_degrees += 3.4
	_words.text = notes[_at][2]
	Game.extra["notes"] = (_at + 1) % notes.size()


func _next() -> void:
	_at = (_at + 1) % (info["notes"] as Array).size()
	Sfx.play("open", -6.0, 1.15)
	_show()
	Style.come(_sheet, 0.94)


## L1 and R1 turn them as well.
func turn(step: int) -> void:
	_at = posmod(_at + step - (1 if step > 0 else 0), (info["notes"] as Array).size())
	if step > 0:
		_next()
	else:
		_show()


## The note itself.
class Sheet extends Control:
	var what := ""
	var fur := Color.WHITE
	var paper := Color.WHITE
	var number := 1

	const LINE := Color("43291f")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 9.0, number, 2.2)
		Ink.shadow(item, edge, Vector2(5.0, 9.0))
		Ink.cut_out(item, edge, Vector2.ZERO, paper, paper.darkened(0.1), 26.0)
		Ink.ink(item, edge, Vector2.ZERO, 3.0, LINE, number)
		draw_set_transform(Vector2(65.0, 48.0))
		if what != "":
			call("_" + what)
		draw_set_transform(Vector2.ZERO)
		Face.draw(self, Vector2(size.x - 46.0, size.y - 34.0), 21.0, {"fur": fur, "face": fur.lightened(0.45), "mark": fur.darkened(0.25)}, "glad" if number % 2 == 0 else "")
		# The pin.
		draw_circle(Vector2(size.x * 0.5 + 3.0, 24.0), 12.0, Color(0.19, 0.1, 0.09, 0.26))
		_blob(Vector2(size.x * 0.5, 19.0), Vector2(12.0, 12.0), Pal.RED[0], 3.0)
		draw_circle(Vector2(size.x * 0.5 - 4.0, 15.0), 3.4, Color("ee8a8a"))

	# ---- the tools of the drawings

	func _p(list: Array) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in range(0, list.size(), 2):
			points.append(Vector2(list[i], list[i + 1]))
		return points

	## A shape of paint with an ink line round it.
	func _cut(list: Array, color: Color, line := 2.6, much := 1.2) -> void:
		var edge := Ink.by_hand(_p(list), much, number + list.size())
		draw_colored_polygon(edge, color)
		Ink.ink(get_canvas_item(), edge, Vector2.ZERO, line, LINE, number)

	func _blob(at: Vector2, half: Vector2, color: Color, line := 2.6) -> void:
		var edge := Ink.egg(at, half, 24)
		draw_colored_polygon(edge, color)
		if line > 0.0:
			Ink.ink(get_canvas_item(), edge, Vector2.ZERO, line, LINE, number)

	func _pen(list: Array, wide := 3.0, color := LINE) -> void:
		Ink.stroke(get_canvas_item(), _p(list), wide, color, number)

	func _icon(kind: String, at: Vector2, side: float) -> void:
		Icon.paint(self, kind, Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side))

	## A piece of ground, so that things do not float.
	func _ground(color := Pal.GRASS[0]) -> void:
		var edge := PackedVector2Array([Vector2(0.0, 176.0)])
		for i in 13:
			edge.append(Vector2(6.0 + i * 27.0, 168.0 - 9.0 * sin(i / 12.0 * PI) + 1.6 * sin(i * 2.1)))
		edge.append(Vector2(338.0, 177.0))
		edge.append(Vector2(300.0, 194.0))
		edge.append(Vector2(40.0, 195.0))
		draw_colored_polygon(edge, color)

	func _heart(at: Vector2, big: float, color: Color) -> void:
		var edge := PackedVector2Array()
		for i in 22:
			var t := TAU * i / 22.0
			edge.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * big / 16.0)
		draw_colored_polygon(edge, color)
		Ink.ink(get_canvas_item(), edge, Vector2.ZERO, 2.2, LINE, number)

	func _star(at: Vector2, big: float, color: Color) -> void:
		var edge := PackedVector2Array()
		for i in 10:
			edge.append(at + Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * big * (1.0 if i % 2 == 0 else 0.46))
		draw_colored_polygon(edge, color)
		Ink.ink(get_canvas_item(), edge, Vector2.ZERO, 2.0, LINE, number)

	# ---- the drawings

	func _mill() -> void:
		_ground()
		_cut([72, 170, 84, 82, 146, 82, 160, 170], Color("f4f0dc"))
		_cut([74, 84, 115, 36, 156, 84], Pal.RED[0])
		_cut([102, 170, 103, 136, 115, 126, 127, 136, 128, 170], Pal.WOOD[0])
		var hub := Vector2(115.0, 74.0)
		for i in 4:
			var way := Vector2.from_angle(0.5 + PI * 0.5 * i)
			var side := way.orthogonal() * 13.0
			var a := hub + way * 14.0
			var b := hub + way * 64.0
			_cut([a.x, a.y, a.x + side.x, a.y + side.y, b.x + side.x, b.y + side.y, b.x, b.y], Color("fffbe6"), 2.4)
			_pen([hub.x, hub.y, b.x, b.y], 4.0, Pal.WOOD[1])
		_blob(hub, Vector2(7.0, 7.0), Pal.YELLOW[0])
		_cut([194, 150, 198, 122, 220, 108, 262, 106, 290, 118, 298, 148, 280, 158, 210, 159], Color("d99a55"), 3.0, 2.0)
		for x: float in [218.0, 242.0, 266.0]:
			_pen([x, 118, x + 12, 126, x + 14, 140], 6.0, Color("f2cf90"))
		for x: float in [226.0, 248.0, 270.0]:
			_pen([x, 82, x + 6, 72, x - 2, 62, x + 4, 50], 3.0, Color(0.26, 0.16, 0.12, 0.45))

	func _pike() -> void:
		for i in 3:
			var y := 150.0 + i * 16.0
			_pen([20 + i * 14, y, 70 + i * 14, y - 7, 120 + i * 14, y, 170 + i * 14, y - 7, 220 + i * 14, y, 270 + i * 14, y - 7], 5.0, Pal.WATER[0].lightened(0.12 * i))
		_icon("pike", Vector2(158.0, 76.0), 200.0)
		_cut([286, 146, 330, 146, 322, 160, 294, 160], Pal.RED[0])
		Face.draw(self, Vector2(308.0, 130.0), 13.0, {"fur": Pal.GINGER[0], "face": Pal.CREAM[0], "mark": Pal.GINGER[1]})
		_pen([306, 104, 306, 90], 4.0, Pal.RED[0])
		_blob(Vector2(306.0, 83.0), Vector2(2.4, 2.4), Pal.RED[0], 0.0)

	func _bell() -> void:
		_ground()
		_cut([134, 170, 142, 74, 198, 74, 208, 170], Color("f0e3bb"))
		_cut([126, 76, 214, 76, 214, 66, 126, 66], Pal.WOOD[0])
		for x: float in [138.0, 202.0]:
			_pen([x, 66, x, 40], 5.0, Pal.WOOD[1])
		_cut([122, 42, 170, 0, 218, 42], Color("3f8fa0"))
		_cut([157, 60, 162, 44, 178, 44, 184, 60], Pal.YELLOW[0])
		_blob(Vector2(170.0, 108.0), Vector2(17.0, 17.0), Color("fffbe6"))
		_pen([170, 108, 170, 96], 3.0)
		_pen([170, 108, 179, 112], 3.0)
		for s: float in [-1.0, 1.0]:
			for i in 2:
				var r := 66.0 + i * 22.0
				_pen([170 + s * r, 34, 170 + s * (r + 7), 48, 170 + s * r, 62], 4.0, Pal.RED[0])
		for bird: Vector2 in [Vector2(36.0, 40.0), Vector2(62.0, 86.0), Vector2(300.0, 78.0), Vector2(286.0, 28.0)]:
			_pen([bird.x - 13, bird.y - 5, bird.x - 5, bird.y - 8, bird.x, bird.y, bird.x + 6, bird.y - 8, bird.x + 14, bird.y - 4], 3.2)

	func _wish() -> void:
		_ground(Color("dcc893"))
		_cut([84, 142, 256, 142, 244, 180, 96, 180], Color("d8d2b0"))
		_blob(Vector2(170.0, 142.0), Vector2(88.0, 14.0), Color("7cc5b2"))
		_cut([156, 142, 160, 100, 180, 100, 184, 142], Color("d8d2b0"))
		_blob(Vector2(170.0, 100.0), Vector2(40.0, 9.0), Color("d8d2b0"))
		for s: float in [-1.0, 1.0]:
			_pen([170, 92, 170 + s * 14, 66, 170 + s * 32, 76, 170 + s * 40, 98], 4.0, Color("6cb3c4"))
			_pen([170 + s * 36, 104, 170 + s * 50, 118, 170 + s * 56, 138], 4.0, Color("6cb3c4"))
		_icon("coin", Vector2(286.0, 52.0), 60.0)
		_pen([258, 40, 238, 34, 222, 42], 3.0, Color(0.26, 0.16, 0.12, 0.45))
		_star(Vector2(52.0, 60.0), 16.0, Pal.YELLOW[0])
		_star(Vector2(86.0, 28.0), 11.0, Pal.YELLOW[0])
		_star(Vector2(36.0, 112.0), 9.0, Pal.YELLOW[0])

	func _slide() -> void:
		_ground()
		for x: float in [92.0, 126.0]:
			_pen([x, 170, x, 50], 6.0, Pal.WOOD[1])
		for i in 5:
			_pen([92, 154 - i * 21, 126, 154 - i * 21], 5.0, Pal.WOOD[0])
		_cut([82, 54, 109, 20, 138, 54], Pal.LEAF[0])
		_cut([124, 70, 142, 64, 196, 128, 236, 154, 280, 156, 280, 170, 230, 170, 184, 144], Pal.YELLOW[0])
		Face.draw(self, Vector2(196.0, 102.0), 21.0, {"fur": Pal.GINGER[0], "face": Pal.CREAM[0], "mark": Pal.GINGER[1]}, "glad")
		for i in 3:
			_pen([150 + i * 9, 44 - i * 8, 172 + i * 9, 66 - i * 8], 3.0, Color(0.26, 0.16, 0.12, 0.4))

	func _train() -> void:
		_ground()
		_pen([4, 172, 90, 165, 180, 163, 260, 166, 336, 173], 5.0, Pal.WOOD[1])
		_cut([22, 104, 116, 104, 112, 148, 28, 148], Pal.YELLOW[0])
		Face.draw(self, Vector2(50.0, 90.0), 17.0, {"fur": Pal.GREY[0], "face": Pal.WHITE[0], "mark": Pal.GREY[1]})
		Face.draw(self, Vector2(90.0, 92.0), 15.0, {"fur": Pal.GINGER[0], "face": Pal.CREAM[0], "mark": Pal.GINGER[1]}, "glad")
		_pen([114, 140, 134, 140], 5.0)
		_cut([132, 78, 190, 78, 190, 148, 132, 148], Pal.RED[0])
		_cut([124, 78, 198, 78, 190, 64, 132, 64], Pal.LEAF[0])
		_cut([144, 88, 178, 88, 178, 112, 144, 112], Color("cfe6e2"))
		_cut([190, 104, 284, 104, 290, 126, 284, 148, 190, 148], Pal.RED[0])
		_cut([248, 104, 252, 74, 244, 66, 278, 66, 270, 74, 272, 104], Pal.NIGHT[0])
		for wheel: Vector3 in [Vector3(46.0, 152.0, 12.0), Vector3(94.0, 152.0, 12.0), Vector3(156.0, 148.0, 18.0), Vector3(214.0, 152.0, 13.0), Vector3(256.0, 152.0, 13.0)]:
			_blob(Vector2(wheel.x, wheel.y), Vector2(wheel.z, wheel.z), Color("5a5f6b"))
			_blob(Vector2(wheel.x, wheel.y), Vector2(4.0, 4.0), Pal.YELLOW[0], 0.0)
		for puff: Vector3 in [Vector3(254.0, 44.0, 13.0), Vector3(232.0, 24.0, 17.0), Vector3(198.0, 12.0, 21.0)]:
			_blob(Vector2(puff.x, puff.y), Vector2(puff.z, puff.z * 0.85), Color("fffef2"))

	func _fire() -> void:
		_ground()
		_cut([176, 150, 160, 118, 176, 92, 182, 66, 202, 92, 214, 122, 202, 150], Pal.GINGER[0])
		_cut([182, 150, 177, 128, 189, 106, 200, 130, 195, 150], Pal.YELLOW[0], 0.6)
		for log: Array in [[144, 160, 232, 148], [146, 146, 230, 162]]:
			_pen(log, 14.0, LINE)
			_pen(log, 9.0, Pal.WOOD[0])
		_pen([40, 164, 150, 92], 5.0, Pal.WOOD[1])
		_cut([134, 96, 142, 84, 182, 62, 192, 66, 188, 78, 148, 102, 138, 104], Color("b5523c"))
		for i in 3:
			_pen([146 + i * 13, 90 - i * 7, 151 + i * 13, 96 - i * 7], 3.0, Color("7a3024"))
		Face.draw(self, Vector2(52.0, 124.0), 27.0, {"fur": Pal.GREY[0], "face": Pal.WHITE[0], "mark": Pal.GREY[1]}, "glad")
		_star(Vector2(284.0, 34.0), 11.0, Pal.YELLOW[0])
		_star(Vector2(314.0, 70.0), 8.0, Pal.YELLOW[0])
		_star(Vector2(250.0, 18.0), 7.0, Pal.YELLOW[0])

	func _cake() -> void:
		_pen([60, 176, 280, 176], 5.0, Pal.WOOD[1])
		_blob(Vector2(170.0, 160.0), Vector2(86.0, 13.0), Color("fffef2"))
		_cut([104, 152, 104, 84, 126, 72, 214, 72, 236, 84, 236, 152, 216, 162, 124, 162], Color("f3d9a4"), 3.0)
		_cut([104, 128, 170, 138, 236, 128, 236, 112, 170, 122, 104, 112], Pal.ROSE[0], 2.2)
		_cut([102, 84, 126, 70, 214, 70, 238, 84, 237, 104, 220, 96, 204, 110, 186, 97, 168, 112, 150, 97, 134, 109, 118, 97, 103, 103], Color("fffbe6"), 3.0)
		for x: float in [132.0, 170.0, 208.0]:
			_cut([x - 13, 56, x - 5, 48, x + 6, 48, x + 13, 57, x + 7, 72, x, 79, x - 8, 71], Pal.RED[0], 2.6)
			_cut([x - 10, 52, x, 42, x + 10, 52, x, 56], Pal.LEAF[0], 2.0)
			for d: Vector2 in [Vector2(-5, 61), Vector2(4, 60), Vector2(0, 69)]:
				_blob(Vector2(x, 0.0) + d, Vector2(1.5, 2.0), Color("fdf0c8"), 0.0)
		_heart(Vector2(56.0, 56.0), 18.0, Pal.RED[0])
		_heart(Vector2(286.0, 44.0), 15.0, Pal.ROSE[0])
		_heart(Vector2(300.0, 104.0), 10.0, Pal.RED[0])

	func _door() -> void:
		_ground()
		_cut([114, 172, 114, 66, 130, 34, 170, 18, 210, 34, 226, 66, 226, 172], Color("d2cba6"))
		_cut([126, 172, 126, 70, 140, 44, 170, 30, 200, 44, 214, 70, 214, 172], Pal.LEAF[0])
		for x: float in [148.0, 170.0, 192.0]:
			_pen([x, 60, x, 168], 2.0, Pal.LEAF[1])
		_blob(Vector2(170.0, 72.0), Vector2(17.0, 17.0), Color("ffe9a6"))
		_blob(Vector2(202.0, 122.0), Vector2(5.0, 5.0), Pal.YELLOW[0])
		for s: float in [-1.0, 1.0]:
			for i in 2:
				_pen([170 + s * (76 + i * 20), 96 - i * 6, 170 + s * (84 + i * 20), 110, 170 + s * (76 + i * 20), 124 + i * 6], 4.0, Pal.RED[0])
		_icon("paw", Vector2(300.0, 160.0), 30.0)
		_icon("paw", Vector2(268.0, 176.0), 30.0)

	func _flowers() -> void:
		_ground()
		var heads := [Vector2(48.0, 98.0), Vector2(98.0, 62.0), Vector2(150.0, 96.0), Vector2(204.0, 52.0), Vector2(250.0, 92.0), Vector2(298.0, 66.0)]
		var colors := [Pal.ROSE[0], Pal.YELLOW[0], Pal.RED[0], Color("fffbe6"), Pal.PLUM[0].lightened(0.2), Pal.ROSE[0]]
		for i in heads.size():
			var at: Vector2 = heads[i]
			_pen([at.x + 7, 172, at.x - 3, 130, at.x, at.y], 5.0, Pal.LEAF[0])
			_cut([at.x + 2, 152, at.x + 22, 132, at.x + 27, 142], Pal.LEAF[0], 2.0)
			for k in 6:
				_blob(at + Vector2.from_angle(TAU * k / 6.0 + i) * 15.0, Vector2(10.5, 10.5), colors[i], 2.2)
			_blob(at, Vector2(9.0, 9.0), Pal.WOOD[0] if i % 2 == 1 else Pal.YELLOW[0], 2.2)
		for b: Vector2 in [Vector2(150.0, 28.0), Vector2(264.0, 22.0)]:
			for s: float in [-1.0, 1.0]:
				_blob(b + Vector2(9.0 * s, -5.0), Vector2(9.0, 10.0), Pal.DENIM[0], 2.0)
				_blob(b + Vector2(7.0 * s, 7.0), Vector2(6.0, 7.0), Pal.DENIM[0], 2.0)
			_pen([b.x, b.y - 10, b.x, b.y + 11], 4.0)

	func _sock() -> void:
		_pen([10, 34, 90, 46, 170, 50, 250, 46, 330, 32], 3.4, Pal.WOOD[1])
		_cut([132, 52, 188, 52, 188, 118, 232, 140, 238, 164, 218, 176, 180, 174, 136, 142], Pal.RED[0], 3.0)
		_cut([128, 50, 192, 50, 192, 72, 128, 72], Color("fffbe6"), 3.0)
		for i in 2:
			_pen([134, 90 + i * 22, 186, 90 + i * 22], 7.0, Color("fffbe6"))
		_cut([146, 40, 154, 40, 154, 62, 146, 62], Pal.WOOD[0], 2.0)
		_cut([172, 40, 180, 40, 180, 62, 172, 62], Pal.WOOD[0], 2.0)
		for x: float in [46.0, 292.0]:
			var mark := Style.font_names()
			draw_string(mark, Vector2(x - 16.0, 142.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 74, Pal.RED[0])

	func _moon() -> void:
		var sky := Ink.outline(Vector2(330.0, 192.0), 24.0, 5, 3.0)
		Ink.cut_out(get_canvas_item(), sky, Vector2(5.0, 0.0), Color("4d4a85"), Color("34325f"), 26.0)
		_blob(Vector2(264.0, 48.0), Vector2(26.0, 26.0), Color("fdf0c8"), 0.0)
		_blob(Vector2(276.0, 42.0), Vector2(22.0, 22.0), Color("4d4a85"), 0.0)
		_star(Vector2(200.0, 34.0), 8.0, Pal.YELLOW[0])
		_star(Vector2(48.0, 34.0), 9.0, Pal.YELLOW[0])
		_cut([12, 184, 14, 152, 90, 144, 170, 148, 250, 144, 326, 152, 328, 184], Color("3f6f5f"), 0.6)
		for house: Vector3 in [Vector3(60.0, 150.0, 1.0), Vector3(228.0, 150.0, 1.15)]:
			var x := house.x
			var y := house.y
			var k := house.z
			_cut([x - 32 * k, y, x - 32 * k, y - 38 * k, x + 32 * k, y - 38 * k, x + 32 * k, y], Color("8f7f9a"))
			_cut([x - 42 * k, y - 36 * k, x, y - 78 * k, x + 42 * k, y - 36 * k], Color("6d3e58"))
			_cut([x - 10 * k, y - 12 * k, x - 10 * k, y - 32 * k, x + 10 * k, y - 32 * k, x + 10 * k, y - 12 * k], Color("ffdf87"), 2.2)
		_pen([10, 66, 80, 84, 146, 88, 212, 82, 326, 62], 2.6)
		for l: Vector2 in [Vector2(40.0, 88.0), Vector2(112.0, 98.0), Vector2(166.0, 99.0), Vector2(296.0, 84.0)]:
			_blob(l, Vector2(17.0, 19.0), Color(1.0, 0.85, 0.5, 0.28), 0.0)
			_blob(l, Vector2(10.0, 12.0), [Pal.RED[0], Color("ffdf87"), Pal.GINGER[0], Color("ffdf87")][int(l.x) % 4], 2.2)
