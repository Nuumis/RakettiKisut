extends CanvasLayer
## Everything drawn on top of the 3D picture. What it looks like comes from
## ui_style.gd, and the windows are in ui_shelves.gd (shops, clothes, lures, the
## fish book) and ui_menu.gd (the pause, the buttons, the graphics).
##
## The screen is quiet: a thing comes when it has something new to tell and then
## goes away again. Coins and fish show when their number changes, the task list
## when there is something new on it, and the rows of buttons the first few times.

const Items := preload("res://scripts/items.gd")
const SecondHand := preload("res://scripts/second_hand.gd")
const Icon := preload("res://scripts/icon.gd")
const Voices := preload("res://scripts/voices.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Shelves := preload("res://scripts/ui_shelves.gd")
const Menu := preload("res://scripts/ui_menu.gd")
const Bar := preload("res://scripts/ui_bar.gd")
const TaskNote := preload("res://scripts/ui_task_note.gd")
const MusicButton := preload("res://scripts/music_button.gd")

## The rows of buttons along the bottom: [button picture, what it does]. The
## pictures are PlayStation buttons whatever is used to play; the keyboard keys
## are in the pause menu, behind "Näppäimet".
const GUIDE := [["ps_cross", "hyppää"], ["ps_square", "käytä"], ["ps_circle", "juokse"]]
const GUIDES := {
	"rocket": [["ps_stick_l", "lennä"], ["ps_stick_r", "käänny"], ["ps_cross", "ylös"], ["ps_circle", "nopeammin"], ["ps_square", "laskeudu"]],
	"sled": [["ps_stick_l", "ohjaa"], ["ps_cross", "hyppää"], ["ps_circle", "kovempaa"], ["ps_square", "takaisin maahan"]],
	"boat": [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_square", "kalasta tai maihin"], ["ps_cross", "hyppää veteen"]],
	"surf": [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_cross", "hyppää"], ["ps_square", "pois laudalta"]],
	"rover": [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_cross", "hyppää"], ["ps_triangle", "tööttää"], ["ps_square", "nouse pois"]],
	"bike": [["ps_stick_l", "ohjaa"], ["ps_circle", "kovempaa"], ["ps_cross", "hyppää"], ["ps_triangle", "voltti ilmassa"], ["ps_square", "nouse pois"]],
	"pony": [["ps_stick_l", "ohjaa"], ["ps_circle", "laukkaa"], ["ps_cross", "hyppää"], ["ps_square", "alas selästä"]],  # (maatila)
	"my_bike": [["ps_stick_l", "ohjaa"], ["ps_circle", "kovempaa"], ["ps_cross", "hyppää"], ["ps_triangle", "temppu"], ["ps_square", "nouse pois"]],
	"build": [["ps_l1", ""], ["ps_r1", "valitse"], ["ps_square", "laita"], ["ps_triangle", "väri"], ["ps_up", "lopeta"]],
}
## A row of buttons is shown this many times, for this many seconds.
const HELPED := 3
const HELP := 20.0
## How long the counters and the task list stay, in seconds.
const COUNTED := 3.2
const TASKS := 9.0
## Which picture stands for each effect.
const EFFECT_ICONS := {"jump": "soda", "glow": "lollipop"}
## This far from the edges of the screen.
const EDGE := 24.0
## The windows that stop the game while they are open.
const STOPPING := ["pause", "book", "lures", "graphics", "keys"]

var _root: Control
## What is there while she plays, and goes away behind windows and talk.
var _notes: Control
var ceremony := false  # (area aarteet) while something solemn is shown all notes, hints and tasks are gone
var _effects: HBoxContainer
var _coins: Counter
var _fish: Counter
var _bar: Bar
var _prompt_box: PanelContainer
var _prompt: Label
var _prompt_button: Control
var _prompt_more: HBoxContainer  # the second button, for the lures at the water
var _toast_box: PanelContainer
var _toast: Label

## The open window, if there is one, and what is on it.
var _window: Control
var _window_kind := ""
var _shelves: Shelves
var _menu: Menu
var _page: Control       # a window with a script of its own (open_page)
var _from_pause := ""    # which button of the pause menu it was opened with
var _greeting: AudioStream  # what the shopkeeper says when the shop opens
var _shop_kind := ""
var _tab := 0
## The left stick is pushed to the side, and has to come back before it counts again.
var _tilted := false
var _basket: Array = []  # what she has had to sell while this shop has been open
var _rack: Array = []  # (Piilo) and what has hung on the racks there
var _list: VBoxContainer
var _buttons: Array[Button] = []
## The dialogue box: who is talking, the lines still to come, and what to do after.
var _talk_box: PanelContainer
var _talk_name: Label
var _talk_tag: PanelContainer
var _talk_text: Label
var _talk_more: Control
var _talk_lines: Array = []
var _talk_done: Callable
## Which row of buttons belongs to what she is doing (show_guide); "" when she is on foot.
var _guide := ""
var _guides := {}  # one of GUIDES -> its row of buttons
var _hint_box: PanelContainer
## The task list in the top right corner: unrolled, or only a small picture.
var _task_box: Control
var _task_note: TaskNote
var _task_corner: PanelContainer
var _tasks := ["", []]
## The clock of a race (show_race), and big letters in the middle (show_big).
var _race_box: PanelContainer
var _race: Label
var _big: Label
var _big_tween: Tween
var _time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Style.theme()
	add_child(_root)
	_notes = Control.new()
	_notes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_notes)

	_build_counters()
	_bar = Bar.new()
	_notes.add_child(_bar)
	for kind: String in GUIDES:
		_guides[kind] = _guide_box(GUIDES[kind])
	_hint_box = _guide_box(GUIDE)
	_build_prompt()
	_build_tasks()
	_build_race()
	_build_talk()
	_toast_box = _strip(_root, Control.PRESET_CENTER_TOP, 6)
	_toast = Style.words("", Style.BODY + 1)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(_toast)

	Game.changed.connect(_refresh)
	Game.effects_changed.connect(_refresh_effects)
	Game.toast.connect(show_toast)
	Game.prompt_changed.connect(_set_prompt)
	Game.shop_requested.connect(open_shop)
	Game.page_requested.connect(open_page)
	_refresh()
	_refresh_effects()
	if _helps("foot"):
		Style.visit(_hint_box, HELP)


func _process(delta: float) -> void:
	_time += delta
	_notes.visible = _window == null and not _talk_box.visible and not ceremony
	if _notes.visible:
		_place(delta)
	if _talk_box.visible:
		# The button breathes a little, so that she sees there is more.
		_talk_more.scale = Vector2.ONE * (1.0 + 0.08 * sin(_time * 5.0))


## Things that would be on top of one another make room.
func _place(delta: float) -> void:
	var bar := (_bar.taken() if _bar.visible else Rect2()).grow(12.0)
	var soon := 1.0 - exp(-14.0 * delta)
	var over := EDGE
	for strip: Control in [_guides.get(_guide, _hint_box), _prompt_box]:
		# Where it would be, whatever it is doing now: beside the open bag if it fits there, otherwise above it.
		var left := (_root.size.x - strip.size.x) * 0.5
		var mine := Rect2(left, _root.size.y - over - strip.size.y, strip.size.x, strip.size.y)
		var to_right := 0.0
		if _bar.visible and bar.intersects(mine):
			if bar.end.x + strip.size.x <= _root.size.x - EDGE:
				to_right = bar.end.x - left
			else:
				over = _root.size.y - bar.position.y
		var place := Vector2(to_right, -over)
		if strip.visible:
			place = (strip.get_meta("place", place) as Vector2).lerp(place, soon)
			over += strip.size.y + 12.0
		strip.set_meta("place", place)
		strip.offset_left = place.x
		strip.offset_right = place.x
		strip.offset_top = place.y
		strip.offset_bottom = place.y
	# The counters are beside the effects, and fish beside the coins.
	var x := EDGE + (_effects.size.x + 10.0 if _effects.get_child_count() > 0 else 0.0)
	_coins.position = Vector2(x, EDGE)
	_fish.position = Vector2(x + (_coins.size.x + 10.0 if _coins.visible else 0.0), EDGE)
	_toast_box.offset_top = EDGE + (_race_box.size.y + 12.0 if _race_box.visible else 0.0)
	_toast_box.offset_bottom = _toast_box.offset_top
	# A long message makes room for the task list.
	var aside := 0.0
	if _task_box.visible and _task_note != null and _task_note.visible:
		aside = minf(0.0, _root.size.x - EDGE - _task_note.size.x - 12.0 - (_root.size.x + _toast_box.size.x) * 0.5)
	_toast_box.offset_left = aside
	_toast_box.offset_right = aside


## A free place for something this big, right above the strips along the bottom: its upper left corner.
func free_above(big: Vector2) -> Vector2:
	var place := Vector2((_root.size.x - big.x) * 0.5, _root.size.y - EDGE)
	for strip: Control in [_guides.get(_guide, _hint_box), _prompt_box]:
		if strip.visible:
			place.y = minf(place.y, strip.position.y - 12.0)
	var bag := _bar.taken().grow(12.0)
	if _bar.visible and bag.position.y < place.y:
		place.x = maxf(place.x, bag.end.x)
	return place - Vector2(0.0, big.y)


func _unhandled_input(event: InputEvent) -> void:
	if _talk_box.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			_next_line()
			get_viewport().set_input_as_handled()
		return
	if _window == null:
		if event.is_action_pressed("pause"):
			open_pause()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("lures") and _may_change_treat():
			open_page("res://scripts/ui_treats.gd")
			get_viewport().set_input_as_handled()
		elif not Game.building and event.is_action_pressed("lures") and _may_change_lure():
			open_lures()
			get_viewport().set_input_as_handled()
		return
	var turn := int(event.is_action_pressed("bar_next")) - int(event.is_action_pressed("bar_prev"))
	if _page != null and turn != 0 and _page.has_method("turn"):
		_page.turn(turn)
		get_viewport().set_input_as_handled()
		return
	if _page != null and event.is_action_pressed("eat") and _page.has_method("also"):
		_page.also()
		get_viewport().set_input_as_handled()
		return
	if _window_kind == "keys":
		turn += _sideways(event)
	if event.is_action_pressed("pause") and not event is InputEventKey:
		close_window()
	elif event.is_action_pressed("back") or event.is_action_pressed("pause"):
		step_back()
	elif turn != 0 and _window_kind == "shop" and Items.SHOPS[_shop_kind].get("clothes", false):
		# L1 / R1 move between the clothes racks, and between the pages of buttons.
		_show_rack(posmod(_tab + turn, Items.WARDROBE.size()))
	elif _window_kind == "keys" and turn != 0:
		_menu.show_keys(posmod(_tab + turn, Menu.PAGES.size()))
		Sfx.play("blip")
	elif _window_kind == "shop" and event.is_action_pressed("eat"):
		var chosen := get_viewport().gui_get_focus_owner()
		if chosen is Shelves.Tile and chosen.also_do.is_valid():
			chosen.also_do.call()
	elif (_shelves != null or _page != null) and event is InputEventKey and event.is_action_pressed("interact"):
		# The buttons here say □, and that is E on the keyboard.
		var chosen := get_viewport().gui_get_focus_owner() as Button
		if chosen != null and not chosen.disabled:
			chosen.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


## -1 or 1 when the left or the right arrow was pressed, or the stick pushed that way.
func _sideways(event: InputEvent) -> int:
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		var again := _tilted
		_tilted = step != 0
		return 0 if again else step
	return step


# ------------------------------------------------------------ messages

## Shows a message at the top of the screen. Longer messages stay up longer,
## at a pace a child who is still learning to read can keep up with.
func show_toast(text: String) -> void:
	_narrate(text)
	var wide := Style.font_read().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY + 1).x
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > 760.0 else TextServer.AUTOWRAP_OFF
	_toast.custom_minimum_size.x = 760.0 if wide > 760.0 else 0.0
	_toast.text = text
	_fit(_toast_box)
	Style.visit(_toast_box, clampf(0.14 * text.length(), 2.6, 9.0))


## Reads a message aloud, unless somebody is talking to her just then. `at_once`
## cuts off the message before it, for words that must come on time.
func _narrate(text: String, at_once := false) -> void:
	if _talk_box.visible:
		return
	var words := Voices.find(Voices.NARRATOR, text)
	if words == null:
		return
	if at_once:
		Sfx.speak(words, 1.0, Sfx.NARRATOR_DB)
	else:
		Sfx.speak_next(words)


## The clock of a race and what she has got so far, at the top of the screen. ""
## takes it away. It turns red when time is running out.
func show_race(text: String, hurry := false) -> void:
	if text != "" and not _race_box.visible:
		Style.come(_race_box)
	elif text == "":
		Style.put(_race_box, false)
	if text == _race.text and hurry == _race_box.get_meta("hurry", false):
		return
	_race.text = text
	_fit(_race_box)
	if hurry != _race_box.get_meta("hurry", false):
		_race_box.set_meta("hurry", hurry)
		_race_box.add_theme_stylebox_override("panel", Style.note(10, 26.0, 6.0, Style.CHOSEN if hurry else Style.PAPER))
		_race.add_theme_color_override("font_color", Style.PAGE if hurry else Style.INK)


## Big letters in the middle of the screen for a moment: 3, 2, 1, NYT!
func show_big(text: String) -> void:
	_narrate(text, true)
	_big.text = text
	_big.visible = true
	_big.modulate.a = 1.0
	_big.pivot_offset = _big.size * 0.5
	_big.scale = Vector2.ONE * 1.5
	_big.rotation_degrees = -3.0
	if _big_tween != null:
		_big_tween.kill()
	_big_tween = create_tween()
	_big_tween.tween_property(_big, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_big_tween.tween_interval(0.45)
	_big_tween.tween_property(_big, "modulate:a", 0.0, 0.25)
	_big_tween.tween_callback(_big.hide)


func _build_race() -> void:
	_race_box = _strip(_notes, Control.PRESET_CENTER_TOP, 10)
	_race_box.add_theme_stylebox_override("panel", Style.note(10, 26.0, 6.0))
	_race = Style.words("", 32, true)
	_race_box.add_child(_race)
	_big = Label.new()
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.offset_bottom = -160.0
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var letters := LabelSettings.new()
	letters.font = Style.font_names()
	letters.font_size = Style.LOUD
	letters.font_color = Style.CHOSEN
	letters.outline_size = 26
	letters.outline_color = Style.PAGE
	letters.add_stacked_outline()
	letters.set_stacked_outline_size(0, 14)
	letters.set_stacked_outline_color(0, Style.INK)
	_big.label_settings = letters
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.visible = false
	_root.add_child(_big)


# ------------------------------------------------------------ talk

## Shows a little conversation: `lines` one at a time in a box, with the
## speaker's name. □ (or ✕, Enter) shows the next line; after the last one
## the box closes and `done` is called. The world waits meanwhile.
func say(speaker: String, lines: Array, done := Callable()) -> void:
	if lines.is_empty():
		return
	_talk_lines = lines.duplicate()
	_talk_done = done
	_talk_name.text = speaker
	_talk_tag.reset_size()
	var came := not _talk_box.visible
	_talk_box.visible = true
	Game.set_ui_open(true)
	Game.set_prompt("")
	_next_line()
	if came and _talk_box.visible:
		Style.come(_talk_box)


func _next_line() -> void:
	Sfx.hush()
	if _talk_lines.is_empty():
		Style.put(_talk_box, false)
		Game.set_ui_open(false)
		if _talk_done.is_valid():
			_talk_done.call()
		return
	_talk_text.text = _talk_lines.pop_front()
	_fit(_talk_box)
	var words := Voices.find(_talk_name.text, _talk_text.text)
	if words != null:
		Sfx.speak(words, Voices.pitch(_talk_name.text))
	else:
		Sfx.play("blip", -6.0, randf_range(0.9, 1.15))


func _build_talk() -> void:
	_talk_box = _strip(_root, Control.PRESET_CENTER_BOTTOM, 15)
	var paper := Style.paper(15, 34.0)
	paper.content_margin_top = 30.0
	paper.content_margin_bottom = 24.0
	_talk_box.add_theme_stylebox_override("panel", paper)
	_talk_box.offset_top = -EDGE - 8.0
	_talk_box.offset_bottom = -EDGE - 8.0
	_talk_text = Style.words("", Style.BODY + 3)
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_talk_text.custom_minimum_size = Vector2(800.0, 78.0)
	_talk_box.add_child(_talk_text)
	# Who is talking: a tag stuck over the corner of the paper, and the button for more.
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_box.add_child(over)
	_talk_tag = PanelContainer.new()
	_talk_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_tag.add_theme_stylebox_override("panel", Style.note(7, 20.0, 4.0, Style.CHOSEN))
	_talk_tag.position = Vector2(-18.0, -60.0)
	_talk_tag.rotation_degrees = -2.0
	over.add_child(_talk_tag)
	_talk_name = Style.words("", 32, true)
	_talk_name.add_theme_color_override("font_color", Style.PAGE)
	_talk_tag.add_child(_talk_name)
	_talk_more = Icon.new("ps_square", 50.0)
	over.add_child(_talk_more)
	_talk_more.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_talk_more.offset_left = -28.0
	_talk_more.offset_right = 22.0
	_talk_more.offset_top = -32.0
	_talk_more.offset_bottom = 18.0
	_talk_more.pivot_offset = Vector2(25.0, 25.0)


# ------------------------------------------------------------ tasks

func has_tasks() -> bool:
	return not _tasks[1].is_empty()


## Fills the task list in the corner: each entry is [text, done]. An empty
## list hides it.
func set_tasks(title: String, entries: Array) -> void:
	_task_box.visible = not entries.is_empty() and _guide != "rocket"
	if title == _tasks[0] and entries == _tasks[1]:
		return
	_tasks = [title, entries.duplicate(true)]
	if _task_note != null:
		_task_note.queue_free()
		_task_note = null
	if entries.is_empty():
		return
	_task_note = TaskNote.new(title, entries)
	_task_box.add_child(_task_note)
	_hold(_task_note, Control.PRESET_TOP_RIGHT)
	# The whole list for a while, and then only the corner.
	Style.put(_task_corner, false)
	_fit(_task_note)
	Style.visit(_task_note, TASKS, func() -> void: Style.come(_task_corner))


func _build_tasks() -> void:
	_task_box = Control.new()
	_task_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_task_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_box.visible = false
	_notes.add_child(_task_box)
	_task_corner = PanelContainer.new()
	_task_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_corner.add_theme_stylebox_override("panel", Style.note(8, 10.0, 8.0))
	_task_corner.add_child(Icon.new("tasks", 44.0))
	_task_box.add_child(_task_corner)
	_hold(_task_corner, Control.PRESET_TOP_RIGHT)


# ------------------------------------------------------------ windows

## Opens a shop window. `kind` is one of the shops in items.gd, or "wardrobe"
## for the coat rack.
func open_shop(kind: String) -> void:
	if _window != null or not Items.SHOPS.has(kind):
		return
	_shop_kind = kind
	_tab = 0
	_basket.clear()
	_rack = []
	_open_window("shop")
	_shelves.open_shop(kind)
	_fill_shop(-1)
	var keeper: String = Items.SHOPS[kind]["title"]
	_greeting = Voices.find(keeper, Items.SHOPS[kind]["greeting"])
	if _greeting != null:
		Sfx.speak(_greeting, Voices.pitch(keeper))


## Any script can put a window of its own on the screen:
##
##     Game.page_requested.emit("res://scripts/ui_map.gd", {"map": 3})
##
## The script extends Control and fills the screen. `hud` and `info` are set on it before
## it is added. The world waits while it is open (and stands quite still if info has
## "stops": true). ○ and Esc close it, and so does hud.close_window(). If it has these
## functions they are called: turn(step) for L1 and R1, also() for △, leaving() when it is
## shut, and may_close() -> bool, which can keep it open.
func open_page(file: String, info := {}) -> void:
	if _window != null or _talk_box.visible:
		return
	var page: Control = load(file).new()
	page.set("hud", self)
	page.set("info", info)
	_page = page
	_open_window("page")
	if info.get("stops", false):
		get_tree().paused = true
		Game.set_prompt("")


## `at` is the picture to start from when she comes back there from another window.
func open_pause(at := "") -> void:
	if _window != null:
		return
	_open_window("pause")
	_menu.open_pause(at)
	if has_tasks():
		var note := TaskNote.new(_tasks[0], _tasks[1])
		_window.add_child(note)
		note.set_anchors_preset(Control.PRESET_CENTER)
		note.offset_left = 234.0
		note.offset_top = -250.0
		note.rotation_degrees = 1.5


## From the pause menu to another window: closing that one brings her back.
func go_to(kind: String) -> void:
	_shut_window()
	match kind:
		"book":
			open_book()
		"lures":
			open_lures()
		"graphics":
			open_graphics()
		"keys":
			open_keys()
	if _window != null:
		_from_pause = {"lures": "lure_fly", "graphics": "looks"}.get(kind, kind)


## ○: to the window she came from, or back to the game.
func step_back() -> void:
	var at := _from_pause
	if at == "":
		close_window()
	else:
		_shut_window()
		open_pause(at)


func ask_friend() -> void:
	var works: bool = Twin.invite()
	close_window()
	show_toast("Toinen peli avautuu ihan kohta!" if works else "Toinen peli ei auennut.")


func go_to_friend() -> void:
	close_window()
	Twin.go_to_friend()


func swap_pads() -> void:
	close_window()
	Twin.swap_pads()
	show_toast("Ohjaimet vaihtuivat!")


func save_now() -> void:
	if _save_all():
		Sfx.play("coin")
		show_toast("Peli tallennettu!")
	else:
		Sfx.play("nope")


func leave_for_title(button: Button) -> void:
	if not _may_leave(button, "Peli ei tallentunut. Vaihda silti"):
		return
	get_tree().paused = false
	Game.set_ui_open(false)
	Game.slot = -1
	Sfx.hush()
	get_tree().reload_current_scene()


func leave_game(button: Button) -> void:
	if _may_leave(button, "Peli ei tallentunut. Lopeta silti"):
		get_tree().quit()


## Saves from the pause menu. The stars of a sled ride that is still going
## become coins first, so they are not lost.
func _save_all() -> bool:
	var space := get_tree().root.find_child("Space", true, false)
	if space != null and space.get("sled") != null:
		space.get("sled").call("_cash_stars")
	return Game.save_game()


## Saves before she leaves. If that fails, the button says so and she stays in
## the menu; a second press tries once more and then leaves anyway.
func _may_leave(button: Button, anyway: String) -> bool:
	if _save_all() or button.text == anyway:
		return true
	button.text = anyway
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Sfx.play("nope")
	return false


## The fish book (ui_fishbook.gd): every kind of fish, how many she has caught and where it
## lives. Kinds she has not caught yet are only shapes.
func open_book() -> void:
	if _window != null:
		return
	_page = load("res://scripts/ui_fishbook.gd").new()
	_page.hud = self
	_open_window("book")


## The lures she owns: she picks the one on her line, or takes it off. Opened
## from the pause menu, or with U or the up arrow of the controller.
func open_lures() -> void:
	if _window != null:
		return
	_open_window("lures")
	_shelves.open_lures()
	_shelves.refill_lures(-1)


## Pressing the one that is in use already closes the window.
func _use_lure(id: String, index: int) -> void:
	if _window == null:
		return
	if Game.lure() == id:
		step_back()
		return
	Game.set_lure(id)
	Sfx.play("blip")
	_shelves.refill_lures(index)


func _use_lure_here(id: String, index: int) -> void:
	Game.set_lure(id)
	Sfx.play("blip")
	_fill_shop(index)


## The lures can be changed whenever she is on foot or in a boat, but not while a fish is pulling.
func _may_change_lure() -> bool:
	if Game.best_rod() == "" or not _guide in ["", "boat"] or get_tree().paused:
		return false
	var space := get_tree().root.find_child("Space", true, false)
	return space != null and space.fishing.state in [space.fishing.State.IDLE, space.fishing.State.WAIT]


## With a treat chosen in the action bar the same button shows all the others she has
## (treats.gd), except at the water, where it is for the lures.
func _may_change_treat() -> bool:
	if Game.building or not _bar.visible or get_tree().paused or _prompt_more.visible or Game.treats().size() < 2 or Game.bar_selected() != Game.treat_now():
		return false
	var space := get_tree().root.find_child("Space", true, false)
	return space != null and not space.fishing.is_active()


## What each button does. It begins from what she is doing just now.
func open_keys() -> void:
	if _window != null:
		return
	_open_window("keys")
	_tilted = false
	_menu.open_keys({"": 0, "rocket": 2, "build": 4}.get(_guide, 3))


## How the world is drawn (looks.gd).
func open_graphics() -> void:
	if _window != null:
		return
	var looks: Node = get_tree().root.find_child("Looks", true, false)
	if looks == null:
		return
	_open_window("graphics")
	_menu.open_graphics(looks)


func close_window() -> void:
	if _window == null:
		return
	if _page != null and _page.has_method("may_close") and not _page.may_close():
		return
	Sfx.cut_short(_greeting)
	_greeting = null
	if _window_kind in STOPPING or _page != null:
		get_tree().paused = false
	_shut_window()
	Game.set_ui_open(false)
	Controls.capture()
	Sfx.play("close")


func _shut_window() -> void:
	if _page != null and _page.has_method("leaving"):
		_page.leaving()
	_page = null
	_window.queue_free()
	_window = null
	_shelves = null
	_menu = null
	_list = null
	_from_pause = ""
	_buttons.clear()
	_window_kind = ""


func _open_window(kind: String) -> void:
	_window_kind = kind
	Game.set_ui_open(true)
	Controls.release()
	if kind in STOPPING:
		get_tree().paused = true
		# The girl stops updating the "press E" line while paused, so clear it here.
		Game.set_prompt("")
	_window = Control.new()
	_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_window)
	if kind != "graphics":
		# The world is a little darker behind a window.
		var veil := ColorRect.new()
		veil.color = Color(0.16, 0.08, 0.08, 0.36)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_window.add_child(veil)
		veil.modulate.a = 0.0
		veil.create_tween().tween_property(veil, "modulate:a", 1.0, Style.COME)
	if kind in ["shop", "lures"]:
		_shelves = Shelves.new()
		_shelves.hud = self
		_window.add_child(_shelves)
	elif _page != null:
		_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_window.add_child(_page)
	else:
		_menu = Menu.new()
		_menu.hud = self
		_window.add_child(_menu)
	_notes.visible = false
	_root.move_child(_toast_box, -1)
	_toast_box.offset_left = 0.0
	_toast_box.offset_right = 0.0
	_toast_box.offset_top = 10.0
	_toast_box.offset_bottom = 10.0
	Sfx.play("open")


## Puts everything on the shelves of the shop again, and chooses number `index`.
func _fill_shop(index: int) -> void:
	if _shelves != null:
		_shelves.refill(index)


func _show_rack(index: int) -> void:
	_tab = index
	_fill_shop(-1)
	Sfx.play("blip")


func _buy(id: String, index: int) -> void:
	if _window == null:
		return  # the window was closed in the same instant the button was pressed
	var item: Dictionary = Items.ITEMS[id]
	var gift := Game.price(id) == 0
	if Game.buy(id):
		Sfx.play("buy")
		var text: String = item.get("gifted", item["bought"]) if gift else item["bought"]
		show_toast(text)
	else:
		Sfx.play("nope")
		_shelves.shake_purse()
		if Game.fish_total() + Game.count("cooked_fish") > 0:
			show_toast("Kolikot eivät riitä. Myy kaloja kioskille!")
		else:
			show_toast("Kolikot eivät riitä. Mene ensin kalaan!")
	_fill_shop(index)


func _sell(id: String, amount: int, index: int) -> void:
	if _window == null:
		return
	var gain := Game.sell(id, amount)
	if gain > 0:
		Sfx.play("coin")
		show_toast("Sait yhden kolikon!" if gain == 1 else "Sait %d kolikkoa!" % gain)
	_fill_shop(index)


## (Piilo) Second-hand clothes: she buys one from the rack, or sells one of her own. What she sells hangs there from then on.
func _buy_used(id: String, index: int) -> void:
	if _window == null or Game.has(id):
		return
	var book := SecondHand.book(Game.extra, Time.get_date_string_from_system(), Game.look()["kind"], Game.has)
	var cost := SecondHand.cost(id, book)
	if Game.coins < cost:
		Sfx.play("nope")
		_shelves.shake_purse()
		show_toast("Kolikot eivät riitä. Myy vaikka vanhoja vaatteita!")
	else:
		Game.coins -= cost
		book["hers"].erase(id)
		Game.add(id)
		Sfx.play("buy")
		show_toast(Items.ITEMS[id]["bought"])
	_fill_shop(index)


func _sell_used(id: String, index: int) -> void:
	if _window == null or not Game.has(id):
		return
	var book := SecondHand.book(Game.extra, Time.get_date_string_from_system(), Game.look()["kind"], Game.has)
	var paid := SecondHand.price(id)
	book["racks"].erase(id)
	book["hers"].push_front(id)
	Game.part_with(id, paid)
	Sfx.play("coin")
	show_toast("Sait yhden kolikon!" if paid == 1 else "Sait %d kolikkoa!" % paid)
	_fill_shop(index)


func _put_on(id: String, index: int) -> void:
	if _window == null:
		return
	Game.wear(id)
	Sfx.play("blip")
	_fill_shop(index)


func _take_off(id: String, index: int) -> void:
	if _window == null:
		return
	Game.take_off(id)
	Sfx.play("blip")
	_fill_shop(index)


# ------------------------------------------------------------ coins, fish and effects

func _build_counters() -> void:
	_effects = HBoxContainer.new()
	_effects.position = Vector2(EDGE, EDGE)
	_effects.add_theme_constant_override("separation", 6)
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes.add_child(_effects)
	_coins = Counter.new("coin", Game.coins)
	_notes.add_child(_coins)
	_fish = Counter.new("fish", Game.fish_total())
	_notes.add_child(_fish)


func _refresh() -> void:
	var quiet := _window != null
	_coins.tell(Game.coins, quiet)
	_fish.tell(Game.fish_total(), quiet)
	_bar.show_things(Game.bar_items(), Game.bar_selected())


## One picture for each soda or lollipop still working.
func _refresh_effects() -> void:
	for child in _effects.get_children():
		_effects.remove_child(child)
		child.queue_free()
	for kind in EFFECT_ICONS:
		if Game.has_effect(kind):
			_effects.add_child(Effect.new(kind))
	_effects.reset_size()


## How many she has: it comes when the number changes.
class Counter extends PanelContainer:
	var _many := 0
	var _words: Label

	func _init(kind: String, many: int) -> void:
		_many = many
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", Style.note(2 if kind == "coin" else 9, 14.0, 6.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		row.add_child(Icon.new(kind, 40.0))
		_words = Style.words(str(many), Style.NAMES, true)
		row.add_child(_words)

	func tell(many: int, quiet: bool) -> void:
		if many == _many:
			return
		_many = many
		_words.text = str(many)
		if quiet:
			return
		reset_size()
		if visible and modulate.a > 0.9:
			Style.put(self, true)
			Style.go(self, COUNTED)
		else:
			Style.visit(self, COUNTED)


## What she has drunk or eaten that still works. The red ring round it burns down.
class Effect extends Control:
	var kind := ""
	var _whole := 60.0
	var _drawn := -1.0

	func _init(which: String) -> void:
		kind = which
		custom_minimum_size = Vector2(60.0, 60.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(_delta: float) -> void:
		var left: float = Game.effect_left(kind)
		_whole = maxf(_whole, left)
		if absf(left / _whole - _drawn) > 0.004:
			_drawn = left / _whole
			queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var middle := Vector2(30.0, 30.0)
		var disc := Ink.by_hand(Ink.egg(middle, Vector2(27.0, 27.0)), 0.8, 4)
		Ink.shadow(item, disc, Vector2(2.0, 4.0))
		Ink.cut_out(item, disc, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 8.0)
		Ink.ink(item, disc, Vector2.ZERO, 2.2)
		Icon.paint(self, EFFECT_ICONS[kind], Rect2(middle - Vector2.ONE * 18.0, Vector2.ONE * 36.0))
		var line := PackedVector2Array()
		var many := maxi(3, int(48.0 * _drawn))
		for k in many:
			line.append(middle + Vector2.UP.rotated(TAU * _drawn * k / (many - 1.0)) * 22.0)
		Ink.stroke(item, line, 5.0, Style.CHOSEN, 5)


# ------------------------------------------------------------ what she can press

## Shows the "press a button" line. Text that starts with "[E]" gets the
## square button's picture in place of those letters. "[U]" at the end adds the
## button that opens the lures.
func _set_prompt(text: String) -> void:
	if text == "":
		Style.put(_prompt_box, false)
		return
	_prompt_more.visible = text.ends_with("[U]")
	text = text.trim_suffix("[U]").strip_edges(false, true)
	_prompt_button.visible = text.begins_with("[E]")
	_prompt.text = text.trim_prefix("[E]").strip_edges() if _prompt_button.visible else text
	_fit(_prompt_box)
	if not _prompt_box.visible:
		Style.come(_prompt_box)


func _build_prompt() -> void:
	_prompt_box = _strip(_notes, Control.PRESET_CENTER_BOTTOM, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_prompt_box.add_child(row)
	_prompt_button = Icon.new("ps_square", 40.0)
	row.add_child(_prompt_button)
	_prompt = Style.words("", Style.BODY + 2)
	row.add_child(_prompt)
	_prompt_more = HBoxContainer.new()
	_prompt_more.add_theme_constant_override("separation", 6)
	row.add_child(_prompt_more)
	var between := Control.new()
	between.custom_minimum_size.x = 8.0
	_prompt_more.add_child(between)
	_prompt_more.add_child(Icon.new("ps_up", 40.0))
	_prompt_more.add_child(Icon.new("lure_fly", 40.0))


## What she is doing now: one of GUIDES, or "" on foot. Its row of buttons is
## there for a while the first few times, unless she has `known` it for long.
func show_guide(kind: String, known := false) -> void:
	var same := kind == _guide
	_guide = kind
	# Nothing to read while she flies.
	_task_box.visible = has_tasks() and kind != "rocket"
	_effects.visible = kind != "rocket"
	# In the rocket, the rover, on the bike and on the sled she cannot eat or shoot, so the bar goes away.
	_bar.visible = kind in ["", "boat", "surf"]
	if same:
		return
	Style.put(_hint_box, false)
	for which in _guides:
		Style.put(_guides[which], false)
	if kind != "" and not known and _helps(kind):
		Style.visit(_guides[kind], HELP)


## Whether she still gets the row of buttons for this. It counts the times.
func _helps(kind: String) -> bool:
	if typeof(Game.extra.get("helped")) != TYPE_DICTIONARY:
		Game.extra["helped"] = {}
	var times := int(Game.extra["helped"].get(kind, 0))
	Game.extra["helped"][kind] = times + 1
	return times < HELPED


## A strip of paper along the bottom: pictures of buttons and what they do.
func _guide_box(guide: Array) -> PanelContainer:
	var box := _strip(_notes, Control.PRESET_CENTER_BOTTOM, 5)
	box.add_theme_stylebox_override("panel", Style.note(5, 18.0, 6.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	box.add_child(row)
	for k in guide.size():
		row.add_child(Icon.new(guide[k][0], 34.0))
		if guide[k][1] != "":
			row.add_child(Style.words(guide[k][1], Style.SMALL))
			if k < guide.size() - 1:
				var between := Control.new()
				between.custom_minimum_size.x = 14.0
				row.add_child(between)
	return box


# ------------------------------------------------------------ putting paper in its place

## A strip of paper in the middle of the top or the bottom edge. It is as wide as what is on it.
func _strip(parent: Control, where: Control.LayoutPreset, number: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Style.note(number, 22.0, 8.0))
	box.visible = false
	parent.add_child(box)
	_hold(box, where)
	return box


func _hold(box: Control, where: Control.LayoutPreset) -> void:
	box.set_anchors_preset(where)
	var top := where in [Control.PRESET_CENTER_TOP, Control.PRESET_TOP_RIGHT]
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN if where == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	box.offset_left = -EDGE if where == Control.PRESET_TOP_RIGHT else 0.0
	box.offset_right = box.offset_left
	box.offset_top = EDGE if top else -EDGE
	box.offset_bottom = box.offset_top


## It is only as big as what is on it now, also when that has become shorter.
func _fit(box: Control) -> void:
	var up := box.offset_bottom if box.anchor_bottom == 1.0 else box.offset_top
	box.offset_left = -EDGE if box.anchor_left == 1.0 else 0.0
	box.offset_right = box.offset_left
	box.offset_top = up
	box.offset_bottom = up
