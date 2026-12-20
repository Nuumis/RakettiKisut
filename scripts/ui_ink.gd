extends RefCounted
## Drawing on the screen as if by hand: pieces cut out of grainy paper, uneven ink
## lines and strokes of a brush. Everything that ui_style.gd shows is made of these.
##
## All of them draw on a canvas item (get_canvas_item() in a _draw). The edges are
## uneven, but always the same for the same size and number, so nothing shivers.

const GRAIN := preload("res://ui/paper.png")
const LINE := Color("43291f")
const RED := Color("da2c38")
const SHADE := Color(0.19, 0.1, 0.09, 0.26)

static var _edges := {}
static var _painted := {}  # what has been drawn already: working it out again each time would be slow


## What `make` works out, or the same from the last time when nothing in `key` has changed.
## Small things with few corners are often on the move and quick to work out: they are not kept.
static func _kept(key: Array, make: Callable) -> Array:
	if key[1] is PackedVector2Array and key[1].size() < 24:
		return make.call()
	if _painted.has(key):
		return _painted[key]
	if _painted.size() > 300:
		_painted.clear()
	var made: Array = make.call()
	_painted[key] = made
	return made


## Puts something worked out at the corner of the screen where it belongs.
static func _lay(item: RID, made: Array, at: Vector2) -> void:
	var there := Transform2D(0.0, at)
	if made.size() < 4:
		RenderingServer.canvas_item_add_triangle_array(item, made[0], there * (made[1] as PackedVector2Array), made[2])
		return
	# (The grain of the paper belongs to the screen, so it does not move with the piece.)
	RenderingServer.canvas_item_set_default_texture_repeat(item, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
	RenderingServer.canvas_item_add_triangle_array(item, made[0], there * (made[1] as PackedVector2Array), made[2],
			Transform2D(0.0, at / 512.0) * (made[3] as PackedVector2Array), PackedInt32Array(), PackedFloat32Array(), GRAIN.get_rid())


## The edge of a piece cut out with scissors: points round a rectangle of this
## size, from its upper left corner.
static func outline(size: Vector2, corner: float, number: int, rough: float) -> PackedVector2Array:
	var key := [size.round(), corner, number, rough]
	if _edges.has(key):
		return _edges[key]
	if _edges.size() > 240:
		_edges.clear()
	var points := PackedVector2Array()
	corner = minf(corner, minf(size.x, size.y) * 0.48)
	var corners := [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	for k in 4:
		var from: Vector2 = corners[k]
		var to: Vector2 = corners[(k + 1) % 4]
		var long := from.distance_to(to)
		var way := (to - from) / maxf(long, 0.01)
		var out := Vector2(way.y, -way.x)
		# The corner before this side, a little different from the others.
		var mine := corner * (0.75 + 0.5 * _chance(number * 13 + k))
		var before := Vector2(out.x, out.y)
		for i in 5:
			var a := lerpf(PI * 0.5, 0.0, i / 4.0)
			points.append(from + way * mine * (1.0 - sin(a)) - before * mine * (1.0 - cos(a)) + way * 0.01)
		var next := corner * (0.75 + 0.5 * _chance(number * 13 + (k + 1) % 4))
		var steps := maxi(1, int((long - mine - next) / 9.0))
		for i in range(1, steps):
			var along := lerpf(mine, long - next, float(i) / steps)
			# Nothing at the ends of the side, so that it meets the corners.
			var soft := minf(1.0, minf(along - mine, long - next - along) / 20.0)
			var off := (_wave(number * 7 + k, along / 46.0) - 0.5) * 2.0 + (_wave(number * 7 + k + 50, along / 13.0) - 0.5) * 0.7
			points.append(from + way * along + out * off * rough * soft)
	_edges[key] = points
	return points


## A shape with straight sides made uneven, as a hand would cut or draw it.
static func by_hand(corners: PackedVector2Array, much: float, number: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var along := 0.0
	for i in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		var long := from.distance_to(to)
		var steps := maxi(1, int(long / 9.0))
		for k in steps:
			var at := along + long * k / steps
			points.append(from.lerp(to, float(k) / steps) + Vector2(_wave(number, at / 24.0) - 0.5, _wave(number + 40, at / 24.0) - 0.5) * 2.0 * much)
		along += long
	return points


static func egg(middle: Vector2, half: Vector2, corners := 22) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in corners:
		points.append(middle + Vector2.from_angle(TAU * i / corners) * half)
	return points


static func _chance(seeded: int) -> float:
	return absf(fmod(sin(seeded * 127.1 + 11.7) * 43758.5453, 1.0))


## A soft uneven line from 0 to 1.
static func _wave(seeded: int, x: float) -> float:
	var i := floori(x)
	var f := x - i
	return lerpf(_chance(seeded * 31 + i), _chance(seeded * 31 + i + 1), f * f * (3.0 - 2.0 * f))


## The middle of a piece, for shapes whose every corner can be seen from there.
static func _middle(edge: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in edge:
		sum += p
	return sum / edge.size()


## Fills a piece with watercolour on grainy paper. `deep` is the colour where the
## paint gathers, this far in from the edge.
static func cut_out(item: RID, edge: PackedVector2Array, at: Vector2, fill: Color, deep: Color, gather := 12.0) -> void:
	_lay(item, _kept(["paper", edge, fill, deep, gather], _cut_out.bind(edge, fill, deep, gather)), at)


static func _cut_out(edge: PackedVector2Array, fill: Color, deep: Color, gather: float) -> Array:
	var many := edge.size()
	var middle := _middle(edge)
	var points := PackedVector2Array([middle])
	var colors := PackedColorArray([fill])
	var uvs := PackedVector2Array([middle / 512.0])
	var indices := PackedInt32Array()
	for i in many:
		var p := edge[i]
		var way := middle - p
		# (Straight in from a side, and slanting in a corner.)
		var inner := p + Vector2(signf(way.x) * minf(gather, absf(way.x)), signf(way.y) * minf(gather, absf(way.y)))
		points.append(p)
		points.append(inner)
		colors.append(deep)
		colors.append(fill)
		uvs.append(p / 512.0)
		uvs.append(inner / 512.0)
		var j := (i + 1) % many
		var a := 1 + i * 2
		var b := 1 + j * 2
		indices.append_array([a, b, a + 1, b, b + 1, a + 1, 0, a + 1, b + 1])
	return [indices, points, colors, uvs]


## The shadow of a piece on what is behind it: soft only at its very edge.
static func shadow(item: RID, edge: PackedVector2Array, at: Vector2, color := SHADE) -> void:
	_lay(item, _kept(["shadow", edge, color], _shadow.bind(edge, color)), at)


static func _shadow(edge: PackedVector2Array, color: Color) -> Array:
	var many := edge.size()
	var middle := _middle(edge)
	var points := PackedVector2Array([middle])
	var colors := PackedColorArray([color])
	var indices := PackedInt32Array()
	for i in many:
		var way := (edge[i] - middle).normalized()
		points.append(edge[i] - way * 1.5)
		points.append(edge[i] + way * 2.5)
		colors.append(color)
		colors.append(Color(color, 0.0))
		var a := 1 + i * 2
		var b := 1 + (i + 1) % many * 2
		indices.append_array([0, a, b, a, a + 1, b, b, a + 1, b + 1])
	return [indices, points, colors]


## An ink line round a piece, thicker here and thinner there.
static func ink(item: RID, edge: PackedVector2Array, at: Vector2, wide: float, color := LINE, number := 1) -> void:
	_lay(item, _kept(["ink", edge, wide, color, number], _ink.bind(edge, wide, color, number)), at)


static func _ink(edge: PackedVector2Array, wide: float, color: Color, number: int) -> Array:
	var widths := PackedFloat32Array()
	var along := 0.0
	for i in edge.size():
		widths.append(wide * (0.72 + 0.62 * _wave(number + 91, along / 34.0)))
		along += edge[i].distance_to(edge[(i + 1) % edge.size()])
	return _ribbon(edge, widths, color, true)


## One stroke of a brush along some points: it begins and ends in a tip.
static func stroke(item: RID, line: PackedVector2Array, wide: float, color := LINE, number := 1) -> void:
	_lay(item, _stroke(line, wide, color, number), Vector2.ZERO)


static func _stroke(line: PackedVector2Array, wide: float, color: Color, number: int) -> Array:
	var fine := PackedVector2Array()
	for i in line.size() - 1:
		var steps := maxi(1, int(line[i].distance_to(line[i + 1]) / 6.0))
		for k in steps:
			fine.append(line[i].lerp(line[i + 1], float(k) / steps))
	fine.append(line[-1])
	var widths := PackedFloat32Array()
	for i in fine.size():
		var t := float(i) / maxi(1, fine.size() - 1)
		widths.append(wide * pow(maxf(0.0, sin(PI * clampf(t, 0.04, 0.96))), 0.45) * (0.8 + 0.4 * _wave(number, i * 0.23)))
	return _ribbon(fine, widths, color, false)


## A ring of one brush stroke round a rectangle.
static func ring_round(item: RID, rect: Rect2, wide: float, color := RED, number := 3) -> void:
	_lay(item, _kept(["ring", rect.size.round(), wide, color, number], _ring.bind(rect.size, wide, color, number)), rect.position)


static func _ring(size: Vector2, wide: float, color: Color, number: int) -> Array:
	var edge := outline(size, 18.0, number, 2.2)
	var many := edge.size()
	var first := int(many * 0.06)
	var turns := many + int(clampf(many * 0.07, 4.0, 14.0))
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var middle := size * 0.5
	for i in turns:
		var t := float(i) / (turns - 1)
		var p := edge[(first + i) % many]
		# It winds inward a little, so that its end lies beside its beginning.
		line.append(p + (middle - p).normalized() * lerpf(-1.5, 3.5, t))
		widths.append(wide * lerpf(0.75, 1.1, sin(PI * t)) * (0.78 + 0.44 * _wave(number + 5, i * 0.17)) * minf(1.0, minf(t, 1.0 - t) * 24.0 + 0.15))
	return _ribbon(line, widths, color, false)


## A band along some points, with soft edges so that it is smooth everywhere.
static func _ribbon(line: PackedVector2Array, widths: PackedFloat32Array, color: Color, closed: bool) -> Array:
	const SOFT := 0.9
	var many := line.size()
	if many < 2:
		return [PackedInt32Array(), PackedVector2Array(), PackedColorArray()]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var clear := Color(color, 0.0)
	for i in many:
		var before := line[posmod(i - 1, many)] if closed or i > 0 else line[0]
		var after := line[(i + 1) % many] if closed or i < many - 1 else line[many - 1]
		var way := (after - before).normalized().orthogonal()
		var half := widths[i] * 0.5
		points.append_array([line[i] - way * (half + SOFT), line[i] - way * maxf(0.0, half - SOFT * 0.4), line[i] + way * maxf(0.0, half - SOFT * 0.4), line[i] + way * (half + SOFT)])
		colors.append_array([clear, color, color, clear])
	for i in (many if closed else many - 1):
		var a := i * 4
		var b := (i + 1) % many * 4
		for k in 3:
			indices.append_array([a + k, b + k, a + k + 1, b + k, b + k + 1, a + k + 1])
	return [indices, points, colors]
