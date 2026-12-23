extends RefCounted
## A pen and a small brush for the drawings on the maps: houses, trees, a ship. It draws
## the way ui_ink.gd does (uneven ink lines, watercolour on grainy paper), but what is drawn
## is only remembered here, as triangles, so that one drawing can be put on the paper many
## times and in any size of paper: stamp().
##
## Places are in metres: x to the right and y DOWN, so what stands on the ground has its
## foot at 0 and its top at less than 0. `size` tells how many dots of the picture one metre
## is. How wide a line is, is said in dots of the screen (720 of them from top to bottom);
## `fine` tells how many dots of the picture one of those is.
##
##     var pen := Pen.new(12.0, 3)
##     pen.fill(Pen.at([-1, 0, -1, -2, 1, -2, 1, 0]), Pen.CREAM)     # [light, deep]
##     pen.line(Pen.at([-1, 0, -1, -2, 1, -2, 1, 0]), 1.6, true)     # true: back to where it began
##     pen.stamp(get_canvas_item(), Vector2(300, 200))

const GRAIN := preload("res://ui/paper.png")

const INK := Color("43291f")
const PAPER := [Color("fdf6d8"), Color("eadcae")]
const CREAM := [Color("fbf0cf"), Color("e3c993")]
const RED := [Color("e8705f"), Color("c2383c")]
const OCHRE := [Color("cf6a4c"), Color("9c3f35")]
const ROSE := [Color("f6bcae"), Color("dc8480")]
const YELLOW := [Color("f8dc7c"), Color("e0aa3e")]
const WOOD := [Color("cf9f70"), Color("97643f")]
const BOARD := [Color("b98458"), Color("7f5136")]
const GREEN := [Color("a3cf90"), Color("5f9f6d")]
const LEAF := [Color("86bd84"), Color("41805f")]
const SPRUCE := [Color("6faa85"), Color("2c6750")]
const PINE := [Color("85b38a"), Color("3d7a5e")]
const BLUE := [Color("a9cbd3"), Color("6595ab")]
const WATER := [Color("b9dcd8"), Color("67aab2")]
const GREY := [Color("ddd5bd"), Color("a89f87")]
const VIOLET := [Color("bfa6d2"), Color("7a62a4")]
const PLUM := [Color("b58aa9"), Color("7d4f74")]
const DARK := [Color("8a6450"), Color("5a3a2c")]

const SOFT := 0.75

var size := 10.0
var fine := 1.0
## How much the hand shakes, in dots of the screen.
var shake := 0.7
## All colours are drawn this much toward `toward`: an old map has faded.
var fade := 0.0
var toward := Color("c9a46c")

var points := PackedVector2Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()

var _number := 1
static var _chances := PackedFloat32Array()


func _init(dots_for_a_metre := 10.0, number := 1, dots_for_a_dot := 1.0) -> void:
	size = dots_for_a_metre
	fine = dots_for_a_dot
	_number = number * 37 + 5
	if _chances.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711
		for i in 512:
			_chances.append(rng.randf())


# ------------------------------------------------------------ places

## A list of places from a list of numbers: x, y, x, y ...
static func at(numbers: Array) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in range(0, numbers.size() - 1, 2):
		list.append(Vector2(numbers[i], numbers[i + 1]))
	return list


static func box(x: float, y: float, wide: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x, y - high), Vector2(x + wide, y - high), Vector2(x + wide, y)])


static func egg(middle: Vector2, half: Vector2, corners := 18, turn := 0.0) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in corners:
		list.append(middle + (Vector2.from_angle(TAU * i / corners) * half).rotated(turn))
	return list


## A piece of a circle, from one angle to another (0 is to the right, PI / 2 is down).
static func arc(middle: Vector2, half: Vector2, from: float, to: float, corners := 10) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in corners + 1:
		list.append(middle + Vector2.from_angle(lerpf(from, to, float(i) / corners)) * half)
	return list


## A smooth line through some places.
static func curve(through: PackedVector2Array, closed := false, steps := 5) -> PackedVector2Array:
	var list := PackedVector2Array()
	var many := through.size()
	for i in (many if closed else many - 1):
		var a := through[posmod(i - 1, many)] if closed or i > 0 else through[0]
		var b := through[i]
		var c := through[(i + 1) % many]
		var d := through[(i + 2) % many] if closed or i < many - 2 else through[many - 1]
		for k in steps:
			list.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	if not closed:
		list.append(through[many - 1])
	return list


## The same shape somewhere else, larger and turned.
static func moved(shape: PackedVector2Array, by: Vector2, grow := 1.0, turn := 0.0) -> PackedVector2Array:
	return Transform2D(turn, Vector2.ONE * grow, 0.0, by) * shape


## The outline of a leafy crown: `bumps` round clumps round the middle.
func cloud(middle: Vector2, half: Vector2, bumps := 7, deep := 0.16) -> PackedVector2Array:
	_number += 3
	var list := PackedVector2Array()
	for i in bumps:
		var from := TAU * (i + 0.3 * (_chance(_number + i) - 0.5)) / bumps - PI * 0.5
		var to := TAU * (i + 1 + 0.3 * (_chance(_number + (i + 1) % bumps) - 0.5)) / bumps - PI * 0.5
		var out := 1.0 + deep * (0.6 + 0.7 * _chance(_number + i + 40))
		for k in 5:
			var t := k / 5.0
			var swell := lerpf(1.0 - deep * 0.55, out, sin(PI * t))
			list.append(middle + Vector2.from_angle(lerpf(from, to, t)) * half * swell)
	return list


# ------------------------------------------------------------ paint and ink

## Paints a shape: `paint` is [light, deep], light where the sun is (up and to the left).
## It does not quite meet the ink line, as when one is not too careful.
func fill(shape: PackedVector2Array, paint: Array, way := Vector2(0.35, 1.0), careful := false) -> void:
	_number += 1
	var edge := PackedVector2Array()
	var slip := Vector2.ZERO if careful else Vector2(_chance(_number) - 0.35, _chance(_number + 9) - 0.35) * 1.5 * fine
	for p in shape:
		edge.append(p * size + slip)
	if edge.size() < 3:
		return
	var corners := Geometry2D.triangulate_polygon(edge)
	if corners.is_empty():
		return
	way = way.normalized()
	var low := INF
	var high := -INF
	for p in edge:
		low = minf(low, p.dot(way))
		high = maxf(high, p.dot(way))
	var light := _aged(paint[0])
	var deep := _aged(paint[1])
	var first := points.size()
	for p in edge:
		points.append(p)
		uvs.append(p / 512.0)
		var t := (p.dot(way) - low) / maxf(high - low, 0.001)
		colors.append(light.lerp(deep, 0.12 + 0.75 * t))
	for i in corners:
		indices.append(first + i)
	# The paint gathers at the edge.
	if high - low > 13.0 * fine:
		_ribbon(_resampled(edge, true, 6.0 * fine), 4.0 * fine, Color(deep, 0.3), true, false)


## A see-through layer of paint: a shadow, a glow.
func glaze(shape: PackedVector2Array, color: Color) -> void:
	var edge := PackedVector2Array()
	for p in shape:
		edge.append(p * size)
	var corners := Geometry2D.triangulate_polygon(edge)
	var first := points.size()
	color = Color(_aged(color), color.a)
	for p in edge:
		points.append(p)
		uvs.append(p / 512.0)
		colors.append(color)
	for i in corners:
		indices.append(first + i)


## An ink line through some places, or all round a shape.
func line(through: PackedVector2Array, wide := 1.5, closed := false, color := INK) -> void:
	_number += 1
	var dots := PackedVector2Array()
	for p in through:
		dots.append(p * size)
	_ribbon(_uneven(dots, closed), wide * fine, _aged(color) if color != INK else color, closed, true)


## Paint and a line round it.
func both(shape: PackedVector2Array, paint: Array, wide := 1.5, way := Vector2(0.35, 1.0)) -> void:
	fill(shape, paint, way)
	line(shape, wide, true)


## Slanting pen strokes inside a shape: its side in the shade. `gap` is in dots of the screen.
func hatch(shape: PackedVector2Array, gap := 4.0, angle := 1.0, wide := 0.8, color := Color(INK, 0.55)) -> void:
	var edge := PackedVector2Array()
	for p in shape:
		edge.append(p * size)
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var low := INF
	var high := -INF
	var near := INF
	var far := -INF
	for p in edge:
		low = minf(low, p.dot(across))
		high = maxf(high, p.dot(across))
		near = minf(near, p.dot(along))
		far = maxf(far, p.dot(along))
	var at_line := low + gap * fine * 0.6
	while at_line < high:
		_number += 1
		var from := across * at_line + along * (near - 2.0)
		var to := across * at_line + along * (far + 2.0)
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, to]), edge):
			if piece.size() > 1 and piece[0].distance_to(piece[-1]) > 2.5 * fine:
				# Not quite from edge to edge.
				var a := piece[0].lerp(piece[-1], 0.05 + 0.15 * _chance(_number))
				var b := piece[-1].lerp(piece[0], 0.05 + 0.2 * _chance(_number + 7))
				_ribbon(_uneven(PackedVector2Array([a, b]), false), wide * fine, color, false, true)
		at_line += gap * fine * (0.8 + 0.4 * _chance(_number + 3))


func dot(middle: Vector2, half: float, color := INK) -> void:
	_number += 1
	var first := points.size()
	var many := 9
	color = _aged(color) if color != INK else color
	points.append(middle * size)
	uvs.append(middle * size / 512.0)
	colors.append(color)
	for ring in 2:
		for i in many:
			var p := middle * size + Vector2.from_angle(TAU * i / many) * (half * size + ring * SOFT) * (0.88 + 0.24 * _chance(_number + i))
			points.append(p)
			uvs.append(p / 512.0)
			colors.append(color if ring == 0 else Color(color, 0.0))
	for i in many:
		var a := first + 1 + i
		var b := first + 1 + (i + 1) % many
		indices.append_array([first, a, b, a, a + many, b, b, a + many, b + many])


## Puts all that has been drawn on a canvas item, with its foot at `place` (in dots).
func stamp(item: RID, place: Vector2, grow := 1.0, mirror := false, turn := 0.0, tint := Color.WHITE) -> void:
	if indices.is_empty():
		return
	var there := Transform2D(turn, Vector2(-grow if mirror else grow, grow), 0.0, place)
	var paint := colors
	if tint != Color.WHITE:
		paint = colors.duplicate()
		for i in paint.size():
			paint[i] *= tint
	RenderingServer.canvas_item_add_triangle_array(item, indices, there * points, paint,
			Transform2D(0.0, place / 512.0) * uvs, PackedInt32Array(), PackedFloat32Array(), GRAIN.get_rid())


## The rectangle it takes, in dots.
func bounds() -> Rect2:
	if points.is_empty():
		return Rect2()
	var box_round := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box_round = box_round.expand(p)
	return box_round


# ------------------------------------------------------------ inner workings

static func _chance(n: int) -> float:
	return _chances[posmod(n * 53 + 17, 512)]


## A soft uneven line from 0 to 1.
static func _wave(n: int, x: float) -> float:
	var i := floori(x)
	var f := x - i
	return lerpf(_chances[posmod(n * 53 + i * 7, 512)], _chances[posmod(n * 53 + i * 7 + 7, 512)], f * f * (3.0 - 2.0 * f))


func _aged(color: Color) -> Color:
	return color.lerp(Color(toward, color.a), fade) if fade > 0.0 else color


static func _resampled(line_in: PackedVector2Array, closed: bool, step: float) -> PackedVector2Array:
	var list := PackedVector2Array()
	var many := line_in.size()
	for i in (many if closed else many - 1):
		var a := line_in[i]
		var b := line_in[(i + 1) % many]
		var steps := maxi(1, int(a.distance_to(b) / step))
		for k in steps:
			list.append(a.lerp(b, float(k) / steps))
	if not closed:
		list.append(line_in[many - 1])
	return list


## The same line drawn by a hand that is not quite steady.
func _uneven(line_in: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var list := _resampled(line_in, closed, 5.0 * fine)
	var along := 0.0
	var much := shake * fine
	var many := list.size()
	var n := _number
	for i in many:
		var p := list[i]
		if i > 0:
			along += p.distance_to(list[i - 1])
		var x := along / (21.0 * fine)
		# (A closed line must end where it began.)
		var hold := minf(1.0, minf(i, many - i) / 3.0) if closed else 1.0
		list[i] = p + Vector2(_wave(n, x) - 0.5, _wave(n + 11, x + 0.4) - 0.5) * 2.0 * much * hold
	return list


func _ribbon(along: PackedVector2Array, wide: float, color: Color, closed: bool, uneven: bool) -> void:
	var many := along.size()
	if many < 2:
		return
	var first := points.size()
	var clear := Color(color, 0.0)
	var n := _number + 23
	for i in many:
		var before := along[posmod(i - 1, many)] if closed or i > 0 else along[0]
		var after := along[(i + 1) % many] if closed or i < many - 1 else along[many - 1]
		var way := (after - before).normalized().orthogonal()
		var half := wide * 0.5
		if uneven:
			half *= 0.72 + 0.56 * _wave(n, i * 0.21)
			if not closed:
				# It begins and ends in a tip.
				half *= clampf(minf(i + 0.6, many - 0.4 - i) * 0.55, 0.35, 1.0)
		var p := along[i]
		var inside := maxf(0.0, half - SOFT * 0.45)
		for off: float in [-half - SOFT * 0.55, -inside, inside, half + SOFT * 0.55]:
			var q := p + way * off
			points.append(q)
			uvs.append(q / 512.0)
		colors.append(clear)
		colors.append(color)
		colors.append(color)
		colors.append(clear)
	for i in (many if closed else many - 1):
		var a := first + i * 4
		var b := first + (i + 1) % many * 4
		indices.append_array([a, b, a + 1, b, b + 1, a + 1, a + 1, b + 1, a + 2, b + 1, b + 2, a + 2, a + 2, b + 2, a + 3, b + 2, b + 3, a + 3])
