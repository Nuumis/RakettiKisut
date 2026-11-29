extends Control
## The start screen: the game's name and three save slots. Choosing a slot
## starts the game there (an empty slot starts a new game). Each slot can
## also be emptied, after a second "are you sure" press.
##
## main.gd shows this before building the world, and listens for `chosen`.

signal chosen(slot: int)

const Pal := preload("res://scripts/pal.gd")
const Hud := preload("res://scripts/hud.gd")

var _slots: VBoxContainer
var _sure := -1  # the slot whose delete button has been pressed once


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Hud._make_theme()
	var back := ColorRect.new()
	back.color = Pal.LEMON
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	middle.add_child(column)

	var picture := TextureRect.new()
	picture.texture = load("res://icon.svg")
	picture.custom_minimum_size = Vector2(150.0, 150.0)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(picture)
	var title := Label.new()
	title.text = "RakettiKisut"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	column.add_child(title)

	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 10)
	column.add_child(_slots)
	_fill()


func _fill() -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	var first: Button = null
	for i in Game.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_slots.add_child(row)
		var summary := Game.slot_summary(i)
		var play := Button.new()
		play.custom_minimum_size = Vector2(520.0, 76.0)
		play.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if summary.is_empty():
			play.text = "Tallennus %d  ·  Uusi peli" % (i + 1)
		else:
			var fish := 0
			var counts = summary.get("counts", {})
			if typeof(counts) == TYPE_DICTIONARY:
				fish = int(counts.get("fish", 0))
			play.text = "Tallennus %d  ·  %d kolikkoa\n%s" % [i + 1, int(summary.get("coins", 0)),
					String(summary.get("saved_at", ""))]
		play.pressed.connect(_choose.bind(i))
		row.add_child(play)
		if first == null:
			first = play
		if not summary.is_empty():
			var remove := Button.new()
			remove.text = "Varmasti?" if _sure == i else "Poista"
			remove.custom_minimum_size = Vector2(140.0, 76.0)
			remove.pressed.connect(_delete.bind(i))
			row.add_child(remove)
	first.grab_focus()


func _choose(which: int) -> void:
	Sfx.play("open")
	chosen.emit(which)


func _delete(which: int) -> void:
	if _sure != which:
		# First press only asks.
		_sure = which
		Sfx.play("nope")
		_fill()
		return
	_sure = -1
	Game.delete_slot(which)
	Sfx.play("close")
	_fill()
