extends RefCounted
## (kalastus) A small painted cat's face for notes and strips of paper: who has ordered fish,
## and who is in the lead in a contest.
##
##     Face.draw(self, Vector2(40, 40), 30.0, {"fur": Color, "face": Color, "mark": Color, "glasses": true})
##
## `big` is half of how wide the head is. `mood`: "glad" (eyes shut), or "" (looks at you).
##
## A face is some thirty strokes; where it is seen all the time, let it be painted once:
##
##     add_child(Face.Picture.new({"fur": ...}, 64.0))        (one thing to draw, 64 wide)

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")


static func draw(on: CanvasItem, at: Vector2, big: float, who: Dictionary, mood := "") -> void:
	var item := on.get_canvas_item()
	var fur: Color = who["fur"]
	var line := maxf(1.6, big * 0.075)
	for side: float in [-1.0, 1.0]:
		var ear := Ink.by_hand(PackedVector2Array([at + Vector2(0.86 * side, -0.2) * big, at + Vector2(0.9 * side, -1.02) * big, at + Vector2(0.74 * side, -1.1) * big, at + Vector2(0.18 * side, -0.66) * big]), big * 0.02, 3 if side < 0.0 else 4)
		on.draw_colored_polygon(ear, fur.darkened(0.06))
		Ink.ink(item, ear, Vector2.ZERO, line)
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.74 * side, -0.44) * big, at + Vector2(0.78 * side, -0.88) * big, at + Vector2(0.4 * side, -0.62) * big]), Pal.PINK[0])
	var head := Ink.egg(at, Vector2(1.0, 0.84) * big, 26)
	on.draw_colored_polygon(head, fur)
	# Three marks on the forehead.
	for x: float in [-0.26, 0.0, 0.26]:
		on.draw_polyline(PackedVector2Array([at + Vector2(x, -0.8 + absf(x) * 0.25) * big, at + Vector2(x * 0.85, -0.46 + absf(x) * 0.3) * big]), who.get("mark", fur.darkened(0.2)), big * 0.13, true)
	# The cheeks and the chin.
	var face: Color = who["face"]
	on.draw_colored_polygon(Ink.egg(at + Vector2(0.0, 0.4) * big, Vector2(0.5, 0.36) * big), face)
	for side: float in [-1.0, 1.0]:
		on.draw_colored_polygon(Ink.egg(at + Vector2(0.22 * side, 0.3) * big, Vector2(0.3, 0.25) * big), face)
		on.draw_circle(at + Vector2(0.62 * side, 0.3) * big, big * 0.13, Color(Pal.ROSE[0], 0.55), true, -1.0, true)
	Ink.ink(item, head, Vector2.ZERO, line)
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector2(0.42 * side, -0.08) * big
		if mood == "glad":
			var arch := PackedVector2Array()
			for k in 7:
				var a := PI + k * PI / 6.0
				arch.append(eye + Vector2(cos(a) * 0.16, sin(a) * 0.16 + 0.06) * big)
			on.draw_polyline(arch, Style.INK, big * 0.085, true)
		else:
			on.draw_colored_polygon(Ink.egg(eye, Vector2(0.115, 0.16) * big, 14), Style.INK)
			on.draw_circle(eye + Vector2(0.035, -0.06) * big, big * 0.045, Style.PAGE, true, -1.0, true)
		if who.get("glasses", false):
			on.draw_arc(eye, big * 0.27, 0.0, TAU, 24, Style.INK, big * 0.07, true)
		for k in 2:
			var from := at + Vector2(0.58 * side, 0.22 + 0.15 * k) * big
			on.draw_line(from, from + Vector2(0.52 * side, -0.06 + 0.16 * k) * big, Color(Style.INK, 0.75), maxf(1.2, big * 0.04), true)
	if who.get("glasses", false):
		on.draw_line(at + Vector2(-0.16, -0.1) * big, at + Vector2(0.16, -0.1) * big, Style.INK, big * 0.07, true)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.11, 0.12) * big, at + Vector2(0.11, 0.12) * big, at + Vector2(0.0, 0.24) * big]), Pal.ROSE[1])
	for side: float in [-1.0, 1.0]:
		var smile := PackedVector2Array()
		for k in 6:
			var a := k * PI / 5.0
			smile.append(at + Vector2((0.13 - 0.13 * cos(a)) * side, 0.24 + 0.13 * sin(a)) * big)
		on.draw_polyline(smile, Style.INK, maxf(1.3, big * 0.06), true)


## The same face as a picture that is painted only once.
class Picture extends TextureRect:
	var _view: SubViewport

	func _init(who: Dictionary, wide: float, mood := "") -> void:
		size = Vector2(wide, wide)
		custom_minimum_size = size
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view = SubViewport.new()
		_view.size = Vector2i(128, 128)
		_view.transparent_bg = true
		_view.disable_3d = true
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var paper := Control.new()
		paper.size = Vector2(128.0, 128.0)
		paper.draw.connect(func() -> void: draw_on(paper, who, mood))
		_view.add_child(paper)
		add_child(_view)

	func _ready() -> void:
		texture = _view.get_texture()

	static func draw_on(paper: Control, who: Dictionary, mood: String) -> void:
		load("res://scripts/ui_cat_face.gd").draw(paper, Vector2(64.0, 70.0), 52.0, who, mood)
