extends Control
## Bottom left: what she carries. Most of the time only the chosen thing is there,
## on a small tag with the button that uses it. When she changes it (L1 and R1) or
## gets something new, the tag unrolls for a while and shows what is beside it.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")

const CELL := 66.0
const HIGH := 78.0
const SHOWN := 7      # things on the paper at once, the chosen one in the middle
const ENDS := 46.0    # room for L1 and R1
const STAYS := 4.0    # seconds it stays open

var _things: Array = []
var _counts: Array = []
var _chosen := 0
var _slide := 0.0
var _open := 0.0
var _left := 0.0
var _pop := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 24.0
	offset_right = 700.0
	offset_top = -24.0 - HIGH
	offset_bottom = -24.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## What she carries now and which of it is chosen.
func show_things(list: Array, chosen: String) -> void:
	var counts := list.map(func(id: String) -> int: return 0 if Items.ITEMS[id].get("tool", false) else Game.count(id))
	var number := maxi(0, list.find(chosen))
	if list == _things and counts == _counts and number == _chosen:
		return
	if not _things.is_empty():
		if list != _things or number != _chosen:
			_left = STAYS
		else:
			_pop = 1.0  # one more or one less of the same
		if list == _things:
			var by := posmod(number - _chosen, list.size())
			_slide += by - list.size() if by > list.size() / 2.0 else by
	_things = list.duplicate()
	_counts = counts
	_chosen = number
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	var was := [_open, _slide, _pop]
	_open = move_toward(_open, 1.0 if _left > 0.0 else 0.0, delta / (Style.COME if _left > 0.0 else Style.GO * 1.4))
	_slide = lerpf(_slide, 0.0, 1.0 - exp(-16.0 * delta))
	if absf(_slide) < 0.01:
		_slide = 0.0
	_pop = move_toward(_pop, 0.0, delta / 0.22)
	if was != [_open, _slide, _pop]:
		queue_redraw()
	if _left == 0.0 and _open == 0.0 and _slide == 0.0 and _pop == 0.0:
		set_process(false)


## How wide it is when it is open all the way.
func _whole() -> float:
	return mini(_things.size(), SHOWN) * CELL + ENDS * 2.0 + 12.0


## The place it takes on the screen now.
func taken() -> Rect2:
	if _things.is_empty():
		return Rect2()
	return Rect2(global_position - Vector2(0.0, 46.0 * _open), Vector2(lerpf(HIGH + 6.0, _whole(), _open), HIGH + 46.0 * _open))


## What △ does with the chosen thing.
static func verb(id: String) -> String:
	var item: Dictionary = Items.ITEMS[id]
	if not item.get("tool", false) and not item.get("gadget", false):
		return "juo" if item.get("drink", false) else "syö"
	if item.has("wear"):
		return "pois selästä" if Game.is_wearing(id) else "selkään"
	return item.get("verb", "kutsu") if item.get("gadget", false) else "ammu"


func _draw() -> void:
	if _things.is_empty():
		return
	var item := get_canvas_item()
	var t := sin(_open * PI * 0.5)
	var wide := lerpf(HIGH + 6.0, _whole(), t)
	_paper(Rect2(0.0, 0.0, wide, HIGH), 3 if t < 0.5 else 12, 9.0)
	if t < 0.5:
		var s := 58.0 * (1.0 + 0.14 * sin(_pop * PI))
		Icon.paint(self, _things[_chosen], Rect2(Vector2(HIGH + 6.0, HIGH) * 0.5 - Vector2.ONE * s * 0.5, Vector2.ONE * s))
		_count(_chosen, Vector2(HIGH - 8.0, HIGH - 9.0))
		Icon.paint(self, "ps_triangle", Rect2(HIGH - 14.0, -13.0, 30.0, 30.0))
		return
	var shown := mini(_things.size(), SHOWN)
	var first := ENDS + 6.0 + CELL * 0.5
	# With no more than fit, everything has a place of its own and the choice moves.
	var still := _things.size() <= SHOWN
	var middle := (shown - 1) * 0.5
	Icon.paint(self, "ps_l1", Rect2(10.0, HIGH * 0.5 - 19.0, 38.0, 38.0))
	if t > 0.95:
		Icon.paint(self, "ps_r1", Rect2(wide - 48.0, HIGH * 0.5 - 19.0, 38.0, 38.0))
	var chosen_at := Vector2(first + (_chosen if still else middle) * CELL, HIGH * 0.5)
	for k in range(-1, shown + 1):
		var place := float(k) + (0.0 if still else _slide)
		if (still and (k < 0 or k >= shown)) or place < -0.6 or place > shown - 0.4:
			continue
		var number := k if still else posmod(_chosen + k - int(middle), _things.size())
		var at := Vector2(first + place * CELL, HIGH * 0.5)
		if at.x > wide - 60.0 or number == _chosen:
			continue
		var fade := clampf(minf(place + 0.6, shown - 0.4 - place) * 3.0, 0.0, 1.0)
		Icon.paint(self, _things[number], Rect2(at - Vector2.ONE * 23.0, Vector2.ONE * 46.0), Color(1.0, 1.0, 1.0, fade))
		_count(number, at + Vector2(20.0, 22.0))
	if still:
		chosen_at.x -= _slide * CELL
	if chosen_at.x < wide - 40.0:
		var card := Rect2(chosen_at - Vector2(36.0, 46.0), Vector2(72.0, 84.0))
		var edge := Ink.outline(card.size, 13.0, 5, 1.3)
		Ink.cut_out(item, edge, card.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.6), 8.0)
		Ink.ring_round(item, card, 5.0, Style.CHOSEN, 3)
		Icon.paint(self, _things[_chosen], Rect2(chosen_at - Vector2(29.0, 33.0), Vector2.ONE * 58.0))
		_count(_chosen, chosen_at + Vector2(25.0, 24.0))
	if t > 0.95:
		_words(_things[_chosen])


## Its name, and what the buttons do with it.
func _words(id: String) -> void:
	var line: Array = [Items.ITEMS[id]["name"]]
	var does := verb(id)
	if does == "ammu":
		line += ["ps_l2", "tähtää"]
	line += ["ps_triangle", does]
	if Items.ITEMS[id].get("treat", false) and Game.treats().size() > 1:
		line += ["ps_up", "muut"]
	var x := 16.0
	for k in line.size():
		x += 34.0 if k % 2 == 1 else _wide(line[k], k) + 14.0
	_paper(Rect2(0.0, -50.0, x + 4.0, 42.0), 8, 6.0)
	x = 16.0
	for k in line.size():
		if k % 2 == 1:
			Icon.paint(self, line[k], Rect2(x, -44.0, 29.0, 29.0))
			x += 34.0
		else:
			draw_string(Style.font_names() if k == 0 else Style.font_read(), Vector2(x, -20.0), line[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 27 if k == 0 else Style.SMALL, Style.INK)
			x += _wide(line[k], k) + 14.0


func _wide(words: String, k: int) -> float:
	return (Style.font_names() if k == 0 else Style.font_read()).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 27 if k == 0 else Style.SMALL).x


func _count(number: int, at: Vector2) -> void:
	if _counts[number] < 2:
		return
	var words := str(_counts[number])
	var font := Style.font_names()
	draw_string_outline(font, at - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5, -4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Style.PAGE)
	draw_string(font, at - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5, -4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.INK)


func _paper(rect: Rect2, number: int, corner: float) -> void:
	var item := get_canvas_item()
	var edge := Ink.outline(rect.size, corner, number, 1.3)
	Ink.shadow(item, edge, rect.position + Vector2(2.0, 4.0))
	Ink.cut_out(item, edge, rect.position, Style.PAPER, Style.PAPER.lerp(Style.PAPER_DEEP, 0.7), 10.0)
	Ink.ink(item, edge, rect.position, 2.2, Style.INK, number)
