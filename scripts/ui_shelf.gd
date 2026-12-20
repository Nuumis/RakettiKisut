extends Control
## A shelf of things (ui_tile.gd), with so many across and so many rows. When
## there are more, they are on pages beside one another: going on to the right
## turns the page, so nothing is ever cut in half.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Tile := preload("res://scripts/ui_tile.gd")

## Room round the tiles for the ring.
const ROOM := 10.0

var across := 5
var rows := 1
var cell := Vector2(150.0, 150.0)
var gap := 0.0      # between two rows
var fold := 0.0     # an empty place in the middle, for the fold of a book
var tiles: Array[Tile] = []
var page := 0

var _sheet: Control
var _turn: Tween


func _init(so_many := 5, so_many_rows := 1, one := Vector2(150.0, 150.0), between := 0.0) -> void:
	across = so_many
	rows = so_many_rows
	cell = one
	gap = between
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(across * cell.x + ROOM * 2.0, rows * (cell.y + gap) - gap + ROOM * 2.0 + 14.0)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)


func fill(list: Array) -> void:
	for tile in tiles:
		_sheet.remove_child(tile)
		tile.queue_free()
	tiles.clear()
	for tile: Tile in list:
		var i := tiles.size()
		@warning_ignore("integer_division")
		var row := i % (across * rows) / across
		tile.position = Vector2(_page_of(i) * size.x + middle_of(i) - position.x - cell.x * 0.5, ROOM + 14.0 + row * (cell.y + gap))
		tiles.append(tile)
		_sheet.add_child(tile)
		tile.focus_entered.connect(func() -> void: show_page(_page_of(i)))
	page = clampi(page, 0, maxi(0, pages() - 1))
	_sheet.position.x = -page * size.x


func pages() -> int:
	return ceili(float(tiles.size()) / (across * rows))


func _page_of(i: int) -> int:
	@warning_ignore("integer_division")
	return i / (across * rows)


func show_page(which: int) -> void:
	if which == page:
		return
	page = which
	if _turn != null:
		_turn.kill()
	_turn = create_tween()
	_turn.tween_property(_sheet, "position:x", -page * size.x, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	queue_redraw()


## The thing to the left (-1) or right (1) of number `i`, on the same row: after
## the last one the first one comes.
func beside(i: int, way: int) -> Tile:
	@warning_ignore("integer_division")
	var row := i % (across * rows) / across
	var line: Array[int] = []
	for k in tiles.size():
		@warning_ignore("integer_division")
		if k % (across * rows) / across == row:
			line.append(k)
	return tiles[line[posmod(line.find(i) + way, line.size())]]


## The thing on row `row` of the open page that is nearest to this place, or null.
func nearest(row: int, x: float) -> Tile:
	var best: Tile = null
	for k in tiles.size():
		@warning_ignore("integer_division")
		if _page_of(k) == page and k % (across * rows) / across == row:
			if best == null or absf(middle_of(k) - x) < absf(middle_of(tiles.find(best)) - x):
				best = tiles[k]
	return best


## Where a thing is across the whole window.
func middle_of(i: int) -> float:
	@warning_ignore("integer_division")
	return position.x + ROOM + (i % across + 0.5) * cell.x + (fold if i % across >= across / 2 else 0.0)


func rows_here() -> int:
	var here := mini(tiles.size() - page * across * rows, across * rows)
	return ceili(float(here) / across)
