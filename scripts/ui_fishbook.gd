extends Control
## Kalakirja: the old notebook in which her fish live. One leaf for each water: on the left all that
## swim there, the ones she has not caught only as shapes; on the right the one she looks at, alive,
## with its story. L1 and R1 (or the arrows over the edge) turn the leaf. When every fish of a water is
## there the leaf gets its stamp, and she a present (BOOK_GIFTS in fishes.gd). The last leaf tells what
## kind of fisher she is and what odd things have come up with her line.
##
## hud.open_book() opens it. info: {"water": "lake"} begins at that leaf.
## Game.extra["book_gifts"] = the waters whose present she has had.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Block := preload("res://scripts/ui_button.gd")
const Items := preload("res://scripts/items.gd")
const Look := preload("res://scripts/look.gd")
const Fishes := preload("res://scripts/fishes.gd")
const FishModels := preload("res://scripts/fish_models.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Gear := preload("res://scripts/gear.gd")
const Waters := preload("res://scripts/ui_waters.gd")
const INK_SHADER := preload("res://shaders/fish_page.gdshader")

const BIG := Vector2(1120.0, 590.0)
const PAGE := Vector2(532.0, 556.0)
const HOLLOW := Color("ccb88e")
const BAND := Vector2(476.0, 104.0)
const GRID := Vector2(484.0, 384.0)
const WINDOW := Vector2(472.0, 236.0)
## So many pieces of the grid's picture make one metre.
const DOTS := 100.0

## The leaf she looked at last, and the fish on it.
static var last_leaf := 0
static var last_fish := ""

var hud
var info := {}

var _frame: Control
var _leaves: Array = []          # {"water", "title", "ids", "part"}
var _at := 0
var _left: Leaf
var _right: Leaf
var _turning := 0.0              # seconds until she may turn again
var _tabs: Array[Tab] = []
var _purse: Label
var _purse_box: PanelContainer
var _sounds: Node


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var space := get_tree().root.find_child("Space", true, false)
	if space != null and space.get("fishing") != null:
		_sounds = space.fishing.sounds
		_sounds.prepare()
	_leaves = leaves()
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_CENTER)
	_frame.offset_left = -BIG.x * 0.5
	_frame.offset_right = BIG.x * 0.5
	_frame.offset_top = -BIG.y * 0.5 + 24.0
	_frame.offset_bottom = BIG.y * 0.5 + 24.0
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.size = BIG
	var tab := minf(84.0, (BIG.x - 200.0) / _leaves.size())
	for k in _leaves.size():
		var one := Tab.new(_leaves[k]["water"], Vector2(tab - 8.0, 70.0))
		one.rest = Vector2((BIG.x - tab * _leaves.size()) * 0.5 + 4.0 + tab * k, -54.0)
		one.position = one.rest
		one.pressed.connect(func() -> void: go(k))
		_frame.add_child(one)
		_tabs.append(one)
	for side in 2:
		var sign := Icon.new(["ps_l1", "ps_r1"][side], 44.0)
		sign.position = Vector2(26.0 if side == 0 else BIG.x - 70.0, -52.0)
		_frame.add_child(sign)
	var cover := Cover.new()
	cover.size = BIG
	_frame.add_child(cover)
	var shut := Block.new("Sulje", "ps_circle", "quiet", 34.0)
	shut.focus_mode = Control.FOCUS_NONE
	shut.pressed.connect(func() -> void: hud.step_back())
	add_child(shut)
	shut.reset_size()
	shut.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	shut.offset_left = -shut.size.x - 22.0
	shut.offset_top = -shut.size.y - 14.0
	shut.offset_right = -22.0
	shut.offset_bottom = -14.0
	Style.come(_frame, 0.9)
	_at = _first_leaf()
	_lay(_at, last_fish)
	_mark_tabs()
	_look_for_present.call_deferred()


func leaving() -> void:
	last_leaf = _at


## The leaves there are now: one for a small water, two for the sea, and the fisher's own at the end.
static func leaves() -> Array:
	var all := []
	for leaf: Array in Fishes.LEAVES:
		var ids: Array = Fishes.page(leaf[0])
		if ids.size() <= 9:
			all.append({"water": leaf[0], "title": leaf[1], "ids": ids})
		else:
			var half := ceili(ids.size() * 0.5)
			all.append({"water": leaf[0], "title": leaf[1], "ids": ids.slice(0, half)})
			all.append({"water": leaf[0], "title": "Avomeri" if leaf[0] == "sea" else leaf[1], "ids": ids.slice(half)})
	if Fisher.open() or not Fisher.finds().is_empty():
		all.append({"water": "fisher", "title": "", "ids": Gear.FINDS.keys()})
	return all


## Is every fish of this water caught? (The legend is not asked for: it is a story of its own.)
static func full(water: String) -> bool:
	return Fishes.page(water).all(func(id: String) -> bool: return int(Fishes.FISHES[id]["rare"]) == 3 or got(id))


static func got(id: String) -> bool:
	if Gear.FINDS.has(id):
		return int(Fisher.finds().get(id, 0)) > 0
	return int(Game.caught().get(id, 0)) > 0


## The waters whose present she has had already.
static func gifts() -> Array:
	if typeof(Game.extra.get("book_gifts")) != TYPE_ARRAY:
		Game.extra["book_gifts"] = []
	return Game.extra["book_gifts"]


func _first_leaf() -> int:
	for k in _leaves.size():
		var water: String = _leaves[k]["water"]
		if info.has("water") and water == info["water"]:
			return k
	for k in _leaves.size():
		var water: String = _leaves[k]["water"]
		if Fishes.BOOK_GIFTS.has(water) and full(water) and not water in gifts():
			return k
	if last_leaf < _leaves.size() and (last_leaf > 0 or last_fish != ""):
		return last_leaf
	for k in _leaves.size():
		if (_leaves[k]["ids"] as Array).any(got):
			return k
	return 0


func play(what: String, volume_db := 0.0, pitch := 1.0) -> void:
	if _sounds != null:
		_sounds.play(what, volume_db, pitch)


# ------------------------------------------------------------ the leaves

func _lay(k: int, chosen := "") -> void:
	var leaf: Dictionary = _leaves[k]
	_left = Leaf.new(self, true)
	_right = Leaf.new(self, false)
	for page: Leaf in [_left, _right]:
		_frame.add_child(page)
	var ids: Array = leaf["ids"]
	if not chosen in ids:
		chosen = ids[0]
		for id: String in ids:
			if got(id):
				chosen = id
				break
	_left.fill(leaf)
	_choose_soon(chosen)


func _choose_soon(id: String) -> void:
	for spot in _left.spots:
		if spot.id == id:
			spot.grab_focus.call_deferred()
			return


func show_one(spot: Spot) -> void:
	last_fish = spot.id
	if _right != null:
		_right.tell(spot.id)


func turn(step: int) -> void:
	go(posmod(_at + step, _leaves.size()), step)


func go(k: int, step := 0) -> void:
	if k == _at or _turning > 0.0:
		return
	if step == 0:
		step = 1 if k > _at else -1
	_turning = 0.36
	Sfx.play("page", -7.0, randf_range(0.92, 1.08))
	var old_left := _left
	var old_right := _right
	_at = k
	last_leaf = k
	_lay(k)
	_mark_tabs()
	# The leaf that lifts shows its old side until it stands upright, and then its new one.
	var goes := old_right if step > 0 else old_left
	var stays := old_left if step > 0 else old_right
	var comes := _left if step > 0 else _right
	_frame.move_child(goes, -1)
	_frame.move_child(comes, -1)
	for spot in old_left.spots:
		spot.focus_mode = Control.FOCUS_NONE
	comes.scale.x = 0.0
	var tween := create_tween()
	tween.tween_method(goes.bend, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(goes.queue_free)
	tween.tween_method(comes.bend, 1.0, 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		stays.queue_free()
		_look_for_present())


func _process(delta: float) -> void:
	_turning = maxf(0.0, _turning - delta)


func _mark_tabs() -> void:
	for k in _tabs.size():
		_tabs[k].up = k == _at
		_tabs[k].queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()


# ------------------------------------------------------------ the stamp and the present

func _look_for_present() -> void:
	var water: String = _leaves[_at]["water"]
	if not Fishes.BOOK_GIFTS.has(water) or not full(water) or water in gifts():
		return
	gifts().append(water)
	var gift: Dictionary = Fishes.BOOK_GIFTS[water]
	var before: int = Game.coins
	Game.coins += int(gift["coins"])
	var item: String = gift.get("item", "")
	if Items.ITEMS.has(item) and not Game.has(item) and Look.suits(item, Game.look()):
		Game.add(item)
	else:
		item = ""
	Game.save_game()
	Game.changed.emit()
	var page := _left
	page.stamp.fall(func() -> void:
		play("stamp")
		var tween := create_tween()
		tween.tween_interval(0.45)
		tween.tween_callback(_show_present.bind(before, item)))


func _show_present(before: int, item: String) -> void:
	_purse_box = PanelContainer.new()
	_purse_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse_box.add_theme_stylebox_override("panel", Style.note(2, 16.0, 6.0, Style.PAGE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_purse_box.add_child(row)
	row.add_child(Icon.new("coin", 44.0))
	_purse = Style.words(str(before), Style.NAMES, true)
	row.add_child(_purse)
	if item != "":
		row.add_child(Icon.new(item, 64.0))
	_frame.add_child(_purse_box)
	_purse_box.reset_size()
	_purse_box.position = Vector2(PAGE.x * 0.5 - _purse_box.size.x * 0.5, BIG.y * 0.42)
	_purse_box.pivot_offset = _purse_box.size * 0.5
	_purse_box.rotation_degrees = -2.0
	Style.come(_purse_box)
	play("coins")
	var count := create_tween()
	count.tween_method(func(coins: float) -> void: _purse.text = str(int(coins)), float(before), float(Game.coins), 0.8)
	count.tween_interval(1.5)
	count.tween_callback(func() -> void: Style.go(_purse_box))


# ------------------------------------------------------------ what it is made of

## The red cover, and the edges of the leaves under the open ones.
class Cover extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var cover := Ink.outline(size, 20.0, 6, 1.6)
		Ink.shadow(item, cover, Vector2(4.0, 10.0))
		Ink.cut_out(item, cover, Vector2.ZERO, Pal.SCARLET, Pal.RED[1], 14.0)
		Ink.ink(item, cover, Vector2.ZERO, 3.0)
		for side in 2:
			for k in 2:
				var out := 8.0 - k * 4.0
				var at := Vector2(28.0 - out if side == 0 else size.x * 0.5 + out, 14.0 + k * 2.0)
				var page := Ink.outline(PAGE, 9.0, 21 + side * 5 + k, 1.4)
				Ink.cut_out(item, page, at, Style.PAGE, Style.PAPER_DEEP, 20.0)
				Ink.ink(item, page, at, 1.5, Style.INK, side + k)


## A bookmark with the picture of its water.
class Tab extends Button:
	var water := ""
	var up := false
	var rest := Vector2.ZERO
	var _stands := 0.0

	func _init(which: String, big: Vector2) -> void:
		water = which
		size = big
		focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		var to := 1.0 if up else (0.35 if is_hovered() else 0.0)
		if absf(_stands - to) > 0.002:
			_stands = lerpf(_stands, to, 1.0 - exp(-delta * 14.0))
			position.y = rest.y - 15.0 * _stands

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size + Vector2(0.0, 20.0), 12.0, 41 + get_index() % 7, 1.4)
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAGE if up else Style.PAPER, Style.PAPER_DEEP, 10.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.4)
		var room := Rect2(8.0, 8.0, size.x - 16.0, 44.0)
		if water == "fisher":
			var middle := room.get_center()
			Icon.paint(self, "lure_fly", Rect2(middle - Vector2(23.0, 23.0), Vector2(46.0, 46.0)))
		else:
			Waters.paint(self, room, water, true)
		if not up:
			draw_colored_polygon(Ink.outline(room.size, 6.0, 3, 0.5) * Transform2D(0.0, -room.position), Color(Style.PAPER_DEEP, 0.30))


## One page. The left one has the band, the fish and their places; the right one tells of one of them.
class Leaf extends Node2D:
	var book
	var left := true
	var spots: Array[Spot] = []
	var stamp: Stamp
	var _sheet: Sheet
	var _stage: Stage
	var _things: Control
	var _id := ""

	func _init(owner_: Node, is_left: bool) -> void:
		book = owner_
		left = is_left
		# (It turns round the fold in the middle.)
		position = Vector2(BIG.x * 0.5, 16.0)
		_sheet = Sheet.new(is_left)
		_sheet.theme = Style.theme()
		add_child(_sheet)

	## 0: it lies flat, 1: it stands upright.
	func bend(much: float) -> void:
		var side := -1.0 if left else 1.0
		scale.x = maxf(0.001, 1.0 - much)
		skew = side * 0.16 * sin(clampf(much, 0.0, 1.0) * PI * 0.5) * (1.0 if much < 1.0 else 0.0)
		_sheet.modulate = Color.WHITE.lerp(Color(0.80, 0.74, 0.66), clampf(much, 0.0, 1.0))

	func fill(leaf: Dictionary) -> void:
		var water: String = leaf["water"]
		var ids: Array = leaf["ids"]
		var top := Vector2(-PAGE.x + 26.0, 22.0)
		if water == "fisher":
			var card := FisherCard.new()
			card.position = top
			_sheet.add_child(card)
		else:
			var band := Band.new(water, leaf["title"], "%d/%d" % [ids.filter(book.got).size(), ids.size()])
			band.position = top
			_sheet.add_child(band)
		_stage = Stage.new(GRID)
		_stage.position = Vector2(-PAGE.x + 24.0, 142.0)
		_sheet.add_child(_stage)
		var across := 3
		var down := ceili(ids.size() / 3.0)
		var cell := Vector2(GRID.x / across, GRID.y / maxf(3.0, down)) if down > 2 else Vector2(GRID.x / across, 172.0)
		for k in ids.size():
			var id: String = ids[k]
			var line := k / across
			# (A row that is not full stands in the middle.)
			var here := mini(across, ids.size() - line * across)
			var at := Vector2((k % across + (across - here) * 0.5) * cell.x, line * cell.y + (0.0 if down > 2 else 12.0))
			# (The legend has a frame round it.)
			var edge := 23.0 if Fishes.FISHES.has(id) and int(Fishes.FISHES[id]["rare"]) == 3 else 13.0
			_stage.put(id, Rect2(at + Vector2.ONE * edge, cell - Vector2.ONE * edge * 2.0), book.got(id), 0.35)
			var spot := Spot.new(id, book)
			spot.size = cell - Vector2(10.0, 10.0)
			spot.position = _stage.position + at + Vector2(5.0, 5.0)
			_sheet.add_child(spot)
			spots.append(spot)
		for k in spots.size():
			spots[k].across = k % across
			var line := k / across
			var here := mini(across, spots.size() - line * across)
			spots[k].first = k % across == 0
			spots[k].last = k % across == here - 1
			_join(spots[k], SIDE_LEFT, spots[k - 1 if k % across > 0 else line * across + here - 1])
			_join(spots[k], SIDE_RIGHT, spots[k + 1 if k % across < here - 1 else line * across])
			_join(spots[k], SIDE_TOP, spots[mini(posmod(line - 1, down) * across + k % across, spots.size() - 1)])
			_join(spots[k], SIDE_BOTTOM, spots[mini(posmod(line + 1, down) * across + k % across, spots.size() - 1)])
		stamp = Stamp.new()
		stamp.position = Vector2(-80.0, 78.0)
		stamp.visible = Fishes.BOOK_GIFTS.has(water) and water in book.gifts()
		stamp.golden = Fishes.BOOK_GIFTS.has(water) and Fishes.page(water).all(book.got)
		_sheet.add_child(stamp)

	func _join(from: Control, side: int, to: Control) -> void:
		from.set_focus_neighbor(side, from.get_path_to(to))

	## The right page: this fish, big and alive, and what one knows of it.
	func tell(id: String) -> void:
		if id == _id:
			return
		_id = id
		if _things != null:
			_things.queue_free()
		_things = Control.new()
		_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_things.position = Vector2(30.0, 22.0)
		_sheet.add_child(_things)
		var known: bool = book.got(id)
		var find: bool = Gear.FINDS.has(id)
		var fish: Dictionary = {} if find else Fishes.FISHES[id]
		var home: String = "" if find else fish["home"]
		var window := Window_.new(home, WINDOW)
		_things.add_child(window)
		var stage := Stage.new(WINDOW)
		_things.add_child(stage)
		stage.swims = known and not find
		stage.put(id, Rect2(Vector2(46.0, 34.0), WINDOW - Vector2(92.0, 68.0)), known, 1.0, home)
		var wide := WINDOW.x
		var y := WINDOW.y + 14.0
		var name_ := Style.words((Gear.FINDS[id]["name"] if find else fish["name"]) if known else "???", Style.NAMES + 4, true)
		name_.position = Vector2(2.0, y)
		_things.add_child(name_)
		name_.reset_size()
		if known and int(Game.golden_fish().get(id, 0)) > 0:
			var gold := Star.new(int(Game.golden_fish()[id]))
			gold.position = Vector2(name_.size.x + 34.0, y + 25.0)
			_things.add_child(gold)
		y += 50.0
		var tale: String = "" if find else fish.get("tale", "")
		var words := Style.words((Gear.FINDS[id]["line"] if find else (tale if tale != "" else fish["desc"])) if known else "", Style.BODY)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_theme_constant_override("line_spacing", -3)
		words.position = Vector2(2.0, y)
		words.size = Vector2(wide - (124.0 if known and fish.has("keepsake") and Game.has(fish["keepsake"]) else 4.0), 104.0)
		_things.add_child(words)
		if known:
			# How many, and how long the longest one was.
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.position = Vector2(2.0, 408.0)
			var many: int = int(Fisher.finds().get(id, 0)) if find else int(Game.caught().get(id, 0))
			row.add_child(Style.words("Saatu %d" % many, Style.BODY))
			var longest := float(Game.fish_records().get(id, 0.0)) if not find else 0.0
			if longest > 0.0:
				var gap := Control.new()
				gap.custom_minimum_size.x = 14.0
				row.add_child(gap)
				row.add_child(CrownMark.new())
				row.add_child(Style.words("%d cm" % roundi(longest), Style.BODY + 5, true))
			_things.add_child(row)
		if not find:
			_where(id, fish)
		if known and fish.has("keepsake") and Game.has(fish["keepsake"]):
			var keep := Stage.new(Vector2(104.0, 104.0))
			keep.position = Vector2(wide - 110.0, WINDOW.y + 4.0)
			keep.put(fish["keepsake"], Rect2(10.0, 10.0, 84.0, 84.0), true, 0.0)
			_things.add_child(keep)

	## Small pictures of the waters where it bites.
	func _where(_which: String, fish: Dictionary) -> void:
		var waters: Dictionary = fish["waters"]
		var often := []
		for water: String in waters:
			if float(waters[water]) >= 0.5 or int(fish["rare"]) == 3:
				often.append(water)
		if often.is_empty():
			often = ["pond", "river", "lake", "sea"]  # (the goldfish: anywhere, and seldom)
		often.sort_custom(func(a: String, b: String) -> bool: return float(waters[a]) > float(waters[b]))
		var x := -14.0
		for water: String in often.slice(0, 4):
			var stamp_ := Waters.Mark.new(water)
			stamp_.position = Vector2(x, 456.0)
			_things.add_child(stamp_)
			x += 118.0


## The paper of a page.
class Sheet extends Control:
	var left := true

	func _init(is_left: bool) -> void:
		left = is_left
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var at := Vector2(-PAGE.x, 0.0) if left else Vector2.ZERO
		var page := Ink.outline(PAGE, 9.0, 23 if left else 28, 1.4)
		Ink.cut_out(item, page, at, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.35), 20.0)
		Ink.ink(item, page, at, 2.0, Style.INK, 2)
		# The shade in the fold.
		for k in 4:
			var wide := 26.0 - k * 6.0
			draw_rect(Rect2(-wide if left else 0.0, 4.0, wide, PAGE.y - 8.0), Color(Style.PAPER_DEEP, 0.24))


## The painted water on top of the page, with its name on a slip of paper.
class Band extends Control:
	var water := ""
	var title := ""
	var many := ""

	func _init(which: String, words: String, count: String) -> void:
		water = which
		title = words
		many = count
		size = BAND
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Waters.paint(self, Rect2(Vector2.ZERO, BAND), water)
		var item := get_canvas_item()
		var font := Style.font_names()
		var named := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.NAMES).x
		var wide := named + 46.0 + font.get_string_size(many, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var slip := Ink.outline(Vector2(wide, 48.0), 8.0, 17, 1.3)
		var at := Vector2(14.0, BAND.y - 34.0)
		Ink.shadow(item, slip, at + Vector2(2.0, 4.0))
		Ink.cut_out(item, slip, at, Style.PAGE, Style.PAPER_DEEP, 9.0)
		Ink.ink(item, slip, at, 2.2, Style.INK, 5)
		draw_string(font, at + Vector2(17.0, 35.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.NAMES, Style.INK)
		draw_string(font, at + Vector2(29.0 + named, 34.0), many, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.INK_SOFT)


## The water in which the chosen fish swims, on the right page.
class Window_ extends Control:
	var water := ""
	var _time := 0.0

	func _init(which: String, big: Vector2) -> void:
		water = which
		size = big
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var paints: Array = Fishes.WATER_PAINT.get(water, ["e8d6a4", "cbb27c"])
		var light := Color(String(paints[0]))
		var deep := Color(String(paints[1]))
		var edge := Ink.outline(size, 26.0, 9, 2.0)
		Ink.cut_out(item, edge, Vector2.ZERO, light.lerp(Style.PAGE, 0.16), deep, 46.0)
		if water != "":
			# Weeds at the bottom, light from above, and bubbles.
			for k in 7:
				var x := 26.0 + k * 70.0 + 16.0 * sin(k * 2.7)
				var tall := 40.0 + 26.0 * absf(sin(k * 1.7))
				var line := PackedVector2Array()
				for i in 7:
					var t := i / 6.0
					line.append(Vector2(x + 9.0 * sin(t * 3.4 + _time * 0.9 + k) * t, size.y - 6.0 - tall * t))
				Ink.stroke(item, line, 9.0, Color(deep.darkened(0.10), 0.85), k + 1)
			for k in 3:
				var x := 70.0 + 150.0 * k + 8.0 * sin(_time * 0.5 + k)
				draw_colored_polygon(PackedVector2Array([Vector2(x, 6.0), Vector2(x + 34.0, 6.0), Vector2(x - 24.0, 150.0), Vector2(x - 74.0, 150.0)]), Color(1.0, 1.0, 0.92, 0.10))
			for k in 5:
				var t := fposmod(_time * (0.10 + 0.02 * k) + k * 0.29, 1.0)
				var at := Vector2(60.0 + k * 88.0 + 6.0 * sin(_time * 1.6 + k), size.y - 16.0 - (size.y - 34.0) * t)
				draw_arc(at, 3.0 + k % 3 * 1.6, 0.0, TAU, 14, Color(1.0, 1.0, 0.95, 0.55 * (1.0 - t)), 1.6, true)
		Ink.ink(item, edge, Vector2.ZERO, 2.6)


## Fish and other things as models on the paper, drawn by a camera of their own.
class Stage extends TextureRect:
	var swims := false
	var _view: SubViewport
	var _all: Node3D
	var _time := 0.0
	var _still := 0.0
	var _moves := false

	func _init(big: Vector2) -> void:
		size = big
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_view = SubViewport.new()
		_view.own_world_3d = true
		_view.transparent_bg = true
		_view.msaa_3d = Viewport.MSAA_4X
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_view)
		var around := WorldEnvironment.new()
		around.environment = Environment.new()
		around.environment.background_mode = Environment.BG_CLEAR_COLOR
		around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		around.environment.ambient_light_color = Color.BLACK
		_view.add_child(around)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-52.0, -24.0, 0.0)
		# (Not quite white: in the browser a pure white one is taken for the sun with its shadows, see cel.gdshaderinc.)
		sun.light_color = Color(1.0, 1.0, 0.985)
		_view.add_child(sun)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = big.y / DOTS
		camera.position.z = 8.0
		camera.near = 0.5
		camera.far = 20.0
		_view.add_child(camera)
		_all = Node3D.new()
		_view.add_child(_all)
		material = ShaderMaterial.new()
		(material as ShaderMaterial).shader = INK_SHADER
		(material as ShaderMaterial).set_shader_parameter(&"hollow", HOLLOW)

	func _ready() -> void:
		var fine := clampf(get_viewport().get_screen_transform().get_scale().y, 1.0, 2.0)
		_view.size = Vector2i(size * fine)
		(material as ShaderMaterial).set_shader_parameter(&"wide", 2.0 * fine)
		texture = _view.get_texture()

	## Puts a thing into this part of the picture; `known` or only its shape; `speed` at which it swims.
	func put(id: String, room: Rect2, known: bool, speed: float, water := "") -> void:
		var fits := room.size / DOTS
		var thing: Node3D
		if Fishes.FISHES.has(id):
			thing = FishModels.portrait(id, fits, "" if known else "shape")
			var fish: Node3D = thing.get_child(0)
			if not known:
				var skin: MeshInstance3D = fish.get("skin")
				skin.material_override = skin.material_override.duplicate()
				(skin.material_override as ShaderMaterial).set_shader_parameter(&"tint_amount", 0.0)
				FishModels.tint(skin.material_override, HOLLOW if water == "" else Color(String(Fishes.WATER_PAINT[water][1])).darkened(0.06))
				if water != "":
					(material as ShaderMaterial).set_shader_parameter(&"hollow", Color(String(Fishes.WATER_PAINT[water][1])).darkened(0.06))
			else:
				# (In the book it is always day.)
				fish.own_paint().set_shader_parameter(&"tint_amount", 0.0)
				if speed > 0.0:
					fish.wiggle(speed, 0.42 + 0.3 * speed)
					_moves = true
		else:
			thing = _thing(id, fits, known)
		thing.position = Vector3(room.get_center().x - size.x * 0.5, size.y * 0.5 - room.get_center().y, 0.0) / DOTS
		_all.add_child(thing)

	func _thing(id: String, fits: Vector2, known: bool) -> Node3D:
		var photo: Array = Items.ITEMS[id]["photo"]
		var words: PackedStringArray = String(photo[2]).rsplit(":", true, 1)
		var it: Node3D = load(words[0]).call(words[1])
		var turn := Basis(Vector3.RIGHT, deg_to_rad(float(photo[1]))) * Basis(Vector3.UP, PI + deg_to_rad(float(photo[0])))
		var box: AABB = Transform3D(turn, Vector3.ZERO) * Fisher.Facts._room(it, it.transform)
		var much := minf(fits.x / box.size.x, fits.y / box.size.y)
		var holder := Node3D.new()
		it.transform = Transform3D(turn, -box.get_center()).scaled(Vector3.ONE * much) * it.transform
		holder.add_child(it)
		for part: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			if known and part.material_override is ShaderMaterial:
				part.material_override = part.material_override.duplicate()
				(part.material_override as ShaderMaterial).set_shader_parameter(&"tint_amount", 0.0)
		if not known:
			var flat := StandardMaterial3D.new()
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flat.albedo_color = HOLLOW
			for part: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
				part.material_override = flat
		return holder

	func _process(delta: float) -> void:
		_time += delta
		if swims:
			_all.position = Vector3(0.12 * sin(_time * 0.7), 0.05 * sin(_time * 1.1), 0.0)
			_all.rotation = Vector3(0.0, 0.16 * sin(_time * 0.55), 0.03 * sin(_time * 0.9))
		elif not _moves:
			# (Nothing moves here: one picture is enough.)
			_still += delta
			if _still > 0.5:
				_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


## A place on the left page that can be chosen.
class Spot extends Button:
	var id := ""
	var across := 0
	var first := false
	var last := false
	var _book

	func _init(which: String, owner_: Node) -> void:
		id = which
		_book = owner_
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", Style.ring(-3.0, 4.5))
		focus_entered.connect(func() -> void:
			_book.show_one(self)
			Sfx.play("blip", -10.0, randf_range(0.95, 1.05)))
		pressed.connect(func() -> void:
			grab_focus()
			_book.play("small_splash", -6.0, randf_range(0.9, 1.15)))

	func _gui_input(event: InputEvent) -> void:
		# Over the edge of the page the leaf turns.
		var step := int(event.is_action_pressed("ui_right") and last) - int(event.is_action_pressed("ui_left") and first)
		if step != 0:
			accept_event()
			_book.turn(step)

	func _draw() -> void:
		var item := get_canvas_item()
		if Fishes.FISHES.has(id) and int(Fishes.FISHES[id]["rare"]) == 3:
			# The legend has a golden frame, thinner while it is only a tale.
			var known: bool = _book.got(id)
			var edge := Ink.outline(size - Vector2(16.0, 16.0), 14.0, 12, 1.6)
			Ink.ink(item, edge, Vector2(8.0, 8.0), 4.5 if known else 2.6, Color("dba43a") if known else Color("cdb27a"), 12)
		if int(Game.golden_fish().get(id, 0)) > 0:
			Star.draw_star(self, Vector2(size.x - 22.0, 22.0), 13.0)


## The golden star of golden fish.
class Star extends Control:
	var _many := 1

	func _init(many: int) -> void:
		_many = many
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_star(self, Vector2.ZERO, 19.0)
		if _many > 1:
			draw_string(Style.font_names(), Vector2(24.0, 9.0), str(_many), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.INK)

	static func draw_star(on: Control, at: Vector2, big: float) -> void:
		var line := PackedVector2Array()
		for k in 10:
			var a := k * TAU / 10.0 - PI * 0.5
			line.append(at + Vector2(cos(a), sin(a)) * big * (1.0 if k % 2 == 0 else 0.50))
		on.draw_colored_polygon(line, Color("ffd45a"))
		line.append(line[0])
		on.draw_polyline(line, Style.INK, maxf(1.8, big * 0.13), true)


## A small crown beside the longest one.
class CrownMark extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(34.0, 30.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var line := PackedVector2Array([Vector2(4.0, 30.0), Vector2(1.0, 13.0), Vector2(10.0, 20.0), Vector2(17.0, 8.0), Vector2(24.0, 20.0), Vector2(33.0, 13.0), Vector2(30.0, 30.0)])
		draw_colored_polygon(line, Color("ffd45a"))
		line.append(line[0])
		draw_polyline(line, Style.INK, 2.2, true)
		for at: Vector2 in [Vector2(1.0, 11.0), Vector2(17.0, 6.0), Vector2(33.0, 11.0)]:
			draw_circle(at, 3.0, Pal.SCARLET, true, -1.0, true)


## Pressed on a leaf whose fish are all there.
class Stamp extends Control:
	var golden := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation_degrees = 11.0

	func fall(then: Callable) -> void:
		visible = true
		scale = Vector2.ONE * 3.0
		modulate.a = 0.0
		var tween := create_tween()
		tween.tween_interval(0.35)
		tween.tween_property(self, "modulate:a", 1.0, 0.05)
		tween.parallel().tween_property(self, "scale", Vector2.ONE * 0.92, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(then)
		tween.tween_property(self, "scale", Vector2.ONE, 0.14)

	func _draw() -> void:
		var item := get_canvas_item()
		var paint := Color("c8901e") if golden else Style.CHOSEN
		var rim := Ink.egg(Vector2.ZERO, Vector2(50.0, 50.0), 34)
		draw_colored_polygon(rim, Color(Style.PAGE, 0.92))
		Ink.ink(item, Ink.by_hand(rim, 1.2, 8), Vector2.ZERO, 5.0, paint, 8)
		Ink.ink(item, Ink.by_hand(Ink.egg(Vector2.ZERO, Vector2(41.0, 41.0), 30), 0.9, 9), Vector2.ZERO, 2.0, paint, 9)
		# A fish and the word.
		var body := PackedVector2Array([Vector2(-26.0, -10.0), Vector2(-14.0, -21.0), Vector2(4.0, -20.0), Vector2(14.0, -12.0), Vector2(27.0, -22.0), Vector2(23.0, -10.0), Vector2(27.0, 2.0), Vector2(14.0, -8.0), Vector2(4.0, 1.0), Vector2(-14.0, 1.0)])
		draw_colored_polygon(Ink.by_hand(body, 0.8, 3), paint)
		draw_circle(Vector2(-14.0, -12.0), 2.6, Style.PAGE, true, -1.0, true)
		var font := Style.font_names()
		var wide := font.get_string_size("Täynnä!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(font, Vector2(-wide * 0.5, 23.0), "Täynnä!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, paint)


## What kind of fisher she is, and how far it is to the next rank.
class FisherCard extends Control:
	func _init() -> void:
		size = BAND
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var item := get_canvas_item()
		var font := Style.font_names()
		draw_string(font, Vector2(4.0, 40.0), Fisher.rank_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Style.INK)
		var bar := Vector2(300.0, 24.0)
		var at := Vector2(4.0, 62.0)
		var edge := Ink.outline(bar, 11.0, 14, 1.2)
		Ink.cut_out(item, edge, at, Style.PAPER, Style.PAPER_DEEP, 6.0)
		var part := Fisher.part()
		if part > 0.02:
			var full_ := Ink.outline(Vector2(maxf(22.0, (bar.x - 8.0) * part), bar.y - 8.0), 8.0, 15, 0.8)
			Ink.cut_out(item, full_, at + Vector2(4.0, 4.0), Pal.WILLOW, Style.PRESS_SIDE, 5.0)
		Ink.ink(item, edge, at, 2.4)
		if Fisher.rank() + 1 < Fisher.RANKS.size():
			draw_string(Style.font_read(), at + Vector2(bar.x + 14.0, 20.0), Fisher.rank_name(Fisher.rank() + 1), HORIZONTAL_ALIGNMENT_LEFT, BAND.x - bar.x - 18.0, Style.SMALL, Style.INK_SOFT)
