extends Control
## The one strip on the screen during a picnic (outing.gd): while the food is set out, a row of pictures of what is
## in the basket; and always, small, what the buttons do. She stays in the world all the time: this is no window.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")

const CELL := 104.0
const SHOWN := 8

## [[id, how many (0: always there)], ...]
var foods: Array = []
var chosen := 0
## [[picture, word], ...]
var buttons: Array = []:
	set(to):
		buttons = to
		queue_redraw()

var _first := 0.0
var _up := 0.0
var _nudge := 0.0
var _here := 0.0
var _shut := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func set_foods(list: Array) -> void:
	foods = list
	chosen = clampi(chosen, 0, maxi(foods.size() - 1, 0))
	queue_redraw()


func step(way: int) -> void:
	if foods.is_empty():
		return
	chosen = posmod(chosen + way, foods.size())
	_up = 0.0
	Sfx.play("blip", -14.0)
	queue_redraw()


## The chosen one hops: it has been taken.
func nudge() -> void:
	_nudge = 1.0


func leave() -> void:
	_shut = true


func _process(delta: float) -> void:
	_here = move_toward(_here, 0.0 if _shut else 1.0, delta / 0.22)
	if _shut and _here <= 0.0:
		queue_free()
		return
	_up = move_toward(_up, 1.0, delta / 0.13)
	_nudge = move_toward(_nudge, 0.0, delta / 0.22)
	var most := maxf(0.0, foods.size() - SHOWN)
	var want := clampf(chosen - SHOWN * 0.5 + 0.5, 0.0, most)
	_first = lerpf(_first, want, 1.0 - exp(-delta * 10.0))
	queue_redraw()


func _draw() -> void:
	var item := get_canvas_item()
	var come := 1.0 - pow(1.0 - _here, 3.0)
	var down := (1.0 - come) * 220.0
	var floor_y := size.y - 18.0 + down
	_draw_buttons(floor_y)
	if foods.is_empty():
		return
	var many := mini(foods.size(), SHOWN)
	var wide := many * CELL + 36.0
	var box := Rect2(size.x * 0.5 - wide * 0.5, floor_y - 186.0, wide, 122.0)
	var edge := Ink.outline(box.size, 16.0, 6, 1.6)
	Ink.shadow(item, edge, box.position + Vector2(3.0, 6.0))
	Ink.cut_out(item, edge, box.position, Style.PAPER, Style.PAPER_DEEP, 16.0)
	Ink.ink(item, edge, box.position, 2.6, Style.INK, 6)
	for i in foods.size():
		var slot := i - _first
		if slot < -0.45 or slot > SHOWN - 0.55:
			continue
		var middle := Vector2(box.position.x + 18.0 + (slot + 0.5) * CELL, box.position.y + 59.0)
		var mine := i == chosen
		var grow := sin(_up * PI * 0.5) + sin(_up * PI) * 0.16 if mine else 0.0
		if mine:
			var card := Rect2(middle - Vector2(47.0, 54.0) - Vector2(0.0, 7.0 * grow), Vector2(94.0, 104.0))
			var cut := Ink.outline(card.size, 14.0, 5, 1.3)
			Ink.cut_out(item, cut, card.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.6), 9.0)
			Ink.ring_round(item, card, 5.5, Style.CHOSEN, 3)
		var s := 76.0 * (1.0 + 0.12 * grow)
		var at := middle - Vector2(0.0, 7.0 * grow + (sin(_nudge * PI) * 20.0 if mine else 0.0))
		Icon.paint(self, foods[i][0], Rect2(at - Vector2.ONE * s * 0.5, Vector2.ONE * s))
		if int(foods[i][1]) > 0:
			var words := "×%d" % foods[i][1]
			var note := Rect2(middle + Vector2(12.0, 22.0), Vector2(36.0, 26.0))
			var bit := Ink.outline(note.size, 6.0, 9, 1.0)
			Ink.cut_out(item, bit, note.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.5), 5.0)
			Ink.ink(item, bit, note.position, 1.7, Style.INK, 9)
			draw_string(Style.font_names(), note.position + Vector2(0.0, 20.0), words, HORIZONTAL_ALIGNMENT_CENTER, note.size.x, 21, Style.INK)
	# There is more on that side.
	for side: float in [-1.0, 1.0]:
		if (side < 0.0 and _first > 0.4) or (side > 0.0 and _first < foods.size() - SHOWN - 0.4):
			var tip := Vector2(size.x * 0.5 + side * (wide * 0.5 + 16.0), box.position.y + 61.0)
			Ink.stroke(item, PackedVector2Array([tip + Vector2(-7.0 * side, -13.0), tip + Vector2(5.0 * side, 0.0), tip + Vector2(-7.0 * side, 13.0)]), 5.0, Style.PAGE, 2)
	# Its name on a slip of paper that hangs over the edge.
	var font := Style.font_names()
	var title: String = Items.ITEMS[foods[chosen][0]]["name"]
	var long := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 34.0
	var slip := Rect2(size.x * 0.5 - long * 0.5, box.position.y - 31.0, long, 42.0)
	var strip := Ink.outline(slip.size, 8.0, 4, 1.2)
	Ink.shadow(item, strip, slip.position + Vector2(2.0, 4.0))
	Ink.cut_out(item, strip, slip.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.4), 8.0)
	Ink.ink(item, strip, slip.position, 2.2, Style.INK, 4)
	draw_string(font, slip.position + Vector2(0.0, 31.0), title, HORIZONTAL_ALIGNMENT_CENTER, long, 30, Style.INK)


func _draw_buttons(floor_y: float) -> void:
	if buttons.is_empty():
		return
	var item := get_canvas_item()
	var font := Style.font_read()
	var wide := 0.0
	var each := []
	for one: Array in buttons:
		var long := font.get_string_size(one[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY).x
		each.append(long)
		wide += 40.0 + 8.0 + long + 26.0
	wide -= 26.0
	var box := Rect2(size.x * 0.5 - wide * 0.5 - 20.0, floor_y - 54.0, wide + 40.0, 54.0)
	var edge := Ink.outline(box.size, 8.0, 4, 1.4)
	Ink.shadow(item, edge, box.position + Vector2(2.0, 4.0))
	Ink.cut_out(item, edge, box.position, Style.PAPER, Style.PAPER_DEEP, 10.0)
	Ink.ink(item, edge, box.position, 2.2, Style.INK, 4)
	var x := box.position.x + 20.0
	for k in buttons.size():
		Icon.paint(self, buttons[k][0], Rect2(Vector2(x, box.position.y + 7.0), Vector2.ONE * 40.0))
		draw_string(font, Vector2(x + 48.0, box.position.y + 36.0), buttons[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY, Style.INK)
		x += 74.0 + float(each[k])
