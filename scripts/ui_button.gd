extends Button
## A thick painted block to press, with a picture on it if that helps: beside the
## word or above it. The picture sinks with the block.

const Style := preload("res://scripts/ui_style.gd")
const Icon := preload("res://scripts/icon.gd")

var icon_node: Icon
var _rest := Vector2.ZERO
var _side := 0.0
var _above := false
var _kind := ""


## `kind` is "press", "quiet" or "red" (see ui_style.gd); `side` is how big the picture is.
func _init(words := "", picture_kind := "", kind := "press", side := 32.0, above := false) -> void:
	text = words
	custom_minimum_size.y = 52.0
	if picture_kind == "":
		if kind != "press":
			Style.recolor(self, kind)
		return
	_side = side
	_above = above
	dress(kind)
	icon_node = Icon.new(picture_kind, side)
	add_child(icon_node)
	if words == "":
		custom_minimum_size = Vector2(side + 24.0, side + 22.0)
	elif above:
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_theme_font_size_override("font_size", Style.SMALL)
		add_theme_constant_override("line_spacing", -4)
	var place := func() -> void:
		icon_node.size = Vector2.ONE * side
		_rest = Vector2((size.x - side) * 0.5, (size.y - side) * 0.5 - 3.0)
		if above:
			_rest.y = 9.0
		elif words != "":
			_rest.x = 12.0
		icon_node.position = _rest
	resized.connect(place)
	button_down.connect(func() -> void: icon_node.position = _rest + Vector2(0.0, 4.0))
	button_up.connect(func() -> void: icon_node.position = _rest)


## Paints it as "press", "quiet" or "red", with room for its picture.
func dress(kind: String) -> void:
	if kind == _kind:
		return
	_kind = kind
	if kind == "red":
		Style.recolor(self, kind)
	for pair: Array in [["normal", "up"], ["hover", "over"], ["pressed", "down"], ["hover_pressed", "down"], ["disabled", "off"]]:
		var box := Style.block(kind, pair[1], 3.0 if _above else 18.0, 6.0)
		if _above:
			box.content_margin_top += _side + 2.0
		elif text != "":
			box.content_margin_left = _side + 20.0
		add_theme_stylebox_override(pair[0], box)


## The mouse chooses what it moves over, so that one thing is always chosen.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and focus_mode == FOCUS_ALL and not has_focus() and not disabled:
		grab_focus()
