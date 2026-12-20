extends PanelContainer
## The list of what there is to do now, on a piece of paper: what is done has a
## tick, and what is not has an empty ring.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")


## Each entry is [text, done].
func _init(title: String, entries: Array) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.note(14, 18.0, 12.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	column.add_child(Style.words(title, 30, true))
	for entry: Array in entries:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		column.add_child(line)
		if entry[1]:
			line.add_child(Icon.new("ready", 28.0))
		else:
			line.add_child(Open.new())
		var words := Style.words(entry[0], Style.SMALL + 1)
		if entry[1]:
			words.add_theme_color_override("font_color", Style.INK_SOFT)
		if Style.font_read().get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SMALL + 1).x > 320.0:
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.custom_minimum_size.x = 320.0
		line.add_child(words)


class Open extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(28.0, 28.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Ink.ink(get_canvas_item(), Ink.egg(size * 0.5, Vector2.ONE * 9.5), Vector2.ZERO, 2.6, Style.INK, 6)
