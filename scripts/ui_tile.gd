extends Button
## One thing on a shelf, a rail or a page: a big picture of it, and no words. What
## it is called, and what pressing it does, is told below the shelves for the one
## she has chosen (ui_shelves.gd). The chosen one stands up in front of the
## others, on white paper with the red ring round it.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")

## The tag under a thing is this high, and it hangs over the edge of the shelf.
const TAG := 32.0

var kind := ""            # which picture (icon.gd)
var title := ""           # what it is called
var about := ""           # a short line about it
var does := ""            # what pressing it does, in a word; "" for nothing
var also := ""            # what △ does, and the doing of it
var also_do := Callable()
var price := -1           # coins on its tag, or -1 for no tag
var paid := false         # she is paid that much for it
var dear := false         # she does not have that many coins
var many := 0             # how many she has, or 0 for not telling
var mark := ""            # "own": hers already; "on": she is wearing or using it
var hung := ""            # "hanger" or "hook": it hangs from a rail
var gone := false         # it has just been sold: only its place is left
var picture := 100.0      # how big the picture is
var faint := false        # she has not found it yet

var _up := 0.0
var _press := 0.0


func _init(what := "", cell := Vector2(150.0, 150.0)) -> void:
	kind = what
	custom_minimum_size = cell
	size = cell
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	focus_entered.connect(_wake)
	focus_exited.connect(_wake)
	button_down.connect(func() -> void:
		_press = 1.0
		_wake())
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## It is there from the start, without growing first.
func stand_up() -> void:
	_up = 1.0


func _wake() -> void:
	set_process(true)


func _process(delta: float) -> void:
	var to := 1.0 if has_focus() else 0.0
	_up = move_toward(_up, to, delta / 0.12)
	_press = move_toward(_press, 0.0, delta / 0.14)
	queue_redraw()
	if _up == to and _press == 0.0:
		set_process(false)


## The mouse chooses what it moves over.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and not has_focus():
		grab_focus()


func _draw() -> void:
	var item := get_canvas_item()
	var ease_up := sin(_up * PI * 0.5) + sin(_up * PI) * 0.12
	var tagged := price >= 0 or mark == "own"
	var foot := size.y - (TAG * 0.62 if tagged else 8.0)
	if _up > 0.05:
		var card := Rect2(Vector2.ZERO, size).grow(-7.0)
		var edge := Ink.outline(card.size, 16.0, 5, 1.4)
		Ink.cut_out(item, edge, card.position, Color(Style.PAGE, _up), Color(Style.PAPER_DEEP.lerp(Style.PAGE, 0.6), _up), 10.0)
		Ink.ring_round(item, card, 6.0, Color(Style.CHOSEN, _up), 3)
	var s := picture * (1.0 + 0.1 * ease_up - 0.1 * sin(_press * PI))
	var middle := Vector2(size.x * 0.5, foot - 6.0 - picture * 0.5 - 2.0 * ease_up)
	if hung != "":
		middle.y = 22.0 + picture * 0.5
		if hung == "hanger":
			Icon.paint(self, "hanger", Rect2(Vector2(size.x * 0.5 - picture * 0.42, -14.0), Vector2.ONE * picture * 0.84), Color(1.0, 1.0, 1.0, 1.0))
			middle.y += 6.0
		else:
			Ink.stroke(item, PackedVector2Array([Vector2(size.x * 0.5, -4.0), Vector2(size.x * 0.5 + 1.0, 30.0)]), 3.5, Style.INK, 2)
	if gone:
		return
	draw_set_transform(middle, deg_to_rad(-4.0) * ease_up, Vector2.ONE)
	Icon.paint(self, kind, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(1.0, 1.0, 1.0, 0.5 if faint else 1.0))
	draw_set_transform(Vector2.ZERO)
	if many > 0:
		_sticker("×%d" % many, Vector2(size.x * 0.5 + picture * 0.42, middle.y + picture * 0.3))
	if mark == "on":
		Icon.paint(self, "ready", Rect2(Vector2(size.x * 0.5 + picture * 0.5 - 24.0, middle.y - picture * 0.5 - 6.0), Vector2.ONE * 38.0))
	if price >= 0:
		_tag()
	elif mark == "own":
		var at := Vector2(size.x * 0.5, size.y - TAG * 0.5 - 2.0)
		_paper(Rect2(at - Vector2(21.0, TAG * 0.5), Vector2(42.0, TAG)), 8)
		Icon.paint(self, "paw", Rect2(at - Vector2(11.0, 11.0), Vector2.ONE * 22.0), Color(1.0, 1.0, 1.0, 0.8))


## What it costs, on a little paper tag. When she does not have that many coins,
## the coin is pale and the number is light: that is all that is said about it.
func _tag() -> void:
	var font := Style.font_names()
	var words := ("+%d" if paid else "%d") % price
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var all := wide + 24.0 + 24.0
	var at := Vector2(size.x * 0.5 - all * 0.5, size.y - TAG - 2.0)
	_paper(Rect2(at, Vector2(all, TAG)), 4 + price % 7)
	Icon.paint(self, "coin", Rect2(at + Vector2(8.0, 4.0), Vector2.ONE * 24.0), Color(1.0, 1.0, 1.0, 0.4 if dear else 1.0))
	draw_string(font, at + Vector2(37.0, 25.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(Style.INK, 0.5) if dear else Style.INK)


func _sticker(words: String, at: Vector2) -> void:
	var font := Style.font_names()
	var wide := maxf(34.0, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 14.0)
	_paper(Rect2(at - Vector2(wide, 30.0) * 0.5, Vector2(wide, 30.0)), 9)
	draw_string(font, at + Vector2(-wide * 0.5, 8.5), words, HORIZONTAL_ALIGNMENT_CENTER, wide, 24, Style.INK)


func _paper(rect: Rect2, number: int) -> void:
	var item := get_canvas_item()
	var edge := Ink.outline(rect.size, 6.0, number, 1.1)
	Ink.shadow(item, edge, rect.position + Vector2(1.0, 3.0))
	Ink.cut_out(item, edge, rect.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.5), 6.0)
	Ink.ink(item, edge, rect.position, 1.9, Style.INK, number)
