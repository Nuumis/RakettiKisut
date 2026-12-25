extends RefCounted
## How everything on the screen looks, all in one place. The screen is made of
## three things from a picture book, and each has one job:
##
##   paper       what she reads: a piece cut out with scissors, with an ink line
##               round it (paper(), note())
##   a block     what she presses: a thick painted piece that stands up a little
##               and sinks when it is pressed (block())
##   a brush     what is chosen: a red ring painted round it (ring())
##
## Shelves, tags, rails and awnings are made of the same paper and paint with
## ui_ink.gd. No other script makes a style box, a
## font or a colour of its own: they all come from here.
##
## For a whole screen:  node.theme = Style.theme()   (labels and buttons follow)
## For one thing:       box.add_theme_stylebox_override("panel", Style.note(3))
##                      label.add_theme_font_override("font", Style.font_names())

const Pal := preload("res://scripts/pal.gd")
const Ink := preload("res://scripts/ui_ink.gd")

# ------------------------------------------------------------ what each colour is for

const PAPER := Color("f8f1cb")       # what words are written on
const PAPER_DEEP := Color("dcc893")  # where its colour gathers at the edges
const PAGE := Color("fffbe6")        # the whitest paper: tags, and fields to write in
const INK := Pal.COFFEE              # words and lines
const INK_SOFT := Color("7a5c48")    # words that matter less, and things not for now
const PRESS := Pal.WILLOW            # something to press
const PRESS_SIDE := Color("3f7f5f")  # its thick side
const QUIET := Color("eadfae")       # something to press that matters less
const QUIET_SIDE := Color("b79c66")
const CHOSEN := Pal.SCARLET          # only what is chosen
const CHOSEN_SIDE := Color("8c1c2b")
const BOARD := Color("a9744c")       # shelves and rails
const BOARD_SIDE := Color("6b432d")
const SHADOW := Color(0.19, 0.1, 0.09, 0.26)

# ------------------------------------------------------------ letters

## The sizes of letters. The canvas is 720 high, whatever the window is.
const SMALL := 20   # counts and the words beside button pictures
const BODY := 25    # everything that is read
const NAMES := 36   # headings and names
const LOUD := 120   # 3, 2, 1

## For reading: Andika, which was made for those who are learning to read.
const READ := preload("res://fonts/read.tres")
## For names and headings: Bubblegum Sans, whose strokes open out like the logo's.
const NAME := preload("res://fonts/names.tres")

## How fast paper comes and goes, in seconds.
const COME := 0.2
const GO := 0.11


static func font_read() -> Font:
	return READ


static func font_names() -> Font:
	return NAME


## How big the whole screen is, in the units everything on it is drawn in. Things of the world live
## under the 3D picture, which has a size of its own: what they put on the screen must ask here and
## never get_viewport_rect(), which would tell the size of that picture.
static func screen(node: Node) -> Vector2:
	return node.get_tree().root.get_visible_rect().size


## A label with the right letters: one of the sizes above, and `heading` for a name.
static func words(text: String, big := BODY, heading := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", big)
	if heading:
		label.add_theme_font_override("font", NAME)
	return label


# ------------------------------------------------------------ the three materials

## A sheet of paper, for a whole window. `number` gives it an edge of its own.
static func paper(number := 1, margin := 26.0, fill := PAPER) -> StyleBox:
	var box := Sheet.new()
	box.number = number
	box.fill = fill
	box.set_content_margin_all(margin)
	return box


## A little piece of paper, for a message, a name or a price.
static func note(number := 1, sideways := 18.0, up := 10.0, fill := PAPER) -> StyleBox:
	var box := Sheet.new()
	box.number = number
	box.fill = fill
	box.corner = 7.0
	box.line = 2.2
	box.drop = Vector2(2.0, 4.0)
	box.content_margin_left = sideways
	box.content_margin_right = sideways
	box.content_margin_top = up
	box.content_margin_bottom = up
	return box


## Something thick to press. `kind` is "press", "quiet" or "red"; `state` is
## "up", "over" (the mouse is on it), "down" or "off".
static func block(kind := "press", state := "up", sideways := 20.0, up := 8.0) -> StyleBox:
	var box := Block.new()
	box.fill = {"press": PRESS, "quiet": QUIET, "red": CHOSEN}[kind]
	box.side = {"press": PRESS_SIDE, "quiet": QUIET_SIDE, "red": CHOSEN_SIDE}[kind]
	match state:
		"over":
			box.fill = box.fill.lightened(0.16)
		"down":
			box.sunk = true
		"off":
			box.fill = QUIET.lerp(PAPER, 0.5)
			box.side = QUIET_SIDE.lerp(PAPER, 0.5)
			box.line_color = Color(INK, 0.45)
	var low := 3.0 if box.sunk else 0.0
	box.content_margin_left = sideways
	box.content_margin_right = sideways
	box.content_margin_top = up + low
	box.content_margin_bottom = up + Block.THICK - low
	return box


## The red ring of a brush round what is chosen. It is drawn this far outside it.
static func ring(outside := 7.0, wide := 5.0) -> StyleBox:
	var box := Ring.new()
	box.outside = outside
	box.wide = wide
	return box


## Letters, buttons and panels for a whole screen.
static func theme() -> Theme:
	var out := Theme.new()
	out.default_font = READ
	out.default_font_size = BODY
	out.set_color("font_color", "Label", INK)
	out.set_constant("line_spacing", "Label", 0)
	out.set_stylebox("panel", "PanelContainer", paper())
	for pair: Array in [["normal", "up"], ["hover", "over"], ["pressed", "down"], ["hover_pressed", "down"], ["disabled", "off"]]:
		out.set_stylebox(pair[0], "Button", block("press", pair[1]))
	out.set_stylebox("focus", "Button", ring())
	for which in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		out.set_color(which, "Button", INK)
	out.set_color("font_disabled_color", "Button", INK_SOFT)
	out.set_font_size("font_size", "Button", BODY)
	out.set_constant("h_separation", "Button", 10)
	out.set_stylebox("normal", "LineEdit", note(5, 16.0, 8.0, PAGE))
	out.set_stylebox("focus", "LineEdit", ring())
	out.set_color("font_color", "LineEdit", INK)
	out.set_color("caret_color", "LineEdit", CHOSEN)
	return out


## Gives one button another colour than the green of the theme: "quiet" or "red".
## A red one can turn back (title.gd), so its light letters go away as well.
static func recolor(button: Button, kind: String, sideways := 20.0, up := 8.0) -> void:
	for pair: Array in [["normal", "up"], ["hover", "over"], ["pressed", "down"], ["hover_pressed", "down"], ["disabled", "off"]]:
		button.add_theme_stylebox_override(pair[0], block(kind, pair[1], sideways, up))
	for which in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		if kind == "red":
			button.add_theme_color_override(which, PAGE)
		else:
			button.remove_theme_color_override(which)


# ------------------------------------------------------------ coming and going

## A piece of paper is put on the screen: it pops up with a little spring.
static func come(node: Control, from := 0.82) -> void:
	_stop(node)
	node.visible = true
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * from
	node.modulate.a = 0.0
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "scale", Vector2.ONE, COME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(node, "modulate:a", 1.0, COME * 0.4)
	node.set_meta("moving", tween)


## It is taken away again, after `wait` seconds.
static func go(node: Control, wait := 0.0) -> void:
	_stop(node)
	node.pivot_offset = node.size * 0.5
	var tween := node.create_tween()
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(node, "modulate:a", 0.0, GO)
	tween.parallel().tween_property(node, "scale", Vector2.ONE * 0.92, GO)
	tween.tween_callback(node.hide)
	node.set_meta("moving", tween)


## It comes, stays for `wait` seconds and goes away again, and then `after` happens.
static func visit(node: Control, wait: float, after := Callable()) -> void:
	come(node)
	var tween: Tween = node.get_meta("moving")
	tween.chain().tween_interval(wait)
	tween.chain().tween_property(node, "modulate:a", 0.0, GO)
	tween.chain().tween_callback(func() -> void:
		node.hide()
		if after.is_valid():
			after.call())


## It is here, or it is not, at once.
static func put(node: Control, here: bool) -> void:
	_stop(node)
	node.visible = here
	node.scale = Vector2.ONE
	node.modulate.a = 1.0


static func _stop(node: Control) -> void:
	if node.has_meta("moving"):
		(node.get_meta("moving") as Tween).kill()
		node.remove_meta("moving")


# ------------------------------------------------------------ the boxes

## Paper: an uneven edge, an ink line round it and its shadow on the world.
class Sheet extends StyleBox:
	var number := 1
	var fill := PAPER
	var corner := 12.0
	var line := 2.8
	var drop := Vector2(3.0, 6.0)

	func _draw(item: RID, rect: Rect2) -> void:
		var edge := Ink.outline(rect.size, corner, number, 1.5)
		var at := rect.position
		Ink.shadow(item, edge, at + drop)
		Ink.cut_out(item, edge, at, fill, fill.lerp(PAPER_DEEP, 0.7) if fill.v > 0.9 and fill.s < 0.4 else fill.darkened(0.2), 16.0)
		Ink.ink(item, edge, at, line, INK, number)

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return rect.grow(14.0)


## A thick block: its side shows below it, until it is pressed.
class Block extends StyleBox:
	const THICK := 6.0
	var number := 0
	var fill := PRESS
	var side := PRESS_SIDE
	var line_color := INK
	var corner := 12.0
	var sunk := false

	func _draw(item: RID, rect: Rect2) -> void:
		# Each button has an edge of its own, the same one for as long as it is there.
		var mine := number if number != 0 else 1 + item.get_id() % 23
		var whole := Ink.outline(rect.size, corner, mine, 1.3)
		Ink.cut_out(item, whole, rect.position, side, side.darkened(0.12), 6.0)
		Ink.ink(item, whole, rect.position, 2.4, line_color, mine)
		var thick := 2.0 if sunk else THICK
		var top := Rect2(rect.position + Vector2(0.0, rect.size.y - thick - (rect.size.y - THICK)), rect.size - Vector2(0.0, THICK))
		top.position.y = rect.position.y + (THICK - thick)
		var face := Ink.outline(top.size, corner, mine, 1.3)
		Ink.cut_out(item, face, top.position, fill, fill.darkened(0.16), 9.0)
		Ink.ink(item, face, top.position, 2.4, line_color, mine)
		if not sunk and line_color == INK:
			# The light of the brush along the upper edge.
			Ink.stroke(item, PackedVector2Array([top.position + Vector2(corner + 4.0, 7.0), top.position + Vector2(minf(top.size.x * 0.42, 150.0), 6.0)]), 2.6, Color(1.0, 1.0, 0.92, 0.5), mine)

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return rect.grow(4.0)


## One turn of a red brush, a little past the place where it began.
class Ring extends StyleBox:
	var outside := 7.0
	var wide := 5.0
	var color := CHOSEN

	func _draw(item: RID, rect: Rect2) -> void:
		Ink.ring_round(item, rect.grow(outside), wide, color, 3)

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return rect.grow(outside + wide + 4.0)
