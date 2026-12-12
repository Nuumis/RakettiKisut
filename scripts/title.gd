extends Control
## The start screen. First the intro: the view comes down from the stars to a
## little planet (intro.gd) and the name of the game pops up, letter by letter.
## Any button goes on to the six save slots. Choosing a slot starts the game
## there (an empty slot starts a new game). Each slot can also be emptied,
## after an "are you sure" question. Under them is the button for two players:
## it starts a second copy of the game on the other screen (twin.gd).
##
## main.gd shows this before building the world, and listens for `chosen`.

signal chosen(slot: int)

const Pal := preload("res://scripts/pal.gd")
const Hud := preload("res://scripts/hud.gd")
const Intro := preload("res://scripts/intro.gd")

const NAME := "RakettiKisut"
const LETTER_SIZE := 112
## When the letters begin to pop up, how far apart they come, and when the
## "press a button" line is shown. In seconds.
const LETTERS_FROM := 1.7
const LETTER_EVERY := 0.11
const ASK_AT := 3.6
## How long she must leave the buttons alone before the slots can be pressed,
## and how long they wait for that at most.
const QUIET := 0.6
const LONGEST_WAIT := 3.0
## How high each row of the list is.
const ROW := 60.0
## The picture has about this many rows of big pixels, as in main.gd.
const TARGET_ROWS := 400

## Set to true to skip the intro and show the save slots at once (for tests).
var straight_to_slots := false

var _intro: Intro
var _picture: TextureRect
var _banner: Control       # the name of the game
var _letters: Array[Label] = []
var _motto: Label
var _ask: Label
var _slots_box: PanelContainer
var _slots: VBoxContainer
var _loading: Label
var _sure := -1  # the slot she has been asked about: is it to be emptied?
var _time := 0.0
var _popped := 0
var _choosing := false
## The slots can be pressed only once she has let the buttons be for a moment:
## a child taps many times to get past the intro.
var _open := false
var _quiet := 0.0
var _shown_for := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Hud._make_theme()
	_build_picture()
	_build_name()
	_ask = _line("Paina mitä tahansa nappia", 30)
	_ask.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ask.offset_top = -84.0
	_ask.offset_bottom = -34.0
	_ask.visible = false
	_build_slots()
	_loading = _line("Ladataan…", 44)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.visible = false
	get_tree().root.size_changed.connect(_fit)
	_fit()
	Twin.changed.connect(_on_friend_changed)
	if straight_to_slots:
		_time = ASK_AT
		_show_slots()
		_quiet = QUIET


func _line(text: String, letters: int) -> Label:
	var line := Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", letters)
	line.add_theme_color_override("font_color", Pal.LEMON)
	line.add_theme_color_override("font_outline_color", Pal.COFFEE)
	line.add_theme_constant_override("outline_size", 14)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	return line


# ------------------------------------------------------------ the intro

func _build_picture() -> void:
	# The evening sky, from deep violet down to a warm glow behind the planet.
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
	colors.colors = PackedColorArray([Color("1d1430"), Color("4a2a55"), Color("b0586a"), Color("f29a62")])
	var sky := GradientTexture2D.new()
	sky.gradient = colors
	sky.fill_from = Vector2(0.0, 0.0)
	sky.fill_to = Vector2(0.0, 1.0)
	sky.height = 100  # few enough rows to look as chunky as the rest
	sky.width = 4
	var back := TextureRect.new()
	back.texture = sky
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	_intro = Intro.new()
	add_child(_intro)
	_picture = TextureRect.new()
	_picture.texture = _intro.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


func _build_name() -> void:
	_banner = Control.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var colors := [Pal.LEMON, Pal.GOLD, Color("ff8f7a")]
	for i in NAME.length():
		var letter := Label.new()
		letter.text = NAME[i]
		letter.add_theme_font_size_override("font_size", LETTER_SIZE)
		letter.add_theme_color_override("font_color", colors[0] if i < 7 else colors[1])
		letter.add_theme_color_override("font_outline_color", Pal.COFFEE)
		letter.add_theme_constant_override("outline_size", 30)
		letter.scale = Vector2.ZERO
		letter.z_index = NAME.length() - i
		_banner.add_child(letter)
		_letters.append(letter)
	_motto = Label.new()
	_motto.text = "Kissatytön avaruusseikkailu"
	_motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motto.add_theme_font_size_override("font_size", 30)
	_motto.add_theme_color_override("font_color", Pal.LEMON)
	_motto.add_theme_color_override("font_outline_color", Pal.COFFEE)
	_motto.add_theme_constant_override("outline_size", 12)
	_motto.modulate.a = 0.0
	_banner.add_child(_motto)


## Sizes the small picture to whole screen pixels (see main.gd) and puts the
## letters of the name side by side in the middle.
func _fit() -> void:
	var canvas := get_viewport_rect().size
	var screen := Vector2(DisplayServer.window_get_size())
	if screen.x < 1.0 or screen.y < 1.0:
		screen = canvas
	var block := clampi(roundi(screen.y / TARGET_ROWS), 1, 8)
	var small := Vector2i(ceili(screen.x / block), ceili(screen.y / block))
	_intro.size = small
	_picture.position = Vector2.ZERO
	_picture.size = Vector2(small * block) / (screen.y / canvas.y)

	var wide := 0.0
	for letter in _letters:
		letter.size = letter.get_minimum_size()
		letter.pivot_offset = letter.size * 0.5
		wide += letter.size.x
	var x := -wide * 0.5
	for letter in _letters:
		letter.position = Vector2(x, 0.0)
		x += letter.size.x
	_motto.size = Vector2(700.0, 40.0)
	_motto.position = Vector2(-350.0, 148.0)
	_banner.position.x = canvas.x * 0.5


func _process(delta: float) -> void:
	_time += delta
	# The letters pop up one by one.
	while _popped < _letters.size() and _time > LETTERS_FROM + _popped * LETTER_EVERY:
		_pop(_popped)
		_popped += 1
	# Then they keep bobbing gently, like a wave.
	for i in _letters.size():
		_letters[i].position.y = sin(_time * 2.0 - i * 0.5) * 5.0
	if _popped == _letters.size():
		_motto.modulate.a = move_toward(_motto.modulate.a, 1.0, delta * 2.0)
	if _choosing and not _open:
		_quiet += delta
		_shown_for += delta
		if _quiet > QUIET or _shown_for > LONGEST_WAIT:
			_open = true
			_focus_free()
	if not _choosing:
		_banner.position.y = 72.0
		if _time > ASK_AT:
			_ask.visible = true
			_ask.modulate.a = 0.65 + 0.35 * sin(_time * 4.0)


func _pop(which: int) -> void:
	var letter := _letters[which]
	letter.rotation = 0.0
	var tween := create_tween()
	tween.tween_property(letter, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 0.1) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not _choosing:
		Sfx.play("blip", -14.0, 0.8 + 0.07 * which)


## Any key, button or click goes on from the intro to the save slots.
func _input(event: InputEvent) -> void:
	if _open or not event.is_pressed() or event.is_echo() or not Controls.is_mine(event):
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	if event.is_action_pressed("fullscreen") or event.is_action_pressed("music"):
		return
	get_viewport().set_input_as_handled()
	if _choosing:
		_quiet = 0.0
		return
	Sfx.play("open")
	_show_slots()


func _show_slots() -> void:
	_choosing = true
	_intro.hurry()
	_ask.visible = false
	_time = maxf(_time, LETTERS_FROM + NAME.length() * LETTER_EVERY)
	_motto.visible = false
	var tween := create_tween().set_parallel()
	tween.tween_property(_banner, "position:y", 22.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slots_box.visible = true
	_slots_box.modulate.a = 0.0
	tween.tween_property(_slots_box, "modulate:a", 1.0, 0.25)
	_fill()


# ------------------------------------------------------------ the save slots

func _build_slots() -> void:
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.offset_top = 130.0
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_slots_box = PanelContainer.new()
	_slots_box.add_theme_stylebox_override("panel", Hud._box(Color(Pal.LEMON, 0.9), Pal.COFFEE, 4, 22, 22))
	_slots_box.visible = false
	middle.add_child(_slots_box)
	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 8)
	_slots_box.add_child(_slots)


func _fill() -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	for i in Game.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_slots.add_child(row)
		if _sure == i:
			# "Are you sure?" The button she lands on is "No", and it is also
			# where the mouse is, so a child who keeps tapping or clicking
			# never empties a slot by accident.
			var question := Label.new()
			question.text = "Poistetaanko tallennus %d?" % (i + 1)
			question.custom_minimum_size = Vector2(530.0, ROW)
			question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(question)
			_slot_button(row, "Poista", 140.0, _delete.bind(i))
			_slot_button(row, "Ei", 140.0, _keep.bind(i))
			continue
		var summary := Game.slot_summary(i)
		var play := _slot_button(row, "Tallennus %d  ·  Uusi peli" % (i + 1), 680.0, _choose.bind(i))
		play.alignment = HORIZONTAL_ALIGNMENT_LEFT
		play.disabled = Twin.is_waiting()
		if Twin.has_taken(i):
			play.text = "Tallennus %d  ·  Kaveri pelaa tätä" % (i + 1)
			play.disabled = true
			continue
		if not summary.is_empty():
			play.text = "Tallennus %d  ·  %s  ·  %s" % [i + 1, Game.coins_text(int(summary.get("coins", 0))),
					String(summary.get("saved_at", ""))]
			if not Twin.is_waiting():
				_slot_button(row, "Poista", 140.0, _ask_to_delete.bind(i))
	_players_row()


## The line under the slots: the button for two players, or which player this is.
func _players_row() -> void:
	if Controls.in_browser:
		return
	var row := HBoxContainer.new()
	_slots.add_child(row)
	if Twin.role == Twin.Role.ALONE:
		var both := _slot_button(row, "Kaksi pelaajaa  ·  kaksi näyttöä", 680.0, _invite)
		both.alignment = HORIZONTAL_ALIGNMENT_LEFT
		return
	var line := Label.new()
	line.custom_minimum_size = Vector2(680.0, ROW)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 24)
	if Twin.is_waiting():
		line.text = "Toinen peli avautuu…"
	elif not Twin.is_awake():
		line.text = "Hetki! Toinen näyttö lataa…"
	else:
		line.text = "Olet pelaaja %d. Pelaat %s. Valitse oma tallennus!" % [2 if Twin.role == Twin.Role.SECOND else 1,
				"ohjaimella" if Twin.has_pad() else "näppäimistöllä ja hiirellä"]
	row.add_child(line)


func _invite() -> void:
	if Twin.invite():
		Sfx.play("open")
	else:
		Sfx.play("nope")


## The other player came or went, or took a slot: shows that, and leaves her
## on the button she was on.
func _on_friend_changed() -> void:
	if not _choosing or _loading.visible:
		return
	var at := Vector2i(-1, 0)
	var marked := get_viewport().gui_get_focus_owner()
	for i in _slots.get_child_count():
		if marked != null and _slots.get_child(i).is_ancestor_of(marked):
			at = Vector2i(i, _slots.get_child(i).find_children("*", "Button", false, false).find(marked))
	if _sure >= 0 and Twin.has_taken(_sure):
		_sure = -1
	_fill()
	if not _open:
		return
	if at.x >= 0 and at.x < Game.SLOTS:
		var buttons := _slots.get_child(at.x).find_children("*", "Button", false, false)
		# (Where the row is a shorter one now, its last button might be the one that deletes.)
		if at.y >= 0 and at.y < buttons.size() and (_sure == at.x or at.y == 0) and not (buttons[at.y] as Button).disabled:
			(buttons[at.y] as Button).grab_focus()
			return
	_focus_free()


## Marks the first slot that can be chosen (never a button that deletes).
func _focus_free() -> void:
	for i in Game.SLOTS:
		var play := _slots.get_child(i).find_children("*", "Button", false, false)[0] as Button
		if not play.disabled and _sure != i:
			play.grab_focus()
			return


func _slot_button(row: Control, text: String, wide: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(wide, ROW)
	button.pressed.connect(action)
	row.add_child(button)
	return button


## Puts the focus on a button: `which` counts the buttons of that slot's row from the left.
func _focus(slot: int, which: int) -> void:
	var buttons := _slots.get_child(slot).find_children("*", "Button", false, false)
	(buttons[mini(which, buttons.size() - 1)] as Button).grab_focus()


func _choose(which: int) -> void:
	if Twin.has_taken(which) or Twin.is_waiting():
		Sfx.play("nope")
		return
	Sfx.play("open")
	# The other copy hears at once that this slot is taken.
	Game.slot = which
	Twin.say_busy(true)
	# Building the planets takes a moment; say so first. This picture stays on
	# the screen until the game is there.
	_slots_box.visible = false
	_loading.visible = true
	for i in 3:
		await get_tree().process_frame
	if Twin.role == Twin.Role.SECOND and Twin.has_taken(which):
		# Both chose it in the same moment: the first player gets it.
		Game.slot = -1
		Twin.say_busy(false)
		_loading.visible = false
		_slots_box.visible = true
		_on_friend_changed()
		return
	chosen.emit(which)


func _ask_to_delete(which: int) -> void:
	_sure = which
	Sfx.play("nope")
	_fill()
	_focus(which, 1)


func _keep(which: int) -> void:
	_sure = -1
	Sfx.play("blip")
	_fill()
	_focus(which, 1)


func _delete(which: int) -> void:
	_sure = -1
	Game.delete_slot(which)
	Sfx.play("close")
	_fill()
	_focus(which, 0)
