extends RefCounted
## The parts houses are made of. building.gd is this and more: read its header first.
##
## A part is put on a FRAME: a Transform3D whose origin is on the wall, whose Y goes up and
## whose -Z points out of the wall (toward whoever looks at it). on("front", x, y) of
## building.gd gives such a frame anywhere on a wall of the house. Measures are metres.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Painted := preload("res://scripts/painted.gd")

# The colours of houses, [lit, shade] each, besides those of pal.gd.
const PLASTER := [Color("f6eec6"), Color("d6c591")]
const PLASTER_WARM := [Color("f3dca6"), Color("cfae78")]
const PLASTER_ROSE := [Color("f2b8a8"), Color("cb8a83")]
const PLASTER_SKY := [Color("b9d0cd"), Color("8aa7ab")]
const PLASTER_MINT := [Color("bfdcae"), Color("8db58c")]
## The red ochre paint of Finnish cottages, and the white of their corners.
const OCHRE := [Color("bb4a37"), Color("8a3130")]
const CORNER := [Color("fbf4dc"), Color("d9cba6")]
const TIMBER := [Color("6e4833"), Color("4b2f24")]
const TIMBER_PALE := [Color("a97a52"), Color("7b5338")]
const LOG := [Color("a8754c"), Color("754a32")]
const LOG_END := [Color("d9b27c"), Color("a87f55")]
const STONE := [Color("c3bb9d"), Color("918a72")]
const STONE_WARM := [Color("d0bd98"), Color("9f8b6c")]
const STONE_DARK := [Color("a29b86"), Color("77705f")]
const MORTAR := [Color("8d8469"), Color("665f4e")]
const TURF := [Color("7fb56a"), Color("4f8757")]
const EARTH := [Color("7c5a3f"), Color("553c2d")]
## The dark between boards and under floors.
const UNDER := [Color("4a3024"), Color("35211a")]
const IRON := [Color("5b5148"), Color("3d352f")]
const GILT := [Color("f0c75e"), Color("c4953a")]
const SMOKE := [Color("fffbea"), Color("dcd6c4")]
## Light behind a window: in the middle, and toward its edges.
const LIGHT := Color("ffe9a0")
const LIGHT_LOW := Color("f8cf7c")
const LIGHT_DIM := Color("e0a95e")

const FLOWERS := [[Color("da2c38"), Color("a31f33")], [Color("fffbe2"), Color("e6dcb4")], [Color("ee8a8a"), Color("c9606a")], [Color("f2c94c"), Color("c99a2e")], [Color("b98cc4"), Color("8a6399")]]

var rng := RandomNumberGenerator.new()
## What is seen from outside, what is inside, and the cloth that moves in the wind.
var out := Painted.new()
var inner := Painted.new()
## Small things inside: one sees them only from near (open_house.gd: FINE). `far` gets a plain box for each of them by itself.
var fine := Painted.new()
var far := Painted.new()
var cloth := Painted.new()
## Only throws the shadow: the big plain shapes (the small ones throw none).
var caster := Painted.new()
## What is solid: [size of a box, or Vector2(radius, height) of a post; its place; what it is].
var solids: Array = []
## What the next solid things are: "wall" (walls and roofs: the camera stops at them, unless she is inside),
## "floor" (what one walks on: the camera always stops there) or "thing" (furniture, posts: it never does).
var solid_as := "wall"
## Things with a node of their own: smoke, hanging signs.
var extras: Array[Node3D] = []


## Adds such a thing. It belongs to the side of the house that is being built, and goes with it when that is taken away.
func extra(it: Node3D) -> Node3D:
	it.set_meta("side", out.side)
	extras.append(it)
	return it


# ------------------------------------------------------------ small helpers

## A frame `x` to the side, `y` up and `forward` out from `frame`, turned by `turn` degrees.
static func shift(frame: Transform3D, x: float, y: float, forward := 0.0, turn := Vector3.ZERO) -> Transform3D:
	var at := frame * Vector3(x, y, -forward)
	if turn == Vector3.ZERO:
		return Transform3D(frame.basis, at)
	return Transform3D(frame.basis * Basis.from_euler(turn * (PI / 180.0)), at)


## The same with a size of its own along each way.
static func sized(frame: Transform3D, size: Vector3) -> Transform3D:
	return Transform3D(frame.basis.scaled_local(size), frame.origin)


## How high the ground is beside a house: the first planet is round, and a few metres away it is already lower.
static func ground(x: float, z: float, planet_radius := 60.0) -> float:
	return -(x * x + z * z) / (2.0 * planet_radius)


func pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## A number near `middle`, at most `off` away from it.
func near(middle: float, off: float) -> float:
	return middle + rng.randf_range(-off, off)


## Something solid: a box of this size round `centre` in `frame`. `what`: see solid_as.
func solid(frame: Transform3D, size: Vector3, centre := Vector3.ZERO, what := "") -> void:
	solids.append([size, Transform3D(frame.basis.orthonormalized(), frame * centre), what if what != "" else solid_as])


func solid_post(frame: Transform3D, radius: float, high: float, what := "") -> void:
	solids.append([Vector2(radius, high), Transform3D(frame.basis.orthonormalized(), frame * Vector3(0.0, high * 0.5, 0.0)), what if what != "" else solid_as])


## A flat mound with sloping sides that one walks up to from everywhere: `high` metres, as wide as `low` (radius) on the
## ground and `top` above. A step of more than 8 cm stops her, so this goes round a doorstep.
func solid_mound(frame: Transform3D, low: float, top: float, high: float, what := "floor", planet_radius := 60.0) -> void:
	var points := PackedVector3Array()
	for i in 14:
		var way := Vector3(sin(i * TAU / 14.0), 0.0, cos(i * TAU / 14.0))
		# Its foot goes into the ground, which falls away from the middle of the house: an edge would stop her.
		var foot := frame.origin + way * low
		points.append(way * low + Vector3(0.0, minf(0.0, ground(foot.x, foot.z, planet_radius) - 0.04 - foot.y), 0.0))
		points.append(way * top + Vector3(0.0, high, 0.0))
	solids.append([points, Transform3D(frame.basis.orthonormalized(), frame.origin), what])


## The slope one does not see round a low floor without a railing (`area`: its x and z, `high`: its top): she runs up on
## it from every side instead of sliding along its edge.
func solid_kerb(area: Rect2, high: float, wide := 0.65) -> void:
	var points := PackedVector3Array()
	var foot := area.grow(wide)
	for k in 4:
		var way := Vector2(float(k % 2), float(k / 2))
		var top := area.position + area.size * way
		var low := foot.position + foot.size * way
		points.append(Vector3(top.x, high, top.y))
		points.append(Vector3(low.x, ground(low.x, low.y) - 0.05, low.y))
	solids.append([points, Transform3D.IDENTITY, "floor"])


## Adds a shape both to what is seen and to what throws the shadow.
func both(shape: Array, at: Transform3D, colors: Array, grain := 0.0) -> void:
	out.add(shape, at, colors, grain)
	caster.add(shape, at, colors)


# ------------------------------------------------------------ wood

## A beam from `a` to `b` (in `frame`), its broad side out of the wall. It is never quite
## straight and never the same width all along.
func beam(frame: Transform3D, a: Vector3, b: Vector3, wide := 0.18, thick := 0.09, colors := TIMBER, bow := 0.012, to: Painted = out, ends := 0) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 0.001)
	var aside := way.cross(Vector3.FORWARD).normalized()
	if aside == Vector3.ZERO:
		aside = Vector3.RIGHT
	var count := clampi(roundi(long / 0.9), 1, 4) + 1
	var line := []
	var wides := []
	var off := near(0.0, bow)
	for i in count:
		var t := float(i) / (count - 1)
		line.append(a.lerp(b, t) + aside * off * sin(t * PI))
		wides.append(wide * near(1.0, 0.07))
	to.add(Painted.bar(line, wides, thick, Vector3.FORWARD, minf(0.02, thick * 0.35), ends, ends > 0), frame, Painted.tone(colors, near(0.0, 0.05)), 0.9)


## A curved brace from `a` to `b` that bulges `bulge` metres to its right.
func brace(frame: Transform3D, a: Vector3, b: Vector3, bulge := 0.12, wide := 0.13, thick := 0.08, colors := TIMBER, to: Painted = out) -> void:
	var way := (b - a).normalized()
	var aside := way.cross(Vector3.FORWARD).normalized()
	var line := []
	for i in 6:
		var t := i / 5.0
		line.append(a.lerp(b, t) + aside * bulge * sin(t * PI))
	to.add(Painted.bar(line, [wide * 1.15, wide * 0.95, wide * 0.9, wide * 0.9, wide * 0.95, wide * 1.15], thick, Vector3.FORWARD, 0.018, 0), frame, colors, 0.9)


## A post that stands on `at`: square with cut edges, a wider foot and a head.
func post(at: Vector3, high: float, thick := 0.16, colors := TIMBER, foot := true, to: Painted = out) -> void:
	var line := [at, at + Vector3(near(0.0, 0.012), high * 0.5, near(0.0, 0.012)), at + Vector3(0.0, high, 0.0)]
	var body := Painted.bar(line, [thick * 1.06, thick * 0.96, thick], thick, Vector3.FORWARD, 0.03)
	to.add(body, Transform3D.IDENTITY, colors, 0.9)
	if to == out:
		caster.add(body, Transform3D.IDENTITY, colors)
	if foot:
		to.put(Painted.block(Vector3(thick * 1.7, 0.14, thick * 1.7), 0.03), at + Vector3(0.0, 0.07, 0.0), colors, Vector3.ZERO, 1.0, 0.6)
		to.put(Painted.block(Vector3(thick * 1.6, 0.09, thick * 1.6), 0.025), at + Vector3(0.0, high - 0.045, 0.0), colors, Vector3.ZERO, 1.0, 0.6)


## Boards side by side from x0 to x1 and z0 to z1 at the height y: a floor or a deck. They
## run along z, or along x with `across`.
func deck(x0: float, x1: float, z0: float, z1: float, y: float, colors: Array, wide := 0.24, across := false, to: Painted = inner, thick := 0.05) -> void:
	var tones := Painted.tones(colors, 0.07)
	var low := z0 if across else x0
	var high := z1 if across else x1
	var count := maxi(1, roundi((high - low) / wide))
	var step := (high - low) / count
	var a := x0 if across else z0
	var b := x1 if across else z1
	# Dark under the boards, or the grass would shine through the gaps.
	to.add(Painted._box(Vector3(x1 - x0 - 0.03, 0.01, z1 - z0 - 0.03)), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, y - thick * 0.75, (z0 + z1) * 0.5)), UNDER)
	for i in count:
		var mid := low + (i + 0.5) * step
		# Long floors have a joint here and there.
		var cuts := [a, b]
		if b - a > 2.6:
			cuts.insert(1, lerpf(a, b, 0.3 + 0.4 * fposmod(i * 0.618, 1.0)))
		for k in cuts.size() - 1:
			var from: float = cuts[k] + (0.006 if k > 0 else 0.0)
			var till: float = cuts[k + 1] - (0.006 if k < cuts.size() - 2 else 0.0)
			var size := Vector3(step - 0.014, thick, till - from)
			var at := Vector3(mid, y - thick * 0.5 - rng.randf() * 0.006, (from + till) * 0.5)
			if across:
				at = Vector3((from + till) * 0.5, at.y, mid)
			to.add(top_board(size), Transform3D(Basis(Vector3.UP, PI * 0.5) if across else Basis.IDENTITY, at), tones[(i * 7 + k * 3) % tones.size()], 1.0)


## A floor board: only what can be seen of it, its top and its edges. Along z, round its middle.
static func top_board(size: Vector3, soft := 0.012) -> Array:
	var key := ["top", size.snappedf(0.001), soft]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var h := size * 0.5
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	for ring: Array in [[h.x, h.z, -h.y, 0.0], [h.x, h.z, h.y - soft, 0.55], [h.x - soft, h.z - soft, h.y, 1.0]]:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(Vector3(c.x * float(ring[0]), ring[2], c.y * float(ring[1])))
			normals.append(Vector3(c.x * (1.0 - float(ring[3])), ring[3], c.y * (1.0 - float(ring[3])) * 0.6).normalized())
			along.append(Vector2(c.y * float(ring[1]), c.x * float(ring[0])))
	var corners := PackedInt32Array()
	for r in 2:
		for i in 4:
			Painted._quad(points, normals, corners, r * 4 + i, r * 4 + (i + 1) % 4, r * 4 + 4 + (i + 1) % 4, r * 4 + 4 + i)
	Painted._quad(points, normals, corners, 8, 9, 10, 11)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], [[0, 1, 9, 8], [1, 2, 10, 9], [2, 3, 11, 10], [3, 0, 8, 11], [8, 9, 10, 11]]))


# ------------------------------------------------------------ stone

## A field stone set in a wall, seen from -Z: about 1 metre wide and high, 0.5 deep. `which`: one of six.
static func stone_shape(which: int) -> Array:
	var key := ["stone", which]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var made := RandomNumberGenerator.new()
	made.seed = 40 + which
	var sides := 7
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var turn := made.randf() * TAU
	var wobble := []
	for i in sides:
		wobble.append(made.randf_range(0.84, 1.08))
	points.append(Vector3(made.randf_range(-0.08, 0.08), made.randf_range(-0.08, 0.08), -0.5))
	for ring: Array in [[0.36, -0.43], [0.5, 0.0]]:
		for i in sides:
			var a := turn + i * TAU / sides
			# Rather a pillow than a ball.
			var square := 1.0 / maxf(absf(cos(a)), absf(sin(a)))
			var r: float = float(ring[0]) * wobble[i] * lerpf(1.0, square, 0.45)
			points.append(Vector3(cos(a) * r, sin(a) * r, ring[1]))
	along.resize(points.size())
	for i in sides:
		var j := (i + 1) % sides
		corners.append_array([0, 1 + i, 1 + j])
		corners.append_array([1 + i, 1 + sides + i, 1 + j, 1 + sides + i, 1 + sides + j, 1 + j])
	Painted._shapes[key] = [points, Painted.soft_normals(points, corners), along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], range(sides).map(func(i: int) -> Array: return [0, 1 + sides + i, 1 + sides + (i + 1) % sides])))


## A wall of field stones on `frame` from x0 to x1 and y0 to y1. `free(x, y)`: false where there
## is a hole. Stones are about `size` metres.
func stones(frame: Transform3D, x0: float, x1: float, y0: float, y1: float, size := 0.34, colors := STONE, free := Callable(), to: Painted = out) -> void:
	var tones := Painted.tones(colors, 0.1, 3) + [STONE_WARM, STONE_DARK]
	var rows := maxi(1, roundi((y1 - y0) / (size * 0.78)))
	var high := (y1 - y0) / rows
	for j in rows:
		var x := x0
		while x < x1 - 0.02:
			var wide := size * rng.randf_range(0.8, 1.45)
			if x + wide > x1 - size * 0.45:
				wide = x1 - x
			var at := Vector3(x + wide * 0.5, y0 + (j + 0.5) * high, 0.0)
			if not free.is_valid() or free.call(at.x, at.y):
				var shape := stone_shape(rng.randi() % 6)
				var turned := Basis(Vector3.BACK, near(0.0, 0.12)).scaled_local(Vector3(wide * 0.98, high * near(1.02, 0.08), near(0.16, 0.04)))
				to.add(shape, frame * Transform3D(turned, at + Vector3(0.0, near(0.0, high * 0.05), 0.0)), tones[rng.randi() % tones.size()])
			x += wide


# ------------------------------------------------------------ windows and doors

## A frame of boards round a hole: {x, y, wide, high, arch, low}, see building.gd. `wide` is how
## broad the boards are, `thick` how far they stand out.
func casing(frame: Transform3D, hole: Dictionary, wide := 0.12, thick := 0.06, colors := CORNER, sill := true, to: Painted = out) -> void:
	var x: float = hole["x"]
	var y: float = hole["y"]
	var w: float = hole["wide"]
	var h: float = hole["high"]
	var half := w * 0.5 + wide * 0.4
	var arch: float = hole.get("arch", 0.0)
	var under: float = hole.get("low", 0.0)
	var z := -thick * 0.5
	if arch > 0.05 or under > 0.05:
		var line := []
		if under > 0.05:
			# Quite round, or an egg: one ring.
			for i in 21:
				var a := i * TAU / 20.0
				line.append(Vector3(x + sin(a) * half, y + h * 0.5 + cos(a) * (h * 0.5 + wide * 0.4), z))
			to.add(Painted.bar(line, wide, thick, Vector3.FORWARD, 0.018, 0, false), frame, colors, 0.5)
			return
		var spring := y + h - arch * w * 0.5
		line.append(Vector3(x - half, y - 0.02, z))
		line.append(Vector3(x - half, lerpf(y, spring, 0.6), z))
		for i in 11:
			var a := PI - i * PI / 10.0
			line.append(Vector3(x + cos(a) * half, spring + sin(a) * (arch * w * 0.5 + wide * 0.4), z))
		line.append(Vector3(x + half, lerpf(y, spring, 0.6), z))
		line.append(Vector3(x + half, y - 0.02, z))
		to.add(Painted.bar(line, wide, thick, Vector3.FORWARD, 0.018, 1, false), frame, colors, 0.5)
	else:
		for s: float in [-1.0, 1.0]:
			to.add(Painted.bar([Vector3(x + half * s, y - 0.03, z), Vector3(x + half * s, y + h + 0.02, z)], [wide * near(1.02, 0.05), wide * near(1.0, 0.05)], thick, Vector3.FORWARD, 0.016, 1, false), frame, colors, 0.5)
		# The board on top reaches a little over the others, and has a little roof.
		var up := y + h + wide * 0.45
		to.add(Painted.bar([Vector3(x - half - wide * 0.8, up, z - 0.008), Vector3(x, up + 0.018, z - 0.008), Vector3(x + half + wide * 0.8, up, z - 0.008)], wide * 1.05, thick + 0.016, Vector3.FORWARD, 0.018, 1, false), frame, colors, 0.5)
		to.add(Painted.bar([Vector3(x - half - wide * 1.05, up + wide * 0.56, z - 0.02), Vector3(x, up + wide * 0.56 + 0.018, z - 0.02), Vector3(x + half + wide * 1.05, up + wide * 0.56, z - 0.02)], 0.035, thick + 0.07, Vector3.FORWARD, 0.012, 1, false), frame, colors, 0.3)
	if sill:
		to.add(Painted.bar([Vector3(x - half - wide * 0.9, y - 0.05, z - 0.045), Vector3(x + half + wide * 0.9, y - 0.05, z - 0.045)], 0.075, thick + 0.1, Vector3.FORWARD, 0.02, 1, false), frame, colors, 0.5)


## How high the hole reaches at `x`, and how low.
static func hole_top(hole: Dictionary, x: float) -> float:
	var half: float = hole["wide"] * 0.5
	var k := clampf((x - float(hole["x"])) / half, -1.0, 1.0)
	return hole["y"] + hole["high"] - float(hole.get("arch", 0.0)) * half * (1.0 - sqrt(1.0 - k * k)) * _tallness(hole)


static func hole_low(hole: Dictionary, x: float) -> float:
	var half: float = hole["wide"] * 0.5
	var k := clampf((x - float(hole["x"])) / half, -1.0, 1.0)
	return hole["y"] + float(hole.get("low", 0.0)) * half * (1.0 - sqrt(1.0 - k * k)) * _tallness(hole)


## An egg-shaped hole has arches higher than half a circle.
static func _tallness(hole: Dictionary) -> float:
	return float(hole["high"]) / float(hole["wide"]) if hole.get("low", 0.0) > 0.05 else 1.0


## The hole as a list of points going round it, clockwise as seen from outside.
static func hole_edge(hole: Dictionary, less := 0.0) -> Array:
	var x: float = hole["x"]
	var half: float = hole["wide"] * 0.5
	var points := []
	var steps := 10 if hole.get("arch", 0.0) > 0.05 or hole.get("low", 0.0) > 0.05 else 1
	for i in steps + 1:
		var k := -cos(i * PI / steps)
		points.append(Vector2(x + k * (half - less), hole_top(hole, x + k * half) - less))
	for i in steps + 1:
		var k := cos(i * PI / steps)
		points.append(Vector2(x + k * (half - less), hole_low(hole, x + k * half) + less))
	return points


## The pane of a window, `deep` metres behind the wall's face: warm light, brighter in the
## middle. With `through` there is none: one sees in.
func pane(frame: Transform3D, hole: Dictionary, deep := 0.05, light := LIGHT, to: Painted = out) -> void:
	var edge := hole_edge(hole)
	var mid := Vector2(hole["x"], float(hole["y"]) + float(hole["high"]) * 0.56)
	var warm := light.lerp(LIGHT_LOW, 0.75)
	var rings := [[1.0, warm], [0.8, light.lerp(LIGHT_LOW, 0.3)], [0.5, light]]
	var z := deep
	for k in rings.size():
		var outer: float = rings[k][0]
		var inside: float = rings[k + 1][0] if k + 1 < rings.size() else 0.0
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for i in edge.size() + 1:
			var p: Vector2 = edge[i % edge.size()]
			var q := mid + (p - mid) * outer
			a.append(Vector3(q.x, q.y, z))
			q = mid + (p - mid) * inside
			b.append(Vector3(q.x, q.y, z))
		to.add(Painted.sheet([a, b]), frame, [rings[k][1]])


## Two curtains behind the bars of a window, drawn aside.
func curtains(frame: Transform3D, hole: Dictionary, colors: Array, deep := 0.036, to: Painted = out) -> void:
	var w: float = hole["wide"]
	var h: float = hole["high"]
	for s: float in [-1.0, 1.0]:
		var outer := PackedVector3Array()
		var fold := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			var y: float = hole["y"] + h * (1.0 - t)
			var edge := float(hole["x"]) + s * w * 0.5
			var k := clampf((y - float(hole["y"]) - h * 0.5) / (h * 0.5), -1.0, 1.0)
			if hole.get("low", 0.0) > 0.05 or (hole.get("arch", 0.0) > 0.05 and k > 0.0):
				edge = float(hole["x"]) + s * w * 0.5 * sqrt(maxf(0.0, 1.0 - k * k * float(hole.get("arch", 0.0))))
			var reach := w * (0.44 - 0.34 * pow(sin(minf(t * 1.5, 1.0) * PI * 0.5), 1.6) + (0.05 * (t - 0.66) if t > 0.66 else 0.0))
			outer.append(Vector3(edge, y, deep))
			fold.append(Vector3(edge - s * minf(reach, absf(edge - float(hole["x"]))), y, deep))
		to.add(Painted.sheet([outer, fold] if s < 0.0 else [fold, outer], false, true), frame, colors)


## The black shape of a cat who sits in a lit window and looks out.
func cat_in_window(frame: Transform3D, hole: Dictionary, size := 0.34, along := 0.0, to: Painted = out) -> void:
	to.add(Painted.relief(picture("cat", size), 0.006, 0.001), shift(frame, float(hole["x"]) + along, float(hole["y"]) + size * 0.5 - 0.01, -0.036), [Color("54332a")])


## The thin bars across a window: `down` upright ones and `across` lying ones, and the sash round them.
func bars(frame: Transform3D, hole: Dictionary, down := 1, across := 1, colors := CORNER, thin := 0.035, deep := 0.0, to: Painted = out) -> void:
	var x: float = hole["x"]
	var w: float = hole["wide"]
	var y: float = hole["y"]
	var h: float = hole["high"]
	# The sash: along the edge of the hole, just inside the boards round it.
	var edge := hole_edge(hole, thin * 0.4)
	var line := []
	for p: Vector2 in edge:
		line.append(Vector3(p.x, p.y, deep))
	line.append(line[0])
	if edge.size() > 4:
		to.add(Painted.bar(line, thin * 1.5, 0.05, Vector3.FORWARD, 0.0, 0), frame, colors)
	else:
		for i in 4:
			to.add(Painted.bar([line[i], line[i + 1]], thin * 1.5, 0.05, Vector3.FORWARD, 0.0, 0), frame, colors)
	for i in down:
		var at := x + w * ((i + 1.0) / (down + 1.0) - 0.5)
		to.add(Painted.bar([Vector3(at, hole_low(hole, at), deep), Vector3(at, hole_top(hole, at), deep)], thin, 0.04, Vector3.FORWARD, 0.0, 0), frame, colors)
	for i in across:
		var at := y + h * ((i + 1.0) / (across + 1.0) + (0.06 if across == 1 else 0.0))
		var reach := w * 0.5
		if hole.get("low", 0.0) > 0.05:
			var k := (at - y - h * 0.5) / (h * 0.5)
			reach *= sqrt(maxf(0.0, 1.0 - k * k))
		to.add(Painted.bar([Vector3(x - reach, at, deep), Vector3(x + reach, at, deep)], thin, 0.036, Vector3.FORWARD, 0.0, 0), frame, colors)


## Two shutters, open against the wall on both sides of a hole, with something cut into them:
## "heart", "paw", "moon", "fish" or "".
func shutters(frame: Transform3D, hole: Dictionary, colors: Array, cut := "heart", gap := 0.13) -> void:
	var w: float = hole["wide"]
	var h: float = hole["high"]
	var wide := clampf(w * 0.48, 0.26, 0.5)
	var arch: float = hole.get("arch", 0.0)
	for s: float in [-1.0, 1.0]:
		var at := shift(frame, float(hole["x"]) + s * (w * 0.5 + gap + wide * 0.5), hole["y"], 0.035, Vector3(near(0.0, 0.8), -s * 7.0, near(0.0, 0.8)))
		var boards := 3
		for i in boards:
			var x := (i + 0.5 - boards * 0.5) * wide / boards
			# With an arched window they are lower on the outside.
			var low := arch * w * 0.42 * pow((i + 0.5) / boards if s > 0.0 else 1.0 - (i + 0.5) / boards, 2.0)
			out.add(slat_shape(), sized(shift(at, x, 0.0, -0.018), Vector3(wide / boards - 0.008, h - low, 0.036)), Painted.tone(colors, near(0.0, 0.05)), 0.8)
		for y: float in [0.17, 0.74 if arch > 0.3 else 0.83]:
			out.add(slat_shape(), sized(shift(at, 0.0, h * y - 0.035, 0.012), Vector3(wide * 0.94, 0.07, 0.028)), Painted.tone(colors, -0.08), 0.8)
			out.put(Painted.ball(0.013, 5, 3), at * Vector3(-wide * 0.3, h * y, -0.045), IRON)
			out.put(Painted.ball(0.013, 5, 3), at * Vector3(wide * 0.3, h * y, -0.045), IRON)
		if cut != "":
			out.add(Painted.relief(picture(cut, wide * 0.42), 0.006, 0.002), shift(at, 0.0, h * 0.5, 0.018), Painted.tone(colors, -0.45))
		caster.add(Painted._box(Vector3(wide, h, 0.03)), shift(at, 0.0, h * 0.5), colors)


## A board on a wall or another board: 1 wide, 1 high from the origin up, standing 1 out toward -Z. It has no back.
static func slat_shape() -> Array:
	var key := ["batten"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for y: float in [0.0, 1.0]:
		for p: Array in [[-0.5, 0.0, Vector3.LEFT], [-0.5, -0.75, Vector3.LEFT], [-0.44, -1.0, Vector3.FORWARD], [0.44, -1.0, Vector3.FORWARD], [0.5, -0.75, Vector3.RIGHT], [0.5, 0.0, Vector3.RIGHT]]:
			points.append(Vector3(p[0], y, p[1]))
			normals.append(p[2])
			along.append(Vector2(y * 1.6, float(p[0]) * 0.16))
	for i in 5:
		Painted._quad(points, normals, corners, i, i + 1, i + 7, i + 6)
	for y: float in [0.0, 1.0]:
		var first := points.size()
		for p: Vector2 in [Vector2(-0.5, 0.0), Vector2(-0.5, -0.9), Vector2(0.5, -0.9), Vector2(0.5, 0.0)]:
			points.append(Vector3(p.x, y, p.y))
			normals.append(Vector3.UP if y > 0.5 else Vector3.DOWN)
			along.append(Vector2.ZERO)
		Painted._quad(points, normals, corners, first, first + 1, first + 2, first + 3)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], [[0, 1, 7, 6], [2, 3, 9, 8], [4, 5, 11, 10]]))


## Outlines about `size` metres high for plate(): "heart", "paw" (only its pad), "moon", "fish",
## "star", "ear", "cat" (sitting, seen from the side), "drop".
static func picture(what: String, size: float) -> Array:
	var raw := []
	match what:
		"heart":
			raw = [Vector2(0, -0.48), Vector2(0.3, -0.18), Vector2(0.47, 0.08), Vector2(0.45, 0.3), Vector2(0.28, 0.42), Vector2(0.1, 0.36), Vector2(0, 0.2),
					Vector2(-0.1, 0.36), Vector2(-0.28, 0.42), Vector2(-0.45, 0.3), Vector2(-0.47, 0.08), Vector2(-0.3, -0.18)]
		"paw":
			raw = [Vector2(0, -0.32), Vector2(0.24, -0.36), Vector2(0.38, -0.2), Vector2(0.3, 0.02), Vector2(0.1, 0.2), Vector2(-0.1, 0.2), Vector2(-0.3, 0.02), Vector2(-0.38, -0.2), Vector2(-0.24, -0.36)]
		"moon":
			raw = [Vector2(0.16, 0.48), Vector2(-0.14, 0.42), Vector2(-0.36, 0.2), Vector2(-0.42, -0.06), Vector2(-0.3, -0.32), Vector2(-0.06, -0.48), Vector2(0.24, -0.46), Vector2(0.04, -0.26), Vector2(-0.05, 0.0), Vector2(0.0, 0.26)]
		"fish":
			raw = [Vector2(-0.62, 0.0), Vector2(-0.42, 0.2), Vector2(-0.1, 0.3), Vector2(0.2, 0.2), Vector2(0.4, 0.05), Vector2(0.66, 0.28), Vector2(0.6, 0.0), Vector2(0.66, -0.28), Vector2(0.4, -0.05), Vector2(0.2, -0.2), Vector2(-0.1, -0.3), Vector2(-0.42, -0.2)]
		"star":
			for i in 10:
				raw.append(Vector2.from_angle(PI * 0.5 - i * PI / 5.0) * (0.52 if i % 2 == 0 else 0.25))
		"drop":
			raw = [Vector2(0, 0.55), Vector2(0.18, 0.12), Vector2(0.3, -0.14), Vector2(0.24, -0.36), Vector2(0.0, -0.46), Vector2(-0.24, -0.36), Vector2(-0.3, -0.14), Vector2(-0.18, 0.12)]
		"cat":
			raw = [Vector2(-0.30, -0.5), Vector2(-0.30, -0.42), Vector2(-0.20, -0.38), Vector2(-0.22, -0.12), Vector2(-0.18, 0.08), Vector2(-0.30, 0.10), Vector2(-0.37, 0.20), Vector2(-0.32, 0.31), Vector2(-0.30, 0.5), Vector2(-0.19, 0.40), Vector2(-0.10, 0.41),
					Vector2(0.0, 0.5), Vector2(0.03, 0.30), Vector2(0.02, 0.16), Vector2(0.12, 0.02), Vector2(0.24, -0.16), Vector2(0.30, -0.34), Vector2(0.44, -0.36), Vector2(0.56, -0.26), Vector2(0.60, -0.08), Vector2(0.67, -0.10), Vector2(0.66, -0.32), Vector2(0.52, -0.47), Vector2(0.30, -0.5)]
	var list := []
	for p: Vector2 in raw:
		list.append(p * size)
	return list


## A box of flowers under a window. `kinds`: which of FLOWERS.
func flower_box(frame: Transform3D, wide: float, colors := TIMBER_PALE, kinds := [0, 1, 2], deep := 0.24) -> void:
	var at := shift(frame, 0.0, -0.1, 0.05 + deep * 0.5)
	both(Painted.block(Vector3(wide, 0.17, deep), 0.022), at, colors, 0.9)
	out.add(Painted.block(Vector3(wide + 0.05, 0.035, deep + 0.05), 0.012), shift(at, 0.0, 0.085), Painted.tone(colors, 0.06), 0.9)
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(0, 0, 0), Vector3(0, -0.09, 0.03), Vector3(0, -0.2, 0.1)], 0.05, 0.05, Vector3.FORWARD, 0.01), shift(at, s * wide * 0.36, -0.07), colors)
	greens(shift(at, 0.0, 0.1), wide * 0.96, deep * 0.9, kinds)


## A tuft of leaves and flowers `wide` metres long, as in a flower box: it hangs over the edge a little.
func greens(at: Transform3D, wide: float, deep: float, kinds := [0, 1, 2], high := 0.2, to: Painted = out) -> void:
	to.add(Painted.ball(0.5, 9, 5), sized(shift(at, 0.0, 0.0), Vector3(wide * 1.02, high * 0.85, deep * 1.05)), Pal.LEAF)
	var leaves := maxi(5, roundi(wide / 0.06))
	for i in leaves:
		var x := (i + 0.5) / leaves * wide - wide * 0.5 + near(0.0, 0.03)
		var front := i % 3 == 0
		var lean := Vector3(-78.0 if front else near(-38.0, 26.0), near(0.0, 60.0), near(0.0, 20.0))
		to.add(leaf_shape(), sized(shift(at, x, -0.02 if front else 0.0, near(deep * 0.32, 0.03) if front else near(0.0, deep * 0.3), lean), Vector3.ONE * near(0.2, 0.05)), pick([Pal.LEAF, Pal.GRASS, Pal.CLOVER, Pal.PINE]))
	var heads := maxi(3, roundi(wide / 0.13))
	for i in heads:
		var x := (i + 0.5) / heads * wide - wide * 0.5 + near(0.0, 0.035)
		var up := high * rng.randf_range(0.45, 1.0)
		var z := near(deep * 0.12, deep * 0.36)
		blossom(shift(at, x, up, z, Vector3(near(-42.0, 22.0), near(0.0, 40.0), 0.0)), near(0.062, 0.012), FLOWERS[kinds[i % kinds.size()]], to)


## One leaf, 1 metre long, growing up from its foot and bending out toward -Z. Seen from both sides.
static func leaf_shape() -> Array:
	var key := ["leaf"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var rows := [[0.0, 0.0, 0.07], [0.5, -0.06, 0.3], [1.0, -0.4, 0.02]]
	for flip in 2:
		for row: Array in rows:
			points.append(Vector3(-row[2], row[0], row[1]))
			points.append(Vector3(0.0, row[0], float(row[1]) + 0.05))
			points.append(Vector3(row[2], row[0], row[1]))
	var corners := PackedInt32Array()
	for r in 2:
		for k in 2:
			var a := r * 3 + k
			corners.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])  # toward -Z
			a += 9
			corners.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])
	var normals := Painted.soft_normals(points, corners)
	var along := PackedVector2Array()
	along.resize(points.size())
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.fewer_faces.bind(Painted._shapes[key], PackedInt32Array([1, 3, 5, 3, 7, 5, 10, 14, 12, 12, 14, 16])))


## Five blades of grass, about 1 high.
static func tuft_shape() -> Array:
	var key := ["tuft"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	for i in 5:
		var a := i * TAU / 5.0
		var way := Vector3(sin(a), 0.0, cos(a))
		var x := Vector3(way.z, 0.0, -way.x) * 0.11
		var high_it := 1.0 - 0.16 * (i % 3)
		var root := way * 0.12
		var mid := way * 0.26 + Vector3(0.0, high_it * 0.55, 0.0)
		var tip := way * 0.62 + Vector3(0.0, high_it, 0.0)
		for flip: float in [1.0, -1.0]:
			var first := points.size()
			points.append_array([root - x, root + x, mid - x * 0.8, mid + x * 0.8, tip])
			for k in 5:
				normals.append((way * 0.35 * flip + Vector3.UP).normalized())
			var c := [0, 1, 2, 1, 3, 2, 2, 3, 4]
			if flip < 0.0:
				c = [0, 2, 1, 1, 2, 3, 2, 4, 3]
			for k: int in c:
				corners.append(first + k)
	var along := PackedVector2Array()
	along.resize(points.size())
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.fewer_faces.bind(Painted._shapes[key], PackedInt32Array(range(10).reduce(func(all: Array, i: int) -> Array: return all + ([i * 5, i * 5 + 1, i * 5 + 4] if i % 2 == 0 else [i * 5, i * 5 + 4, i * 5 + 1]), []))))


## A flower that looks up (+Y of `at`), `size` metres from its middle to the tips.
func blossom(at: Transform3D, size: float, colors: Array, to: Painted = out) -> void:
	to.add(blossom_shape(), sized(at, Vector3.ONE * size), colors)
	to.add(Painted.lathe([Vector2(0.36, 0.02), Vector2(0.0, 0.27)], 5), sized(at, Vector3.ONE * size), GILT if colors[0] != FLOWERS[3][0] else TIMBER_PALE)


static func blossom_shape() -> Array:
	var key := ["blossom"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array([Vector3(0.0, 0.0, 0.0)])
	var normals := PackedVector3Array([Vector3.UP])
	var corners := PackedInt32Array()
	var many := 15
	for i in many:
		var a := i * TAU / many
		var r := 0.62 if i % 3 == 0 else 1.0
		points.append(Vector3(sin(a) * r, 0.18 if i % 3 else 0.05, cos(a) * r))
		normals.append(Vector3(sin(a) * 0.35, 1.0, cos(a) * 0.35).normalized())
		var b := 1 + i
		var c := 1 + (i + 1) % many
		corners.append_array([0, c, b])
	var along := PackedVector2Array()
	along.resize(points.size())
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.fewer_faces.bind(Painted._shapes[key], PackedInt32Array(range(5).reduce(func(all: Array, i: int) -> Array: return all + [0, 1 + (i * 3 + 2) % 15, 1 + i * 3 + 1], []))))


## Leaves (and roses) climbing along `line` on a wall: points in `frame`, x and y. `wide` is how
## far they spread to both sides.
func creeper(frame: Transform3D, line: Array, wide := 0.28, thick := 16, kind := -1, leaf_colors := [Pal.LEAF, Pal.GRASS, Pal.PINE]) -> void:
	var path := []
	for p: Vector2 in line:
		path.append(Vector3(p.x, p.y, -0.05))
	out.add(Painted.tube(path, 0.022, 5, 2), frame, TIMBER)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var many := roundi(a.distance_to(b) * thick)
		for k in many:
			var p := a.lerp(b, (k + rng.randf()) / many) + Vector2(near(0.0, wide), near(0.0, wide * 0.7))
			var lean := Vector3(near(-22.0, 18.0), near(0.0, 40.0), near(0.0, 150.0))
			out.add(leaf_shape(), sized(shift(frame, p.x, p.y, near(0.06, 0.03), lean), Vector3.ONE * near(0.2, 0.06)), pick(leaf_colors))
			if kind >= 0 and k % 6 == 2:
				blossom(shift(frame, p.x, p.y, 0.17, Vector3(-90.0 + near(0.0, 20.0), 0.0, 0.0)), near(0.085, 0.015), FLOWERS[kind])


# ------------------------------------------------------------ doors

## A door leaf of planks: its hinge edge is on the origin of `at` and it reaches `wide` metres to
## +x (or to -x if `wide` is less than 0). `arch` as in a hole (for one of two leaves give the
## width of the whole hole in `whole`). `cut`: a little window or picture in it: "", "round", "paw", "heart", "flap".
func door_leaf(at: Transform3D, wide: float, high: float, colors: Array, arch := 0.0, whole := 0.0, cut := "round", trim := IRON, to: Painted = out, light := LIGHT) -> void:
	var s := signf(wide)
	var w := absf(wide)
	var full := whole if whole > 0.0 else w
	var boards := maxi(2, roundi(w / 0.19))
	var step := w / boards
	var rise := arch * full * 0.5
	# How high the leaf is, `x` metres from its hinge.
	var top := func(x: float) -> float:
		var k := clampf(1.0 - x / (full * 0.5), -1.0, 1.0)
		return high - rise * (1.0 - sqrt(1.0 - k * k))
	for i in boards:
		var x0 := i * step + 0.004
		var x1 := (i + 1) * step - 0.004
		var outline := [Vector2(x0 * s, 0.015), Vector2(x1 * s, 0.015), Vector2(x1 * s, top.call(x1)), Vector2(lerpf(x0, x1, 0.5) * s, top.call(lerpf(x0, x1, 0.5))), Vector2(x0 * s, top.call(x0))]
		to.add(Painted.plate(outline, 0.055, 0.01), at, Painted.tone(colors, near(0.0, 0.055)), 0.0)
	# Two boards across, with iron hinges on them.
	for y: float in [0.3 if cut == "flap" else 0.2, 0.7]:
		for face: float in [-1.0, 1.0]:
			to.add(slat_shape(), sized(shift(at, s * w * 0.5, high * y - 0.055, 0.026 * face, Vector3(0.0, 0.0 if face > 0.0 else 180.0, 0.0)), Vector3(w * 0.9, 0.11, 0.028)), Painted.tone(colors, -0.12), 0.8)
		var strap := [Vector2(0.0, -0.028), Vector2(0.0, 0.028), Vector2(s * w * 0.42, 0.022), Vector2(s * w * 0.5, 0.05), Vector2(s * w * 0.56, 0.0), Vector2(s * w * 0.5, -0.05), Vector2(s * w * 0.42, -0.022)]
		to.add(Painted.relief(strap, 0.014, 0.005), shift(at, 0.0, high * y, 0.053), trim)
	# The knob, on both faces.
	for face: float in [-1.0, 1.0]:
		to.put(Painted.ball(0.038, 7, 5), at * Vector3(s * (w - 0.11), high * 0.46, -0.075 * face), GILT)
		to.add(Painted.relief(Painted.round_edge(0.05, 9), 0.014, 0.006), shift(at, s * (w - 0.11), high * 0.46, 0.027 * face, Vector3(0.0, 0.0 if face > 0.0 else 180.0, 0.0)), trim)
	var eye := shift(at, s * w * 0.5, high * (0.75 if cut in ["round", "heart"] else 0.8), 0.0)
	match cut:
		"round", "heart":
			if cut == "round":
				var r := minf(w * 0.2, 0.17)
				var ring := []
				for i in 15:
					ring.append(Vector3(sin(i * TAU / 14.0) * r, cos(i * TAU / 14.0) * r, -0.05))
				to.add(Painted.bar(ring, 0.05, 0.04, Vector3.FORWARD, 0.012, 0), eye, CORNER)
				to.add(Painted.plate(Painted.round_edge(r, 14), 0.07, 0.004), eye, [light])
				to.add(Painted.block(Vector3(0.022, r * 2.0, 0.02), 0.005), shift(eye, 0.0, 0.0, 0.045), CORNER)
				to.add(Painted.block(Vector3(r * 2.0, 0.022, 0.02), 0.005), shift(eye, 0.0, 0.0, 0.045), CORNER)
			else:
				to.add(Painted.plate(picture("heart", minf(w * 0.42, 0.32)), 0.07, 0.004), eye, [light])
		"paw":
			paw(shift(eye, 0.0, 0.0, 0.034), minf(w * 0.4, 0.3), CORNER, to)
		"flap":
			# A little door for cats in the big one.
			var flap := shift(at, s * w * 0.5, 0.03, 0.034)
			var frame := []
			var inside := []
			for i in 9:
				var a := PI - i * PI / 8.0
				frame.append(Vector3(cos(a) * 0.15, 0.16 + sin(a) * 0.15, 0.0))
				inside.append(Vector2(cos(a) * 0.15, 0.16 + sin(a) * 0.15))
			frame.push_front(Vector3(-0.15, 0.0, 0.0))
			frame.append(Vector3(0.15, 0.0, 0.0))
			inside.append(Vector2(0.15, 0.0))
			inside.append(Vector2(-0.15, 0.0))
			to.add(Painted.relief(inside, 0.012, 0.003), flap, Painted.tone(colors, 0.2))
			to.add(Painted.bar(frame, 0.045, 0.035, Vector3.FORWARD, 0.01), flap, CORNER)
			paw(shift(flap, 0.0, 0.165, 0.012), 0.15, CORNER, to)
			paw(shift(eye, 0.0, -high * 0.02, 0.034), minf(w * 0.4, 0.3), CORNER, to)


## A raised paw print, `size` metres high, on the wall at `at`.
func paw(at: Transform3D, size: float, colors: Array, to: Painted = out, thick := 0.02) -> void:
	to.add(Painted.relief(picture("paw", size * 0.95), thick * 0.6, thick * 0.35), shift(at, 0.0, -size * 0.1), colors)
	for k: Array in [[-0.36, 0.14, 0.1], [-0.13, 0.35, 0.115], [0.13, 0.35, 0.115], [0.36, 0.14, 0.1]]:
		var toe := []
		for i in 8:
			toe.append(Vector2(sin(i * TAU / 8.0) * 0.8, cos(i * TAU / 8.0) * 1.1) * float(k[2]) * size)
		to.add(Painted.relief(toe, thick * 0.6, thick * 0.35), shift(at, float(k[0]) * size, float(k[1]) * size), colors)


# ------------------------------------------------------------ lamps, signs, cloth

## A lantern with warm glass, hanging from its ring at `at`. About 0.42 metres high.
func lantern(at: Vector3, size := 1.0, colors := IRON, to: Painted = out, light := Color("ffe08a")) -> void:
	var frame := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at)
	to.add(Painted.tube([Vector3(-0.035, -0.05, 0), Vector3(-0.03, -0.01, 0), Vector3(0, 0, 0), Vector3(0.03, -0.01, 0), Vector3(0.035, -0.05, 0)], 0.008, 5, 2), frame, colors)
	to.add(Painted.lathe([Vector2(0.135, -0.155), Vector2(0.14, -0.14), Vector2(0.09, -0.1), Vector2(0.035, -0.06), Vector2(0.02, -0.035), Vector2(0.0, -0.03)], 8), frame, colors)
	to.add(Painted.lathe([Vector2(0.0, -0.155), Vector2(0.135, -0.155)], 8), frame, colors)
	to.add(Painted.lathe([Vector2(0.075, -0.37), Vector2(0.098, -0.32), Vector2(0.1, -0.2), Vector2(0.085, -0.15)], 8), frame, [light])
	to.add(Painted.lathe([Vector2(0.0, -0.42), Vector2(0.07, -0.42), Vector2(0.11, -0.4), Vector2(0.105, -0.365), Vector2(0.0, -0.36)], 8), frame, colors)
	for i in 4:
		var a := (i + 0.5) * PI * 0.5
		var x := sin(a) * 0.104
		var z := cos(a) * 0.104
		to.add(Painted.tube([Vector3(x * 0.95, -0.38, z * 0.95), Vector3(x * 1.04, -0.26, z * 1.04), Vector3(x, -0.15, z)], 0.0085, 4, 1), frame, colors)


## An iron arm on a wall that holds a lantern `forward` metres out.
func lamp(frame: Transform3D, forward := 0.36, size := 1.0, colors := IRON) -> void:
	out.add(Painted.tube([Vector3(0, 0, 0), Vector3(0, 0.1, -forward * 0.45), Vector3(0, 0.12, -forward * 0.85), Vector3(0, 0.05, -forward)], 0.016, 5, 3), frame, colors)
	out.add(Painted.tube([Vector3(0, -0.16, 0), Vector3(0, -0.1, -forward * 0.26), Vector3(0, 0.05, -forward * 0.4)], 0.011, 5, 3), frame, colors)
	out.add(Painted.block(Vector3(0.09, 0.3, 0.02), 0.006), shift(frame, 0.0, -0.05, 0.01), colors)
	lantern(frame * Vector3(0.0, 0.05, -forward), size, colors)


## A striped awning of cloth over a door or a window: `wide` along the wall, reaching `forward`
## metres out and `drop` metres down, with a scalloped hem. It moves a little in the wind.
func awning(frame: Transform3D, wide: float, forward: float, drop: float, colors: Array, stripes := 9, hem := 0.2, frame_colors := TIMBER) -> void:
	var step := wide / stripes
	var rows := 5
	for i in stripes:
		var x0 := -wide * 0.5 + i * step
		var pair: Array = colors[i % colors.size()]
		for under in 2:
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var weights := []
			for j in rows + 1:
				var t := float(j) / rows
				for k in 3:
					var x := x0 + step * k * 0.5
					# Between the bars that carry it the cloth hangs down a little.
					var sag := 0.05 * sin(t * PI) + 0.018 * sin(k * PI * 0.5) * t
					points.append(Vector3(x, -drop * t - sag, -forward * t))
					normals.append(Vector3((k - 1) * 0.22, forward, -drop).normalized() * (1.0 if under == 0 else -1.0))
					weights.append(0.5 * sin(t * PI))
			_cloth_piece(points, normals, weights, rows + 1, 3, pair if under == 0 else Painted.tone(pair, -0.1), frame, under == 1)
			# The hem: a tongue that hangs down from the edge.
			points = PackedVector3Array()
			normals = PackedVector3Array()
			weights = []
			var sides := 6
			for j in 2:
				for k in sides + 1:
					var a := float(k) / sides
					var down := 0.0 if j == 0 else hem * (0.45 + 0.55 * sin(a * PI))
					points.append(Vector3(x0 + step * a, -drop - down, -forward - (0.004 if under == 0 else -0.004)))
					normals.append(Vector3((a - 0.5) * 0.5, 0.1, -1.0).normalized() * (1.0 if under == 0 else -1.0))
					weights.append(0.0 if j == 0 else 1.0)
			_cloth_piece(points, normals, weights, 2, sides + 1, pair if under == 0 else Painted.tone(pair, -0.1), frame, under == 1)
	# What carries it: a bar along the front edge and one at each end.
	var tip := Vector3(0.0, -drop - 0.012, -forward)
	out.add(Painted.bar([tip + Vector3(-wide * 0.5 - 0.04, 0, 0.02), tip + Vector3(wide * 0.5 + 0.04, 0, 0.02)], 0.035, 0.035, Vector3.UP, 0.008), frame, frame_colors)
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(s * wide * 0.5, 0.0, 0.0), Vector3(s * wide * 0.5, -drop - 0.03, -forward)], 0.03, 0.035, Vector3.UP, 0.008), frame, frame_colors)
		out.add(Painted.bar([Vector3(s * wide * 0.5, -drop - 0.35, 0.0), Vector3(s * wide * 0.5, -drop - 0.04, -forward * 0.94)], 0.026, 0.03, Vector3.UP, 0.008), frame, frame_colors)
	caster.add(Painted.sheet([[Vector3(wide * 0.5, 0, 0), Vector3(-wide * 0.5, 0, 0)], [Vector3(wide * 0.5, -drop, -forward), Vector3(-wide * 0.5, -drop, -forward)]], false, true), frame, CORNER)


## Cloth: rows of points with a weight each, which says how much the wind moves it there.
func _cloth_piece(points: PackedVector3Array, normals: PackedVector3Array, weights: Array, rows: int, many: int, colors: Array, frame: Transform3D, flip: bool) -> void:
	var corners := PackedInt32Array()
	for j in rows - 1:
		for i in many - 1:
			var a := j * many + i
			var b := a + many
			if flip:
				corners.append_array([a, a + 1, b, a + 1, b + 1, b])
			else:
				corners.append_array([a, b, a + 1, a + 1, b, b + 1])
	var along := PackedVector2Array()
	along.resize(points.size())
	var from := cloth._shade.size()
	cloth.add([points, normals, along, corners], frame, colors)
	for i in weights.size():
		cloth._shade[from + i] = cloth.packed(colors[1], float(weights[i]))


## A carved sign: a board with a rim and raised letters, standing on `at` (its lower edge),
## its face toward -Z. `high` is that of the letters.
func sign_board(at: Transform3D, text: String, high: float, board: Array, ink: Array, rim := GILT, wide := 0.0) -> float:
	var shape := Painted.letters(text, high, 0.05)
	var points: PackedVector3Array = shape[0]
	var reach := 0.0
	var low := INF
	var top := -INF
	for p in points:
		reach = maxf(reach, absf(p.x))
		low = minf(low, p.y)
		top = maxf(top, p.y)
	if wide <= 0.0:
		wide = reach * 2.0 + high * 1.3
	var tall := high * 1.75
	# The board: its long edges are bowed, its ends rounded.
	var outline := []
	for i in 13:
		var k := i / 6.0 - 1.0
		outline.append(Vector2(k * wide * 0.5, tall * (0.86 + 0.14 * (1.0 - k * k))))
	outline.append(Vector2(wide * 0.5 + 0.06, tall * 0.5))
	for i in 7:
		var k := 1.0 - i / 3.0
		outline.append(Vector2(k * wide * 0.5, tall * 0.02 * k * k))
	outline.append(Vector2(-wide * 0.5 - 0.06, tall * 0.5))
	both(Painted.plate(outline, 0.08, 0.02), at, board)
	var ring := []
	for p: Vector2 in outline:
		var mid := Vector2(0.0, tall * 0.5)
		var q := mid + (p - mid) * Vector2(1.0 - 0.1 / wide, 1.0 - 0.09 / tall)
		ring.append(Vector3(q.x, q.y, -0.05))
	ring.append(ring[0])
	out.add(Painted.bar(ring, 0.035, 0.03, Vector3.FORWARD, 0.01, 0), at, rim)
	out.add(shape, shift(at, 0.0, tall * 0.5 - (low + top) * 0.5 + tall * 0.02, 0.04), ink)
	return tall


## A sign that hangs from an iron arm and swings in the wind: a round board with the two ears of a cat, and a
## carved picture on both its faces (see emblem()). `at`: a frame on a wall, at the height of the arm.
func hanging_sign(at: Transform3D, what: String, size := 0.7, board := PLASTER, rim := TIMBER, iron := IRON) -> void:
	var r := size * 0.5
	var out_by := r + 0.2
	# The arm, with a curl under it.
	out.add(Painted.tube([Vector3(0, 0, 0.02), Vector3(0, 0.02, -out_by), Vector3(0, 0.03, -out_by - r * 0.8), Vector3(0, 0.1, -out_by - r * 0.95), Vector3(0, 0.12, -out_by - r * 0.78)], [0.02, 0.018, 0.015, 0.012, 0.012], 6, 3), at, iron)
	var curl := []
	for i in 12:
		var a := -PI * 0.5 + i * 0.62
		var k := 0.13 * (1.0 - i / 14.0)
		curl.append(Vector3(0.0, -0.2 + sin(a) * k, -0.2 + cos(a) * k))
	curl.push_front(Vector3(0.0, -0.42, 0.01))
	out.add(Painted.tube(curl, 0.012, 5, 2), at, iron)
	out.add(Painted.tube([Vector3(0, -0.4, 0.01), Vector3(0, -0.12, -out_by * 0.45), Vector3(0, 0.01, -out_by * 0.85)], 0.013, 5, 3), at, iron)
	out.add(Painted.plate([Vector2(-0.05, -0.5), Vector2(0.0, -0.56), Vector2(0.05, -0.5), Vector2(0.05, 0.12), Vector2(0.0, 0.18), Vector2(-0.05, 0.12)], 0.025, 0.006), at, iron)
	var hung := Painted.new()
	var face := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, -0.1 - r, 0.0))
	for s: float in [-1.0, 1.0]:
		hung.add(Painted.tube([Vector3(0, 0.0, s * r * 0.5), Vector3(0, -0.12 - r * 0.16, s * r * 0.5)], 0.009, 5, 1), Transform3D.IDENTITY, iron)
		# An ear, pink inside.
		var ear_line := [Vector2(s * r * 0.98, r * 0.12), Vector2(s * r * 1.02, r * 1.12), Vector2(s * r * 0.2, r * 0.94)]
		if s < 0.0:
			ear_line.reverse()
		hung.add(Painted.plate(ear_line, 0.05, 0.014), face, rim)
		var pink := []
		var mid: Vector2 = ((ear_line[0] as Vector2) + ear_line[1] + ear_line[2]) / 3.0
		for p: Vector2 in ear_line:
			pink.append(mid + (p - mid) * 0.62 + Vector2(0.0, r * 0.03))
		hung.add(Painted.plate(pink, 0.062, 0.004), face, Pal.ROSE)
	hung.add(Painted.plate(Painted.round_edge(r, 22), 0.07, 0.018), face, rim)
	hung.add(Painted.plate(Painted.round_edge(r * 0.86, 22), 0.082, 0.006), face, board)
	for turn: float in [0.0, 180.0]:
		emblem(hung, shift(face, 0.0, 0.0, 0.0, Vector3(0.0, turn, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.041)), what, size * 0.62)
	# It hangs from the arm and swings about it.
	extra(turning(hung, at * Vector3(0.0, 0.02, -out_by), at.basis.z, 0.07, 1.3))
	(extras[-1] as Node3D).basis = at.basis


## A picture in several colours, carved of wood, about `size` metres high round the origin of `at`, its face
## toward -Z: "basket", "lollipop", "button", "spool", "fish", "chair", "cup", "flower", or one of picture().
static func emblem(to: Painted, at: Transform3D, what: String, size: float) -> void:
	var h := size * 0.5
	var red := Pal.RED
	match what:
		"basket":
			var straw := [Color("dcb86f"), Color("ad8547")]
			for a: Array in [[-0.42, 0.18, 0.24, red], [0.05, 0.26, 0.27, [Color("e9c04a"), Color("bd8f34")]], [0.46, 0.16, 0.23, red]]:
				to.add(Painted.relief(Painted.round_edge(float(a[2]) * h, 10), 0.03, 0.016), shift(at, float(a[0]) * h, float(a[1]) * h), a[3])
			to.add(Painted.relief([Vector2(-0.8, 0.08) * h, Vector2(0.8, 0.08) * h, Vector2(0.62, -0.72) * h, Vector2(-0.62, -0.72) * h], 0.034, 0.012), at, straw)
			for y: float in [0.06, -0.2, -0.46, -0.7]:
				var x := 0.84 - (0.06 - y) * 0.26
				to.add(Painted.bar([Vector3(-x * h, y * h, -0.036), Vector3(0.0, (y - 0.05) * h, -0.04), Vector3(x * h, y * h, -0.036)], 0.11 * h, 0.02, Vector3.FORWARD, 0.006, 0), at, Painted.tone(straw, -0.12 if y < 0.0 else 0.08))
			var arc := []
			for i in 9:
				var a := PI * i / 8.0
				arc.append(Vector3(cos(a) * 0.72 * h, 0.1 * h + sin(a) * 0.82 * h, -0.01))
			to.add(Painted.bar(arc, 0.1 * h, 0.022, Vector3.FORWARD, 0.006, 0), at, Painted.tone(straw, -0.15))
		"lollipop":
			to.add(Painted.bar([Vector3(0.0, -1.0, -0.008) * Vector3(1, h, 1), Vector3(0.0, 0.1 * h, -0.008)], 0.12 * h, 0.02, Vector3.FORWARD, 0.006), at, CORNER)
			var top := shift(at, 0.0, 0.32 * h)
			to.add(Painted.relief(Painted.round_edge(0.66 * h, 18), 0.03, 0.014), top, red)
			var swirl := []
			for i in 24:
				var a := i * 0.52
				swirl.append(Vector3(cos(a), sin(a), 0.0) * h * (0.06 + 0.54 * i / 23.0) + Vector3(0.0, 0.0, -0.033))
			to.add(Painted.bar(swirl, 0.11 * h, 0.012, Vector3.FORWARD, 0.004), top, CORNER)
		"button":
			to.add(Painted.relief(Painted.round_edge(0.86 * h, 20), 0.03, 0.014), at, Pal.ROSE)
			var ring := []
			for i in 19:
				ring.append(Vector3(cos(i * TAU / 18.0) * 0.68 * h, sin(i * TAU / 18.0) * 0.68 * h, -0.032))
			to.add(Painted.bar(ring, 0.09 * h, 0.02, Vector3.FORWARD, 0.007, 0), at, Painted.tone(Pal.ROSE, 0.12))
			for k in 4:
				var a := (k + 0.5) * PI * 0.5
				to.add(Painted.relief(Painted.round_edge(0.12 * h, 8), 0.004, 0.002), shift(at, cos(a) * 0.3 * h, sin(a) * 0.3 * h, 0.031), Pal.DARK)
		"spool":
			to.add(Painted.relief([Vector2(-0.4, -0.6) * h, Vector2(-0.46, 0.0) * h, Vector2(-0.4, 0.6) * h, Vector2(0.4, 0.6) * h, Vector2(0.46, 0.0) * h, Vector2(0.4, -0.6) * h], 0.03, 0.01), at, Pal.ROSE)
			for i in 5:
				to.add(Painted.bar([Vector3(-0.42 * h, (i - 2.2) * 0.22 * h, -0.032), Vector3(0.42 * h, (i - 1.8) * 0.22 * h, -0.032)], 0.05 * h, 0.012, Vector3.FORWARD, 0.004, 0), at, Painted.tone(Pal.ROSE, 0.14))
			for y: float in [-0.74, 0.74]:
				to.add(Painted.bar([Vector3(-0.62 * h, y * h, -0.012), Vector3(0.62 * h, y * h, -0.012)], 0.26 * h, 0.05, Vector3.FORWARD, 0.014), at, TIMBER_PALE)
			to.add(Painted.bar([Vector3(0.9 * h, 0.85 * h, -0.05), Vector3(0.1 * h, -0.95 * h, -0.055)], [0.09 * h, 0.03 * h], 0.012, Vector3.FORWARD, 0.004), at, [Color("dfe5dc"), Color("9fa8a4")])
		"fish":
			to.add(Painted.relief(picture("fish", size * 0.72), 0.034, 0.016), at, Pal.DENIM)
			to.add(Painted.relief(Painted.round_edge(0.09 * h, 8), 0.01, 0.004), shift(at, -0.52 * h, 0.12 * h, 0.032), CORNER)
			for i in 3:
				var x := (-0.1 + i * 0.24) * h
				to.add(Painted.bar([Vector3(x, 0.26 * h, -0.034), Vector3(x + 0.1 * h, 0.0, -0.038), Vector3(x, -0.26 * h, -0.034)], 0.05 * h, 0.012, Vector3.FORWARD, 0.004, 0), at, Painted.tone(Pal.DENIM, 0.16))
		"chair":
			for x: float in [-0.46, 0.46]:
				to.add(Painted.bar([Vector3(x * 1.1 * h, -0.95 * h, -0.012), Vector3(x * h, 0.0, -0.012), Vector3(x * 0.94 * h, 0.9 * h, -0.012)], 0.14 * h, 0.03, Vector3.FORWARD, 0.008), at, TIMBER_PALE)
			to.add(Painted.bar([Vector3(-0.66 * h, -0.12 * h, -0.02), Vector3(0.66 * h, -0.12 * h, -0.02)], 0.2 * h, 0.045, Vector3.FORWARD, 0.012), at, red)
			for y: float in [0.36, 0.74]:
				to.add(Painted.bar([Vector3(-0.44 * h, y * h, -0.016), Vector3(0.0, (y + 0.1) * h, -0.016), Vector3(0.44 * h, y * h, -0.016)], 0.17 * h, 0.028, Vector3.FORWARD, 0.008), at, LOG_END)
			to.add(Painted.bar([Vector3(-0.44 * h, -0.62 * h, -0.012), Vector3(0.44 * h, -0.62 * h, -0.012)], 0.09 * h, 0.022, Vector3.FORWARD, 0.006), at, TIMBER_PALE)
		"cup":
			to.add(Painted.relief([Vector2(-0.6, 0.2) * h, Vector2(0.45, 0.2) * h, Vector2(0.36, -0.62) * h, Vector2(0.2, -0.74) * h, Vector2(-0.36, -0.74) * h, Vector2(-0.52, -0.62) * h], 0.034, 0.014), at, red)
			to.add(Painted.bar([Vector3(0.42 * h, 0.06 * h, -0.014), Vector3(0.8 * h, 0.0, -0.014), Vector3(0.74 * h, -0.4 * h, -0.014), Vector3(0.38 * h, -0.46 * h, -0.014)], 0.12 * h, 0.022, Vector3.FORWARD, 0.007), at, red)
			for x: float in [-0.34, 0.0, 0.3]:
				to.add(Painted.bar([Vector3(x * h, 0.36 * h, -0.012), Vector3((x + 0.12) * h, 0.56 * h, -0.012), Vector3((x - 0.04) * h, 0.74 * h, -0.012), Vector3((x + 0.06) * h, 0.95 * h, -0.012)], [0.1 * h, 0.1 * h, 0.08 * h, 0.02 * h], 0.016, Vector3.FORWARD, 0.005), at, TIMBER)
		"flower":
			for k in 6:
				var a := k * TAU / 6.0
				to.add(Painted.relief(Painted.round_edge(0.34 * h, 9), 0.026, 0.014), shift(at, cos(a) * 0.5 * h, sin(a) * 0.5 * h), [Pal.ROSE, red][k % 2])
			to.add(Painted.relief(Painted.round_edge(0.3 * h, 10), 0.044, 0.018), at, Pal.YELLOW)
		_:
			to.add(Painted.relief(picture(what, size * 0.86), 0.034, 0.014), at, red)


# ------------------------------------------------------------ chimneys, stairs, vanes

## A chimney of field stones, standing on `at`, a little crooked. It smokes.
func chimney(at: Vector3, high: float, wide := 0.72, smokes := true, colors := STONE) -> void:
	var lean := Vector3(near(0.0, 1.6), 0.0, near(0.0, 2.2))
	var frame := Transform3D(Basis.from_euler(lean * (PI / 180.0)), at)
	both(Painted.block(Vector3(wide * 0.92, high, wide * 0.92), 0.05), shift(frame, 0.0, high * 0.5), MORTAR)
	for k in 4:
		var face := frame * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		stones(shift(face, 0.0, 0.0, wide * 0.46), -wide * 0.5, wide * 0.5, 0.0, high - 0.05, 0.34, colors)
	both(Painted.block(Vector3(wide * 1.32, 0.13, wide * 1.32), 0.04), shift(frame, 0.0, high), STONE_WARM)
	both(Painted.block(Vector3(wide * 1.1, 0.12, wide * 1.1), 0.04), shift(frame, near(0.0, 0.02), high + 0.11), STONE)
	var pot := Painted.lathe([Vector2(0.17, 0.0), Vector2(0.15, 0.16), Vector2(0.19, 0.2), Vector2(0.18, 0.25), Vector2(0.12, 0.25), Vector2(0.1, 0.1)], 10)
	out.add(pot, shift(frame, 0.0, high + 0.15), [Color("d98a5c"), Color("a85f40")])
	if smokes:
		extra(smoke(frame * Vector3(0.0, high + 0.38, 0.0)))


static var _puffs: ArrayMesh

## Slow puffs of smoke that rise from `at`. The graphics card does all of it.
static func smoke(at: Vector3, size := 1.0) -> MeshInstance3D:
	if _puffs == null:
		var many := Painted.new()
		for k in 7:
			many.add(Painted.ball(0.2, 10, 6), Transform3D.IDENTITY, SMOKE)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = many._points
		arrays[Mesh.ARRAY_NORMAL] = many._normals
		arrays[Mesh.ARRAY_INDEX] = many._corners
		var which := PackedVector2Array()
		var each := many._points.size() / 7
		for i in many._points.size():
			which.append(Vector2(float(i / each) / 7.0, float((i / each) * 37 % 11) / 11.0))
		arrays[Mesh.ARRAY_TEX_UV] = which
		_puffs = ArrayMesh.new()
		_puffs.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var it := MeshInstance3D.new()
	it.mesh = _puffs
	it.material_override = _smoke_coat()
	it.position = at
	it.scale = Vector3.ONE * size
	it.custom_aabb = AABB(Vector3(-0.8, -0.3, -0.8), Vector3(2.4, 3.4, 1.8))
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


static var _smoke_material: ShaderMaterial

static func _smoke_coat() -> ShaderMaterial:
	if _smoke_material == null:
		_smoke_material = ShaderMaterial.new()
		_smoke_material.shader = load("res://shaders/smoke.gdshader")
		_smoke_material.set_shader_parameter(&"lit_color", SMOKE[0])
		_smoke_material.set_shader_parameter(&"shade_color", SMOKE[1])
	return _smoke_material


## Stone steps up to a floor `high` metres above the place of the house, in front (-Z) of `at`, whose origin is at the
## edge of the floor at height 0. They reach down to the ground, which falls away from the house, and are a slope to
## walk on.
func steps(at: Transform3D, high: float, wide := 1.5, colors := STONE, each := 0.15) -> void:
	var tread := 0.34
	var low := 0.0
	var count := 1
	for i in 2:
		count = maxi(1, roundi((high - low) / each))
		var foot := shift(at, 0.0, 0.0, count * tread).origin
		low = ground(foot.x, foot.z) - at.origin.y
	var up := (high - low) / count
	for i in range(1, count + 1):
		var y := high - i * up
		var tones := Painted.tones(colors, 0.07, 3)
		var many := maxi(1, roundi((wide + i * 0.16) / 0.95))
		var w := (wide + i * 0.16) / many
		if i == count and i > 1:
			y = low + 0.06  # the last one lies on the ground
		for k in many:
			var turn := Vector3(0.0, near(0.0, 2.5) + (180.0 if rng.randf() < 0.5 else 0.0), near(0.0, 0.5))
			both(flagstone_shape(rng.randi() % 5), sized(shift(at, (k - (many - 1) * 0.5) * w, y + near(0.0, 0.008), (i - 0.44) * tread, turn), Vector3(w * near(1.02, 0.03), up + 0.5, tread * near(1.2, 0.05))), tones[(i + k) % 3])
	var long := count * tread
	var slope := atan2(high - low, long)
	var middle := shift(at, 0.0, (high + low) * 0.5, long * 0.5, Vector3(-rad_to_deg(slope), 0.0, 0.0))
	solid(middle, Vector3(wide + 0.1, 0.3, Vector2(high - low, long).length() + 0.35), Vector3(0.0, -0.15, -0.13), "floor")


## A flat stone to step on: 1 wide, 1 deep and 1 thick, its top on y = 0. `which`: one of five.
static func flagstone_shape(which: int) -> Array:
	var key := ["flagstone", which]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var dice := RandomNumberGenerator.new()
	dice.seed = 70 + which
	var sides := 11
	var points := PackedVector3Array([Vector3(0.0, 0.0, 0.0)])
	var normals := PackedVector3Array([Vector3.UP])
	var corners := PackedInt32Array()
	var edge := []
	for i in sides:
		var a := i * TAU / sides + dice.randf_range(-0.08, 0.08)
		var square := minf(1.0 / maxf(absf(cos(a)), absf(sin(a))), 1.3)
		edge.append(Vector2(cos(a), sin(a)) * 0.5 * square * dice.randf_range(0.92, 1.0))
	for ring: Array in [[0.9, 0.0, 1.0], [0.985, -0.035, 0.75], [1.0, -0.1, 0.0], [0.97, -1.0, 0.0]]:
		for p: Vector2 in edge:
			points.append(Vector3(p.x * ring[0], ring[1], p.y * ring[0]))
			var flat_way := p.normalized() * (1.0 - float(ring[2]))
			normals.append(Vector3(flat_way.x, ring[2], flat_way.y).normalized())
	for i in sides:
		var j := (i + 1) % sides
		Painted._three(points, normals, corners, 0, 1 + i, 1 + j)
		for r in 3:
			Painted._quad(points, normals, corners, 1 + r * sides + i, 1 + r * sides + j, 1 + (r + 1) * sides + j, 1 + (r + 1) * sides + i)
	var along := PackedVector2Array()
	along.resize(points.size())
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], range(sides).map(func(i: int) -> Array: return [0, 1 + i, 1 + (i + 1) % sides]) + range(sides).map(func(i: int) -> Array: return [1 + sides + i, 1 + sides + (i + 1) % sides, 1 + 3 * sides + (i + 1) % sides, 1 + 3 * sides + i])))


## A hatch down to the cellar against a wall: two sloping leaves between cheeks of stone, one of them open, and
## somebody who looks out of the dark. `at`: a frame on the wall, on the ground.
func cellar_hatch(at: Transform3D, w := 1.3, colors := TIMBER_PALE, open := 118.0) -> void:
	var back := 0.66
	var front := 0.17
	var long := 0.95
	for s: float in [-1.0, 1.0]:
		var cheek := [Vector2(0.03, -0.5), Vector2(0.03, back + 0.04), Vector2(-long - 0.06, front + 0.05), Vector2(-long - 0.1, -0.5)]
		var side_on := at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (w * 0.5 + 0.09), 0.0, 0.0))
		both(Painted.plate(cheek, 0.17, 0.035), side_on, STONE_WARM)
		for k in 3:
			out.add(stone_shape(k * 2 % 6), sized(shift(at, s * (w * 0.5 + 0.17), 0.06 + 0.05 * k, 0.8 - k * 0.3, Vector3(0.0, -s * 90.0, 0.0)), Vector3(0.3, 0.24 + 0.06 * k, 0.1)), Painted.tone(STONE, 0.05 - 0.05 * k))
	out.add(Painted.block(Vector3(w + 0.1, 0.6, 0.12), 0.03), shift(at, 0.0, front - 0.31, long + 0.02), STONE_WARM)
	out.add(Painted.block(Vector3(w + 0.3, 0.1, 0.1), 0.025), shift(at, 0.0, back + 0.05, 0.04), TIMBER)
	# Down there it is dark, and there are two eyes.
	var slant := Vector2(back - front, long)
	var tall := slant.length()
	slant /= tall
	var tilt := at * Transform3D(Basis(Vector3.RIGHT, Vector3(0.0, slant.x, slant.y), Vector3(0.0, -slant.y, slant.x)), Vector3(0.0, front, -long))
	out.add(Painted.block(Vector3(w, tall, 0.02), 0.004), shift(tilt, 0.0, tall * 0.5, -0.12), [Color("2e201b"), Color("241815")])
	for x: float in [-0.07, 0.07]:
		out.add(Painted.ball(0.042, 9, 6), sized(shift(tilt, w * 0.22 + x, tall * 0.62, -0.1), Vector3(1.0, 1.1, 0.5)), [Color("f4e27a")])
		out.add(Painted.ball(0.022, 7, 5), sized(shift(tilt, w * 0.22 + x, tall * 0.62, -0.085), Vector3(0.55, 1.4, 0.6)), [Color("241815")])
	door_leaf(shift(tilt, -w * 0.5, 0.02, 0.03), w * 0.5 - 0.006, tall, colors, 0.0, 0.0, "")
	door_leaf(shift(tilt, w * 0.5, 0.02, 0.03, Vector3(0.0, open, 0.0)), -w * 0.5 + 0.006, tall, colors, 0.0, 0.0, "")
	solid(tilt, Vector3(w + 0.34, tall, 0.4), Vector3(0.0, tall * 0.5, 0.2), "thing")


## A cat of iron on the top of a roof, turning with the wind. `at` is where its pole stands.
func weather_cat(at: Vector3, size := 1.0) -> void:
	out.put(Painted.drum(0.03 * size, 0.02 * size, 0.75 * size, 6), at, IRON)
	out.put(Painted.ball(0.06 * size, 8, 5), at + Vector3(0.0, 0.42, 0.0) * size, GILT)
	for k in 4:
		out.add(Painted.bar([Vector3(0, 0.3, 0) * size, Vector3(0.2, 0.3, 0) * size], 0.02 * size, 0.02 * size, Vector3.UP, 0.004), Transform3D(Basis(Vector3.UP, k * PI * 0.5), at), IRON)
	var vane := Painted.new()
	vane.put(Painted.plate(picture("cat", 0.62 * size), 0.03, 0.008), Vector3(0.0, 0.36, 0.0) * size, IRON)
	vane.add(Painted.bar([Vector3(-0.55, 0.03, 0) * size, Vector3(0.5, 0.03, 0) * size], 0.035 * size, 0.025, Vector3.FORWARD, 0.006), Transform3D.IDENTITY, IRON)
	vane.put(Painted.plate([Vector2(-0.72, 0.0) * size, Vector2(-0.5, 0.11) * size, Vector2(-0.5, -0.11) * size], 0.025, 0.006), Vector3(0.0, 0.03, 0.0) * size, GILT)
	extra(turning(vane, at + Vector3(0.0, 0.75, 0.0) * size, Vector3.UP, 0.9, 0.35))


## A thing that swings (or turns) round `at` in the wind: `axis` is what it turns about, `far` how
## far to each side in radians, `quick` how fast. The graphics card does the work.
static func turning(what: Painted, at: Vector3, axis: Vector3, far: float, quick := 1.0, shadow := true) -> MeshInstance3D:
	var it := what.shown(shadow)
	var m := ShaderMaterial.new()
	m.shader = Painted.SHADER
	m.set_shader_parameter(&"swing", Vector4(axis.x, axis.y, axis.z, far))
	m.set_shader_parameter(&"swing_speed", quick)
	it.material_override = m
	it.position = at
	it.extra_cull_margin = 0.5
	return it


# ------------------------------------------------------------ things that stand by a wall

## A stack of split firewood against a wall: `at` is in the middle of its front, on the ground.
func firewood(at: Transform3D, wide := 1.2, high := 0.7) -> void:
	var size := 0.15
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(s * (wide * 0.5 + 0.05), -0.15, 0.1), Vector3(s * (wide * 0.5 + 0.02), high + 0.12, 0.1)], 0.07, 0.07, Vector3.FORWARD, 0.015), at, TIMBER, 0.8)
	var rows := roundi(high / size * 1.1)
	for j in rows:
		var many := roundi(wide / size) - j % 2
		for i in many:
			var x := (i - (many - 1) * 0.5) * wide / roundi(wide / size)
			var y := (j + 0.5) * high / rows
			var turn := Basis(Vector3.BACK, rng.randf() * TAU)
			out.add(split_log_shape(), at * Transform3D(turn.scaled_local(Vector3(size * near(0.96, 0.05), size * near(0.96, 0.05), 0.36)), Vector3(x, y, near(0.2, 0.025))), pick([LOG_END, LOG_END, Painted.tone(LOG_END, -0.1), Painted.tone(LOG_END, 0.06)]))
	caster.add(Painted._box(Vector3(wide, high, 0.34)), shift(at, 0.0, high * 0.5, -0.2), LOG)
	solid(at, Vector3(wide + 0.14, high + 0.05, 0.4), Vector3(0.0, high * 0.5, 0.2), "thing")


## A piece of split wood, 1 across and 1 long, seen from its end (-Z): it reaches from 0 to -1 and has no other end, or
## (`whole`) both, round its middle.
static func split_log_shape(whole := false) -> Array:
	var outline := [Vector2(-0.46, -0.24), Vector2(-0.4, 0.12), Vector2(-0.2, 0.36), Vector2(0.06, 0.46), Vector2(0.32, 0.34), Vector2(0.47, 0.06), Vector2(0.42, -0.26), Vector2(0.0, -0.36)]
	return Painted.plate(outline, 1.0, 0.05) if whole else Painted.relief(outline, 1.0, 0.05)


# ------------------------------------------------------------ a hearth, washing, a kite

## A hearth of field stones against a wall in a room: `at` is on the wall and on the floor, its -Z into the
## room. `opts`: "wide", "tall" (up to its shelf), "deep", "breast" (the colours of the chimney above the shelf)
## and "up" (how high that goes). Gives back the place of the fire: put flames() there.
func hearth(at: Transform3D, opts := {}, to: Painted = inner) -> Transform3D:
	var w: float = opts.get("wide", 1.0)
	var tall: float = opts.get("tall", 1.1)
	var deep: float = opts.get("deep", 0.2)
	var hole_w := w * 0.27
	var spring := tall * 0.34
	var face := shift(at, 0.0, 0.0, deep - 0.06)
	to.add(Painted.block(Vector3(w - 0.05, tall, deep), 0.02), shift(at, 0.0, tall * 0.5, deep * 0.5 - 0.06), MORTAR)
	var mouth := [Vector2(hole_w + 0.03, 0.0), Vector2(-hole_w - 0.03, 0.0)]
	for i in 9:
		var a := PI - i * PI / 8.0
		mouth.append(Vector2(cos(a) * (hole_w + 0.03), spring + sin(a) * (hole_w + 0.02)))
	to.add(Painted.relief(mouth, 0.006, 0.003), face, [Color("4a2f26"), Color("33201b")])
	stones(face, -w * 0.5, w * 0.5, 0.0, tall, w * 0.2, STONE,
			func(x: float, y: float) -> bool: return absf(x) > hole_w + 0.07 or y > spring + sqrt(maxf(0.0, pow(hole_w + 0.1, 2.0) - x * x)), to)
	# The stones of the arch.
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		var turned := Basis(Vector3.BACK, a - PI * 0.5).scaled_local(Vector3((hole_w + 0.06) * PI / 7.0 * 1.04, 0.15 if i != 3 else 0.19, 0.22))
		to.add(stone_shape(i % 6), face * Transform3D(turned, Vector3(cos(a) * (hole_w + 0.075), spring + sin(a) * (hole_w + 0.075), 0.0)), [STONE_WARM, Painted.tone(STONE_WARM, 0.06)][i % 2])
	# The stone in front of it, and wood on the fire.
	to.add(Painted.block(Vector3(w + 0.14, 0.06, 0.34), 0.025), shift(at, 0.0, 0.02, deep + 0.1), STONE_DARK)
	for k in 3:
		to.add(split_log_shape(true), face * Transform3D(Basis.from_euler(Vector3(0.0, PI * 0.5 + 0.35 * (k - 1), 0.25 * k)).scaled_local(Vector3(0.085, 0.085, hole_w * 1.5)), Vector3((k - 1) * 0.05, 0.09 + 0.07 * (k % 2), -0.03 - 0.02 * k)), [LOG_END, LOG, LOG_END][k])
	# The shelf, on two blocks.
	to.add(Painted.bar([Vector3(-w * 0.62, tall + 0.05, -0.05), Vector3(0.0, tall + 0.065, -0.05), Vector3(w * 0.62, tall + 0.05, -0.05)], 0.11, 0.32, Vector3.FORWARD, 0.025), face, TIMBER, 0.9)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.1, 0.16, 0.18), 0.03), shift(face, s * w * 0.43, tall - 0.06, 0.08), TIMBER)
	if opts.has("breast"):
		var up: float = opts.get("up", 2.6)
		to.add(Painted.bar([Vector3(0.0, tall + 0.08, 0.02), Vector3(0.0, tall + 0.4, 0.03), Vector3(0.0, up, 0.05)], [w * 0.9, w * 0.78, w * 0.62], deep * 0.9, Vector3.FORWARD, 0.05, 1), at, opts["breast"])
	return face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -0.085))


## The flames of a small fire, about `size` metres high, seen from -Z. They shine by themselves; whoever
## owns them lets them flicker (shop_house.gd does it for all its `fires`).
static func flames(size := 0.3) -> MeshInstance3D:
	var paint := Painted.new()
	var line := [Vector2(-0.4, 0.0), Vector2(-0.52, 0.22), Vector2(-0.42, 0.62), Vector2(-0.27, 0.42), Vector2(-0.16, 0.66), Vector2(0.03, 1.0), Vector2(0.13, 0.64), Vector2(0.27, 0.46), Vector2(0.38, 0.72), Vector2(0.52, 0.26), Vector2(0.4, 0.0)]
	for layer: Array in [[1.0, 1.0, 0.0, Color("f08a3e")], [0.74, 0.72, 0.012, Color("fbc254")], [0.42, 0.44, 0.024, Color("fff4c0")]]:
		var outline := []
		for p: Vector2 in line:
			outline.append(Vector2(p.x * float(layer[0]), p.y * float(layer[1])) * size)
		paint.add(Painted.relief(outline, 0.008, 0.004), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -float(layer[2]))), [layer[3]])
	var it := paint.shown(false)
	it.name = "Flames"
	it.visibility_range_end = 18.0
	return it


## What hangs on a line, from the top down: how far down, from where to where across.
const WASHING := {
	"towel": [[[0.0, -0.2, 0.2], [0.24, -0.2, 0.2], [0.5, -0.2, 0.2]]],
	"dress": [[[0.0, -0.07, 0.07], [0.05, -0.17, 0.17], [0.13, -0.18, 0.18], [0.14, -0.09, 0.09], [0.24, -0.085, 0.085], [0.5, -0.24, 0.24]]],
	"shirt": [[[0.0, -0.07, 0.07], [0.05, -0.2, 0.2], [0.15, -0.23, 0.23], [0.16, -0.12, 0.12], [0.42, -0.13, 0.13]]],
	"sock": [[[0.0, -0.045, 0.045], [0.14, -0.045, 0.045], [0.2, -0.12, 0.045], [0.26, -0.11, 0.02]]],
	"trousers": [[[0.0, -0.11, 0.11], [0.12, -0.13, 0.13]], [[0.12, -0.13, -0.008], [0.44, -0.12, -0.03]], [[0.12, 0.008, 0.13], [0.44, 0.03, 0.12]]],
}

## A line with washing on it from `a` to `b`, moving in the wind. `what`: names of WASHING, in order; `colors`: theirs.
## `poles`: how high above the ground each end stands on a pole of its own (0: it hangs on something else).
func washing(a: Vector3, b: Vector3, what := ["towel", "dress", "sock", "sock"], colors: Array = [Pal.RED, Pal.CREAM, Pal.YELLOW, Pal.DENIM], poles := Vector2.ZERO) -> void:
	var long := a.distance_to(b)
	var sag := long * 0.05
	var on_line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
	var rope := []
	for i in 7:
		rope.append(on_line.call(i / 6.0))
	out.add(Painted.tube(rope, 0.009, 4, 1), Transform3D.IDENTITY, CORNER)
	for k in 2:
		if poles[k] > 0.0:
			var foot: Vector3 = (a if k == 0 else b) - Vector3(0.0, poles[k] + 0.15, 0.0)
			out.add(Painted.tube([foot, foot + Vector3(0.0, poles[k] + 0.25, 0.0)], 0.04, 6, 1), Transform3D.IDENTITY, TIMBER_PALE)
			solid_post(Transform3D(Basis.IDENTITY, foot), 0.07, poles[k] + 0.25, "thing")
	var side_way := (b - a) * Vector3(1.0, 0.0, 1.0)
	side_way = side_way.normalized()
	var facing := side_way.cross(Vector3.UP).normalized()
	for i in what.size():
		var from: Vector3 = on_line.call((i + 0.6) / (what.size() + 0.2))
		var hang := Transform3D(Basis(side_way, Vector3.UP, -facing), from)
		var pair: Array = colors[i % colors.size()]
		for piece: Array in WASHING[what[i]]:
			for turned in 2:
				var points := PackedVector3Array()
				var normals := PackedVector3Array()
				var weights := []
				for row: Array in piece:
					for c in 3:
						points.append(Vector3(lerpf(row[1], row[2], c * 0.5), -float(row[0]), 0.012 * (c % 2)))
						normals.append(Vector3((c - 1) * 0.25, 0.1, -1.0).normalized() * (1.0 if turned == 0 else -1.0))
						weights.append(clampf(float(row[0]) * 2.0, 0.0, 1.0))
				_cloth_piece(points, normals, weights, piece.size(), 3, pair if turned == 0 else Painted.tone(pair, -0.08), hang, turned == 0)
		for s: float in [-1.0, 1.0]:
			var first: Array = WASHING[what[i]][0][0]
			out.add(Painted._box(Vector3(0.018, 0.07, 0.025)), shift(hang, s * float(first[2]) * 0.8, 0.012, 0.0), LOG_END)


## Little flags on a string from `a` to `b`, which hangs down `sag` metres in the middle. They move in the wind.
func bunting(a: Vector3, b: Vector3, colors: Array = [Pal.RED, CORNER, Pal.YELLOW, CORNER], sag := 0.4, size := 0.22) -> void:
	var on_line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
	var rope := []
	for i in 9:
		rope.append(on_line.call(i / 8.0))
	out.add(Painted.tube(rope, 0.008, 4, 1), Transform3D.IDENTITY, CORNER)
	var many := maxi(2, roundi(a.distance_to(b) / (size * 1.35)))
	for i in many:
		var p: Vector3 = on_line.call((i + 0.12) / many)
		var q: Vector3 = on_line.call((i + 0.88) / many)
		var tip := (p + q) * 0.5 - Vector3(0.0, size * 1.15, 0.0)
		var out_of := (q - p).cross(Vector3.UP).normalized()
		for turned in 2:
			var n := out_of * (1.0 if turned == 0 else -1.0)
			var pair: Array = colors[i % colors.size()]
			_cloth_piece(PackedVector3Array([q, p, q.lerp(tip, 0.55), p.lerp(tip, 0.55), tip, tip]), PackedVector3Array([n, n, n, n, n, n]), [0.0, 0.0, 0.4, 0.4, 1.0, 1.0], 3, 2, pair if turned == 0 else Painted.tone(pair, -0.1), Transform3D.IDENTITY, turned == 1)


## A paper kite, `size` metres high, its foot on `at` and its face toward -Z. `tail`: where its tail lies (places in
## the house); without it, it hangs straight down.
func kite(at: Transform3D, size := 0.8, colors: Array = [Pal.RED, Pal.YELLOW], tail: Array = []) -> void:
	var h := size
	var w := size * 0.36
	var cross := Vector2(0.0, h * 0.62)
	for k in 4:
		var tip: Vector2 = [Vector2(0.0, h), Vector2(0.0, h), Vector2.ZERO, Vector2.ZERO][k]
		var s := -1.0 if k % 2 == 0 else 1.0
		out.add(Painted.relief([cross, tip, Vector2(s * w, cross.y)], 0.014, 0.004), at, colors[0] if k == 0 or k == 3 else colors[1 % colors.size()])
	out.add(Painted.bar([Vector3(0, 0, -0.018), Vector3(0, h, -0.018)], 0.022, 0.012, Vector3.FORWARD, 0.004), at, LOG_END)
	out.add(Painted.bar([Vector3(-w, cross.y, -0.018), Vector3(w, cross.y, -0.018)], 0.022, 0.012, Vector3.FORWARD, 0.004), at, LOG_END)
	if tail.is_empty():
		for i in 7:
			tail.append(at * Vector3(sin(i * 1.15) * 0.13 * size, -i * 0.17 * size, -0.012))
	out.add(Painted.tube(tail, 0.01, 4, 2), Transform3D.IDENTITY, CORNER)
	for i in range(1, tail.size()):
		for s: float in [-1.0, 1.0]:
			out.add(Painted.plate([Vector2(0.0, 0.0), Vector2(s * 0.1, 0.055) * size, Vector2(s * 0.1, -0.055) * size], 0.016, 0.004), Transform3D(at.basis * Basis(Vector3.BACK, 0.5 * sin(i * 2.0)), tail[i]), colors[i % colors.size()])
