extends Button
## The music in the pause menu. Pressing the button turns the music on or off. The
## bars on it are the volume: the left and right arrows change it, or the mouse.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const BAR := 11.0
const GAP := 5.0
const LOWEST := 8.0
const HIGHEST := 30.0

var _dragging := false
var _tilted := false  # the stick has to come back before it counts again


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 56.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The words make room for the bars, so that together they are in the middle.
	for pair: Array in [["normal", "up"], ["hover", "over"], ["pressed", "down"], ["hover_pressed", "down"]]:
		var box := Style.block("quiet", pair[1])
		box.content_margin_right += _wide() + 20.0
		add_theme_stylebox_override(pair[0], box)
	pressed.connect(Sfx.toggle_music)
	Sfx.music_changed.connect(_show_state)
	_show_state(Sfx.music_on)


func _show_state(is_on: bool) -> void:
	text = "Musiikki: päällä" if is_on else "Musiikki: pois"
	queue_redraw()


func _wide() -> float:
	return Sfx.music.LOUDEST * (BAR + GAP) - GAP


func _left_edge() -> float:
	var words := get_theme_font("font").get_string_size("Musiikki: päällä", HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
	return (size.x - _wide() - 20.0 + words) * 0.5 + 20.0


func _draw() -> void:
	var item := get_canvas_item()
	var low := (size.y + HIGHEST) * 0.5 - 2.0
	Icon.paint(self, "music", Rect2(_left_edge() - 246.0, size.y * 0.5 - 22.0, 38.0, 38.0))
	for i in Sfx.music.LOUDEST:
		var tall := lerpf(LOWEST, HIGHEST, float(i) / (Sfx.music.LOUDEST - 1))
		var full: bool = Sfx.music_on and i < Sfx.music.volume
		var bar := Ink.outline(Vector2(BAR, tall), 2.5, i + 2, 0.7)
		var at := Vector2(_left_edge() + i * (BAR + GAP), low - tall)
		if full:
			Ink.cut_out(item, bar, at, Style.CHOSEN, Style.CHOSEN_SIDE, 3.0)
		Ink.ink(item, bar, at, 1.7, Style.INK if full else Color(Style.INK, 0.35), i)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.x > _left_edge() - GAP:
			_dragging = true
			_pick(event.position.x)
			grab_focus()
			accept_event()
		elif not event.pressed and _dragging:
			_dragging = false
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_pick(event.position.x)
		accept_event()
	else:
		var step := int(event.is_action_pressed("ui_right", true)) - int(event.is_action_pressed("ui_left", true))
		if event is InputEventJoypadMotion:
			var again := _tilted
			if event.axis == JOY_AXIS_LEFT_X:
				_tilted = step != 0
			if again:
				step = 0
		if step != 0:
			_turn(step)
		if step != 0 or event.is_action("ui_left") or event.is_action("ui_right"):
			accept_event()  # so that the arrows do not leave the button


func _pick(x: float) -> void:
	_set_volume(ceili((x - _left_edge()) / (BAR + GAP)))


func _turn(step: int) -> void:
	if Sfx.music_on:
		_set_volume(Sfx.music.volume + step)
	elif step > 0:
		_set_volume(Sfx.music.volume)


## Below the first bar it is off, and from there up it is on again.
func _set_volume(to: int) -> void:
	if to >= 1:
		Sfx.music.choose_volume(to)
	if (to >= 1) != Sfx.music_on:
		Sfx.choose_music(to >= 1)
	queue_redraw()
