extends "res://scripts/ui_shelves.gd"
## A page with a few pictures to choose from: a tale, the answer to a riddle, a ribbon. (open_page() in hud.gd)
##
##   Game.page_requested.emit("res://scripts/woods/choose.gd", {
##       "sign": "Arvoitus",  "ask": "Mikä ...?",          the question is written on a paper above the pictures (or nothing)
##       "list": [["apple", "Omena"], ...],                pictures and what they are called; a Color instead of a picture is a ribbon
##       "does": "Tämä!",  "done": func(which: int) -> bool })      true: the page closes. False: that one was wrong, it turns pale

const CELL := Vector2(196.0, 176.0)

var info := {}
var _bows: Array = []


func _ready() -> void:
	var list: Array = info["list"]
	var ask: String = info.get("ask", "")
	var above := 150.0 if ask != "" else 24.0
	var cell := CELL if list.size() <= 3 else Vector2(128.0, 140.0)
	var big := Vector2(maxf(float(info.get("wide", 700.0)), cell.x * list.size() + 90.0), above + cell.y + 176.0)
	_make_frame(big, 0.0)
	var stall := Stall.new("", big)
	stall.boards.append(Rect2(34.0, above + cell.y + 8.0, big.x - 68.0, 17.0))
	_frame.add_child(stall)
	_hang_sign(info.get("sign", ""), -22.0)
	if ask != "":
		var paper := PanelContainer.new()
		paper.add_theme_stylebox_override("panel", Style.note(5, 26.0, 8.0, Style.PAGE))
		paper.position = Vector2(56.0, 44.0)
		paper.size = Vector2(big.x - 112.0, 104.0)
		paper.rotation_degrees = -0.5
		var words := Style.words(ask, Style.BODY + 3)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		paper.add_child(words)
		_frame.add_child(paper)
	var shelf := _add_shelf(Shelf.new(list.size(), 1, cell, 14.0), Vector2((big.x - cell.x * list.size()) * 0.5 - Shelf.ROOM, above + 4.0))
	_build_words(big, big.y - 126.0)
	var all: Array[Tile] = []
	for i in list.size():
		var what: Variant = list[i][0]
		var tile := Tile.new("" if what is Color else String(what), cell)
		if what is Color:
			var bow := Bow.new(what)
			bow.set_anchors_preset(Control.PRESET_FULL_RECT)
			bow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(bow)
		tile.title = list[i][1]
		tile.does = info.get("does", "Valitse")
		tile.pressed.connect(_take.bind(i))
		all.append(tile)
		tiles.append(tile)
	shelf.fill(all)
	_choose(list.size() / 2)


func _take(which: int) -> void:
	var tile := tiles[which]
	if tile.modulate.a < 0.9:
		return
	var done: Callable = info["done"]
	if done.call(which):
		return
	# Not that one. It shakes its head and turns pale; the others are still there.
	tile.does = ""
	_show_words(tile)
	tile.pivot_offset = tile.size * 0.5
	var no := create_tween()
	for turn: float in [6.0, -6.0, 4.0, -4.0, 0.0]:
		no.tween_property(tile, "rotation_degrees", turn, 0.07)
	no.tween_property(tile, "modulate:a", 0.35, 0.25)


## A ribbon tied in a bow.
class Bow extends Control:
	var _color: Color

	func _init(color: Color) -> void:
		_color = color

	func _draw() -> void:
		var c := size * 0.5 - Vector2(0.0, 6.0)
		var s := minf(size.x, size.y) / 150.0
		var item := get_canvas_item()
		var deep := _color.darkened(0.28)
		for side: float in [-1.0, 1.0]:
			var tail := PackedVector2Array([Vector2(2, 4), Vector2(16, 0), Vector2(36, 44), Vector2(24, 42), Vector2(18, 54)])
			var loop := PackedVector2Array([Vector2(3, 0), Vector2(22, -22), Vector2(44, -26), Vector2(52, -8), Vector2(44, 14), Vector2(22, 12)])
			for part: PackedVector2Array in [tail, loop]:
				for i in part.size():
					part[i] = Vector2(part[i].x * side, part[i].y) * s
				if side < 0.0:
					part.reverse()
				Ink.cut_out(item, part, c, _color, deep, 8.0)
				Ink.ink(item, part, c, 2.6, Style.INK, 3)
		var knot := Ink.egg(Vector2.ZERO, Vector2(11.0, 12.0) * s)
		Ink.cut_out(item, knot, c, _color, deep, 6.0)
		Ink.ink(item, knot, c, 2.6, Style.INK, 4)
