extends RefCounted
## Things that several rooms of her home have, made with paint.gd: rugs, curtains, scalloped cloth,
## turned posts, shelves, strings of little lamps. Each function paints into the `paint` it is given.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")

const BRASS := [Color("f0c75e"), Color("c08a3a")]
const GOLD_CLOTH := [Color("e9b949"), Color("b98631")]
const VELVET := [Color("c9303c"), Color("8f1f31")]
const LINEN := [Color("fbf3d6"), Color("d9c69a")]
## What shines: one colour only.
const GLOW := [Color("ffe9a6")]


## A turned post `tall` metres high, about `wide` thick (its half), with a ball on top.
static func post(paint: Paint, at: Transform3D, tall: float, wide: float, colors: Array, ball: Array = BRASS) -> void:
	var w := wide
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(w * 1.5, 0.0), Vector2(w * 1.5, 0.05), Vector2(w * 1.15, 0.08), Vector2(w * 1.35, 0.11), Vector2(w, 0.16), Vector2(w * 0.85, tall * 0.42),
			Vector2(w * 1.2, tall * 0.45), Vector2(w * 1.2, tall * 0.47), Vector2(w * 0.85, tall * 0.5), Vector2(w * 0.8, tall * 0.92), Vector2(w * 1.25, tall * 0.95), Vector2(w * 1.25, tall), Vector2(0.0, tall)], 9), at, colors, 0.5)
	paint.add(Paint.ball(w * 1.35, 9, 6), at * Transform3D(Basis(), Vector3(0.0, tall + w * 1.1, 0.0)), ball)


## A round rug: rings of cloth, each [radius, colours, how many bumps its edge has].
static func round_rug(paint: Paint, at: Transform3D, rings: Array) -> void:
	for k in rings.size():
		var ring: Array = rings[k]
		var bumps: int = ring[2] if ring.size() > 2 else 0
		var outline: Array = Paint.round_edge(ring[0], maxi(28, bumps * 6), bumps, 0.022 if bumps > 0 else 0.0)
		paint.add(Paint.plate(outline, 0.012, 0.005), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.007 + k * 0.007, 0.0)), ring[1])


## A long rug along +Z from `at`, `wide` and `long` metres, with an edge of another colour and fringes.
static func runner(paint: Paint, at: Transform3D, wide: float, long: float, colors: Array, edge: Array, fringe := LINEN) -> void:
	paint.add(Paint.block(Vector3(wide, 0.014, long), 0.005), at * Transform3D(Basis(), Vector3(0.0, 0.007, long * 0.5)), edge)
	paint.add(Paint.block(Vector3(wide - 0.14, 0.016, long - 0.12), 0.005), at * Transform3D(Basis(), Vector3(0.0, 0.0095, long * 0.5)), colors)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.022, 0.018, long - 0.2), 0.004), at * Transform3D(Basis(), Vector3(side * (wide * 0.5 - 0.12), 0.0105, long * 0.5)), edge)
	for end: float in [0.0, long]:
		var way := -1.0 if end == 0.0 else 1.0
		for k in roundi(wide / 0.075):
			var x := (k + 0.5) * 0.075 - roundf(wide / 0.075) * 0.0375
			paint.add(Paint.block(Vector3(0.022, 0.008, 0.075), 0.003), at * Transform3D(Basis(Vector3.UP, sin(k * 5.1) * 0.12), Vector3(x, 0.005, end + way * 0.036)), fringe)


## A strip of cloth hanging from a line (its middle at `at`, along x, its front toward +Z), cut in
## `count` round scallops of two colours in turn.
static func valance(paint: Paint, at: Transform3D, wide: float, tall: float, count: int, one: Array, two: Array) -> void:
	var each := wide / count
	for k in count:
		var rows := []
		var top := PackedVector3Array()
		var middle := PackedVector3Array()
		var low := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			var x := -wide * 0.5 + each * (k + t)
			var out := 0.018 * sin(t * PI)
			top.append(Vector3(x, 0.0, 0.0))
			middle.append(Vector3(x, -tall * 0.55, out))
			low.append(Vector3(x, -tall * (0.62 + 0.38 * sqrt(maxf(0.0, 1.0 - pow(t * 2.0 - 1.0, 2.0)))), out * 1.3))
		rows = [low, middle, top]
		paint.add(Paint.sheet(rows), at, one if k % 2 == 0 else two)
		paint.add(Paint.sheet(rows, false, true), at, one if k % 2 == 0 else two)


## A pair of long curtains drawn aside: a rod `wide` metres long whose middle is `at` (x along it, +Z
## to the front), the cloth `tall` metres down from it and `each` metres wide, tied at `waist` of its height.
static func curtains(paint: Paint, at: Transform3D, wide: float, tall: float, each: float, colors: Array, tie: Array = GOLD_CLOTH, rod: Array = BRASS, sides := [-1.0, 1.0]) -> void:
	paint.add(Paint.tube([Vector3(-wide * 0.5, 0.0, 0.0), Vector3(wide * 0.5, 0.0, 0.0)], 0.018, 7, 1), at, rod)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.042, 9, 6), at * Transform3D(Basis(), Vector3(side * (wide * 0.5 + 0.02), 0.0, 0.0)), rod)
		paint.add(Paint.bar([Vector3(side * wide * 0.46, 0.0, 0.0), Vector3(side * wide * 0.46, 0.0, -0.09)], 0.022, 0.022, Vector3.UP, 0.005), at, rod)
	for side: float in sides:
		var x := side * (wide - each) * 0.5
		var cloth := Paint.drape(each, tall, 5, 0.05, 0.42, 0.60, side, 0.02)
		var place := at * Transform3D(Basis(), Vector3(x, -0.035, 0.0))
		paint.add(cloth, place, colors)
		paint.add([cloth[0], cloth[1], cloth[2], turned_over(cloth[3])], place, [colors[1], (colors[1] as Color).darkened(0.25)])
		# The cord that holds it, with a tassel.
		var tied := Vector3(x + side * each * 0.29, -0.035 - tall * 0.60, 0.0)
		paint.add(Paint.hoop(each * 0.225, 0.020, 14, 6), at * Transform3D(Basis(Vector3.BACK, side * 0.12).scaled_local(Vector3(1.0, 1.0, 0.42)), tied), tie)
		paint.add(Paint.lathe([Vector2(0.0, -0.17), Vector2(0.036, -0.165), Vector2(0.022, -0.06), Vector2(0.026, -0.03), Vector2(0.012, 0.0), Vector2(0.0, 0.0)], 8), at * Transform3D(Basis(), tied + Vector3(-side * each * 0.10, -0.02, 0.075)), tie)


## The corners of a shape the other way round: its other side.
static func turned_over(corners: PackedInt32Array) -> PackedInt32Array:
	var out := corners.duplicate()
	out.reverse()
	return out


## A string of little lamps from `a` to `b` that hangs down `sag` metres in the middle.
static func lights(paint: Paint, a: Vector3, b: Vector3, sag: float, count: int, colors := [GLOW], size := 0.024) -> void:
	var line := []
	for k in 9:
		var t := k / 8.0
		line.append(a.lerp(b, t) + Vector3.DOWN * sag * (1.0 - pow(t * 2.0 - 1.0, 2.0)))
	paint.add(Paint.tube(line, 0.005, 4, 1), Transform3D.IDENTITY, Pal.DARK)
	for k in count:
		var t := (k + 0.5) / count
		var at := a.lerp(b, t) + Vector3.DOWN * (sag * (1.0 - pow(t * 2.0 - 1.0, 2.0)) + size * 1.35)
		paint.put(Paint.lathe([Vector2(0.0, 0.0), Vector2(size * 0.5, 0.0), Vector2(size * 0.42, size * 0.8), Vector2(0.0, size * 0.8)], 5), at + Vector3.UP * size * 0.7, Pal.DARK)
		paint.put(Paint.ball(size, 7, 5), at, colors[k % colors.size()])


## A shelf board on two brackets: `at` is the middle of its back edge on the wall (+Z to the front).
static func shelf(paint: Paint, at: Transform3D, wide: float, deep: float, colors: Array, brackets := true) -> void:
	paint.add(Paint.block(Vector3(wide, 0.035, deep), 0.012), at * Transform3D(Basis(), Vector3(0.0, 0.0, deep * 0.5)), colors, 0.8)
	if not brackets:
		return
	for side: float in [-1.0, 1.0]:
		var x := side * wide * 0.36
		paint.add(Paint.tube([Vector3(x, -0.02, deep * 0.82), Vector3(x, -0.06, deep * 0.45), Vector3(x, -0.17, 0.02)], [0.013, 0.017, 0.012], 6), at, Paint.tone(colors, -0.12))


## A stool, a post, a cat's head or anything sculpted: painted in at `at`.
static func clay(paint: Paint, model: String, at: Transform3D, colors := {}) -> void:
	paint.pour(preload("res://scripts/clay.gd").still(null, model, colors), at)


# ------------------------------------------------------------ books, pictures, small things

const BOOKS := [Color("c9443f"), Color("e0a03c"), Color("4f8f6d"), Color("4d6fa3"), Color("8a5a8f"), Color("d98568"), Color("efe0b8"), Color("6b4a3a"), Color("77a9a4")]


## A row of books standing on a board: `at` is the middle of the row's back edge, +Z their backs. About `wide`
## metres of them, `high` metres is the room they have. The same `seed` makes the same books.
static func books(paint: Paint, at: Transform3D, wide: float, high: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x := -wide * 0.5
	var lean := false
	while x < wide * 0.5 - 0.03:
		var w := rng.randf_range(0.034, 0.072)
		var h := minf(high * 0.94, rng.randf_range(0.62, 0.92) * high)
		var c: Color = BOOKS[rng.randi() % BOOKS.size()]
		var pair := [c, Color(c.r * 0.66, c.g * 0.60, c.b * 0.66)]
		var tilt := 0.0
		if rng.randf() < 0.10 and x > -wide * 0.3 and not lean:
			tilt = -0.22
			x += 0.035
			lean = true
		var deep := rng.randf_range(0.14, 0.19)
		var place := at * Transform3D(Basis(Vector3.BACK, tilt), Vector3(x + w * 0.5, 0.0, deep * 0.5 + 0.02))
		paint.add(Paint.block(Vector3(w - 0.004, h, deep), 0.007), place * Transform3D(Basis(), Vector3(0.0, h * 0.5, 0.0)), pair)
		if w > 0.045:
			for up: float in ([0.2, 0.8] if rng.randf() < 0.6 else [0.72]):
				paint.add(Paint.block(Vector3(w, 0.016, 0.01), 0.002), place * Transform3D(Basis(), Vector3(0.0, h * up, deep * 0.5 - 0.002)), LINEN if c.v > 0.5 else BRASS)
		x += w


## A framed picture whose middle is at `at` (+Z to the room). `what`: "rocket", "cat", "fish", "flower", "hill",
## "boat", "moon", "heart", "bird", "drawing" (a child's, with tape instead of a frame).
static func picture(paint: Paint, at: Transform3D, wide: float, tall: float, what: String, frame: Array = BRASS) -> void:
	var s := minf(wide, tall)
	var layer := func(outline: Array, x: float, y: float, colors: Array, up: int, turn := 0.0) -> void:
		paint.add(Paint.plate(outline, 0.008, 0.0015), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(x * wide, y * tall, 0.012 + up * 0.005)), colors)
	var backs := {"rocket": [Color("34497d"), Color("26345c")], "cat": Pal.LEAF, "fish": Pal.CLOTH["SKY"], "flower": LINEN, "hill": Pal.CLOTH["SKY"], "boat": [Color("9ccbd0"), Color("6d9aa4")], "moon": [Color("3b3a66"), Color("2a294a")],
			"heart": [Color("f3c6b4"), Color("d0988a")], "bird": [Color("f2dca0"), Color("cfb06e")], "drawing": Pal.WHITE}
	paint.add(Paint.block(Vector3(wide, tall, 0.014), 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.006)), backs.get(what, LINEN))
	var white := LINEN
	match what:
		"rocket", "drawing":
			var night := what == "rocket"
			layer.call(Paint.round_edge(s * 0.20, 20), 0.27, -0.20, Pal.GINGER if night else [Color("8fc06d"), Color("6a9a52")], 0)
			if night:
				layer.call(Paint.star(5, s * 0.07, s * 0.03), 0.26, 0.29, [Color("ffe9a6"), Color("d9b368")], 0, 0.3)
				layer.call(Paint.star(5, s * 0.05, s * 0.022), -0.33, 0.30, [Color("ffe9a6"), Color("d9b368")], 0)
				layer.call(Paint.star(5, s * 0.04, s * 0.018), -0.32, -0.30, [Color("ffe9a6"), Color("d9b368")], 0, 0.5)
			else:
				layer.call(Paint.round_edge(s * 0.12, 16), 0.32, 0.30, Pal.YELLOW, 0)
			var turn := -0.45 if night else -0.2
			layer.call([Vector2(-0.12, -0.26) * s, Vector2(0.12, -0.26) * s, Vector2(0.15, -0.02) * s, Vector2(0.09, 0.20) * s, Vector2(0.0, 0.34) * s, Vector2(-0.09, 0.20) * s, Vector2(-0.15, -0.02) * s], -0.06, 0.02, white if night else Pal.CLOTH["SKY"], 1, turn)
			layer.call([Vector2(-0.092, 0.195) * s, Vector2(0.092, 0.195) * s, Vector2(0.0, 0.345) * s], -0.06, 0.02, VELVET, 2, turn)
			layer.call([Vector2(-0.13, -0.10) * s, Vector2(-0.24, -0.32) * s, Vector2(-0.10, -0.26) * s], -0.06, 0.02, VELVET, 2, turn)
			layer.call([Vector2(0.13, -0.10) * s, Vector2(0.10, -0.26) * s, Vector2(0.24, -0.32) * s], -0.06, 0.02, VELVET, 2, turn)
			layer.call(Paint.round_edge(s * 0.055, 12), -0.06, 0.05, Pal.CLOTH["SKY"] if night else Pal.YELLOW, 3)
		"cat":
			layer.call([Vector2(-0.26, -0.5) * s, Vector2(0.26, -0.5) * s, Vector2(0.20, -0.22) * s, Vector2(-0.20, -0.22) * s], 0.0, 0.0, VELVET, 0)
			layer.call(Paint.round_edge(s * 0.27, 22), 0.0, 0.03, Pal.GINGER, 1)
			for side: float in [-1.0, 1.0]:
				layer.call([Vector2(side * 0.05, 0.22) * s, Vector2(side * 0.25, 0.08) * s, Vector2(side * 0.24, 0.42) * s], 0.0, 0.03, Pal.GINGER, 1)
				layer.call(Paint.round_edge(s * 0.034, 10), side * 0.10 * s / wide, 0.07, Pal.DARK, 2)
				layer.call([Vector2(side * 0.10, -0.045) * s, Vector2(side * 0.34, -0.02) * s, Vector2(side * 0.34, -0.035) * s], 0.0, 0.03, Pal.DARK, 2)
			layer.call(Paint.round_edge(s * 0.10, 14).map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.2, p.y)), 0.0, -0.07, white, 2)
			layer.call([Vector2(-0.035, 0.0) * s, Vector2(0.035, 0.0) * s, Vector2(0.0, -0.035) * s], 0.0, -0.02, Pal.ROSE, 3)
		"fish":
			layer.call(Paint.round_edge(s * 0.22, 20).map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.45, p.y)), -0.05, 0.0, Pal.GINGER, 1)
			layer.call([Vector2(0.22, 0.0) * s, Vector2(0.44, 0.20) * s, Vector2(0.40, 0.0) * s, Vector2(0.44, -0.20) * s], -0.05, 0.0, Pal.GINGER, 1)
			layer.call(Paint.round_edge(s * 0.035, 10), -0.05 - 0.19 * s / wide, 0.05, Pal.DARK, 2)
			for k in 3:
				layer.call(Paint.round_edge(s * (0.045 - k * 0.01), 10), -0.30 - k * 0.03, 0.16 + k * 0.10, white, 1)
		"flower":
			layer.call([Vector2(-0.012, -0.42) * s, Vector2(0.012, -0.42) * s, Vector2(0.012, 0.08) * s, Vector2(-0.012, 0.08) * s], 0.0, 0.0, Pal.LEAF, 0)
			for side: float in [-1.0, 1.0]:
				layer.call(Paint.round_edge(s * 0.09, 12).map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.5, p.y * 0.6)), side * 0.11 * s / wide, -0.20 + side * 0.03, Pal.LEAF, 0, side * 0.5)
			for k in 6:
				var a := k * TAU / 6.0
				layer.call(Paint.round_edge(s * 0.085, 12), cos(a) * 0.115 * s / wide, 0.12 + sin(a) * 0.115 * s / tall, VELVET, 1)
			layer.call(Paint.round_edge(s * 0.075, 12), 0.0, 0.12, Pal.YELLOW, 2)
		"hill", "boat":
			layer.call(Paint.round_edge(s * 0.13, 16), 0.28, 0.24, Pal.YELLOW, 0)
			if what == "hill":
				var hill := [Vector2(-0.49 * wide, -0.49 * tall), Vector2(0.49 * wide, -0.49 * tall), Vector2(0.49 * wide, -0.20 * tall), Vector2(0.2 * wide, -0.06 * tall), Vector2(-0.12 * wide, -0.02 * tall), Vector2(-0.49 * wide, -0.16 * tall)]
				layer.call(hill, 0.0, 0.0, [Color("8fb86c"), Color("658f52")], 1)
				layer.call([Vector2(-0.13, 0.0) * s, Vector2(0.13, 0.0) * s, Vector2(0.13, 0.17) * s, Vector2(-0.13, 0.17) * s], -0.10, -0.06, white, 2)
				layer.call([Vector2(-0.18, 0.16) * s, Vector2(0.18, 0.16) * s, Vector2(0.0, 0.33) * s], -0.10, -0.06, VELVET, 3)
				layer.call([Vector2(-0.035, 0.0) * s, Vector2(0.035, 0.0) * s, Vector2(0.035, 0.10) * s, Vector2(-0.035, 0.10) * s], -0.10, -0.06, Pal.DARK, 3)
			else:
				layer.call([Vector2(-0.49 * wide, -0.49 * tall), Vector2(0.49 * wide, -0.49 * tall), Vector2(0.49 * wide, -0.20 * tall), Vector2(0.25 * wide, -0.15 * tall), Vector2(0.0, -0.21 * tall), Vector2(-0.25 * wide, -0.15 * tall), Vector2(-0.49 * wide, -0.21 * tall)], 0.0, 0.0, [Color("4f8fa3"), Color("3a6c82")], 2)
				layer.call([Vector2(-0.24, -0.02) * s, Vector2(-0.15, -0.16) * s, Vector2(0.15, -0.16) * s, Vector2(0.24, -0.02) * s], -0.04, -0.06, VELVET, 1)
				layer.call([Vector2(0.01, 0.0) * s, Vector2(0.20, 0.03) * s, Vector2(0.01, 0.36) * s], -0.04, -0.06, white, 1)
				layer.call([Vector2(-0.02, 0.0) * s, Vector2(-0.02, 0.30) * s, Vector2(-0.16, 0.03) * s], -0.04, -0.06, white, 1)
		"moon":
			layer.call(Paint.round_edge(s * 0.27, 24), 0.0, 0.0, [Color("ffe9a6"), Color("d9b368")], 0)
			layer.call(Paint.round_edge(s * 0.045, 10), -0.10 * s / wide, 0.05, [Color("e6c878"), Color("b9954f")], 1)
			layer.call(Paint.round_edge(s * 0.07, 12), 0.11 * s / wide, -0.09, [Color("e6c878"), Color("b9954f")], 1)
			for k in 4:
				layer.call(Paint.star(5, s * 0.05, s * 0.022), [-0.36, 0.35, -0.30, 0.37][k], [0.30, 0.33, -0.33, -0.28][k], [Color("ffe9a6"), Color("d9b368")], 0, k)
		"heart":
			layer.call(Paint.heart(s * 0.62), 0.0, 0.0, VELVET, 0)
		"bird":
			layer.call(Paint.round_edge(s * 0.20, 18).map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.2, p.y)), 0.0, 0.0, Pal.DENIM, 1)
			layer.call(Paint.round_edge(s * 0.13, 14), -0.18 * s / wide, 0.15, Pal.DENIM, 1)
			layer.call([Vector2(-0.30, 0.0) * s, Vector2(-0.43, -0.03) * s, Vector2(-0.30, -0.05) * s], 0.0, 0.15, Pal.YELLOW, 1)
			layer.call([Vector2(0.18, 0.02) * s, Vector2(0.42, 0.16) * s, Vector2(0.40, 0.02) * s], 0.0, 0.0, Pal.DENIM, 0)
			layer.call(Paint.round_edge(s * 0.022, 8), -0.22 * s / wide, 0.17, Pal.DARK, 2)
			layer.call([Vector2(-0.5 * wide, -0.012), Vector2(0.5 * wide, -0.03), Vector2(0.5 * wide, -0.045), Vector2(-0.5 * wide, -0.03)], 0.0, -0.20, Pal.DARK, 0)
	if what == "drawing":
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.block(Vector3(0.09, 0.03, 0.004), 0.001), at * Transform3D(Basis(Vector3.BACK, side * -0.7), Vector3(side * wide * 0.47, tall * 0.47, 0.020)), [Color("f2dca0"), Color("cfb06e")])
		return
	var line := []
	for c: Vector2 in [Vector2(-0.5, 0.0), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5), Vector2(-0.5, 0.0)]:
		line.append(at * Vector3(c.x * wide, c.y * tall, 0.012))
	paint.add(Paint.bar(line, 0.045 + s * 0.03, 0.04, at.basis.z, 0.011, 0), Transform3D.IDENTITY, frame, 0.6)


## A chair for her size with a cat's ears on its back; the seat is .30 high, its front is -Z.
static func chair(paint: Paint, at: Transform3D, wood: Array, seat: Array) -> void:
	for x: float in [-1.0, 1.0]:
		paint.add(Paint.bar([Vector3(x * 0.155, 0.0, -0.145), Vector3(x * 0.140, 0.29, -0.130)], [0.030, 0.038], 0.032, Vector3.BACK, 0.009), at, wood, 0.6)
		paint.add(Paint.bar([Vector3(x * 0.155, 0.0, 0.175), Vector3(x * 0.140, 0.29, 0.140), Vector3(x * 0.140, 0.62, 0.195)], [0.030, 0.038, 0.032], 0.032, Vector3.BACK, 0.009), at, wood, 0.6)
	paint.add(Paint.block(Vector3(0.36, 0.035, 0.34), 0.013), at * Transform3D(Basis(), Vector3(0.0, 0.283, 0.0)), wood, 0.7)
	paint.add(Paint.cushion(Vector3(0.32, 0.05, 0.30), 0.010, 0.022, 3), at * Transform3D(Basis(), Vector3(0.0, 0.312, -0.004)), seat)
	paint.add(Paint.bar([Vector3(-0.15, 0.13, -0.137), Vector3(0.15, 0.13, -0.137)], 0.022, 0.018, Vector3.BACK, 0.006, 0), at, wood)
	var back := [Vector2(-0.155, 0.0), Vector2(0.155, 0.0), Vector2(0.172, 0.10), Vector2(0.176, 0.225), Vector2(0.150, 0.232), Vector2(0.090, 0.150), Vector2(0.0, 0.138), Vector2(-0.090, 0.150), Vector2(-0.150, 0.232), Vector2(-0.176, 0.225), Vector2(-0.172, 0.10)]
	var lean := at * Transform3D(Basis(Vector3.RIGHT, 0.165), Vector3(0.0, 0.47, 0.168))
	paint.add(Paint.plate(back, 0.030, 0.010), lean, wood)
	paint.add(Paint.plate(Paint.heart(0.085), 0.036, 0.004), lean * Transform3D(Basis(), Vector3(0.0, 0.070, 0.0)), seat)


## A cupboard for the kitchen: `at` is the middle of its back edge on the floor (+Z to the room). `doors`: how many doors,
## with `drawers` a drawer above each. `ears`: every door has a little cat's face cut in it.
static func cupboard(paint: Paint, at: Transform3D, wide: float, high: float, deep: float, doors: int, front: Array, body: Array, top := true, drawers := true) -> void:
	paint.add(Paint.block(Vector3(wide - 0.05, 0.06, deep - 0.08), 0.01), at * Transform3D(Basis(), Vector3(0.0, 0.03, deep * 0.5 - 0.03)), Pal.DARK)
	paint.add(Paint.block(Vector3(wide, high - 0.09, deep - 0.03), 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.05 + (high - 0.09) * 0.5, deep * 0.5 - 0.015)), body, 0.4)
	if top:
		paint.add(Paint.block(Vector3(wide + 0.02, 0.045, deep + 0.035), 0.014), at * Transform3D(Basis(), Vector3(0.0, high - 0.022, deep * 0.5 + 0.008)), [Color("cf9a62"), Color("97683f")], 0.9)
	var each := wide / doors
	var from := 0.075
	var till := high - 0.075
	for k in doors:
		var x := -wide * 0.5 + each * (k + 0.5)
		var split := till - 0.115 if drawers else till
		if drawers:
			paint.add(Paint.block(Vector3(each - 0.045, 0.098, 0.026), 0.010), at * Transform3D(Basis(), Vector3(x, till - 0.052, deep - 0.02)), front)
			paint.add(Paint.ball(0.014, 7, 5), at * Transform3D(Basis(), Vector3(x, till - 0.052, deep + 0.002)), BRASS)
		var middle := at * Transform3D(Basis(), Vector3(x, (from + split) * 0.5 - 0.004, deep - 0.02))
		paint.add(Paint.block(Vector3(each - 0.045, split - from - 0.015, 0.026), 0.010), middle, front)
		paint.add(Paint.plate(Paint.round_rect(each - 0.13, split - from - 0.10, 0.03, 3), 0.012, 0.004), middle * Transform3D(Basis(), Vector3(0.0, 0.0, 0.012)), Paint.tone(front, 0.07))
		paint.add(Paint.ball(0.014, 7, 5), middle * Transform3D(Basis(), Vector3((each * 0.5 - 0.05) * (1.0 if k % 2 == 0 else -1.0), 0.05, 0.020)), BRASS)


## A pan or a ladle hanging from a hook at `at` (+Z away from the wall).
static func pan(paint: Paint, at: Transform3D, size: float, colors: Array, ladle := false) -> void:
	paint.add(Paint.bar([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.05, 0.004), Vector3(0.0, -0.17, 0.008)], [0.014, 0.020, 0.018], 0.010, Vector3.BACK, 0.003), at, Pal.DARK)
	var r := size * (0.42 if ladle else 1.0)
	var bowl := at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.16 - r * 0.92, 0.012))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(r * 0.94, 0.0), Vector2(r, 0.012), Vector2(r * 1.05, 0.045 + size * 0.15), Vector2(r * 0.98, 0.047 + size * 0.15), Vector2(r * 0.90, 0.018), Vector2(0.0, 0.016)], 16), bowl, colors)


## A candle in a brass foot. Its flame is a shape of one colour, so it shines.
static func candle(paint: Paint, at: Transform3D, tall := 0.14) -> void:
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.054, 0.010), Vector2(0.020, 0.016), Vector2(0.016, 0.035), Vector2(0.026, 0.042), Vector2(0.0, 0.042)], 10), at, BRASS)
	paint.add(Paint.drum(0.016, 0.015, tall, 8, 0.004), at * Transform3D(Basis(), Vector3(0.0, 0.040, 0.0)), LINEN)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.012, 0.014), Vector2(0.010, 0.026), Vector2(0.0, 0.050)], 7), at * Transform3D(Basis(), Vector3(0.0, 0.048 + tall, 0.0)), [Color("ffd98a")])


## A soft pillow leaning against something: `at` is its middle, its face toward -Z.
static func pillow(paint: Paint, at: Transform3D, size: float, colors: Array, what := "") -> void:
	paint.add(Paint.cushion(Vector3(size, size, size * 0.24), size * 0.10, size * 0.10, 4), at, colors)
	if what == "star":
		paint.add(Paint.plate(Paint.star(5, size * 0.27, size * 0.12), 0.012, 0.003), at * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -size * 0.225)), [Color("f6dc93"), Color("c9a765")])
	elif what == "heart":
		paint.add(Paint.plate(Paint.heart(size * 0.45), 0.012, 0.003), at * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -size * 0.225)), VELVET)
	elif what == "cat":
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.plate([Vector2(-0.17, -0.04) * size, Vector2(0.17, -0.04) * size, Vector2(0.0, 0.26) * size], size * 0.10, size * 0.03), at * Transform3D(Basis(Vector3.BACK, side * -0.35), Vector3(side * size * 0.30, size * 0.44, 0.0)), colors)
			paint.add(Paint.ball(size * 0.045, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.2, 0.5)), Vector3(side * size * 0.17, size * 0.05, -size * 0.215)), Pal.DARK)
		paint.add(Paint.ball(size * 0.035, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.3, 0.9, 0.6)), Vector3(0.0, -size * 0.05, -size * 0.225)), Pal.ROSE)


## Rough stones over the front of a rectangle (its lower left corner at `at`, x along, y up, +Z out), except where `hole` is true.
static func stones(paint: Paint, at: Transform3D, wide: float, tall: float, row_high: float, colors: Array, seed: int, hole := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tones := Paint.tones(colors, 0.13, 6)
	var rows := maxi(1, roundi(tall / row_high))
	var h := tall / rows
	for r in rows:
		var x := -rng.randf() * 0.12
		while x < wide - 0.02:
			var w := h * rng.randf_range(1.15, 1.95)
			var a := maxf(x, 0.0)
			var b := minf(x + w, wide)
			if wide - b < h * 0.6:
				b = wide
			x = b if b == wide else x + w
			var middle := Vector2((a + b) * 0.5, (r + 0.5) * h)
			if b - a < 0.05 or hole.is_valid() and hole.call(middle):
				continue
			var out := rng.randf_range(0.0, 0.022)
			paint.add(Paint.block(Vector3(snappedf(b - a - 0.016, 0.02), h - 0.016, 0.075), 0.028), at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)), Vector3(middle.x, middle.y, out)), tones[rng.randi() % 6])
