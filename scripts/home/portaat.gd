extends "res://scripts/home/room.gd"
## Portaat: the winding stair up the tower, along its wall from the playroom to the tower room. Under the
## stairs is the place for all that waits for its season: a sledge, skis, a kite, a butterfly net, jars of
## jam, and a bench by a little window. A bell with a rope hangs by the door.

const Props := preload("res://scripts/props.gd")

const WOOD := [Color("9a643f"), Color("6b432f")]
const PALE := [Color("d2a16b"), Color("9d6f49")]
const VELVET := [Color("b23a44"), Color("7c2938")]
const TEAL := [Color("5fa59a"), Color("3f7776")]
const JAMS := [[Color("b5324a"), Color("7c2238")], [Color("5b4a8c"), Color("3f3364")], [Color("e59a3a"), Color("b06c2c")], [Color("8fae4c"), Color("64803a")], [Color("d9654a"), Color("a04637")]]

## The stairs begin at this angle (degrees from the right of the plan toward the back, as in
## Plan.eight) and go round by TURN.
const BEGIN := 122.0
const TURN := 285.0
const INNER := 1.22
const STEPS := 26

var _bell: Node3D
var _clapper: Node3D
var _swing := 0.0   # how far the bell swings, 0 to 1
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.eight(Plan.TOWER_AT, Plan.STAIRS_SIZE)
	high = 3.8
	walls_look = {"color": [Color("f0e2bb"), Color("c5a983")], "kind": 0, "ceiling": [Color("c9a06f"), Color("94704d")]}
	floor_look = {"color": [Color("bda98a"), Color("8a7663")], "a": [Color("ab9478"), Color("7c6857")], "kind": 2, "cell": 0.5}
	ceiling_hole = stairwell()
	hole_low = 0.62
	windows = [{"wall": 5, "u": 0.0, "wide": 1.05, "low": 0.80, "top": 1.90, "arch": 0.525, "deep": 0.35}]


## The place on the stairs at this part of the way up, 0 to 1, and `r` metres from the middle of the tower.
static func on_stairs(part: float, r: float) -> Vector3:
	var a := deg_to_rad(BEGIN + TURN * part)
	return Vector3(Plan.TOWER_AT.x + cos(a) * r, lerpf(Plan.FLOORS["portaat"], Plan.FLOORS["tornihuone"], part), Plan.TOWER_AT.y + sin(a) * r)


## How far the wall is from the middle of the tower in that direction.
static func wall_at(part: float) -> float:
	var a := fposmod(BEGIN + TURN * part, 45.0)
	a = minf(a, 45.0 - a)
	return Plan.STAIRS_SIZE / cos(deg_to_rad(a))


## The hole in the floor of the tower room where the stairs come up.
static func stairwell() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 13:
		var p := on_stairs(lerpf(0.46, 1.0, k / 12.0), INNER - 0.06)
		out.append(Vector2(p.x, p.z))
	for k in range(12, -1, -1):
		var part := lerpf(0.46, 1.0, k / 12.0)
		var p := on_stairs(part, minf(wall_at(part), 2.62) + 0.02)
		out.append(Vector2(p.x, p.z))
	return out


## How far up the stairs a place on the plan is, 0 to 1.
static func part_of(at: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(at.z - Plan.TOWER_AT.y, at.x - Plan.TOWER_AT.x)) - BEGIN, 360.0) / TURN


## How high above the floor the stairs are there.
static func rise_at(part: float) -> float:
	return (Plan.FLOORS["tornihuone"] - Plan.FLOORS["portaat"]) * part


func furnish() -> void:
	_build_stairs()
	await home.breathe()
	_build_railing()
	_build_gallery()
	await home.breathe()
	_build_jam()
	_build_bench()
	await home.breathe()
	_build_gear()
	_build_bell()
	_build_middle()


func _build_stairs() -> void:
	paint.group = STAYS
	var tones := Paint.tones(FRAME, 0.1)
	for k in STEPS:
		var a := float(k) / STEPS
		var b := float(k + 1) / STEPS
		var up := lerpf(ground, Plan.FLOORS["tornihuone"], (k + 1.0) / STEPS)
		var rows := []
		for t: float in [a, (a + b) * 0.5, b + 0.004]:
			rows.append([on_stairs(t, INNER), on_stairs(t, wall_at(t))])
		_step(rows, up, tones[(k * 3 + 1) % 4])
		# A red carpet with golden edges lies on them.
		for band: Array in [[0.24, 0.022, Join.GOLD_CLOTH], [0.285, 0.028, VELVET]]:
			var cloth := []
			for t: float in [a + 0.004, (a + b) * 0.5, b + 0.004]:
				cloth.append([on_stairs(t, INNER + band[0]), on_stairs(t, wall_at(t) - band[0])])
			_step(cloth, up + band[1] - 0.012, band[2], 0.03)
	# What she walks on is one smooth slope.
	var faces := PackedVector3Array()
	for k in 57:
		var a := (k - 1) / 55.0
		var b := k / 55.0
		var p := [on_stairs(a, INNER - 0.1), on_stairs(a, wall_at(a) + 0.2), on_stairs(b, wall_at(b) + 0.2), on_stairs(b, INNER - 0.1)]
		faces.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		# ...with a rail on its inner side, too high to jump over.
		var up := Vector3.UP * 1.9
		faces.append_array([p[0], p[3], p[3] + up, p[0], p[3] + up, p[0] + up])
		# Where they are lower than she is tall she cannot go in under them.
		if rise_at(b) < 1.25:
			var q := [Vector3(p[0].x, ground, p[0].z), Vector3(p[3].x, ground, p[3].z)]
			faces.append_array([q[0], q[1], p[3], q[0], p[3], p[0]])
			if rise_at((k + 1) / 55.0) >= 1.25:
				var r := Vector3(p[2].x, ground, p[2].z)
				faces.append_array([q[1], r, p[2], q[1], p[2], p[3]])
	solid_faces(faces)


func _step(rows: Array, up: float, colors: Array, thick := 0.09) -> void:
	var top := []
	var low := []
	for r: Array in rows:
		for p: Vector3 in r:
			top.append(Vector3(p.x, up, p.z))
			low.append(Vector3(p.x, up - thick, p.z))
	paint.skin([[top[0], top[2], top[4]], [top[1], top[3], top[5]]], colors, false, 0.7)
	paint.skin([[low[1], low[3], low[5]], [low[0], low[2], low[4]]], colors)
	paint.skin([[low[0], low[2], low[4]], [top[0], top[2], top[4]]], colors, false, 0.7, true)
	paint.skin([[low[1], low[0]], [top[1], top[0]]], colors, false, 0.7, true)
	paint.skin([[low[4], low[5]], [top[4], top[5]]], colors, false, 0.7, true)


## Turned sticks on the inner side and a rail on them, up to where the floor of the tower room is.
func _build_railing() -> void:
	paint.group = STAYS
	var stick := Paint.lathe([Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.013, 0.05), Vector2(0.024, 0.22), Vector2(0.013, 0.38), Vector2(0.015, 0.62), Vector2(0.0, 0.62)], 7)
	var newel := on_stairs(-0.012, INNER + 0.075)
	newel.y = ground
	var rail := [newel + Vector3.UP * 0.70]
	for k in 21:
		var part := (k + 0.5) / STEPS
		var foot := on_stairs(part, INNER + 0.075)
		foot.y = lerpf(ground, Plan.FLOORS["tornihuone"], (k + 1.0) / STEPS)
		paint.put(stick, foot, Paint.tone(PALE, 0.03 * (k % 3 - 1)))
		rail.append(foot + Vector3.UP * 0.63)
	paint.add(Paint.bar(rail, 0.072, 0.046, Vector3.UP, 0.014), Transform3D.IDENTITY, WOOD, 0.8)
	# It begins with a post that has a cat's head on it.
	Join.post(paint, Transform3D(Basis(), newel), 0.76, 0.050, WOOD)
	var top := newel + Vector3.UP * 0.885
	paint.put(Paint.ball(0.088, 14, 9), top, Join.BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.022, 0.035), Vector2(0.0, 0.066)], 9), Transform3D(Basis(Vector3.BACK, -side * 0.42), top + Vector3(side * 0.046, 0.062, 0.0)), Join.BRASS)
	solid_round(0.09, 0.95, newel)


## Pictures climb the wall with the stairs, and a string of lights above them.
func _build_gallery() -> void:
	for one: Array in [[2, 0.42, 0.34, 0.42, "cat"], [2, -0.40, 0.40, 0.32, "boat"], [3, 0.40, 0.32, 0.32, "heart"], [3, -0.42, 0.36, 0.46, "flower"], [4, 0.36, 0.40, 0.32, "bird"], [4, -0.48, 0.32, 0.38, "drawing"]]:
		var foot := on_wall(one[0], one[1])
		var up := rise_at(part_of(foot.origin)) + 0.88
		if up < 3.45:
			Join.picture(paint, foot * Transform3D(Basis(Vector3.BACK, 0.05 * sin(up * 9.0)), Vector3(0.0, up, 0.02)), one[2], one[3], one[4], [Join.BRASS, FRAME, VELVET][int(up * 7.0) % 3])
	for k in 5:
		var a := 0.06 + k * 0.125
		var ends := []
		for part: float in [a, a + 0.125]:
			ends.append(on_stairs(part, wall_at(part) - 0.03) + Vector3.UP * 1.62)
		if (ends[1] as Vector3).y < ground + high - 0.08:
			# It is gone together with the wall it hangs on.
			var middle: Vector3 = (ends[0] + ends[1]) * 0.5
			var on := 0
			for i in walls.size():
				if behind(i, middle) > behind(on, middle):
					on = i
			paint.group = on
			Join.lights(paint, ends[0], ends[1], 0.12, 5)


## Shelves of jam under the stairs, a sack of apples and pumpkins.
func _build_jam() -> void:
	var wall := on_wall(4, 0.0)
	for k in 2:
		Join.shelf(paint, wall * Transform3D(Basis(), Vector3(-0.05, 0.72 + 0.42 * k, 0.0)), 1.45, 0.24, WOOD)
	for k in 13:
		var row := k % 2
		var x := -0.68 + (k / 2) * 0.205 + 0.03 * sin(k * 5.1) + (0.05 if row == 1 else 0.0)
		var wide := 0.052 + 0.012 * ((k * 5) % 3)
		var tall := 0.13 + 0.03 * ((k * 7) % 3)
		var at := wall * Transform3D(Basis(), Vector3(x, 0.738 + 0.42 * row, 0.13 + 0.03 * ((k * 3) % 2)))
		var jam: Array = JAMS[(k * 3 + row) % JAMS.size()]
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(wide * 0.88, 0.0), Vector2(wide, 0.012), Vector2(wide, tall * 0.76), Vector2(wide * 0.78, tall * 0.90), Vector2(0.0, tall * 0.90)], 14), at, jam)
		# A little cloth over the lid, and a label.
		paint.add(Paint.lathe([Vector2(0.0, tall + 0.022), Vector2(wide * 0.70, tall + 0.018), Vector2(wide * 0.86, tall), Vector2(wide * 1.12, tall * 0.80), Vector2(wide * 1.04, tall * 0.80), Vector2(0.0, tall * 0.88)], 14), at, [Join.LINEN, VELVET, TEAL, Pal.YELLOW][k % 4])
		paint.add(Paint.plate(Paint.round_rect(wide * 1.05, tall * 0.34, 0.008, 2), 0.004, 0.001), at * Transform3D(Basis(), Vector3(0.0, tall * 0.40, wide * 0.99)), Join.LINEN)
	# Pumpkins on the floor, and a sack of apples.
	for one: Array in [[-0.58, 0.34, 0.20, 0.0], [-0.22, 0.27, 0.135, 0.5]]:
		var at := wall * Transform3D(Basis(Vector3.UP, one[3]), Vector3(one[0], 0.0, one[1]))
		var r: float = one[2]
		for j in 8:
			var a := j * TAU / 8.0
			paint.add(Paint.ball(r * 0.62, 10, 8), at * Transform3D(Basis.from_scale(Vector3(0.80, 1.02, 0.80)), Vector3(cos(a) * r * 0.46, r * 0.62, sin(a) * r * 0.46)), Paint.tone([Color("e58a35"), Color("b0602a")], 0.05 * (j % 2)))
		paint.add(Paint.tube([Vector3(0.0, r * 1.12, 0.0), Vector3(0.01, r * 1.40, 0.0), Vector3(r * 0.24, r * 1.55, 0.0)], 0.018, 7), at, Pal.LEAF)
	var sack := wall * Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.42, 0.0, 0.32))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.225, 0.06), Vector2(0.235, 0.18), Vector2(0.20, 0.30), Vector2(0.185, 0.34), Vector2(0.225, 0.37), Vector2(0.215, 0.40), Vector2(0.165, 0.38), Vector2(0.0, 0.34)], 18), sack, [Color("d8bd8b"), Color("a58860")], 0.4)
	for k in 7:
		var a := k * 2.4
		var r := 0.105 if k > 0 else 0.0
		var at := sack * Transform3D(Basis(), Vector3(cos(a) * r, 0.40 + (0.05 if k == 0 else 0.0), sin(a) * r))
		paint.add(Paint.ball(0.056, 10, 7), at, [Pal.RED, Pal.RED, Pal.LEAF][k % 3])
		paint.add(Paint.tube([Vector3(0.0, 0.05, 0.0), Vector3(0.008, 0.08, 0.0)], 0.005, 4, 1), at, WOOD)
	ground_under(Vector2(1.6, 0.5), wall * Transform3D(Basis(), Vector3(0.0, 0.0, 0.3)))
	paint.group = 4
	solid(Vector3(1.5, 0.45, 0.5), wall * Transform3D(Basis(), Vector3(-0.05, 0.0, 0.28)))


## A bench by the little window, where a cat likes to be.
func _build_bench() -> void:
	var at := on_wall(5, 0.0)
	paint.add(Paint.block(Vector3(1.62, 0.045, 0.44), 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.265, 0.25)), WOOD, 0.8)
	for x: float in [-0.66, 0.66]:
		paint.add(Paint.bar([Vector3(x, 0.25, 0.42), Vector3(x * 1.05, 0.12, 0.40), Vector3(x * 1.02, 0.0, 0.44)], [0.055, 0.045, 0.060], 0.045, Vector3.BACK, 0.012), at, WOOD, 0.6)
		paint.add(Paint.bar([Vector3(x, 0.25, 0.08), Vector3(x, 0.0, 0.08)], 0.050, 0.045, Vector3.BACK, 0.012), at, WOOD, 0.6)
	paint.add(Paint.cushion(Vector3(1.52, 0.075, 0.40), 0.020, 0.03, 5), at * Transform3D(Basis(), Vector3(0.0, 0.318, 0.25)), TEAL)
	Join.pillow(paint, at * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -0.32), Vector3(-0.60, 0.50, 0.15)), 0.32, Pal.YELLOW, "cat")
	Join.pillow(paint, at * Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, -0.34), Vector3(0.62, 0.48, 0.14)), 0.28, VELVET, "star")
	ground_under(Vector2(1.6, 0.44), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.25)))
	paint.group = 5
	solid(Vector3(1.6, 0.28, 0.42), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.23)))
	var node := Node3D.new()
	node.transform = at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	add_child(node)
	Props.rest(node, "sit", [[Vector3(-0.22, 0.36, -0.27), 0.0], [Vector3(0.26, 0.36, -0.27), 0.0]])
	perch(at * Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(0.42, 0.355, 0.25)), {"work": "loaf", "also": ["sleep", "wash"]})
	note_loose(lamp(at * Vector3(0.0, 1.35, 0.65), Color(1.0, 0.93, 0.78), 0.45, 2.4), 5)


## What waits for its season: a sledge and skis, a kite, a net for butterflies.
func _build_gear() -> void:
	var wall := on_wall(6, 0.0)
	# The sledge leans on the wall, its runners toward the room.
	var sledge := wall * Transform3D(Basis(Vector3.BACK, 0.07) * Basis(Vector3.RIGHT, -0.20), Vector3(-0.38, 0.03, 0.30))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.17
		paint.add(Paint.bar([Vector3(x, 0.0, 0.03), Vector3(x, 0.70, 0.03), Vector3(x, 0.88, 0.0), Vector3(x, 0.96, -0.09), Vector3(x, 0.90, -0.15)], 0.032, 0.026, Vector3.RIGHT, 0.008), sledge, VELVET, 0.3)
		for y: float in [0.14, 0.58]:
			paint.add(Paint.tube([Vector3(x, y, 0.03), Vector3(x * 0.92, y, -0.10)], 0.013, 6, 1), sledge, WOOD)
	for k in 4:
		paint.add(Paint.block(Vector3(0.088, 0.74, 0.022), 0.008), sledge * Transform3D(Basis(), Vector3((k - 1.5) * 0.104, 0.37 + 0.012 * (k % 2), -0.115)), Paint.tone(PALE, 0.05 * (k % 3 - 1)), 0.9)
	paint.add(Paint.tube([Vector3(-0.17, 0.95, -0.08), Vector3(-0.10, 0.72, 0.09), Vector3(0.04, 0.60, 0.10), Vector3(0.12, 0.74, 0.08), Vector3(0.17, 0.95, -0.08)], 0.009, 6, 5), sledge, Join.LINEN)
	# Two skis with turned-up tips, and their sticks.
	for k in 2:
		var ski := wall * Transform3D(Basis(Vector3.BACK, 0.05 - 0.09 * k) * Basis(Vector3.RIGHT, -0.12), Vector3(0.20 + 0.13 * k, 0.0, 0.24))
		paint.add(Paint.bar([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.72, 0.012), Vector3(0.0, 1.26, 0.0), Vector3(0.0, 1.42, 0.045), Vector3(0.0, 1.50, 0.12)], [0.070, 0.066, 0.076, 0.060, 0.018], 0.016, Vector3.BACK, 0.005), ski, TEAL, 0.2)
		paint.add(Paint.block(Vector3(0.080, 0.17, 0.034), 0.010), ski * Transform3D(Basis(), Vector3(0.0, 0.66, 0.022)), Join.VELVET)
		paint.add(Paint.plate(Paint.star(5, 0.026, 0.012), 0.004, 0.001), ski * Transform3D(Basis(), Vector3(0.0, 1.14, 0.012)), Join.LINEN)
		var pole := wall * Transform3D(Basis(Vector3.BACK, -0.10 - 0.05 * k) * Basis(Vector3.RIGHT, -0.13), Vector3(0.50 + 0.10 * k, 0.0, 0.22))
		paint.add(Paint.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 1.05, 0.0)], 0.010, 6, 1), pole, PALE)
		paint.add(Paint.tube([Vector3(0.0, 0.92, 0.0), Vector3(0.0, 1.07, 0.0)], 0.016, 7, 1), pole, VELVET)
		paint.add(Paint.hoop(0.048, 0.006, 14, 5), pole * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.10, 0.0)), VELVET)
	# The kite on the wall, with its tail of bows.
	var kite := wall * Transform3D(Basis(Vector3.BACK, 0.42), Vector3(-0.42, 1.78, 0.035))
	var quarters := [[Vector2(0.0, 0.33), Vector2(-0.23, 0.06), Vector2(0.0, 0.06)], [Vector2(0.0, 0.33), Vector2(0.0, 0.06), Vector2(0.23, 0.06)], [Vector2(-0.23, 0.06), Vector2(0.0, -0.36), Vector2(0.0, 0.06)], [Vector2(0.0, 0.06), Vector2(0.0, -0.36), Vector2(0.23, 0.06)]]
	for k in 4:
		paint.add(Paint.plate(quarters[k], 0.010, 0.002), kite, [Pal.RED, Pal.YELLOW, Pal.YELLOW, TEAL][k])
	paint.add(Paint.bar([Vector3(0.0, 0.345, 0.012), Vector3(0.0, -0.37, 0.012)], 0.016, 0.010, Vector3.BACK, 0.003), kite, WOOD)
	paint.add(Paint.bar([Vector3(-0.24, 0.06, 0.013), Vector3(0.24, 0.06, 0.013)], 0.016, 0.010, Vector3.BACK, 0.003), kite, WOOD)
	var tail := [Vector3(0.0, -0.36, 0.01), Vector3(0.09, -0.50, 0.02), Vector3(-0.02, -0.62, 0.02), Vector3(0.10, -0.76, 0.02), Vector3(0.16, -0.88, 0.02)]
	paint.add(Paint.tube(tail, 0.005, 5, 5), kite, Join.LINEN)
	for k in 3:
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.plate([Vector2(0.0, 0.0), Vector2(side * 0.055, 0.032), Vector2(side * 0.055, -0.032)] if side < 0.0 else [Vector2(0.0, 0.0), Vector2(0.055, -0.032), Vector2(0.055, 0.032)], 0.007, 0.002), kite * Transform3D(Basis(Vector3.BACK, 0.6 * k), tail[k + 1]), [Pal.RED, Pal.YELLOW, TEAL][k])
	# The net leans in the corner.
	var net := wall * Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.10), Vector3(-0.78, 0.0, 0.20))
	paint.add(Paint.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 1.16, 0.0)], 0.012, 7, 1), net, PALE)
	paint.add(Paint.hoop(0.135, 0.009, 22, 6), net * Transform3D(Basis(), Vector3(0.0, 1.30, 0.0)), Join.BRASS)
	paint.add(Paint.lathe([Vector2(0.0, -0.26), Vector2(0.040, -0.24), Vector2(0.085, -0.15), Vector2(0.122, -0.05), Vector2(0.134, 0.0), Vector2(0.126, 0.0), Vector2(0.0, -0.03)], 16), net * Transform3D(Basis(Vector3.RIGHT, 1.25).scaled_local(Vector3(1.0, 0.7, 1.0)), Vector3(0.0, 1.30, 0.0)), [Color("dff0dc"), Color("a8c8b2")])
	ground_under(Vector2(1.6, 0.34), wall * Transform3D(Basis(), Vector3(0.0, 0.0, 0.2)))
	paint.group = 6
	solid(Vector3(1.75, 1.1, 0.32), wall * Transform3D(Basis(), Vector3(-0.08, 0.0, 0.17)))


## The bell by the door: with the rope she rings it, and it swings until it is quiet again.
func _build_bell() -> void:
	var wall := on_wall(7, 0.12)
	paint.add(Paint.bar([Vector3(0.0, 1.52, 0.02), Vector3(0.0, 1.86, 0.02)], 0.085, 0.035, Vector3.BACK, 0.012), wall, WOOD, 0.8)
	paint.add(Paint.bar([Vector3(0.0, 1.80, 0.03), Vector3(0.0, 1.80, 0.30)], 0.050, 0.045, Vector3.UP, 0.012), wall, WOOD, 0.6)
	paint.add(Paint.tube([Vector3(0.0, 1.58, 0.03), Vector3(0.0, 1.62, 0.13), Vector3(0.0, 1.77, 0.22)], 0.016, 7), wall, WOOD)
	_bell = Node3D.new()
	_bell.transform = wall * Transform3D(Basis(), Vector3(0.0, 1.775, 0.255))
	add_child(_bell)
	note_loose(_bell, 7)
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.022, -0.030), Vector2(0.060, -0.050), Vector2(0.082, -0.105), Vector2(0.092, -0.165), Vector2(0.125, -0.215), Vector2(0.120, -0.228), Vector2(0.108, -0.222), Vector2(0.075, -0.160), Vector2(0.0, -0.075)], 22), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.hoop(0.0885, 0.006, 22, 5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.140, 0.0)), Join.GOLD_CLOTH), Transform3D.IDENTITY, _bell)
	_clapper = Node3D.new()
	_clapper.position.y = -0.09
	_bell.add_child(_clapper)
	part(func(p: Paint) -> void:
		p.add(Paint.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.13, 0.0)], 0.007, 5, 1), Transform3D.IDENTITY, WOOD)
		p.add(Paint.ball(0.027, 10, 7), Transform3D(Basis(), Vector3(0.0, -0.140, 0.0)), WOOD)
		p.add(Paint.tube([Vector3(0.0, -0.16, 0.0), Vector3(0.006, -0.45, 0.0), Vector3(-0.004, -0.72, 0.0)], 0.010, 6, 3), Transform3D.IDENTITY, Join.LINEN)
		p.add(Paint.lathe([Vector2(0.0, -0.85), Vector2(0.034, -0.84), Vector2(0.026, -0.76), Vector2(0.022, -0.735), Vector2(0.0, -0.715)], 10), Transform3D.IDENTITY, VELVET), Transform3D.IDENTITY, _clapper)
	spot(wall * Transform3D(Basis(), Vector3(0.0, 0.0, 0.35)), "[E]  Soita kelloa", _ring_it, Vector2(0.25, 0.15), 0.95)


func _ring_it(who: Node) -> void:
	_swing = 1.0
	_time = 0.0
	Sfx.play("bell", -11.0, randf_range(1.45, 1.55))
	who.girl.celebrate()


## A round rug, and three paper lanterns that hang at different heights in the middle of the tower.
func _build_middle() -> void:
	paint.group = STAYS
	Join.round_rug(paint, on_floor(Plan.TOWER_AT.x + 0.15, Plan.TOWER_AT.y + 0.1), [[1.02, TEAL, 14], [0.90, Join.LINEN], [0.84, Pal.YELLOW], [0.62, TEAL], [0.56, Join.LINEN]])
	paint.add(Paint.plate(Paint.star(8, 0.50, 0.24), 0.010, 0.003), on_floor(Plan.TOWER_AT.x + 0.15, Plan.TOWER_AT.y + 0.1, 11.0) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.046, 0.0)), VELVET)
	perch(on_floor(Plan.TOWER_AT.x + 0.5, Plan.TOWER_AT.y - 0.35, 200.0, 0.05), {"work": "sit", "also": ["wash", "loaf"]})
	paint.group = CEILING
	var middle := Vector3(Plan.TOWER_AT.x, ground + high, Plan.TOWER_AT.y)
	for one: Array in [[-0.30, 0.10, 1.05, 0.20, Color("ffe9ae")], [0.28, 0.22, 0.62, 0.155, Color("ffd0a0")], [0.05, -0.32, 1.42, 0.13, Color("cfe8d8")]]:
		var hang := middle + Vector3(one[0], -one[2], one[1])
		var r: float = one[3]
		paint.add(Paint.tube([hang + Vector3.UP * r, Vector3(hang.x, middle.y, hang.z)], 0.006, 5, 1), Transform3D.IDENTITY, WOOD)
		var ribs := []
		for j in 13:
			var a := PI * j / 12.0
			ribs.append(Vector2(sin(a) * r * (1.0 if j % 2 == 0 else 0.955) + 0.001, -cos(a) * r * 0.92))
		paint.put(Paint.lathe(ribs, 18), hang, [one[4]])
		for up: float in [-1.0, 1.0]:
			paint.put(Paint.lathe([Vector2(0.0, -0.012), Vector2(r * 0.34, -0.012), Vector2(r * 0.34, 0.012), Vector2(0.0, 0.012)], 12), hang + Vector3.UP * up * r * 0.93, WOOD)
	note_loose(lamp(middle + Vector3.DOWN * 1.35, Color(1.0, 0.86, 0.62), 0.75, 4.2), CEILING)


func _process(delta: float) -> void:
	if _swing <= 0.0 or _bell == null:
		return
	_time += delta
	_swing = maxf(0.0, _swing - delta * 0.28)
	var far := _swing * _swing
	_bell.transform.basis = on_wall(7, 0.12).basis * Basis(Vector3.RIGHT, 0.55 * far * sin(_time * 7.5))
	_clapper.basis = Basis(Vector3.RIGHT, -0.62 * far * sin(_time * 7.5 - 0.7))


## The camera follows the turn of the stairs.
func _physics_process(delta: float) -> void:
	var player: CharacterBody3D = home.space.player
	if home.now != id or player.velocity.length() < 1.0:
		return
	var way := player.velocity
	var up: Vector3 = home.up()
	way -= up * way.dot(up)
	home.space.rig.swing_behind(way.normalized(), delta, 3.0)
