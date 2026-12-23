extends RefCounted
## Things that hang in the air and move in the wind. Each string or flag is one draw, and
## all its movement is in shaders/cloth.gdshader: nothing is worked out for it every frame.
##
##   world.add_child(Cloth.bunting(a, b, 0.5))        little flags between two places
##   world.add_child(Cloth.lights(a, b, 0.6))         paper lanterns: they shine when it is dark
##   pole.add_child(Cloth.flag("cat"))                a flag tied at its left side, at x = 0
##
## `a` and `b` are places in the frame of the node it is added to: on a planet they come from
## planet.ground_point(dir) + dir * height. `sag` is how far the rope hangs down in the middle.
## (Props.bunting() and Props.lights() are the same two.) Sewing (at the end) helps to
## make other cloths: a clothes line, a sail, a kite.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Lit := preload("res://scripts/props/lit.gd")
const SHADER := preload("res://shaders/cloth.gdshader")

const ROPE := [Color("dcc48d"), Color("b0925f")]
## The colours of the bunting, by turns.
const FLAGS := [Pal.RED, Pal.WHITE, Pal.LEAF, Pal.YELLOW, Pal.ROSE]

## No string is seen from further away than this many metres.
const SEEN := 95.0


## Little flags on a rope. `colors`: up to six [lit, shade] pairs, by turns.
static func bunting(from: Vector3, to: Vector3, sag := 0.4, colors := [], up := Vector3.ZERO) -> Node3D:
	var frame := _frame(from, to, up)
	var long := from.distance_to(to)
	var sew := Sewing.new()
	var kinds: Array = (colors if not colors.is_empty() else FLAGS).slice(0, 6)
	var rope := Line.new(long, sag, frame.basis.inverse() * -_up(from, to, up))
	sew.rope(rope, 0.008, 6, maxi(ceili(long / 0.22), 4))
	var many := maxi(roundi((long - 0.10) / 0.27), 1)
	for i in many:
		var t := (i + 0.5) / many * (1.0 - 0.10 / long) + 0.05 / long
		var paint: int = i % kinds.size()
		var sign_: int = 7 if (kinds[paint][0] as Color).get_luminance() < 0.62 else 0
		_pennant(sew, rope, t, 0.20, 0.25 + 0.012 * sin(i * 2.4), paint, sign_, i)
	var paints := kinds.duplicate()
	while paints.size() < 6:
		paints.append(kinds[0])
	paints.append(ROPE)
	paints.append(Pal.WHITE)
	return _hang(sew.done(), paints, frame, {"slack": 0.10 + sag * 0.12, "airy": 1.0}, "Bunting")


## Paper lanterns on a rope: round ones, long ones and cats, by turns. By day they are coloured paper, and
## when it is dark they shine. `colors`: up to four [lit, shade] pairs. `how`: "lit" as in make() of props.gd.
static func lights(from: Vector3, to: Vector3, sag := 0.5, colors := [], up := Vector3.ZERO, how := {}) -> Node3D:
	var frame := _frame(from, to, up)
	var long := from.distance_to(to)
	var sew := Sewing.new()
	var rope := Line.new(long, sag, frame.basis.inverse() * -_up(from, to, up))
	sew.rope(rope, 0.008, 6, maxi(ceili(long / 0.25), 4))
	var many := maxi(roundi(long / 0.72) - 1, 1)
	var shapes := ["cat", "round", "long", "round"]
	var order := [1, 0, 2, 3, 0, 1, 2]
	var places: Array[Vector3] = []
	for i in many:
		var t := (i + 1.0) / (many + 1.0)
		var at := rope.at(t)
		var turn := Basis(Vector3.UP, sin(i * 5.3) * 0.5) * Basis.from_scale(Vector3.ONE * (1.0 + 0.10 * sin(i * 3.1)))
		sew.model("prop_paper_lantern_" + String(shapes[i % 4]), Transform3D(turn, at), order[i % order.size()], Vector2(4.0 * t * (1.0 - t), fmod(i * 0.37, 1.0)))
		places.append(frame * (at + Vector3(0.0, -0.17, 0.0)))
	var paints := Paint.pairs("prop_paper_lantern_round")
	for k in 4:
		var pair: Array = colors[k] if k < colors.size() else paints[k]
		paints[k] = Paint.glass(pair[0], pair[1])
	var string := _hang(sew.done(), paints, frame, {"slack": 0.06 + sag * 0.08, "airy": 0.42}, "PaperLanterns")
	# In the dark they light up the ground below them.
	var glow := Lit.new()
	for at in places:
		glow.halos.append(frame.affine_inverse() * at)
	for k in clampi(roundi(long / 4.5), 1, 3):
		glow.lamps.append(rope.at((k + 0.5) / clampi(roundi(long / 4.5), 1, 3)) + Vector3(0.0, -0.35, 0.0))
	if how.get("lit") is String:
		glow.paints = true
	elif how.has("lit"):
		glow.when = "on" if how["lit"] else "off"
	glow.reach = 4.4
	glow.energy = 1.25
	string.add_child(glow)
	return string


## A flag that waves, tied to its pole along x = 0, its upper corner at zero: "cat" (a cat's head on red) or
## "long" (a narrow one with two tails). Its colours: [the cloth, the picture, the hem].
static func flag(kind := "cat", colors := []) -> MeshInstance3D:
	var paints: Array = [Pal.DENIM if kind == "long" else Pal.RED, Pal.WHITE, Pal.DENIM if kind == "long" else Pal.YELLOW, Pal.COFFEE_PAIR, Pal.WOOD, Pal.WOOD, Pal.WOOD, Pal.WOOD]
	for k in mini(colors.size(), 3):
		paints[k] = colors[k]
	var sew := Sewing.new()
	if kind == "long":
		_long_flag(sew)
	else:
		_cat_flag(sew)
	var shape := MeshInstance3D.new()
	shape.name = "Flag"
	shape.mesh = sew.done()
	shape.material_override = Paint.with(paints, SHADER)
	shape.visibility_range_end = SEEN + 30.0
	shape.extra_cull_margin = 0.4
	shape.set_meta("keep", true)
	return shape


# ------------------------------------------------------------ patterns

## One little flag hanging from the rope at `t`: a bow of cloth with a hem at its top, and a sign on it.
static func _pennant(sew: Sewing, rope: Line, t: float, wide: float, long: float, paint: int, sign_: int, number: int) -> void:
	var half := wide * 0.5 / rope.long
	var way := Vector2(4.0 * t * (1.0 - t), fmod(number * 0.382, 1.0))
	var left := rope.at(t - half)
	var right := rope.at(t + half)
	var side := (right - left) * 0.5
	var top := (left + right) * 0.5
	var down := rope.down * long
	# (across, along, how the light falls on it)
	var rows := [[1.0, 0.0], [0.93, 0.14], [0.60, 0.55], [0.0, 1.0]]
	var last := []
	for k in rows.size():
		var w: float = rows[k][0]
		var h: float = rows[k][1]
		var now := []
		for s: float in ([-1.0, 1.0] if w > 0.0 else [0.0]):
			var at := top + side * w * s + down * h + rope.down * 0.004
			now.append([at, Vector3(0.45 * s, 0.1, 1.0).normalized(), Vector2(long * h, 0.0)])
		if k > 0:
			var color := 7 if k == 1 and paint != 1 else (0 if k == 1 else paint)
			var a := sew.point(last[0][0], last[0][1], color, way, last[0][2])
			var b := sew.point(last[1][0], last[1][1], color, way, last[1][2])
			if now.size() == 2:
				var c := sew.point(now[1][0], now[1][1], color, way, now[1][2])
				sew.piece4(a, b, c, sew.point(now[0][0], now[0][1], color, way, now[0][2]))
			else:
				sew.piece(a, b, sew.point(now[0][0], now[0][1], color, way, now[0][2]))
		last = now
	# A dot or a heart on every second one, seen from both sides.
	if number % 2 == 0:
		return
	var middle := top + down * 0.40
	var size := 0.034
	var outline: Array[Vector2] = []
	if number % 4 == 1:
		for k in 7:
			outline.append(Vector2.from_angle(k / 7.0 * TAU) * 0.8)
	else:
		outline = [Vector2(0.0, -1.0), Vector2(0.75, -0.2), Vector2(0.95, 0.45), Vector2(0.55, 0.85), Vector2(0.0, 0.45), Vector2(-0.55, 0.85), Vector2(-0.95, 0.45), Vector2(-0.75, -0.2)]
	var over := side.normalized()
	for z: float in [-0.004, 0.004]:
		var hub := sew.point(middle + Vector3(0.0, 0.0, z), Vector3(0.0, 0.1, 1.0), sign_, way, Vector2(long * 0.40, 0.0))
		var ring := []
		for q in outline:
			ring.append(sew.point(middle + over * q.x * size - rope.down * q.y * size + Vector3(0.0, 0.0, z), Vector3(0.3 * q.x, 0.1, 1.0), sign_, way, Vector2(long * 0.40 - q.y * size, 0.0)))
		for k in ring.size():
			sew.piece(hub, ring[(k + 1) % ring.size()], ring[k])


static func _cat_flag(sew: Sewing) -> void:
	const WIDE := 0.84
	const HIGH := 0.54
	const NX := 22
	const NY := 14
	# How far a place is inside the cat's head (less than 0: outside it).
	var head := func(p: Vector2) -> float:
		var q := (p - Vector2(0.40, -0.295)) / Vector2(0.155, 0.128)
		var inside := (1.0 - q.length()) * 0.13
		for s: float in [-1.0, 1.0]:
			var a := Vector2(0.40 + 0.040 * s, -0.185)
			var b := Vector2(0.40 + 0.150 * s, -0.260)
			var c := Vector2(0.40 + 0.142 * s, -0.088)
			inside = maxf(inside, _in_triangle(p, a, b, c))
		return inside
	var numbers := []
	for i in NX + 1:
		for j in NY + 1:
			var x := WIDE * i / float(NX)
			var y := -HIGH * j / float(NY)
			var part := clampf(0.5 + float(head.call(Vector2(x, y))) * 14.0, 0.0, 1.0)
			numbers.append(sew.blend(Vector3(x, y, 0.0), Vector3.BACK, 0, 1, part, Vector2.ZERO, Vector2(0.0, x)))
	for i in NX:
		for j in NY:
			var a: int = numbers[i * (NY + 1) + j]
			var b: int = numbers[(i + 1) * (NY + 1) + j]
			var c: int = numbers[(i + 1) * (NY + 1) + j + 1]
			var d: int = numbers[i * (NY + 1) + j + 1]
			sew.piece4(a, b, c, d)
	# The hem at its loose end, the eyes and the nose, on both sides.
	for z: float in [-0.006, 0.006]:
		for j in NY:
			var y0 := -HIGH * j / float(NY)
			var y1 := -HIGH * (j + 1.0) / float(NY)
			var q := []
			for p: Vector2 in [Vector2(WIDE - 0.055, y0), Vector2(WIDE + 0.004, y0), Vector2(WIDE + 0.004, y1), Vector2(WIDE - 0.055, y1)]:
				q.append(sew.point(Vector3(p.x, p.y, z), Vector3.BACK, 2, Vector2.ZERO, Vector2(0.0, p.x)))
			sew.piece4(q[0], q[1], q[2], q[3])
		for s: float in [-1.0, 1.0]:
			sew.stroke([Vector2(0.40 + 0.036 * s, -0.300), Vector2(0.40 + 0.055 * s, -0.283), Vector2(0.40 + 0.083 * s, -0.283), Vector2(0.40 + 0.102 * s, -0.300)], 0.013, z * 1.5, 3)
			sew.stroke([Vector2(0.40, -0.338), Vector2(0.40 + 0.014 * s, -0.352), Vector2(0.40 + 0.034 * s, -0.352), Vector2(0.40 + 0.046 * s, -0.340)], 0.009, z * 1.5, 3)
		var nose := []
		for p: Vector2 in [Vector2(0.385, -0.318), Vector2(0.415, -0.318), Vector2(0.40, -0.336)]:
			nose.append(sew.point(Vector3(p.x, p.y, z * 1.5), Vector3.BACK, 0, Vector2.ZERO, Vector2(0.0, p.x)))
		sew.piece(nose[0], nose[1], nose[2])


## Metres from `p` to the nearest side of a triangle, if it is inside; less than 0 outside.
static func _in_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> float:
	var turn := signf((b - a).cross(c - a))
	var inside := INF
	for side: Array in [[a, b], [b, c], [c, a]]:
		var way: Vector2 = side[1] - side[0]
		inside = minf(inside, way.cross(p - side[0]) * turn / way.length())
	return inside


static func _long_flag(sew: Sewing) -> void:
	const LONG := 1.55
	const N := 18
	var last := []
	for i in N + 1:
		var x := LONG * i / float(N)
		var half := lerpf(0.150, 0.075, x / LONG)
		var fork := maxf(x - LONG * 0.74, 0.0) / (LONG * 0.26) * half * 0.92
		var now := []
		for y: Array in [[half, 0], [half * 0.34 if fork <= 0.0 else maxf(half * 0.34, fork), 0], [half * 0.34 if fork <= 0.0 else maxf(half * 0.34, fork), 1], [fork, 1], [-fork, 1], [minf(-half * 0.34, -fork), 1], [minf(-half * 0.34, -fork), 2], [-half, 2]]:
			now.append(sew.point(Vector3(x, float(y[0]) - 0.16, 0.0), Vector3.BACK, y[1], Vector2.ZERO, Vector2(0.0, x)))
		if i > 0:
			for k in [0, 2, 4, 6]:
				sew.piece4(last[k], now[k], now[k + 1], last[k + 1])
			if fork <= 0.0:
				sew.piece4(last[3], now[3], now[4], last[4])
		last = now


# ------------------------------------------------------------ putting it up

static func _up(from: Vector3, to: Vector3, up: Vector3) -> Vector3:
	if up != Vector3.ZERO:
		return up.normalized()
	var middle := (from + to) * 0.5
	return middle.normalized() if middle.length() > 20.0 else Vector3.UP


## Its own frame: X from one end to the other, Y up, zero in the middle between them.
static func _frame(from: Vector3, to: Vector3, up: Vector3) -> Transform3D:
	var x := (to - from).normalized()
	var y := _up(from, to, up)
	y = (y - x * y.dot(x)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)


static func _hang(mesh: ArrayMesh, paints: Array, frame: Transform3D, how: Dictionary, called: String) -> Node3D:
	var shape := MeshInstance3D.new()
	shape.name = called
	shape.mesh = mesh
	shape.material_override = Paint.with(paints, SHADER, how)
	shape.transform = frame
	shape.visibility_range_end = SEEN
	shape.extra_cull_margin = 0.3
	shape.set_meta("keep", true)
	return shape


## A rope between two ends that hangs down in the middle.
class Line:
	var long: float
	var sag: float
	var down: Vector3  # which way things hang, in the string's own frame

	func _init(how_long: float, how_deep: float, which_way: Vector3) -> void:
		long = how_long
		sag = how_deep
		down = which_way

	func at(t: float) -> Vector3:
		return Vector3((t - 0.5) * long, 0.0, 0.0) + down * sag * 4.0 * t * (1.0 - t)


## Sews points together into one cloth. Paints are numbers from 0 to 7. `way` and `hang` are what
## shaders/cloth.gdshader reads: [how far its place on the rope swings 0–1, when it moves 0–1] and
## [metres it hangs below the rope, metres from the pole it is tied to].
class Sewing:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var first := PackedColorArray()
	var second := PackedFloat32Array()
	var ways := PackedVector2Array()
	var hangs := PackedVector2Array()
	var corners := PackedInt32Array()

	## A new point; gives its number.
	func point(at: Vector3, normal: Vector3, paint: int, way := Vector2.ZERO, hang := Vector2.ZERO) -> int:
		return blend(at, normal, paint, paint, 1.0, way, hang)

	## A point between two paints: `part` of the second. (Where they are equal the skin changes from one to the other.)
	func blend(at: Vector3, normal: Vector3, paint: int, other: int, part: float, way := Vector2.ZERO, hang := Vector2.ZERO) -> int:
		var much := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		much[paint] += 1.0 - part
		much[other] += part
		points.append(at)
		normals.append(normal)
		first.append(Color(much[0], much[1], much[2], much[3]))
		for k in 4:
			second.append(much[k + 4])
		ways.append(way)
		hangs.append(hang)
		return points.size() - 1

	## Three points become a piece of cloth. It has two sides; its normals belong to the side from
	## where the points are seen to go round clockwise.
	func piece(a: int, b: int, c: int) -> void:
		corners.append(a)
		corners.append(b)
		corners.append(c)

	func piece4(a: int, b: int, c: int, d: int) -> void:
		piece(a, b, c)
		piece(a, c, d)

	## A painted line on a flag, `z` metres before it.
	func stroke(line: Array, wide: float, z: float, paint: int) -> void:
		var last := []
		for i in line.size():
			var p: Vector2 = line[i]
			var way: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - (line[maxi(i - 1, 0)] as Vector2)).normalized()
			var w := wide * (0.5 if i > 0 and i < line.size() - 1 else 0.2)
			var side := way.orthogonal() * w
			var now := []
			for q: Vector2 in [p + side, p - side]:
				now.append(point(Vector3(q.x, q.y, z), Vector3.BACK, paint, Vector2.ZERO, Vector2(0.0, q.x)))
			if i > 0:
				piece4(last[1], now[1], now[0], last[0])
			last = now

	## A rope along a Line, `thick` metres from its middle, in so many pieces.
	func rope(line: Line, thick: float, paint: int, pieces: int) -> void:
		var last := []
		for i in pieces + 1:
			var t := i / float(pieces)
			var now := []
			for k in 3:
				var out := Vector3(0.0, cos(k * TAU / 3.0), sin(k * TAU / 3.0))
				now.append(point(line.at(t) + out * thick, out, paint, Vector2(4.0 * t * (1.0 - t), 0.0)))
			if i > 0:
				for k in 3:
					piece4(last[k], now[k], now[(k + 1) % 3], last[(k + 1) % 3])
			last = now

	## A whole model of the kit that hangs from `at`. Its first paint is changed to number `paint`.
	func model(called: String, at: Transform3D, paint: int, way: Vector2) -> void:
		var arrays: Array = Paint.shape(called)
		var own: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var start := points.size()
		points.append_array(at * own)
		normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		first.append_array(_repainted(called, arrays, paint))
		second.append_array(arrays[Mesh.ARRAY_CUSTOM0])
		var same := PackedVector2Array()
		same.resize(own.size())
		same.fill(way)
		ways.append_array(same)
		hangs.append_array(_hanging(called, own))
		var from := corners.size()
		corners.append_array(arrays[Mesh.ARRAY_INDEX])
		for i in range(from, corners.size()):
			corners[i] += start

	static var _painted := {}
	static var _hung := {}

	static func _repainted(called: String, arrays: Array, paint: int) -> PackedColorArray:
		var key := [called, paint]
		if not _painted.has(key):
			var colors: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
			if paint > 0:
				for i in colors.size():
					if colors[i].r > 0.5:
						colors[i] = [Color(0, 1, 0, 0), Color(0, 0, 1, 0), Color(0, 0, 0, 1)][paint - 1]
			_painted[key] = colors
		return _painted[key]

	static func _hanging(called: String, own: PackedVector3Array) -> PackedVector2Array:
		if not _hung.has(called):
			var hang := PackedVector2Array()
			for p in own:
				hang.append(Vector2(maxf(-p.y, 0.0), 0.0))
			_hung[called] = hang
		return _hung[called]

	func done() -> ArrayMesh:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_COLOR] = first
		all[Mesh.ARRAY_CUSTOM0] = second
		all[Mesh.ARRAY_TEX_UV] = ways
		all[Mesh.ARRAY_TEX_UV2] = hangs
		all[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, Paint.FORMAT)
		return mesh
