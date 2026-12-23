extends Node3D
## Yökioski: a crescent moon as big as a house has come down to sit on its clouds by the square, asleep and smiling in
## its night cap, and a cat keeps shop in its lap. The front is -Z. The rest of the game uses it like any stall
## (shop.gd): `kind`, `keeper`, reach_distance(), prompt(), interact().

const Pal := preload("res://scripts/pal.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Props := preload("res://scripts/props.gd")
const Items := preload("res://scripts/items.gd")
const Cat := preload("res://scripts/cat.gd")

## The moon: a big circle with a smaller one taken out of it.
const C := Vector2(0.0, 2.16)
const R := 2.12
const D := Vector2(-0.62, 2.40)
const HOLLOW := 1.55
## How thick it is from front to back, at its fattest.
const THICK := 0.98
const SHINE := Color("ffe9a0")
const SHINE_LOW := Color("f8cf7c")
const SHINE_RIM := Color("e9ae5c")
const NIGHT_BOARD := [Color("4a5a8c"), Color("333f69")]
const CLOUD := [Color("f4efe2"), Color("c3c3cf")]
const CLOUD_LOW := [Color("cfd2df"), Color("9d9fb8")]
const CAP := [Color("d5555a"), Color("98354a")]
const COUNTER_Y := 0.86

var kind := "night"
var keeper: Cat
var b: Building

var _title := ""


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("keep_clear")
	set_meta("radius", 2.9)
	_title = Items.SHOPS[kind]["title"]
	b = Building.new(4)
	b.crook = Vector4.ZERO
	b.damp = 0.2
	b.room(3.6, 1.2, 0.0, 2.0)
	_moon()
	_face()
	_cap()
	_lap()
	_counter()
	_clouds()
	add_child(b.finish())
	keeper = Cat.new()
	keeper.kind = kind
	keeper.position = Vector3(-0.62, 0.86, -0.02)
	add_child(keeper)
	Props.shine(self, Vector3(-0.3, 2.0, -1.5), 4.4, {"lit": "painted"})


func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_transform * Vector3(-0.62, 0.5, -1.45))


func prompt() -> String:
	return "[E]  " + _title


func interact(_player: Node) -> void:
	Game.shop_requested.emit(kind)


# ------------------------------------------------------------ the moon

## A place on the crescent: `t` from the upper horn (0) round to the lower one (1), on its outer edge and its inner one.
static func _edges(t: float) -> Array:
	var way := (D - C).normalized()
	var d := C.distance_to(D)
	var along := (R * R - HOLLOW * HOLLOW + d * d) / (2.0 * d)
	var beside := sqrt(maxf(0.0, R * R - along * along))
	var side := Vector2(way.y, -way.x)
	if side.y < 0.0:
		side = -side
	var horn := [C + way * along + side * beside, C + way * along - side * beside]
	var a0 := (horn[0] - C as Vector2).angle()
	var a1 := (horn[1] - C as Vector2).angle()
	var b0 := (horn[0] - D as Vector2).angle()
	var b1 := (horn[1] - D as Vector2).angle()
	while a1 > a0:
		a1 -= TAU
	while b1 > b0:
		b1 -= TAU
	return [C + Vector2.from_angle(lerpf(a0, a1, t)) * R, D + Vector2.from_angle(lerpf(b0, b1, t)) * HOLLOW]


## How far the front of the moon is from its middle plane at `t`.
static func _fat(t: float) -> float:
	return THICK * 0.5 * pow(sin(PI * clampf(t, 0.0, 1.0)), 0.55)


func _moon() -> void:
	var steps := 40
	# Round its section: the broad front, the two soft edges, the back.
	var bands := [[208.0, 332.0, 8, [SHINE]], [332.0, 385.0, 4, [SHINE_LOW]], [155.0, 208.0, 4, [SHINE_LOW]], [25.0, 155.0, 5, [SHINE_RIM]]]
	for band: Array in bands:
		var rows := []
		for j in steps + 1:
			var t := float(j) / steps
			var e := _edges(t)
			var mid: Vector2 = (e[0] + e[1]) * 0.5
			var half: Vector2 = (e[0] - e[1]) * 0.5
			var fat := _fat(t)
			var row := []
			for i in int(band[2]) + 1:
				var a := deg_to_rad(lerpf(band[0], band[1], float(i) / int(band[2])))
				var u := signf(cos(a)) * pow(absf(cos(a)), 0.72)
				var w := signf(sin(a)) * pow(absf(sin(a)), 0.72)
				row.append(Vector3(mid.x + half.x * u, mid.y + half.y * u, fat * w))
			rows.append(row)
		b.out.add(Painted.sheet(rows), Transform3D.IDENTITY, band[3])
	# What throws its shadow, and what is solid.
	for k in 9:
		var e := _edges((k + 0.5) / 9.0)
		var at: Vector2 = (e[0] + e[1]) * 0.5
		var long: float = (e[0] as Vector2).distance_to(e[1])
		if at.y < 1.9:
			b.solid(Transform3D(Basis(Vector3.BACK, (e[0] - e[1] as Vector2).angle()), Vector3(at.x, at.y, 0.0)), Vector3(long, 0.8, 0.8))
	# Shallow craters.
	for hole: Array in [[0.40, 0.55, 0.13], [0.60, 0.28, 0.16], [0.70, 0.62, 0.09], [0.24, 0.5, 0.075], [0.82, 0.5, 0.06]]:
		var it := _on_face(hole[0], hole[1])
		b.out.add(Painted.lathe([Vector2(hole[2], 0.0), Vector2(hole[2] * 0.86, 0.010), Vector2(0.0, 0.012)], 14), Transform3D(it.basis * Basis(Vector3.RIGHT, -PI * 0.5), it.origin), [Color("f7d98a")])


## A frame on the front of the moon: `t` along it, `across` from the outer edge (0) to the inner one (1); -Z out of it.
func _on_face(t: float, across: float) -> Transform3D:
	var e := _edges(t)
	var u := 1.0 - across * 2.0
	var at: Vector2 = (e[0] + e[1]) * 0.5 + (e[0] - e[1]) * 0.5 * u
	# (The section is the superellipse of _moon().)
	var c := pow(absf(u), 1.0 / 0.72)
	var w := pow(sqrt(maxf(0.0, 1.0 - c * c)), 0.72)
	return Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, -_fat(t) * w))


## It sleeps: two eyes like bows, lashes, rosy cheeks, a smile.
func _face() -> void:
	var middle := Vector3(1.27, 1.86, -THICK * 0.5 - 0.004)
	var at := Transform3D(Basis(Vector3.BACK, 0.16), middle)
	var ink := [Color("7a4a3a"), Color("5b352c")]
	for s: float in [-1.0, 1.0]:
		var bow := []
		for i in 7:
			var a := PI + PI * i / 6.0
			bow.append(Vector3(s * 0.27 + cos(a) * 0.125, 0.10 + sin(a) * 0.075, 0.0 if i in [2, 3, 4] else 0.008))
		b.out.add(Painted.tube(bow, [0.010, 0.019, 0.021, 0.021, 0.021, 0.019, 0.010], 6, 2), at, ink)
		for k in 2:
			var root := Vector3(s * (0.27 + 0.10 + k * -0.045), 0.10 - 0.045 - k * 0.022, 0.004)
			b.out.add(Painted.tube([root, root + Vector3(s * 0.035, -0.022, 0.0), root + Vector3(s * 0.062, -0.028 - k * 0.022, 0.006)], [0.010, 0.009, 0.004], 4, 1), at, ink)
		b.out.add(Painted.lathe([Vector2(0.105, 0.0), Vector2(0.09, 0.010), Vector2(0.0, 0.012)], 14), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.33, -0.13, 0.012)), [Color("f7b98d")])
	var smile := []
	for i in 7:
		var a := PI + PI * i / 6.0
		smile.append(Vector3(cos(a) * 0.12, -0.13 + sin(a) * 0.08, 0.0))
	b.out.add(Painted.tube(smile, [0.008, 0.017, 0.019, 0.019, 0.019, 0.017, 0.008], 6, 2), at, ink)
	b.out.add(Painted.ball(0.05, 9, 6), at * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.8, 0.8)), Vector3(0.0, 0.01, 0.0)), [Color("fbdc8c")])


## A night cap over its upper horn, that hangs down in front of the way in, with a star at its end.
func _cap() -> void:
	var tip: Vector2 = _edges(0.0)[0]
	var line := []
	var wide := []
	for i in 6:
		var t := 0.205 - i * 0.041
		var e := _edges(t)
		var m: Vector2 = (e[0] + e[1]) * 0.5
		line.append(Vector3(m.x, m.y, 0.0))
		wide.append(maxf((e[0] as Vector2).distance_to(e[1]) * 0.5, _fat(t)) + 0.075)
	line[5] = Vector3(tip.x, tip.y, 0.0)
	wide[5] = 0.15
	line.append(Vector3(tip.x - 0.24, tip.y - 0.12, -0.03))
	wide.append(0.115)
	line.append(Vector3(tip.x - 0.36, tip.y - 0.42, -0.05))
	wide.append(0.075)
	line.append(Vector3(tip.x - 0.35, tip.y - 0.70, -0.05))
	wide.append(0.03)
	for k in line.size() - 1:
		# Stripes: each piece of the line in the other colour.
		var piece := []
		var fat := []
		for j in 3:
			var u := j * 0.5
			piece.append((line[k] as Vector3).lerp(line[k + 1], u))
			fat.append(lerpf(wide[k], wide[k + 1], u) + (0.012 if j == 1 else 0.0))
		b.out.add(Painted.tube(piece, fat, 14, 1), Transform3D.IDENTITY, CAP if k % 2 == 0 else Building.CORNER)
	# Its woolly brim, and the star.
	var way := ((line[1] - line[0]) as Vector3).normalized()
	var brim := Transform3D(Basis(Quaternion(Vector3.UP, way)), line[0])
	b.out.add(Painted.lathe([Vector2(wide[0] - 0.05, -0.10), Vector2(wide[0] + 0.05, -0.09), Vector2(wide[0] + 0.085, 0.0), Vector2(wide[0] + 0.05, 0.09), Vector2(wide[0] - 0.05, 0.10)], 18), brim, CLOUD)
	star(b.out, Transform3D(Basis(Vector3.BACK, 0.2), (line[8] as Vector3) + Vector3(0.0, -0.13, 0.0)), 0.17, [SHINE])


## A star of soft points, `size` metres from its middle to a point, that shows both its sides.
static func star(to: Painted, at: Transform3D, size: float, colors: Array, thick := 0.06) -> void:
	var line := []
	for i in 10:
		var a := PI * 0.5 + i * PI / 5.0
		line.append(Vector2.from_angle(a) * size * (1.0 if i % 2 == 0 else 0.52))
	to.add(Painted.plate(line, thick, minf(0.02, thick * 0.3)), at, colors)


# ------------------------------------------------------------ the shop in its lap

func _lap() -> void:
	# Behind the cat the night itself: boards of dark blue with stars, and two shelves.
	var disc := []
	for i in 28:
		var a := TAU * i / 28.0
		disc.append(Vector2.from_angle(a) * (HOLLOW + 0.03))
	b.out.add(Painted.plate(disc, 0.07, 0.02), Transform3D(Basis.IDENTITY, Vector3(D.x, D.y, 0.30)), NIGHT_BOARD, 0.8)
	var ring := []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector3(D.x + cos(a) * (HOLLOW + 0.02), D.y + sin(a) * (HOLLOW + 0.02), 0.29))
	b.out.add(Painted.tube(ring, 0.045, 6, 1), Transform3D.IDENTITY, Building.GILT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 15:
		var p := Vector2.from_angle(i * 2.4) * HOLLOW * 0.88 * sqrt((i + 1.0) / 16.0)
		if p.y < -0.5:
			continue
		star(b.out, Transform3D(Basis(Vector3.BACK, rng.randf() * 2.0), Vector3(D.x + p.x, D.y + p.y, 0.255)), rng.randf_range(0.035, 0.075), [SHINE_LOW], 0.02)
	# The same on its back, for whoever walks round it.
	for i in 7:
		var p := Vector2.from_angle(i * 2.4 + 0.6) * HOLLOW * 0.8 * sqrt((i + 1.0) / 8.0)
		star(b.out, Transform3D(Basis(Vector3.BACK, i * 0.7), Vector3(D.x + p.x, D.y + p.y, 0.345)), 0.07 + 0.03 * (i % 3), [SHINE_LOW], 0.02)
	for shelf: Array in [[1.90, 1.22], [2.50, 1.30]]:
		var y: float = shelf[0]
		var w: float = shelf[1]
		b.out.add(Painted.bar([Vector3(D.x - w, y, 0.14), Vector3(D.x, y - 0.012, 0.14), Vector3(D.x + w, y, 0.14)], 0.045, 0.24, Vector3.FORWARD, 0.012), Transform3D.IDENTITY, Building.TIMBER_PALE, 0.8)
		for s: float in [-1.0, 1.0]:
			b.out.add(Painted.tube([Vector3(D.x + s * w * 0.66, y - 0.20, 0.25), Vector3(D.x + s * w * 0.66, y - 0.14, 0.12), Vector3(D.x + s * w * 0.66, y - 0.02, 0.06)], 0.018, 5, 2), Transform3D.IDENTITY, Building.GILT)
	# Bottles of lemonade that shine in all colours, and jars.
	var drinks := [Color("ff9aa2"), Color("9be0c0"), Color("ffd36e"), Color("c5a8f0"), Color("9bd0f5")]
	for i in 11:
		var x := D.x - 1.05 + i * 0.21
		var at := Transform3D(Basis.IDENTITY, Vector3(x, 1.925, 0.12))
		if i % 4 == 3:
			b.out.add(Painted.lathe([Vector2(0.075, 0.0), Vector2(0.095, 0.03), Vector2(0.095, 0.20), Vector2(0.07, 0.24)], 9), at, [Color("fff0c8")])
			b.out.add(Painted.lathe([Vector2(0.085, 0.235), Vector2(0.085, 0.275), Vector2(0.0, 0.29)], 9), at, CAP)
			for k in 5:
				b.out.add(Painted.ball(0.035, 6, 4), at * Transform3D(Basis.IDENTITY, Vector3(sin(k * 2.1) * 0.068, 0.05 + k * 0.032, cos(k * 2.1) * -0.068)), [drinks[k]])
			continue
		b.out.add(Painted.lathe([Vector2(0.050, 0.0), Vector2(0.060, 0.02), Vector2(0.060, 0.17), Vector2(0.024, 0.24), Vector2(0.024, 0.29)], 8), at, [drinks[i % 5]])
		b.out.add(Painted.lathe([Vector2(0.031, 0.285), Vector2(0.031, 0.315), Vector2(0.0, 0.32)], 7), at, Building.GILT)
	for i in 4:
		Sweets.lollipop(b.out, Transform3D(Basis.IDENTITY, Vector3(D.x - 0.80 + i * 0.27, 2.52, 0.13)), 0.10 + 0.012 * (i % 2), 0.36, [CAP, Pal.LEAF, Building.GILT, Pal.PLUM][i], Building.CORNER, i % 2 == 0)
	Sweets.cake_stand(b.out, Transform3D(Basis.IDENTITY, Vector3(D.x + 0.62, 2.52, 0.12)), 0.17, 0.16, "cupcake")


func _counter() -> void:
	var y := COUNTER_Y
	var line := [Vector3(-2.02, y, -0.50), Vector3(-1.35, y, -0.76), Vector3(-0.62, y, -0.84), Vector3(0.12, y, -0.78), Vector3(0.72, y, -0.62)]
	b.out.add(Painted.bar(line, 0.055, 0.42, Vector3.FORWARD, 0.018), Transform3D.IDENTITY, Building.TIMBER_PALE, 0.9)
	# A cloth hangs from its edge in scallops, blue with stars; under it boards painted like the evening.
	for k in 9:
		var u := (k + 0.5) / 9.0
		var p := _along(line, u)
		var q := _along(line, u + 0.02)
		var way := (q - p).normalized()
		var at := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), p + Vector3(0.0, -0.02, 0.0) - way.cross(Vector3.UP) * -0.215)
		var tongue := [Vector2(-0.163, 0.0), Vector2(-0.163, -0.10)]
		for i in 7:
			var a := PI + PI * i / 6.0
			tongue.append(Vector2(cos(a) * 0.163, -0.10 + sin(a) * 0.095))
		tongue.append(Vector2(0.163, 0.0))
		b.out.add(Painted.plate(tongue, 0.018, 0.005), at, NIGHT_BOARD if k % 2 == 0 else CAP)
		star(b.out, at * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.10, -0.012)), 0.05, [SHINE_LOW], 0.012)
	for k in 12:
		var p := _along(line, (k + 0.5) / 12.0)
		b.out.add(Painted.block(Vector3(0.222, y + 0.30, 0.05), 0.014), Transform3D(Basis(Vector3.UP, 0.32 * (0.5 - (k + 0.5) / 12.0) * 2.0), Vector3(p.x * 0.96, (y - 0.36) * 0.5, p.z + 0.13)), Painted.tone(NIGHT_BOARD, 0.05 * ((k * 5) % 4 - 1.5)), 0.8)
	b.solid(Transform3D(Basis.IDENTITY, Vector3(-0.62, y * 0.5, -0.55)), Vector3(2.6, y + 0.1, 0.72))
	b.sign_board(Transform3D(Basis.IDENTITY, Vector3(-0.62, 0.40, -0.80)), "YÖKIOSKI", 0.20, Building.CORNER, [Color("4a5a8c"), Color("333f69")], Building.GILT)
	# On it: lollipops, cocoa, and star biscuits under glass.
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	Sweets.lollipop_stand(b.out, Transform3D(Basis.IDENTITY, Vector3(-1.62, y + 0.025, -0.58)), 0.46, dice)
	Sweets.cake_stand(b.out, Transform3D(Basis.IDENTITY, Vector3(0.22, y + 0.025, -0.66)), 0.19, 0.16, "donut")
	Sweets.till(b.out, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.08 - 1.10, y + 0.025, -0.62)), 0.30, CAP)
	# A lantern hangs from the horn over the counter.
	b.out.add(Painted.tube([Vector3(-1.52, 3.02, -0.05), Vector3(-1.52, 2.55, -0.12)], 0.007, 4, 1), Transform3D.IDENTITY, Building.IRON)


static func _along(line: Array, t: float) -> Vector3:
	var u := clampf(t, 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(u), line.size() - 2)
	return (line[i] as Vector3).lerp(line[i + 1], u - i)


## The clouds it has sat down on.
func _clouds() -> void:
	for puff: Array in [[1.75, 0.22, -0.18, 0.52], [1.18, 0.16, -0.46, 0.42], [2.18, 0.10, 0.10, 0.36], [1.35, 0.20, 0.38, 0.50], [0.55, 0.12, 0.46, 0.44], [-0.45, 0.16, 0.44, 0.46], [-1.35, 0.22, 0.30, 0.52],
			[-1.98, 0.16, 0.02, 0.42], [-2.36, 0.05, -0.12, 0.30], [0.86, 0.04, -0.72, 0.28], [2.42, 0.02, -0.26, 0.26], [-2.12, 0.04, -0.46, 0.27], [1.52, 0.04, -0.70, 0.27]]:
		var r: float = puff[3]
		b.out.add(Painted.ball(r, 13, 8), Transform3D(Basis.from_scale(Vector3(1.12, 0.86, 0.92)), Vector3(puff[0], puff[1], puff[2])), CLOUD if r > 0.4 else CLOUD_LOW)
	b.solid(Transform3D(Basis.IDENTITY, Vector3(1.55, 0.25, -0.05)), Vector3(1.7, 0.7, 1.3))
	b.solid(Transform3D(Basis.IDENTITY, Vector3(-1.75, 0.25, 0.05)), Vector3(1.1, 0.7, 1.0))
