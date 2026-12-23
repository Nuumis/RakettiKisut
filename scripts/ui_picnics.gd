extends Control
## The album of the picnics ("Retkikirja"): a book with two places on each opening. On each page is the photograph of
## her latest picnic there (or a painting of the place, as long as there is none), and under it its three guests as
## stickers: those who have come, and the dark shapes of those who have not, with what they would like to eat.
##
## A page of its own (open_page() in hud.gd). info: "place": where it opens; "news": guests who came for the first time
## (their stickers are pressed onto the page now); "prize": what a full page has brought ("cloth:stars", "coin" or an item).

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")
const Picnic := preload("res://scripts/picnic.gd")
const Guests := preload("res://scripts/picnic/guests.gd")
const Cloth := preload("res://scripts/picnic/cloth.gd")
const Stickers := preload("res://scripts/picnic/stickers.gd")
const PlacePicture := preload("res://scripts/picnic/place_picture.gd")
const SkyPage := preload("res://scripts/picnic/sky_page.gd")
const STICKER := preload("res://shaders/sticker.gdshader")

const BOOK := Vector2(1050.0, 610.0)
const SHEET := Vector2(505.0, 580.0)
const PHOTO := Vector2(424.0, 265.0)

var hud
var info := {}

var _book: Control
var _at := 0             # which opening
var _sheets: Array = []
var _stickers: Stickers
var _tilted := false
var _hint: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Style.theme()
	_stickers = Stickers.new()
	add_child(_stickers)
	_book = Control.new()
	_book.size = BOOK
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book)
	_book.draw.connect(_draw_book)
	var places: Array = Guests.PLACES.keys()
	_at = _openings() - 1 if info.get("place", "") == "sky" else maxi(places.find(info.get("place", "village")), 0) / 2
	_fill(info.get("news", []))
	_hint = Control.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	_hint.draw.connect(_draw_hint)
	resized.connect(_place)
	_place()
	Style.come(_book, 0.9)
	if info.get("prize", "") != "":
		_show_prize(info["prize"], 0.9 + 0.55 * (info.get("news", []) as Array).size())
	info = {}


func _place() -> void:
	_book.position = Vector2((size.x - BOOK.x) * 0.5, (size.y - BOOK.y) * 0.5 - 16.0)
	_hint.position = Vector2(size.x * 0.5, _book.position.y + BOOK.y + 12.0)


func _fill(news: Array) -> void:
	for sheet: Control in _sheets:
		sheet.queue_free()
	_sheets.clear()
	var places: Array = Guests.PLACES.keys()
	for side in 2:
		var sheet: Control
		if _at == _openings() - 1:
			sheet = SkyPage.new(side == 1, Picnic.seen_figures())
		elif _at * 2 + side < places.size():
			sheet = Page.new(places[_at * 2 + side], side, _stickers, news)
		else:
			continue
		sheet.position = Vector2(14.0 + side * (BOOK.x - 28.0 - SHEET.x), 14.0)
		_book.add_child(sheet)
		_sheets.append(sheet)
	if _hint != null:
		_hint.queue_redraw()


## Two places on each, and at the end what she has seen in the sky.
func _openings() -> int:
	return ceili(Guests.PLACES.size() / 2.0) + 1


## L1 and R1 (hud.gd), or left and right.
func turn(way: int) -> void:
	var many := _openings()
	_at = posmod(_at + way, many)
	Sfx.play("page", -6.0, randf_range(0.95, 1.05))
	_fill([])
	for sheet: Control in _sheets:
		sheet.modulate.a = 0.0
		sheet.position.x += 26.0 * way
		var tween := sheet.create_tween().set_parallel()
		tween.tween_property(sheet, "modulate:a", 1.0, 0.16)
		tween.tween_property(sheet, "position:x", sheet.position.x - 26.0 * way, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _unhandled_input(event: InputEvent) -> void:
	var way := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		var again := _tilted
		_tilted = absf(event.axis_value) > 0.5
		way = signi(int(signf(event.axis_value))) if _tilted and not again else 0
	if way != 0:
		turn(way)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		hud.close_window()


func _draw_book() -> void:
	var item := _book.get_canvas_item()
	# The cover, and on it the edges of many leaves.
	var cover := Ink.outline(BOOK + Vector2(20.0, 20.0), 20.0, 3, 1.6)
	Ink.shadow(item, cover, Vector2(-6.0, 0.0))
	Ink.cut_out(item, cover, Vector2(-10.0, -10.0), Pal.RED[0], Pal.RED[1], 14.0)
	Ink.ink(item, cover, Vector2(-10.0, -10.0), 3.0, Style.INK, 3)
	for k in 3:
		var leaf := Ink.outline(Vector2(BOOK.x - 8.0 - k * 7.0, BOOK.y - 6.0 - k * 4.0), 9.0, 4 + k, 1.0)
		var at := Vector2(4.0 + k * 3.5, 3.0 + k * 1.0)
		Ink.cut_out(item, leaf, at, Style.PAPER.darkened(0.04 * (2 - k)), Style.PAPER_DEEP, 14.0)
		Ink.ink(item, leaf, at, 1.7, Style.INK, 4 + k)
	# The fold in the middle.
	var x := BOOK.x * 0.5
	for k in 9:
		_book.draw_rect(Rect2(x - 22.0 + k * 2.5, 8.0, 44.0 - k * 5.0, BOOK.y - 24.0), Color(0.42, 0.27, 0.16, 0.030))
	_book.draw_line(Vector2(x, 8.0), Vector2(x, BOOK.y - 14.0), Color(Style.INK, 0.55), 2.0, true)


func _draw_hint() -> void:
	# Which opening this is: a row of small paws.
	var many := _openings()
	for k in many:
		var at := Vector2((k - (many - 1) * 0.5) * 34.0, 14.0)
		var s := 25.0 if k == _at else 17.0
		Icon.paint(_hint, "paw", Rect2(at - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color.WHITE if k == _at else Color(1.0, 1.0, 1.0, 0.5))
	Icon.paint(_hint, "ps_l1", Rect2(-many * 17.0 - 52.0, -6.0, 40.0, 40.0))
	Icon.paint(_hint, "ps_r1", Rect2(many * 17.0 + 12.0, -6.0, 40.0, 40.0))


## What a full page has brought: it slides out from between the leaves on a slip of paper.
func _show_prize(what: String, wait: float) -> void:
	var words := ""
	var picture := ""
	if what.begins_with("cloth:"):
		words = "Uusi viltti: %s!" % Cloth.CLOTHS[what.trim_prefix("cloth:")]["name"]
		picture = "cloth"
	elif what == "coin":
		words = "Koko aukeama täynnä!"
		picture = "coin"
	else:
		words = "%s sinulle!" % Items.ITEMS[what]["name"]
		picture = what
	var slip := Slip.new(words, picture, what.trim_prefix("cloth:"))
	add_child(slip)
	slip.position = Vector2((size.x - slip.size.x) * 0.5, size.y * 0.5 - 70.0)
	slip.visible = false
	# (Its own tween: if the book is closed before, that is forgotten too.)
	var soon := slip.create_tween()
	soon.tween_interval(wait)
	soon.tween_callback(func() -> void:
		Style.come(slip, 0.6)
		Sfx.play("sparkle", -6.0)
		Sfx.play("chime", -10.0))


## One place.
class Page extends Control:
	var place := ""
	var stickers: Stickers
	var news: Array = []
	var side := 0
	var _photo: Texture2D
	var _age := 0.0
	var _shown := {}
	var _rounds: Array = []

	func _init(which: String, on_side: int, maker: Stickers, new_ones: Array) -> void:
		place = which
		side = on_side
		stickers = maker
		news = new_ones
		size = SHEET
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _ready() -> void:
		_photo = Picnic.photo(place)
		stickers.drawn.connect(func(id: String) -> void:
			if id in Guests.of(place):
				_dress(id))
		var who := Guests.of(place)
		for k in who.size():
			var round_ := TextureRect.new()
			round_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			round_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			round_.size = Vector2(134.0, 134.0)
			round_.position = Vector2(SHEET.x * 0.5 + (k - 1) * 152.0 - 67.0, 368.0 + (8.0 if k == 1 else 0.0))
			round_.pivot_offset = round_.size * 0.5
			round_.rotation = deg_to_rad([-5.0, 3.0, 6.0][k])
			round_.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var paint := ShaderMaterial.new()
			paint.shader = STICKER
			paint.set_shader_parameter(&"shut", 0.0 if Picnic.times_met(who[k]) > 0 else 1.0)
			round_.material = paint
			add_child(round_)
			_rounds.append(round_)
			if who[k] in news:
				round_.scale = Vector2.ZERO
				_press_on(round_, 0.55 + 0.55 * news.find(who[k]))
			_dress(who[k])

	func _dress(id: String) -> void:
		var picture := stickers.of(id)
		if picture != null:
			var k := Guests.of(place).find(id)
			(_rounds[k] as TextureRect).texture = picture

	## A new sticker comes down from above and is pressed onto the paper.
	func _press_on(round_: TextureRect, wait: float) -> void:
		var tween := round_.create_tween()
		tween.tween_interval(wait)
		tween.tween_callback(func() -> void:
			round_.scale = Vector2.ONE * 1.9
			round_.modulate.a = 0.0)
		tween.tween_property(round_, "scale", Vector2.ONE * 0.92, 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(round_, "modulate:a", 1.0, 0.10)
		tween.tween_callback(func() -> void: Sfx.play("pop", -5.0, randf_range(0.85, 1.0)))
		tween.tween_property(round_, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	func _draw() -> void:
		var item := get_canvas_item()
		var font := Style.font_names()
		var small := Style.font_read()
		var full := Guests.of(place).all(func(id: String) -> bool: return Picnic.times_met(id) > 0)
		draw_string(font, Vector2(0.0, 48.0), Guests.PLACES[place]["name"], HORIZONTAL_ALIGNMENT_CENTER, SHEET.x, Style.NAMES + 4, Style.INK)
		# The picture, glued in a little askew on a white card, with a strip of tape on its corners.
		var turned := deg_to_rad(-1.6 if side == 0 else 1.3)
		draw_set_transform(Vector2(SHEET.x * 0.5, 72.0 + PHOTO.y * 0.5 + 8.0), turned)
		var card := Rect2(-PHOTO * 0.5, PHOTO).grow(10.0)
		var cut := Ink.outline(card.size, 3.0, 8, 0.8)
		Ink.shadow(item, cut, card.position + Vector2(2.0, 4.0))
		Ink.cut_out(item, cut, card.position, Style.PAGE, Style.PAPER_DEEP.lerp(Style.PAGE, 0.7), 5.0)
		Ink.ink(item, cut, card.position, 1.9, Style.INK, 8)
		if _photo != null:
			draw_texture_rect(_photo, Rect2(-PHOTO * 0.5, PHOTO), false)
		else:
			PlacePicture.paint(self, Rect2(-PHOTO * 0.5, PHOTO), place)
			# (A place where she has not been yet is only a pale one.)
			draw_rect(Rect2(-PHOTO * 0.5, PHOTO), Color(Style.PAGE, 0.30))
		for k in 2:
			var corner := Vector2((-1.0 if k == 0 else 1.0) * PHOTO.x * 0.5, -PHOTO.y * 0.5)
			var way := Vector2(1.0, -0.8 if k == 0 else 0.8).normalized()
			var across := Vector2(-way.y, way.x)
			draw_colored_polygon(PackedVector2Array([corner - way * 34.0 - across * 11.0, corner + way * 34.0 - across * 11.0, corner + way * 34.0 + across * 11.0, corner - way * 34.0 + across * 11.0]), Color(0.96, 0.83, 0.52, 0.72))
		draw_set_transform(Vector2.ZERO)
		var who := Guests.of(place)
		for k in who.size():
			var middle := Vector2(SHEET.x * 0.5 + (k - 1) * 152.0, 435.0 + (8.0 if k == 1 else 0.0))
			if Picnic.times_met(who[k]) > 0:
				var words := Guests.name_of(who[k])
				var big := Style.SMALL
				while small.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 146.0 and big > 14:
					big -= 1
				draw_string(small, middle + Vector2(-76.0, 94.0), words, HORIZONTAL_ALIGNMENT_CENTER, 152.0, big, Style.INK)
			else:
				# What it would come for.
				var likes := Guests.wants(who[k]).slice(0, 2)
				for m in likes.size():
					Icon.paint(self, likes[m], Rect2(middle + Vector2((m - likes.size() * 0.5) * 48.0 + 2.0, 66.0), Vector2.ONE * 44.0))
		if full:
			# All of them have been here: a rosette with a paw.
			var at := Vector2(SHEET.x - 52.0 if side == 1 else 52.0, 46.0)
			for k in 12:
				draw_circle(at + Vector2(cos(k * TAU / 12.0), sin(k * TAU / 12.0)) * 23.0, 8.0, Style.CHOSEN, true, -1.0, true)
			draw_circle(at, 24.0, Style.CHOSEN, true, -1.0, true)
			draw_circle(at, 19.0, Style.PAGE, true, -1.0, true)
			Icon.paint(self, "paw", Rect2(at - Vector2.ONE * 14.0, Vector2.ONE * 28.0))


## A slip of paper with a prize.
class Slip extends Control:
	var words := ""
	var picture := ""
	var cloth := ""

	func _init(text: String, what: String, which: String) -> void:
		words = text
		picture = what
		cloth = which
		var wide := Style.font_names().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.NAMES).x
		size = Vector2(wide + 190.0, 134.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 14.0, 6, 1.6)
		Ink.shadow(item, edge, Vector2(3.0, 7.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAGE, Style.PAPER_DEEP, 16.0)
		Ink.ink(item, edge, Vector2.ZERO, 3.0, Style.INK, 6)
		if picture == "cloth":
			_folded(Vector2(82.0, 68.0))
		else:
			Icon.paint(self, picture, Rect2(28.0, 14.0, 106.0, 106.0))
		draw_string(Style.font_names(), Vector2(146.0, 80.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.NAMES, Style.INK)

	## The new blanket, folded.
	func _folded(at: Vector2) -> void:
		var paints: Array = Cloth.CLOTHS.get(cloth, Cloth.CLOTHS["checks"])["paints"]
		for k in 3:
			var rect := Rect2(at + Vector2(-46.0 + k * 2.0, 14.0 - k * 19.0), Vector2(92.0 - k * 4.0, 20.0))
			var fold := Ink.outline(rect.size, 8.0, 3 + k, 1.0)
			Ink.cut_out(get_canvas_item(), fold, rect.position, paints[0][0], paints[0][1], 6.0)
			for m in 6:
				draw_circle(rect.position + Vector2(11.0 + m * 14.0, 10.0), 3.6, paints[1 + (m + k) % 2][0], true, -1.0, true)
			Ink.ink(get_canvas_item(), fold, rect.position, 2.0, Style.INK, 3 + k)
