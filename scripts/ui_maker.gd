extends Control
## Making a character of one's own: a girl or a boy, the hair, the face, the ears and the tail, the clothes.
## The child stands on the left, big and alive, and becomes at once whatever the red ring comes to; on the right
## are shelves of pictures. There are hardly any words, so that one who cannot read gets through it alone.
##
##   the arrows   move, and what they come to is tried on at once
##   ✕            stays with it and goes on to the next thing, so ✕ alone leads through everything
##   L1 and R1    turn the page        △   a surprise: a whole child by chance
##   □            ready                ○   one step back
##   (keys: arrows or WASD, Enter or Space, Q and R, F, E, Esc; a mouse or a finger presses what it wants,
##   turns the child by pulling her, and makes her laugh by tapping her)
##
## It is used in two places:
##   the start screen (title.gd), when a new game begins: Maker.new(), listen to `done` and `left`, and then
##       show_board(board) puts the board for the name beside the child.
##   the game: Game.page_requested.emit("res://scripts/ui_maker.gd", {"mirror": true}) with the child who plays now ("page": "own" opens it there);
##       ○ leaves her as she was.
## The picture is maker_stage.gd, the small pictures are maker_pictures.gd.

## She is ready: this is the child (look.gd).
signal done(look: Dictionary)
## She went back from the first page.
signal left

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Pal := preload("res://scripts/pal.gd")
const Icon := preload("res://scripts/icon.gd")
const Block := preload("res://scripts/ui_button.gd")
const Look := preload("res://scripts/look.gd")
const Looks := preload("res://scripts/looks.gd")
const Stage := preload("res://scripts/maker_stage.gd")
const Pictures := preload("res://scripts/maker_pictures.gd")

const PAGES := ["kind", "hair", "face", "ears", "own"]
## What is on the shelves of each page, from above: [part of the look, how many side by side, the size of one,
## what kind of picture (maker_pictures.gd; "" for a ball of yarn), how high the picture is, as a part of that size
## (0: it fills it all, cut out with round corners)].
const SHELVES := {
	"hair": [["hair", 5, Vector2(130.0, 112.0), "hair", 1.16], ["hair_color", 10, Vector2(65.0, 68.0), "", 1.0]],
	"face": [["skin", 8, Vector2(81.0, 88.0), "face", 0.0], ["eyes", 6, Vector2(108.0, 74.0), "eyes", 0.0], ["brows", 4, Vector2(162.0, 74.0), "brows", 0.0], ["extra", 7, Vector2(92.5, 100.0), "near", 0.0]],
	"ears": [["ears", 6, Vector2(108.0, 142.0), "ears", 0.0], ["tail", 6, Vector2(108.0, 224.0), "tail", 0.0]],
	"own": [["own", 3, Vector2(216.0, 218.0), "whole", 1.0]],
}
## How near the child is while something is chosen.
const NEAR := {"hair": "hair", "hair_color": "hair", "skin": "face", "eyes": "face", "brows": "face", "extra": "face", "ears": "ears", "tail": "tail", "own": "whole"}

## The paper with the shelves, and what is round it, on the canvas that is 720 high.
const PAPER := Vector2(692.0, 540.0)
const SIDE := 24.0
const TABS := 60.0
const FOOT := 62.0
const STRIP := Vector2(636.0, 156.0)
const GAP := 14.0
## A child taps many times: after it has opened, the buttons must be let be for so long before they do anything.
const QUIET := 0.35
const LONGEST_WAIT := 1.5
## Holding an arrow goes on after so long, and then this often.
const HOLD := 0.40
const AGAIN := 0.17
## A tune for the fingers: every place on a shelf has a note of its own.
const NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]

## Set by hud.gd when it is a page of the game.
var hud
var info := {}
## The child as it is now.
var look := {}
var stage: Stage
## What can be chosen now, line by line: Choice and Block. The first line is the tabs, the last one the buttons.
var lines: Array[Array] = []
var page := ""
## Pictures behind this page that need not be drawn while it covers them (SubViewports).
var rests: Array = []
var buttons := {}

var _mirror := false
var _line := 1
var _col := 0
var _pictures: Pictures
var _looks: Looks
var _paper: Control
var _shelf: Control      # the things of the page that is open
var _strip: Control      # the ready children under the first page
var _tabs: Array[Choice] = []
var _foot: HBoxContainer
var _name: Label
var _ring: Control       # round the big child on the first page
var _board: Control
var _kept := {}          # the girl and the boy as they have been made so far
var _held := Vector2i.ZERO
var _held_for := 0.0
var _stick := Vector2i.ZERO
var _open := false
var _quiet := 0.0
var _shown_for := 0.0
var _pulled := -1.0      # how far she has been pulled with the mouse, or below 0
var _veil: ColorRect
var _over := false       # it is ready, or has been left


# ------------------------------------------------------------ one thing to choose

## A picture on a shelf. The one that belongs to the child now lies on white paper; the one she is at has the
## red ring and stands up a little.
class Choice extends Button:
	const BEHIND := Color("b9b2d6")
	var part := ""
	var id := ""
	var whole := {}            # a whole child (the ready ones)
	var picture: Pictures.Picture
	var icon_kind := ""        # a painted picture instead (the tabs)
	var colors: Array = []     # a ball of yarn: [colour, gleam], two each
	var fills := 1.0           # how high the picture is, as a part of its place
	var framed := false        # the picture is a part of her: it is cut out with round corners
	var number := 0
	var ringed := false:
		set(on):
			ringed = on
			set_process(true)
	var mine := false:
		set(on):
			mine = on
			set_process(true)
	var _up := 0.0
	var _on := 0.0
	var _here := 0.0
	var _press := 0.0
	var _hover := 0.0

	func _init(cell := Vector2(100.0, 100.0)) -> void:
		custom_minimum_size = cell
		size = cell
		focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(set_process.bind(true))
		mouse_exited.connect(set_process.bind(true))
		button_down.connect(poke)

	func poke() -> void:
		_press = 1.0
		set_process(true)

	func is_there() -> bool:
		return picture == null or not picture.shown.is_empty()

	func _process(delta: float) -> void:
		var was := [_up, _on, _here, _press, _hover]
		_up = move_toward(_up, 1.0 if ringed else 0.0, delta / 0.13)
		_on = move_toward(_on, 1.0 if mine else 0.0, delta / 0.12)
		_here = move_toward(_here, 1.0 if is_there() else 0.0, delta / 0.17)
		_press = move_toward(_press, 0.0, delta / 0.16)
		_hover = move_toward(_hover, 1.0 if is_hovered() and not ringed else 0.0, delta / 0.1)
		if was != [_up, _on, _here, _press, _hover]:
			queue_redraw()
		elif is_there():
			set_process(false)

	func _draw() -> void:
		var item := get_canvas_item()
		var up := sin(_up * PI * 0.5) + sin(_up * PI) * 0.14
		var card := Rect2(Vector2.ZERO, size).grow(-5.0)
		if icon_kind != "":
			card = Rect2(Vector2(4.0, 2.0), size - Vector2(8.0, 6.0))
		if _on > 0.02 or _up > 0.02:
			var white := maxf(_on, _up)
			var edge := Ink.outline(card.size, 13.0, 5 + number % 7, 1.3)
			Ink.cut_out(item, edge, card.position, Color(Style.PAGE, white), Color(Style.PAPER_DEEP.lerp(Style.PAGE, 0.45), white), 10.0)
			if _on > 0.02:
				Ink.ink(item, edge, card.position, 2.2, Color(Style.INK, _on * 0.85), 5 + number % 7)
		# The ring lies behind the picture: the one she is at stands out of it.
		if _up > 0.05:
			Ink.ring_round(item, card.grow(4.0 if framed else 1.0), 6.0, Color(Style.CHOSEN, _up), 3)
		var come := sin(_here * PI * 0.5) + sin(_here * PI) * 0.18
		var s := come * (1.0 + 0.07 * up + 0.04 * _hover - 0.10 * sin(_press * PI))
		if s > 0.02:
			draw_set_transform(size * 0.5 + Vector2(0.0, -2.0 * up), deg_to_rad(-3.0) * up * (1.0 if number % 2 == 0 else -1.0), Vector2.ONE * s)
			_picture()
			draw_set_transform(Vector2.ZERO)

	func _picture() -> void:
		if picture != null and framed:
			# A part of her, cut out like a photo with round corners.
			var room := size - Vector2(17.0, 17.0)
			var edge := Ink.outline(room, 11.0, 40 + number % 5, 0.8)
			if part == "skin":
				edge = Ink.by_hand(Ink.egg(room * 0.5, room * 0.5, 40), 0.6, 40 + number % 5)
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for p in edge:
				points.append(p - room * 0.5)
				uvs.append(p / room)
			draw_colored_polygon(points, BEHIND)
			draw_colored_polygon(points, Color.WHITE, uvs, picture.get_texture())
			Ink.ink(get_canvas_item(), edge, room * -0.5, 1.8, Color(Style.INK, 0.8), 40 + number % 5)
		elif picture != null:
			var tall := size.y * fills
			var wide := tall * picture.size.x / picture.size.y
			draw_texture_rect(picture.get_texture(), Rect2(Vector2(-wide, -tall) * 0.5, Vector2(wide, tall)), false)
		elif icon_kind != "":
			pass  # (an Icon lies on it: it draws itself)
		elif not colors.is_empty():
			_yarn()

	## A ball of yarn of the colour that the hair will be.
	func _yarn() -> void:
		var item := get_canvas_item()
		var r := minf(size.x, size.y) * 0.355
		var ball := Ink.by_hand(Ink.egg(Vector2.ZERO, Vector2(r, r * 0.97), 26), 0.9, 3 + number)
		var lit: Color = colors[0]
		var dark: Color = colors[1]
		var gleam: Color = colors[2]
		# The loose end first: the ball lies on it.
		Ink.stroke(item, PackedVector2Array([Vector2(r * 0.35, r * 0.88), Vector2(r * 0.95, r * 1.10), Vector2(r * 1.22, r * 0.86)]), 5.4, Style.INK, 4)
		Ink.stroke(item, PackedVector2Array([Vector2(r * 0.35, r * 0.88), Vector2(r * 0.95, r * 1.10), Vector2(r * 1.22, r * 0.86)]), 2.6, lit, 4)
		Ink.cut_out(item, ball, Vector2.ZERO, lit, dark, r * 0.30)
		for k in 3:
			_thread(Vector2(-0.10, -0.02) * r, r * (0.42 + k * 0.23), -2.35, -0.72, gleam, 2.3)
		for k in 3:
			_thread(Vector2(-0.62, 0.72) * r, r * (0.52 + k * 0.25), -1.16, -0.16, dark, 2.1)
		Ink.ink(item, ball, Vector2.ZERO, 2.3, Style.INK, 2 + number)

	func _thread(middle: Vector2, r: float, from: float, to: float, tint: Color, wide: float) -> void:
		var points := PackedVector2Array()
		for k in 7:
			points.append(middle + Vector2.from_angle(lerpf(from, to, k / 6.0)) * r)
		Ink.stroke(get_canvas_item(), points, wide, tint, 3 + number)


## The slips of lighter paper under each group of pictures.
class Slips extends Control:
	var groups: Array[Rect2] = []

	func _draw() -> void:
		for i in groups.size():
			var edge := Ink.outline(groups[i].size, 14.0, 21 + i, 1.5)
			Ink.cut_out(get_canvas_item(), edge, groups[i].position, Color(1.0, 0.985, 0.90, 0.62), Color(Style.PAPER_DEEP, 0.40), 9.0)


## The red ring round the big child.
class BigRing extends Control:
	func _draw() -> void:
		var line := PackedVector2Array()
		for k in 73:
			var a := -2.05 + k / 72.0 * TAU * 1.045
			var way := Vector2(cos(a), sin(a))
			# Rounder than a box, squarer than an egg; it winds inward a little.
			var out := pow(pow(absf(way.x), 2.7) + pow(absf(way.y), 2.7), -1.0 / 2.7) * (1.0 - k * 0.00045)
			line.append(size * 0.5 + way * out * size * 0.5)
		Ink.stroke(get_canvas_item(), line, 11.0, Style.CHOSEN, 6)


# ------------------------------------------------------------ building the page

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Style.theme()
	_mirror = info.get("mirror", false)
	if look.is_empty():
		look = Game.look() if _mirror else Look.starts("girl")[0]
	look = Look.of(look)
	_kept = {"girl": Look.starts("girl")[0], "boy": Look.starts("boy")[0]}
	_kept[look["kind"]] = look.duplicate()

	stage = Stage.new()
	var wearing := {}
	if _mirror:
		for part: String in Game.wearing:
			if not part in ["head", "glasses"]:  # (they would hide what is being chosen)
				wearing[part] = Game.wearing[part]
	stage.who = look["kind"]
	stage.begin(_kept, wearing)
	stage.size = Vector2i(get_viewport_rect().size)
	stage.gui_disable_input = true
	add_child(stage)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	_looks = Looks.new()
	add_child(_looks)
	_looks.begin(self, stage, picture)
	get_tree().root.size_changed.connect(_looks.fit)
	_pictures = Pictures.new()
	add_child(_pictures)

	_ring = BigRing.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	add_child(_ring)
	_build_strip()
	_build_paper()
	_build_tabs()
	_build_foot()
	_veil = ColorRect.new()
	_veil.color = Color("4b4286")
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	resized.connect(_lay_out)
	_lay_out()
	RenderingServer.global_shader_parameter_set(&"world_tint", Stage.TINT)
	open_page(info.get("page", "hair" if _mirror else "kind"), true)
	# The page comes out of the dusk; what is behind it needs no drawing meanwhile.
	var tween := create_tween()
	tween.tween_interval(0.06)
	tween.tween_property(_veil, "color:a", 0.0, 0.32)
	tween.tween_callback(func() -> void:
		_veil.visible = false
		_rest_behind(true))


func _exit_tree() -> void:
	_rest_behind(false)


## The world of the game, or the picture behind the start screen, is not drawn while this page covers it.
func _rest_behind(on: bool) -> void:
	var behind := rests.duplicate()
	if hud != null:
		behind.append(get_tree().root.find_child("WorldView", true, false))
	for view in behind:
		if is_instance_valid(view) and view is SubViewport:
			(view as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


## For looks.gd.
func what_is_seen() -> Dictionary:
	return stage.what_is_seen()


func _dots(of: Vector2) -> Vector2i:
	return Vector2i((of * maxf(get_viewport_transform().get_scale().x, 1.0)).ceil())


func _build_strip() -> void:
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", Style.paper(6, 12.0))
	_strip.size = STRIP
	add_child(_strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_child(row)
	for i in 6:
		var card := Choice.new(Vector2(102.0, 132.0))
		card.part = "start"
		card.number = i
		card.fills = 0.97
		card.picture = _pictures.make("whole", _dots(Vector2(100.0, 128.0)))
		card.pressed.connect(_click.bind(card))
		row.add_child(card)


func _build_paper() -> void:
	_paper = Panel.new()
	_paper.add_theme_stylebox_override("panel", Style.paper(2))
	_paper.size = PAPER
	add_child(_paper)
	_name = Style.words("", 30, true)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(20.0, PAPER.y - 50.0)
	_name.size = Vector2(PAPER.x - 40.0, 40.0)
	_paper.add_child(_name)


func _build_tabs() -> void:
	var at := 0
	for one: String in PAGES:
		var tab := Choice.new(Vector2(84.0, TABS))
		tab.part = "page"
		tab.id = one
		tab.icon_kind = "maker_" + one
		tab.number = at
		tab.pressed.connect(_click.bind(tab))
		var back := Panel.new()
		back.name = "Back"
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.show_behind_parent = true
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab.add_child(back)
		var sign := Icon.new("maker_" + one, 42.0)
		sign.position = Vector2(21.0, 5.0)
		sign.size = Vector2.ONE * 42.0
		tab.add_child(sign)
		add_child(tab)
		_tabs.append(tab)
		at += 1
	for side: String in ["ps_l1", "ps_r1"]:
		var sign := Icon.new(side, 40.0)
		sign.name = side
		sign.size = Vector2.ONE * 40.0
		add_child(sign)


func _build_foot() -> void:
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 12)
	_foot.alignment = BoxContainer.ALIGNMENT_END
	add_child(_foot)
	for entry: Array in [["Takaisin", "ps_circle", "quiet", back], ["Yllätys", "ps_triangle", "quiet", surprise], ["Valmis", "ps_square", "press", finish]]:
		var button := Block.new(entry[0], entry[1], entry[2], 34.0)
		button.custom_minimum_size.y = FOOT
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_stylebox_override("focus", Style.ring(4.0, 6.0))
		button.pressed.connect(entry[3])
		_foot.add_child(button)
		buttons[entry[0]] = button
	# The dice beside its word, and the check that says ready.
	for pair: Array in [["Yllätys", "dice", 44.0], ["Valmis", "ready", 38.0]]:
		var button: Block = buttons[pair[0]]
		var big: float = pair[2]
		var sign := Icon.new(pair[1], big)
		sign.size = Vector2.ONE * big
		sign.pivot_offset = sign.size * 0.5
		sign.name = "Sign"
		button.add_child(sign)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box: StyleBox = button.get_theme_stylebox(state)
			box.content_margin_right = big + 18.0
		var place := func() -> void: sign.position = Vector2(button.size.x - big - 11.0, (button.size.y - big) * 0.5 - 3.0)
		button.resized.connect(place)
		place.call_deferred()


## Everything has its place: the tabs and the buttons always the same one, on the right.
func _lay_out() -> void:
	var right := size.x - SIDE
	var first := right - PAPER.x
	for i in _tabs.size():
		_tabs[i].position = Vector2(first + 46.0 + i * ((PAPER.x - 92.0 - 84.0) / (_tabs.size() - 1)), 14.0)
	get_node("ps_l1").position = Vector2(first, 22.0)
	get_node("ps_r1").position = Vector2(right - 40.0, 22.0)
	_paper.position = Vector2(first, 84.0 + (size.y - 720.0) * 0.5)
	_strip.position = Vector2(SIDE, size.y - STRIP.y - 18.0)
	_foot.size = Vector2(PAPER.x if page != "kind" else right - SIDE - STRIP.x - 18.0 - SIDE, FOOT)
	_foot.position = Vector2(right - _foot.size.x, size.y - FOOT - 18.0)
	stage.room = Vector2(0.0, 1.0) if page in ["kind", ""] else Vector2(0.0, first / size.x)


# ------------------------------------------------------------ the pages

func open_page(which: String, at_once := false) -> void:
	var before := page
	page = which
	_lay_out()
	for tab in _tabs:
		(tab.get_node("Back") as Panel).add_theme_stylebox_override("panel", Style.block("press" if tab.id == which else "quiet", "up"))
	if which == "kind":
		stage.look_at_both(at_once)
		_slide(_paper, false, Vector2(PAPER.x + 60.0, 0.0), at_once)
		_slide(_strip, true, Vector2(0.0, STRIP.y + 60.0), at_once)
		_fill_strip()
		lines = [_tabs, [null, null], _strip.get_child(0).get_children(), _foot.get_children()]
		_line = 1
		_col = 0 if look["kind"] == "girl" else 1
	else:
		stage.dress(which != "own")
		if before == "kind" or before == "":
			stage.look_at_one(look["kind"], at_once)
			_slide(_strip, false, Vector2(0.0, STRIP.y + 60.0), at_once)
			_slide(_paper, true, Vector2(PAPER.x + 60.0, 0.0), at_once)
		_fill_shelf()
		_enter(1)
	_mark()


## Paper comes in from the side it belongs to, or goes there.
func _slide(what: Control, here: bool, away: Vector2, at_once: bool) -> void:
	if what.has_meta("moving"):
		(what.get_meta("moving") as Tween).kill()
	var home := what.position
	if at_once or (not here and not what.visible):
		what.visible = here
		return
	what.visible = true
	if here:
		what.position = home + away
	var tween := create_tween()
	tween.tween_property(what, "position", home if here else home + away, 0.30 if here else 0.18) \
			.set_ease(Tween.EASE_OUT if here else Tween.EASE_IN).set_trans(Tween.TRANS_BACK if here else Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		what.visible = here
		what.position = home)
	what.set_meta("moving", tween)


## The six ready children of the girl or of the boy.
func _fill_strip() -> void:
	var starts := Look.starts(look["kind"])
	for card: Choice in _strip.get_child(0).get_children():
		card.whole = starts[card.number]
		_pictures.ask(card.picture, card.whole)
		card.set_process(true)


func _fill_shelf() -> void:
	if _shelf != null:
		for one in _shelf.get_children():
			if one is Choice and one.picture != null:
				_pictures.drop(one.picture)
		_shelf.queue_free()
	_shelf = Control.new()
	_shelf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_shelf)
	var slips := Slips.new()
	slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(slips)
	lines = [_tabs]
	var groups: Array = SHELVES[page]
	var high := 0.0
	for group: Array in groups:
		high += ceilf(Look.choices(group[0], look["kind"]).size() / float(_across(group))) * group[2].y
	# What is left over is shared between the groups.
	var room := PAPER.y - 58.0 - 14.0
	var gap := minf((room - high) / (groups.size() + 0.35), 34.0)
	var y := 14.0 + (room - high - gap * (groups.size() - 1)) * 0.5
	for group: Array in groups:
		var ids := Look.choices(group[0], look["kind"])
		var across := _across(group)
		var cell: Vector2 = group[2]
		if across != group[1]:
			cell.x = cell.x * group[1] / across
		var x := (PAPER.x - cell.x * mini(across, ids.size())) * 0.5
		slips.groups.append(Rect2(x - 7.0, y - 6.0, cell.x * mini(across, ids.size()) + 14.0, cell.y * ceilf(ids.size() / float(across)) + 12.0))
		var line: Array = []
		for i in ids.size():
			var one := Choice.new(cell)
			one.part = group[0]
			one.id = ids[i]
			one.number = i
			one.fills = group[4]
			if group[3] == "":
				var hair: Dictionary = Look.HAIR_COLORS[ids[i]]
				one.colors = [hair["color"][0], hair["color"][1], hair["gleam"][0]]
			else:
				one.framed = group[4] == 0.0
				var tall: float = cell.y * group[4]
				var drawn := cell - Vector2(17.0, 17.0) if one.framed else Vector2(minf(tall * 1.12, cell.x * 1.1), tall)
				one.picture = _pictures.make(group[3], _dots(drawn))
			one.pressed.connect(_click.bind(one))
			@warning_ignore("integer_division")
			var row := i / across
			# (The last row stands in the middle, if it is not full.)
			var in_row := mini(across, ids.size() - row * across)
			one.position = Vector2(x + (i % across + (across - in_row) * 0.5) * cell.x, y + row * cell.y)
			_shelf.add_child(one)
			if i % across == 0:
				line = []
				lines.append(line)
			line.append(one)
		y += cell.y * ceilf(ids.size() / float(across)) + gap
	lines.append(_foot.get_children())
	_draw_pictures()


## How many stand side by side: twelve go into three rows of four.
func _across(group: Array) -> int:
	return 4 if group[0] == "hair" and Look.choices("hair", look["kind"]).size() == 12 else group[1]


## Asks for the pictures that show the child as it is now, each with its own hair, ears ...
func _draw_pictures() -> void:
	if _shelf == null:
		return
	for one in _shelf.get_children():
		if one is Choice and one.picture != null:
			var with := look.duplicate()
			with[one.part] = one.id
			_pictures.ask(one.picture, with)
			one.set_process(true)


# ------------------------------------------------------------ where the ring is

func _part_of(line: int) -> String:
	if line <= 0 or line >= lines.size() - 1:
		return ""
	return "kind" if lines[line][0] == null else lines[line][0].part


## The ring comes to this line. In a new group it goes to what the child already has, so that nothing changes by passing.
func _enter(line: int, from_x := -1.0) -> void:
	var part := _part_of(line)
	if part == "":
		_line = line
		if line == 0:
			_col = PAGES.find(page)
		else:
			_col = lines[line].size() - 1
		return
	if part == "kind":
		_line = line
		_col = 0 if look["kind"] == "girl" else 1
		return
	if from_x >= 0.0:
		_line = line
		_col = 0
		for i in lines[line].size():
			if absf(_middle(lines[line][i]) - from_x) < absf(_middle(lines[line][_col]) - from_x):
				_col = i
		return
	_line = line
	_col = 0
	for l in lines.size():
		if _part_of(l) == part:
			for i in lines[l].size():
				if _is_mine(lines[l][i]):
					_line = l
					_col = i
					return


func _middle(one: Control) -> float:
	return one.position.x + one.size.x * 0.5


func _is_mine(one: Choice) -> bool:
	return one.whole == look if one.part == "start" else look.get(one.part) == one.id


## Shows where the ring is and what belongs to the child.
func _mark() -> void:
	var at: Control = lines[_line][_col]
	for l in lines.size():
		for one in lines[l]:
			if one is Choice:
				one.ringed = one == at and (l > 0 or _line == 0)
				if l > 0:
					one.mine = _is_mine(one)
	var focus := get_viewport().gui_get_focus_owner()
	if at is Block:
		at.grab_focus()
	elif focus != null and is_ancestor_of(focus):
		focus.release_focus()
	var part := _part_of(_line)
	if at is Choice and part != "" and part != "start":
		_name.text = Look.TABLES[part][at.id].get("name", "")  # (a colour has none)
	elif page != "kind":
		var first: String = SHELVES[page][0][0]
		_name.text = Look.TABLES[first][look[first]].get("name", "")
	if NEAR.has(part):
		stage.view(NEAR[part])
	stage.from_behind = part == "tail"
	_ring.visible = false


func _go(way: Vector2i) -> void:
	var part := _part_of(_line)
	if way.x != 0:
		_col = posmod(_col + way.x, lines[_line].size())
		if _line == 0:
			_note(-3)
			_open_tab(PAGES[_col])
			return
		if part == "kind":
			_choose_kind("girl" if _col == 0 else "boy")
		_try_on()
		_note()
	else:
		var to := _line + way.y
		if to < 0 or to >= lines.size():
			return  # (nothing further that way)
		var same := _part_of(to) == part and part != ""
		_enter(to, _middle(lines[_line][_col]) if same else -1.0)
		if same:
			_try_on()
		_note()
	_mark()


## A soft note, higher the further to the right: going along a shelf plays a little tune.
func _note(more := 0) -> void:
	var step: int = NOTES[clampi(_col % NOTES.size(), 0, NOTES.size() - 1)] + more - (_line % 3) * 3
	Sfx.play("maker_note", -7.0, pow(2.0, step / 12.0))


## The child gets what the ring is on.
func _try_on() -> void:
	var one: Variant = lines[_line][_col]
	if not one is Choice or one.part == "page" or _is_mine(one):
		return
	if one.part == "start":
		look = one.whole.duplicate()
		_kept[look["kind"]] = look.duplicate()
		stage.surprise(look)
		return
	look[one.part] = one.id
	_kept[look["kind"]] = look.duplicate()
	stage.change(look, one.part)
	_draw_pictures()


func _choose_kind(kind: String) -> void:
	if look["kind"] == kind:
		return
	_kept[look["kind"]] = look.duplicate()
	look = _kept[kind].duplicate()
	stage.mark(kind)
	_fill_strip()


func _open_tab(which: String) -> void:
	if which == page:
		return
	var in_tabs := _line == 0
	open_page(which)
	if in_tabs:
		_line = 0
		_col = PAGES.find(which)
	_mark()


# ------------------------------------------------------------ the buttons

## ✕: this one. The ring goes on to the next thing by itself.
func press() -> void:
	var at: Variant = lines[_line][_col]
	if at is Block:
		at.pressed.emit()
		return
	var part := _part_of(_line)
	if _line == 0:
		_enter(1)
		_mark()
		_note()
		return
	if at is Choice:
		at.poke()
	Sfx.play("pop", -8.0, randf_range(0.94, 1.06))
	if part == "kind":
		stage.greet("laugh")
		open_page("hair")
		return
	if part == "start":
		stage.greet("laugh")
		_enter(lines.size() - 1)
		_mark()
		return
	stage.puff()
	var next := _line
	while _part_of(next) == part:
		next += 1
	if next < lines.size() - 1 or page == PAGES[-1]:
		_enter(next)
		_mark()
	else:
		_open_tab(PAGES[PAGES.find(page) + 1])


## A mouse or a finger on one of the pictures.
func _click(one: Choice) -> void:
	if not _open:
		return
	if one.part == "page":
		Sfx.play("maker_note", -7.0, 0.84)
		_open_tab(one.id)
		_enter(1)
		_mark()
		return
	for l in lines.size():
		if lines[l].has(one):
			_line = l
			_col = lines[l].find(one)
	_try_on()
	_note()
	_mark()


## L1 and R1 (hud.gd calls this too).
func turn(way: int) -> void:
	var to := PAGES.find(page) + way
	if to < 0 or to >= PAGES.size():
		return
	Sfx.play("maker_note", -7.0, 0.84 if way < 0 else 1.0)
	_open_tab(PAGES[to])


## △: a whole child by chance.
func surprise() -> void:
	if _over:
		return
	look = Look.random(look["kind"], look)
	_kept[look["kind"]] = look.duplicate()
	var sign: Control = buttons["Yllätys"].get_node("Sign")
	var tween := create_tween()
	tween.tween_property(sign, "rotation", sign.rotation + TAU, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Sfx.play("maker_poof", -4.0, randf_range(0.94, 1.08))
	stage.surprise(look)
	_draw_pictures()
	# The ring goes to what she has now, on the same shelf (a child by chance is none of the ready ones).
	var part := _part_of(_line)
	if part != "" and part != "kind":
		_enter(_line if part != "start" else 1)
	_mark()


## □: this is the one.
func finish() -> void:
	if _over:
		return
	_over = true
	Sfx.play("maker_ready", -4.0)
	stage.cheer()
	if _mirror:
		Game.set_look(look)
		Game.save_game()
		done.emit(look)
		await get_tree().create_timer(0.75).timeout
		if hud != null and is_inside_tree():
			hud.close_window()
		return
	done.emit(look)


## ○: to the page before, and from the first one out. In the game it leaves at once, and she is as she was.
func back() -> void:
	if _over:
		return
	if _mirror:
		_over = true
		left.emit()
		if hud != null:
			hud.close_window()
		return
	if page == "kind":
		_over = true
		Sfx.play("close")
		left.emit()
		return
	turn(-1)


# ------------------------------------------------------------ the name beside the child

## Puts a board (name_board.gd) on the right, and the child stays big on the left.
func show_board(board: Control) -> void:
	_board = board
	_over = true
	for one: Control in _tabs + [_paper, _strip, _foot, _ring, get_node("ps_l1"), get_node("ps_r1")]:
		one.visible = false
	var place := CenterContainer.new()
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.name = "Place"
	place.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(place)
	place.add_child(board)
	var wide := board.get_combined_minimum_size().x
	place.anchor_left = 1.0
	place.offset_left = -wide - SIDE
	place.offset_right = -SIDE
	if page == "kind":
		stage.look_at_one(look["kind"])
	stage.view("whole")
	stage.from_behind = false
	# (A little to the right of the middle of what is free: there the kitten beside her has room as well.)
	var free := (size.x - wide - SIDE) / size.x
	stage.room = Vector2(free * 0.16, free)
	Style.come(board)


## Back from the name to the page she came from.
func take_board_away() -> void:
	if _board == null:
		return
	_board.get_parent().queue_free()
	_board = null
	_over = false
	for one: Control in _tabs + [_foot, get_node("ps_l1"), get_node("ps_r1")]:
		one.visible = true
	(_strip if page == "kind" else _paper).visible = true
	_open = true
	if page == "kind":
		stage.look_at_both()
	_lay_out()
	_line = lines.size() - 1
	_col = lines[_line].size() - 1
	_mark()


# ------------------------------------------------------------ buttons, keys, the mouse

func _process(delta: float) -> void:
	if not _open:
		_quiet += delta
		_shown_for += delta
		_open = _quiet > QUIET or _shown_for > LONGEST_WAIT
	if _board != null or _over:
		_ring.visible = false
		return
	_hold(delta)
	# The right stick turns the child round.
	if Controls.last_pad >= 0:
		var push := Input.get_joy_axis(Controls.last_pad, JOY_AXIS_RIGHT_X)
		if absf(push) > 0.25:
			stage.turn_by(push * 3.4 * delta)
	if page == "kind":
		_ring_the_child()


## The big ring stands round the chosen child as soon as the view has come to rest.
func _ring_the_child() -> void:
	var box := stage.box_of(look["kind"])
	var rect := Rect2(box.position * size, box.size * size)
	var here := _part_of(_line) == "kind"
	if here and rect.position.distance_to(_ring.get_meta("last", Vector2.INF)) < 0.35:
		if not _ring.visible:
			_ring.size = rect.size.round()
			_ring.queue_redraw()
			Style.come(_ring, 0.9)
		_ring.position = rect.position
	elif not here:
		_ring.visible = false
	_ring.set_meta("last", rect.position)


## Holding an arrow, or the stick, goes on along the shelf. (What is held is known from the events of this player
## alone: in a game for two the other one may be holding an arrow of her own.)
func _hold(delta: float) -> void:
	if _held == Vector2i.ZERO:
		return
	_held_for += delta
	if _held_for > HOLD:
		_held_for -= AGAIN
		_go(_held)


func _step(way: Vector2i) -> void:
	_held = way
	_held_for = 0.0
	_go(way)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held = Vector2i.ZERO


## Which way a button or a key goes: the arrows, or WASD.
static func _way_of(event: InputEvent) -> Vector2i:
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if event.is_action("ui_left") or key == KEY_A:
		return Vector2i.LEFT
	if event.is_action("ui_right") or key == KEY_D:
		return Vector2i.RIGHT
	if event.is_action("ui_up") or key == KEY_W:
		return Vector2i.UP
	if event.is_action("ui_down") or key == KEY_S:
		return Vector2i.DOWN
	return Vector2i.ZERO


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and not event.is_pressed() and Controls.is_mine(event) and _way_of(event) == _held:
		_held = Vector2i.ZERO
	if _board != null or _over or not is_visible_in_tree():
		return
	if event is InputEventJoypadMotion:
		if Controls.is_mine(event) and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			_push(Vector2(Input.get_joy_axis(event.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(event.device, JOY_AXIS_LEFT_Y)))
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or not Controls.is_mine(event):
		return
	if event.is_action_pressed("fullscreen") or event.is_action_pressed("music"):
		return
	if not _open:
		# Still tapping from before: nothing happens yet.
		if not event.is_echo():
			_quiet = 0.0
		get_viewport().set_input_as_handled()
		return
	Controls.last_pad = event.device if event is InputEventJoypadButton else -1
	if not event.is_echo() and not _on_button(event):
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## What a button or a key does. False if it is not for this page.
func _on_button(event: InputEvent) -> bool:
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	var button := (event as InputEventJoypadButton).button_index if event is InputEventJoypadButton else JOY_BUTTON_INVALID
	var way := _way_of(event)
	if way != Vector2i.ZERO:
		_step(way)
	elif event.is_action_pressed("bar_prev"):
		turn(-1)
	elif event.is_action_pressed("bar_next"):
		turn(1)
	elif event.is_action_pressed("interact") or button == JOY_BUTTON_START:
		finish()
	elif event.is_action_pressed("eat"):
		surprise()
	elif button == JOY_BUTTON_B or key == KEY_ESCAPE or key == KEY_BACKSPACE:
		back()
	elif event.is_action_pressed("ui_accept"):
		press()
	else:
		return false
	return true


## The left stick as steps: it must come back before it counts again.
func _push(tilt: Vector2) -> void:
	var way := Vector2i.ZERO
	var enough := 0.35 if _stick != Vector2i.ZERO else 0.6
	if tilt.length() > enough:
		way = Vector2i(signi(int(tilt.x * 100.0)), 0) if absf(tilt.x) > absf(tilt.y) else Vector2i(0, signi(int(tilt.y * 100.0)))
	if way == _stick:
		return
	_stick = way
	if way == Vector2i.ZERO:
		_held = Vector2i.ZERO
	elif _open:
		_step(way)


## The mouse on the big picture: pulling turns the child, a tap makes her laugh, or chooses one of the two.
func _gui_input(event: InputEvent) -> void:
	if _over or not _open:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pulled = 0.0
			return
		if _pulled >= 0.0 and _pulled < 9.0:
			_tap(event.position)
		_pulled = -1.0
	elif event is InputEventMouseMotion and _pulled >= 0.0:
		_pulled += event.relative.length()
		if _pulled >= 9.0:
			stage.turn_by(event.relative.x * 0.011)


func _tap(at: Vector2) -> void:
	if page != "kind":
		if at.x < _paper.position.x:
			Sfx.play("pop", -9.0, randf_range(0.95, 1.1))
			stage.greet(["laugh", "wave", "hair", "clothes"].pick_random())
		return
	for kind: String in Look.KINDS:
		var box := stage.box_of(kind)
		if Rect2(box.position * size, box.size * size).has_point(at):
			if look["kind"] == kind and _part_of(_line) == "kind":
				press()  # the one who has the ring already: on with that one
				return
			_line = 1
			_col = 0 if kind == "girl" else 1
			_choose_kind(kind)
			_note()
			_mark()
