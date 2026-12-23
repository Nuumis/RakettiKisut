extends "res://scripts/ui_shelves.gd"
## What she has to eat, on a shelf: she picks the one that is in her hand. A page of
## its own (open_page() in hud.gd), opened with the button of the lures while a treat
## is chosen in the action bar.

var info := {}


func _ready() -> void:
	var ids := Game.treats()
	var rows := 1 if ids.size() <= 6 else 2
	var cell := Vector2(130.0, 140.0)
	_make_frame(Vector2(860.0, 230.0 + rows * 154.0), 0.0)
	var stall := Stall.new("", _frame.size)
	for row in rows:
		stall.boards.append(Rect2(34.0, 194.0 + row * 154.0, 792.0, 17.0))
	_frame.add_child(stall)
	_hang_sign("Eväät", -22.0)
	var shelf := _add_shelf(Shelf.new(6, rows, cell, 14.0), Vector2((860.0 - cell.x * 6.0) * 0.5 - Shelf.ROOM, 41.0))
	_build_words(_frame.size, _frame.size.y - 130.0)
	var list: Array[Tile] = []
	var index := 0
	for id: String in ids:
		var tile := Tile.new(id, cell)
		_name_it(tile, id)
		tile.many = Game.count(id)
		tile.does = "Ota käteen"
		if id == Game.treat_now():
			tile.mark = "on"
			index = tiles.size()
		tile.pressed.connect(_take.bind(id))
		list.append(tile)
		tiles.append(tile)
	shelf.fill(list)
	_choose(index)


func _take(id: String) -> void:
	Game.set_treat(id)
	Sfx.play("blip")
	hud.close_window()
