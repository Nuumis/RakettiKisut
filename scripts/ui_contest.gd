extends CanvasLayer
## (kalastus) What the screen shows while the fishing contest at the lake is on
## (fishing_contest.gd): a little clock and three tags of paper along the top, each with a
## face and its centimetres. The tags change places as the order does, and who is in the
## lead wears the crown. Before it 3, 2, 1; after it a card with the places and her prize.
##
##     strip.begin([{"name": "Sinä"}, {"name": "Sintti", "face": {...}}, ...])   (she is the first)
##     strip.time(100.0, 120.0)        seconds left, of so many
##     strip.score(1, 34)              what number 1 has now
##     strip.call_out("3")             a word in the middle of the screen
##     strip.results({"place": 1, "rows": [{"who": 0, "cm": 142}, ...], "coins": 25, "item": "cup_fishing", "best": true})
##     strip.close()

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Items := preload("res://scripts/items.gd")
const Face := preload("res://scripts/ui_cat_face.gd")
const Catch := preload("res://scripts/ui_catch.gd")
const Portrait := preload("res://scripts/portrait.gd")

const TAG := Vector2(172.0, 66.0)
const GAP := 14.0
const CLOCK := 40.0
const TOP := 30.0
const GOLD := Color("f6cf5c")
const DISCS := [Color("f6cf5c"), Color("d5dadc"), Color("d99a62")]

## Asked for sounds, like the card of a fish: called with a name and a pitch.
var heard := Callable()

var _people: Array = []
var _strip: Strip
var _word: Word
var _result: Result


func _ready() -> void:
	layer = 8
	_strip = Strip.new()
	_strip.owner_ = self
	_strip.visible = false
	add_child(_strip)
	_word = Word.new()
	_word.visible = false
	add_child(_word)
	_result = Result.new()
	_result.owner_ = self
	_result.visible = false
	add_child(_result)


func begin(people: Array) -> void:
	_people = people
	_strip.begin(people)


func time(left: float, whole: float) -> void:
	_strip.left = left
	_strip.whole = whole


func score(who: int, cm: int) -> void:
	_strip.score(who, cm)


## Where the tag of `who` is on the screen: her fish flies there.
func place_of(who: int) -> Vector2:
	return _strip.place_of(who)


func call_out(text: String) -> void:
	_word.begin(text)


func results(info: Dictionary) -> void:
	_strip.leave()
	_result.begin(info, _people)


func close() -> void:
	_strip.leave()
	_result.leave()
	_word.visible = false


func tell(what: String, pitch := 1.0) -> void:
	if heard.is_valid():
		heard.call(what, pitch)


## Her own face, or a cat's.
static func face_of(one: Dictionary, wide: float) -> Control:
	if one.has("face"):
		return Face.Picture.new(one["face"], wide)
	var head := Head.new({"wearing": Game.wearing.duplicate(), "rod": "", "held": ""})
	head.size = Vector2(wide, wide)
	return head


## Her head, as she is now.
class Head extends Portrait:
	func _ready() -> void:
		super()
		for one in _view.get_children():
			if one is WorldEnvironment:
				(one as WorldEnvironment).environment.background_color = Color("a9d6c4")

	func _fit() -> void:
		super()
		if size.x < 1.0:
			return
		var hat: bool = _look["wearing"].has("head")
		_camera.position.y = 1.02 + (0.05 if hat else 0.0)
		_camera.fov = rad_to_deg(2.0 * atan((0.68 if hat else 0.58) * 0.5 / AWAY))


# ------------------------------------------------------------ the strip

class Strip extends Control:
	var owner_: Node
	var left := 120.0
	var whole := 120.0
	var _now := 0.0
	var _gone := -1.0
	var _tags: Array[Dictionary] = []
	var _lead := -1
	var _crown: Catch.Crown
	var _seconds: Label
	var _told := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		theme = Style.theme()
		_seconds = Style.words("", 36, true)
		_seconds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_seconds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_seconds)

	func begin(people: Array) -> void:
		for one in _tags:
			(one["tag"] as Node).queue_free()
		_tags.clear()
		_lead = -1
		_told = -1
		_now = 0.0
		_gone = -1.0
		visible = true
		for k in people.size():
			var tag := Tag.new(people[k], k)
			add_child(tag)
			_tags.append({"tag": tag, "place": k, "x": _x_of(k), "cm": 0, "shown": 0.0, "bump": 0.0})
		if _crown != null:
			_crown.queue_free()
		_crown = Catch.Crown.new()
		_crown.visible = false
		add_child(_crown)

	func leave() -> void:
		if visible and _gone < 0.0:
			_gone = 0.0

	func score(who: int, cm: int) -> void:
		var one := _tags[who]
		if cm == int(one["cm"]):
			return
		one["cm"] = cm
		one["bump"] = 1.0
		# Who is where now: the most to the left. (She stays ahead of those who have as much as she has.)
		var order := range(_tags.size())
		order.sort_custom(func(a: int, b: int) -> bool:
			return int(_tags[a]["cm"]) > int(_tags[b]["cm"]) if int(_tags[a]["cm"]) != int(_tags[b]["cm"]) else (a == 0 or (b != 0 and int(_tags[a]["place"]) < int(_tags[b]["place"]))))
		for place in order.size():
			_tags[order[place]]["place"] = place
		if int(order[0]) != _lead:
			var had := _lead
			_lead = order[0]
			_crown.visible = true
			_crown.time = 0.0
			if _lead == 0 and had >= 0:
				owner_.tell("lead")

	func place_of(who: int) -> Vector2:
		var screen := get_viewport_rect().size
		return Vector2(screen.x * 0.5 + _x_of(int(_tags[who]["place"])) + 34.0, TOP + 34.0) if who < _tags.size() else screen * 0.5

	## Where the left edge of the tag in this place is, from the middle of the screen.
	func _x_of(place: int) -> float:
		var all := CLOCK * 2.0 + GAP + 3.0 * TAG.x + 2.0 * GAP
		return -all * 0.5 + CLOCK * 2.0 + GAP + place * (TAG.x + GAP)

	func _process(delta: float) -> void:
		if not visible:
			return
		_now += delta
		var middle := get_viewport_rect().size.x * 0.5
		var t := clampf(_now / 0.5, 0.0, 1.0)
		var high := -120.0 * pow(2.0, -8.0 * t) * cos(t * 7.0) if t < 1.0 else 0.0
		if _gone >= 0.0:
			_gone += delta / 0.25
			high = -130.0 * _gone * _gone
			if _gone >= 1.0:
				visible = false
				return
		position = Vector2(middle, TOP + high)
		for k in _tags.size():
			var one := _tags[k]
			var tag: Tag = one["tag"]
			one["x"] = lerpf(one["x"], _x_of(one["place"]), 1.0 - exp(-7.0 * delta))
			one["shown"] = move_toward(one["shown"], float(one["cm"]), delta * maxf(30.0, absf(float(one["cm"]) - float(one["shown"])) * 6.0))
			one["bump"] = maxf(0.0, float(one["bump"]) - delta * 2.4)
			var b: float = one["bump"]
			# The one that goes ahead passes over the others.
			var moving := absf(float(one["x"]) - _x_of(one["place"])) / TAG.x
			tag.position = Vector2(one["x"], -9.0 * sin(minf(moving, 1.0) * PI) - 7.0 * sin(b * PI) + (0.0 if int(one["place"]) > 0 or _lead < 0 else -2.0))
			tag.rotation = 0.05 * sin(b * 16.0) * b
			tag.z_index = 2 if b > 0.0 else (1 if int(one["place"]) == 0 else 0)
			tag.show_number(int(roundf(one["shown"])))
			if k == _lead:
				_crown.time += delta
				_crown.position = tag.position + Vector2(33.0, -1.0)
				_crown.scale = Vector2.ONE * 0.86
				_crown.z_index = 3
		var seconds := ceili(left)
		var last := seconds <= 10 and left > 0.0
		_seconds.text = str(seconds) if last else ""
		_seconds.position = Vector2(_x_of(0) - GAP - CLOCK * 2.0, -4.0)
		_seconds.size = Vector2(CLOCK, CLOCK) * 2.0
		if last and seconds != _told:
			_told = seconds
			owner_.tell("second", 1.0 if seconds > 3 else 1.26)
		queue_redraw()

	func _draw() -> void:
		# The clock: a paper face; what is left of the time is a piece of red paint.
		var item := get_canvas_item()
		var at := Vector2(_x_of(0) - GAP - CLOCK, CLOCK - 4.0)
		var seconds := ceilf(left) - left
		var beat := 1.0 + (0.1 * exp(-seconds * 7.0) if left <= 10.0 and left > 0.0 else 0.0)
		var face := Ink.egg(at, Vector2.ONE * CLOCK * beat, 30)
		Ink.shadow(item, face, Vector2(3.0, 5.0))
		draw_colored_polygon(face, Style.PAPER)
		var part := clampf(left / maxf(whole, 0.01), 0.0, 1.0)
		if part > 0.004:
			var pie := PackedVector2Array([at])
			var many := maxi(2, ceili(part * 30.0))
			for k in many + 1:
				pie.append(at + Vector2.from_angle(-PI * 0.5 - TAU * part * float(k) / many) * CLOCK * 0.78 * beat)
			draw_colored_polygon(pie, Color(Style.CHOSEN, 0.32) if left <= 10.0 else Color("f2a08c"))
		for k in 4:
			var way := Vector2.from_angle(k * PI * 0.5)
			draw_line(at + way * CLOCK * 0.84 * beat, at + way * CLOCK * 0.95 * beat, Style.INK, 2.4, true)
		if left > 10.0:
			var hand := Vector2.from_angle(-PI * 0.5 - TAU * part)
			draw_line(at, at + hand * CLOCK * 0.7, Style.INK, 3.2, true)
			draw_circle(at, 4.0, Style.INK, true, -1.0, true)
		Ink.ink(item, face, Vector2.ZERO, 3.0, Style.INK, 21)


## One of them: a face and a number.
class Tag extends Control:
	var _number: Label
	var _cm: Label
	var _shown := -1
	var _k := 0

	func _init(one: Dictionary, k: int) -> void:
		_k = k
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = TAG
		pivot_offset = TAG * 0.5
		var face: Control = load("res://scripts/ui_contest.gd").face_of(one, 56.0)
		face.position = Vector2(6.0, 4.0)
		add_child(face)
		_number = Style.words("0", 36, true)
		_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_number.position = Vector2(60.0, 6.0)
		_number.size = Vector2(72.0, 50.0)
		add_child(_number)
		_cm = Style.words("cm", Style.SMALL)
		_cm.position = Vector2(135.0, 25.0)
		add_child(_cm)

	func show_number(cm: int) -> void:
		if cm != _shown:
			_shown = cm
			_number.text = str(cm)

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(TAG, 13.0, 51 + _k, 1.6)
		Ink.shadow(item, edge, Vector2(3.0, 6.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAGE if _k == 0 else Style.PAPER, Style.PAPER_DEEP, 12.0)
		# (Hers has the red edge: that one is she.)
		Ink.ink(item, edge, Vector2.ZERO, 3.4 if _k == 0 else 2.4, Style.CHOSEN if _k == 0 else Style.INK, 51 + _k)


# ------------------------------------------------------------ a word in the middle

## 3, 2, 1 ... a word on a big round piece of paper: it jumps up and goes.
class Word extends Control:
	const STAYS := 0.86
	var text := ""
	var _time := 0.0
	var _wide := 0.0
	var _letters := 110

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func begin(what: String) -> void:
		text = what
		_time = 0.0
		_letters = 118 if text.length() < 3 else 66
		_wide = Style.font_names().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters).x
		visible = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		if _time > STAYS:
			visible = false
			return
		var t := clampf(_time / 0.3, 0.0, 1.0)
		scale = Vector2.ONE * ((1.0 - pow(2.0, -9.0 * t) * cos(t * 9.0)) if t < 1.0 else 1.0)
		modulate.a = 1.0 - smoothstep(STAYS - 0.18, STAYS, _time)
		position = get_viewport_rect().size * Vector2(0.5, 0.4)
		rotation = deg_to_rad(-3.0)

	func _draw() -> void:
		var item := get_canvas_item()
		var edge: PackedVector2Array
		var at := Vector2.ZERO
		if text.length() < 3:
			edge = Ink.egg(Vector2.ZERO, Vector2(84.0, 84.0), 40)
		else:
			var half := Vector2(_wide * 0.5 + 44.0, 52.0)
			edge = Ink.outline(half * 2.0, 20.0, 61, 2.0)
			at = -half
		Ink.shadow(item, edge, at + Vector2(4.0, 8.0))
		Ink.cut_out(item, edge, at, Style.CHOSEN, Style.CHOSEN_SIDE, 14.0)
		Ink.ink(item, edge, at, 3.6, Style.INK, 61)
		draw_string(Style.font_names(), Vector2(-_wide * 0.5, _letters * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters, Style.PAGE)


# ------------------------------------------------------------ the places and the prize

class Result extends Control:
	const WIDE := 396.0
	const ROW := 70.0
	const HEAD := 84.0
	const PRIZE := 104.0
	const WORDS := ["Voitit kisan!", "Hienosti kalastettu!", "Olipa hauska kisa!"]
	var owner_: Node
	var info := {}
	var time := 0.0
	var _gone := -1.0
	var _made: Array[Control] = []
	var _rows: Array[Control] = []
	var _coins: Label
	var _coin: Control
	var _cup: Control
	var _said := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		theme = Style.theme()
		size = Vector2(WIDE, HEAD + 3.0 * ROW + PRIZE)

	func begin(what: Dictionary, people: Array) -> void:
		info = what
		time = 0.0
		_gone = -1.0
		_said = {}
		for one in _made:
			one.queue_free()
		_made.clear()
		_rows.clear()
		var title := Style.words(WORDS[clampi(int(info["place"]) - 1, 0, 2)], Style.NAMES + 2, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(12.0, 18.0)
		title.size = Vector2(WIDE - 24.0, 50.0)
		_keep(title)
		for k in (info["rows"] as Array).size():
			var row := Row.new(info["rows"][k], people, k)
			row.position = Vector2(20.0, HEAD + k * ROW)
			_keep(row)
			_rows.append(row)
		_coin = Icon.new("coin", 64)
		_coin.size = Vector2(64.0, 64.0)
		_coin.pivot_offset = Vector2(32.0, 32.0)
		_keep(_coin)
		_coins = Style.words("", 46, true)
		_coins.size = Vector2(110.0, 60.0)
		_keep(_coins)
		_cup = null
		var both: bool = str(info.get("item", "")) != ""
		if both:
			_cup = Icon.new(info["item"], 92)
			_cup.size = Vector2(92.0, 92.0)
			_cup.pivot_offset = Vector2(46.0, 46.0)
			_cup.position = Vector2(WIDE - 142.0, HEAD + 3.0 * ROW + 2.0)
			_keep(_cup)
		_coin.position = Vector2(WIDE * 0.5 - (150.0 if both else 78.0), HEAD + 3.0 * ROW + 18.0)
		_coins.position = _coin.position + Vector2(74.0, 0.0)
		visible = true
		queue_redraw()

	func _keep(one: Control) -> void:
		add_child(one)
		_made.append(one)

	func leave() -> void:
		if visible and _gone < 0.0:
			_gone = 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		time += delta
		if _gone >= 0.0:
			_gone += delta / 0.22
			if _gone >= 1.0:
				visible = false
				return
		var screen := get_viewport_rect().size
		var t := clampf(time / 0.46, 0.0, 1.0)
		var in_ := 1.0 - pow(2.0, -9.0 * t) * cos(t * 7.5) if t < 1.0 else 1.0
		var out := maxf(_gone, 0.0) * maxf(_gone, 0.0)
		var rest := Vector2(screen.x * 0.5 + 150.0, screen.y * 0.5 - size.y * 0.54)
		pivot_offset = size * 0.5
		position = rest + Vector2((1.0 - in_) * (screen.x - rest.x + 40.0) + out * 260.0, -out * 30.0)
		rotation = deg_to_rad(1.6) + (1.0 - in_) * 0.3 + out * 0.2
		modulate.a = 1.0 - out
		# The third one first, then the second, and the winner.
		for k in _rows.size():
			var since := time - 0.55 - 0.42 * (_rows.size() - 1 - k)
			var s := clampf(since / 0.26, 0.0, 1.0)
			_rows[k].scale = Vector2.ONE * (1.0 - pow(2.0, -8.0 * s) * cos(s * 8.0) if s > 0.0 else 0.0)
			if s > 0.0 and not _said.has(k):
				_said[k] = true
				owner_.tell("row", [1.5, 1.19, 1.0][k])
		var paid := clampf((time - 1.9) / 0.6, 0.0, 1.0)
		_coin.scale = Vector2.ONE * smoothstep(0.0, 0.2, time - 1.7) * (1.0 + 0.05 * sin(time * 3.0))
		_coins.text = "+%d" % int(roundf(int(info["coins"]) * paid)) if paid > 0.0 else ""
		if paid > 0.0 and not _said.has("coins"):
			_said["coins"] = true
			owner_.tell("coins")
		if _cup != null:
			var c := clampf((time - 2.4) / 0.34, 0.0, 1.0)
			_cup.scale = Vector2.ONE * (1.0 - pow(2.0, -8.0 * c) * cos(c * 9.0) if c > 0.0 else 0.0)
			_cup.rotation = 0.05 * sin(time * 2.4)
			if c > 0.0 and not _said.has("cup"):
				_said["cup"] = true
				owner_.tell("gift")

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 14.0, 71, 1.8)
		Ink.shadow(item, edge, Vector2(5.0, 9.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 16.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.8, Style.INK, 71)
		Ink.stroke(item, PackedVector2Array([Vector2(34.0, HEAD + 3.0 * ROW + 6.0), Vector2(WIDE - 34.0, HEAD + 3.0 * ROW + 4.0)]), 2.4)


class Row extends Control:
	var _k := 0
	var _hers := false
	var _best := false

	func _init(row: Dictionary, people: Array, k: int) -> void:
		_k = k
		_hers = int(row["who"]) == 0
		_best = row.get("best", false)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(Result.WIDE - 40.0, Result.ROW)
		pivot_offset = size * 0.5
		scale = Vector2.ZERO
		var one: Dictionary = people[row["who"]]
		var face: Control = load("res://scripts/ui_contest.gd").face_of(one, 56.0)
		face.position = Vector2(58.0, 5.0)
		add_child(face)
		var name_ := Style.words(one["name"], Style.BODY + 1, true)
		name_.position = Vector2(124.0, 15.0)
		add_child(name_)
		var number := Style.words("%d cm" % int(row["cm"]), 30, true)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.position = Vector2(size.x - 134.0, 11.0)
		number.size = Vector2(122.0, 44.0)
		add_child(number)
		if _best:
			var crown := Catch.Crown.new()
			crown.time = 5.0
			crown.position = Vector2(size.x - 8.0, 14.0)
			crown.scale = Vector2.ONE * 0.62
			add_child(crown)

	func _draw() -> void:
		var item := get_canvas_item()
		if _hers:
			var band := Ink.outline(Vector2(size.x, Result.ROW - 6.0), 12.0, 81, 1.6)
			Ink.cut_out(item, band, Vector2(0.0, 1.0), Style.PAGE, Color("f6e3a6"), 12.0)
			Ink.ink(item, band, Vector2(0.0, 1.0), 2.8, Style.CHOSEN, 81)
		var at := Vector2(32.0, 33.0)
		var disc := Ink.egg(at, Vector2(20.0, 20.0), 24)
		draw_colored_polygon(disc, DISCS[_k])
		Ink.ink(item, disc, Vector2.ZERO, 2.4, Style.INK, 82 + _k)
		var text := str(_k + 1)
		var wide := Style.font_names().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(Style.font_names(), at + Vector2(-wide * 0.5, 10.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.INK)
