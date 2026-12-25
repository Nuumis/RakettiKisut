extends CanvasLayer
## The card that tells what was in the chest: its name, a line about it, and a dot for each of the
## eight of its family, those she has painted. If something to wear lay under it, that is pinned
## to the card as well. Drawn like fishing's card (ui_catch.gd), on the full-size screen.
##
##     card.treasure = "king_cup"; card.coins = 12
##     card.gift = "pirate_hat"        any time later
##     card.close()
##
## What she digs up on the other planets (far/far_finds.gd) is no part of a family: its card has only a name and a line.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")
const Treasures := preload("res://scripts/treasures.gd")
const FarFinds := preload("res://scripts/far/far_finds.gd")

const SIZE := Vector2(700.0, 150.0)

var treasure := ""
var coins := 0
var gift := "":
	set(value):
		gift = value
		_gift_time = 0.0
var age := 0.0

var _paper: Paper
var _gift_time := 0.0


func _ready() -> void:
	layer = 9
	_paper = Paper.new()
	_paper.card = self
	_paper.size = SIZE
	_paper.pivot_offset = SIZE * Vector2(0.5, 1.0)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_process(0.0)
	Sfx.play("blip", -14.0, 0.8)


func _process(delta: float) -> void:
	age += delta
	if gift != "":
		_gift_time += delta
	var screen := Style.screen(self)
	var k := clampf(age / 0.34, 0.0, 1.0)
	var come := 1.0 - pow(1.0 - k, 3.0) * cos(k * 6.0)
	_paper.position = Vector2((screen.x - SIZE.x) * 0.5, screen.y - SIZE.y - 26.0 + (1.0 - come) * 160.0)
	_paper.rotation = deg_to_rad(-0.8) * come
	_paper.queue_redraw()


func close() -> void:
	set_process(false)
	var tween := create_tween()
	tween.tween_property(_paper, "position:y", _paper.position.y + 240.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(queue_free)


class Paper extends Control:
	var card: CanvasLayer

	func _draw() -> void:
		var item := get_canvas_item()
		var great: bool = card.treasure == "great"
		var row: Array = Treasures.GREAT if great else Treasures.LIST.get(card.treasure, [])
		var alone := FarFinds.has(card.treasure)
		if alone:
			row = ["", FarFinds.ITEMS[card.treasure]["name"], FarFinds.ITEMS[card.treasure]["desc"]]
		if row.is_empty():
			return
		var family: Dictionary = Treasures.FAMILIES.get(row[0], {})
		var paint: Array = family.get("colors", [])
		var edge := Ink.outline(size, 14.0, 23, 2.0)
		Ink.shadow(item, edge, Vector2(4.0, 7.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 16.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.8)
		var names := Style.font_names()
		var read := Style.font_read()
		draw_string(names, Vector2(30.0, 50.0), row[1], HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, Style.NAMES, Style.INK)
		draw_string(read, Vector2(30.0, 86.0), row[2], HORIZONTAL_ALIGNMENT_LEFT, size.x - 60.0, 23, Style.INK)
		# The eight of the family: those she has are painted, the new one jumps in.
		var ids := Treasures.ids(row[0])
		var x := 44.0
		for id: String in ([] if great or alone else ids):
			var at := Vector2(x, 119.0)
			var grown := 1.0
			if id == card.treasure:
				var k := clampf((card.age - 0.55) / 0.5, 0.0, 1.0)
				grown = 1.0 - pow(1.0 - k, 2.0) * cos(k * 9.0) if k > 0.0 else 0.0
			Ink.cut_out(item, Ink.egg(at, Vector2(11.0, 11.0), 16), Vector2.ZERO, Style.PAGE, Style.PAPER_DEEP, 3.0)
			if Treasures.has(id) and grown > 0.02:
				draw_circle(at, 10.5 * grown, paint[1], true, -1.0, true)
				draw_circle(at + Vector2(-1.0, -1.5) * grown, 8.4 * grown, paint[0], true, -1.0, true)
				draw_circle(at + Vector2(-3.4, -4.0) * grown, 2.2 * grown, Color(1.0, 1.0, 1.0, 0.7), true, -1.0, true)
			Ink.ink(item, Ink.egg(at, Vector2(11.0, 11.0), 16), Vector2.ZERO, 1.9)
			x += 27.0
		if not great and not alone:
			draw_string(read, Vector2(x + 2.0, 126.0), family["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SMALL, Style.INK_SOFT)
		if card.coins > 0:
			Icon.paint(self, "coin", Rect2(size.x - 108.0, 18.0, 36.0, 36.0))
			draw_string(names, Vector2(size.x - 68.0, 46.0), str(card.coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.INK)
		# The button that takes it: the notes of the screen are away while she looks. (dig.gd)
		var button := clampf((card.age - 1.1) / 0.25, 0.0, 1.0)
		if button > 0.0:
			Icon.paint(self, "ps_square", Rect2(size.x - 200.0, 100.0 + 8.0 * (1.0 - button), 36.0, 36.0))
			draw_string(read, Vector2(size.x - 158.0, 126.0 + 8.0 * (1.0 - button)), "Ota talteen", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY, Color(Style.INK, button))
		if card.gift != "":
			_draw_gift(item)

	## A page pinned to the upper edge, with what there was to wear.
	func _draw_gift(item: RID) -> void:
		var k := clampf(float(card._gift_time) / 0.4, 0.0, 1.0)
		var grown := 1.0 - pow(1.0 - k, 3.0) * cos(k * 7.0)
		var wide := Vector2(372.0, 104.0)
		draw_set_transform(Vector2(size.x - wide.x * 0.5 - 22.0, -46.0), deg_to_rad(2.4), Vector2.ONE * maxf(grown, 0.01))
		var edge := Ink.outline(wide, 12.0, 61, 1.8)
		Ink.shadow(item, edge, -wide * 0.5 + Vector2(3.0, 5.0))
		Ink.cut_out(item, edge, -wide * 0.5, Color("f6cf5c"), Color("d9a53c"), 12.0)
		Ink.ink(item, edge, -wide * 0.5, 2.6)
		var square := Rect2(-wide * 0.5 + Vector2(12.0, 12.0), Vector2(80.0, 80.0))
		Ink.cut_out(item, Ink.outline(square.size, 10.0, 7, 1.0), square.position, Style.PAGE, Style.PAPER_DEEP, 8.0)
		Icon.paint(self, card.gift, square.grow(-4.0))
		draw_string(Style.font_names(), Vector2(-wide.x * 0.5 + 104.0, 10.0), Items.ITEMS[card.gift]["name"], HORIZONTAL_ALIGNMENT_LEFT, wide.x - 118.0, 28, Style.INK)
		draw_set_transform(Vector2.ZERO)
