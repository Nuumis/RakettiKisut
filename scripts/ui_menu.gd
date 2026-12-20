extends Control
## The windows that are one page of paper: the pause menu, what each button does,
## and how the world is painted. hud.gd makes this, sets `hud` and calls one of
## the open_...() functions.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Block := preload("res://scripts/ui_button.gd")
const MusicButton := preload("res://scripts/music_button.gd")
const THUMBS := preload("res://ui/looks.png")

## What the buttons do, for each thing she can do: the picture of it, its name, and
## rows of [what happens, the buttons of a controller, the keys].
const PAGES := [
	["boots_red", "Jalan", [
		["liiku", ["ps_stick_l"], ["W", "A", "S", "D"]], ["katso", ["ps_stick_r"], ["Hiiri"]],
		["hyppää", ["ps_cross"], ["Välilyönti"]], ["juokse", ["ps_circle"], ["Shift"]],
		["käytä", ["ps_square"], ["E"]], ["syö tai kutsu", ["ps_triangle"], ["F"]],
		["valitse", ["ps_l1", "ps_r1"], ["Q", "R"]], ["uistimet", ["ps_up"], ["U"]],
		["tähtää", ["ps_l2"], ["Hiiren oikea"]], ["ammu", ["ps_r2"], ["Hiiren vasen"]],
		["zoomaa", [], ["Rulla"]], ["tauko", ["ps_options"], ["Esc"]]]],
	["jetpack", "Ilmassa", [
		["kuperkeikka", ["ps_cross"], ["Välilyönti"]], ["syöksy", ["ps_circle"], ["Shift"]],
		["reppu ja siivet: pidä pohjassa", ["ps_cross"], ["Välilyönti"]]]],
	["rocket_window", "Raketissa", [
		["lennä", ["ps_stick_l"], ["W", "A", "S", "D"]], ["käänny", ["ps_stick_r"], ["Hiiri"]],
		["ylös", ["ps_cross"], ["Välilyönti"]], ["nopeammin", ["ps_circle"], ["Shift"]],
		["laskeudu", ["ps_square"], ["E"]]]],
	["bike_helmet", "Kyydissä", [
		["ohjaa", ["ps_stick_l"], ["W", "A", "S", "D"]], ["kovempaa", ["ps_circle"], ["Shift"]],
		["hyppää", ["ps_cross"], ["Välilyönti"]], ["temppu tai töötti", ["ps_triangle"], ["F"]],
		["pois kyydistä", ["ps_square"], ["E"]]]],
	["builder_hammer", "Rakentaessa", [
		["valitse", ["ps_l1", "ps_r1"], ["Q", "R"]], ["laita", ["ps_square"], ["E"]],
		["väri", ["ps_triangle"], ["F"]], ["hyppää", ["ps_cross"], ["Välilyönti"]],
		["lopeta", ["ps_up"], ["U"]]]],
]

var hud
var _page: PanelContainer
var _column: VBoxContainer
var _tabs: Array[Button] = []
var _rows: GridContainer
var _title: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A page of paper as wide as this, `aside` from the middle of the screen.
func _make_page(wide: float, aside := 0.0, number := 2) -> void:
	_page = PanelContainer.new()
	_page.add_theme_stylebox_override("panel", Style.paper(number, 30.0))
	_page.custom_minimum_size.x = wide
	_page.set_anchors_preset(Control.PRESET_CENTER)
	_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.offset_left = aside
	_page.offset_right = aside
	add_child(_page)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	_page.add_child(_column)
	(func() -> void: Style.come(_page, 0.92)).call_deferred()


func _row(gap := 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	_column.add_child(row)
	return row


# ------------------------------------------------------------ the pause

## `at` is the button to start from, when she comes back from another window.
func open_pause(at := "") -> void:
	_make_page(760.0, -180.0 if hud.has_tasks() else 0.0)
	hud._list = _column
	var top := _row(8)
	var heading := Style.words("Tauko", 48, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	for pair: Array in [["coin", Game.coins], ["fish", Game.fish_total()]]:
		top.add_child(Icon.new(pair[0], 42.0))
		var count := Style.words(str(pair[1]), Style.NAMES, true)
		count.custom_minimum_size.x = 48.0
		top.add_child(count)

	var resume := Block.new("Jatka peliä")
	resume.custom_minimum_size.y = 74.0
	resume.add_theme_font_override("font", Style.font_names())
	resume.add_theme_font_size_override("font_size", 38)
	resume.pressed.connect(hud.close_window)
	_column.add_child(resume)
	resume.grab_focus()

	var pictures := _row(10)
	var list := [["Kalakirja", "book", hud.go_to.bind("book")], ["Uistimet", "lure_fly", hud.go_to.bind("lures")],
			["Grafiikka", "looks", hud.go_to.bind("graphics")], ["Näppäimet", "keys", hud.go_to.bind("keys")]]
	if not Controls.in_browser:
		if Twin.role == Twin.Role.ALONE:
			list.append(["Kutsu kaveri", "friend", hud.ask_friend])
		if Twin.is_playing():
			list.append(["Kaverin luo", "go_friend", hud.go_to_friend])
		if Twin.with_friend():
			list.append(["Vaihda ohjaimet", "swap_pads", hud.swap_pads])
	list.append(["Koko näyttö", "screen", Controls.toggle_fullscreen])
	for entry: Array in list:
		var block := Block.new(entry[0], entry[1], "quiet", 58.0, true)
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The longest word fits, so that no word is cut in two.
		var longest := 0.0
		for word: String in entry[0].split(" "):
			longest = maxf(longest, Style.font_read().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SMALL).x)
		block.custom_minimum_size = Vector2(longest + 9.0, 132.0)
		block.pressed.connect(entry[2])
		pictures.add_child(block)
		if entry[1] == at:
			block.grab_focus()
	_round(pictures)

	var music := MusicButton.new()
	_column.add_child(music)

	var last := _row(10)
	var save := Block.new("Tallenna", "", "quiet")
	save.pressed.connect(hud.save_now)
	last.add_child(save)
	var change := Block.new("Vaihda tallennusta", "", "quiet")
	change.pressed.connect(func() -> void: hud.leave_for_title(change))
	last.add_child(change)
	if not Controls.in_browser:  # (there she just closes the page: everything is saved as it happens)
		var leave := Block.new("Tallenna ja lopeta", "", "quiet")
		leave.pressed.connect(func() -> void: hud.leave_game(leave))
		last.add_child(leave)
	for button: Button in last.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", Style.SMALL + 1)
	_round(last)
	# From the last row down to the first button, and back.
	for button: Button in last.get_children():
		button.focus_neighbor_bottom = button.get_path_to(resume)
	resume.focus_neighbor_top = resume.get_path_to(last.get_child(0))
	# From a wide button down to the first one of the row below it.
	resume.focus_neighbor_bottom = resume.get_path_to(pictures.get_child(0))
	music.focus_neighbor_bottom = music.get_path_to(last.get_child(0))
	_secrets()


## Left and right go round the row.
func _round(row: Container) -> void:
	var many := row.get_child_count()
	for i in many:
		var one: Control = row.get_child(i)
		one.focus_neighbor_left = one.get_path_to(row.get_child(posmod(i - 1, many)))
		one.focus_neighbor_right = one.get_path_to(row.get_child((i + 1) % many))


## How many of the hidden things (secrets.gd) she has found, on this planet and in all.
func _secrets() -> void:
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
	var row := _row(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Icon.new("secret", 32.0))
	row.add_child(Style.words("Löydetyt piilot: täällä %d/%d · kaikkiaan %d/%d" % [here.x, here.y, everywhere.x, everywhere.y], Style.SMALL))


# ------------------------------------------------------------ the buttons

func open_keys(number := 0) -> void:
	_make_page(860.0, 0.0, 3)
	var top := _row(6)
	top.add_child(Icon.new("ps_l1", 40.0))
	for i in PAGES.size():
		var tab := Block.new("", PAGES[i][0], "quiet", 44.0)
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		for state in ["pressed", "hover_pressed"]:
			tab.add_theme_stylebox_override(state, Style.block("press", "down"))
		tab.pressed.connect(show_keys.bind(i))
		top.add_child(tab)
		_tabs.append(tab)
	top.add_child(Icon.new("ps_r1", 40.0))
	_title = Style.words("", 44, true)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_title)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("h_separation", 34)
	_rows.add_theme_constant_override("v_separation", 10)
	_rows.custom_minimum_size.y = 350.0
	_column.add_child(_rows)
	var shut := Block.new("Sulje", "ps_circle", "quiet", 34.0)
	shut.size_flags_horizontal = Control.SIZE_SHRINK_END
	shut.pressed.connect(func() -> void: hud.step_back())
	_column.add_child(shut)
	shut.grab_focus()
	show_keys(number)


func show_keys(number: int) -> void:
	hud._tab = number
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == number)
	_title.text = PAGES[number][1]
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var list: Array = PAGES[number][2]
	_rows.columns = 2 if list.size() > 6 else 1
	# Down the first column and then down the second.
	var high := ceili(float(list.size()) / _rows.columns)
	for k in high * _rows.columns:
		@warning_ignore("integer_division")
		var i := k / _rows.columns + k % _rows.columns * high
		_rows.add_child(_line(list[i]) if i < list.size() else Control.new())


func _line(entry: Array) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.custom_minimum_size.y = 46.0
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pads := HBoxContainer.new()
	pads.custom_minimum_size.x = 84.0
	pads.alignment = BoxContainer.ALIGNMENT_END
	pads.add_theme_constant_override("separation", 2)
	for picture: String in entry[1]:
		pads.add_child(Icon.new(picture, 40.0))
	line.add_child(pads)
	var words := Style.words("  " + entry[0], Style.BODY)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	for key: String in entry[2]:
		var cap := PanelContainer.new()
		cap.add_theme_stylebox_override("panel", Style.note(key.length() + key.unicode_at(0) % 9, 9.0, 2.0, Style.PAGE))
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var letter := Style.words(key, Style.SMALL)
		letter.custom_minimum_size.x = 16.0
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_child(letter)
		line.add_child(cap)
	return line


# ------------------------------------------------------------ how the world is painted

## The page is at the side, so that she sees each look behind it as soon as she
## picks it. `looks` is looks.gd.
func open_graphics(looks: Node) -> void:
	_make_page(380.0, 0.0, 5)
	_page.add_theme_stylebox_override("panel", Style.paper(5, 22.0))
	_page.anchor_left = 0.0
	_page.anchor_right = 0.0
	_page.offset_left = 30.0
	_page.offset_right = 30.0
	_page.grow_horizontal = Control.GROW_DIRECTION_END
	_column.add_theme_constant_override("separation", 9)
	_column.add_child(Style.words("Grafiikka", 42, true))
	var styles := {}
	for id: String in looks.LOOKS:
		var one := Picture.new()
		one.text = looks.LOOKS[id]["title"]
		one.thumb = looks.LOOKS.keys().find(id)
		_column.add_child(one)
		styles[id] = one
		hud._buttons.append(one)
	_column.add_child(Style.words("Pikselit", 30, true))
	var row := _row(8)
	var sizes := {}
	for id: String in looks.PIXELS:
		var one := Dots.new()
		one.text = looks.PIXELS[id][0]
		one.across = {"big": 5, "middle": 8, "small": 13, "none": 0}.get(id, 0)
		row.add_child(one)
		sizes[id] = one
		hud._buttons.append(one)
	_round(row)
	var shut := Block.new("Sulje", "ps_circle", "quiet", 34.0)
	shut.size_flags_horizontal = Control.SIZE_SHRINK_END
	shut.pressed.connect(func() -> void: hud.step_back())
	_column.add_child(shut)
	hud._buttons.append(shut)
	var show_chosen := func() -> void:
		for id: String in styles:
			styles[id].set_pressed_no_signal(id == looks.look_name)
		for id: String in sizes:
			sizes[id].set_pressed_no_signal(id == looks.pixels)
	for id: String in styles:
		styles[id].pressed.connect(func() -> void:
			looks.choose(id)
			show_chosen.call()
			Sfx.play("blip"))
	for id: String in sizes:
		sizes[id].pressed.connect(func() -> void:
			looks.choose_pixels(id)
			show_chosen.call()
			Sfx.play("blip"))
	show_chosen.call()
	styles[looks.look_name].grab_focus()


## Something to choose with a picture of its own. The one in use is pressed down
## and has a tick.
class Choice extends Button:
	func _init() -> void:
		toggle_mode = true
		for state: Array in [["normal", "quiet", "up"], ["hover", "quiet", "over"], ["pressed", "press", "down"], ["hover_pressed", "press", "down"]]:
			add_theme_stylebox_override(state[0], Style.block(state[1], state[2]))
		for color in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			add_theme_color_override(color, Color.TRANSPARENT)  # (each writes its own words)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_text = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toggled.connect(func(_on: bool) -> void: queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion and event.relative != Vector2.ZERO and not has_focus():
			grab_focus()

	func _low() -> float:
		return 4.0 if button_pressed else 0.0


## One look: a little painting of the same place in that look, and its name.
class Picture extends Choice:
	var thumb := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(330.0, 100.0)

	func _draw() -> void:
		var item := get_canvas_item()
		var inside := Rect2(10.0, 7.0 + _low(), 142.0, 80.0)
		var one := Vector2(THUMBS.get_width(), THUMBS.get_height() / 3.0)
		draw_texture_rect_region(THUMBS, inside, Rect2(Vector2(0.0, one.y * thumb), one))
		Ink.ink(item, Ink.outline(inside.size, 3.0, 4 + thumb, 0.8), inside.position, 3.0, Style.INK, thumb)
		draw_string(Style.font_names(), Vector2(168.0, 59.0 + _low()), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.INK)
		if button_pressed:
			Icon.paint(self, "ready", Rect2(inside.end - Vector2(26.0, 28.0), Vector2.ONE * 38.0))


## One size of pixels: a red ball drawn with that many dots across.
class Dots extends Choice:
	var across := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(76.0, 78.0)

	func _draw() -> void:
		var middle := Vector2(size.x * 0.5, size.y * 0.5 - 3.0 + _low())
		var r := 23.0
		if across == 0:
			draw_circle(middle, r, Style.CHOSEN, true, -1.0, true)
			draw_circle(middle + Vector2(-7.0, -8.0), 5.0, Color(1.0, 1.0, 0.95, 0.75), true, -1.0, true)
		else:
			var dot := r * 2.0 / across
			for i in across:
				for j in across:
					var at := (Vector2(i, j) + Vector2.ONE * 0.5) * dot - Vector2.ONE * r
					if at.length() < r + dot * 0.12:
						var lit := at.distance_to(Vector2(-7.0, -8.0)) < maxf(5.0, dot * 0.55)
						draw_rect(Rect2(middle + at - Vector2.ONE * dot * 0.5, Vector2.ONE * (dot + 0.3)), Color("f2a3a0") if lit else Style.CHOSEN)
		if button_pressed:
			Icon.paint(self, "ready", Rect2(size.x - 30.0, size.y - 40.0, 34.0, 34.0))
