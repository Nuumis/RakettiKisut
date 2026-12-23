extends "res://scripts/wares.gd"
## Sweets big and small, for a kiosk or a party: lollipops, peppermints, wrapped sweets, ice cream, buns, a jelly.
## Made like the wares (wares.gd): each static function paints one thing into the mesh `to`, standing on the origin of
## `at`, its front toward -Z. They may be as big as one likes: the ice cream on the roof of the kiosk is one of these.
##
##     Sweets.ice_cream(to, Transform3D(Basis(), Vector3(0, 1, 0)), 0.3, [Sweets.STRAWBERRY, Sweets.VANILLA])

const CREAM := Parts.CORNER
const RASPBERRY := [Color("e9566c"), Color("b83b52")]
const STRAWBERRY := [Color("f7aaa6"), Color("d27b83")]
const VANILLA := [Color("fcefbd"), Color("dfc98d")]
const MINT := [Color("b9e2c2"), Color("85b89b")]
const CHOC := [Color("7f5039"), Color("583527")]
const BLUEBERRY := [Color("b0a8dc"), Color("7f78b0")]
const LEMON := [Color("f7dc6a"), Color("d3aa41")]
const WAFFLE := [Color("e5b067"), Color("bb8446")]
const WAFFLE_DARK := [Color("b67c3c"), Color("8c5a2c")]
const FLAVOURS := [STRAWBERRY, VANILLA, MINT, CHOC, BLUEBERRY, LEMON]


# ------------------------------------------------------------ stripes

## A post with stripes that wind up round it like a candy cane, `tall` metres high.
static func cane(to: Painted, at: Transform3D, r: float, tall: float, a := Pal.RED, b := CREAM, turns := 1.6, bands := 4) -> void:
	for part in 2:
		to.add(_twist(r, tall, turns, part, bands), at, a if part == 0 else b)


## The stripes of one colour of a cane().
static func _twist(r: float, tall: float, turns: float, part: int, bands: int) -> Array:
	var key := ["twist", r, tall, turns, part, bands]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var rows := maxi(6, roundi(turns * 9.0))
	var each := 3 if bands < 4 else 2
	for band in range(part, bands, 2):
		var first := points.size()
		for j in rows + 1:
			for i in each + 1:
				var a := TAU * (turns * j / rows + (band + float(i) / each) / bands)
				var n := Vector3(sin(a), 0.0, cos(a))
				points.append(n * r + Vector3(0.0, tall * j / rows, 0.0))
				normals.append(n)
				along.append(Vector2(tall * j / rows, a * r))
		for j in rows:
			for i in each:
				var p := first + j * (each + 1) + i
				var q := p + each + 1
				corners.append_array([p, q, p + 1, p + 1, q, q + 1])
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted._shapes[key]


## A round peppermint `r` metres wide with bent stripes: its middle is on `at`, its face toward -Z, and it looks the
## same from behind.
static func swirl(to: Painted, at: Transform3D, r: float, thick: float, a := Pal.RED, b := CREAM, arms := 12, bend := 0.9) -> void:
	for part in 2:
		var shape := _arms(r, thick, part, arms, bend)
		to.add(shape, at, a if part == 0 else b)
		to.add(shape, at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), a if part == 0 else b)


static func _arms(r: float, thick: float, part: int, arms: int, bend: float) -> Array:
	var key := ["arms", r, thick, part, arms, bend]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	# From the middle to the rim, and round the rim to the middle of its thickness.
	var rings := [[0.0, 1.0, 0.0], [0.3, 0.97, 0.12], [0.62, 0.86, 0.3], [0.86, 0.66, 0.65], [0.97, 0.36, 0.95], [1.0, 0.0, 1.0]]
	for arm in range(part, arms, 2):
		var first := points.size()
		for ring: Array in rings:
			for i in 3:
				var a := TAU * (arm + i * 0.5) / arms + bend * float(ring[0])
				var side := Vector3(sin(a), cos(a), 0.0)
				points.append(side * r * float(ring[0]) + Vector3(0.0, 0.0, -thick * 0.5 * float(ring[1])))
				normals.append((side * float(ring[2]) + Vector3(0.0, 0.0, -sqrt(maxf(0.0, 1.0 - float(ring[2]) * float(ring[2]))))).normalized())
				along.append(Vector2(side.x, side.y) * r)
		for j in rings.size() - 1:
			for i in 2:
				var p := first + j * 3 + i
				var q := p + 3
				corners.append_array([p, q + 1, q])
				if j > 0:
					corners.append_array([p, p + 1, q + 1])
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted._shapes[key]


## A lollipop on its stick; the middle of its head is `tall` metres up. `spiral`: one stripe that goes round and
## round, instead of a peppermint's.
static func lollipop(to: Painted, at: Transform3D, r: float, tall: float, a := Pal.RED, b := CREAM, spiral := false) -> void:
	var stick := maxf(0.006, r * 0.075)
	to.add(Painted.tube([Vector3(0, 0, 0), Vector3(0, tall - r * 0.7, 0)], stick, 7, 1), at, CREAM)
	var head := _at(at, 0.0, tall)
	if not spiral:
		swirl(to, head, r, r * 0.36, a, b)
		return
	to.add(Painted.lathe([Vector2(0.0, -0.17), Vector2(0.7, -0.165), Vector2(0.92, -0.12), Vector2(1.0, 0.0), Vector2(0.92, 0.12), Vector2(0.7, 0.165), Vector2(0.0, 0.17)].map(func(p: Vector2) -> Vector2: return p * r), 22), head * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), a)
	for s in 2:
		var line := []
		for i in 30:
			var k := i / 29.0
			var t := k * TAU * 2.6
			line.append(Vector3(sin(t), cos(t), 0.0) * r * (0.05 + 0.84 * k) + Vector3(0.0, 0.0, -r * (0.17 - 0.055 * k * k * k)))
		to.add(Painted.bar(line, r * 0.12, r * 0.035, Vector3.FORWARD, r * 0.012), head * Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO), b)


## A sweet in paper twisted at both ends, lying along x; its middle is on `at`.
static func wrapped(to: Painted, at: Transform3D, r: float, colors: Array, stripes: Array = []) -> void:
	to.add(Painted.ball(1.0, 12, 7), at * Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3(r, r * 1.3, r)), Vector3.ZERO), colors)
	if stripes.size() > 0:
		for x: float in [-0.55, 0.0, 0.55]:
			var k := sqrt(1.0 - x * x / 1.69)
			to.add(Painted.lathe([Vector2(k * 1.0, -0.11) * r, Vector2(k * 1.035, -0.08) * r, Vector2(k * 1.035, 0.08) * r, Vector2(k * 1.0, 0.11) * r], 12), at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x * r, 0.0, 0.0)), stripes)
	for s: float in [-1.0, 1.0]:
		var rows := []
		for j in 3:
			var row := []
			for i in 16:
				var a := i * TAU / 16.0
				var wave := 1.0 if i % 2 == 0 else [1.0, 0.72, 0.62][j] as float
				var k: float = [0.22, 0.62, 1.02][j] * wave
				row.append(Vector3(sin(a) * k, 1.14 + 0.42 * j + (0.0 if i % 2 == 0 else -0.05 * j), cos(a) * k) * r)
			rows.append(row)
		var turned := at * Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3.ZERO)
		to.add(Painted.sheet(rows, true), turned, stripes if stripes.size() > 0 else colors)
		to.add(Painted.sheet(rows, true, true), turned, Painted.tone(stripes if stripes.size() > 0 else colors, -0.12))


# ------------------------------------------------------------ ice cream

## A ball of ice cream with a ruffled lower edge, `r` its size; its middle is on `at`.
static func scoop(to: Painted, at: Transform3D, r: float, colors: Array, turn := 0.0, sides := 16) -> void:
	var rows := []
	# [how wide, how high up, how wavy]: a frill round the foot, a waist over it, and a round ball.
	var rings := [[0.9, -0.48, 0.04], [1.13, -0.36, 0.085], [1.0, -0.15, 0.025], [ball_wide(0.16), 0.16, 0.01], [ball_wide(0.52), 0.52, 0.01], [ball_wide(0.84), 0.84, 0.0], [0.0, 1.04, 0.0]]
	if r > 0.3:
		rings = [[0.9, -0.5, 0.04], [1.1, -0.44, 0.085], [1.13, -0.32, 0.075], [0.99, -0.17, 0.03], [ball_wide(0.05), 0.05, 0.01], [ball_wide(0.34), 0.34, 0.01], [ball_wide(0.6), 0.6, 0.01], [ball_wide(0.82), 0.82, 0.0], [ball_wide(0.97), 0.97, 0.0], [0.0, 1.04, 0.0]]
	for ring: Array in rings:
		var row := []
		for i in sides:
			var a := i * TAU / sides
			var wave := 1.0 + float(ring[2]) * (sin(a * 5.0 + turn) + 0.7 * sin(a * 7.0 + turn * 2.0))
			row.append(Vector3(sin(a) * float(ring[0]) * wave, float(ring[1]) + float(ring[2]) * 0.9 * sin(a * 3.0 + turn), cos(a) * float(ring[0]) * wave) * r)
		rows.append(row)
	to.add(Painted.sheet(rows, true), at, colors)


## Half the width of a ball of ice cream at the height `up` (its size is 1): a little fuller than a globe.
static func ball_wide(up: float) -> float:
	return sqrt(maxf(0.0, 1.0 - pow(absf(up) / 1.04, 2.2)))


## Sauce that has run down a ball of ice cream of the size `r`.
static func sauce(to: Painted, at: Transform3D, r: float, colors: Array, turn := 0.0) -> void:
	var rows := []
	var many := 32 if r > 0.3 else 24
	for j in 6:
		var row := []
		for i in many:
			var a := i * TAU / many
			var drip := 0.5 + 0.5 * sin(a * 6.0 + turn + 0.9 * sin(a * 2.0))
			var up := lerpf(lerpf(0.55, 0.0, drip * drip), 1.0, j / 5.0)
			var k := (ball_wide(up) + (0.07 if j > 0 else 0.0)) if j < 5 else 0.0
			row.append(Vector3(sin(a) * k, up + 0.05 * j / 5.0 + (0.08 if j == 5 else 0.0), cos(a) * k) * r)
		rows.append(row)
	to.add(Painted.sheet(rows, true), at, colors)


static func cherry(to: Painted, at: Transform3D, r: float) -> void:
	var big := r > 0.05
	to.add(Painted.ball(r, 11 if big else 8, 7 if big else 5), at, Pal.RED)
	if big:
		to.add(Painted.relief([Vector2(-0.18, -0.1) * r, Vector2(0.02, -0.16) * r, Vector2(0.06, 0.2) * r, Vector2(-0.12, 0.26) * r], r * 0.03, r * 0.01), _at(at, -r * 0.42, r * 0.46, -r * 0.76, Vector3(26.0, 32.0, 0.0)), Pal.WHITE)
	to.add(Painted.tube([Vector3(0, r * 0.9, 0), Vector3(r * 0.25, r * 1.7, 0), Vector3(r * 0.9, r * 2.4, 0)], [r * 0.09, r * 0.08, r * 0.12], 5 if big else 3, 2 if big else 1), at, Pal.LEAF)


## A cone of waffle, its point on `at`, `h` metres high and `r` metres wide (radius) at the top.
static func waffle_cone(to: Painted, at: Transform3D, r: float, h: float, lines := 8) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.12, h * 0.04), Vector2(r * 0.94, h * 0.93), Vector2(r * 0.94, h * 0.93), Vector2(r * 1.04, h * 0.94), Vector2(r * 1.08, h * 1.0), Vector2(r * 0.96, h * 1.03), Vector2(r * 0.7, h)], 16 if r > 0.1 else 10), at, WAFFLE)
	for way: float in [-1.0, 1.0]:
		for k in lines:
			var line := []
			var steps := 6 if r > 0.1 else 4
			for i in steps:
				var up := lerpf(0.1, 0.93, i / (steps - 1.0))
				var a := TAU * k / lines + way * 1.5 * log(up * 4.0 + 1.0)
				line.append(Vector3(sin(a) * r * up, h * up, cos(a) * r * up))
			to.add(Painted.tube(line, r * 0.045, 4 if r > 0.1 else 3, 1), at, WAFFLE_DARK)


## An ice cream in a cone, its point on `at`. `size`: how wide the cone is at the top (radius). The first of `flavours`
## is the lowest ball. With `rich` it has sauce, a wafer and a cherry.
static func ice_cream(to: Painted, at: Transform3D, size: float, flavours: Array, rich := true, tall := 2.6) -> void:
	waffle_cone(to, at, size, size * tall)
	var up := size * (tall + 0.42)
	var r := size * 1.06
	for i in flavours.size():
		var lean := Vector3(sin(i * 2.6) * 0.07, 0.0, cos(i * 1.9) * 0.05) * size
		scoop(to, _at(at, lean.x, up, lean.z), r, flavours[i], i * 2.0, 28 if size > 0.3 else 14)
		if i < flavours.size() - 1:
			up += r * 1.24
			r *= 0.88
	if rich:
		sauce(to, _at(at, 0.0, up), r, CHOC if flavours[-1] != CHOC else RASPBERRY, 1.0)
		var stick := _at(at, r * 0.5, up + r * 0.75, 0.0, Vector3(0.0, 24.0, -26.0))
		to.add(Painted.tube([Vector3(0, -r * 0.5, 0), Vector3(0, r * 1.5, 0)], r * 0.2, 9, 1), stick, WAFFLE)
		for k in 3:
			var line := []
			for i in 9:
				var a := i * 0.7 + k * TAU / 3.0
				line.append(Vector3(sin(a) * r * 0.2, r * (0.2 + i * 0.155), cos(a) * r * 0.2))
			to.add(Painted.tube(line, r * 0.035, 3, 1), stick, CHOC)
		cherry(to, _at(at, -r * 0.12, up + r * 1.2), r * 0.3)


## A tub of ice cream, seen from above.
static func tub(to: Painted, at: Transform3D, r: float, colors: Array, turn := 0.0) -> void:
	to.add(Painted.lathe([Vector2(r * 0.94, 0.0), Vector2(r, r * 0.3), Vector2(r * 1.08, r * 0.32), Vector2(r * 1.08, r * 0.4), Vector2(r * 0.96, r * 0.4), Vector2(r * 0.94, r * 0.2)], 12), at, TIN)
	scoop(to, _at(at, 0.0, r * 0.34, 0.0, Vector3.ZERO, Vector3(1.0, 0.62, 1.0)), r * 0.84, colors, turn, 12)


## A tall glass on a foot, with something cold and sweet in it, a straw and a cherry.
static func sundae(to: Painted, at: Transform3D, h: float, colors: Array, straw := Pal.RED) -> void:
	var r := h * 0.2
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.8, 0.0), Vector2(r * 0.7, h * 0.05), Vector2(r * 0.2, h * 0.09), Vector2(r * 0.2, h * 0.16), Vector2(r * 0.62, h * 0.24), Vector2(r, h * 0.7), Vector2(r * 1.04, h * 0.72), Vector2(r * 0.8, h * 0.72)], 10), at, Painted.mixed(colors, GLASS, 0.25))
	scoop(to, _at(at, 0.0, h * 0.76), r * 0.86, CREAM, 0.0, 10)
	to.add(Painted.tube([Vector3(r * 0.3, h * 0.7, 0), Vector3(r * 0.75, h * 1.12, 0), Vector3(r * 1.5, h * 1.2, 0)], r * 0.13, 5, 1), at, straw)
	cherry(to, _at(at, -r * 0.2, h * 1.0), r * 0.32)


# ------------------------------------------------------------ buns and jellies

static func donut(to: Painted, at: Transform3D, r: float, icing: Array) -> void:
	to.add(Painted.lathe([Vector2(0.4, 0.3), Vector2(0.46, 0.1), Vector2(0.7, 0.0), Vector2(0.95, 0.12), Vector2(1.0, 0.3)].map(func(p: Vector2) -> Vector2: return p * r), 12), at, BREAD)
	to.add(Painted.lathe([Vector2(1.03, 0.27), Vector2(1.0, 0.45), Vector2(0.7, 0.6), Vector2(0.42, 0.45), Vector2(0.37, 0.24)].map(func(p: Vector2) -> Vector2: return p * r), 12), at, icing)
	for i in 6:
		var a := i * TAU / 6.0
		to.add(Painted._box(Vector3(0.16, 0.05, 0.05) * r), _at(at, cos(a) * r * 0.72, r * 0.6, sin(a) * r * 0.72, Vector3(0.0, i * 70.0, 0.0)), GAY[(i * 3) % 7])


static func cupcake(to: Painted, at: Transform3D, r: float, icing: Array, cup := Pal.ROSE) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.72, 0.0), Vector2(r, r * 0.85), Vector2(r * 0.8, r * 0.9)], 10), at, cup)
	scoop(to, _at(at, 0.0, r * 1.12), r * 0.86, icing, 1.0, 10)
	cherry(to, _at(at, 0.0, r * 2.1), r * 0.26)


## A dish on a foot, with a ring of `what` on it: "donut" or "cupcake".
static func cake_stand(to: Painted, at: Transform3D, r: float, h: float, what := "donut", kinds: Array = [STRAWBERRY, CHOC, VANILLA], foot := CREAM) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.55, 0.0), Vector2(r * 0.4, h * 0.14), Vector2(r * 0.12, h * 0.3), Vector2(r * 0.12, h * 0.8), Vector2(r, h * 0.94), Vector2(r * 1.02, h), Vector2(0.0, h)], 14), at, foot)
	var many := 5
	for i in many + 1:
		var a := i * TAU / many
		var out := r * 0.62 if i < many else 0.0
		var spot := _at(at, sin(a) * out, h + (r * 0.18 if i == many else 0.0), cos(a) * out)
		if what == "donut":
			donut(to, spot, r * 0.33, kinds[i % kinds.size()])
		else:
			cupcake(to, spot, r * 0.24, kinds[i % kinds.size()])


## A biscuit lying down: two scalloped halves with cream between them.
static func biscuit(to: Painted, at: Transform3D, r: float, thick: float, colors := CHOC, filling := CREAM, bumps := 16) -> void:
	var lying := Basis(Vector3.RIGHT, -PI * 0.5)
	var edge := Painted.round_edge(r, bumps * 3, bumps, r * 0.022)
	for y: float in [0.19, 0.81]:
		to.add(Painted.plate(edge, thick * 0.38, thick * 0.09), at * Transform3D(lying, Vector3(0.0, thick * y, 0.0)), colors)
	to.add(Painted.lathe([Vector2(r * 0.95, thick * 0.3), Vector2(r * 0.98, thick * 0.5), Vector2(r * 0.95, thick * 0.7)], 24), at, filling)
	for i in bumps:
		var a := (i + 0.5) * TAU / bumps
		to.add(Painted.cap(r * 0.035, 6, 2, 90.0), _at(at, sin(a) * r * 0.84, thick * 0.99, cos(a) * r * 0.84), Painted.tone(colors, 0.1))


## A jelly turned out of its mould, `r` wide at its foot (radius) and `h` high.
static func jelly(to: Painted, at: Transform3D, r: float, h: float, colors := RASPBERRY, flutes := 10) -> void:
	var rows := []
	for ring: Array in [[1.02, 0.0, 0.05], [1.0, 0.12, 0.07], [0.93, 0.5, 0.075], [0.82, 0.8, 0.06], [0.6, 0.97, 0.03], [0.3, 1.0, 0.0], [0.0, 0.97, 0.0]]:
		var row := []
		for i in flutes * 3:
			var a := i * TAU / (flutes * 3)
			var k := float(ring[0]) * (1.0 + float(ring[2]) * cos(a * flutes))
			row.append(Vector3(sin(a) * k * r, float(ring[1]) * h, cos(a) * k * r))
		rows.append(row)
	to.add(Painted.sheet(rows, true), at, colors)
	# The light on it.
	for i in 3:
		var a := PI + 0.5 - i * 0.62
		to.add(Painted.relief([Vector2(-0.05, -0.16) * r, Vector2(0.05, -0.16) * r, Vector2(0.04, 0.2) * r, Vector2(-0.04, 0.2) * r], 0.008, 0.004), at * Transform3D(Basis.from_euler(Vector3(0.24, a - PI, 0.0)), Vector3(sin(a) * r * 0.99, h * 0.6, cos(a) * r * 0.99)), Painted.tone(colors, 0.3))


# ------------------------------------------------------------ on the counter

## An old till with round keys and a handle.
static func till(to: Painted, at: Transform3D, w: float, colors := Pal.RED) -> void:
	to.add(Painted.block(Vector3(w, w * 0.3, w * 0.8), w * 0.05), _at(at, 0.0, w * 0.15), colors)
	to.add(Painted.block(Vector3(w * 0.5, w * 0.12, w * 0.03), w * 0.012), _at(at, 0.0, w * 0.14, -w * 0.4), Painted.tone(colors, 0.12))
	to.add(Painted.ball(w * 0.035, 6, 4), _at(at, 0.0, w * 0.14, -w * 0.43), Parts.GILT)
	to.add(Painted.bar([Vector3(0.0, w * 0.28, -w * 0.3), Vector3(0.0, w * 0.42, -w * 0.02), Vector3(0.0, w * 0.75, w * 0.14), Vector3(0.0, w * 0.86, w * 0.18)], [w * 0.86, w * 0.84, w * 0.72, w * 0.5], w * 0.18, Vector3.UP, w * 0.04), at, colors)
	to.add(Painted.block(Vector3(w * 0.6, w * 0.2, w * 0.08), w * 0.02), _at(at, 0.0, w * 0.92, w * 0.16), Parts.GILT)
	to.add(Painted.relief(Parts.picture("heart", w * 0.13), 0.004, 0.001), _at(at, 0.0, w * 0.92, w * 0.118), Pal.RED)
	for row in 2:
		for i in 4:
			to.add(Painted.cap(w * 0.045, 6, 2, 90.0), _at(at, (i - 1.5) * w * 0.16, w * (0.36 + row * 0.1), -w * (0.24 - row * 0.12), Vector3(-26.0, 0.0, 0.0)), CREAM if row == 0 else Parts.GILT)
	to.add(Painted.tube([Vector3(w * 0.5, w * 0.3, 0.0), Vector3(w * 0.62, w * 0.34, -w * 0.02), Vector3(w * 0.64, w * 0.66, -w * 0.1)], w * 0.03, 5, 1), at, Parts.GILT)
	to.add(Painted.ball(w * 0.055, 7, 4), _at(at, w * 0.64, w * 0.7, -w * 0.11), CREAM)


## A stand with small lollipops stuck in it like flowers.
static func lollipop_stand(to: Painted, at: Transform3D, h: float, dice: RandomNumberGenerator) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(h * 0.24, 0.0), Vector2(h * 0.22, h * 0.14), Vector2(h * 0.17, h * 0.22), Vector2(0.0, h * 0.24)], 11), at, Pal.RED)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var out := 0.09 * h if i > 0 else 0.0
		var stick := at * Transform3D(Basis.from_euler(Vector3(-cos(a) * 0.34 * minf(1.0, out * 100.0), 0.0, -sin(a) * 0.34 * minf(1.0, out * 100.0))), Vector3(sin(a) * out, h * 0.2, -cos(a) * out))
		var pair: Array = CANDY[(i * 2 + 1) % 5]
		to.add(Painted.tube([Vector3.ZERO, Vector3(0.0, h * 0.62, 0.0)], h * 0.013, 4, 1), stick, CREAM)
		to.add(Painted.lathe([Vector2(0.0, -0.3), Vector2(0.8, -0.24), Vector2(1.0, 0.0), Vector2(0.8, 0.24), Vector2(0.0, 0.3)].map(func(p: Vector2) -> Vector2: return p * h * 0.115), 10), _at(stick, 0.0, h * 0.7, 0.0, Vector3(90.0, dice.randf_range(-20.0, 20.0), 0.0)), pair)
		to.add(Painted.relief(Painted.round_edge(h * 0.05, 8), 0.005, 0.002), _at(stick, 0.0, h * 0.7, -h * 0.033), Painted.tone(pair, 0.2))


## All of them in a row (gd.sh studio talot sweets --make=res://scripts/sweets.gd:sample --row).
static func sample(a := "ice", b := "lolly", c := "small", d := "more") -> Dictionary:
	var made := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for word: String in [a, b, c, d]:
		var to := Painted.new()
		var at := func(x: float, y := 0.0, z := 0.0) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
		match word:
			"ice":
				ice_cream(to, at.call(0.0), 0.5, [STRAWBERRY, VANILLA, MINT])
			"lolly":
				lollipop(to, at.call(-0.6), 0.5, 1.9)
				lollipop(to, at.call(0.6), 0.5, 1.6, Pal.ROSE, LEMON, true)
				cane(to, at.call(1.3), 0.1, 2.4)
				wrapped(to, at.call(-0.4, 0.3, -0.7), 0.3, Pal.RED, CREAM)
			"small":
				cake_stand(to, at.call(-0.7), 0.3, 0.3)
				cake_stand(to, at.call(0.0), 0.3, 0.4, "cupcake", [STRAWBERRY, MINT, LEMON])
				till(to, at.call(0.7), 0.5)
				lollipop_stand(to, at.call(1.3), 0.6, dice)
				for i in 4:
					tub(to, at.call(-0.6 + i * 0.4, 0.0, -0.6), 0.16, FLAVOURS[i], i)
				sundae(to, at.call(1.1, 0.0, -0.6), 0.5, STRAWBERRY)
			"more":
				biscuit(to, at.call(0.0), 0.9, 0.16)
				jelly(to, at.call(0.0, 0.16), 0.55, 0.5)
				wrapped(to, at.call(1.4, 0.2), 0.2, LEMON, Pal.RED)
		var node := Node3D.new()
		node.add_child(to.shown(true))
		made[word] = node
	return made
