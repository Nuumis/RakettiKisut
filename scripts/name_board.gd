extends PanelContainer
## Where a game gets its name, on the start screen (title.gd): a board of letters
## and some ready-made names, made so that a child gets through it with nothing
## but a controller. "Valmis" is marked when it opens and there is always a name
## ready, so one press is enough.
##
## With the controller: the arrows move, ✕ picks, △ takes the last letter away,
## ○ goes back. With the keyboard she simply types.
##
## It has a little picture of her beside the letters; but if she stands there already, big and alive
## (ui_maker.gd), it is given that child and has no picture.

## She is ready: this is the name.
signal done(named: String)
## She went back without giving a name.
signal left

const Style := preload("res://scripts/ui_style.gd")
const Block := preload("res://scripts/ui_button.gd")
const Portrait := preload("res://scripts/portrait.gd")

const LETTERS := ["ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZÅÄÖ-"]
const READY := ["Tähti", "Kisu", "Muru", "Pilvi", "Keiju", "Salama", "Viiru", "Nekku", "Taika", "Rusina", "Pulla", "Kuu"]
## The same for a boy: most suit both.
const READY_BOY := ["Tähti", "Kisu", "Otso", "Viiru", "Myrsky", "Salama", "Raketti", "Nekku", "Tuisku", "Rusina", "Pulla", "Kuu"]
const KEY := Vector2(74.0, 50.0)
const GAP := 9
## After it has opened, she must let the buttons be for this long before they do
## anything (and wait for that at most so long): a child taps many times.
const QUIET := 0.35
const LONGEST_WAIT := 1.5

## What she has written so far.
var written := ""
## The name it will be if she writes nothing.
var offered := ""
var portrait: Portrait
## The buttons by what they say (the letters, the names and the four at the bottom).
var keys := {}

## The child who is glad of a name: in the picture, or the big one beside this board.
var child: Portrait.Girl

var _field: Label
var _quiet := 0.0
var _shown_for := 0.0
var _open := false
var _time := 0.0
## The names on the board: those for this child.
var _names: Array = READY


## `look` is how she looks in that save, `now` the name it has ("" for none) and
## `taken` the names of the other saves, which are not offered.
func _init(look: Dictionary, now: String, taken: Array, beside: Node3D = null) -> void:
	written = now
	_names = READY_BOY if look.get("look", {}).get("kind", "") == "boy" else READY
	offered = _names[0]
	for named: String in _names:
		if not taken.has(named):
			offered = named
			break
	child = beside
	if beside == null:
		portrait = Portrait.new(look)


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.paper(3, 18.0))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 20)
	add_child(sides)
	if portrait != null:
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", Style.note(12, 4.0, 4.0, Portrait.SKY))
		frame.custom_minimum_size = Vector2(220.0, 0.0)
		sides.add_child(frame)
		frame.add_child(portrait)
		child = portrait.girl

	var board := VBoxContainer.new()
	board.add_theme_constant_override("separation", 11)
	sides.add_child(board)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	board.add_child(top)
	top.add_child(Style.words("Anna nimi", Style.NAMES, true))
	_field = Style.words("", Style.NAMES, true)
	_field.add_theme_stylebox_override("normal", Style.note(5, 16.0, 2.0, Style.PAGE))
	_field.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_field)

	var names := _grid(board, 6)
	for named: String in _names:
		var key := _key(names, named, Vector2(0.0, 48.0), Style.SMALL, _pick.bind(named))
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var letters := _grid(board, 10)
	for row: String in LETTERS:
		for letter in row:
			_key(letters, letter, KEY, Style.BODY, type.bind(letter))
	var bottom := _grid(board, 4)
	for entry: Array in [["Takaisin", leave, "ps_circle"], ["Väli", type.bind(" "), ""], ["Pyyhi", erase, "ps_triangle"], ["Valmis", finish, ""]]:
		# The one she wants most is the only green one.
		var key := Block.new(entry[0], entry[2], "press" if entry[0] == "Valmis" else "quiet", 34.0)
		key.custom_minimum_size.y = 56.0
		key.add_theme_stylebox_override("focus", Style.ring(3.0))
		key.pressed.connect(entry[1])
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(key)
		keys[entry[0]] = key
	_join_up()
	keys["Valmis"].grab_focus()
	if portrait != null:
		portrait.live(true)
	_show()


func _grid(parent: Control, wide: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = wide
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	parent.add_child(grid)
	return grid


func _key(grid: Control, text: String, big: Vector2, letters: int, action: Callable) -> Button:
	var key := Button.new()
	key.text = text
	key.custom_minimum_size = big
	key.add_theme_font_size_override("font_size", letters)
	Style.recolor(key, "quiet", 6.0, 4.0)
	key.add_theme_stylebox_override("focus", Style.ring(3.0))
	key.pressed.connect(action)
	grid.add_child(key)
	keys[text] = key
	return key


## From the end of a row the arrow leads to its other end, and from the top to the bottom.
func _join_up() -> void:
	var rows := []
	for at in range(0, _names.size(), 6):
		rows.append(_names.slice(at, at + 6))
	for row: String in LETTERS:
		rows.append(Array(row.split("")))
	rows.append(["Takaisin", "Väli", "Pyyhi", "Valmis"])
	for row: Array in rows:
		keys[row[0]].focus_neighbor_left = keys[row[0]].get_path_to(keys[row[-1]])
		keys[row[-1]].focus_neighbor_right = keys[row[-1]].get_path_to(keys[row[0]])


# ------------------------------------------------------------ writing

## Puts one more letter at the end: a capital where a word begins, otherwise a small one.
func type(letter: String) -> void:
	var longer := written + (letter.to_upper() if written == "" or written[-1] in " -" else letter.to_lower())
	if written.length() >= Game.LONGEST_NAME or (Game.clean_name(longer) != longer and letter != " ") \
			or (letter == " " and (written == "" or written[-1] == " ")):
		Sfx.play("nope")
		return
	written = longer
	Sfx.play("blip")
	_show()


func erase() -> void:
	if written == "":
		Sfx.play("nope")
		return
	written = written.left(-1)
	Sfx.play("blip", -8.0, 0.8)
	_show()


func _pick(named: String) -> void:
	written = named
	Sfx.play("blip", -6.0, 1.3)
	child.celebrate()
	keys["Valmis"].grab_focus()
	_show()


func finish() -> void:
	var named: String = Game.clean_name(written)
	done.emit(named if named != "" else offered)


func leave() -> void:
	Sfx.play("close")
	left.emit()


func _show() -> void:
	var empty := written == ""
	_field.text = offered if empty else written + ("|" if fmod(_time, 1.0) < 0.55 else " ")
	_field.add_theme_color_override("font_color", Color(Style.INK_SOFT, 0.75) if empty else Style.INK)


func _process(delta: float) -> void:
	_time += delta
	_show()
	if not _open:
		_quiet += delta
		_shown_for += delta
		_open = _quiet > QUIET or _shown_for > LONGEST_WAIT


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or not Controls.is_mine(event):
		return
	if not _open:
		# Still tapping from before: nothing happens yet.
		if (event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton) and not event.is_echo():
			_quiet = 0.0
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_Y:
				erase()
			JOY_BUTTON_B:
				leave()
			_:
				return
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		_on_key(event)


## A key of the keyboard: letters are written, so none of them does anything else here.
func _on_key(event: InputEventKey) -> void:
	if event.keycode == KEY_BACKSPACE:
		erase()
	elif event.keycode == KEY_ESCAPE:
		leave()
	elif event.unicode >= 32 and not event.ctrl_pressed and not event.meta_pressed or event.unicode >= 32 and event.alt_pressed:
		Controls.last_pad = -1
		type(char(event.unicode))
		keys["Valmis"].grab_focus()  # so that Enter means she is ready
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
