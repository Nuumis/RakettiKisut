extends "res://scripts/ui_shelves.gd"
## (koti) Which of the fish she has caught swim in the aquarium at home: up to eight. The page stands
## at the left and the aquarium is seen beside it, so each choice swims in at once. A ninth one sends
## away the one that was chosen first.
##
##     Game.page_requested.emit("res://scripts/ui_tank.gd", {"room": room})      kokoelmahuone.gd does it

const Sheet := preload("res://scripts/ui_samples.gd").Sheet

const Fishes := preload("res://scripts/fishes.gd")

## How high the row of dots is, when there is more than one page.
const DOTS := 22.0
const CELL := Vector2(100.0, 104.0)
const ACROSS := 5
const ROWS_HERE := 4
const WIDTH := CELL.x * ACROSS + Shelf.ROOM * 2.0 + 44.0

var info := {}

var _room: Node3D


func _ready() -> void:
	_room = info["room"]
	# The room is seen in its own light: no veil over it.
	for one in get_parent().get_children():
		if one is ColorRect:
			one.visible = false
	# The fish of one water after another, as in the book.
	var kinds := []
	for leaf: Array in Fishes.LEAVES:
		kinds.append_array(Fishes.page(leaf[0]).filter(func(id: String) -> bool: return id in _room.caught() and id not in kinds))
	kinds.append_array(_room.caught().filter(func(id: String) -> bool: return id not in kinds))
	var rows := clampi(ceili(float(kinds.size()) / ACROSS), 1, ROWS_HERE)
	_make_frame(Vector2(WIDTH, rows * CELL.y + 24.0 + WORDS_HIGH + 48.0 + (DOTS if kinds.size() > ACROSS * rows else 0.0)), 0.0)
	_frame.offset_left = -606.0
	_frame.offset_right = -606.0 + WIDTH
	_frame.add_child(Sheet.new(_frame.size, []))
	_build_words(_frame.size, _frame.size.y - WORDS_HIGH - 22.0)
	_name.add_theme_font_size_override("font_size", 30)
	var shelf := _add_shelf(Shelf.new(ACROSS, rows, CELL), Vector2(22.0, 10.0))
	var list: Array[Tile] = []
	for id: String in kinds:
		var tile := Tile.new(id, CELL)
		tile.picture = 78.0
		tile.title = Items.ITEMS[id]["name"]
		tile.pressed.connect(_take.bind(tile))
		list.append(tile)
		tiles.append(tile)
	shelf.fill(list)
	if shelf.pages() > 1:
		var dots := PageDots.new(shelf)
		dots.size = Vector2(_frame.size.x, DOTS)
		dots.position.y = _frame.size.y - WORDS_HIGH - 22.0 - DOTS
		_frame.add_child(dots)
	_mark()
	_choose(0)


func _take(tile: Tile) -> void:
	var now: Array = _room.in_tank().duplicate()
	if tile.kind in now:
		now.erase(tile.kind)
		Sfx.play("pop", -10.0, 0.8)
	else:
		now.append(tile.kind)
		if now.size() > _room.SWIMMERS:
			now.pop_front()
		Sfx.play("splash", -14.0, 1.6)
	Game.extra["tank"] = now
	_room.refill_tank()
	_mark()
	_show_words(tile)


func _mark() -> void:
	var now: Array = _room.in_tank()
	for tile in tiles:
		tile.mark = "on" if tile.kind in now else ""
		tile.does = "Ota pois" if tile.kind in now else "Uimaan"
		tile.queue_redraw()


func leaving() -> void:
	_room.home.space.rig.stop_showing(0.7)

