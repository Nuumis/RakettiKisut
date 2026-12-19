extends CanvasLayer
## Everything drawn on top of the 3D picture: coins and belongings, the snack
## bar, timers for soda and lollipop, the "press E" line, short messages, the
## shop windows and the pause menu.

const Pal := preload("res://scripts/pal.gd")
const Items := preload("res://scripts/items.gd")
const Icon := preload("res://scripts/icon.gd")
const Voices := preload("res://scripts/voices.gd")

## The button guide along the bottom: [button picture, what it does]. The
## pictures are PlayStation buttons whatever is used to play; the keyboard
## keys are listed in the pause menu.
const GUIDE := [["ps_cross", "hyppää"], ["ps_square", "käytä"], ["ps_circle", "juokse"],
		["ps_triangle", "syö"], ["ps_l1", ""], ["ps_r1", "valitse"]]
## The same while she is flying the rocket.
const FLIGHT_GUIDE := [["ps_stick_l", "lennä"], ["ps_stick_r", "käänny"], ["ps_cross", "ylös"],
		["ps_circle", "nopeammin"], ["ps_square", "laskeudu"]]
## ...while she is sledding, and while she is in a boat.
const SLED_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_cross", "hyppää"], ["ps_circle", "kovempaa"], ["ps_square", "takaisin maahan"]]
const BOAT_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_square", "kalasta tai maihin"], ["ps_cross", "hyppää veteen"]]
const ROVER_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_cross", "hyppää"], ["ps_triangle", "tööttää"], ["ps_square", "nouse pois"]]
const BIKE_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_circle", "kovempaa"], ["ps_cross", "hyppää"], ["ps_triangle", "voltti ilmassa"], ["ps_square", "nouse pois"]]
const MY_BIKE_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_circle", "kovempaa"], ["ps_cross", "hyppää"], ["ps_triangle", "temppu"], ["ps_square", "nouse pois"]]
## ...and while she builds on the cube planet.
const BUILD_GUIDE := [["ps_l1", ""], ["ps_r1", "valitse"], ["ps_square", "laita"], ["ps_triangle", "väri"], ["ps_cross", "hyppää"], ["ps_up", "lopeta"]]
const SURF_GUIDE := [["ps_stick_l", "ohjaa"], ["ps_circle", "nopeammin"], ["ps_cross", "hyppää"], ["ps_square", "pois laudalta"]]
const HINT_TWO_LINES := "Näppäimistö: W A S D liiku · Hiiri katso · Välilyönti hyppää · Shift juokse\nE käytä · F syö, kutsu, ammu tai rakenna valitulla · Q ja R valitse · 1–9 syö suoraan · U uistimet · Rulla zoomaa · Esc tauko\nRaketti: W A S D lennä · Hiiri käänny · Välilyönti ylös · Shift nopeammin · E laskeudu\nIlmassa: hyppynappi tekee kuperkeikan, Shift syöksyn · Rakettireppu ja siivet: pidä hyppynappi pohjassa"
## Which picture stands for each effect in the timers at the top.
const EFFECT_ICONS := {"jump": "soda", "glow": "lollipop"}
## A shop window shows at most this many rows before it starts to scroll.
const ROWS_SHOWN := 5
const ROW_HEIGHT := 72.0

var _root: Control
var _coins: Label
var _fish: Label
var _rod_icon: Control
var _effects_row: HBoxContainer
var _effect_clocks := {}  # effect name -> the Label showing its time left
var _bar_column: VBoxContainer
var _bar_box: PanelContainer
var _bar_row: HBoxContainer
var _bar_name: Label
var _prompt_box: PanelContainer
var _prompt: Label
var _prompt_button: Control
var _toast_box: PanelContainer
var _toast: Label
var _toast_tween: Tween

## The open shop window or pause menu, if there is one.
var _window: Control
var _greeting: AudioStream  # what the shopkeeper says when the shop opens
var _window_kind := ""
var _shop_kind := ""
var _tab := 0
var _list: VBoxContainer
var _rows: VBoxContainer
var _scroll: ScrollContainer  # the list the rows are in
var _buttons: Array[Button] = []
var _music_button: Button
## The dialogue box: who is talking, the lines still to come, and what to do after.
var _talk_box: PanelContainer
var _talk_name: Label
var _talk_text: Label
var _talk_lines: Array = []
var _talk_done: Callable
## Which row of buttons is on the screen (show_guide); "" when she is on foot.
var _guide := ""
## The second button of the "press a button" line, e.g. for the lures at the water.
var _prompt_more: HBoxContainer
## The task list in the top right corner.
var _task_box: PanelContainer
var _task_list: VBoxContainer
var _guides := {}  # "rocket", "sled", "boat", "surf", "rover", "bike", "my_bike" or "build" -> its row of buttons
var _hint_box: PanelContainer
## The clock of the sled race (show_race), and big letters in the middle (show_big).
var _race_box: PanelContainer
var _race: Label
var _big: Label
var _big_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_theme()
	add_child(_root)

	_build_status()
	_build_bar()
	_prompt_box = _banner(false)
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 10)
	_prompt_box.add_child(prompt_row)
	_prompt_button = _icon(prompt_row, "ps_square", 34.0)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 26)
	prompt_row.add_child(_prompt)
	_prompt_more = HBoxContainer.new()
	_prompt_more.add_theme_constant_override("separation", 8)
	prompt_row.add_child(_prompt_more)
	_icon(_prompt_more, "ps_up", 34.0)
	var more := Label.new()
	more.add_theme_font_size_override("font_size", 20)
	more.text = "uistimet"
	_prompt_more.add_child(more)
	_prompt_more.visible = false
	_toast_box = _banner(true)
	_toast = _banner_label(_toast_box, 26)
	_build_hint()
	for pair in [["rocket", FLIGHT_GUIDE], ["sled", SLED_GUIDE], ["boat", BOAT_GUIDE], ["surf", SURF_GUIDE], ["rover", ROVER_GUIDE], ["bike", BIKE_GUIDE], ["my_bike", MY_BIKE_GUIDE], ["build", BUILD_GUIDE]]:
		_guides[pair[0]] = _guide_box(pair[1])
		_guides[pair[0]].visible = false
	_build_talk()
	_build_tasks()
	_build_race()
	# A message is there for a few seconds only, so it goes on top of the task list.
	_root.move_child(_toast_box.get_parent(), -1)

	Game.changed.connect(_refresh)
	Game.effects_changed.connect(_refresh_effects)
	Game.toast.connect(show_toast)
	Game.prompt_changed.connect(_set_prompt)
	Game.shop_requested.connect(open_shop)
	Sfx.music_changed.connect(_on_music_changed)
	_refresh()
	_refresh_effects()


func _process(delta: float) -> void:
	# A long action bar would run under the "press a button" line, which then moves up.
	if _prompt_box.visible:
		var crowded := _bar_column.visible and _bar_box.visible and _bar_box.get_global_rect().end.x > _prompt_box.global_position.x - 8.0
		var holder: Control = _prompt_box.get_parent()
		holder.offset_top = -244.0 if crowded else -150.0
		holder.offset_bottom = -172.0 if crowded else -78.0
	if _window_kind == "book" and _scroll != null:
		# Nothing in the fish book can be chosen, so up and down move the list itself.
		_scroll.scroll_vertical += roundi(Input.get_axis("ui_up", "ui_down") * 420.0 * delta)
	for kind in _effect_clocks:
		var seconds := int(ceilf(Game.effect_left(kind)))
		var clock: Label = _effect_clocks[kind]
		@warning_ignore("integer_division")
		clock.text = "%d:%02d" % [seconds / 60, seconds % 60]


func _unhandled_input(event: InputEvent) -> void:
	if _talk_box.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			_next_line()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if _window != null:
			close_window()
		else:
			open_pause()
		get_viewport().set_input_as_handled()
	elif _window == null and not Game.building and event.is_action_pressed("lures") and _may_change_lure():
		open_lures()
		get_viewport().set_input_as_handled()
	elif _window != null and event.is_action_pressed("back"):
		close_window()
		get_viewport().set_input_as_handled()
	elif _window_kind == "shop" and Items.SHOPS[_shop_kind].get("clothes", false) 			and (event.is_action_pressed("bar_prev") or event.is_action_pressed("bar_next")):
		# L1 / R1 move between the clothes racks.
		var step := -1 if event.is_action_pressed("bar_prev") else 1
		_tab = posmod(_tab + step, Items.WARDROBE.size())
		_scroll = null
		_fill_shop(_tab)
		Sfx.play("blip")
		get_viewport().set_input_as_handled()


## Shows a message at the top of the screen. Longer messages stay up longer,
## at a pace a child who is still learning to read can keep up with.
func show_toast(text: String) -> void:
	_narrate(text)
	_toast.text = text
	_toast_box.visible = true
	_toast_box.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(clampf(0.14 * text.length(), 2.6, 9.0))
	_toast_tween.tween_property(_toast_box, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_toast_box.hide)


## Reads a message aloud, unless somebody is talking to her just then. `at_once`
## cuts off the message before it, for words that must come on time.
func _narrate(text: String, at_once := false) -> void:
	if _talk_box.visible:
		return
	var words := Voices.find(Voices.NARRATOR, text)
	if words == null:
		return
	if at_once:
		Sfx.speak(words)
	else:
		Sfx.speak_next(words)


## The clock of the sled race and what she has got so far, at the top of the
## screen. "" takes it away. It turns red when time is running out.
func show_race(text: String, hurry := false) -> void:
	_race_box.visible = text != ""
	_race.text = text
	_race.add_theme_color_override("font_color", Pal.SCARLET if hurry else Pal.COFFEE)


## Big letters in the middle of the screen for a moment: 3, 2, 1, NYT!
func show_big(text: String) -> void:
	_narrate(text, true)
	_big.text = text
	_big.visible = true
	_big.modulate.a = 1.0
	_big.pivot_offset = _root.size * 0.5
	_big.scale = Vector2.ONE * 1.5
	if _big_tween != null:
		_big_tween.kill()
	_big_tween = create_tween()
	_big_tween.tween_property(_big, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_big_tween.tween_interval(0.45)
	_big_tween.tween_property(_big, "modulate:a", 0.0, 0.25)
	_big_tween.tween_callback(_big.hide)


func _build_race() -> void:
	_race_box = _banner(true)
	_race_box.get_parent().offset_top = 8.0
	_race_box.get_parent().offset_bottom = 70.0
	_race_box.add_theme_stylebox_override("panel", _box(Pal.LEMON, Pal.COFFEE, 4, 16, 9))
	_race = _banner_label(_race_box, 28)
	_big = Label.new()
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.offset_bottom = -160.0
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.add_theme_font_size_override("font_size", 110)
	_big.add_theme_color_override("font_color", Pal.SCARLET)
	_big.add_theme_color_override("font_outline_color", Pal.LEMON)
	_big.add_theme_constant_override("outline_size", 34)
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.visible = false
	_root.add_child(_big)


## Shows a little conversation: `lines` one at a time in a box, with the
## speaker's name. □ (or ✕, Enter) shows the next line; after the last one
## the box closes and `done` is called. The world waits meanwhile.
func say(speaker: String, lines: Array, done := Callable()) -> void:
	if lines.is_empty():
		return
	_talk_lines = lines.duplicate()
	_talk_done = done
	_talk_name.text = speaker
	_talk_box.visible = true
	Game.set_ui_open(true)
	Game.set_prompt("")
	_next_line()


func _next_line() -> void:
	Sfx.hush()
	if _talk_lines.is_empty():
		_talk_box.visible = false
		Game.set_ui_open(false)
		if _talk_done.is_valid():
			_talk_done.call()
		return
	_talk_text.text = _talk_lines.pop_front()
	var words := Voices.find(_talk_name.text, _talk_text.text)
	if words != null:
		Sfx.speak(words, Voices.pitch(_talk_name.text))
	else:
		Sfx.play("blip", -6.0, randf_range(0.9, 1.15))


## Fills the task list in the corner: each entry is [text, done]. An empty
## list hides it.
func set_tasks(title: String, entries: Array) -> void:
	for child in _task_list.get_children():
		_task_list.remove_child(child)
		child.queue_free()
	_task_box.visible = not entries.is_empty()
	if entries.is_empty():
		return
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 20)
	_task_list.add_child(heading)
	for entry in entries:
		var line := Label.new()
		line.text = ("✔  " if entry[1] else "•  ") + String(entry[0])
		line.add_theme_font_size_override("font_size", 17)
		if entry[1]:
			line.modulate.a = 0.55
		_task_list.add_child(line)


func _build_talk() -> void:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -270.0
	holder.offset_bottom = -90.0
	_root.add_child(holder)
	_talk_box = PanelContainer.new()
	_talk_box.custom_minimum_size = Vector2(720.0, 0.0)
	_talk_box.visible = false
	holder.add_child(_talk_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_talk_box.add_child(column)
	_talk_name = Label.new()
	_talk_name.add_theme_font_size_override("font_size", 22)
	_talk_name.add_theme_color_override("font_color", Pal.SCARLET)
	column.add_child(_talk_name)
	_talk_text = Label.new()
	_talk_text.add_theme_font_size_override("font_size", 26)
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.custom_minimum_size = Vector2(680.0, 70.0)
	column.add_child(_talk_text)
	var hint := HBoxContainer.new()
	hint.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(hint)
	_icon(hint, "ps_square", 24.0)
	var more := Label.new()
	more.text = "jatka"
	more.add_theme_font_size_override("font_size", 16)
	hint.add_child(more)


func _build_tasks() -> void:
	_task_box = PanelContainer.new()
	_task_box.add_theme_stylebox_override("panel", _box(Color(Pal.LEMON, 0.92), Pal.COFFEE, 3, 14, 10))
	_task_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_task_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_task_box.offset_right = -18.0
	_task_box.offset_left = -18.0
	_task_box.offset_top = 16.0
	_task_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_box.visible = false
	_root.add_child(_task_box)
	_task_list = VBoxContainer.new()
	_task_list.add_theme_constant_override("separation", 2)
	_task_box.add_child(_task_list)


## Opens a shop window. `kind` is one of the shops in items.gd, or "wardrobe"
## for the coat rack.
func open_shop(kind: String) -> void:
	if _window != null or not Items.SHOPS.has(kind):
		return
	_shop_kind = kind
	_tab = 0
	_open_window("shop")
	_fill_shop(-1)
	Sfx.play("open")
	var keeper: String = Items.SHOPS[kind]["title"]
	_greeting = Voices.find(keeper, Items.SHOPS[kind]["greeting"])
	if _greeting != null:
		Sfx.speak(_greeting, Voices.pitch(keeper))


func open_pause() -> void:
	if _window != null:
		return
	_open_window("pause")
	get_tree().paused = true
	# The girl stops updating the "press E" line while paused, so clear it here.
	Game.set_prompt("")
	_heading("Tauko")
	var resume := _button("Jatka peliä", close_window)
	_button("Tallenna", func() -> void:
		if _save_all():
			Sfx.play("coin")
			show_toast("Peli tallennettu!")
		else:
			Sfx.play("nope"))
	var change := _button("Vaihda tallennusta", Callable())
	change.pressed.connect(func() -> void:
		if not _may_leave(change, "Peli ei tallentunut. Vaihda silti"):
			return
		get_tree().paused = false
		Game.set_ui_open(false)
		Game.slot = -1
		Sfx.hush()
		get_tree().reload_current_scene())
	_music_button = _button(_music_label(), Sfx.toggle_music)
	# All on one line, so that the menu is not too high for the screen.
	var fishing := HBoxContainer.new()
	fishing.add_theme_constant_override("separation", 10)
	_list.add_child(fishing)
	for pair in [["Kalakirja", open_book], ["Uistimet", open_lures], ["Grafiikka", open_graphics]]:
		var open: Callable = pair[1]
		var button := _button(pair[0], func() -> void:
			close_window()
			open.call())
		button.reparent(fishing)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("Koko näyttö päälle tai pois  (F11)", Controls.toggle_fullscreen)
	_friend_buttons()
	if not Controls.in_browser:  # (there she just closes the page: everything is saved as it happens)
		var leave := _button("Tallenna ja lopeta", Callable())
		leave.pressed.connect(func() -> void:
			if _may_leave(leave, "Peli ei tallentunut. Lopeta silti"):
				get_tree().quit())
	_secrets_line()
	var help := Label.new()
	help.text = HINT_TWO_LINES
	help.add_theme_font_size_override("font_size", 15)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.modulate.a = 0.8
	_list.add_child(help)
	resume.grab_focus()
	Sfx.play("open")


## Two players on two screens (twin.gd): asking another player in, and what there
## is to do when she is there.
func _friend_buttons() -> void:
	if Controls.in_browser:
		return
	if Twin.role == Twin.Role.ALONE:
		_button("Kutsu kaveri pelaamaan toiselle näytölle", func() -> void:
			var works: bool = Twin.invite()
			close_window()
			show_toast("Toinen peli avautuu ihan kohta!" if works else "Toinen peli ei auennut."))
		return
	# Both on one line, so that the menu is not too high for the screen.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_list.add_child(row)
	var buttons: Array[Button] = []
	if Twin.is_playing():
		buttons.append(_button("Mene kaverin luo", func() -> void:
			close_window()
			Twin.go_to_friend()))
	if Twin.with_friend():
		buttons.append(_button("Vaihda ohjaimet", func() -> void:
			close_window()
			Twin.swap_pads()
			show_toast("Ohjaimet vaihtuivat!")))
	for button in buttons:
		button.reparent(row)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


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
	Sfx.play("nope")
	return false


## How many of the hidden things (secrets.gd) she has found, on this planet and in all.
func _secrets_line() -> void:
	var space := get_tree().root.find_child("Space", true, false)
	if space == null:
		return
	var here := Vector2i.ZERO
	var everywhere := Vector2i.ZERO
	for land in space.lands:
		if land.secrets != null:
			var score: Vector2i = land.secrets.score()
			everywhere += score
			if land == space.here:
				here = score
	var line := Label.new()
	line.text = "Löydetyt piilot: täällä %d/%d · kaikkiaan %d/%d" % [here.x, here.y, everywhere.x, everywhere.y]
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 18)
	_list.add_child(line)


## The fish book: every kind of fish, how many she has caught and where it
## lives. Kinds she has not caught yet are a mystery.
func open_book() -> void:
	if _window != null:
		return
	_open_window("book")
	get_tree().paused = true
	_heading("Kalakirja")
	var book := Game.caught()
	_start_rows(Items.FISH.size())
	for id in Items.FISH:
		var got := int(book.get(id, 0))
		var places := []
		for water in Items.FISH[id]["waters"]:
			if Items.FISH[id]["waters"][water] >= 1.0:
				places.append(Items.WATER_NAMES[water])
		var where := ", ".join(places) if not places.is_empty() else "missä vain, hyvin harvoin"
		var title: String = Items.ITEMS[id]["name"] if got > 0 else "???"
		var detail := ("Saatu %d · %s" % [got, where]) if got > 0 else "Vielä saamatta · " + where
		var row := _row(id if got > 0 else "mystery", title, detail, "", "")
		row.visible = false
	var done := _button("Sulje", close_window)
	done.grab_focus()
	Sfx.play("open")


## The lures she owns: she picks the one on her line, or takes it off. Opened
## from the pause menu, or with U or the up arrow of the controller.
func open_lures() -> void:
	if _window != null:
		return
	_open_window("lures")
	get_tree().paused = true
	Game.set_prompt("")
	_fill_lures()
	Sfx.play("open")


func _fill_lures() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_heading("Uistimet")
	var owned := []
	for id in Items.ITEMS:
		if Items.ITEMS[id].has("lure") and Game.has(id):
			owned.append(id)
	_start_rows(maxi(owned.size() + 1, 2))
	for id in [""] + owned:
		var in_use: bool = Game.lure() == id
		var pick: Button
		if id == "":
			pick = _row("no_lure", "Ei uistinta", "Pelkkä koukku ja koho.", "", "Käytössä" if in_use else "Ota pois")
		else:
			pick = _row(id, Items.ITEMS[id]["name"], Items.ITEMS[id].get("desc", ""), "", "Käytössä" if in_use else "Käytä")
		pick.disabled = in_use
		pick.pressed.connect(_use_lure.bind(id))
		_buttons.append(pick)
	if owned.is_empty():
		var none := Label.new()
		none.text = "Sinulla ei ole vielä uistimia. Tavarakaupasta saa!"
		none.custom_minimum_size = Vector2(0.0, ROW_HEIGHT - 10.0)
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rows.add_child(none)
	_buttons.append(_button("Sulje", close_window))
	_shop_guide(false)
	_buttons[-1].grab_focus()


func _use_lure(id: String) -> void:
	if _window == null:
		return
	Game.set_lure(id)
	Sfx.play("blip")
	_fill_lures()  # and the next press closes the window


## The lures can be changed whenever she is on foot or in a boat, but not while a fish is pulling.
func _may_change_lure() -> bool:
	if Game.best_rod() == "" or not _guide in ["", "boat"] or get_tree().paused:
		return false
	var space := get_tree().root.find_child("Space", true, false)
	return space != null and space.fishing.state in [space.fishing.State.IDLE, space.fishing.State.WAIT]


## How the world is drawn (looks.gd). The window stands at the side, so that she
## sees each look behind it as soon as she picks it.
func open_graphics() -> void:
	if _window != null:
		return
	var looks: Node = get_tree().root.find_child("Looks", true, false)
	if looks == null:
		return
	_open_window("graphics")
	_window.anchor_right = 0.0
	_window.offset_left = 20.0
	_window.offset_right = 500.0
	_window.get_child(0).custom_minimum_size.x = 480.0
	get_tree().paused = true
	Game.set_prompt("")
	_heading("Grafiikka")
	var about := Label.new()
	var styles := _choices(looks.LOOKS.keys(), func(id: String) -> String: return looks.LOOKS[id]["title"], 1)
	_list.add_child(about)
	var sub := Label.new()
	sub.text = "Pikselit"
	sub.add_theme_font_size_override("font_size", 28)
	_list.add_child(sub)
	var sizes := _choices(looks.PIXELS.keys(), func(id: String) -> String: return looks.PIXELS[id][0], 2)
	var show_chosen := func() -> void:
		for id in styles:
			styles[id].set_pressed_no_signal(id == looks.look_name)
		for id in sizes:
			sizes[id].set_pressed_no_signal(id == looks.pixels)
		about.text = looks.LOOKS[looks.look_name]["about"]
	for id in styles:
		styles[id].pressed.connect(func() -> void:
			looks.choose(id)
			show_chosen.call()
			Sfx.play("blip"))
	for id in sizes:
		sizes[id].pressed.connect(func() -> void:
			looks.choose_pixels(id)
			show_chosen.call()
			Sfx.play("blip"))
	show_chosen.call()
	_buttons.append(_button("Sulje", close_window))
	_shop_guide(false)
	styles[looks.look_name].grab_focus()
	Sfx.play("open")


## Buttons, some in a row, of which one is chosen: id -> Button.
func _choices(ids: Array, title: Callable, in_a_row: int) -> Dictionary:
	var grid := GridContainer.new()
	grid.columns = in_a_row
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	var made := {}
	for id in ids:
		var button := Button.new()
		button.text = title.call(id)
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(0.0, 48.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)
		made[id] = button
		_buttons.append(button)
	return made


func close_window() -> void:
	if _window == null:
		return
	Sfx.cut_short(_greeting)
	_greeting = null
	_window.queue_free()
	_window = null
	_list = null
	_rows = null
	_scroll = null
	_music_button = null
	_buttons.clear()
	if _window_kind in ["pause", "book", "lures", "graphics"]:
		get_tree().paused = false
	_window_kind = ""
	Game.set_ui_open(false)
	Controls.capture()
	Sfx.play("close")


# ---------------------------------------------------------------- windows

func _open_window(kind: String) -> void:
	_window_kind = kind
	Game.set_ui_open(true)
	Controls.release()
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(holder)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680.0, 0.0)
	holder.add_child(panel)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	panel.add_child(_list)
	_window = holder


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 38)
	_list.add_child(label)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 48.0)
	if action.is_valid():
		button.pressed.connect(action)
	_list.add_child(button)
	return button


func _music_label() -> String:
	return "Musiikki: päällä" if Sfx.music_on else "Musiikki: pois"


func _on_music_changed(_on: bool) -> void:
	if is_instance_valid(_music_button):
		_music_button.text = _music_label()


## Rebuilds the shop window from scratch (after every purchase, so numbers are
## always right) and puts the keyboard focus back on button number `focus_index`.
func _fill_shop(focus_index: int) -> void:
	if _window == null or _list == null:
		return
	# How far the list was scrolled, so that it does not jump after a purchase.
	var scrolled := _scroll.scroll_vertical if _scroll != null else 0
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	var shop: Dictionary = Items.SHOPS[_shop_kind]

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	_list.add_child(top)
	var title := Label.new()
	title.text = shop["title"]
	title.add_theme_font_size_override("font_size", 36)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_icon(top, "coin", 36.0)
	var purse := Label.new()
	purse.text = str(Game.coins)
	purse.add_theme_font_size_override("font_size", 30)
	top.add_child(purse)

	var greeting := Label.new()
	greeting.text = shop["greeting"]
	_list.add_child(greeting)

	if shop.get("clothes", false):
		_fill_clothes(shop.get("owned_only", false))
	else:
		_fill_goods(shop)
	_buttons.append(_button("Sulje", close_window))
	_shop_guide(shop.get("clothes", false))

	# Put the keyboard focus back where it was. If that button is now greyed
	# out, go to "Sulje" and never to another row: a child tapping Enter to
	# sell fish must not start buying candy by accident.
	var index := clampi(focus_index, 0, _buttons.size() - 1)
	if _buttons[index].disabled:
		index = _buttons.size() - 1
		if focus_index < 0:
			# Just opened: start on the first thing that can be pressed.
			for i in _buttons.size():
				if not _buttons[i].disabled:
					index = i
					break
	_buttons[index].grab_focus()
	if scrolled > 0:
		# The new list is not laid out yet, so its bar has no length. Give it plenty;
		# the list sets the right length itself this same frame and keeps the place.
		_scroll.get_v_scroll_bar().max_value = 100000.0
		_scroll.scroll_vertical = scrolled


## A row of controller buttons along the bottom of a shop window.
func _shop_guide(with_racks: bool) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	var pairs := [["ps_cross", ""], ["ps_square", "valitse    "], ["ps_circle", "sulje    "]]
	if with_racks:
		pairs.append_array([["ps_l1", ""], ["ps_r1", "hylly"]])
	for pair in pairs:
		_icon(row, pair[0], 26.0)
		if pair[1] != "":
			var label := Label.new()
			label.text = pair[1]
			label.add_theme_font_size_override("font_size", 16)
			row.add_child(label)


## An ordinary shop: things to buy, then things it buys from her.
func _fill_goods(shop: Dictionary) -> void:
	var sells: Array = shop.get("sells", [])
	# Of the things a shop buys, only those she has are listed, to keep it short.
	var buys: Array = []
	for id in shop.get("buys", []):
		if Game.count(id) > 0:
			buys.append(id)
	_start_rows(sells.size() + maxi(buys.size(), 1) if shop.has("buys") and not shop["buys"].is_empty() else sells.size())

	for id in sells:
		var item: Dictionary = Items.ITEMS[id]
		var already: bool = not item.get("stack", false) and Game.has(id)
		var cost := Game.price(id)
		var index := _buttons.size()
		if already and item.has("lure"):
			# A lure she owns: she picks which one to use here.
			var in_use: bool = Game.lure() == id
			var pick := _row(id, item["name"], item.get("desc", ""), "", "Käytössä" if in_use else "Käytä")
			pick.disabled = in_use
			pick.pressed.connect(func() -> void:
				Game.set_lure(id)
				Sfx.play("blip")
				_fill_shop(index))
			_buttons.append(pick)
			continue
		var action := "Osta"
		if already:
			action = "Ostettu"
		elif cost == 0:
			action = "Lahja"
		var buy := _row(id, item["name"], item.get("desc", ""), str(cost), action)
		buy.disabled = already
		buy.pressed.connect(_buy.bind(id, index))
		_buttons.append(buy)

	if shop.has("buys") and not shop["buys"].is_empty() and buys.is_empty():
		var nothing := Label.new()
		nothing.text = "Sinulla ei ole nyt myytävää. Kalat ja sienet kelpaavat!"
		nothing.custom_minimum_size = Vector2(0.0, ROW_HEIGHT - 10.0)
		nothing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rows.add_child(nothing)

	for id in buys:
		var item: Dictionary = Items.ITEMS[id]
		var have := Game.count(id)
		var each: int = item["sell"]
		var sell := _row(id, "%s  ×%d" % [item["name"], have], item.get("desc", ""), "+%d" % each, "Myy")
		sell.custom_minimum_size.x = 84.0
		sell.disabled = have <= 0
		sell.pressed.connect(_sell.bind(id, 1, _buttons.size()))
		_buttons.append(sell)
		# "Sell all" sits on the same line. It is always there, so nothing jumps
		# about under the mouse; it is greyed out when it would do nothing new.
		var sell_all := Button.new()
		sell_all.text = "Kaikki"
		sell_all.custom_minimum_size = Vector2(96.0, 46.0)
		sell_all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_all.disabled = have <= 1
		sell_all.pressed.connect(_sell.bind(id, have, _buttons.size()))
		sell.get_parent().add_child(sell_all)
		_buttons.append(sell_all)


## The clothes shop and the coat rack: one rack of clothes at a time, picked
## with the buttons along the top. With `owned_only` it shows just what she has.
func _fill_clothes(owned_only: bool) -> void:
	var racks := HBoxContainer.new()
	racks.add_theme_constant_override("separation", 8)
	_list.add_child(racks)
	for i in Items.WARDROBE.size():
		var rack := Button.new()
		rack.text = Items.WARDROBE[i][0]
		rack.toggle_mode = true
		rack.button_pressed = i == _tab
		rack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rack.custom_minimum_size = Vector2(0.0, 44.0)
		rack.pressed.connect(_show_rack.bind(i))
		racks.add_child(rack)
		_buttons.append(rack)

	var part: String = Items.WARDROBE[_tab][1]
	var ids: Array = []
	for id in Items.clothes_for(part):
		if Game.has(id) or not (owned_only or Items.ITEMS[id].get("gift", false)):
			ids.append(id)
	_start_rows(maxi(ids.size(), 1))
	if ids.is_empty():
		var none := Label.new()
		none.text = {"back": "Kukaan ei ole vielä selässäsi. Käy viidakossa!", "necklace": "Ei vielä koruja. Vaatekaupasta saa!"}.get(
				part, "Ei vielä vaatteita. Vaatekaupasta saa!")
		none.custom_minimum_size = Vector2(0.0, ROW_HEIGHT - 10.0)
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rows.add_child(none)

	for id in ids:
		var item: Dictionary = Items.ITEMS[id]
		var index := _buttons.size()
		var button: Button
		if not Game.has(id):
			button = _row(id, item["name"], "", str(Game.price(id)), "Osta")
			button.pressed.connect(_buy.bind(id, index))
		elif id == "monkey_pal":
			# (A friend and not a piece of clothing.)
			var along := Game.is_wearing(id)
			button = _row(id, item["name"], "Pikku-Uu on selässäsi." if along else "Pikku-Uu odottaa sinua.", "", "Laske alas" if along else "Ota selkään")
			button.pressed.connect((_take_off if along else _put_on).bind(id, index))
		elif Game.is_wearing(id):
			button = _row(id, item["name"], "Tämä on kaulassasi." if part == "necklace" else "Tämä on päälläsi.", "", "Riisu")
			button.pressed.connect(_take_off.bind(id, index))
		else:
			button = _row(id, item["name"], "Tämä on sinun.", "", "Pue")
			button.pressed.connect(_put_on.bind(id, index))
		_buttons.append(button)


## Starts the scrolling list that the rows go into, tall enough for `count`
## rows or for ROWS_SHOWN, whichever is fewer.
func _start_rows(count: int) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	# A row with two lines of words is 80 high with its gap. Where the list
	# scrolls, half a row shows at the bottom, so she sees that there is more.
	scroll.custom_minimum_size = Vector2(0.0, minf(count * 80.0, ROWS_SHOWN * ROW_HEIGHT))
	_list.add_child(scroll)
	_scroll = scroll
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows)


## One line of a shop: picture, name and a short line under it, price, and a
## button. Leave `detail` or `price` empty to leave that bit out.
func _row(icon_kind: String, title: String, detail: String, price: String, action: String) -> Button:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Pal.WHITE[0], Color(Pal.COFFEE, 0.45), 2, 12, 8))
	box.custom_minimum_size = Vector2(0.0, ROW_HEIGHT - 6.0)
	_rows.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_icon(row, icon_kind, 52.0)

	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 25)
	words.add_child(name_label)
	if detail != "":
		var detail_label := Label.new()
		detail_label.text = detail
		detail_label.add_theme_font_size_override("font_size", 16)
		detail_label.modulate.a = 0.8
		words.add_child(detail_label)

	if price != "":
		_icon(row, "coin", 30.0)
		var price_label := Label.new()
		price_label.text = price
		price_label.add_theme_font_size_override("font_size", 26)
		price_label.custom_minimum_size = Vector2(46.0, 0.0)
		row.add_child(price_label)

	var button := Button.new()
	button.text = action
	button.custom_minimum_size = Vector2(124.0, 46.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return button


func _show_rack(index: int) -> void:
	_tab = index
	_scroll = null  # another rack starts from the top
	_fill_shop(index)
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
	elif Game.fish_total() + Game.count("cooked_fish") > 0:
		Sfx.play("nope")
		show_toast("Kolikot eivät riitä. Myy kaloja kioskille!")
	else:
		Sfx.play("nope")
		show_toast("Kolikot eivät riitä. Mene ensin kalaan!")
	_fill_shop(index)


func _sell(id: String, amount: int, index: int) -> void:
	if _window == null:
		return
	var gain := Game.sell(id, amount)
	if gain > 0:
		Sfx.play("coin")
		show_toast("Sait yhden kolikon!" if gain == 1 else "Sait %d kolikkoa!" % gain)
	# When the last one is sold its row goes away: then on to "Sulje", so that
	# the next tap does not sell something else.
	_fill_shop(index if Game.count(id) > 0 else 999)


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


# ---------------------------------------------------------------- always on screen

## Top left: coins and fish, and next to them the timers for soda and lollipop.
func _build_status() -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(18.0, 16.0)
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top)

	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Pal.LEMON, Pal.COFFEE, 4, 16, 10))
	top.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_coins = _counter(row, "coin")
	_fish = _counter(row, "fish")
	_rod_icon = _icon(row, "rod", 36.0)

	_effects_row = HBoxContainer.new()
	_effects_row.add_theme_constant_override("separation", 10)
	top.add_child(_effects_row)


## Bottom left: the action bar with the things she carries. L1 and R1 at its
## ends move the choice; the name of the chosen thing shows above it.
func _build_bar() -> void:
	var column := VBoxContainer.new()
	_bar_column = column
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_left = 18.0
	column.offset_bottom = -72.0
	column.offset_top = -72.0
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	_bar_name = Label.new()
	_bar_name.add_theme_font_size_override("font_size", 20)
	_bar_name.add_theme_color_override("font_outline_color", Pal.LEMON)
	_bar_name.add_theme_constant_override("outline_size", 8)
	column.add_child(_bar_name)
	_bar_box = PanelContainer.new()
	_bar_box.add_theme_stylebox_override("panel", _box(Pal.LEMON, Pal.COFFEE, 4, 16, 8))
	_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_bar_box)
	_bar_row = HBoxContainer.new()
	_bar_row.add_theme_constant_override("separation", 8)
	_bar_box.add_child(_bar_row)


func _counter(parent: Control, kind: String) -> Label:
	_icon(parent, kind, 36.0)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 28)
	label.custom_minimum_size = Vector2(40.0, 0.0)
	parent.add_child(label)
	return label


func _icon(parent: Control, kind: String, side: float) -> Control:
	var icon := Icon.new()
	icon.kind = kind
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(icon)
	return icon


## A box centred across the screen: near the top for messages, near the bottom
## for the "press E" line.
func _banner(at_top: bool) -> PanelContainer:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if at_top:
		holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		holder.offset_top = 76.0
		holder.offset_bottom = 148.0
	else:
		holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		holder.offset_top = -150.0
		holder.offset_bottom = -78.0
	_root.add_child(holder)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	holder.add_child(box)
	return box


func _banner_label(box: PanelContainer, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	box.add_child(label)
	return label


## Shows or hides the buttons for flying the rocket, in place of the usual ones.
func show_guide(kind: String) -> void:
	_guide = kind
	for which in _guides:
		_guides[which].visible = which == kind
	if _hint_box != null:
		_hint_box.visible = kind == "" and _hint_box.modulate.a > 0.0
	# In the rocket, the rover, on the bike and on the sled she cannot eat or shoot, so the bar goes away.
	_bar_column.visible = kind in ["", "boat", "surf"]


## The list of buttons along the bottom, which fades away after a while.
func _build_hint() -> void:
	_hint_box = _guide_box(GUIDE)
	var fade := create_tween()
	fade.tween_interval(40.0)
	fade.tween_property(_hint_box, "modulate:a", 0.0, 2.0)
	fade.tween_callback(_hint_box.hide)


## A strip along the bottom of the screen: pictures of buttons and what they do.
func _guide_box(guide: Array) -> PanelContainer:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -58.0
	holder.offset_bottom = -12.0
	_root.add_child(holder)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _box(Color(Pal.LEMON, 0.82), Color(Pal.COFFEE, 0.5), 2, 12, 8))
	holder.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for pair in guide:
		_icon(row, pair[0], 28.0)
		if pair[1] != "":
			var label := Label.new()
			label.text = pair[1] + "    "
			label.add_theme_font_size_override("font_size", 17)
			row.add_child(label)
	return box


## Shows the "press a button" line. Text that starts with "[E]" gets the
## square button's picture in place of those letters. "[U]" at the end adds the
## button that opens the lures.
func _set_prompt(text: String) -> void:
	_prompt_more.visible = text.ends_with("[U]")
	text = text.trim_suffix("[U]").strip_edges(false, true)
	_prompt_button.visible = text.begins_with("[E]")
	_prompt.text = text.trim_prefix("[E]").strip_edges() if _prompt_button.visible else text
	_prompt_box.visible = text != ""


func _refresh() -> void:
	_coins.text = str(Game.coins)
	_fish.text = str(Game.fish_total())
	_rod_icon.visible = Game.best_rod() != ""

	# The action bar shows what she carries; the chosen one has a red frame.
	for child in _bar_row.get_children():
		_bar_row.remove_child(child)
		child.queue_free()
	var carrying := Game.bar_items()
	var chosen := Game.bar_selected()
	_bar_box.visible = not carrying.is_empty()
	_bar_name.visible = not carrying.is_empty()
	if carrying.is_empty():
		return
	_icon(_bar_row, "ps_l1", 34.0)
	for i in carrying.size():
		var id: String = carrying[i]
		var slot := PanelContainer.new()
		var picked := id == chosen
		slot.add_theme_stylebox_override("panel", _box(Pal.WHITE[0] if picked else Color(Pal.WHITE[0], 0.0),
				Pal.SCARLET if picked else Color(Pal.COFFEE, 0.0), 3, 10, 3))
		_bar_row.add_child(slot)
		var inside := HBoxContainer.new()
		inside.add_theme_constant_override("separation", 2)
		slot.add_child(inside)
		_icon(inside, id, 38.0)
		var count := Label.new()
		count.text = "" if Items.ITEMS[id].get("tool", false) else str(Game.count(id))
		count.add_theme_font_size_override("font_size", 18)
		count.size_flags_vertical = Control.SIZE_SHRINK_END
		inside.add_child(count)
	_icon(_bar_row, "ps_r1", 34.0)
	var verb := "syö"
	if Items.ITEMS[chosen].get("tool", false):
		verb = Items.ITEMS[chosen].get("verb", "kutsu") if Items.ITEMS[chosen].get("gadget", false) else "ammu"
		if Items.ITEMS[chosen].has("wear"):
			verb = "pois selästä" if Game.is_wearing(chosen) else "selkään"
	_bar_name.text = "%s   (△ %s)" % [Items.ITEMS[chosen]["name"], verb]


## The timers at the top: one for each soda or lollipop still working.
func _refresh_effects() -> void:
	for child in _effects_row.get_children():
		_effects_row.remove_child(child)
		child.queue_free()
	_effect_clocks.clear()
	for kind in EFFECT_ICONS:
		if not Game.has_effect(kind):
			continue
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", _box(Pal.LEMON, Pal.COFFEE, 4, 16, 8))
		_effects_row.add_child(pill)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		pill.add_child(row)
		_icon(row, EFFECT_ICONS[kind], 34.0)
		var clock := Label.new()
		clock.add_theme_font_size_override("font_size", 24)
		clock.custom_minimum_size = Vector2(52.0, 0.0)
		row.add_child(clock)
		_effect_clocks[kind] = clock


# ---------------------------------------------------------------- look and feel

static func _box(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style


static func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", Pal.COFFEE)
	theme.set_stylebox("panel", "PanelContainer", _box(Pal.LEMON, Pal.COFFEE, 4, 18, 18))

	var normal := _box(Pal.WILLOW, Pal.COFFEE, 3, 12, 8)
	normal.content_margin_left = 18.0
	normal.content_margin_right = 18.0
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Pal.CLOVER[0]
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Pal.TURF
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Pal.CREAM[1]
	disabled.border_color = Color(Pal.COFFEE, 0.35)
	var focus := _box(Color(0.0, 0.0, 0.0, 0.0), Pal.SCARLET, 4, 12, 8)
	focus.draw_center = false
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("hover_pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_color("font_color", "Button", Pal.COFFEE)
	theme.set_color("font_hover_color", "Button", Pal.COFFEE)
	theme.set_color("font_focus_color", "Button", Pal.COFFEE)
	theme.set_color("font_pressed_color", "Button", Pal.LEMON)
	theme.set_color("font_hover_pressed_color", "Button", Pal.LEMON)
	theme.set_color("font_disabled_color", "Button", Color(Pal.COFFEE, 0.45))
	theme.set_font_size("font_size", "Button", 22)
	return theme
