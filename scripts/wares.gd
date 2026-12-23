extends RefCounted
## Things that stand on shelves, counters and verandas: jars, tins, baskets, sacks, barrels ...
## Each is painted straight into a mesh of many colours (painted.gd), so a whole shop full of
## them is one draw. `to` is the Painted it goes into, and `at` a Transform3D: the thing stands
## on its origin, its front toward -Z. Nothing here can be taken or moved.
##
##     Wares.jar(to, Transform3D(Basis(), Vector3(0.2, 1.1, 0.0)), 0.1, 0.24, Wares.CANDY[0], dice)

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")

const STRAW := [Color("dcb86f"), Color("ad8547")]
const STRAW_DARK := [Color("c79a55"), Color("93693a")]
const LINEN := [Color("ead9b2"), Color("c2ab80")]
const JUTE := [Color("d3b07c"), Color("a37f52")]
const TIN := [Color("c9cfc2"), Color("8f9a94")]
const COPPER := [Color("dc8a55"), Color("a45a3b")]
const GLASS := [Color("cfe9dc"), Color("9dc4ba")]
const APPLE := [[Color("da2c38"), Color("a31f33")], [Color("e8553d"), Color("b5383a")], [Color("e9c04a"), Color("bd8f34")]]
const BREAD := [Color("dca25a"), Color("a9703d")]
const PAPER := [Color("f7ecca"), Color("d3c093")]
## Colours of sweets, tins, books and wool: all warm and soft.
const GAY := [[Color("da2c38"), Color("a31f33")], [Color("f2c94c"), Color("c99a2e")], [Color("4f9d7c"), Color("2f7560")], [Color("6f93b0"), Color("4a6c88")], [Color("ee8a8a"), Color("c9606a")], [Color("b98cc4"), Color("8a6399")], [Color("ea9550"), Color("c06a3a")], [Color("fffbe2"), Color("e6dcb4")]]
const CANDY := [[Color("f27a86"), Color("c9536a")], [Color("f7d560"), Color("d0a03a")], [Color("8fd3a5"), Color("5ba381")], [Color("8fc0dc"), Color("5f93b8")], [Color("d9a3dd"), Color("a974b4")], [Color("fffbe2"), Color("e6dcb4")], [Color("ee9a4e"), Color("c46d38")]]


static func _at(at: Transform3D, x: float, y: float, z := 0.0, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	var it := Transform3D(at.basis, at * Vector3(x, y, z))
	if turn != Vector3.ZERO:
		it.basis = it.basis * Basis.from_euler(turn * (PI / 180.0))
	if size != Vector3.ONE:
		it.basis = it.basis.scaled_local(size)
	return it


static func _any(list: Array, dice: RandomNumberGenerator) -> Array:
	return list[dice.randi() % list.size()]


# ------------------------------------------------------------ on a shelf

## A glass jar full of round sweets, with a lid.
static func jar(to: Painted, at: Transform3D, r: float, h: float, colors: Array, dice: RandomNumberGenerator, lid := Pal.RED, mixed := false) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.86, 0.0), Vector2(r, h * 0.08), Vector2(r * 1.02, h * 0.55), Vector2(r * 0.9, h * 0.78), Vector2(r * 0.72, h * 0.86)], 9), at, Painted.mixed(colors, GLASS, 0.32))
	# Those that lie against the glass, on the side that is seen.
	var many := 8
	for i in many:
		var a := (i * 0.618 + dice.randf() * 0.08) * TAU
		var y := h * (0.12 + 0.55 * fposmod(i * 0.382, 1.0))
		if cos(a) > -0.25:
			a += PI
		to.add(Painted.cap(1.0, 6, 2, 100.0), _at(at, sin(a) * r * 0.9, y, cos(a) * r * 0.9, Vector3(90.0, rad_to_deg(a), 0.0), Vector3.ONE * r * 0.27), _any(CANDY, dice) if mixed else Painted.tone(colors, dice.randf_range(-0.04, 0.12)))
	# The light on the glass.
	to.add(Painted.relief([Vector2(-0.12, 0.2) * h, Vector2(-0.04, 0.2) * h, Vector2(-0.03, 0.62) * h, Vector2(-0.11, 0.62) * h], 0.004, 0.002), _at(at, r * 0.45, 0.0, -r * 1.02, Vector3(0.0, -24.0, 0.0)), Pal.WHITE)
	to.add(Painted.lathe([Vector2(r * 0.84, h * 0.84), Vector2(r * 0.84, h * 0.96), Vector2(r * 0.45, h * 1.02), Vector2(r * 0.16, h * 1.03), Vector2(r * 0.19, h * 1.1), Vector2(0.0, h * 1.14)], 9), at, lid)


## A tin with a coloured band and a picture on it ("heart", "paw", "fish", "star", "moon", "").
static func tin(to: Painted, at: Transform3D, r: float, h: float, colors: Array, picture := "paw", band := PAPER) -> void:
	# Its band lies so close on it that both must be exactly round.
	var was: float = to.rough
	to.rough = 0.0
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.0), Vector2(r, h * 0.86), Vector2(r * 1.05, h * 0.86), Vector2(r * 1.05, h * 0.97), Vector2(r * 0.94, h), Vector2(r * 0.9, h), Vector2(0.0, h * 0.99)], 11), at, colors)
	to.add(Painted.lathe([Vector2(r * 1.015, h * 0.2), Vector2(r * 1.015, h * 0.68)], 11), at, band)
	if picture != "":
		to.add(Painted.relief(Parts.picture(picture, h * 0.32), 0.004, 0.001), _at(at, 0.0, h * 0.44, -r * 1.03), colors)
	to.rough = was


## A box with a lid, and a ribbon round it if `ribbon` has colours.
static func box(to: Painted, at: Transform3D, size: Vector3, colors: Array, ribbon: Array = []) -> void:
	to.add(Painted.block(Vector3(size.x, size.y * 0.8, size.z), 0.008), _at(at, 0.0, size.y * 0.4), colors)
	to.add(Painted.block(Vector3(size.x * 1.05, size.y * 0.24, size.z * 1.05), 0.01), _at(at, 0.0, size.y * 0.88), Painted.tone(colors, 0.08))
	if ribbon.size() > 0:
		to.add(Painted.block(Vector3(size.x * 0.16, size.y * 1.02, size.z * 1.07), 0.004), _at(at, 0.0, size.y * 0.505), ribbon)
		for s: float in [-1.0, 1.0]:
			to.add(Painted.ball(0.5, 7, 4), _at(at, s * size.x * 0.14, size.y * 1.05, 0.0, Vector3(0.0, 0.0, s * 24.0), Vector3(size.x * 0.28, size.x * 0.1, size.x * 0.16)), ribbon)


## A few books side by side, one of them leaning. Gives back how much of the shelf they took.
static func books(to: Painted, at: Transform3D, count: int, high: float, dice: RandomNumberGenerator) -> float:
	var x := 0.0
	for i in count:
		var thick := dice.randf_range(0.035, 0.06)
		var tall := high * dice.randf_range(0.78, 1.0)
		var colors := _any(GAY, dice)
		var lean := -13.0 if i == count - 1 else 0.0
		var spot := _at(at, x + thick * 0.5 + (0.03 if lean != 0.0 else 0.0), tall * 0.5, 0.0, Vector3(0.0, 0.0, -lean))
		to.add(Painted.block(Vector3(thick, tall, high * 0.72), 0.007), spot, colors)
		to.add(Parts.slat_shape(), _at(spot, 0.0, tall * 0.24, high * 0.36, Vector3(0.0, 180.0, 0.0), Vector3(thick * 1.02, tall * 0.07, 0.004)), Parts.GILT)
		x += thick + 0.003
	return x + 0.06


static func bottle(to: Painted, at: Transform3D, h: float, colors: Array, cork := BREAD) -> void:
	var r := h * 0.17
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, h * 0.02), Vector2(r, h * 0.5), Vector2(r * 0.8, h * 0.62), Vector2(r * 0.36, h * 0.72), Vector2(r * 0.33, h * 0.9), Vector2(r * 0.42, h * 0.91), Vector2(r * 0.4, h * 0.95), Vector2(0.0, h * 0.95)], 9), at, colors)
	to.add(Painted.lathe([Vector2(r * 1.03, h * 0.14), Vector2(r * 1.03, h * 0.42)], 9), at, PAPER)
	to.add(Painted.drum(r * 0.28, r * 0.34, h * 0.09, 7), _at(at, 0.0, h * 0.93), cork)


## Woollen blankets folded and stacked.
static func blankets(to: Painted, at: Transform3D, wide: float, count: int, dice: RandomNumberGenerator, first := 0) -> void:
	var y := 0.0
	for i in count:
		var h := dice.randf_range(0.07, 0.095)
		var colors: Array = GAY[(first + i * 3) % GAY.size()]
		var spot := _at(at, dice.randf_range(-0.01, 0.01), y + h * 0.5, dice.randf_range(-0.01, 0.01), Vector3(0.0, dice.randf_range(-3.0, 3.0), 0.0))
		to.add(Painted.block(Vector3(wide, h, wide * 0.72), h * 0.36), spot, colors)
		for x: float in [-0.32, 0.32]:
			if i == count - 1:
				to.add(Painted.block(Vector3(wide * 0.07, h * 1.02, wide * 0.74), h * 0.3), _at(spot, wide * x, 0.0), Pal.CREAM)
			else:
				to.add(Parts.slat_shape(), _at(spot, wide * x, -h * 0.36, -wide * 0.355, Vector3.ZERO, Vector3(wide * 0.07, h * 0.72, 0.008)), Pal.CREAM)
		y += h * 0.97


static func plates(to: Painted, at: Transform3D, r: float, count: int, colors: Array) -> void:
	for i in count:
		var profile := [Vector2(r * 0.55, 0.0), Vector2(r, r * 0.22), Vector2(r * 0.97, r * 0.27), Vector2(r * 0.8, r * 0.17)]
		if i == count - 1:
			profile = [Vector2(r * 0.55, 0.0), Vector2(r, r * 0.22), Vector2(r * 0.97, r * 0.27), Vector2(r * 0.5, r * 0.08), Vector2(0.0, r * 0.07)]
		to.add(Painted.lathe(profile, 11), _at(at, 0.0, i * r * 0.15), colors if i % 2 == 0 else Painted.tone(colors, 0.1))


static func mug(to: Painted, at: Transform3D, h: float, colors: Array, turn := 60.0) -> void:
	var r := h * 0.42
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.9, 0.0), Vector2(r, h * 0.12), Vector2(r, h), Vector2(r * 0.86, h), Vector2(r * 0.84, h * 0.8), Vector2(0.0, h * 0.78)], 10), at, colors)
	to.add(Painted.tube([Vector3(r * 0.95, h * 0.78, 0), Vector3(r * 1.5, h * 0.72, 0), Vector3(r * 1.5, h * 0.32, 0), Vector3(r * 0.95, h * 0.24, 0)], h * 0.075, 5, 2), _at(at, 0, 0, 0, Vector3(0, turn, 0)), colors)


static func teapot(to: Painted, at: Transform3D, r: float, colors: Array, turn := 35.0) -> void:
	var spot := _at(at, 0, 0, 0, Vector3(0, turn, 0))
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.6, 0.0), Vector2(r * 0.95, r * 0.4), Vector2(r, r * 0.8), Vector2(r * 0.8, r * 1.25), Vector2(r * 0.42, r * 1.45), Vector2(r * 0.42, r * 1.5), Vector2(r * 0.2, r * 1.62), Vector2(r * 0.08, r * 1.64), Vector2(r * 0.14, r * 1.76), Vector2(0.0, r * 1.86)], 12), spot, colors)
	to.add(Painted.tube([Vector3(r * 0.8, r * 0.6, 0), Vector3(r * 1.25, r * 0.8, 0), Vector3(r * 1.4, r * 1.25, 0), Vector3(r * 1.62, r * 1.42, 0)], [r * 0.24, r * 0.17, r * 0.12, r * 0.11], 7, 2), spot, colors)
	to.add(Painted.tube([Vector3(-r * 0.75, r * 1.2, 0), Vector3(-r * 1.4, r * 1.15, 0), Vector3(-r * 1.38, r * 0.6, 0), Vector3(-r * 0.88, r * 0.45, 0)], r * 0.09, 6, 2), spot, colors)


## A cat's clock: a round face with two ears. It has a pendulum of its own (Building.turning) if one likes.
static func cat_clock(to: Painted, at: Transform3D, r: float, colors := Pal.DARK) -> void:
	to.add(Painted.plate(Painted.round_edge(r, 20), r * 0.36, r * 0.1), at, colors)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.plate([Vector2(s * 0.92, 0.5) * r, Vector2(s * 0.9, 1.35) * r, Vector2(s * 0.62, 1.2) * r, Vector2(s * 0.28, 0.9) * r], r * 0.3, r * 0.06), at, colors)
		to.add(Painted.relief([Vector2(s * 0.82, 0.68) * r, Vector2(s * 0.82, 1.12) * r, Vector2(s * 0.45, 0.88) * r], 0.008, 0.003), _at(at, 0, 0, -r * 0.15), Pal.ROSE)
	to.add(Painted.relief(Painted.round_edge(r * 0.8, 18), 0.012, 0.004), _at(at, 0, 0, -r * 0.18), PAPER)
	for i in 12:
		var a := i * TAU / 12.0
		var big := i % 3 == 0
		to.add(Painted.relief(Painted.round_edge(r * (0.07 if big else 0.04), 6), 0.006, 0.002), _at(at, sin(a) * r * 0.64, cos(a) * r * 0.64, -r * 0.18 - 0.012), Pal.RED if big else colors)
	for hand: Array in [[-50.0, 0.42, 0.09], [62.0, 0.58, 0.06]]:
		to.add(Painted.relief([Vector2(-hand[2] * r, -0.1 * r), Vector2(hand[2] * r, -0.1 * r), Vector2(hand[2] * 0.4 * r, hand[1] * r), Vector2(-hand[2] * 0.4 * r, hand[1] * r)], 0.01, 0.003), _at(at, 0, 0, -r * 0.18 - 0.014, Vector3(0, 0, hand[0])), colors)
	to.add(Painted.ball(r * 0.1, 7, 4), _at(at, 0, 0, -r * 0.18 - 0.026), Pal.RED)


static func globe(to: Painted, at: Transform3D, r: float) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.75, 0.0), Vector2(r * 0.7, r * 0.12), Vector2(r * 0.14, r * 0.24), Vector2(r * 0.12, r * 0.5)], 10), at, Parts.TIMBER)
	var mid := _at(at, 0.0, r * 1.55, 0.0, Vector3(0, 30, 22))
	to.add(Painted.ball(r, 12, 7), mid, [Color("7fb9b4"), Color("4f8d93")])
	for blot: Array in [[20.0, 15.0, 0.62], [75.0, -20.0, 0.5], [-60.0, 25.0, 0.7], [160.0, 5.0, 0.8], [-20.0, -40.0, 0.4], [110.0, 40.0, 0.4]]:
		var way := Basis.from_euler(Vector3(deg_to_rad(blot[1]), deg_to_rad(blot[0]), 0.0))
		to.add(Painted.cap(0.5, 8, 2, 90.0), mid * Transform3D((way * Basis(Vector3.RIGHT, -PI * 0.5)).scaled_local(Vector3(r * float(blot[2]) * 1.3, r * 0.24, r * float(blot[2]))), way * Vector3(0, 0, -r * 0.93)), Pal.GRASS)
	to.add(Painted.tube([mid * Vector3(0, r * 1.15, 0), mid * Vector3(r * 0.85, r * 0.78, 0), mid * Vector3(r * 1.16, 0, 0), mid * Vector3(r * 0.85, -r * 0.78, 0), mid * Vector3(0, -r * 1.15, 0)], r * 0.06, 5, 2), Transform3D.IDENTITY, Parts.GILT)


static func ball_of_wool(to: Painted, at: Transform3D, r: float, colors: Array, dice: RandomNumberGenerator) -> void:
	to.add(Painted.ball(r * 0.95, 9, 5), _at(at, 0, r * 0.92), Painted.tone(colors, -0.06))
	for k in 4:
		var ring := []
		for i in 9:
			var a := i * TAU / 8.0
			ring.append(Vector3(cos(a), sin(a), 0.0) * r * 0.93)
		to.add(Painted.tube(ring, r * 0.13, 3, 1), _at(at, 0, r * 0.92, 0, Vector3(dice.randf() * 180.0, dice.randf() * 180.0, 0)), Painted.tone(colors, dice.randf_range(-0.03, 0.12)))


# ------------------------------------------------------------ on the floor and the veranda

## A barrel of staves with hoops. `fill`: "" for a lid, or "apples", "water", "fish".
static func barrel(to: Painted, at: Transform3D, r := 0.3, h := 0.72, colors := Parts.TIMBER_PALE, fill := "", dice: RandomNumberGenerator = null) -> void:
	var staves := 13
	var tones := Painted.tones(colors, 0.09)
	var profile := [Vector2(0.86, 0.0), Vector2(0.97, 0.25), Vector2(1.0, 0.5), Vector2(0.97, 0.75), Vector2(0.86, 1.0)]
	for i in staves:
		var rows := []
		for p: Vector2 in profile:
			var row := []
			for k in 2:
				var a := -(i + k * 0.96) * TAU / staves
				row.append(Vector3(sin(a) * p.x * r, p.y * h, cos(a) * p.x * r))
			rows.append(row)
		to.add(Painted.sheet(rows, false, true), at, tones[(i * 5 + i / 3) % 4])
	to.add(Painted.lathe([Vector2(r * 0.95, 0.02 * h), Vector2(r * 0.98, 0.5 * h), Vector2(r * 0.84, 0.98 * h)], staves), at, Painted.tone(colors, -0.35))
	for y: float in [0.13, 0.36, 0.7, 0.92]:
		var rr := r * (0.86 + 0.14 * sin(y * PI)) + 0.008
		to.add(Painted.lathe([Vector2(rr + 0.003, h * (y - 0.032)), Vector2(rr + 0.003, h * (y + 0.032))], staves), at, Parts.IRON)
	var rim := r * 0.86
	to.add(Painted.lathe([Vector2(rim, h), Vector2(rim * 0.88, h), Vector2(rim * 0.88, h), Vector2(rim * 0.88, h * 0.9)], staves), at, tones[2])
	match fill:
		"water":
			to.add(Painted.lathe([Vector2(rim * 0.9, h * 0.93), Vector2(0.0, h * 0.93)], staves), at, [Color("8fd0c8"), Color("5aa3a3")])
		"apples":
			heap(to, _at(at, 0, h * 0.94), rim * 0.86, 0.075, APPLE, dice)
		_:
			to.add(Painted.lathe([Vector2(rim * 0.9, h * 0.95), Vector2(0.0, h * 0.95)], staves), at, tones[0])
			to.add(Painted.block(Vector3(rim * 1.6, 0.02, 0.07), 0.006), _at(at, 0, h * 0.955), tones[1])


## A heap of round things that fills a barrel, a basket or a crate.
static func heap(to: Painted, at: Transform3D, r: float, size: float, kinds: Array, dice: RandomNumberGenerator, square := false) -> void:
	to.add(Painted.cap(0.5, 9, 2, 90.0), _at(at, 0, -0.01, 0, Vector3.ZERO, Vector3(r * 1.9, r * 0.75, r * 1.9)), Painted.tone(kinds[0], -0.25))
	var many := clampi(roundi(r * r / (size * size) * 1.5), 5, 16)
	for i in many:
		var d := sqrt((i + 0.4) / many) * (r - size * 0.8)
		var a := i * 2.399
		var x := cos(a) * d
		var z := sin(a) * d
		if square:
			x *= 1.15
			z *= 1.15
		var y := r * 0.3 * (1.0 - d * d / (r * r)) + size * 0.25
		var one: Array = kinds[(i * 7 + i / 3) % kinds.size()]
		to.add(Painted.cap(size, 8, 3, 128.0) if size > 0.045 else Painted.cap(size, 6, 2), _at(at, x, y, z, Vector3(dice.randf() * 24.0 - 12.0, dice.randf() * 90.0, dice.randf() * 24.0 - 12.0), Vector3(1.0, 0.92, 1.0)), Painted.tone(one, dice.randf_range(-0.05, 0.07)))


## A box of slats, open at its top, `size` metres wide, high and deep.
static func crate(to: Painted, at: Transform3D, size: Vector3, colors := Parts.TIMBER_PALE, fill: Array = [], ball_size := 0.07, dice: RandomNumberGenerator = null) -> void:
	var tones := Painted.tones(colors, 0.08)
	var rows := maxi(2, roundi(size.y / 0.13))
	var h := size.y / rows
	for k in 4:
		var face := at * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var w := size.x if k % 2 == 0 else size.z
		var d := size.z if k % 2 == 0 else size.x
		for j in rows:
			if fill.size() > 0:
				to.add(Parts.slat_shape(), _at(face, 0.0, (j + 0.08) * h, -d * 0.5 + 0.011, Vector3.ZERO, Vector3(w + 0.01, h * 0.84, 0.022)), tones[(j + k * 2) % 4], 0.6)
			else:
				to.add(Painted._box(Vector3(w + 0.01, h * 0.84, 0.022)), _at(face, 0.0, (j + 0.5) * h, -d * 0.5), tones[(j + k * 2) % 4], 0.6)
		for s: float in [-1.0, 1.0]:
			to.add(Parts.slat_shape(), _at(face, s * (w * 0.5 - 0.03), 0.0, -d * 0.5 - 0.009, Vector3.ZERO, Vector3(0.055, size.y * 1.01, 0.022)), tones[(k + 1) % 4])
	to.add(Painted.block(Vector3(size.x * 0.96, 0.02, size.z * 0.96), 0.004), _at(at, 0.0, size.y * (0.55 if fill.size() > 0 else 0.1)), Painted.tone(colors, -0.4))
	if fill.size() > 0:
		heap(to, _at(at, 0, size.y * 0.8, 0, Vector3.ZERO, Vector3(size.x / size.z if size.x > size.z else 1.0, 1.0, 1.0 if size.x > size.z else size.z / size.x)), minf(size.x, size.z) * 0.47, ball_size, fill, dice, true)


## A basket of plaited straw. `fill`: colours of round things in it, or none.
static func basket(to: Painted, at: Transform3D, r := 0.2, h := 0.2, colors := STRAW, fill: Array = [], ball_size := 0.05, dice: RandomNumberGenerator = null, handle := true) -> void:
	var rows := 5
	for j in rows:
		var y := h * j / rows
		var a := r * (0.76 + 0.24 * float(j) / rows)
		var b := r * (0.76 + 0.24 * float(j + 1) / rows)
		to.add(Painted.lathe([Vector2(a * 0.99, y), Vector2((a + b) * 0.535, y + h * 0.5 / rows), Vector2(b * 0.99, y + h / rows)], 12), _at(at, 0, 0, 0, Vector3(0, j * 14.0, 0)), colors if j % 2 == 0 else STRAW_DARK)
	var ring := []
	for i in 13:
		var a := i * TAU / 12.0
		ring.append(Vector3(cos(a) * r * 1.03, h * (1.0 + 0.02 * sin(a * 3.0)), sin(a) * r * 1.03))
	to.add(Painted.tube(ring, r * 0.085, 4, 1), at, Painted.tone(colors, 0.06))
	to.add(Painted.lathe([Vector2(r * 0.98, h * 0.6), Vector2(0.0, h * 0.6)], 12), at, Painted.tone(STRAW_DARK, -0.25))
	if handle:
		var arch := []
		for i in 7:
			var a := i * PI / 6.0
			arch.append(Vector3(cos(a) * r, h + sin(a) * r * 1.15, 0.0))
		to.add(Painted.tube(arch, r * 0.065, 5, 1), at, colors)
	if fill.size() > 0:
		heap(to, _at(at, 0, h * 0.86), r * 0.92, ball_size, fill, dice)


## A sack that stands open: `fill` colours of what is in it. Shut and tied if there is none.
static func sack(to: Painted, at: Transform3D, r := 0.24, h := 0.5, colors := JUTE, fill: Array = [], ball_size := 0.035, dice: RandomNumberGenerator = null, picture := "") -> void:
	if fill.size() > 0:
		to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.88, 0.0), Vector2(r * 1.05, h * 0.16), Vector2(r * 1.0, h * 0.5), Vector2(r * 0.88, h * 0.8), Vector2(r * 1.03, h * 0.82), Vector2(r * 1.1, h * 0.9), Vector2(r * 1.02, h), Vector2(r * 0.86, h * 0.98), Vector2(r * 0.82, h * 0.86)], 11), at, colors)
		heap(to, _at(at, 0, h * 0.87), r * 0.84, ball_size, fill, dice)
	else:
		to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.9, 0.0), Vector2(r * 1.08, h * 0.18), Vector2(r * 1.02, h * 0.5), Vector2(r * 0.6, h * 0.74), Vector2(r * 0.2, h * 0.82), Vector2(r * 0.3, h * 0.92), Vector2(r * 0.42, h), Vector2(0.0, h * 0.97)], 11), at, colors)
		to.add(Painted.lathe([Vector2(r * 0.22, h * 0.79), Vector2(r * 0.29, h * 0.82), Vector2(r * 0.22, h * 0.86)], 9), at, Pal.RED)
	if picture != "":
		to.add(Painted.relief(Parts.picture(picture, h * 0.3), 0.012, 0.004), _at(at, 0.0, h * 0.42, -r * 1.02, Vector3(-3.0, 0, 0)), Painted.tone(colors, -0.35))


static func bucket(to: Painted, at: Transform3D, r := 0.15, h := 0.24, colors := TIN, water := false) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.74, 0.0), Vector2(r * 0.8, h * 0.3), Vector2(r * 0.86, h * 0.34), Vector2(r * 0.95, h * 0.94), Vector2(r * 1.04, h * 0.96), Vector2(r * 1.04, h), Vector2(r * 0.92, h), Vector2(r * 0.78, h * 0.3), Vector2(0.0, h * 0.28)], 13), at, colors)
	if water:
		to.add(Painted.lathe([Vector2(r * 0.9, h * 0.82), Vector2(0.0, h * 0.82)], 13), at, [Color("8fd0c8"), Color("5aa3a3")])
	to.add(Painted.tube([Vector3(r, h * 0.93, 0), Vector3(r * 0.85, h * 0.7, -r * 0.8), Vector3(0, h * 0.58, -r * 1.12), Vector3(-r * 0.85, h * 0.7, -r * 0.8), Vector3(-r, h * 0.93, 0)], r * 0.035, 4, 2), at, Parts.IRON)


static func milk_can(to: Painted, at: Transform3D, r := 0.16, h := 0.5, colors := TIN) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.0), Vector2(r, h * 0.55), Vector2(r * 0.94, h * 0.62), Vector2(r * 0.6, h * 0.78), Vector2(r * 0.58, h * 0.86), Vector2(r * 0.74, h * 0.88), Vector2(r * 0.74, h * 0.94), Vector2(r * 0.3, h * 0.97), Vector2(r * 0.12, h * 0.97), Vector2(r * 0.16, h * 1.02), Vector2(0.0, h * 1.04)], 13), at, colors)
	for y: float in [0.06, 0.5]:
		to.add(Painted.lathe([Vector2(r * 1.0, h * (y - 0.02)), Vector2(r * 1.04, h * y), Vector2(r * 1.0, h * (y + 0.02))], 13), at, Painted.tone(colors, 0.1))
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(s * r * 0.75, h * 0.72, 0), Vector3(s * r * 1.15, h * 0.76, 0), Vector3(s * r * 1.12, h * 0.6, 0), Vector3(s * r * 0.95, h * 0.56, 0)], r * 0.07, 5, 2), at, colors)


static func watering_can(to: Painted, at: Transform3D, r := 0.13, colors := [Color("6fa58c"), Color("46796a")], turn := 25.0) -> void:
	var spot := _at(at, 0, 0, 0, Vector3(0, turn, 0))
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.0), Vector2(r * 0.92, r * 1.7), Vector2(r * 0.6, r * 1.95), Vector2(r * 0.5, r * 1.95), Vector2(r * 0.5, r * 1.7)], 12), spot, colors)
	to.add(Painted.tube([Vector3(r * 0.85, r * 0.5, 0), Vector3(r * 1.6, r * 1.1, 0), Vector3(r * 2.3, r * 2.05, 0)], [r * 0.2, r * 0.13, r * 0.11], 6, 2), spot, colors)
	to.add(Painted.lathe([Vector2(r * 0.1, 0.0), Vector2(r * 0.34, r * 0.3), Vector2(r * 0.3, r * 0.36), Vector2(0.0, r * 0.4)], 9), spot * Transform3D(Basis(Vector3.BACK, -0.7), Vector3(r * 2.25, r * 2.0, 0)), Parts.GILT)
	to.add(Painted.tube([Vector3(r * 0.3, r * 1.95, 0), Vector3(0, r * 2.6, 0), Vector3(-r * 0.9, r * 2.3, 0), Vector3(-r * 1.25, r * 1.2, 0), Vector3(-r * 0.95, r * 0.5, 0)], r * 0.08, 5, 2), spot, colors)


## A broom that stands on its bristles, 1.25 metres high. (Turn `at` to lean it against something.)
static func broom(to: Painted, at: Transform3D, colors := STRAW, pole := Parts.TIMBER_PALE, ribbon := Pal.RED) -> void:
	to.add(Painted.tube([Vector3(0, 0.3, 0), Vector3(0.01, 0.7, 0), Vector3(0, 1.25, 0)], [0.017, 0.016, 0.014], 6, 1), at, pole)
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.115, 0.0), Vector2(0.12, 0.02), Vector2(0.095, 0.18), Vector2(0.05, 0.3), Vector2(0.035, 0.4), Vector2(0.0, 0.42)], 10), _at(at, 0, 0, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.62)), colors)
	for i in 7:
		var x := (i - 3) * 0.03
		to.add(Painted.tube([Vector3(x * 0.3, 0.34, -0.03), Vector3(x * 0.85, 0.14, -0.064), Vector3(x * 1.05, -0.012, -0.07)], 0.007, 4, 1), at, STRAW_DARK)
	for y: float in [0.24, 0.31]:
		to.add(Painted.lathe([Vector2(0.06, -0.012), Vector2(0.072, 0.0), Vector2(0.06, 0.012)], 9), _at(at, 0, y, 0, Vector3.ZERO, Vector3(1.0 if y < 0.3 else 0.78, 1.0, 0.72)), ribbon)


## A plant in a pot: "leafy", "tall" (long leaves), "flowers", "tree" (a round little tree) or "cactus".
static func plant(to: Painted, at: Transform3D, h: float, what: String, pot: Array, dice: RandomNumberGenerator) -> void:
	var r := h * (0.17 if what == "tree" else 0.22)
	var pot_h := r * 1.5
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.66, 0.0), Vector2(r * 0.72, pot_h * 0.1), Vector2(r * 0.94, pot_h * 0.76), Vector2(r * 1.08, pot_h * 0.78), Vector2(r * 1.1, pot_h * 0.98), Vector2(r * 0.96, pot_h), Vector2(r * 0.9, pot_h * 0.9), Vector2(0.0, pot_h * 0.88)], 12), at, pot)
	to.add(Painted.lathe([Vector2(r * 0.9, pot_h * 0.9), Vector2(0.0, pot_h * 0.94)], 10), at, Parts.EARTH)
	var leaf := Parts.leaf_shape()
	match what:
		"tall":
			for i in 11:
				var a := i * 2.399
				var lean := 14.0 + 34.0 * fposmod(i * 0.382, 1.0)
				to.add(leaf, _at(at, sin(a) * r * 0.3, pot_h * 0.85, cos(a) * r * 0.3, Vector3(-lean, rad_to_deg(a) + 180.0, 0.0), Vector3(h * 0.34, h * dice.randf_range(0.62, 0.8), h * 0.5)), _any([Pal.LEAF, Pal.PINE, Pal.GRASS], dice))
		"tree":
			to.add(Painted.tube([Vector3(0, pot_h * 0.85, 0), Vector3(r * 0.1, h * 0.45, 0), Vector3(0, h * 0.66, 0)], r * 0.12, 6, 2), at, Parts.TIMBER)
			to.add(Painted.ball(h * 0.24, 10, 7), _at(at, 0, h * 0.76), Pal.LEAF)
			for i in 26:
				var n := Vector3(sin(i * 2.399) * sqrt(1.0 - pow(1.0 - 2.0 * (i + 0.5) / 26.0, 2.0)), 1.0 - 2.0 * (i + 0.5) / 26.0, cos(i * 2.399) * sqrt(1.0 - pow(1.0 - 2.0 * (i + 0.5) / 26.0, 2.0)))
				to.add(leaf, at * Transform3D(Basis.looking_at(n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).rotated(n, dice.randf() * TAU).scaled_local(Vector3.ONE * h * 0.15), Vector3(0, h * 0.76, 0) + n * h * 0.22), _any([Pal.LEAF, Pal.GRASS, Pal.CLOVER], dice))
		"cactus":
			to.add(Painted.lathe([Vector2(r * 0.4, pot_h * 0.85), Vector2(r * 0.55, h * 0.55), Vector2(r * 0.52, h * 0.85), Vector2(r * 0.3, h * 0.96), Vector2(0.0, h)], 9), at, Pal.LEAF)
			for s: float in [-1.0, 1.0]:
				to.add(Painted.tube([Vector3(0, h * 0.55, 0), Vector3(s * r * 1.0, h * 0.57, 0), Vector3(s * r * 1.05, h * (0.75 if s > 0.0 else 0.68), 0)], r * 0.25, 7, 2), at, Pal.LEAF)
			_blossom(to, _at(at, 0, h * 0.99), r * 0.5, Pal.ROSE)
		_:
			for i in 14:
				var a := i * 2.399
				var lean := 20.0 + 62.0 * fposmod(i * 0.618, 1.0)
				to.add(leaf, _at(at, sin(a) * r * 0.25, pot_h * 0.85, cos(a) * r * 0.25, Vector3(-lean, rad_to_deg(a) + 180.0, 0.0), Vector3(h * 0.42, h * dice.randf_range(0.42, 0.6), h * 0.45)), _any([Pal.LEAF, Pal.GRASS, Pal.CLOVER], dice))
			if what == "flowers":
				var kind := _any(Parts.FLOWERS, dice)
				for i in 6:
					var a := i * 2.399 + 0.6
					var d := h * 0.2 * sqrt((i + 0.3) / 6.0)
					_blossom(to, _at(at, sin(a) * d, h * dice.randf_range(0.72, 0.95), cos(a) * d, Vector3(-28.0 * cos(a), 0, 28.0 * -sin(a))), h * 0.1, kind)


static func _blossom(to: Painted, at: Transform3D, size: float, colors: Array) -> void:
	var it := Transform3D(at.basis.scaled_local(Vector3.ONE * size), at.origin)
	to.add(Parts.blossom_shape(), it, colors)
	to.add(Painted.lathe([Vector2(0.36, 0.02), Vector2(0.26, 0.2), Vector2(0.0, 0.27)], 6), it, Parts.GILT)


## A rolled up rug that stands on its end (lay it down by turning `at`).
static func rug_roll(to: Painted, at: Transform3D, long: float, r: float, colors: Array, stripe := Pal.CREAM) -> void:
	to.add(Painted.lathe([Vector2(r * 0.9, 0.0), Vector2(r, 0.01), Vector2(r, long - 0.01), Vector2(r * 0.9, long)], 11), at, colors)
	for y: float in [0.08, 0.16, 0.84, 0.92]:
		to.add(Painted.lathe([Vector2(r * 1.02, long * y - 0.018), Vector2(r * 1.02, long * y + 0.018)], 11), at, stripe)
	for end in [1]:
		var y := 0.0 if end == 0 else long
		var turn := 90.0 if end == 0 else -90.0
		var ring := []
		for i in 16:
			var a := i * 0.85
			ring.append(Vector3(cos(a), sin(a), 0.0) * r * (0.12 + 0.82 * i / 15.0))
		to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.95, 0.0)] if end == 0 else [Vector2(r * 0.95, 0.0), Vector2(0.0, 0.0)], 11), _at(at, 0, y + (0.004 if end == 0 else -0.004)), stripe)
		to.add(Painted.bar(ring, r * 0.13, 0.014, Vector3.FORWARD, 0.003, 0), _at(at, 0, y, 0, Vector3(turn, 0, 0)), colors)


static func rope_coil(to: Painted, at: Transform3D, r := 0.16, turns := 4, colors := STRAW) -> void:
	for j in turns:
		var ring := []
		var rr := r * (1.0 - 0.04 * (j % 2))
		for i in 13:
			ring.append(Vector3(cos(i * TAU / 12.0) * rr, 0.0, sin(i * TAU / 12.0) * rr))
		to.add(Painted.tube(ring, 0.026, 5, 1), _at(at, 0, 0.026 + j * 0.044, 0, Vector3(0, j * 17.0, 0)), colors if j % 2 == 0 else Painted.tone(colors, -0.08))


## Things that hang: a copper pan, a plait of onions, a ham of cloth ... from the hook at `at`.
static func pan(to: Painted, at: Transform3D, r := 0.13, colors := COPPER) -> void:
	to.add(Painted.tube([Vector3(0, 0, 0), Vector3(0, -r * 1.3, 0)], [0.008, 0.014], 5, 1), at, Parts.IRON)
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 0.85, 0.0), Vector2(r, r * 0.4), Vector2(r * 0.94, r * 0.4), Vector2(r * 0.8, r * 0.08), Vector2(0.0, r * 0.07)], 14), _at(at, 0, -r * 2.2, 0, Vector3(90, 0, 0)), colors)


static func onions(to: Painted, at: Transform3D, count := 7, dice: RandomNumberGenerator = null) -> void:
	to.add(Painted.tube([Vector3(0, 0, 0), Vector3(0.0, -0.09 * count * 0.62, 0)], [0.02, 0.012], 5, 1), at, STRAW)
	for i in count:
		var a := i * 2.6
		var spot := _at(at, sin(a) * 0.05, -0.07 - i * 0.056, cos(a) * 0.05, Vector3(cos(a) * 40.0, 0, -sin(a) * 40.0))
		to.add(Painted.lathe([Vector2(0.0, -0.045), Vector2(0.036, -0.036), Vector2(0.05, 0.0), Vector2(0.036, 0.034), Vector2(0.01, 0.055), Vector2(0.0, 0.085)], 8), spot, [Color("e0a052"), Color("ad6d3a")] if i % 3 else [Color("f4ead0"), Color("cdbd97")])


# ------------------------------------------------------------ shop furniture

static func bell(to: Painted, at: Transform3D, r := 0.06) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(r * 1.15, 0.0), Vector2(r * 1.15, r * 0.2), Vector2(r * 0.3, r * 0.3)], 10), at, Parts.TIMBER)
	to.add(Painted.lathe([Vector2(r * 1.05, r * 0.32), Vector2(r, r * 0.4), Vector2(r * 0.86, r * 0.95), Vector2(r * 0.45, r * 1.25), Vector2(r * 0.12, r * 1.32), Vector2(r * 0.16, r * 1.5), Vector2(0.0, r * 1.58)], 12), at, Parts.GILT)


static func scales(to: Painted, at: Transform3D, h := 0.36) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(h * 0.36, 0.0), Vector2(h * 0.34, h * 0.08), Vector2(h * 0.08, h * 0.14), Vector2(h * 0.05, h * 0.5), Vector2(h * 0.07, h * 0.56), Vector2(h * 0.045, h * 0.62), Vector2(h * 0.045, h * 0.92), Vector2(h * 0.09, h * 0.96), Vector2(0.0, h * 1.03)], 10), at, Parts.GILT)
	to.add(Painted.bar([Vector3(-h * 0.62, h * 0.87, 0), Vector3(0, h * 0.95, 0), Vector3(h * 0.62, h * 0.95, 0)], h * 0.05, h * 0.05, Vector3.UP, 0.004), at, Parts.GILT)
	for s: float in [-1.0, 1.0]:
		var top := Vector3(s * h * 0.62, h * (0.87 if s < 0.0 else 0.95), 0.0)
		for k in 3:
			var a := k * TAU / 3.0
			to.add(Painted.tube([top, top + Vector3(sin(a) * h * 0.24, -h * 0.5, cos(a) * h * 0.24)], 0.004, 3, 1), at, Parts.IRON)
		to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(h * 0.14, h * 0.01), Vector2(h * 0.27, h * 0.09), Vector2(h * 0.25, h * 0.09), Vector2(0.0, h * 0.03)], 11), _at(at, top.x, top.y - h * 0.58), COPPER)
		if s < 0.0:
			heap(to, _at(at, top.x, top.y - h * 0.55), h * 0.2, h * 0.08, CANDY, _dice(3))


static func _dice(number: int) -> RandomNumberGenerator:
	var it := RandomNumberGenerator.new()
	it.seed = number
	return it


## An open book with lines in it, and a feather to write with.
static func ledger(to: Painted, at: Transform3D, w := 0.34) -> void:
	to.add(Painted.block(Vector3(w, 0.018, w * 0.68), 0.005), _at(at, 0, 0.009), Pal.RED)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(w * 0.46, 0.022, w * 0.62), 0.008), _at(at, s * w * 0.235, 0.026, 0, Vector3(0, 0, s * 4.0)), PAPER)
		for k in 4:
			to.add(Painted.block(Vector3(w * 0.32 * (0.7 if k == 3 else 1.0), 0.002, 0.006), 0.0005), _at(at, s * w * 0.235, 0.0385, w * (0.18 - k * 0.11), Vector3(0, 0, s * 4.0)), Pal.DENIM)
	to.add(Painted.tube([Vector3(0, 0, 0), Vector3(0.02, 0.1, 0.01), Vector3(0.06, 0.2, 0.02)], [0.003, 0.004, 0.002], 4, 1), _at(at, w * 0.42, 0.03, -w * 0.1), Pal.WHITE)
	to.add(Parts.leaf_shape(), _at(at, w * 0.42 + 0.015, 0.09, -w * 0.1, Vector3(-18, 90, 0), Vector3(0.1, 0.17, 0.1)), Pal.WHITE)


## A chair for a child, its seat 0.3 metres high.
static func chair(to: Painted, at: Transform3D, colors := Parts.TIMBER_PALE, seat := Pal.RED) -> void:
	for x: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(x * 0.17, 0.0, -0.15), Vector3(x * 0.15, 0.29, -0.13)], [0.02, 0.026], 6, 1), at, colors)
		to.add(Painted.tube([Vector3(x * 0.17, 0.0, 0.17), Vector3(x * 0.15, 0.29, 0.14), Vector3(x * 0.15, 0.5, 0.17), Vector3(x * 0.145, 0.72, 0.21)], [0.02, 0.026, 0.024, 0.02], 6, 1), at, colors)
		to.add(Painted.ball(0.03, 6, 4), _at(at, x * 0.145, 0.735, 0.213), colors)
	to.add(Painted.block(Vector3(0.38, 0.045, 0.36), 0.018), _at(at, 0, 0.3), colors, 0.8)
	to.add(Painted.block(Vector3(0.32, 0.04, 0.3), 0.018), _at(at, 0, 0.335), seat)
	for y: float in [0.45, 0.6]:
		to.add(Painted.bar([Vector3(-0.15, y, 0.16 + (y - 0.45) * 0.2), Vector3(0, y + 0.012, 0.19 + (y - 0.45) * 0.2), Vector3(0.15, y, 0.16 + (y - 0.45) * 0.2)], 0.075, 0.022, Vector3.FORWARD, 0.008), at, colors, 0.8)


## A tall lamp with a shade that shines.
static func floor_lamp(to: Painted, at: Transform3D, h := 1.35, shade_color := Color("ffdf9c"), pole := Parts.TIMBER) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.03), Vector2(0.05, 0.06), Vector2(0.022, 0.12), Vector2(0.018, h * 0.4), Vector2(0.03, h * 0.43), Vector2(0.018, h * 0.46), Vector2(0.018, h * 0.8)], 9), at, pole)
	to.add(Painted.lathe([Vector2(0.24, h * 0.74), Vector2(0.21, h * 0.8), Vector2(0.12, h * 0.98), Vector2(0.0, h * 1.0)], 13), at, [shade_color])
	to.add(Painted.lathe([Vector2(0.0, h * 0.76), Vector2(0.235, h * 0.745)], 13), at, [shade_color.lightened(0.4)])
	for i in 13:
		var a := i * TAU / 13.0
		to.add(Painted.ball(0.016, 5, 3), _at(at, sin(a) * 0.24, h * 0.725, cos(a) * 0.24), Pal.RED)
	to.add(Painted.lathe([Vector2(0.237, h * 0.735), Vector2(0.244, h * 0.745), Vector2(0.234, h * 0.76)], 13), at, Pal.RED)


# ------------------------------------------------------------ carts and chairs

## A wheel with spokes. The middle of its hub is at `at`, and it rolls toward -Z.
static func wheel(to: Painted, at: Transform3D, r: float, colors := Pal.RED, spokes := 8) -> void:
	var w := r * 0.1
	var lying := at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	to.add(Painted.lathe([Vector2(r * 0.82, -w), Vector2(r * 0.98, -w), Vector2(r * 0.98, w), Vector2(r * 0.82, w), Vector2(r * 0.82, -w)], 16), lying, colors)
	to.add(Painted.lathe([Vector2(r * 0.98, -w * 0.8), Vector2(r, -w * 0.8), Vector2(r, w * 0.8), Vector2(r * 0.98, w * 0.8)], 16), lying, Parts.IRON)
	to.add(Painted.lathe([Vector2(0.0, -w * 2.4), Vector2(r * 0.1, -w * 2.2), Vector2(r * 0.17, -w), Vector2(r * 0.17, w), Vector2(r * 0.1, w * 2.2), Vector2(0.0, w * 2.4)], 8), lying, Parts.TIMBER)
	for i in spokes:
		var a := i * TAU / spokes
		to.add(Painted.bar([Vector3(0.0, cos(a), sin(a)) * r * 0.14, Vector3(0.0, cos(a), sin(a)) * r * 0.86], r * 0.09, r * 0.09, Vector3.RIGHT, r * 0.02, 0, false), at, colors)


## A two-wheeled hand cart, its shafts toward -Z and resting on the ground. `size`: how wide it is, how high its
## sides are, how long it is. Its floor is at 0.42.
static func hand_cart(to: Painted, at: Transform3D, size := Vector3(1.0, 0.34, 1.35), colors := Parts.TIMBER_PALE, wheels := Pal.RED) -> void:
	var y := 0.42
	var tones := Painted.tones(colors, 0.07)
	for i in 4:
		to.add(Painted._box(Vector3(size.x / 4.0 - 0.012, 0.045, size.z)), _at(at, (i - 1.5) * size.x / 4.0, y), tones[i], 0.8)
	# Its sides lean outward: two boards each, on posts.
	for k in 4:
		var turn := k * 90.0
		var w := size.x if k % 2 == 0 else size.z
		var d := size.z if k % 2 == 0 else size.x
		var face := _at(at, 0.0, y, 0.0, Vector3(0.0, turn, 0.0))
		for j in 2:
			var up := (j + 0.5) * size.y / 2.0 + 0.02
			to.add(Painted.bar([Vector3(-w * 0.5 - up * 0.26, up, -d * 0.5 - up * 0.28), Vector3(w * 0.5 + up * 0.26, up, -d * 0.5 - up * 0.28)], size.y * 0.42, 0.03, Vector3.FORWARD, 0.01), face, tones[(k + j) % 4], 0.8)
		for s: float in [-0.7, 0.7]:
			to.add(Painted.bar([Vector3(s * w * 0.5, -0.06, -d * 0.5 - 0.02), Vector3(s * w * 0.5, size.y + 0.08, -d * 0.5 - size.y * 0.32)], 0.055, 0.045, Vector3.FORWARD, 0.012), face, Parts.TIMBER)
	to.add(Painted.tube([Vector3(-size.x * 0.5 - 0.2, 0.36, 0.08), Vector3(size.x * 0.5 + 0.2, 0.36, 0.08)], 0.03, 6, 1), at, Parts.TIMBER)
	for s: float in [-1.0, 1.0]:
		wheel(to, _at(at, s * (size.x * 0.5 + 0.17), 0.38, 0.08, Vector3(0.0, 0.0, -s * 4.0)), 0.42, wheels)
		to.add(Painted.tube([Vector3(s * size.x * 0.36, 0.4, size.z * 0.3), Vector3(s * size.x * 0.34, 0.4, -size.z * 0.5), Vector3(s * size.x * 0.28, 0.08, -size.z * 0.5 - 0.75)], 0.03, 6, 1), at, Parts.TIMBER)
	to.add(Painted.tube([Vector3(-size.x * 0.33, 0.1, -size.z * 0.5 - 0.7), Vector3(size.x * 0.33, 0.1, -size.z * 0.5 - 0.7)], 0.024, 6, 1), at, Parts.TIMBER)


## A heap of hay, wide `r` (x and z) and `h` high, with straws that stick out.
static func hay(to: Painted, at: Transform3D, r: Vector2, h: float, colors: Array, dice: RandomNumberGenerator) -> void:
	var rows := []
	for j in 5:
		var row := []
		var v := j / 4.0
		var k := [1.0, 1.04, 0.86, 0.5, 0.0][j] as float
		for i in 12:
			var a := -i * TAU / 12.0
			var bump := 1.0 + 0.07 * sin(i * 2.3 + j * 1.7) if j < 4 else 1.0
			row.append(Vector3(cos(a) * r.x * k * bump, h * [0.0, 0.3, 0.72, 0.95, 1.0][j] * (1.0 + 0.04 * sin(i * 1.9)), sin(a) * r.y * k * bump))
		rows.append(row)
	to.add(Painted.sheet(rows, true), at, colors)
	for i in 14:
		var a := i * 2.4
		var k := 0.45 + 0.5 * dice.randf()
		var up := h * (1.02 - 0.62 * k * k)
		to.add(Parts.tuft_shape(), at * Transform3D(Basis.from_euler(Vector3(sin(a) * 0.8, a, cos(a) * 0.8)).scaled(Vector3.ONE * dice.randf_range(0.13, 0.2)), Vector3(cos(a) * r.x * k, up - 0.03, sin(a) * r.y * k)), [colors, STRAW, Painted.tone(colors, 0.08)][i % 3])


## A rocking chair on curved runners, its seat 0.3 high, facing -Z. The top of its back has the ears of a cat.
static func rocking_chair(to: Painted, at: Transform3D, colors := Pal.RED, cushion := Pal.CREAM) -> void:
	var dark := Painted.tone(colors, -0.12)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.23
		var runner := []
		for i in 7:
			var a := lerpf(-0.62, 0.7, i / 6.0)
			runner.append(Vector3(x, 0.72 - cos(a) * 0.7, sin(a) * 0.7))
		to.add(Painted.bar(runner, 0.035, 0.045, Vector3.UP, 0.01), at, dark)
		to.add(Painted.tube([Vector3(x, 0.05, -0.17), Vector3(x, 0.3, -0.19), Vector3(x * 1.06, 0.46, -0.19)], 0.02, 6, 1), at, colors)
		to.add(Painted.tube([Vector3(x, 0.06, 0.2), Vector3(x, 0.3, 0.2), Vector3(x * 1.02, 0.6, 0.27), Vector3(x, 0.92, 0.36)], 0.021, 6, 1), at, colors)
		to.add(Painted.bar([Vector3(x * 1.08, 0.47, -0.24), Vector3(x * 1.12, 0.475, 0.0), Vector3(x * 1.04, 0.47, 0.24)], 0.06, 0.026, Vector3.UP, 0.01), at, colors)
		to.add(Painted.tube([Vector3(x * 0.98, 0.17, -0.17), Vector3(x * 0.98, 0.17, 0.2)], 0.013, 5, 1), at, dark)
		to.add(Painted.plate([Vector2(s * 0.03, 0.0), Vector2(s * 0.19, 0.0), Vector2(s * 0.17, 0.12)], 0.03, 0.01), _at(at, s * 0.05, 0.97, 0.375, Vector3(14.0, 0.0, 0.0)), colors)
	to.add(Painted.bar([Vector3(0.0, 0.285, -0.24), Vector3(0.0, 0.275, 0.0), Vector3(0.0, 0.29, 0.22)], 0.47, 0.035, Vector3.UP, 0.012), at, colors, 0.6)
	to.add(Painted.bar([Vector3(-0.27, 0.92, 0.36), Vector3(0.0, 0.96, 0.37), Vector3(0.27, 0.92, 0.36)], 0.13, 0.035, Vector3.FORWARD, 0.012), at, colors)
	for i in 4:
		var x := (i - 1.5) * 0.1
		to.add(Painted.tube([Vector3(x, 0.3, 0.21), Vector3(x, 0.6, 0.27), Vector3(x, 0.91, 0.36)], 0.012, 5, 1), at, dark)
	to.add(Painted.block(Vector3(0.4, 0.07, 0.38), 0.03), _at(at, 0.0, 0.325, -0.02), cushion)
	to.add(Painted.block(Vector3(0.36, 0.3, 0.07), 0.03), _at(at, 0.0, 0.56, 0.235, Vector3(12.0, 0.0, 0.0)), cushion)
	to.add(Painted.relief([Vector2(-0.07, 0.04), Vector2(0.0, -0.08), Vector2(0.07, 0.04), Vector2(0.035, 0.07), Vector2(0.0, 0.045), Vector2(-0.035, 0.07)], 0.012, 0.004), _at(at, 0.0, 0.56, 0.2, Vector3(12.0, 0.0, 0.0)), Pal.RED)
