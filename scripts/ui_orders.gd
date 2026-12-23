extends "res://scripts/ui_shelves.gd"
## (kalastus) The board beside the fishing shop: three notes on which cats of the town ask for
## fish. A note shows who asks, the fish (pale as long as she has not caught it) and what she
## gets. When she gives the fish the cat is glad, a sticker flies to the rim of the board, and
## another note takes the place of that one. The rules are in fisher.gd (orders()).
##
##     Game.page_requested.emit("res://scripts/ui_orders.gd", {})      order_board.gd does it

const Face := preload("res://scripts/ui_cat_face.gd")
const Catch := preload("res://scripts/ui_catch.gd")

const BIG := Vector2(984.0, 612.0)
const NOTE := Vector2(284.0, 366.0)

var info := {}

var _board: Board
var _picture: Painted
var _sounds: Node
var _coins := 0.0
var _flying: Sticker


func _ready() -> void:
	Fisher.book()["met"] = true
	var space := get_tree().root.find_child("Space", true, false)
	if space != null and space.get("fishing") != null:
		_sounds = space.fishing.sounds
		_sounds.prepare()
	_make_frame(BIG, 12.0)
	_board = Board.new(Vector2(BIG.x, 478.0))
	_picture = Painted.new(_board)
	_frame.add_child(_picture)
	_hang_sign("Kalatoiveet", -20.0)
	_build_words(BIG, BIG.y - 112.0)
	_name.add_theme_font_size_override("font_size", 32)
	_build_purse()
	_coins = Game.coins
	_show_coins()
	var shelf := _add_shelf(Shelf.new(3, 1, NOTE), Vector2((BIG.x - NOTE.x * 3.0) * 0.5 - Shelf.ROOM, 32.0))
	shelf.size.y += 26.0
	var list: Array[Tile] = []
	for k in Fisher.orders().size():
		var note := Note.new("", NOTE)
		note.show_order(Fisher.orders()[k], k)
		_tell(note)
		note.pressed.connect(_give.bind(k))
		list.append(note)
		tiles.append(note)
	shelf.fill(list)
	_choose(-1)


func _play(what: String, volume_db := 0.0, pitch := 1.0) -> void:
	if _sounds != null:
		_sounds.play(what, volume_db, pitch)


## The words of a note for the strip below: who asks, why, and where such a fish lives.
func _tell(note: Note) -> void:
	var order: Dictionary = note.order
	var who: Dictionary = Fisher.GIVERS[int(order["who"])]
	note.title = who["name"]
	var places := []
	for kind: String in Fisher.Facts.of(order["fish"])["waters"]:
		if float(Fisher.Facts.of(order["fish"])["waters"][kind]) >= 0.5 and Items.WATER_NAMES.has(kind):
			places.append(Items.WATER_NAMES[kind])
	note.about = "%s  %s: %s." % [who["says"][int(order["says"])], Items.ITEMS[order["fish"]]["name"], ", ".join(places.slice(0, 3))]
	note.does = "Anna" if Fisher.can_give(order) else ""


func _give(k: int) -> void:
	var note: Note = tiles[k]
	if note.state != Note.HANGS:
		return
	if not Fisher.can_give(note.order):
		note.shake()
		Sfx.play("nope", -6.0)
		return
	var told: Dictionary = Fisher.give(k)
	note.thank(told)
	note.does = ""
	_show_words(note)
	_play("stamp")
	_play("coins", -2.0)
	var tween := create_tween()
	tween.tween_interval(0.35)
	tween.tween_callback(_stick.bind(k, int(told["sticker"])))
	if told["item"] != "":
		tween.tween_callback(func() -> void:
			_play("pling")
			_name.text = Items.ITEMS[told["item"]]["name"]
			_about.text = Items.ITEMS[told["item"]].get("desc", ""))
	tween.tween_interval(1.15 if told["item"] == "" else 1.9)
	tween.tween_callback(func() -> void:
		note.fall()
		_play("whip", -8.0, 0.7))
	tween.tween_interval(0.42)
	tween.tween_callback(func() -> void:
		note.show_order(Fisher.orders()[k], k)
		note.come()
		_play("tick", 0.0, 0.7)
		for other: Note in tiles:
			if other.state == Note.HANGS or other == note:
				_tell(other)
		if _shown != null:
			_show_words(_shown))


## A sticker flies from the note to the next free place on the rim.
func _stick(k: int, what: int) -> void:
	var number := Fisher.stickers().size() - 1
	_flying = Sticker.new(what, number)
	_frame.add_child(_flying)
	var from := Vector2(_shelves[0].middle_of(k), 210.0)
	var to := _board.place(number)
	var fly := create_tween()
	_flying.position = from
	_flying.scale = Vector2.ONE * 0.2
	fly.tween_property(_flying, "scale", Vector2.ONE * 3.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_interval(0.16)
	fly.tween_method(func(t: float) -> void:
		_flying.position = from.lerp(to, t) + Vector2(0.0, -70.0 * sin(t * PI))
		_flying.scale = Vector2.ONE * lerpf(3.0, 1.0, t)
		_flying.rotation = (1.0 - t) * 3.0, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fly.tween_callback(func() -> void:
		_play("tick", 2.0, 0.6)
		_flying.queue_free()
		_board.many = number + 1
		_picture.paint())


func _show_coins() -> void:
	_purse.text = str(int(roundf(_coins)))
	_purse_box.reset_size()
	_purse_box.position = Vector2(BIG.x - _purse_box.size.x + 6.0, -14.0)


func _process(delta: float) -> void:
	if absf(_coins - Game.coins) > 0.4:
		_coins = move_toward(_coins, Game.coins, delta * maxf(18.0, absf(Game.coins - _coins) * 4.0))
		_show_coins()


# ------------------------------------------------------------ the board

## The board with all that is on it as one picture, painted again only when a sticker comes:
## the cork and dozens of stickers would be a thousand little draws in every frame.
class Painted extends TextureRect:
	const ROOM := 20.0
	var _inside: Control
	var _view := SubViewport.new()

	func _init(what: Control) -> void:
		_inside = what
		var fine := clampf(DisplayServer.window_get_size().y / 720.0, 1.0, 2.0)
		position = -Vector2.ONE * ROOM
		size = what.size + Vector2.ONE * ROOM * 2.0
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view.size = Vector2i(size * fine)
		what.position = Vector2.ONE * ROOM * fine
		what.scale = Vector2.ONE * fine
		_view.transparent_bg = true
		_view.disable_3d = true
		_view.msaa_2d = Viewport.MSAA_4X
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		_view.add_child(what)
		add_child(_view)

	func _ready() -> void:
		texture = _view.get_texture()

	func paint() -> void:
		_inside.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


class Board extends Control:
	const RIM := 40.0
	var many := 0

	func _init(big: Vector2) -> void:
		size = big
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		many = Fisher.stickers().size()

	## Where sticker number `k` is: round the rim, and then once more round on top of the old ones.
	func place(k: int) -> Vector2:
		var across := 15
		var down := 6
		var n := k * 11 % (2 * (across + down))
		var shift := Vector2(sin(k * 5.1), cos(k * 3.7)) * (4.0 if k < 42 else 9.0)
		var step := Vector2((size.x - 70.0) / (across - 1), (size.y - 92.0) / down)
		if n < across:
			return Vector2(35.0 + n * step.x, 21.0) + shift
		n -= across
		if n < across:
			return Vector2(size.x - 35.0 - n * step.x, size.y - 20.0) + shift
		n -= across
		return Vector2(20.0 if n < down else size.x - 20.0, 66.0 + (n % down + 0.3) * step.y) + shift

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 16.0, 41, 1.8)
		Ink.shadow(item, edge, Vector2(5.0, 9.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.BOARD, Style.BOARD_SIDE, 16.0)
		Ink.ink(item, edge, Vector2.ZERO, 3.0, Style.INK, 41)
		# The grain of the wood.
		for k in 9:
			var x := 60.0 + k * 104.0
			for y: float in [12.0, size.y - 28.0]:
				Ink.stroke(item, PackedVector2Array([Vector2(x, y + (k % 3) * 5.0), Vector2(x + 34.0 + (k % 4) * 9.0, y + 1.0 + (k % 3) * 5.0)]), 1.6, Color(Style.BOARD_SIDE, 0.55), k)
		var inner := Ink.outline(size - Vector2.ONE * RIM * 2.0, 7.0, 42, 1.6)
		Ink.cut_out(item, inner, Vector2.ONE * RIM, Style.QUIET, Style.PAPER_DEEP, 26.0)
		var field := Rect2(Vector2.ONE * RIM, size - Vector2.ONE * RIM * 2.0).grow(-10.0)
		for k in 150:
			var at := field.position + Vector2(fposmod(sin(k * 91.7) * 437.5, 1.0), fposmod(sin(k * 47.3) * 917.3, 1.0)) * field.size
			draw_circle(at, 1.2 + (k % 3) * 0.7, Color(Style.QUIET_SIDE, 0.38), true, -1.0, true)
		Ink.ink(item, inner, Vector2.ONE * RIM, 2.6, Style.INK, 42)
		for k in range(maxi(0, many - 84), many):
			Sticker.paint(self, int(Fisher.stickers()[k]), place(k), 15.0, sin(k * 2.3) * 0.35)


## A sticker that is on its way to the board.
class Sticker extends Control:
	var _what := 0
	var _turn := 0.0

	func _init(what: int, number: int) -> void:
		_what = what
		_turn = sin(number * 2.3) * 0.35
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Sticker.paint(self, _what, Vector2.ZERO, 15.0, _turn)

	## A little picture with a white edge, cut out by hand.
	static func paint(on: CanvasItem, what: int, at: Vector2, big: float, turn: float) -> void:
		var item := on.get_canvas_item()
		on.draw_set_transform(at, turn, Vector2.ONE * big)
		var paper := Ink.by_hand(Ink.egg(Vector2.ZERO, Vector2(1.16, 1.16), 9), 0.05, 50 + what)
		on.draw_set_transform(at + Vector2(1.0, 2.0), turn, Vector2.ONE * big)
		on.draw_colored_polygon(paper, Style.SHADOW)
		on.draw_set_transform(at, turn, Vector2.ONE * big)
		on.draw_colored_polygon(paper, Style.PAGE)
		var red: Color = Style.CHOSEN
		var gold: Color = Pal.GOLD
		match Fisher.STICKERS[what % Fisher.STICKERS.size()]:
			"paw":
				on.draw_colored_polygon(Ink.egg(Vector2(0.0, 0.28), Vector2(0.44, 0.36), 14), Pal.WOOD[0])
				for k in 4:
					on.draw_colored_polygon(Ink.egg(Vector2(-0.51 + k * 0.34, -0.2 - 0.22 * sin((k + 0.5) * PI * 0.25)), Vector2(0.16, 0.2), 10), Pal.WOOD[0])
			"heart":
				on.draw_circle(Vector2(-0.3, -0.18), 0.37, red)
				on.draw_circle(Vector2(0.3, -0.18), 0.37, red)
				on.draw_colored_polygon(PackedVector2Array([Vector2(-0.61, 0.02), Vector2(0.0, -0.1), Vector2(0.61, 0.02), Vector2(0.0, 0.72)]), red)
			"star":
				on.draw_colored_polygon(_star(5, 0.82, 0.4), gold)
			"fish":
				on.draw_colored_polygon(Ink.egg(Vector2(-0.12, 0.0), Vector2(0.55, 0.34), 14), Pal.WATER[0])
				on.draw_colored_polygon(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.78, -0.36), Vector2(0.78, 0.36)]), Pal.WATER[1])
				on.draw_circle(Vector2(-0.36, -0.08), 0.07, Style.INK)
			"sun":
				on.draw_colored_polygon(_star(10, 0.86, 0.6), Pal.GINGER[0])
				on.draw_circle(Vector2.ZERO, 0.5, gold)
			"flower":
				for k in 5:
					on.draw_circle(Vector2.from_angle(k * TAU / 5.0 - 0.3) * 0.44, 0.32, Pal.ROSE[0])
				on.draw_circle(Vector2.ZERO, 0.27, gold)
			"moon":
				on.draw_circle(Vector2(0.0, 0.0), 0.74, Pal.DENIM[0])
				on.draw_circle(Vector2(0.3, -0.18), 0.6, Style.PAGE)
			"boat":
				on.draw_colored_polygon(PackedVector2Array([Vector2(-0.72, 0.22), Vector2(0.72, 0.22), Vector2(0.44, 0.64), Vector2(-0.44, 0.64)]), red)
				on.draw_colored_polygon(PackedVector2Array([Vector2(0.02, -0.74), Vector2(0.02, 0.12), Vector2(0.58, 0.12)]), Pal.DENIM[0])
				on.draw_colored_polygon(PackedVector2Array([Vector2(-0.08, -0.5), Vector2(-0.08, 0.12), Vector2(-0.5, 0.12)]), Pal.DENIM[1])
			"apple":
				on.draw_circle(Vector2(-0.2, 0.14), 0.48, red)
				on.draw_circle(Vector2(0.2, 0.14), 0.48, red)
				on.draw_colored_polygon(Ink.egg(Vector2(0.26, -0.54), Vector2(0.28, 0.14), 10), Pal.LEAF[0])
			"bee":
				for side: float in [-1.0, 1.0]:
					on.draw_colored_polygon(Ink.egg(Vector2(0.26 * side, -0.42), Vector2(0.26, 0.34), 10), Pal.DENIM[0].lightened(0.45))
				on.draw_colored_polygon(Ink.egg(Vector2(0.0, 0.12), Vector2(0.66, 0.44), 14), gold)
				for x: float in [-0.26, 0.1]:
					on.draw_colored_polygon(PackedVector2Array([Vector2(x, -0.28), Vector2(x + 0.17, -0.3), Vector2(x + 0.17, 0.52), Vector2(x, 0.52)]), Style.INK)
			"cake":
				on.draw_colored_polygon(PackedVector2Array([Vector2(-0.6, 0.0), Vector2(0.6, 0.0), Vector2(0.5, 0.62), Vector2(-0.5, 0.62)]), Pal.WOOD[0])
				on.draw_colored_polygon(Ink.egg(Vector2(0.0, -0.06), Vector2(0.7, 0.3), 14), Pal.ROSE[0])
				on.draw_circle(Vector2(0.0, -0.46), 0.2, red)
			"drop":
				on.draw_circle(Vector2(0.0, 0.2), 0.5, Pal.WATER[0])
				on.draw_colored_polygon(PackedVector2Array([Vector2(-0.44, -0.02), Vector2(0.0, -0.84), Vector2(0.44, -0.02)]), Pal.WATER[0])
				on.draw_circle(Vector2(-0.16, 0.24), 0.13, Style.PAGE)
		on.draw_set_transform(Vector2.ZERO)

	static func _star(points: int, far: float, near: float) -> PackedVector2Array:
		var star := PackedVector2Array()
		for k in points * 2:
			star.append(Vector2.from_angle(-PI * 0.5 + k * PI / points) * (far if k % 2 == 0 else near))
		return star


# ------------------------------------------------------------ a note

## A note hangs from its pin, sways a little, and jumps up when it is chosen.
class Note extends "res://scripts/ui_tile.gd":
	enum { HANGS, THANKS, FALLS, COMES }
	const WIDE := 250.0
	const HIGH := 332.0

	var order := {}
	var state := HANGS

	var _number := 0
	var _since := 0.0
	var _time := 0.0
	var _angle := 0.0
	var _speed := 0.0
	var _told := {}
	var _have := 0
	var _stamp: Catch.Stamp
	var _gift: Icon
	var _faces: Array[Face.Picture] = []   # who asks: as always, and glad

	func _init(what := "", cell := Vector2(150.0, 150.0)) -> void:
		super(what, cell)
		_stamp = Catch.Stamp.new()
		_stamp.text = "KIITOS!"
		_stamp.visible = false
		add_child(_stamp)

	func show_order(new_order: Dictionary, number: int) -> void:
		order = new_order
		_number = number
		_time = number * 1.7
		state = HANGS
		_since = 0.0
		_told = {}
		_stamp.visible = false
		for old in _faces:
			old.queue_free()
		_faces.clear()
		for mood: String in ["", "glad"]:
			var face := Face.Picture.new(Fisher.GIVERS[int(order["who"])], 69.0, mood)
			face.visible = false  # (only its picture is used: it sways with the note)
			add_child(face)
			_faces.append(face)
		if _gift != null:
			_gift.queue_free()
			_gift = null
		queue_redraw()

	## The cat has its fish.
	func thank(told: Dictionary) -> void:
		state = THANKS
		_since = 0.0
		_told = told
		_stamp.time = 0.0
		_stamp.visible = true
		_stamp.position = Vector2(size.x * 0.5, 196.0)
		_speed = 2.0
		if told["item"] != "":
			_gift = Icon.new(told["item"], 120.0)
			_gift.size = Vector2.ONE * 120.0
			_gift.pivot_offset = Vector2.ONE * 60.0
			_gift.position = Vector2(size.x * 0.5 - 60.0, 222.0)
			_gift.scale = Vector2.ZERO
			add_child(_gift)

	func fall() -> void:
		state = FALLS
		_since = 0.0

	func come() -> void:
		state = COMES
		_since = 0.0
		_speed = 2.6

	func shake() -> void:
		_speed = 3.2

	func _process(delta: float) -> void:
		_up = move_toward(_up, 1.0 if has_focus() else 0.0, delta / 0.12)
		_press = move_toward(_press, 0.0, delta / 0.14)
		_time += delta
		_since += delta
		# It swings from its pin and comes to rest.
		_speed += (-_angle * 95.0 - _speed * 4.6 + sin(_time * 1.3) * 0.35) * delta
		_angle += _speed * delta
		if state == THANKS:
			_stamp.time = _since
			if _gift != null:
				var t := clampf((_since - 0.45) / 0.4, 0.0, 1.0)
				_gift.scale = Vector2.ONE * (1.0 - pow(2.0, -8.0 * t) * cos(t * 9.0) if t > 0.0 else 0.0)
				_gift.rotation = sin(_time * 3.0) * 0.06
		elif state == COMES and _since > 0.3:
			state = HANGS
		queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var pin := Vector2(size.x * 0.5, 34.0)
		var at := pin
		var angle := _angle + sin(_number * 4.0 + 0.6) * 0.022
		var big := 1.0 + 0.025 * _up - 0.03 * sin(_press * PI)
		var seen := 1.0
		match state:
			FALLS:
				var t := minf(_since / 0.4, 1.0)
				at += Vector2(26.0 * t, 420.0 * t * t)
				angle += t * 0.5
			COMES:
				var t := minf(_since / 0.16, 1.0)
				big *= lerpf(1.5, 1.0, t)
				seen = t
		_stamp.rotation = deg_to_rad(12.0) + _angle
		draw_set_transform(at, angle, Vector2.ONE * big)
		modulate.a = seen
		var left := -WIDE * 0.5
		var edge := Ink.outline(Vector2(WIDE, HIGH), 6.0, 61 + _number, 1.8)
		Ink.shadow(item, edge, Vector2(left + 3.0 + 3.0 * _up, -10.0 + 6.0 + 4.0 * _up))
		Ink.cut_out(item, edge, Vector2(left, -14.0), Style.PAGE, Style.PAPER.lerp(Style.PAPER_DEEP, 0.4), 16.0)
		Ink.ink(item, edge, Vector2(left, -14.0), 2.4, Style.INK, 61 + _number)
		if _up > 0.05:
			Ink.ring_round(item, Rect2(left, -14.0, WIDE, HIGH).grow(4.0), 6.0, Color(Style.CHOSEN, _up), 3)
		if not order.is_empty():
			_write(item)
		draw_circle(Vector2(1.5, 3.5), 10.0, Style.SHADOW, true, -1.0, true)
		draw_circle(Vector2.ZERO, 10.0, Style.CHOSEN, true, -1.0, true)
		draw_circle(Vector2(-3.0, -3.0), 3.2, Color("f7a0a0"), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	func _write(item: RID) -> void:
		var font := Style.font_names()
		var who: Dictionary = Fisher.GIVERS[int(order["who"])]
		draw_texture_rect(_faces[1 if state == THANKS else 0].texture, Rect2(-116.5, -3.7, 69.0, 69.0), false)
		_words(who["name"], Vector2(-46.0, 45.0), 164.0, 25, false)
		Ink.stroke(item, PackedVector2Array([Vector2(-106.0, 72.0), Vector2(106.0, 71.0)]), 1.8, Color(Style.BOARD, 0.75), 5)
		# The fish: the ones that she has already in full colour and with a tick, the others pale.
		var id: String = order["fish"]
		var many: int = order["many"]
		var over := float(order.get("over", 0.0))
		var have := mini(Game.count(id), many) if over <= 0.0 else (1 if Fisher.can_give(order) else 0)
		if state in [THANKS, FALLS]:
			have = many
		var places: Array = [[Vector2(0.0, 0.0)], [Vector2(-50.0, -10.0), Vector2(50.0, 12.0)], [Vector2(-62.0, -18.0), Vector2(62.0, -14.0), Vector2(0.0, 20.0)]][clampi(many, 1, 3) - 1]
		var side: float = [146.0, 112.0, 98.0][clampi(many, 1, 3) - 1]
		var known := int(Game.caught().get(id, 0)) > 0
		for k in many:
			var middle: Vector2 = Vector2(0.0, 134.0 if over <= 0.0 else 128.0) + places[k % places.size()]
			var here := k < have
			Icon.paint(self, id if known or here else "mystery", Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side), Color(1.0, 1.0, 1.0, 1.0 if here else 0.42))
			if here:
				Icon.paint(self, "ready", Rect2(middle + Vector2(side * 0.2, side * 0.02), Vector2.ONE * 32.0))
		if _gift != null:
			return  # (what she gets is there now)
		var name_: String = Items.ITEMS[id]["name"]
		_words(name_ if many == 1 else "%s ×%d" % [name_, many], Vector2(0.0, 226.0 if over <= 0.0 else 212.0), WIDE - 30.0, 32, true)
		if over > 0.0:
			# So long, with a piece of a ruler under it.
			var words := "yli %d cm" % int(over)
			_words(words, Vector2(0.0, 240.0), WIDE - 30.0, 25, true)
			var half := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x * 0.5 + 12.0
			Ink.stroke(item, PackedVector2Array([Vector2(-half, 248.0), Vector2(half, 248.0)]), 2.2, Style.CHOSEN, 7)
			for k in 7:
				var x := lerpf(-half, half, k / 6.0)
				draw_line(Vector2(x, 248.0), Vector2(x, 255.0 if k % 3 == 0 else 252.0), Style.CHOSEN, 1.8, true)
		_reward(font)

	## What the cat gives for it, on a tag at the foot of the note.
	func _reward(font: Font) -> void:
		if state in [THANKS, FALLS]:
			return
		var words := str(int(order["coins"]))
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var gift := String(order.get("item", ""))
		var all := 36.0 + wide + (58.0 if gift != "" else 0.0)
		var x := -all * 0.5
		var y := 286.0
		Icon.paint(self, "coin", Rect2(x, y - 15.0, 30.0, 30.0))
		draw_string(font, Vector2(x + 36.0, y + 11.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.INK)
		if gift != "":
			Icon.paint(self, gift, Rect2(x + 36.0 + wide + 12.0, y - 23.0, 46.0, 46.0))

	func _words(words: String, at: Vector2, room: float, letters: int, centred: bool) -> void:
		var font := Style.font_names()
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		while wide > room and letters > 18:
			letters -= 1
			wide = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		draw_string(font, at - Vector2(wide * 0.5 if centred else 0.0, 0.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Style.INK)
