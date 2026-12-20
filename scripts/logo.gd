extends Control
## The logo of the game: the round window of the rocket with the girl's cat
## ears, and the name across it. logo/make_logo.py draws the pieces, and here
## they are put together and moved.
##
## At first the window fills the whole screen, so that all there is to see is
## its stars. Then it shrinks into its place, the ears pop up behind it, and the
## letters come one by one. On the screen with the save slots (aside()) the
## window is at the top, with one word on each side of it.

const Pieces := preload("res://logo/pieces.gd")
const PICTURE := preload("res://logo/pieces.png")
const Pal := preload("res://scripts/pal.gd")

## The radius of the glass, in the units of the logo.
const GLASS := 171.0
## When things happen, in seconds: the window begins to shrink, it is in its
## place, the ears pop up, the first letter comes, and how far apart they are.
const SHRINKS := 0.35
const LANDS := 1.85
const EARS := 1.95
const LETTERS := 2.3
const APART := 0.085
## When everything is there.
const READY := 3.9
## How long it takes to move aside, when the save slots come.
const ASIDE := 0.55

## How big the logo is, in dots of the screen to one unit, and where its middle
## is, counted from the middle of the screen.
const WHOLE := 0.98
const WHOLE_AT := Vector2(-282.0, -22.0)
## The same for the window and for the words beside it at the top.
const TOP := 0.345
const TOP_WORDS := 0.8
const TOP_AT := 106.0
const WORD_OUT := 304.0
const WORD_MIDDLE := {"raketti": -68.0, "kisut": 70.0}

## How many extra stars there are while the window is big.
const STARS := 90

var _time := 0.0
var _aside := 0.0
var _to_aside := false
var _hurried := false
## [name, word or "", which letter of the name it is, or which ear, middle in the logo]
var _pieces: Array[Array] = []
var _letters := 0
var _blips := 0
var _stars: Array[Vector3] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id: String in Pieces.PIECES:
		var place: Array = Pieces.PIECES[id]
		var middle: Vector2 = place[2] + (place[0] as Rect2).size * 0.5 / Pieces.SCALE
		var word := id.get_slice("_", 0)
		if WORD_MIDDLE.has(word):
			_pieces.append([id, word, _letters, middle])
			_letters += 1
		else:
			_pieces.append([id, "", -1 if id == "ear_left" else 1, middle])
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in STARS:
		var at := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * GLASS * 0.95
		_stars.append(Vector3(at.x, at.y, rng.randf_range(0.5, 1.0) if i % 6 != 0 else rng.randf_range(1.4, 2.2)))


## Moves to the top of the screen; at once, if there was nothing to see before.
func aside(at_once := false) -> void:
	_to_aside = true
	_hurried = true
	if at_once:
		_time = READY
		_aside = 1.0


## True when all the letters have come.
func is_ready() -> bool:
	return _time >= READY


func _process(delta: float) -> void:
	# (The first pictures can take long to draw; nothing is missed then.)
	_time += minf(delta, 0.05) * (4.0 if _hurried and _time < READY else 1.0)
	if _to_aside:
		_aside = minf(_aside + delta / ASIDE, 1.0)
	while _blips < _letters and _time > LETTERS + _blips * APART:
		if not _hurried:
			Sfx.play("blip", -14.0, 0.8 + 0.07 * _blips)
		_blips += 1
	queue_redraw()


## From 0 to 1, a little over, and back: how things pop up. `t` is in seconds.
static func _spring(t: float) -> float:
	return 0.0 if t <= 0.0 else 1.0 - exp(-7.5 * t) * cos(15.0 * t)


## Where the window is now and how big, before it moves aside.
func _window() -> Transform2D:
	var middle := size * 0.5
	# The glass must cover the whole screen at first.
	var huge := middle.length() / (GLASS * 0.94)
	var k := clampf((_time - SHRINKS) / (LANDS - SHRINKS), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	k = k * 0.97 + 0.03 * clampf(_time / LANDS, 0.0, 1.0)
	var big := huge * pow(WHOLE / huge, k)
	# When it lands it gives a little, as if it were soft.
	if _time > LANDS:
		big *= 1.0 - 0.05 * exp(-6.0 * (_time - LANDS)) * sin(17.0 * (_time - LANDS))
	return Transform2D(0.0, Vector2.ONE * big, 0.0, middle + WHOLE_AT * k)


## An ear twitches now and then, first one and then the other.
func _twitch(side: int) -> float:
	var t := fposmod(_time - READY + (0.0 if side < 0 else 3.4), 6.1) - 1.2
	if _time < READY or t < 0.0 or t > 0.5:
		return 0.0
	return side * 0.16 * sin(t * TAU * 4.0) * (1.0 - t * 2.0)


func _draw() -> void:
	if size.x < 1.0:
		return
	var window := _window()
	var top := Vector2(size.x * 0.5, TOP_AT)
	var k := _aside * _aside * (3.0 - 2.0 * _aside)
	var places: Array[Transform2D] = []
	for piece in _pieces:
		var middle: Vector2 = piece[3]
		var big := window.get_scale().x
		var at := window * middle
		var turn := 0.0
		var pop := 1.0
		var end_big := TOP
		var end := top + middle * TOP
		if piece[1] != "":
			pop = _spring(_time - LETTERS - piece[2] * APART)
			at.y += sin(_time * 2.0 - piece[2] * 0.5) * 2.5
			end_big = TOP_WORDS
			end = top + Vector2(-WORD_OUT if piece[1] == "raketti" else WORD_OUT, 6.0 + sin(_time * 2.0 - piece[2] * 0.5) * 2.5) \
					+ (middle - Vector2(0.0, WORD_MIDDLE[piece[1]])) * TOP_WORDS
		elif piece[0] != "window":
			# The ears grow from where they are fastened.
			pop = _spring(_time - EARS - (0.0 if piece[2] < 0 else 0.12))
			turn = _twitch(piece[2])
			var root := Vector2(piece[2] * 100.0, -150.0)
			var out := (middle - root).rotated(turn) * pop
			at = window * (root + out)
			end = top + (root + out) * TOP
		places.append(Transform2D(turn, Vector2.ONE * lerpf(big, end_big, k) * pop, 0.0, at.lerp(end, k)))
	# All the paper is under all the pieces.
	for layer: int in [1, 0]:
		for i in _pieces.size():
			if places[i].get_scale().x < 0.01:
				continue
			var from: Rect2 = Pieces.PIECES[_pieces[i][0]][layer]
			var large: Vector2 = from.size / (Pieces.SCALE if layer == 0 else Pieces.PAPER_SCALE)
			draw_set_transform_matrix(places[i])
			draw_texture_rect_region(PICTURE, Rect2(-large * 0.5, large), from)
			if layer == 0 and _pieces[i][0] == "window":
				_draw_stars(places[i].translated_local(-_pieces[i][3]))


## While the window is big its glass is full of stars.
func _draw_stars(place: Transform2D) -> void:
	var seen := smoothstep(WHOLE * 1.15, WHOLE * 2.6, place.get_scale().x)
	if seen <= 0.0:
		return
	draw_set_transform_matrix(place)
	for i in _stars.size():
		var star := _stars[i]
		var big := star.z * (0.8 + 0.3 * sin(_time * (2.0 + i % 5) + i)) * seen
		if big * place.get_scale().x < 0.5:
			continue  # too small to be seen
		var tips := PackedVector2Array()
		for t in 8:
			tips.append(Vector2(star.x, star.y) + Vector2.from_angle(t * TAU / 8.0) * big * (1.0 if t % 2 == 0 else 0.4))
		draw_colored_polygon(tips, Pal.LEMON)
