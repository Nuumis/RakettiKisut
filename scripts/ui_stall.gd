extends Control
## What is behind the things in a window: the stall of the shop itself, with its
## striped awning, boards and rails, or a plain sheet of paper with a name on it.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")

## The awning of each shop is the one it has out in the world (shop.gd).
const AWNINGS := {
	"kiosk": Color("da2c38"), "goods": Color("3d8b68"), "clothes": Color("ee8a8a"), "fishing": Color("6f93b0"), "furniture": Color("8f5f7e"), "night": Color("8f5f7e"),
	"shroom": Color("ef476f"), "mars": Color("8fdcb4"), "jungle": Color("f2d24c"), "piilo": Color("f1b9c0"),
}
const AWNING := 74.0
const WAVE := 24.0

var kind := ""              # one of AWNINGS, or "" for paper
var boards: Array[Rect2] = []
var rails: Array[Rect2] = []


func _init(what: String, big: Vector2) -> void:
	kind = what
	size = big
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var item := get_canvas_item()
	var top := 38.0 if kind != "" else 0.0
	var wall := Vector2(size.x, size.y - top)
	var edge := Ink.outline(wall, 15.0, 11, 1.8)
	Ink.shadow(item, edge, Vector2(4.0, top + 8.0))
	Ink.cut_out(item, edge, Vector2(0.0, top), Style.PAPER, Style.PAPER_DEEP, 26.0)
	Ink.ink(item, edge, Vector2(0.0, top), 3.0, Style.INK, 11)
	for board in boards:
		_board(item, board)
	for rail in rails:
		_rail(item, rail)
	if kind != "":
		_awning(item, AWNINGS[kind])


func _board(item: RID, rect: Rect2) -> void:
	# Its shadow on the wall, two brackets, and the board.
	draw_rect(Rect2(rect.position + Vector2(6.0, rect.size.y), Vector2(rect.size.x - 12.0, 9.0)), Color(Style.SHADOW, 0.14))
	for part: float in [0.09, 0.91]:
		var x := rect.position.x + rect.size.x * part
		var y := rect.end.y - 2.0
		var bracket := Ink.by_hand(PackedVector2Array([Vector2(x - 7.0, y), Vector2(x + 7.0, y), Vector2(x + 5.0, y + 22.0), Vector2(x - 5.0, y + 22.0)]), 0.6, 3)
		Ink.cut_out(item, bracket, Vector2.ZERO, Style.BOARD_SIDE, Style.BOARD_SIDE, 2.0)
		Ink.ink(item, bracket, Vector2.ZERO, 2.0)
	var edge := Ink.outline(rect.size, 5.0, int(rect.position.y) % 17 + 2, 1.2)
	Ink.cut_out(item, edge, rect.position, Style.BOARD, Style.BOARD.darkened(0.18), 7.0)
	for k in 4:
		var from := rect.position + Vector2(rect.size.x * (0.07 + k * 0.24), 6.0 + (k % 2) * 4.0)
		Ink.stroke(item, PackedVector2Array([from, from + Vector2(70.0 + k * 17.0, 1.0)]), 1.6, Color(Style.BOARD_SIDE, 0.7), k)
	Ink.ink(item, edge, rect.position, 2.4)


func _rail(item: RID, rect: Rect2) -> void:
	for x: float in [rect.position.x, rect.end.x]:
		var knob := Ink.by_hand(Ink.egg(Vector2(x, rect.get_center().y), Vector2(10.0, 10.0)), 0.6, 4)
		Ink.cut_out(item, knob, Vector2.ZERO, Pal.GOLD, Pal.GOLD.darkened(0.2), 5.0)
		Ink.ink(item, knob, Vector2.ZERO, 2.2)
	var edge := Ink.outline(rect.size, 4.0, 6, 0.8)
	Ink.cut_out(item, edge, rect.position, Style.BOARD, Style.BOARD_SIDE, 4.0)
	Ink.ink(item, edge, rect.position, 2.2)


## Stripes of cloth that end in round waves.
func _awning(item: RID, color: Color) -> void:
	var many := 2 * int(size.x / 150.0) + 1
	var out := 24.0
	for k in many:
		var a := float(k) / many
		var b := float(k + 1) / many
		var left := lerpf(-out, size.x + out, a)
		var right := lerpf(-out, size.x + out, b)
		var piece := PackedVector2Array([Vector2(lerpf(-4.0, size.x + 4.0, a), 0.0), Vector2(lerpf(-4.0, size.x + 4.0, b), 0.0)])
		for i in 9:
			var turn := PI * i / 8.0
			piece.append(Vector2(lerpf(right, left, (1.0 - cos(turn)) * 0.5), AWNING + sin(turn) * WAVE))
		piece = Ink.by_hand(piece, 1.0, k + 2)
		Ink.shadow(item, piece, Vector2(0.0, 7.0), Color(Style.SHADOW, 0.16))
		var fill := color if k % 2 == 0 else Style.PAGE
		Ink.cut_out(item, piece, Vector2.ZERO, fill, fill.darkened(0.14), 10.0)
		Ink.ink(item, piece, Vector2.ZERO, 2.5, Style.INK, k)


## The front of her own basket, over the things in it.
class Basket extends Control:
	func _init(rect: Rect2) -> void:
		position = rect.position
		size = rect.size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var straw := Color("e2b777")
		var body := Ink.by_hand(PackedVector2Array([Vector2(6.0, 8.0), Vector2(size.x - 6.0, 8.0), Vector2(size.x - 20.0, size.y), Vector2(20.0, size.y)]), 1.2, 8)
		Ink.shadow(item, body, Vector2(2.0, 5.0))
		Ink.cut_out(item, body, Vector2.ZERO, straw, straw.darkened(0.22), 10.0)
		# The weave.
		var step := 34.0
		for row in int((size.y - 14.0) / 11.0):
			for k in int((size.x - 60.0) / step):
				var from := Vector2(32.0 + k * step + (step * 0.5 if row % 2 == 1 else 0.0), 22.0 + row * 11.0)
				Ink.stroke(item, PackedVector2Array([from, from + Vector2(step * 0.36, -1.5), from + Vector2(step * 0.72, 0.0)]), 2.2, Color("a9744c", 0.75), k + row)
		Ink.ink(item, body, Vector2.ZERO, 2.4)
		var rim := Ink.outline(Vector2(size.x, 15.0), 7.0, 9, 1.0)
		Ink.cut_out(item, rim, Vector2.ZERO, straw.lightened(0.15), straw.darkened(0.12), 6.0)
		Ink.ink(item, rim, Vector2.ZERO, 2.3)


## A board with a name on it, nailed up a little aslant.
static func sign(text: String) -> PanelContainer:
	var board := PanelContainer.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", Style.note(7, 30.0, 6.0, Style.PAGE))
	board.add_child(Style.words(text, Style.NAMES + 4, true))
	return board
