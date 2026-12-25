extends Control
## A window full of things in pictures: a shop as the stall it is in the world,
## the clothes shop and the coat rack with a mirror and things on rails, the lures,
## and the fish book. Only the chosen thing has words: what it is called, a short
## line about it, and what the buttons do with it.
##
## hud.gd makes this, sets `hud` and calls one of the open_...() functions. What a
## press does to the game is in hud.gd.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Items := preload("res://scripts/items.gd")
const Icon := preload("res://scripts/icon.gd")
const Tile := preload("res://scripts/ui_tile.gd")
const Shelf := preload("res://scripts/ui_shelf.gd")
const Stall := preload("res://scripts/ui_stall.gd")
const Block := preload("res://scripts/ui_button.gd")
const Portrait := preload("res://scripts/portrait.gd")
const Sets := preload("res://scripts/clothes_sets.gd")  # (area vaatteet)
const Fisher := preload("res://scripts/fisher.gd")
const SecondHand := preload("res://scripts/second_hand.gd")

const WIDE := 1040.0
const HIGH := 606.0
## Where the two rows of shelves are, and the words below them.
const ROWS := [104.0, 268.0]
const WORDS_AT := 482.0
const WORDS_HIGH := 106.0
## The picture on each rack's button.
const RACKS := {"jacket": "jacket_denim", "head": "hat_beanie", "neck": "scarf_red", "necklace": "necklace_heart",
	"dress": "dress_green", "feet": "boots_red", "back": "monkey_pal",
	"shirt": "shirt_stripes", "legs": "legs_jeans", "glasses": "glasses_round"}  # (area sankari: these three)

var hud
## All the things now on the shelves.
var tiles: Array[Tile] = []

var _frame: Control
var _shelves: Array[Shelf] = []
var _purse: Label
var _purse_box: PanelContainer
var _name: Label
var _about: Label
var _do: Block
var _also: Block
var _shut: Block
var _racks: Array[Button] = []
## (area vaatteet) In the shop: how many of the lists of clothes that come later are here now, and how many she has looked
## at on each rack. A rack with something new on it has a small star, and the new things hang first.
var _arrived := 0
var _seen := {}
var _dots: PageDots
var _rack_name: Label
var _empty: Label
var _mirror: Portrait
## (area sankari) What the child had on when the mirror was last looked into.
var _put_on := {}
var _day_paints := {}
var _shown: Tile


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The window itself, in the middle of the screen.
func _make_frame(big: Vector2, down := 12.0) -> void:
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_CENTER)
	_frame.offset_left = -big.x * 0.5
	_frame.offset_right = big.x * 0.5
	_frame.offset_top = -big.y * 0.5 + down
	_frame.offset_bottom = big.y * 0.5 + down
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.size = big
	Style.come(_frame, 0.9)


func _add_shelf(shelf: Shelf, at: Vector2) -> Shelf:
	shelf.position = at
	_frame.add_child(shelf)
	_shelves.append(shelf)
	return shelf


func _hang_sign(text: String, at_y: float) -> void:
	var sign := Stall.sign(text)
	_frame.add_child(sign)
	sign.reset_size()
	sign.position = Vector2((_frame.size.x - sign.size.x) * 0.5, at_y)
	sign.pivot_offset = sign.size * 0.5
	sign.rotation_degrees = -1.2


# ------------------------------------------------------------ the shops

func open_shop(kind: String) -> void:
	var shop: Dictionary = Items.shop(kind)
	var clothes: bool = shop.get("clothes", false)
	_make_frame(Vector2(WIDE, HIGH), 18.0)
	var stall := Stall.new(kind if Stall.AWNINGS.has(kind) else "", _frame.size)
	_frame.add_child(stall)
	if clothes:
		_come_in(shop.get("owned_only", false))
		_build_racks(stall, kind)
	else:
		_build_boards(stall, shop)
	_hang_sign(shop["title"], 12.0 if stall.kind != "" else -22.0)
	if not shop.get("owned_only", false):
		_build_purse()
	_build_words(_frame.size)


## Boards on the wall. Where she can sell as well, the lower one is her own basket.
func _build_boards(stall: Stall, shop: Dictionary) -> void:
	var selling: bool = not shop.get("buys", []).is_empty()
	var two: bool = not selling and shop["sells"].size() > 5
	var cell := Vector2(178.0, 150.0)
	_add_shelf(Shelf.new(5, 2 if two else 1, cell, ROWS[1] - ROWS[0] - cell.y), Vector2((WIDE - cell.x * 5.0) * 0.5 - Shelf.ROOM, ROWS[0]))
	stall.boards.append(Rect2(40.0, ROWS[0] + 150.0, WIDE - 80.0, 17.0))
	if two:
		stall.boards.append(Rect2(40.0, ROWS[1] + 150.0, WIDE - 80.0, 17.0))
	if selling:
		var basket := Stall.Basket.new(Rect2(96.0, ROWS[1] + 146.0, WIDE - 192.0, 52.0))
		_frame.add_child(basket)
		_add_shelf(Shelf.new(6, 1, Vector2(134.0, 150.0)), Vector2((WIDE - 134.0 * 6.0) * 0.5 - Shelf.ROOM, ROWS[1]))
		_empty = Style.words("", Style.BODY)
		_empty.position = Vector2(140.0, ROWS[1] + 50.0)
		_empty.size = Vector2(WIDE - 280.0, 80.0)
		_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_frame.add_child(_empty)


## A mirror, the racks to choose from and two rails for what hangs on them.
func _build_racks(stall: Stall, kind: String) -> void:
	var cell := Vector2(121.0, 136.0)
	var left := 270.0
	var high: float = 104.0 if kind == "clothes" else 50.0
	var glass := PanelContainer.new()
	var wood := Style.paper(4, 11.0, Style.BOARD)
	wood.corner = 40.0
	glass.add_theme_stylebox_override("panel", wood)
	glass.position = Vector2(34.0, high + 4.0)
	glass.size = Vector2(214.0, WORDS_AT - high - 20.0)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(glass)
	_mirror = Portrait.new({"wearing": Game.wearing.duplicate(), "rod": "", "held": ""})
	_put_on = Game.wearing.duplicate()
	(_mirror.material as ShaderMaterial).set_shader_parameter(&"radius", 30.0)
	glass.add_child(_mirror)
	_mirror.live(true)
	_by_day(_mirror)

	var row := HBoxContainer.new()
	row.position = Vector2(left, high + 4.0)
	row.size = Vector2(730.0, 60.0)
	row.add_theme_constant_override("separation", 6)
	_frame.add_child(row)
	row.add_child(Icon.new("ps_l1", 40.0))
	# (area sankari) There are so many racks now that their buttons fill the row: the pressed one says which it is.
	var share: float = minf(62.0, (730.0 - 80.0 - 6.0 * (Items.WARDROBE.size() + 1)) / Items.WARDROBE.size())
	for i in Items.WARDROBE.size():
		var picture: String = RACKS[Items.WARDROBE[i][1]]
		if picture == "dress_green" and Game.look()["kind"] == "boy":
			picture = "dress_dungarees"
		var rack := Block.new("", picture, "quiet", 40.0)
		rack.custom_minimum_size = Vector2(share, 58.0)
		rack.focus_mode = Control.FOCUS_NONE
		rack.toggle_mode = true
		rack.add_theme_stylebox_override("pressed", Style.block("press", "down"))
		rack.add_theme_stylebox_override("hover_pressed", Style.block("press", "down"))
		rack.pressed.connect(func() -> void: hud._show_rack(i))
		row.add_child(rack)
		_racks.append(rack)
		if _has_new(i):
			var star := NewStar.new()
			star.position = Vector2(share - 20.0, -9.0)
			rack.add_child(star)
	row.add_child(Icon.new("ps_r1", 40.0))
	_rack_name = Style.words("", Style.NAMES - 4, true)
	_rack_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rack_name.visible = share >= 62.0
	row.add_child(_rack_name)

	var top := high + 72.0
	var between := (WORDS_AT - 22.0 - top - cell.y * 2.0) if kind == "clothes" else 18.0  # (area vaatteet: room for the dots)
	between = clampf(between, 2.0, 26.0)
	for k in 2:
		stall.rails.append(Rect2(left + 4.0, top + 2.0 + k * (cell.y + between), 722.0, 9.0))
	_add_shelf(Shelf.new(6, 2, cell, between), Vector2(left - Shelf.ROOM + 2.0, top - Shelf.ROOM - 8.0))
	_dots = PageDots.new(_shelves[-1])
	_dots.position = Vector2(left, top + cell.y * 2.0 + between + 3.0)
	_dots.size = Vector2(730.0, 14.0)
	_frame.add_child(_dots)
	_empty = Style.words("", Style.BODY)
	_empty.position = Vector2(left, top + 60.0)
	_empty.size = Vector2(730.0, 60.0)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frame.add_child(_empty)


## Her coins, on a tag at the edge of the awning.
func _build_purse() -> void:
	_purse_box = PanelContainer.new()
	_purse_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse_box.add_theme_stylebox_override("panel", Style.note(2, 14.0, 5.0, Style.PAGE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_purse_box.add_child(row)
	row.add_child(Icon.new("coin", 38.0))
	_purse = Style.words("", Style.NAMES, true)
	row.add_child(_purse)
	_frame.add_child(_purse_box)
	_purse_box.rotation_degrees = 2.0


## The strip below: the name of the chosen thing, a line about it and the buttons.
func _build_words(big: Vector2, at_y := WORDS_AT) -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.note(13, 24.0, 8.0, Style.PAGE))
	strip.position = Vector2(34.0, at_y)
	strip.size = Vector2(big.x - 68.0, WORDS_HIGH)
	_frame.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	strip.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	_name = Style.words("", Style.NAMES, true)
	words.add_child(_name)
	_about = Style.words("", Style.BODY - 2)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_about)
	_also = Block.new("-", "ps_triangle", "quiet", 34.0)
	_do = Block.new("-", "ps_square", "press", 34.0)
	_shut = Block.new("Sulje", "ps_circle", "quiet", 34.0)
	for block: Block in [_do, _also, _shut]:
		block.focus_mode = Control.FOCUS_NONE
		block.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(block)
	_do.pressed.connect(func() -> void: _shown.pressed.emit())
	_also.pressed.connect(func() -> void: _shown.also_do.call())
	_shut.pressed.connect(func() -> void: hud.step_back())


# ------------------------------------------------------------ what is on the shelves

## Puts everything on the shelves again (after every purchase, so that numbers are
## always right) and chooses thing number `index`; -1 is for the likeliest one.
func refill(index: int) -> void:
	var shop: Dictionary = Items.shop(hud._shop_kind)
	if _purse != null:
		_purse.text = str(Game.coins)
		_purse_box.reset_size()
		_purse_box.position = Vector2(_frame.size.x - _purse_box.size.x - 4.0, 12.0)
	if shop.get("clothes", false):
		_fill_racks(shop.get("owned_only", false))
	elif shop.get("second_hand", false):
		_fill_second_hand()
	else:
		_fill_boards(shop)
	_choose(index)


func _choose(index: int) -> void:
	hud._buttons.assign(tiles)
	for tile in tiles:
		if not tile.focus_entered.is_connected(_show_words):
			tile.focus_entered.connect(_show_words.bind(tile))
	if tiles.is_empty():
		_name.text = ""
		_about.text = ""
		_do.visible = false
		_also.visible = false
		_shut.focus_mode = Control.FOCUS_ALL
		_shut.grab_focus()
		return
	_shut.focus_mode = Control.FOCUS_NONE
	if index < 0:
		index = maxi(0, _likeliest())
	var chosen := tiles[clampi(index, 0, tiles.size() - 1)]
	for shelf in _shelves:
		if chosen in shelf.tiles:
			shelf.page = shelf._page_of(shelf.tiles.find(chosen))
			shelf._sheet.position.x = -shelf.page * shelf.size.x
	chosen.stand_up()
	chosen.grab_focus()


## The first thing she can press: something she does not have yet, and best of all
## something she has the coins for.
func _likeliest() -> int:
	var first := -1
	for i in tiles.size():
		if tiles[i].does != "" and tiles[i].mark == "":
			if not tiles[i].dear:
				return i
			if first < 0:
				first = i
	return maxi(0, first)


func _fill_boards(shop: Dictionary) -> void:
	tiles.clear()
	var front: Array[Tile] = []
	for id in shop["sells"]:
		var item: Dictionary = Items.ITEMS[id]
		var tile := Tile.new(id, _shelves[0].cell)
		_name_it(tile, id)
		var index := tiles.size()
		var hers: bool = not item.get("stack", false) and Game.has(id)
		if hers and item.has("lure"):
			# A lure she owns: she picks which one to use here.
			tile.mark = "on" if Game.lure() == id else "own"
			if tile.mark == "own":
				tile.does = "Käytä"
				tile.pressed.connect(func() -> void: hud._use_lure_here(id, index))
		elif hers and item.has("float"):
			# (kalastus) And which of her floats.
			tile.mark = "on" if Fisher.float_id() == id else "own"
			if tile.mark == "own":
				tile.does = "Käytä"
				tile.pressed.connect(func() -> void:
					Fisher.set_float(id)
					Sfx.play("blip")
					hud._fill_shop(index))
		elif hers:
			tile.mark = "own"
		else:
			tile.price = Game.price(id)
			tile.dear = Game.price(id) > Game.coins
			tile.does = "Osta" if tile.price > 0 else "Ota lahja"
			tile.pressed.connect(hud._buy.bind(id, index))
		front.append(tile)
		tiles.append(tile)
	_shelves[0].fill(front)
	if _shelves.size() < 2:
		return
	# Of the things a shop buys, only those she has are in the basket. What she
	# sells the last one of leaves its place empty for as long as the window is
	# open, so that nothing else slides under her finger.
	var basket: Array[Tile] = []
	for id in shop["buys"]:
		if Game.count(id) > 0 and not id in hud._basket:
			hud._basket.append(id)
	for id in hud._basket:
		var have := Game.count(id)
		var tile := Tile.new(id, _shelves[1].cell)
		_name_it(tile, id)
		tile.picture = 92.0
		if have > 0:
			tile.many = have
			tile.price = Game.worth(id)  # (kalastus: a big fish is worth more; the best one goes first)
			tile.paid = true
			tile.does = "Myy"
			tile.pressed.connect(hud._sell.bind(id, 1, tiles.size()))
			if have > 1:
				tile.also = "Myy kaikki"
				tile.also_do = hud._sell.bind(id, have, tiles.size())
		else:
			tile.gone = true
			tile.title = ""
			tile.about = ""
		basket.append(tile)
		tiles.append(tile)
	_shelves[1].fill(basket)
	_empty.text = "Sinulla ei ole nyt myytävää. Kalat ja sienet kelpaavat!" if basket.is_empty() else ""


## (Piilo) Above what others have grown out of, and first of all what she has sold herself; below her own clothes, which she
## may sell. What she buys or sells leaves its place empty for as long as the window is open.
func _fill_second_hand() -> void:
	tiles.clear()
	var kind: String = Game.look()["kind"]
	var book := SecondHand.book(Game.extra, Time.get_date_string_from_system(), kind, Game.has)
	if hud._rack.is_empty():
		hud._rack = (book["hers"] + book["racks"]).filter(func(id: String) -> bool: return not Game.has(id) and Items.ITEMS[id].get("for", kind) == kind)
	for id: String in book["hers"]:
		if not id in hud._rack:
			hud._rack.append(id)
	var above: Array[Tile] = []
	for id: String in hud._rack:
		var tile := Tile.new(id, _shelves[0].cell)
		if Game.has(id):
			tile.gone = true
		else:
			_name_it(tile, id)
			tile.about = "Punalappu: puoleen hintaan!" if id == book["red"] and not id in book["hers"] else tile.about
			tile.hung = "hanger" if Items.ITEMS[id]["wear"] in ["jacket", "dress", "shirt"] else "hook"
			tile.price = SecondHand.cost(id, book)
			tile.dear = tile.price > Game.coins
			tile.does = "Osta"
			tile.pressed.connect(hud._buy_used.bind(id, tiles.size()))
		above.append(tile)
		tiles.append(tile)
	_shelves[0].fill(above)
	for id: String in SecondHand.to_sell(kind, Game.has):
		if not id in hud._basket:
			hud._basket.append(id)
	var below: Array[Tile] = []
	for id: String in hud._basket:
		var tile := Tile.new(id, _shelves[1].cell)
		tile.picture = 92.0
		if Game.has(id):
			_name_it(tile, id)
			tile.mark = "on" if Game.is_wearing(id) else ""
			tile.price = SecondHand.price(id)
			tile.paid = true
			tile.does = "Myy"
			tile.pressed.connect(hud._sell_used.bind(id, tiles.size()))
		else:
			tile.gone = true
		below.append(tile)
		tiles.append(tile)
	_shelves[1].fill(below)
	_empty.text = "Sinulla ei ole nyt vaatteita myytäväksi." if below.is_empty() else ""


func _fill_racks(owned_only: bool) -> void:
	tiles.clear()
	var part: String = Items.WARDROBE[hud._tab][1]
	for i in _racks.size():
		_racks[i].set_pressed_no_signal(i == hud._tab)
	_rack_name.text = Items.WARDROBE[hud._tab][0]
	var list: Array[Tile] = []
	for id: String in _hanging(hud._tab, owned_only):  # (area sankari: a rack may be for two parts, and shows what suits this child)
		var tile := Tile.new(id, _shelves[0].cell)
		_name_it(tile, id)
		tile.picture = 92.0
		tile.hung = "hanger" if part in ["jacket", "dress", "shirt"] else "hook"
		var index := tiles.size()
		if not Game.has(id):
			tile.price = Game.price(id)
			tile.dear = tile.price > Game.coins
			tile.does = "Osta"
			tile.pressed.connect(hud._buy.bind(id, index))
		else:
			var on := Game.is_wearing(id)
			tile.mark = "on" if on else ("" if owned_only else "own")
			if id == "monkey_pal":  # (a friend and not a piece of clothing)
				tile.does = "Laske alas" if on else "Ota selkään"
			else:
				tile.does = "Riisu" if on else "Pue"
			tile.pressed.connect((hud._take_off if on else hud._put_on).bind(id, index))
		list.append(tile)
		tiles.append(tile)
	_shelves[0].fill(list)
	_empty.text = ""
	if list.is_empty():
		_empty.text = {"back": "Kukaan ei ole vielä selässäsi. Käy viidakossa!", "necklace": "Ei vielä koruja. Vaatekaupasta saa!"}.get(
				part, "Ei vielä vaatteita. Vaatekaupasta saa!")
		_look_in_mirror("")


## (area vaatteet) She comes to the shop, and whatever has arrived since the last time is hung on the racks.
func _come_in(owned_only: bool) -> void:
	if owned_only:
		return
	Sets.come_in(Game.extra, Time.get_date_string_from_system())
	_arrived = Sets.arrived(Game.extra)
	if typeof(Game.extra.get("racks_seen")) != TYPE_DICTIONARY:
		# The very first time everything is new, and that needs no stars.
		var all := {}
		for i in Items.WARDROBE.size():
			all[Items.WARDROBE[i][1]] = _arrived
		Game.extra["racks_seen"] = all
	_seen = Game.extra["racks_seen"].duplicate()


## Whether something hangs on this rack that has come since she last looked at it.
func _has_new(index: int) -> bool:
	return not _seen.is_empty() and Items.on_rack(index, Game.look()["kind"]).any(func(id: String) -> bool: return _is_new(index, id))


func _is_new(index: int, id: String) -> bool:
	var comes := Sets.comes(id)
	return comes > int(_seen.get(Items.WARDROBE[index][1], _arrived)) and comes <= _arrived and not Items.ITEMS[id].get("gift", false)


## What hangs on a rack: at home all that is hers, in the shop also what is for sale now, the newest first. The order stays
## as it is for as long as the window is open.
func _hanging(index: int, owned_only: bool) -> Array:
	var fresh := []
	var rest := []
	for id: String in Items.on_rack(index, Game.look()["kind"]):
		if not Game.has(id) and (owned_only or Items.ITEMS[id].get("gift", false) or Sets.comes(id) > _arrived):
			continue
		(fresh if not owned_only and _is_new(index, id) else rest).append(id)
	if not owned_only:
		Game.extra["racks_seen"][Items.WARDROBE[index][1]] = _arrived
		for star in _racks[index].get_children():
			if star is NewStar:
				star.queue_free()
	return fresh + rest


func _name_it(tile: Tile, id: String) -> void:
	tile.title = Items.ITEMS[id]["name"]
	tile.about = Items.ITEMS[id].get("desc", "")


## The words below tell about this thing now, and the mirror shows it on her.
func _show_words(tile: Tile) -> void:
	_shown = tile
	_name.text = tile.title
	_about.text = tile.about
	_about.visible = tile.about != ""
	if _do != null:
		_do.visible = tile.does != ""
		_do.text = tile.does
		_do.dress("quiet" if tile.dear else "press")
		_also.visible = tile.also != ""
		_also.text = tile.also
	_look_in_mirror(tile.kind)
	_aim(tile)


## The colours of the world get darker in the evening and at night, but in the mirror
## she is always seen well: there everything gets paint of its own that stays as it is.
func _by_day(node: Node) -> void:
	for thing: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if thing.material_override != null:
			thing.material_override = _day_paint(thing.material_override)
		elif thing is MeshInstance3D and thing.mesh != null:
			for i in thing.mesh.get_surface_count():
				thing.set_surface_override_material(i, _day_paint(thing.get_active_material(i)))
	# (area vaatteet) The child herself changes some of her paints as she lives: hair is pressed under a hat, the face
	# blinks and laughs, ribbons bend. She must do it to those that are seen here.
	if node == _mirror and _mirror.girl != null:
		var girl := _mirror.girl
		girl._face = _day_paint(girl._face)
		girl._tail_paint = _day_paint(girl._tail_paint)
		for i in girl._hair.size():
			girl._hair[i] = _day_paint(girl._hair[i])
		for sway in girl._sways + girl.outfit_sways:
			sway._paint = _day_paint(sway._paint)


func _day_paint(paint: Material) -> Material:
	if not paint is ShaderMaterial or paint.get_meta("by_day", false):
		return paint
	if not _day_paints.has(paint):
		var light: ShaderMaterial = paint.duplicate()
		light.set_shader_parameter(&"tint_amount", 0.0)
		light.set_meta("by_day", true)
		_day_paints[paint] = light
	return _day_paints[paint]


func _look_in_mirror(id: String) -> void:
	if _mirror == null:
		return
	# What goes on her back is seen when she turns round.
	_mirror.turned = 38.0 if Items.WARDROBE[hud._tab][1] == "back" else Portrait.TURNED
	if Items.ITEMS.get(id, {}).get("style", "") in ["balloon", "star_balloon"]:
		_mirror.turned = Portrait.TURNED  # (area vaatteet: it is over her shoulder)
	var wearing: Dictionary = Game.wearing.duplicate()
	if id != "":
		Game.put_in(wearing, id)  # (area sankari: a dress takes the shirt and the trousers off)
	# (area sankari) Something new has just been put on for good: the child in the mirror likes it.
	for part: String in Game.wearing:
		if Game.wearing[part] != _put_on.get(part):
			# (area vaatteet) And if a costume is whole now, she does what belongs to it.
			var costume := Sets.whole(Game.wearing)
			if costume == "" or costume == Sets.whole(_put_on) or not _mirror.girl.delight():
				_mirror.girl.react(part)
			break
	_put_on = Game.wearing.duplicate()
	if wearing == _mirror._look["wearing"]:
		return
	_mirror._look["wearing"] = wearing
	_mirror.girl.set_outfit(wearing)
	_by_day(_mirror)
	_mirror._fit()


## The wheel of the mouse turns the pages of a shelf that has more than one.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or not event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	for shelf in _shelves:
		if shelf.pages() > 1 and shelf.get_global_rect().has_point(get_global_mouse_position()):
			var page := clampi(shelf.page + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, shelf.pages() - 1)
			shelf.tiles[page * shelf.across * shelf.rows].grab_focus()
			accept_event()


## Where the arrows go from this thing. Left and right go round the row, up and
## down go to the nearest thing of the next row, also from shelf to shelf.
func _aim(tile: Tile) -> void:
	var lines := []
	var mine := 0
	var x := 0.0
	for shelf in _shelves:
		var number := shelf.tiles.find(tile)
		if number >= 0:
			@warning_ignore("integer_division")
			mine = lines.size() + number % (shelf.across * shelf.rows) / shelf.across
			x = shelf.middle_of(number)
			tile.focus_neighbor_left = tile.get_path_to(shelf.beside(number, -1))
			tile.focus_neighbor_right = tile.get_path_to(shelf.beside(number, 1))
		for row in shelf.rows_here():
			lines.append([shelf, row])
	for way: int in [-1, 1]:
		var line: Array = lines[posmod(mine + way, lines.size())]
		var other: Tile = (line[0] as Shelf).nearest(line[1], x)
		var path := tile.get_path_to(other if other != null else tile)
		if way < 0:
			tile.focus_neighbor_top = path
		else:
			tile.focus_neighbor_bottom = path


## She does not have the coins: her purse shakes its head.
func shake_purse() -> void:
	if _purse_box == null:
		return
	var tween := create_tween()
	for turn: float in [7.0, -5.0, 5.0, 2.0]:
		tween.tween_property(_purse_box, "rotation_degrees", turn, 0.06)


# ------------------------------------------------------------ the lures

func open_lures() -> void:
	var owned := []
	for id in Items.ITEMS:
		if Items.ITEMS[id].has("lure") and Game.has(id):
			owned.append(id)
	# (kalastus) Her floats are on a shelf of their own, once she has one to choose.
	var floats := not Fisher.floats().is_empty()
	var lower := 186.0 if floats else 0.0
	_make_frame(Vector2(820.0, 396.0 + lower), 0.0)
	var stall := Stall.new("", _frame.size)
	stall.boards.append(Rect2(34.0, 206.0, 752.0, 17.0))
	if floats:
		stall.boards.append(Rect2(34.0, 206.0 + lower, 752.0, 17.0))
	_frame.add_child(stall)
	_hang_sign("Uistimet" if not floats else "Uistimet ja kohot", -22.0)
	_add_shelf(Shelf.new(5, 1, Vector2(146.0, 150.0)), Vector2((820.0 - 146.0 * 5.0) * 0.5 - Shelf.ROOM, 43.0))
	if floats:
		_add_shelf(Shelf.new(5, 1, Vector2(146.0, 150.0)), Vector2((820.0 - 146.0 * 5.0) * 0.5 - Shelf.ROOM, 43.0 + lower))
	_build_words(_frame.size, 266.0 + lower)
	if owned.is_empty() and not floats:
		var none := Style.words("Sinulla ei ole vielä uistimia. Tavarakaupasta saa!", Style.BODY)
		none.position = Vector2(250.0, 90.0)
		none.size = Vector2(500.0, 90.0)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_frame.add_child(none)


func refill_lures(index: int) -> void:
	tiles.clear()
	var list: Array[Tile] = []
	var ids := [""]
	for id in Items.ITEMS:
		if Items.ITEMS[id].has("lure") and Game.has(id):
			ids.append(id)
	for id: String in ids:
		var tile := Tile.new(id if id != "" else "no_lure", _shelves[0].cell)
		if id != "":
			_name_it(tile, id)
		else:
			tile.title = "Ei uistinta"
			tile.about = "Pelkkä koukku ja koho."
		if Game.lure() == id:
			tile.mark = "on"
			if index < 0:
				index = tiles.size()
		else:
			tile.does = "Käytä" if id != "" else "Ota pois"
		tile.pressed.connect(hud._use_lure.bind(id, tiles.size()))
		list.append(tile)
		tiles.append(tile)
	_shelves[0].fill(list)
	if _shelves.size() > 1:
		_fill_floats()
	_choose(index)


## (kalastus) The floats she has, and the plain one that belongs to every rod. Pressing the
## one that is in use closes the window, as with the lures.
func _fill_floats() -> void:
	var list: Array[Tile] = []
	for id: String in ["float_plain"] + Fisher.floats():
		var tile := Tile.new(id, _shelves[1].cell)
		_name_it(tile, id)
		var used := Fisher.float_id() == id
		if used:
			tile.mark = "on"
		else:
			tile.does = "Käytä"
		var number := tiles.size()
		tile.pressed.connect(func() -> void:
			if used:
				hud.step_back()
				return
			Fisher.set_float(id)
			Sfx.play("blip")
			refill_lures(number))
		list.append(tile)
		tiles.append(tile)
	_shelves[1].fill(list)


## (area vaatteet) A small star on a rack that has something new.
class NewStar extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(28.0, 28.0)

	func _draw() -> void:
		var points := PackedVector2Array()
		for k in 10:
			var a := deg_to_rad(36.0 * k - 90.0 + 8.0)
			points.append(Vector2(14.0, 14.0) + Vector2(cos(a), sin(a)) * (13.5 if k % 2 == 0 else 6.8))
		var item := get_canvas_item()
		Ink.shadow(item, points, Vector2(1.0, 2.5))
		Ink.cut_out(item, points, Vector2.ZERO, Pal.pair_named("YELLOW")[0], Pal.pair_named("YELLOW")[1], 3.0)
		Ink.ink(item, points, Vector2.ZERO, 2.0)


## (area vaatteet) Which page of a long rack is open: a dot for each, and nothing where there is only one.
class PageDots extends Control:
	var _shelf: Shelf
	var _last := Vector2i(-1, -1)

	func _init(shelf: Shelf) -> void:
		_shelf = shelf
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		var now := Vector2i(_shelf.pages(), _shelf.page)
		if now != _last:
			_last = now
			queue_redraw()

	func _draw() -> void:
		if _last.x < 2:
			return
		for i in _last.x:
			var at := Vector2(size.x * 0.5 + (i - (_last.x - 1) * 0.5) * 20.0, size.y * 0.5)
			draw_circle(at, 6.2 if i == _last.y else 4.4, Style.INK, true, -1.0, true)
			draw_circle(at, 4.2 if i == _last.y else 2.8, Style.CHOSEN if i == _last.y else Style.PAGE, true, -1.0, true)
