extends Control
## The start screen. First the intro: the starry window of the logo (logo.gd)
## shrinks into its place, and behind it she walks on a little planet while her
## rocket flies by her side (intro.gd). It is drawn in the look she has chosen
## for the game. Any button goes on to the six save slots. Each is a card with the name of the
## game and a picture of her as she is there (portrait.gd). Choosing one starts
## the game; an empty one starts a new game: first the child is made, a girl or a boy
## (ui_maker.gd), and then the game gets a name beside that child
## (name_board.gd). A game can also get another name, or be emptied after an
## "are you sure" question. Under the cards is the button for two players: it
## starts a second copy of the game on the other screen (twin.gd).
##
## main.gd shows this before building the world, and listens for `chosen`.

## Play in this slot: an empty one becomes a new game called `named`, with the child `look` (look.gd; {} otherwise).
signal chosen(slot: int, named: String, look: Dictionary)

const Style := preload("res://scripts/ui_style.gd")
const Intro := preload("res://scripts/intro.gd")
const Logo := preload("res://scripts/logo.gd")
const Looks := preload("res://scripts/looks.gd")
const Portrait := preload("res://scripts/portrait.gd")
const NameBoard := preload("res://scripts/name_board.gd")
const Maker := preload("res://scripts/ui_maker.gd")

## The "press a button" line is shown this long after the logo is there, in seconds.
const ASK_AFTER := 0.4
## How long she must leave the buttons alone before the slots can be pressed,
## and how long they wait for that at most.
const QUIET := 0.6
const LONGEST_WAIT := 3.0
## How big the card of a save is, and how high the picture of her on it.
const CARD := Vector2(188.0, 356.0)
const PICTURE := 236.0

## Set to true to skip the intro and show the save slots at once (for tests).
var straight_to_slots := false

var _intro: Intro
var _looks: Looks
var _logo: Logo
var _ask: Control
var _slots_box: VBoxContainer
## One for each slot: {"play", "left", "right": its buttons, "name", "coins",
## "when": what it says, "portrait": her picture (portrait.gd) or null...}.
var cards: Array[Dictionary] = []
var _marked := -1  # the card she is on
var _players: HBoxContainer
var _board: NameBoard  # open while a game gets its name, otherwise null
var _maker: Maker  # open while a new child is made and named, otherwise null
var _board_place: CenterContainer
var _naming := -1  # the slot that gets it
var _loading: Control
var _sure := -1  # the slot she has been asked about: is it to be emptied?
var _waited := 0.0  # since the logo was ready
var _choosing := false
## The slots can be pressed only once she has let the buttons be for a moment:
## a child taps many times to get past the intro.
var _open := false
var _quiet := 0.0
var _shown_for := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.theme()
	_build_picture()
	_logo = Logo.new()
	add_child(_logo)
	_ask = _note("Paina mitä tahansa nappia", Control.PRESET_CENTER_BOTTOM, 30.0)
	_build_slots()
	_board_place = CenterContainer.new()
	_board_place.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_place.offset_top = 150.0
	_board_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board_place)
	_loading = _note("Ladataan…", Control.PRESET_CENTER, 0.0)
	get_tree().root.size_changed.connect(_looks.fit)
	Twin.changed.connect(_on_friend_changed)
	if straight_to_slots:
		_show_slots()
		_logo.aside(true)
		_intro.rise(true)
		_quiet = QUIET


## A few words on a piece of paper, this far from the edge of the screen.
func _note(text: String, where: LayoutPreset, away: float) -> Control:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Style.note(4, 26.0, 7.0))
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.visible = false
	paper.add_child(Style.words(text, Style.BODY, true))
	add_child(paper)
	paper.set_anchors_and_offsets_preset(where, Control.PRESET_MODE_MINSIZE, int(away))
	return paper


# ------------------------------------------------------------ the intro

func _build_picture() -> void:
	_intro = Intro.new()
	add_child(_intro)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	_looks = Looks.new()
	add_child(_looks)
	_looks.begin(self, _intro, picture)


## The look of the picture follows this (looks.gd).
func what_is_seen() -> Dictionary:
	return _intro.what_is_seen()


func _process(delta: float) -> void:
	if _choosing and not _open:
		_quiet += delta
		_shown_for += delta
		if _quiet > QUIET or _shown_for > LONGEST_WAIT:
			_open = true
			_focus_free()
	if not _choosing and _logo.is_ready():
		_waited += delta
		if _waited > ASK_AFTER and not _ask.visible:
			Style.come(_ask)


## Any key, button or click goes on from the intro to the save slots.
func _input(event: InputEvent) -> void:
	if _open and _sure >= 0 and event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		(cards[_sure]["right"] as Button).grab_focus()
		_on_right(_sure)  # ○ means no
		return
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
	_intro.rise()
	_logo.aside()
	Style.put(_ask, false)
	_slots_box.visible = true
	_slots_box.modulate.a = 0.0
	# The logo gets out of the way first.
	var tween := create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(_slots_box, "modulate:a", 1.0, 0.25)
	_fill()


# ------------------------------------------------------------ the save slots

## Six cards side by side, each with her as she is in that save, and under each
## the buttons for its name and for emptying it.
func _build_slots() -> void:
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.offset_top = 150.0
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 14)
	_slots_box.visible = false
	middle.add_child(_slots_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_slots_box.add_child(row)
	for i in Game.SLOTS:
		cards.append(_build_card(row, i))
	_players = HBoxContainer.new()
	_players.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_box.add_child(_players)


func _build_card(row: Control, which: int) -> Dictionary:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	var card := {"look": null, "portrait": null}
	var play := Button.new()
	play.custom_minimum_size = CARD
	play.clip_contents = false
	for state: Array in [["normal", Style.PAPER], ["hover", Style.PAGE], ["pressed", Style.PAGE], ["disabled", Style.QUIET]]:
		play.add_theme_stylebox_override(state[0], Style.note(which + 1, 0.0, 0.0, state[1]))
	play.add_theme_stylebox_override("focus", Style.ring(8.0, 7.0))
	play.pressed.connect(_choose.bind(which))
	column.add_child(play)
	card["play"] = play
	var inside := VBoxContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	inside.add_theme_constant_override("separation", 0)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(inside)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.y = PICTURE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(frame)
	card["frame"] = frame
	var plus := Style.words("+", Style.LOUD, true)
	plus.add_theme_color_override("font_color", Style.PRESS_SIDE)
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(plus)
	card["plus"] = plus
	for line: Array in [["name", Style.BODY, true], ["coins", Style.SMALL, false], ["when", Style.SMALL, false]]:
		var label := Style.words("", line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.clip_text = true
		inside.add_child(label)
		card[line[0]] = label
	(card["when"] as Label).add_theme_color_override("font_color", Style.INK_SOFT)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", 6)
	column.add_child(under)
	card["under"] = under
	card["left"] = _small_button(under, _on_left.bind(which))
	card["right"] = _small_button(under, _on_right.bind(which))
	for button: Button in [play, card["left"], card["right"]]:
		button.focus_entered.connect(_mark.bind(which))
		button.mouse_entered.connect(func() -> void:
			if _open and not button.disabled:
				button.grab_focus())
	return card


func _small_button(row: Control, action: Callable) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 48.0
	button.add_theme_font_size_override("font_size", Style.SMALL)
	Style.recolor(button, "quiet", 4.0, 4.0)
	button.pressed.connect(action)
	row.add_child(button)
	return button


## Writes on the cards what is in the slots now.
func _fill() -> void:
	for i in Game.SLOTS:
		var card: Dictionary = cards[i]
		var summary := Game.slot_summary(i)
		var saved := not summary.is_empty()
		var taken: bool = Twin.has_taken(i)
		var asking := _sure == i
		_paint(card, Game.slot_look(summary) if saved else null)
		(card["plus"] as Label).visible = not saved
		# An empty one is an empty page; a save has the colour behind her round its edge too.
		(card["frame"] as Control).add_theme_stylebox_override("panel", Style.note(i + 11, 4.0, 4.0, Portrait.SKY if saved else Style.PAGE))
		(card["name"] as Label).text = Game.slot_name(i, summary) if saved else "Uusi peli"
		(card["coins"] as Label).text = Game.coins_text(int(summary.get("coins", 0))) if saved else ""
		(card["when"] as Label).text = _without_year(String(summary.get("saved_at", "")))
		if taken:
			(card["coins"] as Label).text = "Kaveri pelaa tätä"
		elif asking:
			(card["coins"] as Label).text = "Poistetaanko?"
		(card["coins"] as Label).add_theme_color_override("font_color", Style.CHOSEN if asking else Style.INK)
		(card["frame"] as Control).modulate = Color(1.0, 1.0, 1.0, 0.45 if taken or asking else 1.0)
		var play: Button = card["play"]
		play.disabled = taken or asking or Twin.is_waiting()
		play.focus_mode = Control.FOCUS_NONE if play.disabled else Control.FOCUS_ALL
		# "Are you sure?" The button she lands on is "No", and it is also where
		# the mouse is, so a child who keeps tapping or clicking never empties a
		# slot by accident.
		(card["left"] as Button).text = "Poista" if asking else "Nimeä"
		(card["right"] as Button).text = "Ei" if asking else "Poista"
		Style.recolor(card["left"], "red" if asking else "quiet", 4.0, 4.0)
		var has_buttons: bool = saved and not taken and not Twin.is_waiting()
		for side in ["left", "right"]:
			(card[side] as Button).disabled = not has_buttons
			(card[side] as Button).focus_mode = Control.FOCUS_ALL if has_buttons else Control.FOCUS_NONE
	_players_row()
	_show_marked()


## "20.12.2026 klo 16.12" is too long for a card: the year is left out.
func _without_year(when: String) -> String:
	var parts := when.split(" ")
	var day := parts[0].split(".")
	if day.size() == 3 and day[2].length() == 4:
		parts[0] = "%s.%s." % [day[0], day[1]]
	return " ".join(parts)


## Puts a picture of her on the card, if it is not there already.
func _paint(card: Dictionary, look: Variant) -> void:
	if card["look"] == look:
		return
	card["look"] = look
	if card["portrait"] != null:
		card["portrait"].queue_free()
		card["portrait"] = null
	if look != null:
		card["portrait"] = Portrait.new(look)
		card["frame"].add_child(card["portrait"])


## She has come to the card `which`, or to a button under it.
func _mark(which: int) -> void:
	_marked = which
	if _sure >= 0 and _sure != which:
		_sure = -1  # she went elsewhere: that means no
		_fill()
	_show_marked()


## Only the marked card shows its buttons, and only there she moves.
func _show_marked() -> void:
	for i in cards.size():
		var here := i == _marked and _open
		(cards[i]["under"] as Control).modulate.a = 1.0 if here and not (cards[i]["right"] as Button).disabled else 0.0
		if cards[i]["portrait"] != null:
			cards[i]["portrait"].live(here)


## The line under the cards: the button for two players, or which player this is.
func _players_row() -> void:
	if Controls.in_browser:
		return
	var says := ""
	if Twin.is_waiting():
		says = "Toinen peli avautuu…"
	elif Twin.role != Twin.Role.ALONE and not Twin.is_awake():
		says = "Hetki! Toinen näyttö lataa…"
	elif Twin.role != Twin.Role.ALONE:
		says = "Olet pelaaja %d. Pelaat %s. Valitse oma tallennus!" % [2 if Twin.role == Twin.Role.SECOND else 1,
				"ohjaimella" if Twin.has_pad() else "näppäimistöllä ja hiirellä"]
	if _players.get_child_count() > 0 and _players.get_meta("says", "") == says:
		return
	_players.set_meta("says", says)
	for child in _players.get_children():
		_players.remove_child(child)
		child.queue_free()
	if says == "":
		var both := Button.new()
		both.text = "Kaksi pelaajaa  ·  kaksi näyttöä"
		Style.recolor(both, "quiet", 28.0)
		both.pressed.connect(_invite)
		_players.add_child(both)
		return
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.note(7))
	_players.add_child(panel)
	panel.add_child(Style.words(says))


func _invite() -> void:
	if Twin.invite():
		Sfx.play("open")
	else:
		Sfx.play("nope")


## The other player came or went, or took a slot: shows that, and leaves her
## where she was if she still can be there.
func _on_friend_changed() -> void:
	if not _choosing or _loading.visible:
		return
	if _sure >= 0 and Twin.has_taken(_sure):
		_sure = -1
	if _maker != null and Twin.has_taken(_naming):
		_close_maker()  # the other player was quicker
		return
	if _board != null and Twin.has_taken(_naming):
		_close_board()  # (the same)
		return
	_fill()
	if not _open or _board != null or _maker != null:
		return
	var at := get_viewport().gui_get_focus_owner()
	if at == null or (at is Button and (at as Button).disabled):
		_focus_free()


## Marks the first slot that can be chosen (never a button that deletes).
func _focus_free() -> void:
	for card in cards:
		if not (card["play"] as Button).disabled:
			(card["play"] as Button).grab_focus()
			return


func _choose(which: int) -> void:
	if Twin.has_taken(which) or Twin.is_waiting():
		Sfx.play("nope")
		return
	if Game.slot_summary(which).is_empty():
		_make_one(which)  # a new game begins with a child, who then gets a name
	else:
		_start(which, "")


func _start(which: int, named: String, look := {}) -> void:
	Sfx.play("open")
	# The other copy hears at once that this slot is taken.
	Game.slot = which
	Twin.say_busy(true)
	# Building the planets takes a moment; say so first. This picture stays on
	# the screen until the game is there.
	_slots_box.visible = false
	_loading.visible = true
	move_child(_loading, -1)
	for i in 3:
		await get_tree().process_frame
	if Twin.role == Twin.Role.SECOND and Twin.has_taken(which):
		# Both chose it in the same moment: the first player gets it.
		Game.slot = -1
		Twin.say_busy(false)
		_loading.visible = false
		if _maker != null:
			_close_maker()
		_slots_box.visible = true
		_on_friend_changed()
		return
	chosen.emit(which, named, look)


# ------------------------------------------------------------ a new child

## Opens the page where a girl or a boy is made, for the empty slot `which`.
func _make_one(which: int) -> void:
	Sfx.play("open")
	_naming = which
	_slots_box.visible = false
	_logo.visible = false
	_maker = Maker.new()
	_maker.rests = [_intro]
	_maker.done.connect(_on_made)
	_maker.left.connect(_close_maker)
	add_child(_maker)


## The child is ready: now it gets a name, on a board beside it.
func _on_made(look: Dictionary) -> void:
	var others := []
	for i in Game.SLOTS:
		if i != _naming:
			others.append(Game.slot_name(i, Game.slot_summary(i)))
	var maker := _maker
	await get_tree().create_timer(0.55).timeout  # (first she jumps for joy)
	if _maker != maker or maker == null:
		return
	_board = NameBoard.new({"look": look, "wearing": {}, "rod": "", "held": ""}, "", others, _maker.stage.hero())
	_board.done.connect(func(named: String) -> void:
		_board.get_parent().visible = false
		_maker.stage.cheer()
		_start(_naming, named, look))
	_board.left.connect(func() -> void:
		_board = null
		_maker.take_board_away())
	_maker.show_board(_board)


## Back to the cards.
func _close_maker() -> void:
	_board = null
	_maker.queue_free()
	_maker = null
	_logo.visible = true
	_slots_box.visible = true
	_fill()
	RenderingServer.global_shader_parameter_set(&"world_tint", Intro.TINT)
	if (cards[_naming]["play"] as Button).disabled:
		_focus_free()
	else:
		(cards[_naming]["play"] as Button).grab_focus()


# ------------------------------------------------------------ names, and emptying a slot

## Opens the board of letters for slot `which`.
func _name_it(which: int) -> void:
	Sfx.play("open")
	var summary := Game.slot_summary(which)
	var others := []
	for i in Game.SLOTS:
		if i != which:
			others.append(Game.slot_name(i, Game.slot_summary(i)))
	_naming = which
	_slots_box.visible = false
	_board = NameBoard.new(Game.slot_look(summary), Game.clean_name(summary.get("name")), others)
	_board.done.connect(_on_named)
	_board.left.connect(_close_board)
	_board_place.add_child(_board)


func _on_named(named: String) -> void:
	var which := _naming
	if Game.slot_summary(which).is_empty():
		_board.queue_free()
		_board = null
		_start(which, named)
		return
	if Game.rename_slot(which, named):
		Sfx.play("coin")
	else:
		Sfx.play("nope")
	_close_board()


## Back to the cards, on the one she came from.
func _close_board() -> void:
	_board.queue_free()
	_board = null
	_slots_box.visible = true
	_fill()
	if (cards[_naming]["play"] as Button).disabled:
		_focus_free()
	else:
		(cards[_naming]["play"] as Button).grab_focus()


func _on_left(which: int) -> void:
	if _sure != which:
		_name_it(which)
		return
	_sure = -1
	Game.delete_slot(which)
	Sfx.play("close")
	_fill()
	(cards[which]["play"] as Button).grab_focus()


func _on_right(which: int) -> void:
	var asked := _sure == which
	_sure = -1 if asked else which
	Sfx.play("blip" if asked else "nope")
	_fill()
