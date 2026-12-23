extends RefCounted
## The little drawings on the maps: every landmark of the home planet, its trees, the sea
## monster of the lake and the compass. Each is a function that draws with a pen (pen.gd) in
## metres, about as big as the thing is, seen from the south and a little from above.
##
##     Pictures.of("windmill", 12.0, 1, 1.5).stamp(get_canvas_item(), foot)
##
## Those that end in a number of their own (trees) look different for each number.

const Pen := preload("res://scripts/treasure/pen.gd")

const SHADE := Color(0.36, 0.22, 0.17, 0.2)
const LIGHT := Color(1.0, 0.97, 0.8, 0.5)

static var _drawn := {}


## The drawing of `what`, `size` dots for each metre of it. The same one is only drawn once.
static func of(what: String, size: float, number := 0, fine := 1.0, fade := 0.0) -> Pen:
	var key := [what, snappedf(size, 0.1), number, fine, fade]
	if not _drawn.has(key):
		var pen := Pen.new(size, number + what.hash() % 97, fine)
		pen.fade = fade
		var here: GDScript = load("res://scripts/treasure/map_pictures.gd")
		if Callable(here, "_" + what).is_valid():
			Callable(here, "_" + what).call(pen, number)
		else:
			push_warning("There is no drawing called " + what)
		_drawn[key] = pen
	return _drawn[key]


static func forget() -> void:
	_drawn.clear()


## True when a drawing is so small that its smallest lines would only be in the way.
static func _tiny(p: Pen) -> bool:
	return p.size / p.fine < 7.5


# ------------------------------------------------------------ parts of houses

## A house seen from its gable, with its long side going back to the right. `x` is its left
## corner. Its colours: walls, roof.
static func _house(p: Pen, x: float, wide: float, high: float, gable: float, long: float, wall: Array, roof: Array, sag := 0.12) -> void:
	var lift := long * 0.17
	var side := Pen.at([x + wide, 0.0, x + wide, -high, x + wide + long, -high - lift, x + wide + long, -lift])
	p.fill(side, wall)
	p.glaze(side, SHADE)
	p.line(side, 1.4, true)
	var front := Pen.at([x, 0.0, x, -high, x + wide * 0.5, -high - gable, x + wide, -high, x + wide, 0.0])
	p.both(front, wall)
	var top := Vector2(x + wide * 0.5 - 0.12, -high - gable - 0.2)
	var back := top + Vector2(long + 0.3, -lift)
	var eave := Vector2(x + wide + 0.32, -high + 0.3)
	var far := eave + Vector2(long + 0.12, -lift)
	var slope := Pen.curve(PackedVector2Array([top, (top + back) * 0.5 + Vector2(0.0, sag), back]), false, 4)
	slope.append_array(Pen.curve(PackedVector2Array([far, (far + eave) * 0.5 + Vector2(0.0, sag * 0.7), eave]), false, 4))
	p.both(slope, roof)
	# The rows of its tiles.
	if not _tiny(p):
		for k in 3:
			var t := (k + 1) / 4.0
			p.line(Pen.curve(PackedVector2Array([top.lerp(eave, t) + Vector2(0.15, 0.0), (top.lerp(eave, t) + back.lerp(far, t)) * 0.5 + Vector2(0.0, sag), back.lerp(far, t) - Vector2(0.15, 0.0)])), 0.8, false, Color(Pen.INK, 0.5))
	# The board along its left edge.
	var low := Vector2(x - 0.34, -high + 0.3)
	p.both(PackedVector2Array([top, top + Vector2(0.02, 0.36), low + Vector2(0.18, 0.2), low, top + Vector2(-0.1, 0.0)]), roof, 1.2)


static func _window(p: Pen, x: float, y: float, wide := 0.7, high := 0.8, light := true) -> void:
	var glass := Pen.box(x - wide * 0.5, y, wide, high)
	p.both(glass, Pen.YELLOW if light else Pen.BLUE, 1.2)
	if not _tiny(p):
		p.line(PackedVector2Array([Vector2(x, y), Vector2(x, y - high)]), 0.9)
		p.line(PackedVector2Array([Vector2(x - wide * 0.5, y - high * 0.5), Vector2(x + wide * 0.5, y - high * 0.5)]), 0.9)


static func _door(p: Pen, x: float, wide := 0.9, high := 1.6, paint: Array = Pen.BOARD) -> void:
	var shape := PackedVector2Array([Vector2(x - wide * 0.5, 0.0), Vector2(x - wide * 0.5, -high + wide * 0.4)])
	shape.append_array(Pen.arc(Vector2(x, -high + wide * 0.4), Vector2(wide * 0.5, wide * 0.4), PI, TAU, 6))
	shape.append(Vector2(x + wide * 0.5, 0.0))
	p.both(shape, paint, 1.3)
	if not _tiny(p):
		p.dot(Vector2(x + wide * 0.25, -high * 0.42), 0.07)


static func _chimney(p: Pen, x: float, y: float, paint: Array = Pen.OCHRE, smoke := true) -> void:
	p.both(Pen.box(x, y, 0.6, 1.1), paint, 1.3)
	p.both(Pen.box(x - 0.1, y - 1.05, 0.8, 0.22), paint, 1.2)
	if smoke:
		_smoke(p, Vector2(x + 0.3, y - 1.4))


static func _smoke(p: Pen, at: Vector2, grow := 1.0) -> void:
	p.line(Pen.curve(PackedVector2Array([at, at + Vector2(0.35, -0.5) * grow, at + Vector2(-0.1, -1.0) * grow, at + Vector2(0.5, -1.5) * grow, at + Vector2(0.95, -1.35) * grow, at + Vector2(0.8, -1.05) * grow]), false, 6), 1.2, false, Color(Pen.INK, 0.7))


## A striped awning, hanging from `y` over a front from x to x + wide.
static func _awning(p: Pen, x: float, y: float, wide: float, a: Array, b: Array, stripes := 6, deep := 0.8) -> void:
	for k in stripes:
		var from := x + wide * k / stripes
		var to := x + wide * (k + 1) / stripes
		var shape := PackedVector2Array([Vector2(lerpf(from, x + wide * 0.5, 0.1), y - deep), Vector2(lerpf(to, x + wide * 0.5, 0.1), y - deep), Vector2(to, y)])
		shape.append_array(Pen.arc(Vector2((from + to) * 0.5, y), Vector2((to - from) * 0.5, 0.2), 0.0, PI, 5))
		p.fill(shape, a if k % 2 == 0 else b)
		p.line(shape, 1.0, true)


static func _flag(p: Pen, foot: Vector2, high: float, paint: Array = Pen.RED) -> void:
	p.line(PackedVector2Array([foot, foot + Vector2(0.0, -high)]), 1.4)
	var top := foot + Vector2(0.0, -high)
	p.both(Pen.curve(PackedVector2Array([top, top + Vector2(0.5, -0.12), top + Vector2(1.1, 0.12), top + Vector2(1.0, 0.62), top + Vector2(0.5, 0.42), top + Vector2(0.0, 0.62)]), true, 3), paint, 1.2)


## Cat ears on the two sides of a roof's top.
static func _ears(p: Pen, middle: Vector2, wide: float, high: float, paint: Array) -> void:
	for side: float in [-1.0, 1.0]:
		var ear := PackedVector2Array([middle + Vector2(side * wide, 0.05), middle + Vector2(side * wide * 0.95, -high), middle + Vector2(side * wide * 0.12, -high * 0.28)])
		p.both(ear, paint, 1.4)


## A ground line with a few blades of grass, so that a thing does not hang in the air.
static func _ground(p: Pen, from: float, to: float) -> void:
	if _tiny(p):
		return
	p.line(PackedVector2Array([Vector2(from, 0.06), Vector2(lerpf(from, to, 0.42), 0.1)]), 1.0, false, Color(Pen.INK, 0.6))
	p.line(PackedVector2Array([Vector2(lerpf(from, to, 0.55), 0.12), Vector2(to, 0.05)]), 1.0, false, Color(Pen.INK, 0.6))
	for x: float in [from - 0.1, to + 0.05]:
		_blades(p, Vector2(x, 0.12), 0.4)


static func _blades(p: Pen, foot: Vector2, high: float) -> void:
	for k in 3:
		p.line(PackedVector2Array([foot + Vector2((k - 1) * high * 0.22, 0.0), foot + Vector2((k - 1) * high * 0.55, -high * (1.0 if k == 1 else 0.7))]), 1.0, false, Color("35694f"))


# ------------------------------------------------------------ the village

static func _kiosk(p: Pen, _n: int) -> void:
	_ground(p, -2.6, 2.6)
	p.both(Pen.box(-1.95, 0.0, 3.9, 2.2), Pen.CREAM)
	p.both(Pen.box(-1.5, -0.9, 3.0, 1.2), Pen.DARK, 1.2)
	# The counter in red and white stripes, sweets behind it.
	for k in 7:
		p.fill(Pen.box(-2.05 + k * 0.586, 0.0, 0.586, 0.9), Pen.RED if k % 2 == 0 else Pen.PAPER)
	p.line(Pen.box(-2.05, 0.0, 4.1, 0.9), 1.4, true)
	if not _tiny(p):
		for k in 4:
			p.dot(Vector2(-1.05 + k * 0.7, -1.35), 0.2, [Color("e8705f"), Color("f8dc7c"), Color("f6bcae"), Color("a3cf90")][k])
	# Its roof is a round striped tent.
	var top := Vector2(0.0, -3.7)
	for k in 7:
		var a := lerpf(-2.5, 2.5, k / 7.0)
		var b := lerpf(-2.5, 2.5, (k + 1) / 7.0)
		var shape := PackedVector2Array([top + Vector2(a * 0.35, 0.0), Vector2(a, -2.0)])
		shape.append_array(Pen.arc(Vector2((a + b) * 0.5, -2.0), Vector2((b - a) * 0.5, 0.3), PI, 0.0, 4))
		shape.append(top + Vector2(b * 0.35, 0.0))
		p.fill(shape, Pen.RED if k % 2 == 0 else Pen.PAPER)
		p.line(shape, 1.1, true)
	# A big sweet lies across it.
	for side: float in [-1.0, 1.0]:
		p.both(Pen.at([side * 1.9, -3.75, side * 2.95, -4.4, side * 2.75, -3.75, side * 2.95, -3.1]), Pen.RED, 1.3)
	p.both(Pen.curve(Pen.at([-2.0, -3.75, -1.7, -4.25, 0.0, -4.35, 1.7, -4.25, 2.0, -3.75, 1.7, -3.25, 0.0, -3.15, -1.7, -3.25]), true, 4), Pen.YELLOW, 1.5)
	for x: float in [-1.35, 1.35]:
		p.line(Pen.at([x, -4.2, x * 1.05, -3.75, x, -3.3]), 2.2, false, Color("c2383c"))
	# And ice cream on the very top.
	p.both(Pen.at([0.45, -6.7, 1.0, -7.6, 1.25, -7.35, 0.85, -6.5]), Pen.WOOD, 1.2)
	p.both(p.cloud(Vector2(0.0, -4.95), Vector2(1.15, 0.8), 7, 0.1), Pen.ROSE, 1.5)
	p.both(p.cloud(Vector2(0.05, -6.0), Vector2(0.9, 0.75), 6, 0.1), Pen.WATER, 1.5)
	p.both(Pen.egg(Vector2(0.0, -6.85), Vector2(0.3, 0.3), 10), Pen.RED, 1.2)


static func _goods(p: Pen, _n: int) -> void:
	_ground(p, -3.0, 4.4)
	# A wide timbered gable with cat ears on its top, and a green board over the door.
	_ears(p, Vector2(-0.1, -5.15), 1.15, 1.35, Pen.ROSE)
	_house(p, -2.9, 5.2, 2.2, 3.1, 1.6, Pen.CREAM, Pen.GREY)
	for from_to: Array in [[-2.8, -2.2, 2.2, -2.2], [-1.75, -3.45, 1.15, -3.45], [-1.2, -2.2, -1.2, -4.1], [0.6, -2.2, 0.6, -4.1], [-2.0, -2.3, -1.2, -3.4], [1.4, -2.3, 0.6, -3.4], [-2.75, 0.0, -2.75, -2.2], [2.15, 0.0, 2.15, -2.2]]:
		p.line(Pen.at(from_to), 2.0, false, Color("5f3b2b"))
	_door(p, -0.3, 1.3, 1.55, Pen.DARK)
	_window(p, -1.75, -0.45, 0.95, 0.95)
	_window(p, 1.2, -0.45, 0.95, 0.95)
	_window(p, -0.3, -2.5, 0.6, 0.75)
	for x: float in [-0.95, 0.35]:
		p.both(Pen.box(x - 0.17, -2.45, 0.34, 0.85), Pen.LEAF, 1.0)
	p.both(Pen.box(-2.3, -1.6, 4.0, 0.55), Pen.LEAF, 1.4)
	if not _tiny(p):
		p.line(Pen.at([-1.9, -1.88, 1.3, -1.88]), 1.6, false, Color("f8dc7c"))


static func _clothes(p: Pen, _n: int) -> void:
	_ground(p, -1.9, 3.0)
	_house(p, -1.7, 3.1, 4.0, 2.0, 1.5, Pen.ROSE, Pen.PLUM)
	# A round bay with a window, and a button for a sign.
	_awning(p, -1.9, -2.0, 3.5, Pen.PAPER, Pen.RED, 6, 0.7)
	_door(p, 0.75, 0.9, 1.6, Pen.PLUM)
	p.both(Pen.box(-1.4, -0.3, 1.5, 1.35), Pen.YELLOW, 1.2)
	if not _tiny(p):
		p.both(Pen.at([-0.95, -0.4, -0.8, -1.05, -1.0, -1.4, -0.65, -1.3, -0.3, -1.4, -0.48, -1.05, -0.3, -0.4]), Pen.RED, 1.0)
	_window(p, -0.75, -2.95, 0.75, 1.0)
	_window(p, 0.5, -2.95, 0.75, 1.0)
	p.both(Pen.egg(Vector2(-0.15, -4.75), Vector2(0.62, 0.62), 14), Pen.YELLOW, 1.4)
	for spot: Vector2 in [Vector2(-0.33, -4.93), Vector2(0.03, -4.93), Vector2(-0.33, -4.57), Vector2(0.03, -4.57)]:
		p.dot(spot, 0.08)
	# The round bay at its right wears a straw hat with a red ribbon.
	var bay := Pen.box(1.55, 0.0, 1.9, 4.9)
	p.both(bay, Pen.ROSE)
	p.glaze(Pen.box(2.7, 0.0, 0.75, 4.9), SHADE)
	_window(p, 2.45, -2.9, 0.7, 1.0)
	_window(p, 2.45, -0.7, 0.8, 1.1)
	p.both(Pen.egg(Vector2(2.5, -5.0), Vector2(1.75, 0.5), 18), Pen.YELLOW, 1.5)
	p.both(Pen.curve(Pen.at([1.5, -5.05, 1.6, -5.95, 2.5, -6.3, 3.4, -5.95, 3.5, -5.05, 2.5, -4.9]), true, 4), Pen.YELLOW, 1.4)
	p.line(Pen.curve(Pen.at([1.5, -5.25, 2.5, -5.08, 3.5, -5.25]), false, 5), 3.0, false, Color("c2383c"))


static func _fishing(p: Pen, _n: int) -> void:
	_ground(p, -2.9, 3.3)
	for x: float in [-1.9, 1.9]:
		p.line(PackedVector2Array([Vector2(x, 0.25), Vector2(x, -0.6)]), 2.4, false, Color("7f5136"))
	p.both(Pen.box(-2.4, -0.2, 4.8, 2.5), Pen.BLUE)
	p.glaze(Pen.box(1.4, -0.2, 1.0, 2.5), SHADE)
	if not _tiny(p):
		for k in 7:
			p.line(PackedVector2Array([Vector2(-1.9 + k * 0.65, -0.3), Vector2(-1.9 + k * 0.65, -2.6)]), 0.8, false, Color(Pen.INK, 0.4))
	_door(p, 0.0, 1.35, 2.0, Pen.DARK)
	_window(p, 1.45, -0.95, 0.85, 0.85)
	p.both(Pen.egg(Vector2(-1.55, -1.45), Vector2(0.55, 0.55), 14), Pen.YELLOW, 1.3)
	# Its roof is an old boat, keel up: red, with a white side.
	p.both(Pen.curve(Pen.at([-3.3, -2.3, -2.6, -3.7, -1.2, -4.6, 1.0, -4.65, 2.6, -3.85, 3.4, -2.3, 1.6, -2.6, -1.4, -2.65]), true, 4), Pen.RED, 1.6)
	p.both(Pen.curve(Pen.at([-3.3, -2.3, -2.95, -3.0, -1.3, -3.45, 1.2, -3.5, 3.0, -3.05, 3.4, -2.3, 1.6, -2.6, -1.4, -2.65]), true, 4), Pen.PAPER, 1.3)
	for x: float in [-1.5, 0.0, 1.5]:
		p.both(Pen.egg(Vector2(x, -4.05 + absf(x) * 0.10), Vector2(0.3, 0.24), 10), Pen.BLUE, 1.0)
	# The big fish on its pole.
	p.line(Pen.at([2.3, -3.9, 2.3, -5.6]), 1.5)
	p.both(Pen.curve(Pen.at([1.0, -5.5, 1.8, -6.1, 2.85, -5.75, 3.6, -6.15, 3.45, -5.5, 3.65, -4.95, 2.85, -5.3, 1.8, -4.95]), true, 4), Pen.YELLOW, 1.5)
	p.line(Pen.at([2.05, -5.95, 2.05, -5.1]), 1.8, false, Color("c2383c"))
	p.line(Pen.at([2.6, -5.8, 2.6, -5.25]), 1.8, false, Color("c2383c"))
	p.dot(Vector2(1.5, -5.6), 0.1)


static func _furniture(p: Pen, _n: int) -> void:
	_ground(p, -3.0, 3.4)
	_chimney(p, 2.0, -3.4, Pen.OCHRE)
	# A long house of logs, seen from its long side.
	p.both(Pen.box(-2.8, 0.0, 5.6, 2.3), Pen.WOOD)
	if not _tiny(p):
		for k in 4:
			p.line(Pen.at([-2.8, -0.45 - k * 0.45, 2.8, -0.45 - k * 0.45]), 0.8, false, Color(Pen.INK, 0.45))
	_door(p, 0.0, 1.0, 1.7, Pen.DARK)
	_window(p, -1.6, -0.55, 1.2, 1.0)
	_window(p, 1.6, -0.55, 1.2, 1.0)
	p.both(Pen.at([-3.2, -2.1, -2.7, -3.7, 2.7, -3.7, 3.2, -2.1]), Pen.BOARD, 1.6)
	# A red chair for a giant stands on its roof.
	for x: float in [-0.95, 0.75]:
		p.both(Pen.box(x, -3.3, 0.24, 1.4), Pen.RED, 1.1)
	p.both(Pen.box(-1.05, -4.55, 2.15, 0.4), Pen.RED, 1.3)
	p.both(Pen.curve(Pen.at([-0.95, -4.9, -1.05, -6.9, -0.5, -7.2, 0.0, -6.95, 0.55, -7.2, 1.1, -6.9, 1.0, -4.9]), true, 3), Pen.RED, 1.5)
	p.fill(Pen.curve(Pen.at([0.02, -5.45, -0.5, -6.05, -0.35, -6.45, 0.02, -6.2, 0.4, -6.45, 0.54, -6.05]), true, 4), Pen.PAPER)


static func _fountain(p: Pen, _n: int) -> void:
	p.both(Pen.egg(Vector2(0.0, -0.35), Vector2(1.9, 0.75), 20), Pen.GREY)
	p.both(Pen.egg(Vector2(0.0, -0.5), Vector2(1.55, 0.5), 18), Pen.WATER, 1.1)
	# A cat sits in the middle and spouts.
	p.both(Pen.curve(Pen.at([-0.35, -0.5, -0.4, -1.3, -0.3, -1.6, -0.45, -2.3, -0.12, -2.0, 0.15, -2.0, 0.45, -2.3, 0.33, -1.6, 0.42, -1.3, 0.38, -0.5]), true, 3), Pen.GREY, 1.4)
	for side: float in [-1.0, 1.0]:
		p.line(Pen.curve(PackedVector2Array([Vector2(side * 0.2, -1.75), Vector2(side * 0.95, -2.35), Vector2(side * 1.35, -0.6)]), false, 6), 1.3, false, Color("4f8f9c"))


static func _tower(p: Pen, _n: int) -> void:
	_ground(p, -1.7, 1.8)
	# The stair that winds up on its outside.
	p.both(Pen.at([-2.1, 0.0, -2.1, -0.5, -1.0, -2.2, -1.0, -1.5]), Pen.WOOD, 1.2)
	var body := Pen.at([-1.35, 0.0, -1.0, -3.6, -0.95, -6.3, 1.15, -6.3, 1.2, -3.6, 1.5, 0.0])
	p.both(body, Pen.CREAM, 1.7)
	var side := Pen.at([0.65, 0.0, 0.6, -3.6, 0.6, -6.3, 1.15, -6.3, 1.2, -3.6, 1.5, 0.0])
	p.glaze(side, SHADE)
	p.hatch(side, 5.0, 1.2)
	_door(p, -0.05, 0.8, 1.4)
	p.both(Pen.box(-0.35, -2.3, 0.55, 0.75), Pen.YELLOW, 1.1)
	# The clock, whose hand is a paw.
	p.both(Pen.egg(Vector2(0.1, -4.6), Vector2(0.85, 0.87), 16), Pen.PAPER, 1.6)
	p.line(Pen.at([0.1, -4.6, 0.1, -5.2]), 1.5)
	p.line(Pen.at([0.1, -4.6, 0.5, -4.35]), 1.5)
	# The wide wooden floor from which one sees far, with its rail.
	p.both(Pen.at([-1.0, -6.0, -2.3, -7.1, 2.5, -7.1, 1.2, -6.0]), Pen.WOOD, 1.5)
	for x: float in [-1.2, -0.3, 0.6, 1.4]:
		p.line(PackedVector2Array([Vector2(x * 0.8, -6.1), Vector2(x * 1.35, -7.05)]), 0.8, false, Color(Pen.INK, 0.5))
	for x: float in [-1.0, 1.2]:
		p.line(PackedVector2Array([Vector2(x, -7.1), Vector2(x, -9.0)]), 1.9)
	p.both(Pen.curve(Pen.at([-0.3, -7.6, -0.15, -8.4, 0.12, -8.65, 0.4, -8.4, 0.55, -7.6]), true, 3), Pen.YELLOW, 1.2)
	for k in 7:
		p.line(PackedVector2Array([Vector2(-2.25 + k * 0.78, -7.1), Vector2(-2.25 + k * 0.78, -7.85)]), 1.1)
	p.line(Pen.at([-2.35, -7.85, 2.55, -7.85]), 1.6)
	# The hat of copper with ears.
	_ears(p, Vector2(0.13, -10.1), 1.05, 1.3, Pen.WATER)
	p.both(Pen.curve(Pen.at([-1.7, -8.8, -0.9, -9.7, 0.1, -11.0, 1.15, -9.7, 1.95, -8.8, 0.1, -8.7]), true, 4), Pen.WATER, 1.6)


static func _home(p: Pen, _n: int) -> void:
	_ground(p, -4.6, 4.0)
	# The round rosy tower stands at the left hand, a little behind the house.
	var body := Pen.box(-3.9, 0.0, 2.3, 4.7)
	p.both(body, Pen.ROSE)
	p.glaze(Pen.box(-2.4, 0.0, 0.8, 4.7), SHADE)
	_window(p, -3.0, -2.9, 0.65, 0.9)
	_window(p, -3.0, -0.8, 0.65, 0.9)
	_flag(p, Vector2(-2.75, -7.1), 1.7, Pen.YELLOW)
	p.both(Pen.curve(Pen.at([-4.5, -4.4, -3.7, -5.4, -2.75, -7.3, -1.8, -5.4, -1.05, -4.4, -2.75, -4.1]), true, 4), Pen.RED, 1.6)
	_chimney(p, 2.4, -3.9, Pen.OCHRE)
	# Its gable has two ears.
	for ear: Array in [[-0.95, -3.7, -1.15, -5.4, 0.1, -4.75], [0.6, -4.75, 1.85, -5.3, 1.6, -3.7]]:
		p.both(Pen.at(ear), Pen.RED, 1.5)
	for ear: Array in [[-0.6, -4.2, -0.8, -4.95, -0.15, -4.6], [0.85, -4.6, 1.5, -4.9, 1.3, -4.2]]:
		p.fill(Pen.at(ear), Pen.ROSE)
	_house(p, -1.7, 4.0, 2.3, 2.3, 1.4, Pen.PAPER, Pen.RED)
	_door(p, 0.3, 1.0, 1.7, Pen.LEAF)
	p.both(Pen.egg(Vector2(0.3, -3.1), Vector2(0.5, 0.5), 12), Pen.YELLOW, 1.2)
	p.line(Pen.at([0.3, -2.6, 0.3, -3.6]), 0.9)
	p.line(Pen.at([-0.2, -3.1, 0.8, -3.1]), 0.9)
	_window(p, -0.95, -0.75, 0.65, 0.8)
	_window(p, 1.6, -0.75, 0.65, 0.8)
	# A bit of the fence.
	if not _tiny(p):
		for k in 4:
			p.both(Pen.at([2.6 + k * 0.42, 0.3, 2.6 + k * 0.42, -0.4, 2.75 + k * 0.42, -0.6, 2.9 + k * 0.42, -0.4, 2.9 + k * 0.42, 0.3]), Pen.PAPER, 1.0)


static func _rocket(p: Pen, _n: int) -> void:
	_ground(p, -1.7, 1.7)
	for side: float in [-1.0, 1.0]:
		p.both(Pen.curve(PackedVector2Array([Vector2(side * 0.75, -2.3), Vector2(side * 1.7, -1.2), Vector2(side * 1.75, -0.1), Vector2(side * 1.2, -0.75), Vector2(side * 0.6, -0.9)]), true, 3), Pen.RED, 1.5)
	var body := Pen.curve(Pen.at([-0.75, -0.7, -1.1, -2.6, -0.75, -4.4, 0.0, -5.9, 0.75, -4.4, 1.1, -2.6, 0.75, -0.7]), true, 4)
	p.both(body, Pen.PAPER, 1.7)
	p.glaze(Pen.curve(Pen.at([0.35, -0.7, 0.55, -2.6, 0.35, -4.4, 0.05, -5.7, 0.75, -4.4, 1.1, -2.6, 0.75, -0.7]), true, 3), SHADE)
	p.both(Pen.curve(Pen.at([-0.78, -4.3, -0.4, -5.2, 0.0, -5.95, 0.4, -5.2, 0.78, -4.3, 0.0, -4.15]), true, 3), Pen.RED, 1.5)
	p.both(Pen.egg(Vector2(0.0, -3.1), Vector2(0.48, 0.5), 14), Pen.BLUE, 1.5)
	p.line(Pen.curve(Pen.at([-0.9, -1.6, 0.0, -1.45, 0.9, -1.6]), false, 4), 1.2)
	p.both(Pen.at([-0.18, -1.3, -0.22, 0.05, 0.22, 0.05, 0.18, -1.3]), Pen.RED, 1.2)


static func _station(p: Pen, _n: int) -> void:
	# The red house with its clock tower, as it stands by the rails.
	_ground(p, -3.6, 4.4)
	_chimney(p, 2.2, -4.0, Pen.GREY)
	var front := Pen.box(-1.5, 0.0, 5.4, 2.7)
	p.both(front, Pen.RED, 1.6)
	if not _tiny(p):
		for k in 7:
			p.line(PackedVector2Array([Vector2(-1.1 + k * 0.76, -0.1), Vector2(-1.1 + k * 0.76, -2.6)]), 0.7, false, Color(Pen.INK, 0.35))
	p.both(Pen.at([-1.7, -2.5, -1.3, -4.3, 3.7, -4.3, 4.3, -2.5]), Pen.WATER, 1.6)
	if not _tiny(p):
		for k in 2:
			p.line(PackedVector2Array([Vector2(-1.5 + k * 0.1, -3.1 - k * 0.6), Vector2(4.05 - k * 0.2, -3.1 - k * 0.6)]), 0.8, false, Color(Pen.INK, 0.45))
	_window(p, -0.3, -0.75, 0.75, 1.1)
	_window(p, 3.0, -0.75, 0.75, 1.1)
	_door(p, 1.35, 1.0, 1.7, Pen.LEAF)
	p.both(Pen.box(0.2, -2.1, 2.3, 0.6), Pen.CREAM, 1.2)
	# The tower.
	p.both(Pen.at([-3.4, 0.0, -3.3, -5.3, -1.3, -5.3, -1.2, 0.0]), Pen.RED, 1.7)
	p.glaze(Pen.at([-1.85, 0.0, -1.85, -5.3, -1.3, -5.3, -1.2, 0.0]), SHADE)
	for x: float in [-3.3, -1.35]:
		p.line(PackedVector2Array([Vector2(x, 0.0), Vector2(x, -5.2)]), 2.0, false, Color("fdf6d8"))
	_window(p, -2.3, -1.1, 0.75, 1.2)
	p.both(Pen.egg(Vector2(-2.3, -4.0), Vector2(0.72, 0.72), 16), Pen.PAPER, 1.5)
	p.line(Pen.at([-2.3, -4.0, -2.3, -4.5]), 1.4)
	p.line(Pen.at([-2.3, -4.0, -1.95, -3.85]), 1.4)
	p.both(Pen.curve(Pen.at([-3.85, -5.1, -3.1, -6.2, -2.3, -7.9, -1.5, -6.2, -0.75, -5.1, -2.3, -4.95]), true, 4), Pen.WATER, 1.6)
	p.dot(Vector2(-2.3, -8.05), 0.18, Color("e0aa3e"))


## A little steam engine and two carriages, going to the right.
static func _train(p: Pen, _n: int) -> void:
	for k in 2:
		var x := -5.2 + k * 2.4
		p.both(Pen.box(x, -0.4, 2.1, 1.3), Pen.GREEN if k == 0 else Pen.YELLOW, 1.4)
		p.both(Pen.curve(Pen.at([x - 0.15, -1.7, x + 1.05, -2.05, x + 2.25, -1.7]), true, 3), Pen.WOOD, 1.2)
		for w in 2:
			p.both(Pen.box(x + 0.35 + w * 0.8, -0.95, 0.5, 0.45), Pen.PAPER, 1.0)
	p.both(Pen.box(0.7, -0.4, 1.7, 1.0), Pen.RED, 1.5)
	p.both(Pen.box(-0.4, -0.4, 1.2, 1.9), Pen.RED, 1.5)
	p.both(Pen.box(-0.15, -1.2, 0.7, 0.7), Pen.YELLOW, 1.1)
	p.both(Pen.at([1.6, -1.4, 1.45, -2.1, 2.15, -2.1, 2.0, -1.4]), Pen.DARK, 1.3)
	p.both(Pen.at([2.4, -0.4, 3.0, -0.1, 2.4, -0.9]), Pen.DARK, 1.1)
	_smoke(p, Vector2(1.7, -2.3), 1.3)
	for x: float in [-4.6, -3.7, -2.2, -1.3, 0.1, 1.1, 1.9]:
		p.both(Pen.egg(Vector2(x, -0.3), Vector2(0.36, 0.36), 10), Pen.DARK, 1.1)


# ------------------------------------------------------------ round the village

## The playground's wooden rocket with its winding slide.
static func _playground(p: Pen, _n: int) -> void:
	_ground(p, -3.6, 4.0)
	# A swing beside it.
	p.line(Pen.at([-4.4, 0.0, -3.7, -2.7]), 1.8, false, Color("97643f"))
	p.line(Pen.at([-3.1, 0.0, -3.7, -2.7, -1.6, -2.6]), 1.8, false, Color("97643f"))
	p.line(Pen.at([-3.0, -2.6, -2.75, -0.8]), 1.0)
	p.line(Pen.at([-2.3, -2.6, -2.05, -0.8]), 1.0)
	p.line(Pen.at([-2.9, -0.78, -1.95, -0.75]), 2.4, false, Color("c2383c"))
	# The slide goes round behind and comes out in front.
	var out := Pen.curve(Pen.at([0.6, -3.7, 2.6, -3.5, 3.3, -2.7, 2.2, -2.0, 1.0, -1.9, 1.3, -1.0, 2.9, -0.5, 4.2, -0.3]), false, 6)
	p.line(out, 8.5 if not _tiny(p) else 5.0, false, Pen.INK)
	p.line(out, 5.8 if not _tiny(p) else 3.2, false, Color("d2454a"))
	for x: float in [-1.2, 0.9]:
		p.line(PackedVector2Array([Vector2(x * 1.15, 0.0), Vector2(x * 0.9, -3.7)]), 2.2, false, Color("97643f"))
	for k in 5:
		p.line(PackedVector2Array([Vector2(-1.25 + k * 0.05, -0.5 - k * 0.62), Vector2(0.95 - k * 0.03, -0.5 - k * 0.62)]), 1.2, false, Color("97643f"))
	var body := Pen.curve(Pen.at([-1.25, -3.3, -1.4, -4.8, -0.95, -6.4, -0.1, -7.9, 0.75, -6.4, 1.15, -4.8, 1.05, -3.3]), true, 4)
	p.both(body, Pen.PAPER, 1.7)
	p.both(Pen.curve(Pen.at([-0.98, -6.3, -0.6, -7.2, -0.1, -8.0, 0.4, -7.2, 0.78, -6.3, -0.1, -6.1]), true, 3), Pen.RED, 1.5)
	p.both(Pen.egg(Vector2(-0.12, -4.9), Vector2(0.55, 0.55), 14), Pen.DARK, 1.4)
	for side: float in [-1.0, 1.0]:
		p.both(PackedVector2Array([Vector2(-0.1 + side * 1.2, -4.6), Vector2(-0.1 + side * 2.0, -3.2), Vector2(-0.1 + side * 1.1, -3.3)]), Pen.LEAF, 1.4)
	_flag(p, Vector2(-0.1, -7.9), 1.3, Pen.YELLOW)


static func _bandstand(p: Pen, _n: int) -> void:
	p.both(Pen.at([-2.5, 0.0, -2.4, -0.8, 2.4, -0.8, 2.5, 0.0]), Pen.GREY)
	p.both(Pen.at([-0.7, 0.05, -0.6, -0.8, 0.6, -0.8, 0.7, 0.05]), Pen.WOOD, 1.2)
	p.line(Pen.at([-0.66, -0.4, 0.66, -0.4]), 1.0)
	for x: float in [-2.05, -0.8, 0.8, 2.05]:
		p.line(PackedVector2Array([Vector2(x, -0.8), Vector2(x, -3.2)]), 2.4, false, Color(Pen.INK, 0.9))
		p.line(PackedVector2Array([Vector2(x, -0.8), Vector2(x, -3.2)]), 1.2, false, Color("fdf6d8"))
	for side: float in [-1.0, 1.0]:
		p.line(PackedVector2Array([Vector2(side * 0.8, -1.55), Vector2(side * 2.1, -1.55)]), 1.5)
		for k in 4:
			p.line(PackedVector2Array([Vector2(side * (1.05 + k * 0.26), -0.8), Vector2(side * (1.05 + k * 0.26), -1.55)]), 0.9)
	# The roof in red and white, with its scallops.
	var foot := [-2.95, -1.75, -0.6, 0.6, 1.75, 2.95]
	for k in 5:
		var gore := PackedVector2Array([Vector2(0.0, -5.0), Vector2(foot[k], -3.2)])
		gore.append_array(Pen.arc(Vector2((foot[k] + foot[k + 1]) * 0.5, -3.2), Vector2((foot[k + 1] - foot[k]) * 0.5, 0.34), PI, 0.0, 5))
		p.fill(gore, Pen.RED if k % 2 == 0 else Pen.PAPER)
		p.line(gore, 1.2, true)
	p.line(Pen.at([-2.95, -3.2, 0.0, -5.0, 2.95, -3.2]), 1.7)
	p.both(Pen.egg(Vector2(0.0, -5.25), Vector2(0.24, 0.3), 8), Pen.YELLOW, 1.1)


## The hedge maze, seen half from above.
static func _maze(p: Pen, _n: int) -> void:
	p.fill(Pen.egg(Vector2(0.0, -0.5), Vector2(3.6, 2.35), 22), Pen.YELLOW)
	# Rings of hedge with a gap in each, the ones at the back first.
	for ring: Array in [[3.5, 2.2, 0.5, 0.0], [2.3, 1.35, 3.6, 0.25], [1.15, 0.6, 1.2, 0.5]]:
		var outer := Vector2(ring[0], ring[1])
		var wall := PackedVector2Array()
		for k in 15:
			wall.append(Vector2(0.0, -0.5) + Vector2.from_angle(float(ring[2]) + 0.32 + k * (TAU - 0.64) / 14.0) * outer)
		p.line(wall, 0.62 * p.size / p.fine + 2.4, false, Pen.INK)
		p.line(wall, 0.62 * p.size / p.fine, false, Color("41805f"))
		p.line(Pen.moved(wall, Vector2(-0.05, -0.2)), 0.36 * p.size / p.fine, false, Color("86bd84"))
	p.both(Pen.box(-0.22, -0.35, 0.44, 0.5), Pen.GREY, 1.1)
	p.both(Pen.egg(Vector2(0.0, -0.9), Vector2(0.42, 0.2), 10), Pen.PAPER, 1.1)


static func _statue(p: Pen, _n: int) -> void:
	p.both(Pen.box(-0.8, 0.0, 1.6, 1.0), Pen.GREY)
	p.both(Pen.curve(Pen.at([-0.45, -1.0, -0.5, -2.0, -0.35, -2.35, -0.55, -3.1, -0.15, -2.8, 0.15, -2.8, 0.55, -3.1, 0.38, -2.35, 0.5, -2.0, 0.45, -1.0]), true, 3), Pen.GREY, 1.4)
	p.line(Pen.egg(Vector2(0.0, -2.5), Vector2(0.78, 0.75), 16), 1.1, true)


static func _duck(p: Pen, n: int) -> void:
	p.both(Pen.curve(Pen.at([-1.1, -0.65, -0.7, -0.15, 0.5, -0.1, 0.75, -0.6, 0.55, -0.95, 0.8, -1.45, 0.35, -1.75, 0.0, -1.35, 0.05, -0.85, -0.6, -0.7]), true, 4), Pen.PAPER if n % 2 == 0 else Pen.WOOD, 1.3)
	p.both(Pen.at([0.75, -1.45, 1.2, -1.3, 0.72, -1.2]), Pen.YELLOW, 1.0)
	p.dot(Vector2(0.45, -1.42), 0.09)
	p.line(Pen.at([-1.5, 0.1, 1.2, 0.12]), 1.0, false, Color("4f8f9c"))


static func _goal(p: Pen, _n: int) -> void:
	p.fill(Pen.at([-2.0, 0.0, -2.0, -1.95, 2.0, -1.95, 2.0, 0.0]), [Color("fdf6d8"), Color("dfe3c4")], Vector2.DOWN, true)
	for k in 5:
		p.line(PackedVector2Array([Vector2(-1.35 + k * 0.68, -1.9), Vector2(-1.35 + k * 0.68, -0.05)]), 0.7, false, Color(Pen.INK, 0.45))
	for k in 2:
		p.line(PackedVector2Array([Vector2(-1.95, -0.62 - k * 0.65), Vector2(1.95, -0.62 - k * 0.65)]), 0.7, false, Color(Pen.INK, 0.45))
	p.line(Pen.at([-2.0, 0.0, -2.0, -1.95, 2.0, -1.95, 2.0, 0.0]), 3.4)
	p.line(Pen.at([-2.0, 0.0, -2.0, -1.95, 2.0, -1.95, 2.0, 0.0]), 1.6, false, Color("fdf6d8"))
	p.both(Pen.egg(Vector2(0.7, 0.35), Vector2(0.55, 0.55), 14), Pen.PAPER, 1.4)
	p.fill(Pen.egg(Vector2(0.7, 0.35), Vector2(0.2, 0.2), 6), Pen.DARK)


## The captain's ship: it lies in the grass and leans.
static func _ship(p: Pen, _n: int) -> void:
	var tilt := Transform2D(-0.10, Vector2.ZERO)
	var put := func(list: Array) -> PackedVector2Array: return tilt * Pen.at(list)
	p.line(put.call([0.3, -1.6, 0.4, -8.9]), 2.8, false, Color("7f5136"))
	p.line(put.call([0.4, -8.6, -3.5, -2.3]), 0.8)
	p.line(put.call([0.4, -8.6, 5.4, -3.6]), 0.8)
	# The striped sail with the fish bone and its patches.
	var sail := tilt * Pen.curve(Pen.at([-1.6, -5.7, 0.4, -5.85, 2.5, -5.7, 2.85, -4.4, 2.4, -3.1, 0.4, -2.85, -1.6, -3.0, -1.9, -4.4]), true, 3)
	p.both(sail, Pen.PAPER, 1.6)
	for x: float in [-1.2, 0.35, 1.9]:
		p.fill(put.call([x - 0.25, -5.6, x + 0.25, -5.6, x + 0.27, -3.05, x - 0.25, -3.05]), Pen.ROSE)
	p.line(put.call([-0.7, -4.35, 1.5, -4.4]), 1.8, false, Color("43291f"))
	for x: float in [0.0, 0.45, 0.9]:
		p.line(put.call([x, -4.85 + x * 0.12, x + 0.05, -3.9 - x * 0.12]), 1.5, false, Color("43291f"))
	p.dot(tilt * Vector2(-0.85, -4.35), 0.3, Color("43291f"))
	p.line(put.call([1.5, -4.4, 2.0, -4.8]), 1.6, false, Color("43291f"))
	p.line(put.call([1.5, -4.4, 2.0, -4.0]), 1.6, false, Color("43291f"))
	p.both(put.call([1.7, -5.5, 2.4, -5.55, 2.5, -4.95, 1.8, -4.9]), Pen.RED, 1.1)
	p.both(put.call([-1.6, -3.9, -0.95, -3.95, -0.9, -3.3, -1.5, -3.25]), Pen.BLUE, 1.1)
	p.line(put.call([-1.9, -5.8, 2.8, -5.85]), 2.2, false, Color("5f3b2b"))
	# The crow's nest is half a barrel, and over it flies the flag.
	p.both(put.call([-0.95, -7.3, -0.65, -6.35, 1.45, -6.35, 1.75, -7.35]), Pen.WOOD, 1.6)
	p.line(put.call([-0.85, -7.0, 1.65, -7.05]), 1.5, false, Color("e0aa3e"))
	p.line(put.call([0.4, -8.3, 0.42, -10.0]), 1.6, false, Color("7f5136"))
	p.both(tilt * Pen.curve(Pen.at([0.42, -10.0, 1.1, -10.2, 2.4, -9.9, 1.9, -9.5, 2.3, -9.0, 1.1, -9.3, 0.42, -9.1]), true, 2), Pen.PLUM, 1.3)
	p.line(put.call([0.8, -9.6, 1.6, -9.6]), 1.5, false, Color("fdf6d8"))
	# The bowsprit.
	p.line(put.call([3.2, -2.9, 5.5, -3.7]), 2.4, false, Color("5f3b2b"))
	# The hull.
	var hull := tilt * Pen.curve(Pen.at([-3.9, -2.6, -3.3, -1.0, -2.0, 0.3, 1.8, 0.5, 3.4, -0.9, 4.4, -3.3, 3.2, -2.55, 0.0, -1.95, -2.6, -2.2]), true, 4)
	p.both(hull, Pen.BOARD, 1.8)
	p.line(tilt * Pen.curve(Pen.at([-3.75, -2.45, -2.4, -2.05, 0.0, -1.8, 3.1, -2.35, 4.2, -3.05]), false, 5), 2.6, false, Color("e0aa3e"))
	p.line(tilt * Pen.curve(Pen.at([-3.5, -1.7, 0.0, -1.2, 3.7, -1.9]), false, 5), 1.1)
	p.line(tilt * Pen.curve(Pen.at([-2.8, -0.7, 0.0, -0.35, 3.2, -0.9]), false, 5), 0.9, false, Color(Pen.INK, 0.6))
	for x: float in [-1.7, 0.1, 1.9]:
		p.both(Pen.egg(tilt * Vector2(x, -0.95 - absf(x) * 0.08), Vector2(0.32, 0.32), 10), Pen.YELLOW, 1.2)
	if not _tiny(p):
		for x: float in [-2.6, -1.2, 0.4, 2.0, 3.2]:
			_blades(p, Vector2(x, 0.75), 0.75)
	else:
		_ground(p, -3.0, 3.4)


# ------------------------------------------------------------ meadow, farm, mill

static func _oak(p: Pen, _n: int) -> void:
	_ground(p, -1.9, 2.2)
	p.both(Pen.curve(Pen.at([-1.3, 0.05, -0.75, -0.9, -0.7, -2.6, -1.9, -4.2, 0.0, -4.8, 2.1, -4.2, 0.75, -2.7, 0.7, -0.9, 1.4, 0.05]), true, 4), Pen.BOARD, 1.7)
	var crown := p.cloud(Vector2(0.0, -5.6), Vector2(4.6, 3.0), 11, 0.17)
	p.both(crown, Pen.LEAF, 1.8)
	p.glaze(p.cloud(Vector2(1.5, -4.5), Vector2(2.7, 1.6), 7, 0.2), Color(0.12, 0.34, 0.27, 0.25))
	for spot: Vector2 in [Vector2(-2.6, -6.2), Vector2(-0.6, -7.0), Vector2(1.7, -6.5), Vector2(-1.4, -4.9), Vector2(2.6, -5.0), Vector2(0.5, -5.6)]:
		p.line(Pen.arc(spot, Vector2(0.75, 0.55), PI * 1.05, PI * 1.9, 6), 1.1)
	# The swing on its branch.
	p.line(Pen.at([-2.6, -3.3, -2.5, -0.95]), 1.0)
	p.line(Pen.at([-1.9, -3.2, -1.85, -0.95]), 1.0)
	p.line(Pen.at([-2.7, -0.92, -1.65, -0.9]), 2.2, false, Color("c2383c"))


static func _haystack(p: Pen, _n: int) -> void:
	p.both(Pen.curve(Pen.at([-1.6, 0.0, -1.45, -1.3, -0.5, -2.4, 0.5, -2.4, 1.45, -1.3, 1.6, 0.0]), true, 4), Pen.YELLOW, 1.5)
	for k in 5:
		p.line(PackedVector2Array([Vector2(-1.0 + k * 0.5, -1.3 - 0.4 * sin(k * 0.8)), Vector2(-1.15 + k * 0.58, -0.4)]), 0.9, false, Color("97643f"))
	p.line(Pen.at([1.0, -1.0, 2.0, -2.9]), 1.5, false, Color("7f5136"))


static func _barn(p: Pen, _n: int) -> void:
	_ground(p, -3.2, 5.0)
	_house(p, -3.0, 4.0, 2.8, 2.3, 3.4, Pen.OCHRE, Pen.GREY, 0.2)
	# White corners and a door with a cross.
	for x: float in [-2.92, 0.9]:
		p.line(PackedVector2Array([Vector2(x, 0.0), Vector2(x, -2.7)]), 2.2, false, Color("fdf6d8"))
	p.both(Pen.box(-2.0, 0.0, 2.0, 2.2), Pen.OCHRE, 1.4)
	p.line(Pen.at([-2.0, 0.0, 0.0, -2.2]), 1.6, false, Color("fdf6d8"))
	p.line(Pen.at([-2.0, -2.2, 0.0, 0.0]), 1.6, false, Color("fdf6d8"))
	p.line(Pen.box(-2.0, 0.0, 2.0, 2.2), 1.6, true, Color("fdf6d8"))
	p.both(Pen.box(-1.4, -3.0, 0.8, 0.9), Pen.DARK, 1.2)
	_window(p, 2.6, -1.3, 0.6, 0.7)


static func _farmhouse(p: Pen, _n: int) -> void:
	_ground(p, -2.3, 4.0)
	_chimney(p, 2.0, -3.6, Pen.GREY)
	_house(p, -2.0, 3.0, 2.1, 1.6, 2.6, Pen.YELLOW, Pen.RED)
	# Ears on the gable, for a cat lives there.
	for x: float in [-1.0, 0.05]:
		p.both(Pen.at([x - 0.28, -2.9, x + (-0.12 if x < -0.5 else 0.12), -3.75, x + 0.3, -2.95]), Pen.RED, 1.3)
	_door(p, -0.5, 0.9, 1.6, Pen.LEAF)
	_window(p, -1.5, -0.8, 0.6, 0.7)
	_window(p, 0.55, -0.8, 0.6, 0.7)
	_window(p, 2.3, -1.15, 0.6, 0.7)


static func _sheep(p: Pen, _n: int) -> void:
	for x: float in [-0.6, -0.25, 0.4, 0.7]:
		p.line(PackedVector2Array([Vector2(x, -0.6), Vector2(x, 0.0)]), 1.8)
	p.both(p.cloud(Vector2(0.0, -1.1), Vector2(1.05, 0.68), 9, 0.2), Pen.PAPER, 1.3)
	p.both(Pen.egg(Vector2(1.0, -1.35), Vector2(0.36, 0.42), 10), Pen.DARK, 1.1)
	p.dot(Vector2(1.1, -1.42), 0.07, Color("fdf6d8"))


static func _cow(p: Pen, _n: int) -> void:
	for x: float in [-1.1, -0.7, 0.6, 1.0]:
		p.line(PackedVector2Array([Vector2(x, -0.8), Vector2(x, 0.0)]), 2.2)
	p.both(Pen.curve(Pen.at([-1.35, -0.75, -1.4, -1.8, 0.0, -1.95, 1.2, -1.9, 1.3, -0.8, 0.0, -0.6]), true, 4), Pen.PAPER, 1.5)
	p.fill(Pen.egg(Vector2(-0.5, -1.4), Vector2(0.5, 0.4), 9), Pen.DARK)
	p.fill(Pen.egg(Vector2(0.6, -1.65), Vector2(0.35, 0.25), 9), Pen.DARK)
	p.both(Pen.curve(Pen.at([1.0, -2.3, 1.15, -1.4, 1.7, -1.1, 2.1, -1.45, 1.8, -2.35]), true, 3), Pen.PAPER, 1.4)
	p.fill(Pen.egg(Vector2(1.75, -1.35), Vector2(0.32, 0.24), 9), Pen.ROSE)
	p.dot(Vector2(1.45, -1.95), 0.08)
	p.line(Pen.at([1.05, -2.3, 0.85, -2.6]), 1.5)
	p.line(Pen.at([1.75, -2.35, 1.95, -2.65]), 1.5)
	p.line(Pen.curve(Pen.at([-1.38, -1.7, -1.75, -1.3, -1.65, -0.8]), false, 4), 1.2)


## `n` rails of a fence.
static func _fence(p: Pen, n: int) -> void:
	var many := maxi(3, n)
	for y: float in [-0.35, -0.75]:
		p.line(PackedVector2Array([Vector2(0.0, y), Vector2((many - 1) * 1.1, y - 0.05)]), 1.6, false, Color("97643f"))
	for k in many:
		p.line(PackedVector2Array([Vector2(k * 1.1, 0.1), Vector2(k * 1.1, -1.0)]), 2.2, false, Color("7f5136"))


static func _windmill(p: Pen, _n: int) -> void:
	_ground(p, -3.6, 3.6)
	_chimney(p, 1.9, -2.9, Pen.GREY)
	# The white tower grows out of the roof of the bakery.
	p.both(Pen.at([-1.6, -2.6, -1.15, -6.2, 1.15, -6.2, 1.6, -2.6]), Pen.PAPER, 1.7)
	var side := Pen.at([0.75, -2.6, 0.5, -6.2, 1.15, -6.2, 1.6, -2.6])
	p.glaze(side, SHADE)
	p.hatch(side, 5.0, 1.75)
	p.both(Pen.egg(Vector2(-0.35, -4.5), Vector2(0.4, 0.42), 12), Pen.YELLOW, 1.2)
	p.both(Pen.at([-1.75, -3.5, -1.65, -3.8, 1.65, -3.8, 1.75, -3.5]), Pen.WOOD, 1.2)
	p.both(Pen.box(-2.9, 0.0, 5.8, 1.9), Pen.PAPER, 1.6)
	p.both(Pen.at([-3.35, -1.75, -2.5, -3.3, 2.5, -3.3, 3.35, -1.75]), Pen.RED, 1.6)
	if not _tiny(p):
		for k in 2:
			p.line(PackedVector2Array([Vector2(-3.0 + k * 0.28, -2.25 - k * 0.5), Vector2(3.0 - k * 0.28, -2.25 - k * 0.5)]), 0.8, false, Color(Pen.INK, 0.45))
	_door(p, 0.0, 1.15, 1.55)
	_window(p, -1.85, -0.55, 0.75, 0.75)
	_window(p, 1.85, -0.55, 0.75, 0.75)
	p.both(Pen.curve(Pen.at([-1.5, -6.05, -1.1, -7.1, 0.0, -7.8, 1.1, -7.1, 1.5, -6.05, 0.0, -5.9]), true, 4), Pen.RED, 1.6)
	var hub := Vector2(-0.1, -6.6)
	for k in 4:
		var along := Vector2.from_angle(0.42 + k * PI * 0.5)
		var across := along.orthogonal()
		var sail := PackedVector2Array([hub + along * 1.0, hub + along * 3.9, hub + along * 3.9 + across * 1.1, hub + along * 1.0 + across * 0.9])
		p.both(sail, Pen.PAPER if k % 2 == 0 else Pen.ROSE, 1.3)
		if not _tiny(p):
			for i in 3:
				var out := hub + along * (1.7 + i * 0.72)
				p.line(PackedVector2Array([out, out + across]), 0.8)
			p.line(PackedVector2Array([hub + along * 1.0 + across * 0.48, hub + along * 3.9 + across * 0.52]), 0.8)
		p.line(PackedVector2Array([hub, hub + along * 4.0]), 2.2, false, Color("7f5136"))
	p.dot(hub, 0.3, Color("c2383c"))


static func _balloon(p: Pen, _n: int) -> void:
	p.line(Pen.curve(Pen.at([0.0, -2.2, 0.5, -1.2, 0.2, 0.0]), false, 5), 1.0)
	for side: float in [-1.0, 1.0]:
		p.line(PackedVector2Array([Vector2(side * 0.95, -4.2), Vector2(side * 0.5, -2.9)]), 1.0)
	p.both(Pen.at([-0.6, -2.9, -0.45, -2.15, 0.45, -2.15, 0.6, -2.9]), Pen.WOOD, 1.4)
	var skin := func(from: float, to: float) -> PackedVector2Array:
		var list := PackedVector2Array()
		for k in 9:
			var a := PI * k / 8.0
			list.append(Vector2(sin(a) * from * 2.0, -6.3 - cos(a) * 2.1 + (0.0 if a < PI * 0.5 else 0.25 * (a - PI * 0.5))))
		for k in 9:
			var a := PI * (8 - k) / 8.0
			list.append(Vector2(sin(a) * to * 2.0, -6.3 - cos(a) * 2.1 + (0.0 if a < PI * 0.5 else 0.25 * (a - PI * 0.5))))
		return list
	_ears(p, Vector2(0.0, -8.1), 1.15, 0.75, Pen.PAPER)
	var edges := [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]
	var paints := [Pen.PAPER, Pen.RED, Pen.YELLOW, Pen.RED, Pen.PAPER]
	for k in 5:
		var gore: PackedVector2Array = skin.call(edges[k], edges[k + 1])
		p.fill(gore, paints[k])
		p.line(gore, 1.1, true)
	for side: float in [-1.0, 1.0]:
		p.dot(Vector2(side * 0.7, -6.6), 0.17)
	p.line(Pen.arc(Vector2(-0.18, -6.2), Vector2(0.18, 0.16), 0.0, PI, 5), 1.2)
	p.line(Pen.arc(Vector2(0.18, -6.2), Vector2(0.18, 0.16), 0.0, PI, 5), 1.2)


# ------------------------------------------------------------ the lake and the camp

static func _lighthouse(p: Pen, _n: int) -> void:
	p.both(p.cloud(Vector2(0.0, 0.0), Vector2(2.0, 0.55), 7, 0.2), Pen.GREY, 1.4)
	var wide := func(y: float) -> float: return lerpf(1.0, 0.62, -y / 4.6)
	for k in 5:
		var y := -0.2 - k * 0.88
		p.both(PackedVector2Array([Vector2(-wide.call(y), y), Vector2(-wide.call(y - 0.88), y - 0.88), Vector2(wide.call(y - 0.88), y - 0.88), Vector2(wide.call(y), y)]), Pen.RED if k % 2 == 0 else Pen.PAPER, 1.3)
	p.glaze(Pen.at([0.4, -0.2, 0.25, -4.6, 0.62, -4.6, 1.0, -0.2]), SHADE)
	p.both(Pen.box(-0.85, -4.6, 1.7, 0.2), Pen.DARK, 1.1)
	p.both(Pen.box(-0.5, -4.8, 1.0, 0.85), Pen.YELLOW, 1.3)
	p.both(Pen.at([-0.75, -5.6, 0.0, -6.35, 0.75, -5.6]), Pen.RED, 1.4)
	for ray: Array in [[-0.9, -5.3, -2.4, -5.8], [-0.9, -5.1, -2.3, -4.9], [0.9, -5.3, 2.4, -5.8], [0.9, -5.1, 2.3, -4.9]]:
		p.line(Pen.at(ray), 1.6, false, Color("e0aa3e"))


static func _sauna(p: Pen, _n: int) -> void:
	_chimney(p, 1.2, -2.7, Pen.GREY)
	_house(p, -1.9, 2.6, 1.7, 1.3, 1.9, Pen.WOOD, Pen.LEAF)
	if not _tiny(p):
		for k in 4:
			p.line(PackedVector2Array([Vector2(-1.9, -0.4 - k * 0.38), Vector2(0.7, -0.4 - k * 0.38)]), 0.8, false, Color(Pen.INK, 0.5))
	_door(p, -0.95, 0.8, 1.35, Pen.RED)
	_window(p, 0.15, -0.7, 0.5, 0.5)


## A jetty with a boat at its end, from the shore on the left out into the water.
static func _jetty(p: Pen, _n: int) -> void:
	for x: float in [0.8, 2.2, 3.6]:
		p.line(PackedVector2Array([Vector2(x, 0.1), Vector2(x, 0.9)]), 2.0, false, Color("7f5136"))
	p.both(Pen.at([0.0, 0.1, 0.25, -0.5, 4.2, -0.5, 4.0, 0.1]), Pen.WOOD, 1.4)
	for k in 6:
		p.line(PackedVector2Array([Vector2(0.65 + k * 0.6, 0.08), Vector2(0.8 + k * 0.58, -0.48)]), 0.9)


static func _boat(p: Pen, _n: int) -> void:
	p.both(Pen.curve(Pen.at([-1.6, -0.75, -1.0, 0.0, 0.9, 0.0, 1.7, -0.85, 0.0, -0.5]), true, 4), Pen.RED, 1.5)
	p.line(Pen.at([-0.6, -1.1, 0.7, 0.35]), 1.6, false, Color("7f5136"))
	p.line(Pen.at([-1.9, 0.2, -0.9, 0.28]), 1.0, false, Color("4f8f9c"))
	p.line(Pen.at([1.0, 0.25, 2.1, 0.15]), 1.0, false, Color("4f8f9c"))


static func _parasol(p: Pen, _n: int) -> void:
	p.line(Pen.at([0.15, 0.0, -0.25, -2.4]), 1.8, false, Color("7f5136"))
	var top := Vector2(-0.3, -3.0)
	for k in 4:
		var a := Vector2(-2.0 + k * 0.85, -1.75 + 0.1 * k)
		var b := Vector2(-2.0 + (k + 1) * 0.85, -1.75 + 0.1 * (k + 1))
		var bend := func(q: Vector2) -> Vector2: return q.lerp(top, 0.5) + Vector2((q.x - top.x) * 0.16, -0.22)
		var shape := PackedVector2Array([top, bend.call(a), a, (a + b) * 0.5 + Vector2(0.0, 0.16), b, bend.call(b)])
		p.fill(shape, Pen.YELLOW if k % 2 == 0 else Pen.RED)
		p.line(shape, 1.1, true)
	p.both(Pen.at([0.7, 0.1, 1.9, 0.15, 2.3, -0.3, 1.1, -0.35]), Pen.BLUE, 1.1)


static func _tents(p: Pen, _n: int) -> void:
	_ground(p, -4.4, 4.2)
	var white := Color("fdf6d8")
	# The totem pole of cats behind.
	p.both(Pen.box(-0.62, -0.5, 0.95, 1.2), Pen.BLUE, 1.3)
	p.both(Pen.box(-0.68, -1.7, 1.05, 1.2), Pen.RED, 1.3)
	for side: float in [-1.0, 1.0]:
		p.both(Pen.at([-0.15 + side * 0.4, -3.3, -0.15 + side * 1.45, -4.0, -0.15 + side * 1.3, -3.1, -0.15 + side * 0.4, -2.95]), Pen.BLUE, 1.1)
	p.both(Pen.at([-0.7, -2.9, -0.72, -4.4, -0.45, -3.95, 0.15, -3.95, 0.42, -4.4, 0.4, -2.9]), Pen.YELLOW, 1.4)
	for x: float in [-0.42, 0.12]:
		p.dot(Vector2(x, -3.45), 0.09)
		p.dot(Vector2(x, -2.3), 0.08, white)
	# The white one with a band round it, on the right.
	p.both(Pen.at([0.9, 0.0, 2.45, -3.6, 4.0, 0.0]), Pen.PAPER, 1.6)
	p.fill(Pen.at([1.59, -1.6, 1.85, -2.2, 3.05, -2.2, 3.31, -1.6]), Pen.RED)
	p.line(Pen.at([1.59, -1.6, 1.95, -2.1, 2.2, -1.62, 2.45, -2.1, 2.7, -1.62, 2.95, -2.1, 3.31, -1.6]), 1.3, false, white)
	p.line(Pen.at([2.2, -4.15, 2.5, -3.5]), 1.4)
	p.line(Pen.at([2.75, -4.15, 2.4, -3.5]), 1.4)
	p.both(Pen.at([2.0, 0.0, 2.45, -1.35, 2.9, 0.0]), Pen.DARK, 1.1)
	# The striped one in front, with its blue door.
	p.both(Pen.at([-2.9, 0.35, -1.75, -2.2, 0.55, -2.35, 1.5, 0.15]), Pen.YELLOW, 1.6)
	for k in 3:
		var t := 0.25 + k * 0.25
		p.line(PackedVector2Array([Vector2(-1.75, -2.2).lerp(Vector2(0.55, -2.35), t), Vector2(-2.9, 0.35).lerp(Vector2(1.5, 0.15), t + 0.05)]), 2.4, false, white)
	p.line(Pen.at([-2.85, 0.22, 1.45, 0.02]), 2.0, false, Color("c0392f"))
	p.both(Pen.at([-4.1, 0.1, -1.75, -2.2, -2.9, 0.35]), Pen.BLUE, 1.5)


static func _campfire(p: Pen, _n: int) -> void:
	p.line(Pen.at([-0.9, 0.1, 0.8, -0.35]), 2.6, false, Color("7f5136"))
	p.line(Pen.at([-0.8, -0.35, 0.9, 0.1]), 2.6, false, Color("7f5136"))
	p.both(Pen.curve(Pen.at([-0.6, -0.3, -0.75, -1.0, -0.3, -1.3, -0.1, -2.1, 0.35, -1.35, 0.7, -1.0, 0.55, -0.3]), true, 4), Pen.YELLOW, 1.4)
	p.fill(Pen.curve(Pen.at([-0.25, -0.3, -0.3, -0.8, 0.0, -1.3, 0.3, -0.8, 0.25, -0.3]), true, 3), Pen.RED)
	_smoke(p, Vector2(0.1, -2.3))


## Two humps, a tail and a head with ears: something lives in the lake.
static func _monster(p: Pen, _n: int) -> void:
	var fur: Array = [Color("8fc0a8"), Color("3f8478")]
	var ripple := Color("4f8f9c")
	p.both(Pen.curve(Pen.at([3.5, 0.0, 3.55, -1.2, 4.2, -1.9, 4.9, -1.5, 4.6, -1.1, 4.25, -1.2, 4.1, -0.7, 4.2, 0.0]), true, 4), fur, 1.5)
	for hump: Array in [[1.9, 0.95, 1.05], [-0.15, 1.15, 1.5]]:
		var shape := Pen.arc(Vector2(hump[0], 0.0), Vector2(hump[1], hump[2]), PI, TAU, 10)
		p.both(shape, fur, 1.5)
		for k in 3:
			var a := PI * (1.32 + k * 0.18)
			p.line(PackedVector2Array([Vector2(hump[0], 0.0) + Vector2.from_angle(a) * Vector2(hump[1], hump[2]) * 0.97, Vector2(hump[0], 0.0) + Vector2.from_angle(a) * Vector2(hump[1], hump[2]) * 0.68]), 1.6, false, Color("2f6660"))
	# The neck and the head.
	p.both(Pen.curve(Pen.at([-3.1, 0.05, -2.9, -1.1, -3.1, -2.0, -1.9, -2.2, -1.75, -1.0, -1.55, 0.05]), true, 4), fur, 1.5)
	for ear: Array in [[-3.7, -3.0, -3.75, -4.15, -2.85, -3.55], [-2.2, -3.55, -1.45, -4.2, -1.35, -3.05]]:
		p.both(Pen.at(ear), fur, 1.5)
	p.both(Pen.curve(Pen.at([-3.9, -2.6, -3.3, -3.5, -2.5, -3.7, -1.65, -3.5, -1.15, -2.65, -1.7, -1.85, -2.5, -1.65, -3.35, -1.85]), true, 4), fur, 1.7)
	p.dot(Vector2(-3.0, -2.85), 0.17)
	p.dot(Vector2(-2.05, -2.85), 0.17)
	p.both(Pen.at([-2.68, -2.5, -2.35, -2.5, -2.52, -2.3]), Pen.ROSE, 1.0)
	p.line(Pen.curve(Pen.at([-3.05, -2.3, -2.75, -2.05, -2.52, -2.28, -2.3, -2.05, -1.98, -2.3]), false, 4), 1.2)
	for side: float in [-1.0, 1.0]:
		for k in 2:
			p.line(PackedVector2Array([Vector2(-2.52 + side * 0.85, -2.35 + k * 0.22), Vector2(-2.52 + side * 1.75, -2.55 + k * 0.42)]), 0.9)
	for wave: Array in [[-4.3, 0.15, -1.2, 0.2], [-1.0, 0.12, 0.9, 0.15], [1.1, 0.12, 2.9, 0.14], [3.2, 0.12, 4.9, 0.1]]:
		p.line(Pen.at(wave), 1.6, false, ripple)


static func _waves(p: Pen, _n: int) -> void:
	p.line(Pen.curve(Pen.at([-0.9, 0.0, -0.45, -0.3, 0.0, 0.0, 0.45, -0.3, 0.9, 0.0]), false, 4), 1.2, false, Color("4f8f9c"))


static func _lily(p: Pen, _n: int) -> void:
	p.both(Pen.egg(Vector2.ZERO, Vector2(0.75, 0.42), 11), Pen.GREEN, 1.1)
	p.both(Pen.at([-0.3, -0.15, -0.35, -0.55, 0.0, -0.35, 0.3, -0.6, 0.35, -0.15]), Pen.ROSE, 1.0)


# ------------------------------------------------------------ in the forests

static func _spruce(p: Pen, n: int) -> void:
	var high: float = [6.4, 5.4, 7.2, 4.4][n % 4]
	var half: float = [1.75, 1.7, 1.9, 1.4][n % 4]
	p.line(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, -1.0)]), 2.4 if not _tiny(p) else 1.8, false, Color("7f5136"))
	var tiers := 4 if high > 5.0 else 3
	var right := PackedVector2Array([Vector2(0.05 * (n % 3 - 1), -high)])
	var left := PackedVector2Array()
	for k in tiers:
		var t := float(k + 1) / tiers
		var y := lerpf(-high, -0.75, t) + 0.12 * sin(n * 2.3 + k)
		var out := half * (0.34 + 0.66 * t)
		right.append(Vector2(out, y + 0.12))
		left.append(Vector2(-out, y + 0.1))
		if k < tiers - 1:
			right.append(Vector2(out * 0.5, y - 0.12))
			left.append(Vector2(-out * 0.5, y - 0.14))
	var hem := PackedVector2Array([Vector2(half * 0.45, -0.52), Vector2(0.0, -0.72), Vector2(-half * 0.42, -0.5)])
	left.reverse()
	var shape := right + hem + left
	p.both(shape, Pen.SPRUCE, 1.5)
	var dark := right + PackedVector2Array([Vector2(half * 0.45, -0.52), Vector2(half * 0.12, -0.7)])
	p.glaze(dark, Color(0.08, 0.26, 0.24, 0.2))
	if not _tiny(p):
		for k in tiers:
			var y := lerpf(-high * 0.86, -1.2, float(k) / (tiers - 1))
			var out := half * 0.3 * (0.4 + float(k) / tiers)
			p.line(PackedVector2Array([Vector2(-out - 0.1, y + 0.14), Vector2(-out * 0.3, y - 0.12)]), 0.9, false, Color("1f4b3d"))
			p.line(PackedVector2Array([Vector2(out * 0.5, y + 0.22), Vector2(out * 1.3, y + 0.42)]), 0.9, false, Color("1f4b3d"))


static func _tree(p: Pen, n: int) -> void:
	var high: float = [3.5, 3.0, 3.9, 3.2][n % 4]
	p.both(Pen.curve(Pen.at([-0.42, 0.03, -0.19, -0.35, -0.15, -high * 0.55, 0.17, -high * 0.55, 0.22, -0.35, 0.46, 0.03]), true, 3), Pen.BOARD, 1.2)
	var paint: Array = [Pen.LEAF, Pen.GREEN, Pen.LEAF, [Color("b4cf82"), Color("6f9f5a")]][n % 4]
	var middle := Vector2(0.0, -high)
	var half := Vector2(1.65, 1.5) * ([1.0, 0.9, 1.1, 0.95][n % 4] as float)
	p.both(p.cloud(middle, half, 7 + n % 2, 0.18), paint, 1.5)
	p.glaze(p.cloud(middle + half * Vector2(0.32, 0.3), half * 0.62, 6, 0.2), Color(0.12, 0.34, 0.27, 0.22))
	if not _tiny(p):
		p.line(Pen.arc(middle + half * Vector2(-0.35, -0.2), half * 0.34, PI * 1.0, PI * 1.8, 5), 1.0)
		p.line(Pen.arc(middle + half * Vector2(0.3, 0.12), half * 0.3, PI * 1.1, PI * 1.9, 5), 1.0)


static func _apple(p: Pen, n: int) -> void:
	_tree(p, n)
	for spot: Vector2 in [Vector2(-0.8, -2.9), Vector2(0.1, -3.7), Vector2(0.7, -2.8), Vector2(-0.1, -2.5), Vector2(-0.6, -3.8)]:
		p.dot(spot, 0.2, Color("c2383c"))


static func _birch(p: Pen, n: int) -> void:
	var high: float = [4.9, 5.6, 4.4][n % 3]
	var lean: float = [0.15, -0.2, 0.3][n % 3]
	var trunk := Pen.at([-0.2, 0.0, -0.12 + lean, -high * 0.8, 0.14 + lean, -high * 0.8, 0.22, 0.0])
	var crown := p.cloud(Vector2(lean * 1.3, -high * 0.72), Vector2(1.15, high * 0.36), 8, 0.17)
	p.both(crown, [Color("c6dc8c"), Color("7fae62")], 1.4)
	p.glaze(p.cloud(Vector2(lean * 1.3 + 0.4, -high * 0.62), Vector2(0.65, high * 0.22), 6, 0.2), Color(0.2, 0.38, 0.2, 0.2))
	p.both(trunk, Pen.PAPER, 1.3)
	for k in (4 if not _tiny(p) else 2):
		var y := -high * (0.12 + 0.16 * k)
		p.line(PackedVector2Array([Vector2(-0.15 + lean * 0.2 * k, y), Vector2(0.06 + lean * 0.2 * k, y - 0.05)]), 1.7)


static func _pine(p: Pen, n: int) -> void:
	var lean: float = [0.5, -0.45, 0.2][n % 3]
	var high: float = [5.8, 5.2, 6.3][n % 3]
	p.line(Pen.curve(PackedVector2Array([Vector2.ZERO, Vector2(lean * 0.2, -high * 0.45), Vector2(lean, -high * 0.9)]), false, 5), 3.4 if not _tiny(p) else 2.0, false, Color("a8623f"))
	for puff: Array in [[lean - 0.9, -high * 0.72, 1.0, 0.45], [lean + 0.85, -high * 0.8, 1.0, 0.45], [lean, -high * 0.96, 1.35, 0.62]]:
		p.both(p.cloud(Vector2(puff[0], puff[1]), Vector2(puff[2], puff[3]), 6, 0.2), Pen.PINE, 1.4)


## A tree of the magic forest: its branch winds into a spiral.
static func _magic(p: Pen, n: int) -> void:
	var flip := -1.0 if n % 2 == 1 else 1.0
	var high: float = [4.6, 3.9, 5.2][n % 3]
	var trunk := Pen.curve(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3 * flip, -high * 0.3), Vector2(-0.15 * flip, -high * 0.6), Vector2(0.4 * flip, -high * 0.85)]), false, 5)
	p.line(trunk, 4.0 if not _tiny(p) else 2.4, false, Color("5e4a72"))
	var paint: Array = [Pen.VIOLET, [Color("e3a9c4"), Color("a8638f")], [Color("9fb4dc"), Color("5f6fae")]][n % 3]
	p.both(p.cloud(Vector2(0.4 * flip, -high), Vector2(1.6, 1.15), 7, 0.2), paint, 1.5)
	var middle := Vector2(0.4 * flip, -high)
	var curl := PackedVector2Array()
	for k in 14:
		var a := k * 0.72
		curl.append(middle + Vector2(cos(a) * flip, sin(a)) * (0.78 - k * 0.052))
	p.line(curl, 1.1)
	if not _tiny(p):
		for spot: Vector2 in [Vector2(-0.75, 0.75), Vector2(0.2, 1.05), Vector2(0.95, 0.65)]:
			p.line(PackedVector2Array([middle + spot + Vector2(0.0, -0.1), middle + spot + Vector2(0.0, 0.35)]), 0.8)
			p.dot(middle + spot + Vector2(0.0, 0.5), 0.15, Color("f8dc7c"))


static func _mushroom(p: Pen, n: int) -> void:
	p.both(Pen.curve(Pen.at([-0.35, 0.0, -0.28, -1.2, 0.3, -1.2, 0.4, 0.0]), true, 3), Pen.PAPER, 1.3)
	p.both(Pen.curve(Pen.at([-1.35, -1.05, -1.0, -1.95, 0.0, -2.4, 1.0, -1.95, 1.4, -1.05, 0.0, -0.85]), true, 4), Pen.VIOLET if n % 2 == 1 else Pen.RED, 1.5)
	for spot: Vector2 in [Vector2(-0.6, -1.5), Vector2(0.15, -1.9), Vector2(0.75, -1.4)]:
		p.dot(spot, 0.17, Color("fdf6d8"))


static func _bush(p: Pen, n: int) -> void:
	p.both(p.cloud(Vector2(0.0, -0.55), Vector2(1.05, 0.65), 6, 0.2), Pen.LEAF if n % 2 == 0 else Pen.GREEN, 1.3)
	if n % 3 == 0:
		for spot: Vector2 in [Vector2(-0.45, -0.6), Vector2(0.1, -0.85), Vector2(0.45, -0.45)]:
			p.dot(spot, 0.12, Color("c2383c"))


static func _boulder(p: Pen, _n: int) -> void:
	# The great stone with moss on its back and the cave of the bear cub under it.
	p.both(Pen.curve(Pen.at([-2.5, 0.0, -2.6, -1.1, -1.9, -2.3, -0.4, -2.9, 1.2, -2.6, 2.4, -1.5, 2.6, 0.0]), true, 4), Pen.GREY, 1.7)
	p.glaze(Pen.curve(Pen.at([1.0, 0.0, 1.5, -1.4, 1.2, -2.6, 2.4, -1.5, 2.6, 0.0]), true, 4), SHADE)
	p.both(Pen.curve(Pen.at([-1.95, -2.2, -0.4, -3.0, 1.25, -2.65, 1.6, -2.2, 0.8, -2.35, 0.2, -2.0, -0.6, -2.4, -1.2, -1.95]), true, 3), Pen.GREEN, 1.2)
	p.both(Pen.curve(Pen.at([-1.15, 0.0, -1.05, -0.95, -0.25, -1.45, 0.6, -0.95, 0.75, 0.0]), true, 4), Pen.DARK, 1.4)
	# Two eyes and a nose look out of it.
	for x: float in [-0.5, 0.1]:
		p.dot(Vector2(x, -0.72), 0.16, Color("fdf6d8"))
		p.dot(Vector2(x, -0.70), 0.08)
	p.dot(Vector2(-0.2, -0.45), 0.12, Color("fdf6d8"))
	_blades(p, Vector2(-2.6, 0.1), 0.6)
	_blades(p, Vector2(2.4, 0.1), 0.5)


static func _treehouse(p: Pen, _n: int) -> void:
	p.both(Pen.at([-0.6, 0.0, -0.35, -7.0, 0.35, -7.0, 0.65, 0.0]), Pen.BOARD, 1.5)
	p.both(Pen.curve(Pen.at([0.2, -10.0, 1.6, -7.4, 0.95, -7.5, 2.1, -5.4, 1.4, -5.4, 2.3, -4.0, -0.4, -4.0, -1.7, -5.9, -0.5, -7.5, -1.2, -7.4]), true, 2), Pen.SPRUCE, 1.6)
	# The round wooden floor with its props.
	p.both(Pen.at([-0.45, -1.9, -2.3, -3.2, 2.3, -3.2, 0.45, -1.9]), Pen.WOOD, 1.5)
	for x: float in [-1.3, -0.4, 0.4, 1.3]:
		p.line(PackedVector2Array([Vector2(x * 0.3, -1.95), Vector2(x, -3.15)]), 0.9, false, Color(Pen.INK, 0.55))
	# The red hut with ears.
	p.both(Pen.box(-1.6, -3.2, 2.2, 1.6), Pen.RED, 1.5)
	p.line(Pen.box(-1.6, -3.2, 2.2, 1.6), 1.2, true)
	_ears(p, Vector2(-0.5, -5.5), 0.95, 0.9, Pen.RED)
	p.both(Pen.at([-2.0, -4.65, -0.5, -5.9, 1.0, -4.65]), Pen.PAPER, 1.5)
	p.both(Pen.box(-0.9, -3.2, 0.7, 1.15), Pen.DARK, 1.2)
	# A rail, and the bridge of ropes with its lanterns.
	for x: float in [1.2, 2.2]:
		p.line(PackedVector2Array([Vector2(x, -3.2), Vector2(x, -4.0)]), 1.3)
	p.line(Pen.curve(Pen.at([2.2, -3.2, 3.2, -2.85, 4.2, -2.95]), false, 4), 2.6, false, Color("7f5136"))
	p.line(Pen.curve(Pen.at([0.7, -4.0, 2.2, -4.0, 3.2, -3.65, 4.2, -3.75]), false, 4), 1.1)
	for x: float in [2.7, 3.3, 3.9]:
		p.line(PackedVector2Array([Vector2(x, -3.0), Vector2(x, -3.72)]), 0.9)
		p.dot(Vector2(x, -3.5), 0.16, Color("e0aa3e"))
	for k in 4:
		p.line(PackedVector2Array([Vector2(-1.75, -0.4 - k * 0.6), Vector2(-1.15, -0.4 - k * 0.6)]), 1.3)
	for x: float in [-1.8, -1.1]:
		p.line(PackedVector2Array([Vector2(x, 0.0), Vector2(x, -2.75)]), 1.4)


## The ring of singing stones.
static func _stones(p: Pen, _n: int) -> void:
	p.both(Pen.egg(Vector2(0.0, -0.1), Vector2(1.1, 0.5), 14), [Color("cfe9dc"), Color("7fc0b8")], 1.1)
	for k in 7:
		var a := TAU * k / 7.0 - PI * 0.5
		var foot := Vector2(cos(a) * 2.1, sin(a) * 1.0)
		var high := 1.1 + 0.35 * sin(k * 2.1)
		p.both(Pen.curve(PackedVector2Array([foot + Vector2(-0.35, 0.0), foot + Vector2(-0.28, -high * 0.8), foot + Vector2(0.05, -high), foot + Vector2(0.32, -high * 0.7), foot + Vector2(0.36, 0.0)]), true, 3), [Color("b9b8d6"), Color("7f86b4")], 1.3)


static func _owl(p: Pen, _n: int) -> void:
	p.both(Pen.at([-0.8, 0.0, -0.65, -1.0, 0.65, -1.0, 0.85, 0.0]), Pen.BOARD, 1.4)
	p.both(Pen.curve(Pen.at([-0.65, -1.0, -0.75, -2.2, -0.65, -2.95, -0.25, -2.65, 0.25, -2.65, 0.65, -2.95, 0.75, -2.2, 0.65, -1.0]), true, 3), Pen.WOOD, 1.5)
	for side: float in [-1.0, 1.0]:
		p.both(Pen.egg(Vector2(side * 0.3, -2.2), Vector2(0.27, 0.28), 10), Pen.PAPER, 1.3)
		p.dot(Vector2(side * 0.3, -2.2), 0.1)
	p.both(Pen.at([-0.1, -2.0, 0.1, -2.0, 0.0, -1.75]), Pen.YELLOW, 0.9)


# ------------------------------------------------------------ small things on the ground

static func _flowers(p: Pen, n: int) -> void:
	var paints := [Color("c2383c"), Color("f0b93e"), Color("fdf6d8"), Color("7f8fc8"), Color("e58f9a")]
	for k in 3:
		var at := Vector2([-0.5, 0.15, 0.6][k], [0.0, -0.25, 0.1][k])
		p.line(PackedVector2Array([at, at + Vector2(0.05, -0.65)]), 0.9, false, Color("35694f"))
		p.dot(at + Vector2(0.05, -0.75), 0.24, paints[(n + k) % 5])
		if not _tiny(p):
			p.dot(at + Vector2(0.05, -0.75), 0.08, Color("e0aa3e"))


static func _tuft(p: Pen, n: int) -> void:
	_blades(p, Vector2.ZERO, 0.8 + 0.15 * (n % 3))


## A soft hill: its back and the strokes that show how it slopes.
static func _hill(p: Pen, n: int) -> void:
	var wide: float = [3.2, 4.2, 2.6][n % 3]
	var high: float = wide * 0.36
	p.line(Pen.curve(PackedVector2Array([Vector2(-wide, 0.0), Vector2(-wide * 0.55, -high * 0.7), Vector2(0.0, -high), Vector2(wide * 0.55, -high * 0.66), Vector2(wide, 0.05)]), false, 5), 1.2, false, Color(Pen.INK, 0.7))
	for k in 5:
		var x := wide * (0.12 + 0.17 * k)
		var y := -high * (1.0 - pow(x / wide, 2.0)) + 0.12
		p.line(PackedVector2Array([Vector2(x, y), Vector2(x + wide * 0.09, y + high * 0.42)]), 0.9, false, Color(Pen.INK, 0.45))


## A bridge from above, along x: `n` is its length in metres.
static func _bridge(p: Pen, n: int) -> void:
	var half := maxf(n, 4.0) * 0.5
	var up := Pen.curve(PackedVector2Array([Vector2(-half, -0.9), Vector2(0.0, -1.25), Vector2(half, -0.9)]), false, 5)
	var down := Pen.curve(PackedVector2Array([Vector2(half, 0.9), Vector2(0.0, 0.6), Vector2(-half, 0.9)]), false, 5)
	p.fill(up + down, Pen.WOOD)
	for k in int(half * 2.2):
		var x := -half + (k + 0.6) / 1.1
		var bend := 0.32 * (1.0 - pow(x / half, 2.0))
		p.line(PackedVector2Array([Vector2(x, -0.9 - bend), Vector2(x, 0.9 - bend)]), 0.9, false, Color(Pen.INK, 0.6))
	p.line(up, 2.0)
	p.line(down, 2.0)


# ------------------------------------------------------------ the night side

## The kiosk that is a sleeping moon.
static func _moon_kiosk(p: Pen, _n: int) -> void:
	# A piece of the night sky lies in the arm of the moon.
	p.both(Pen.egg(Vector2(-0.1, -3.1), Vector2(2.35, 2.75), 22), Pen.BLUE, 1.5)
	for star: Array in [[-1.2, -4.4, 0.16], [0.2, -4.9, 0.12], [-0.6, -2.3, 0.15], [0.8, -3.9, 0.12], [-1.5, -3.2, 0.1], [0.3, -3.3, 0.16]]:
		p.dot(Vector2(star[0], star[1]), star[2], Color("f8dc7c"))
	var shape := Pen.arc(Vector2(-0.1, -3.1), Vector2(2.8, 3.1), -PI * 0.42, PI * 0.62, 20)
	shape.append_array(Pen.arc(Vector2(-0.75, -3.3), Vector2(2.05, 2.55), PI * 0.55, -PI * 0.38, 14))
	p.both(shape, Pen.YELLOW, 1.7)
	p.both(Pen.at([-1.5, -0.35, -1.5, -1.4, 1.1, -1.4, 1.1, -0.35]), Pen.WOOD, 1.4)
	p.both(p.cloud(Vector2(-0.1, -0.15), Vector2(3.2, 0.75), 9, 0.2), Pen.VIOLET, 1.5)


## The round house with the long telescope.
static func _observatory(p: Pen, _n: int) -> void:
	_ground(p, -2.6, 2.6)
	p.both(Pen.at([-2.3, 0.0, -2.15, -2.6, 2.15, -2.6, 2.3, 0.0]), Pen.GREY, 1.6)
	p.both(Pen.at([0.35, -4.2, 2.9, -6.0, 3.3, -5.4, 0.8, -3.5]), Pen.YELLOW, 1.4)
	p.both(Pen.arc(Vector2(0.0, -2.9), Vector2(2.3, 2.15), PI, TAU, 16), Pen.WATER, 1.7)
	for x: float in [-0.8, 0.8]:
		p.line(Pen.curve(PackedVector2Array([Vector2(x * 1.8, -3.0), Vector2(x * 1.35, -4.2), Vector2(x * 0.15, -5.0)]), false, 5), 0.9)
	p.both(Pen.box(-2.4, -2.5, 4.8, 0.5), Pen.VIOLET, 1.4)
	for x: float in [-1.6, -0.8, 0.0, 0.8, 1.6]:
		p.dot(Vector2(x, -2.75), 0.11, Color("f8dc7c"))
	p.line(Pen.arc(Vector2(0.0, -5.5), Vector2(0.32, 0.34), PI * 0.55, PI * 1.6, 7), 2.2, false, Color("e0aa3e"))
	_door(p, -0.1, 0.9, 1.6, Pen.RED)
	_window(p, -1.35, -0.9, 0.6, 0.8)
	_window(p, 1.35, -0.9, 0.6, 0.8)


## The pool where the frogs sing.
static func _frogs(p: Pen, _n: int) -> void:
	for side: float in [-1.0, 1.0]:
		p.line(Pen.at([2.0 * side, 0.2, 2.25 * side, -1.4]), 1.6, false, Color("41805f"))
		p.both(Pen.egg(Vector2(2.27 * side, -1.6), Vector2(0.15, 0.42), 8), Pen.WOOD, 1.0)
	p.both(Pen.egg(Vector2(0.0, 0.0), Vector2(1.5, 0.42), 16), Pen.GREEN, 1.3)
	p.both(Pen.egg(Vector2(0.0, -0.75), Vector2(1.05, 0.78), 16), Pen.GREEN, 1.5)
	for side: float in [-1.0, 1.0]:
		p.both(Pen.egg(Vector2(0.55 * side, -1.5), Vector2(0.36, 0.36), 10), Pen.PAPER, 1.3)
		p.dot(Vector2(0.55 * side, -1.48), 0.15, Pen.INK)
	p.line(Pen.arc(Vector2(0.0, -0.95), Vector2(0.62, 0.36), PI * 0.08, PI * 0.92, 8), 1.6)


# ------------------------------------------------------------ signs by the cross

## The little red flag on its stick that stands by every treasure (tools.gd: pole()).
static func _pole(p: Pen, x: float, foot: float) -> void:
	p.line(Pen.at([x, foot, x + 0.05, foot - 1.5, x - 0.02, foot - 2.75]), 2.6, false, Pen.INK)
	p.both(Pen.curve(Pen.at([x, foot - 2.72, x + 0.55, foot - 2.86, x + 1.15, foot - 2.62, x + 1.08, foot - 2.2, x + 1.16, foot - 1.86, x + 0.55, foot - 2.06, x + 0.02, foot - 1.88]), true, 3), Pen.RED, 1.3)
	p.dot(Vector2(x + 0.56, foot - 2.40), 0.17, Color("fbf4dc"))
	for k in 3:
		p.dot(Vector2(x + 0.38 + 0.18 * k, foot - 2.64 - (0.05 if k == 1 else 0.0)), 0.075, Color("fbf4dc"))


static func _sign_twigs(p: Pen, _n: int) -> void:
	_pole(p, 0.95, 0.45)
	# Two white branches crossed, and a red ribbon.
	for side: float in [-1.0, 1.0]:
		var a := Vector2(-0.62 * side, 0.45)
		var b := Vector2(0.66 * side, -1.45)
		var thick := (b - a).orthogonal().normalized() * 0.11
		p.both(PackedVector2Array([a + thick, b + thick * 0.6, b - thick * 0.6, a - thick]), Pen.PAPER, 1.3)
		p.both(Pen.egg(b + Vector2(0.10 * side, -0.16), Vector2(0.13, 0.24), 8, 0.5 * side), Pen.GREEN, 1.0)
	for side: float in [-1.0, 1.0]:
		p.both(Pen.at([0.0, -0.5, 0.45 * side, -0.78, 0.42 * side, -0.32]), Pen.RED, 1.2)
		p.line(Pen.at([0.04 * side, -0.45, 0.26 * side, 0.12]), 2.0, false, Color("c2383c"))


static func _sign_flowers(p: Pen, _n: int) -> void:
	_pole(p, 1.0, 0.45)
	# Three big blue flowers with yellow hearts.
	for at: Vector2 in [Vector2(-0.62, -0.85), Vector2(0.64, -0.75), Vector2(0.0, -1.4)]:
		p.line(Pen.at([at.x * 0.3, 0.4, at.x * 0.8, -0.2, at.x, at.y]), 1.9, false, Color("35694f"))
	p.both(Pen.at([0.0, 0.4, 0.5, -0.05, 0.75, 0.2]), Pen.GREEN, 1.0)
	p.both(Pen.at([0.0, 0.4, -0.5, -0.05, -0.75, 0.2]), Pen.GREEN, 1.0)
	for at: Vector2 in [Vector2(-0.62, -0.85), Vector2(0.64, -0.75), Vector2(0.0, -1.4)]:
		var shape := PackedVector2Array()
		for k in 24:
			shape.append(at + Vector2.from_angle(TAU * k / 24.0) * (0.36 + 0.13 * cos(TAU * k / 24.0 * 6.0)))
		p.both(shape, [Color("58b0ea"), Color("3f86c4")], 1.3)
		p.dot(at, 0.17, Color("ffd23f"))


static func _sign_stones(p: Pen, _n: int) -> void:
	_pole(p, 0.95, 0.45)
	# White stones on top of one another, with a red paw.
	for row: Array in [[0.0, 0.2, 0.92, 0.36], [0.05, -0.42, 0.74, 0.40], [-0.06, -1.0, 0.50, 0.28], [0.05, -1.42, 0.30, 0.20]]:
		p.both(Pen.egg(Vector2(row[0], row[1]), Vector2(row[2], row[3]), 14), Pen.PAPER, 1.4)
	p.dot(Vector2(0.05, -0.34), 0.17, Color("c2383c"))
	for x: float in [-0.24, -0.08, 0.17, 0.33]:
		p.dot(Vector2(x, -0.60 if absf(x - 0.05) > 0.2 else -0.68), 0.075, Color("c2383c"))


# ------------------------------------------------------------ the sky round the planet, and the compass

static func _star(p: Pen, _n: int) -> void:
	var shape := PackedVector2Array()
	for k in 10:
		shape.append(Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * (1.0 if k % 2 == 0 else 0.46))
	p.both(shape, Pen.YELLOW, 1.3)


static func _moon(p: Pen, _n: int) -> void:
	var shape := Pen.arc(Vector2.ZERO, Vector2.ONE, PI * 0.42, PI * 1.6, 18)
	shape.append_array(Pen.arc(Vector2(0.55, -0.08), Vector2(0.84, 0.88), PI * 1.44, PI * 0.56, 14))
	p.both(shape, Pen.YELLOW, 1.5)
	p.line(Pen.arc(Vector2(-0.56, -0.16), Vector2(0.13, 0.09), PI * 0.05, PI * 0.95, 5), 1.4)
	p.line(Pen.arc(Vector2(-0.44, 0.22), Vector2(0.2, 0.15), PI * 0.15, PI * 0.85, 5), 1.2)
	p.dot(Vector2(-0.72, 0.16), 0.09, Color("e8705f"))


static func _planet(p: Pen, n: int) -> void:
	var paint: Array = [Pen.OCHRE, Pen.BLUE, Pen.GREEN, Pen.VIOLET][n % 4]
	p.both(Pen.egg(Vector2.ZERO, Vector2.ONE, 22), paint, 1.5)
	if n % 4 == 0 or n % 4 == 3:
		p.line(Pen.arc(Vector2.ZERO, Vector2(1.75, 0.42), -0.32, PI + 0.32, 16), 2.4, false, Color("e0aa3e"))
	else:
		p.line(Pen.arc(Vector2(-0.1, -0.2), Vector2(0.75, 0.5), 0.3, 2.2, 8), 1.0, false, Color(Pen.INK, 0.5))


static func _cloud(p: Pen, n: int) -> void:
	p.both(p.cloud(Vector2.ZERO, Vector2(1.6 + 0.3 * (n % 2), 0.62), 7, 0.26), [Color("fffdf2"), Color("d3e0dc")], 1.3)


# The captain's scribbles, in the empty places of his maps: ink and hardly any paint.
const FAINT := [Color("f4e3b4", 0.55), Color("dcc089", 0.55)]
const FADED := Color(0.36, 0.22, 0.15, 0.72)

## The wind: a cloud with the face of a cat that blows to the right.
static func _wind(p: Pen, _n: int) -> void:
	var ears := [Pen.at([-2.9, -1.2, -2.95, -2.35, -1.95, -1.65]), Pen.at([-1.5, -1.7, -0.75, -2.45, -0.45, -1.35])]
	for ear: PackedVector2Array in ears:
		p.fill(ear, FAINT)
		p.line(ear, 1.5, true, FADED)
	var puff := p.cloud(Vector2(-1.8, 0.0), Vector2(1.95, 1.55), 9, 0.17)
	p.fill(puff, FAINT)
	p.line(puff, 1.6, true, FADED)
	# Two shut eyes, a round cheek, and the mouth from which the wind comes.
	for x: float in [-2.05, -0.95]:
		p.line(Pen.arc(Vector2(x, -0.35), Vector2(0.3, 0.2), PI * 0.05, PI * 0.95, 6), 1.5, false, FADED)
	p.line(Pen.arc(Vector2(-1.5, 0.5), Vector2(0.55, 0.45), PI * 0.55, PI * 1.35, 7), 1.2, false, FADED)
	p.line(Pen.egg(Vector2(-0.45, 0.42), Vector2(0.2, 0.26), 9), 1.5, true, FADED)
	for y: float in [-0.35, 0.42, 1.15]:
		var far := 3.9 if y > 0.0 and y < 1.0 else 3.1
		var bend := (y - 0.42) * 0.5
		p.line(Pen.curve(PackedVector2Array([Vector2(0.25, 0.42 + bend * 0.6), Vector2(1.4, 0.3 + bend * 1.6), Vector2(far - 0.8, 0.5 + bend * 2.4), Vector2(far, 0.2 + bend * 2.4), Vector2(far - 0.35, -0.12 + bend * 2.4), Vector2(far - 0.7, 0.12 + bend * 2.4)]), false, 6), 1.4, false, FADED)


## The captain's hat with a paw on it, and his hook.
static func _hat(p: Pen, _n: int) -> void:
	var hat := Pen.curve(Pen.at([-2.6, 0.75, -2.3, -0.4, -1.2, -0.75, 0.0, -1.9, 1.2, -0.75, 2.3, -0.4, 2.6, 0.75, 1.2, 0.35, 0.0, 0.25, -1.2, 0.35]), true, 4)
	p.fill(hat, FAINT)
	p.line(hat, 1.7, true, FADED)
	p.line(Pen.curve(Pen.at([-2.2, 0.35, -1.0, -0.1, 0.0, -0.2, 1.0, -0.1, 2.2, 0.35]), false, 4), 1.1, false, FADED)
	p.dot(Vector2(0.0, -0.75), 0.27, FADED)
	for k in 4:
		p.dot(Vector2(-0.42 + k * 0.28, -1.12 - (0.16 if k in [1, 2] else 0.0)), 0.11, FADED)


## What was left of the captain's dinner.
static func _bones(p: Pen, _n: int) -> void:
	p.line(Pen.curve(Pen.at([-1.5, 0.05, 0.0, -0.12, 1.7, 0.05]), false, 5), 1.7, false, FADED)
	var skull := Pen.curve(Pen.at([-2.9, 0.1, -2.2, -0.7, -1.4, -0.6, -1.45, 0.65, -2.2, 0.75]), true, 4)
	p.fill(skull, FAINT)
	p.line(skull, 1.6, true, FADED)
	p.line(Pen.at([-2.4, -0.28, -2.05, 0.04]), 1.3, false, FADED)
	p.line(Pen.at([-2.05, -0.28, -2.4, 0.04]), 1.3, false, FADED)
	for k in 5:
		var x := -0.95 + k * 0.52
		var long := 0.85 - k * 0.12
		p.line(Pen.curve(PackedVector2Array([Vector2(x + 0.25, -long), Vector2(x, -0.05), Vector2(x + 0.25, long)]), false, 4), 1.5, false, FADED)
	var fin := Pen.at([1.6, 0.05, 2.6, -0.8, 2.3, 0.05, 2.6, 0.85])
	p.fill(fin, FAINT)
	p.line(fin, 1.6, true, FADED)


static func _anchor(p: Pen, _n: int) -> void:
	p.line(Pen.egg(Vector2(0.0, -2.1), Vector2(0.42, 0.42), 12), 1.7, true, FADED)
	p.line(Pen.at([0.0, -1.7, 0.0, 1.9]), 2.6, false, FADED)
	p.line(Pen.at([-0.95, -1.15, 0.95, -1.15]), 2.2, false, FADED)
	p.line(Pen.curve(Pen.at([-1.9, 0.5, -1.35, 1.5, 0.0, 2.0, 1.35, 1.5, 1.9, 0.5]), false, 5), 2.4, false, FADED)
	for side: float in [-1.0, 1.0]:
		p.line(Pen.at([side * 1.45, 0.75, side * 1.95, 0.35, side * 2.15, 0.95]), 1.8, false, FADED)
	p.line(Pen.curve(Pen.at([0.35, -2.3, 1.3, -2.6, 1.0, -1.6, 0.25, -0.6, -0.5, 0.0, 0.3, 0.6, 1.0, 0.9]), false, 5), 1.1, false, FADED)


static func _paw(p: Pen, _n: int) -> void:
	p.fill(Pen.curve(Pen.at([-0.55, 0.45, -0.5, 0.0, 0.0, -0.2, 0.5, 0.0, 0.55, 0.45, 0.0, 0.42]), true, 4), Pen.RED)
	for k in 4:
		var a := lerpf(-2.5, -0.64, k / 3.0)
		p.fill(Pen.egg(Vector2(0.0, 0.1) + Vector2.from_angle(a) * Vector2(0.72, 0.78), Vector2(0.19, 0.24), 9), Pen.RED)


## A torn piece of a map that lies on the ground: here is the other half.
static func _scrap(p: Pen, _n: int) -> void:
	p.fill(Pen.egg(Vector2(0.05, 0.12), Vector2(1.25, 0.38), 16), [Color("5a3520", 0.35), Color("5a3520", 0.35)])
	_pole(p, 0.95, 0.1)
	var paper := Pen.at([-1.0, -0.15, -0.72, -1.25, -0.2, -1.12, 0.35, -1.3, 1.12, -1.05, 0.88, -0.1, 0.3, 0.12, -0.35, -0.02])
	p.both(paper, [Color("f7e7b4"), Color("d9b878")], 2.4)
	p.line(Pen.at([-0.62, -0.45, -0.3, -0.7, 0.05, -0.55]), 2.2, false, Color("a5342f"))
	p.line(Pen.at([0.3, -0.85, 0.72, -0.4]), 3.4, false, Pen.RED[0])
	p.line(Pen.at([0.72, -0.88, 0.3, -0.38]), 3.4, false, Pen.RED[0])


## The compass rose: 1 metre is from its middle to the tip of its longest point.
static func _compass(p: Pen, _n: int) -> void:
	p.line(Pen.egg(Vector2.ZERO, Vector2(0.66, 0.66), 36), 1.4, true)
	p.line(Pen.egg(Vector2.ZERO, Vector2(0.58, 0.58), 36), 0.8, true)
	for ring in 2:
		for k in 4:
			var a := k * PI * 0.5 + (PI * 0.25 if ring == 0 else 0.0) - PI * 0.5
			var long := 0.62 if ring == 0 else 1.0
			var tip := Vector2.from_angle(a) * long
			for side: float in [-1.0, 1.0]:
				var hip := Vector2.from_angle(a + side * PI * 0.25) * 0.27
				var dark := side > 0.0
				var paint: Array = (Pen.RED if k == 0 else Pen.LEAF) if ring == 1 else Pen.YELLOW
				p.both(PackedVector2Array([Vector2.ZERO, hip, tip]), paint if dark else Pen.PAPER, 1.2)
	p.both(Pen.egg(Vector2.ZERO, Vector2(0.29, 0.29), 20), Pen.PAPER, 1.4)
	p.fill(Pen.moved(Pen.curve(Pen.at([-0.55, 0.45, -0.5, 0.0, 0.0, -0.2, 0.5, 0.0, 0.55, 0.45, 0.0, 0.42]), true, 4), Vector2(0.0, 0.02), 0.26), Pen.RED, Vector2.DOWN, true)
	for k in 4:
		var a := lerpf(-2.5, -0.64, k / 3.0)
		p.fill(Pen.egg((Vector2(0.0, 0.1) + Vector2.from_angle(a) * Vector2(0.72, 0.78)) * 0.26 + Vector2(0.0, 0.02), Vector2(0.05, 0.063), 9), Pen.RED, Vector2.DOWN, true)


static func _cross(p: Pen, _n: int) -> void:
	for wide: float in [1.0]:
		p.line(Pen.at([-0.92, -0.85, -0.1, 0.08, 0.9, 0.95]), 9.5 * wide, false, Color("c2383c"))
		p.line(Pen.at([0.95, -0.9, 0.05, 0.02, -0.88, 0.9]), 9.0 * wide, false, Color("c2383c"))
