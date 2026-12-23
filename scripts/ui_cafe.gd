extends "res://scripts/ui_shelves.gd"
## The six good things of the café on a shelf (village/cafe.gd): she picks one and the waiter brings it.
## `info`: "menu" the things, "pick" what is called with the one she picked.

var info := {}


func _ready() -> void:
	var cell := Vector2(130.0, 150.0)
	_make_frame(Vector2(860.0, 400.0), 0.0)
	var stall := Stall.new("", _frame.size)
	stall.boards.append(Rect2(34.0, 206.0, 792.0, 17.0))
	_frame.add_child(stall)
	_hang_sign("Kahvila", -22.0)
	var shelf := _add_shelf(Shelf.new(6, 1, cell, 14.0), Vector2((860.0 - cell.x * 6.0) * 0.5 - Shelf.ROOM, 41.0))
	_build_words(_frame.size, _frame.size.y - 130.0)
	var list: Array[Tile] = []
	for id: String in info["menu"]:
		var tile := Tile.new(id, cell)
		_name_it(tile, id)
		var price: int = load("res://scripts/village/cafe.gd").price(id)
		if price > 0:
			tile.price = price
		tile.does = "Tilaa"
		tile.pressed.connect(_take.bind(id))
		list.append(tile)
		tiles.append(tile)
	shelf.fill(list)
	_choose(0)


func _take(id: String) -> void:
	hud.close_window()
	(info["pick"] as Callable).call(id)
