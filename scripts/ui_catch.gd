extends CanvasLayer
## What the screen shows when she has caught a fish: a paper card with its picture, its name
## and how long it is. A strip of paint grows along a ruler while the centimetres count up;
## past the old record a crown drops on the number, and the first of its kind gets a stamp.
## Below it is how good a fisher she is: her rank and a strip that fills; a new rank is a red
## ribbon with what she gets. If a cat has ordered such a fish, its face is on a little note.
## A thing from the bottom has a card of its own, with what was in it.
## Also the one word that jumps up when she strikes at just the right moment.
##
##     card.show_catch({"id", "name", "cm", "rare", "golden", "first", "record", "before", "most",
##                      "earned": what Fisher.earn() gave, "gifts": [ids], "ordered": which order or -1})
##     card.show_catch({"id", "name", "find": true, "line", "coins", "item", "luck", "earned", "gifts"})
##     card.show_catch({..., "short": true})      only its picture, name and length (in a contest)
##     card.close()                               (it flies to the place `goes_to` on the screen, if there is one)
##     card.word("Täydellinen!", place_on_the_screen)
##
## The card belongs to the full-size screen, not to the small 3D picture (its
## custom_viewport is set by fishing.gd before it is added).

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Face := preload("res://scripts/ui_cat_face.gd")

const WIDE := 396.0
## How high the parts of the card are: a fish, a thing, the strip of the rank, the ribbon of a new one, the gifts.
const FISH_HIGH := 372.0
const THING_HIGH := 268.0
const RANK_HIGH := 58.0
const RIBBON_HIGH := 66.0
const GIFTS_HIGH := 118.0
## Behind the picture: how rare the fish is, from a usual one to the legend of a water.
const BANDS := [Color("8fc9b4"), Color("a5d08d"), Color("b49ccb"), Color("f0c75e")]
const GOLD := Color("f6cf5c")

## Asked for sounds: called with the name of what happens ("tick", "stamp", "crown").
var heard := Callable()
## Where a short card flies when it is closed (Vector2.ZERO: just away).
var goes_to := Vector2.ZERO

var _hud: Node
var _card: Card
var _short: Short
var _word: Word


func _ready() -> void:
	layer = 9
	_card = Card.new()
	_card.owner_ = self
	_card.visible = false
	add_child(_card)
	_short = Short.new()
	_short.owner_ = self
	_short.visible = false
	add_child(_short)
	_word = Word.new()
	_word.visible = false
	add_child(_word)


## Where the paper with her tasks ends, when it is unfolded in the corner of the screen: a card stays below it.
func under_the_note() -> float:
	if _hud == null:
		_hud = get_tree().root.find_child("Hud", true, false)
	if _hud == null or not _hud._task_box.visible or _hud._task_note == null or not _hud._task_note.visible:
		return 0.0
	return (_hud._task_note as Control).get_global_rect().end.y + 4.0


func show_catch(info: Dictionary) -> void:
	if info.get("short", false):
		_short.begin(info)
	else:
		_card.begin(info)


func close() -> void:
	_card.leave()
	_short.leave()


func is_open() -> bool:
	return _card.visible and not _card.leaving or _short.visible and _short.gone < 0.0


## True when everything on the card has been counted and stamped.
func is_done() -> bool:
	return not _card.visible or _card.time > (2.3 if _card.risen else 1.7)


func word(text: String, at: Vector2) -> void:
	_word.begin(text, at)


func hide_all() -> void:
	_card.visible = false
	_short.visible = false
	_word.visible = false


# ------------------------------------------------------------ the card

class Card extends Control:
	var owner_: Node
	var info := {}
	var time := 0.0
	var leaving := false
	## She has a new rank.
	var risen := false
	var _gone := 0.0
	var _number: Label
	var _name: Label
	var _line: Label
	var _rank: Label
	var _gift: Label
	var _icon: Control
	var _stamp: Stamp
	var _crown: Crown
	var _note: Note
	var _gifts: Array[Control] = []
	var _said := {}
	var _ticks := 0
	var _shake := 0.0
	var _top := 100.0
	var _thing := false
	var _earned := {}
	var _base := FISH_HIGH
	var _ranked := 0.0    # when the strip of the rank begins to fill

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(WIDE, FISH_HIGH)
		theme = Style.theme()
		_name = Style.words("", Style.NAMES + 4, true)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.size = Vector2(WIDE - 28.0, 50.0)
		add_child(_name)
		_number = Style.words("", 58, true)
		_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_number)
		_line = Style.words("", Style.BODY)
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_line.position = Vector2(26.0, 66.0)
		_line.size = Vector2(WIDE - 52.0, 40.0)
		add_child(_line)
		_rank = Style.words("", Style.SMALL + 2, true)
		_rank.add_theme_color_override("font_color", Style.INK_SOFT)
		add_child(_rank)
		_gift = Style.words("", Style.SMALL + 4, true)
		_gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gift.size = Vector2(WIDE - 40.0, 34.0)
		add_child(_gift)
		_icon = Icon.new("fish", 132)
		add_child(_icon)
		_crown = Crown.new()
		_crown.visible = false
		add_child(_crown)
		_stamp = Stamp.new()
		_stamp.visible = false
		add_child(_stamp)
		_note = Note.new()
		_note.visible = false
		add_child(_note)

	func begin(what: Dictionary) -> void:
		info = what
		time = 0.0
		leaving = false
		_said = {}
		_ticks = 0
		_shake = 0.0
		_thing = info.get("find", false)
		_earned = info.get("earned", {}) if Fisher.open() else {}
		risen = _earned.get("rank_up", false)
		_base = THING_HIGH if _thing else FISH_HIGH
		_ranked = 1.0 if not info.get("first", false) and not info.get("record", false) else 1.3
		_name.text = info["name"]
		_name.position = Vector2(14.0, 14.0 if _thing else 169.0)
		var letters := Style.NAMES + 4
		while letters > 24 and Style.font_names().get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > WIDE - 44.0:
			letters -= 2
		_name.add_theme_font_size_override("font_size", letters)
		_line.visible = _thing
		_line.text = info.get("line", "")
		_number.position = Vector2(14.0, 277.0) if not _thing else Vector2(132.0, 158.0)
		_number.size = Vector2(WIDE - 28.0 if not _thing else 130.0, 72.0)
		_number.pivot_offset = _number.size * 0.5
		_number.text = ""
		_pictures()
		_stamp.visible = false
		_crown.visible = false
		_note.visible = false
		_rank.visible = not _earned.is_empty()
		_rank.text = Fisher.rank_name(int(_earned.get("rank", 0)) - (1 if risen else 0)) if not _earned.is_empty() else ""
		_rank.position = Vector2(34.0, _base - 9.0)
		_rank.modulate.a = 1.0
		# The ruler reaches to the longest there is of this kind, or a round number past it.
		_top = maxf(float(info.get("most", 0.0)), float(info["cm"]))
		_top = maxf(10.0, ceilf(_top / 10.0) * 10.0)
		size = Vector2(WIDE, _high())
		visible = true
		queue_redraw()
		_place()

	## The picture of the fish, or of what was in the thing; and those of the gifts.
	func _pictures() -> void:
		_icon.queue_free()
		var what: String = info["id"]
		# A slim fish is a wide picture: it may be bigger, for its paper is empty above and below.
		var side := clampf(126.0 / clampf(float(info.get("slim", 1.0)) * 1.12, 0.3, 0.95), 134.0, 244.0)
		var at := Rect2(WIDE * 0.5 - side * 0.5, 91.0 - side * 0.5, side, side)
		if _thing:
			what = String(info.get("item", ""))
			at = Rect2(WIDE * 0.5 - 56.0, 138.0, 112.0, 112.0)
			if what == "":
				what = "coin"
				at = Rect2(48.0, 150.0, 88.0, 88.0)
		_icon = Icon.new(what, at.size.x)
		_icon.position = at.position
		_icon.size = at.size
		_icon.pivot_offset = at.size * 0.5
		_icon.visible = not _thing or what != "coin" or int(info.get("coins", 0)) > 0
		if info.get("golden", false):
			_icon.modulate = Color(1.12, 0.98, 0.62)
		add_child(_icon)
		move_child(_icon, 0)
		for one in _gifts:
			one.queue_free()
		_gifts.clear()
		var gifts: Array = info.get("gifts", [])
		for k in mini(gifts.size(), 4):
			var gift := Icon.new(gifts[k], 76)
			gift.size = Vector2(76.0, 76.0)
			gift.pivot_offset = Vector2(38.0, 38.0)
			gift.position = Vector2(WIDE * 0.5 + (k - (mini(gifts.size(), 4) - 1) * 0.5) * 88.0 - 38.0, 0.0)
			gift.scale = Vector2.ZERO
			add_child(gift)
			_gifts.append(gift)
		_gift.text = Items.ITEMS[gifts[0]]["name"] if gifts.size() == 1 else ""
		_gift.modulate.a = 0.0

	## How high the card is just now: it grows when there is a new rank.
	func _high() -> float:
		var high := _base + (RANK_HIGH if not _earned.is_empty() else 0.0)
		var opens := smoothstep(0.0, 1.0, clampf((time - _ranked - 0.45) / 0.22, 0.0, 1.0))
		if risen:
			high += (RIBBON_HIGH - RANK_HIGH + 12.0) * opens
		if not _gifts.is_empty():
			high += GIFTS_HIGH * opens
		return high

	func leave() -> void:
		if visible and not leaving:
			leaving = true
			_gone = 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		time += delta
		if leaving:
			_gone += delta / 0.2
			if _gone >= 1.0:
				visible = false
				return
		_shake = move_toward(_shake, 0.0, delta * 5.0)
		size.y = _high()
		_place()
		var part := _grown()
		var goal: float = info["cm"] if not _thing else float(info.get("coins", 0))
		var shown := int(roundf(goal * part))
		if not _thing:
			_number.text = "%d cm" % shown
		else:
			_number.text = "+%d" % shown if goal > 0.0 else ""
		var step := int(shown * 14.0 / maxf(goal, 14.0))
		if step != _ticks and part < 1.0:
			_ticks = step
			_tell("tick", 0.8 + part * 0.7)
		if part >= 1.0 and _once("counted"):
			_tell("counted" if not _thing or goal <= 0.0 else "coins", 1.0)
			_number.scale = Vector2.ONE * 1.28
		_number.scale = _number.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
		_icon.scale = Vector2.ONE * (1.0 + 0.03 * sin(time * 3.0))
		_icon.rotation = sin(time * 2.2) * 0.035
		if info.get("record", false) and time > 0.98:
			if _once("crown"):
				_crown.visible = true
				_tell("crown", 1.0)
			_crown.time = time - 0.98
			_crown.position = Vector2(WIDE * 0.5 + _number_wide() * 0.5 + 9.0, 291.0)
		if info.get("first", false) and time > 0.72:
			if not _stamp.visible:
				_stamp.visible = true
			_stamp.time = time - 0.72
			_stamp.position = Vector2(WIDE - 84.0, 44.0) if not _thing else Vector2(WIDE - 58.0, 240.0)
			if _stamp.time > Stamp.FALL and _once("stamp"):
				_shake = 1.0
				_tell("stamp", 1.0)
		if int(info.get("ordered", -1)) >= 0 and time > 1.15:
			if not _note.visible:
				_note.begin(Fisher.GIVERS[int(Fisher.orders()[int(info["ordered"])]["who"])])
				_tell("tick", 0.7)
			_note.time = time - 1.15
		_live_rank(delta)
		queue_redraw()

	## The strip of her rank fills; when it is full the ribbon unrolls and the gifts jump out.
	func _live_rank(_delta: float) -> void:
		if _earned.is_empty() and _gifts.is_empty():
			return
		var since := time - _ranked
		if since > 0.0 and since < 0.42 and int(since / 0.07) != int(_said.get("steps", -1)) and int(_earned.get("got", 0)) > 0:
			_said["steps"] = int(since / 0.07)
			_tell("tick", 1.3 + since * 1.2)
		if risen and since > 0.45:
			_rank.modulate.a = 0.0
			if _once("rank"):
				_tell("rank", 1.0)
				_shake = 0.6
		var from := _base + (RIBBON_HIGH + 16.0 if risen else (RANK_HIGH if not _earned.is_empty() else 0.0) - 4.0)
		for k in _gifts.size():
			var t := clampf((since - 0.62 - 0.2 * k) / 0.34, 0.0, 1.0)
			if t > 0.0 and _once("gift %d" % k):
				_tell("gift", 1.0 + 0.12 * k)
			_gifts[k].position.y = from + sin(time * 3.0 + k) * 2.0
			_gifts[k].scale = Vector2.ONE * (1.0 - pow(2.0, -8.0 * t) * cos(t * 9.0) if t > 0.0 else 0.0)
		_gift.position = Vector2(20.0, from + 72.0)
		_gift.modulate.a = clampf((since - 0.8) / 0.2, 0.0, 1.0)

	func _number_wide() -> float:
		return Style.font_names().get_string_size(_number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x

	func _grown() -> float:
		return 1.0 - pow(1.0 - clampf((time - 0.16) / 0.62, 0.0, 1.0), 2.2)

	## It swings in from the right, goes a little too far and settles.
	func _place() -> void:
		var screen := get_viewport_rect().size
		var t := clampf(time / 0.46, 0.0, 1.0)
		var in_ := 1.0 - pow(2.0, -9.0 * t) * cos(t * 7.5) if t < 1.0 else 1.0
		var out := _gone * _gone if leaving else 0.0
		var rest := Vector2(screen.x * 0.5 + 118.0, screen.y * 0.5 - size.y * 0.54)
		rest.y = maxf(rest.y, minf(owner_.under_the_note(), screen.y - size.y - 18.0))
		pivot_offset = size * 0.5
		position = rest + Vector2((1.0 - in_) * (screen.x - rest.x + 40.0) + out * 260.0, -out * 30.0 + sin(_shake * 26.0) * 5.0 * _shake)
		rotation = deg_to_rad(2.4) + (1.0 - in_) * 0.35 + out * 0.2
		modulate.a = 1.0 - out

	func _once(what: String) -> bool:
		if _said.has(what):
			return false
		_said[what] = true
		return true

	func _tell(what: String, pitch: float) -> void:
		if owner_.heard.is_valid():
			owner_.heard.call(what, pitch)

	func _draw() -> void:
		var item := get_canvas_item()
		var high := roundf(size.y / 6.0) * 6.0
		var edge := Ink.outline(Vector2(WIDE, high), 14.0, 11, 1.8)
		Ink.shadow(item, edge, Vector2(5.0, 9.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 16.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.8, Style.INK, 11)
		if _thing:
			_draw_thing(item)
		else:
			_draw_fish(item)
		if not _earned.is_empty():
			_draw_rank(item)

	func _draw_fish(item: RID) -> void:
		var rare := clampi(int(info.get("rare", 0)), 0, 3)
		var golden: bool = info.get("golden", false)
		# The picture stands on a painted band whose colour tells how rare the fish is.
		var band: Color = GOLD if golden else BANDS[rare]
		var field := Ink.outline(Vector2(WIDE - 34.0, 148.0), 10.0, 23, 2.4)
		Ink.cut_out(item, field, Vector2(17.0, 17.0), band.lightened(0.18), band, 20.0)
		if golden or rare >= 3:
			_rays(band, Rect2(17.0, 17.0, WIDE - 34.0, 148.0))
		else:
			_waves(band, 52.0, 3)
		# The ruler, and the strip of paint that grows along it.
		var left := 34.0
		var right := WIDE - 34.0
		var y := 251.0
		var part := _grown() * float(info["cm"]) / maxf(_top, 1.0)
		var reach := lerpf(left, right, clampf(part, 0.0, 1.0))
		if reach > left + 4.0:
			var strip := Ink.by_hand(PackedVector2Array([Vector2(left, y - 15.0), Vector2(reach, y - 15.0), Vector2(reach, y - 1.0), Vector2(left, y - 1.0)]), 0.8, 5)
			draw_colored_polygon(strip, Style.CHOSEN if not golden else Pal.GOLD)
		Ink.stroke(item, PackedVector2Array([Vector2(left - 6.0, y), Vector2(right + 6.0, y)]), 3.0)
		var marks := int(_top / 10.0)
		var each := 1 if marks <= 14 else (2 if marks <= 30 else 5)
		for k in range(0, marks + 1, each):
			var x := lerpf(left, right, float(k) / marks)
			var long := 11.0 if k % (each * 5) == 0 else 6.0
			draw_line(Vector2(x, y), Vector2(x, y + long), Style.INK, 2.0, true)
		# Where the longest one until now ended.
		var before := float(info.get("before", 0.0))
		if before > 0.0 and before <= _top:
			var x := lerpf(left, right, before / _top)
			draw_line(Vector2(x, y - 20.0), Vector2(x, y), Style.INK, 2.0, true)
			var flag := PackedVector2Array([Vector2(x, y - 21.0), Vector2(x + 13.0, y - 16.5), Vector2(x, y - 12.0)])
			draw_colored_polygon(flag, GOLD)
			Ink.ink(item, flag, Vector2.ZERO, 1.6)

	## What was in it, on a painted band.
	func _draw_thing(item: RID) -> void:
		var lucky := float(info.get("luck", 0.0)) > 0.0
		var band: Color = GOLD if lucky or info.get("item", "") != "" else BANDS[0]
		var field := Ink.outline(Vector2(WIDE - 34.0, 118.0), 10.0, 24, 2.4)
		Ink.cut_out(item, field, Vector2(17.0, 134.0), band.lightened(0.18), band, 18.0)
		if band == GOLD:
			_rays(band, Rect2(17.0, 134.0, WIDE - 34.0, 118.0))
		else:
			_waves(band, 160.0, 2)
		if lucky:
			# As many stars as there will be round her float.
			for k in 5:
				var t := clampf((time - 0.5 - 0.14 * k) / 0.3, 0.0, 1.0)
				if t > 0.0:
					if _once("star %d" % k):
						_tell("luck", [1.0, 1.122, 1.26, 1.498, 1.682][k])
					_star(item, Vector2(WIDE * 0.5 + (k - 2) * 60.0, 193.0 - 8.0 * cos((k - 2) * 0.8)), 25.0 * (1.0 - pow(2.0, -8.0 * t) * cos(t * 9.0)), sin(time * 2.0 + k) * 0.12)

	func _star(item: RID, at: Vector2, big: float, turned: float) -> void:
		var star := PackedVector2Array()
		for k in 10:
			star.append(at + Vector2.from_angle(turned - PI * 0.5 + k * PI / 5.0) * big * (1.0 if k % 2 == 0 else 0.46))
		draw_colored_polygon(star, Color("ffd84a"))
		Ink.ink(item, star, Vector2.ZERO, 2.4)

	func _draw_rank(item: RID) -> void:
		var since := time - _ranked
		var y := _base
		var left := 34.0
		var right := WIDE - 34.0
		if risen and since > 0.45:
			# The ribbon with her new name rolls open over the edges of the card.
			var t := clampf((since - 0.45) / 0.3, 0.0, 1.0)
			var open := 1.0 - pow(2.0, -8.0 * t) * cos(t * 7.0)
			var half := (WIDE * 0.5 + 14.0) * maxf(open, 0.05)
			var middle := WIDE * 0.5
			var top := y - 4.0
			for side: float in [-1.0, 1.0]:
				var x := middle + (half - 8.0) * side
				var tail := Ink.by_hand(PackedVector2Array([Vector2(x - 20.0 * side, top + 12.0), Vector2(x + 26.0 * side, top + 12.0), Vector2(x + 14.0 * side, top + 34.0), Vector2(x + 26.0 * side, top + 58.0), Vector2(x - 20.0 * side, top + 58.0)]), 0.8, 13)
				draw_colored_polygon(tail, Style.CHOSEN_SIDE)
				Ink.ink(item, tail, Vector2.ZERO, 2.2)
			var ribbon := Ink.by_hand(PackedVector2Array([Vector2(middle - half, top), Vector2(middle + half, top), Vector2(middle + half, top + 48.0), Vector2(middle - half, top + 48.0)]), 1.2, 12)
			draw_colored_polygon(ribbon, Style.CHOSEN)
			Ink.ink(item, ribbon, Vector2.ZERO, 2.6)
			if open > 0.7:
				var name_: String = _earned["name"]
				var letters := 36
				var wide := Style.font_names().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
				draw_string(Style.font_names(), Vector2(middle - wide * 0.5, top + 36.0), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Style.PAGE)
			return
		var to: float = 1.0 if risen else float(_earned["to"])
		var part := lerpf(float(_earned["from"]), to, smoothstep(0.0, 1.0, clampf(since / 0.42, 0.0, 1.0)))
		var trough := Ink.by_hand(PackedVector2Array([Vector2(left, y + 26.0), Vector2(right, y + 26.0), Vector2(right, y + 40.0), Vector2(left, y + 40.0)]), 0.9, 15)
		draw_colored_polygon(trough, Style.PAPER_DEEP)
		if part > 0.015:
			draw_colored_polygon(Ink.by_hand(PackedVector2Array([Vector2(left, y + 26.0), Vector2(lerpf(left, right, part), y + 26.0), Vector2(lerpf(left, right, part), y + 40.0), Vector2(left, y + 40.0)]), 0.6, 15), GOLD)
		Ink.ink(item, trough, Vector2.ZERO, 2.2)

	func _waves(band: Color, from: float, rows: int) -> void:
		for r in rows:
			var line := PackedVector2Array()
			for k in 9:
				line.append(Vector2(44.0 + r * 12.0 + k * 34.0, from + r * 40.0 + (4.0 if k % 2 == 0 else -4.0)))
			draw_polyline(line, Color(band.lightened(0.42), 0.8), 3.0, true)

	func _rays(band: Color, field: Rect2) -> void:
		var middle := field.get_center()
		var turn := time * 0.35
		for k in 14:
			var a := turn + k * TAU / 14.0
			var wide := TAU / 14.0 * 0.26
			var points := PackedVector2Array([middle])
			for off: float in [-wide, wide]:
				var way := Vector2.from_angle(a + off)
				# As far as the edge of the field.
				var far := minf((field.size.x * 0.5 - 16.0) / maxf(absf(way.x), 0.001), (field.size.y * 0.5 - 8.0) / maxf(absf(way.y), 0.001))
				points.append(middle + way * far)
			draw_colored_polygon(points, Color(band.lightened(0.55), 0.7))


# ------------------------------------------------------------ a short one, for a contest

## A slip of paper: the fish and its centimetres. It flies to where they are counted.
class Short extends Control:
	const BIG := Vector2(286.0, 104.0)
	var owner_: Node
	var info := {}
	var time := 0.0
	var gone := -1.0
	var _name: Label
	var _number: Label
	var _icon: Control
	var _stamp: Stamp
	var _from := Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		theme = Style.theme()
		size = BIG
		pivot_offset = BIG * 0.5
		_name = Style.words("", Style.BODY, true)
		_name.position = Vector2(124.0, 12.0)
		add_child(_name)
		_number = Style.words("", 46, true)
		_number.position = Vector2(124.0, 38.0)
		_number.size = Vector2(150.0, 58.0)
		add_child(_number)
		_icon = Icon.new("fish", 92)
		add_child(_icon)
		_stamp = Stamp.new()
		_stamp.visible = false
		add_child(_stamp)

	func begin(what: Dictionary) -> void:
		info = what
		time = 0.0
		gone = -1.0
		_name.text = info["name"]
		_number.text = "%d cm" % int(roundf(float(info["cm"])))
		_icon.queue_free()
		_icon = Icon.new(info["id"], 92)
		_icon.size = Vector2(92.0, 92.0)
		_icon.position = Vector2(18.0, 6.0)
		if info.get("golden", false):
			_icon.modulate = Color(1.12, 0.98, 0.62)
		add_child(_icon)
		_stamp.visible = false
		visible = true
		_place()

	func leave() -> void:
		if visible and gone < 0.0:
			gone = 0.0
			_from = position

	func _process(delta: float) -> void:
		if not visible:
			return
		time += delta
		if gone >= 0.0:
			gone += delta / 0.34
			if gone >= 1.0:
				visible = false
				return
		if info.get("first", false) and time > 0.3:
			_stamp.visible = true
			_stamp.time = time - 0.3
			_stamp.position = Vector2(BIG.x - 22.0, 8.0)
			_stamp.scale *= 0.8
		_place()

	func _place() -> void:
		var screen := get_viewport_rect().size
		var t := clampf(time / 0.3, 0.0, 1.0)
		var in_ := 1.0 - pow(2.0, -8.0 * t) * cos(t * 7.5) if t < 1.0 else 1.0
		if gone < 0.0:
			position = Vector2(screen.x * 0.5 + 96.0, screen.y * 0.5 - 118.0)
			scale = Vector2.ONE * maxf(in_, 0.01)
			rotation = deg_to_rad(2.2)
			modulate.a = 1.0
			return
		var to: Vector2 = owner_.goes_to if owner_.goes_to != Vector2.ZERO else _from + BIG * 0.5 + Vector2(200.0, -30.0)
		var k := gone * gone * (3.0 - 2.0 * gone)
		position = _from.lerp(to - BIG * 0.5, k) - Vector2(0.0, sin(k * PI) * 50.0)
		scale = Vector2.ONE * lerpf(1.0, 0.24, k)
		rotation = deg_to_rad(2.2) - 0.3 * sin(k * PI)
		modulate.a = 1.0 - smoothstep(0.86, 1.0, gone)

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(BIG, 12.0, 91, 1.8)
		Ink.shadow(item, edge, Vector2(4.0, 7.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 14.0)
		var field := Ink.outline(Vector2(104.0, 84.0), 9.0, 92, 1.8)
		var band: Color = GOLD if info.get("golden", false) else BANDS[clampi(int(info.get("rare", 0)), 0, 3)]
		Ink.cut_out(item, field, Vector2(10.0, 10.0), band.lightened(0.18), band, 12.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.6, Style.INK, 91)


# ------------------------------------------------------------ what falls on it

## "UUSI!" in a red ring, pressed on the card like a stamp.
class Stamp extends Control:
	const FALL := 0.13
	var time := 0.0
	var text := "UUSI!"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if visible:
			var t := clampf(time / FALL, 0.0, 1.0)
			scale = Vector2.ONE * lerpf(2.6, 1.0, t * t)
			modulate.a = t
			rotation = deg_to_rad(12.0)

	func _draw() -> void:
		var item := get_canvas_item()
		var font := Style.font_names()
		var big := 40
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var half := Vector2(wide * 0.5 + 20.0, 30.0)
		var edge := Ink.outline(half * 2.0, 12.0, 31, 2.0)
		Ink.cut_out(item, edge, -half, Style.CHOSEN, Style.CHOSEN_SIDE, 9.0)
		Ink.ink(item, Ink.outline(half * 2.0 - Vector2(12.0, 12.0), 9.0, 32, 1.4), -half + Vector2(6.0, 6.0), 2.4, Style.PAGE, 32)
		draw_string(font, Vector2(-wide * 0.5, 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Style.PAGE)


## The note of a cat that has ordered just such a fish, pinned to the corner of the card.
class Note extends Control:
	var time := 0.0
	var _who := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func begin(who: Dictionary) -> void:
		_who = who
		position = Vector2(20.0, 14.0)
		visible = true

	func _process(_delta: float) -> void:
		if visible:
			var t := clampf(time / 0.3, 0.0, 1.0)
			rotation = deg_to_rad(-9.0) + (1.0 - t) * -0.5 + sin(time * 13.0) * 0.12 * exp(-time * 4.0)
			modulate.a = minf(1.0, t * 3.0)
			queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(Vector2(92.0, 96.0), 5.0, 27, 1.8)
		Ink.shadow(item, edge, Vector2(-43.0, -5.0))
		Ink.cut_out(item, edge, Vector2(-46.0, -10.0), Style.PAGE, Style.PAPER, 10.0)
		Ink.ink(item, edge, Vector2(-46.0, -10.0), 2.2, Style.INK, 27)
		Face.draw(self, Vector2(0.0, 44.0), 31.0, _who, "glad")
		draw_circle(Vector2(0.0, -3.0), 8.0, Style.CHOSEN, true, -1.0, true)
		draw_circle(Vector2(-2.0, -5.0), 2.6, Color("f7a0a0"), true, -1.0, true)


## A little golden crown that drops on the number and wobbles.
class Crown extends Control:
	var time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var t := clampf(time / 0.24, 0.0, 1.0)
		var after := maxf(0.0, time - 0.24)
		var high := (1.0 - t * t) * -120.0 - absf(sin(after * 13.0)) * 12.0 * exp(-after * 5.0)
		var tilt := deg_to_rad(16.0) + sin(after * 15.0) * 0.22 * exp(-after * 4.0)
		draw_set_transform(Vector2(0.0, high), tilt, Vector2.ONE * 1.25)
		var item := get_canvas_item()
		var edge := Ink.by_hand(PackedVector2Array([Vector2(-21.0, 12.0), Vector2(-25.0, -13.0), Vector2(-11.0, -2.0), Vector2(0.0, -20.0), Vector2(11.0, -2.0), Vector2(25.0, -13.0), Vector2(21.0, 12.0)]), 0.7, 8)
		draw_colored_polygon(edge, GOLD)
		draw_colored_polygon(PackedVector2Array([Vector2(-21.0, 12.0), Vector2(-22.0, 5.0), Vector2(22.0, 5.0), Vector2(21.0, 12.0)]), GOLD.darkened(0.16))
		for x: float in [-25.0, 0.0, 25.0]:
			draw_circle(Vector2(x, -22.0 if x == 0.0 else -15.0), 4.2, Style.CHOSEN, true, -1.0, true)
		Ink.ink(item, edge, Vector2.ZERO, 2.4)


# ------------------------------------------------------------ a word

## A word that jumps up at a place on the screen, with a star before it, and goes.
class Word extends Control:
	const STAYS := 0.95
	var text := ""
	var _time := 0.0
	var _at := Vector2.ZERO
	var _wide := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func begin(what: String, at: Vector2) -> void:
		text = what
		_time = 0.0
		_wide = Style.font_names().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		var screen := get_viewport_rect().size
		_at = Vector2(clampf(at.x, _wide * 0.5 + 70.0, screen.x - _wide * 0.5 - 60.0), clampf(at.y, 90.0, screen.y - 220.0))
		visible = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		if _time > STAYS:
			visible = false
			return
		var t := clampf(_time / 0.22, 0.0, 1.0)
		scale = Vector2.ONE * (1.0 - pow(2.0, -8.0 * t) * cos(t * 8.0) if t < 1.0 else 1.0)
		modulate.a = 1.0 - smoothstep(STAYS - 0.22, STAYS, _time)
		position = _at - Vector2(0.0, 26.0 * (1.0 - pow(1.0 - _time / STAYS, 2.0)))
		rotation = deg_to_rad(-3.0)
		queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var half := Vector2(_wide * 0.5 + 46.0, 34.0)
		var edge := Ink.outline(half * 2.0, 10.0, 41, 1.6)
		Ink.shadow(item, edge, -half + Vector2(3.0, 5.0))
		Ink.cut_out(item, edge, -half, Style.PAPER, Style.PAPER_DEEP, 12.0)
		Ink.ink(item, edge, -half, 2.4, Style.INK, 41)
		var star := PackedVector2Array()
		var turn := _time * 2.4
		for k in 10:
			star.append(Vector2(-half.x + 34.0, -1.0) + Vector2.from_angle(turn - PI * 0.5 + k * PI / 5.0) * (19.0 if k % 2 == 0 else 8.6))
		draw_colored_polygon(star, GOLD)
		Ink.ink(item, star, Vector2.ZERO, 2.2)
		draw_string(Style.font_names(), Vector2(-_wide * 0.5 + 20.0, 15.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Style.INK)
