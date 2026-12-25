extends RefCounted
## What Piilo is full of (shop_piilo.gd), painted into one mesh like the goods of wares.gd: garments on hangers with their
## tags, the three animals that tell the sizes, bags and boxes, boots, mittens, and the toys of the play corner.
##
## A garment has a SIZE (the mouse is small, the rabbit middling, the bear big) and a HUE (red, yellow, green, blue), and
## belongs where both are right: one place among the twelve on the three rows. One sees it without reading: the tag and
## the sign over the place have the same animal, and the sign has the colour of the clothes round it.

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")
const Wear := preload("res://scripts/shop_wear.gd")
const Wares := preload("res://scripts/wares.gd")

const AQUA := [Color("c8dfdd"), Color("9bbdc2")]
const AQUA_DEEP := [Color("8fbcc0"), Color("638f99")]
const BLUSH := [Color("fbdcda"), Color("e2b1b5")]
const CHEEK := [Color("f6a9a8"), Color("d98488")]
const NAVY := [Color("343a86"), Color("23275f")]
const MUSTARD := [Color("f2b830"), Color("c58d22")]
const PAPER := [Color("fffaee"), Color("dcd6c6")]
const METAL := [Color("f4f2ea"), Color("bfc2c4")]
const CARD := [Color("d9a878"), Color("ad7a50")]
const PINE := [Color("ecd2a2"), Color("c3a071")]
const MOSS := [Color("6d7f69"), Color("4b5b4c")]
const MINT := [Color("bcd6c3"), Color("8eb09a")]

## The numbers on the signs, and how big the clothes are.
const SIZES := ["80", "110", "140"]
const BIG := [0.74, 1.0, 1.32]
enum HUE { RED, YELLOW, GREEN, BLUE }
## Three tones of each hue: whichever a garment has, one sees at once where it belongs.
const HUES := [
	[[Color("dc3a43"), Color("a52638")], [Color("ee6a62"), Color("bf4550")], [Color("c9304a"), Color("93223c")]],
	[[Color("f6cc3f"), Color("cb9a2c")], [Color("fadc72"), Color("d3ac45")], [Color("efb92c"), Color("c08a20")]],
	[[Color("58ab6b"), Color("36794f")], [Color("8ec86c"), Color("609a4b")], [Color("3f9360"), Color("2a6b4a")]],
	[[Color("4a86cf"), Color("315f9f")], [Color("79aee6"), Color("4f80ba")], [Color("3b6cb8"), Color("294b88")]]]
const KINDS := ["dress", "overall", "knit", "shirt", "coat"]
## The fur of the three animals.
const FUR := [[Color("c3bdd3"), Color("9992b0")], [Color("fff3e2"), Color("dcc8b0")], [Color("b98055"), Color("8b5a3c")]]


static func shift(at: Transform3D, x: float, y: float, forward := 0.0, turn := Vector3.ZERO) -> Transform3D:
	return Building.shift(at, x, y, forward, turn)


## A soft closed line through these points, for reliefs: everything painted on the walls of Piilo is round.
static func blob(points: Array, per := 5) -> Array:
	var line := []
	var many := points.size()
	for i in many:
		var a: Vector2 = points[posmod(i - 1, many)]
		var p: Vector2 = points[i]
		var q: Vector2 = points[(i + 1) % many]
		var c: Vector2 = points[(i + 2) % many]
		for k in per:
			line.append(p.cubic_interpolate(q, a, c, float(k) / per))
	return line


## The same, as wide as `size`, round and wavy: `waves` bumps, `deep` of its radius.
static func cloud(size: Vector2, waves: int, deep: float, turn := 0.0, many := 40) -> Array:
	var line := []
	for i in many:
		var a := TAU * i / many
		var r := 1.0 + deep * cos(a * waves + turn)
		line.append(Vector2(sin(a) * size.x * r, cos(a) * size.y * r))
	return line


# ------------------------------------------------------------ the animals of the sizes

## The face of the mouse (0), the rabbit (1) or the bear (2), looking to -Z. `r`: how big its head is.
static func animal(to: Painted, at: Transform3D, which: int, r: float, fine := true) -> void:
	var n := 14 if fine else 10
	var deep := r * 0.10
	var fur: Array = FUR[which]
	for s: float in [-1.0, 1.0]:
		var ear: Array
		var within: Array
		var x := 0.0
		var y := 0.0
		match which:
			0:
				ear = Painted.round_edge(r * 0.56, n)
				within = Painted.round_edge(r * 0.36, n)
				x = 0.82
				y = 0.74
			1:
				ear = cloud(Vector2(r * 0.27, r * 0.78), 2, 0.02, 0.0, n)
				within = cloud(Vector2(r * 0.14, r * 0.58), 2, 0.02, 0.0, n)
				x = 0.40
				y = 1.42
			2:
				ear = Painted.round_edge(r * 0.36, n)
				within = Painted.round_edge(r * 0.20, n)
				x = 0.74
				y = 0.78
		var there := shift(at, s * r * x, r * y, 0.0, Vector3(0.0, 0.0, s * (10.0 if which == 1 else 0.0)))
		to.add(Painted.relief(ear.map(func(p: Vector2) -> Vector2: return p * (1.0 + 0.09 * r / maxf(p.length(), 0.001))), deep, deep * 0.4), there, NAVY)
		to.add(Painted.relief(ear, deep * 0.6, deep * 0.3), shift(there, 0.0, 0.0, deep), fur)
		to.add(Painted.relief(within, deep * 0.4, deep * 0.2), shift(there, 0.0, 0.0, deep * 1.6), CHEEK)
	to.add(Painted.relief(cloud(Vector2(r * 1.11, r * 0.98), 2, 0.02, 0.0, n + 6), deep * 1.2, deep * 0.4), shift(at, 0.0, 0.0, deep * 0.8), NAVY)
	to.add(Painted.relief(cloud(Vector2(r * 1.02, r * 0.89), 2, 0.02, 0.0, n + 6), deep * 0.7, deep * 0.3), shift(at, 0.0, 0.0, deep * 2.0), fur)
	var face := shift(at, 0.0, 0.0, deep * 2.7)
	if which == 2:
		to.add(Painted.relief(cloud(Vector2(r * 0.40, r * 0.30), 2, 0.0, 0.0, n), deep * 0.4, deep * 0.2), shift(face, 0.0, -r * 0.24), PAPER)
	for s: float in [-1.0, 1.0]:
		if which != 2:
			to.add(Painted.relief(cloud(Vector2(r * 0.22, r * 0.17), 2, 0.0, 0.0, 9), deep * 0.4, deep * 0.2), shift(face, s * r * 0.62, -r * 0.22), CHEEK)
		to.add(Painted.relief(cloud(Vector2(r * 0.10, r * 0.13), 2, 0.0, 0.0, 9), deep * 0.5, deep * 0.2), shift(face, s * r * 0.38, r * 0.12), NAVY)
	to.add(Painted.relief(cloud(Vector2(r * 0.14, r * 0.09), 2, 0.0, 0.0, 9), deep * 0.6, deep * 0.2), shift(face, 0.0, -r * 0.12, deep * 0.4), NAVY if which != 1 else CHEEK)


## A round sign with the animal and the number of a size, its rim in the colour of the clothes. Looks to -Z.
static func size_sign(to: Painted, at: Transform3D, size: int, rim: Array, r := 0.16) -> void:
	to.add(Painted.relief(Painted.round_edge(r, 22), 0.02, 0.006), at, rim)
	to.add(Painted.relief(Painted.round_edge(r * 0.77, 20), 0.008, 0.003), shift(at, 0.0, 0.0, 0.018), PAPER)
	animal(to, shift(at, 0.0, r * [0.18, 0.03, 0.17][size], 0.024), size, r * 0.34)
	to.add(Painted.letters(SIZES[size], r * 0.38, 0.012), shift(at, 0.0, -r * 0.61, 0.024), NAVY)


## A garment on a hanger: `which` tells its cut and its tone. Its tag hangs in front of it (-Z) and behind.
static func garment(size: int, hue: int, which: int, tagged := true) -> Node3D:
	var paint := Painted.new()
	var big: float = BIG[size]
	Wear.hung(paint, Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3.ZERO), KINDS[which % KINDS.size()], HUES[hue][which % 3], Wear.BONE)
	if tagged:
		for turn: float in [0.0, PI]:
			var tag := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.19 * big, -0.085 * big - 0.02))
			paint.add(Painted.relief(Painted.round_edge(0.105, 18), 0.01, 0.004), tag, NAVY)
			paint.add(Painted.relief(Painted.round_edge(0.092, 18), 0.006, 0.002), shift(tag, 0.0, 0.0, 0.009), PAPER)
			animal(paint, shift(tag, 0.0, [-0.012, -0.026, -0.008][size], 0.014), size, 0.048)
	return paint.shown(true)


## What somebody has ordered: a paper with a picture of the garment and the animal of its size. Its front is toward -Z, its
## lower edge on the origin.
static func order(size: int, hue: int, which: int, high := 0.36) -> Node3D:
	var paint := Painted.new()
	var wide := high * 0.84
	paint.add(Painted.block(Vector3(wide, high, 0.008), 0.0), Transform3D(Basis.IDENTITY, Vector3(0.0, high * 0.5, 0.0)), PAPER)
	paint.add(Painted.block(Vector3(wide * 0.5, high * 0.10, 0.02), 0.004), Transform3D(Basis.IDENTITY, Vector3(0.0, high, 0.0)), MUSTARD)
	var k := high * 1.42
	Wear.hung(paint, Transform3D(Basis.from_scale(Vector3(k, k, k * 0.16)), Vector3(-wide * 0.05, high * 0.70, -0.012)), KINDS[which % KINDS.size()], HUES[hue][which % 3], Wear.BONE)
	animal(paint, Transform3D(Basis.IDENTITY, Vector3(wide * 0.24, high * 0.80, -0.012)), size, high * 0.115)
	return paint.shown(true)


# ------------------------------------------------------------ bags and boxes

## One of the big bags in which clothes come to Piilo and go home again.
static func bag(to: Painted, at: Transform3D, colors: Array, size := 1.0) -> void:
	var it := at.scaled_local(Vector3.ONE * size)
	to.add(Painted.sheet([Wear.ring(0.25, 0.15, 0.0, 14), Wear.ring(0.27, 0.17, 0.18, 14, 5, 0.03), Wear.ring(0.25, 0.15, 0.42, 14, 5, 0.03)], true), it, colors)
	to.add(Painted.sheet([Wear.ring(0.25, 0.15, 0.40, 14, 5, 0.03), Wear.ring(0.255, 0.155, 0.45, 14, 5, 0.03)], true), it, PAPER)
	for k in 3:
		to.add(Painted.ball(0.13, 8, 5), it * Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 0.9)), Vector3(-0.13 + 0.13 * k, 0.43 + 0.02 * (k % 2), 0.02)), [CHEEK, MUSTARD, AQUA_DEEP][k])
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(-0.12, 0.40, s * 0.15), Vector3(-0.10, 0.62, s * 0.08), Vector3(0.10, 0.62, s * 0.08), Vector3(0.12, 0.40, s * 0.15)], 0.016, 5, 3), it, NAVY)
	to.add(Painted.relief(Painted.round_edge(0.085, 12), 0.01, 0.004), it * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, -0.168)), PAPER)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.relief(Painted.round_edge(0.045, 10), 0.01, 0.004), it * Transform3D(Basis.IDENTITY, Vector3(s * 0.066, 0.27, -0.166)), PAPER)


## A box of cardboard with a ribbon and the round mouse on it, `size` metres wide. `open`: its flaps stand up and one sees in.
static func parcel(to: Painted, at: Transform3D, size: float, ribbon: Array, open := false) -> void:
	var s := Vector3(size, size * 0.72, size * 0.8)
	if open:
		for it: Array in [[Vector3(0, s.y * 0.5, -s.z * 0.5), Vector3(s.x, s.y, 0.012)], [Vector3(0, s.y * 0.5, s.z * 0.5), Vector3(s.x, s.y, 0.012)], [Vector3(-s.x * 0.5, s.y * 0.5, 0), Vector3(0.012, s.y, s.z)],
				[Vector3(s.x * 0.5, s.y * 0.5, 0), Vector3(0.012, s.y, s.z)], [Vector3(0, 0.008, 0), Vector3(s.x, 0.012, s.z)]]:
			to.add(Painted.block(it[1], 0.0), at.translated_local(it[0]), CARD)
		for side: float in [-1.0, 1.0]:
			to.add(Painted.block(Vector3(s.x, 0.01, s.z * 0.46), 0.0), at * Transform3D(Basis(Vector3.RIGHT, side * -0.7), Vector3(0.0, s.y + s.z * 0.14, side * s.z * 0.68)), Painted.tone(CARD, 0.10))
			to.add(Painted.block(Vector3(s.x * 0.4, 0.01, s.z), 0.0), at * Transform3D(Basis(Vector3.BACK, side * 0.8), Vector3(side * s.x * 0.64, s.y + s.x * 0.13, 0.0)), Painted.tone(CARD, 0.06))
	else:
		to.add(Painted.block(s, 0.02), at.translated_local(Vector3(0, s.y * 0.5, 0)), CARD)
		to.add(Painted.block(Vector3(s.x * 0.14, s.y + 0.012, s.z + 0.012), 0.006), at.translated_local(Vector3(0, s.y * 0.5, 0)), ribbon)
		to.add(Painted.block(Vector3(s.x + 0.012, s.y + 0.012, s.z * 0.16), 0.006), at.translated_local(Vector3(0, s.y * 0.5, 0)), ribbon)
		Wear.bow(to, at.translated_local(Vector3(0, s.y + 0.02, 0)), size * 0.30, ribbon, 0.6)
	for turn: float in [0.0, PI]:
		var front := at * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(-s.x * 0.29 if not open else 0.0, s.y * 0.46, -s.z * 0.5 - 0.008))
		to.add(Painted.relief(Painted.round_edge(size * 0.16, 16), 0.006, 0.002), front, PAPER)
		mouse_face(to, shift(front, 0.0, -size * 0.015, 0.006), size * 0.092, 0.004)


## The face of the mouse of Piilo, looking to -Z: round ears, pink cheeks. `r`: how big its head is.
static func mouse_face(to: Painted, at: Transform3D, r: float, deep := 0.02) -> void:
	for s: float in [-1.0, 1.0]:
		to.add(Painted.relief(Painted.round_edge(r * 0.50, 18), deep, deep * 0.4), shift(at, s * r * 0.74, r * 0.74), NAVY)
		to.add(Painted.relief(Painted.round_edge(r * 0.42, 18), deep * 0.7, deep * 0.3), shift(at, s * r * 0.74, r * 0.74, deep), PAPER)
		to.add(Painted.relief(Painted.round_edge(r * 0.23, 14), deep * 0.5, deep * 0.2), shift(at, s * r * 0.76, r * 0.76, deep * 1.7), CHEEK)
	to.add(Painted.relief(cloud(Vector2(r * 1.13, r * 0.98), 2, 0.02), deep * 1.3, deep * 0.4), shift(at, 0.0, 0.0, deep * 0.6), NAVY)
	to.add(Painted.relief(cloud(Vector2(r * 1.05, r * 0.90), 2, 0.02), deep * 0.8, deep * 0.3), shift(at, 0.0, 0.0, deep * 1.9), PAPER)
	var face := shift(at, 0.0, 0.0, deep * 2.7)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.relief(cloud(Vector2(r * 0.25, r * 0.20), 2, 0.0), deep * 0.4, deep * 0.2), shift(face, s * r * 0.62, -r * 0.20), CHEEK)
		to.add(Painted.relief(cloud(Vector2(r * 0.075, r * 0.10), 2, 0.0), deep * 0.5, deep * 0.2), shift(face, s * r * 0.36, r * 0.10), NAVY)
	to.add(Painted.relief(cloud(Vector2(r * 0.095, r * 0.065), 2, 0.0), deep * 0.6, deep * 0.2), shift(face, 0.0, -r * 0.05), NAVY)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(0, -r * 0.10, 0), Vector3(s * r * 0.06, -r * 0.21, 0), Vector3(s * r * 0.17, -r * 0.22, 0), Vector3(s * r * 0.22, -r * 0.14, 0)], r * 0.022, 5, 2), face, NAVY)


## The name: navy letters with a white edge, and warm light behind them.
static func name_sign(to: Painted, at: Transform3D, high: float, glow: Array) -> void:
	var name_it := Painted.letters("piilo", high, 0.05)
	for k in 8:
		var a := TAU * k / 8.0
		to.add(name_it, shift(at, sin(a) * high * 0.13, cos(a) * high * 0.13, -0.022), glow)
		to.add(name_it, shift(at, sin(a) * high * 0.07, cos(a) * high * 0.07, -0.008), PAPER)
	to.add(name_it, shift(at, 0.0, 0.0, 0.012), NAVY)


# ------------------------------------------------------------ on the rows

## A pair of rubber boots standing side by side, toes toward -Z.
static func boots(to: Painted, at: Transform3D, colors: Array, size := 1.0) -> void:
	for s: float in [-1.0, 1.0]:
		var it := at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(s * 0.055 * size, 0.0, 0.0))
		to.add(Painted.lathe([Vector2(0.040, 0.02), Vector2(0.044, 0.08), Vector2(0.050, 0.19), Vector2(0.044, 0.195), Vector2(0.038, 0.12)], 10), it, colors)
		to.add(Painted.ball(0.05, 9, 6), it * Transform3D(Basis.from_scale(Vector3(0.95, 0.85, 1.75)), Vector3(0.0, 0.034, -0.045)), colors)
		to.add(Painted.block(Vector3(0.092, 0.014, 0.18), 0.004), it.translated_local(Vector3(0.0, 0.004, -0.043)), PAPER)


## A pair of mittens hanging from a peg, their backs toward -Z.
static func mittens(to: Painted, at: Transform3D, colors: Array, cuff: Array, size := 1.0) -> void:
	to.add(Painted.tube([Vector3(0, 0.0, 0.01), Vector3(0, 0.004, -0.05)], 0.008, 5, 1), at, PINE)
	for s: float in [-1.0, 1.0]:
		var it := at * Transform3D(Basis(Vector3.BACK, s * 0.16).scaled_local(Vector3.ONE * size), Vector3(s * 0.052 * size, -0.03, -0.02))
		to.add(Painted.plate(blob([Vector2(-0.034, 0.0), Vector2(-0.044, -0.06), Vector2(-0.03, -0.115), Vector2(0.016, -0.12), Vector2(0.036, -0.075), Vector2(0.06 , -0.07), Vector2(0.062, -0.045), Vector2(0.034, -0.03), Vector2(0.03, 0.0)] if s > 0.0 else
				[Vector2(0.034, 0.0), Vector2(0.044, -0.06), Vector2(0.03, -0.115), Vector2(-0.016, -0.12), Vector2(-0.036, -0.075), Vector2(-0.06 , -0.07), Vector2(-0.062, -0.045), Vector2(-0.034, -0.03), Vector2(-0.03, 0.0)], 2), 0.026, 0.008), it, colors)
		to.add(Painted.block(Vector3(0.078, 0.034, 0.032), 0.01), it.translated_local(Vector3(0.0, 0.01, 0.0)), cuff)


## A picture book standing with its front toward -Z.
static func book(to: Painted, at: Transform3D, colors: Array, picture: Array, what: int, size := Vector2(0.135, 0.175)) -> void:
	var it := at * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0.0, size.y * 0.5, 0.0))
	to.add(Painted.block(Vector3(size.x, size.y, 0.018), 0.003), it, colors)
	var on := shift(it, 0.0, 0.0, 0.0095)
	match what % 4:
		0: to.add(Painted.relief(cloud(Vector2(0.036, 0.036), 5, 0.22, 0.0, 20), 0.004, 0.001), shift(on, 0.0, 0.01), picture)
		1: to.add(Painted.relief(blob([Vector2(0, -0.045), Vector2(0.045, 0.01), Vector2(0.026, 0.036), Vector2(0, 0.018), Vector2(-0.026, 0.036), Vector2(-0.045, 0.01)], 3), 0.004, 0.001), on, picture)
		2: animal(to, shift(on, 0.0, -0.004), what % 3, 0.032, false)
		3:
			to.add(Painted.relief(Painted.round_edge(0.03, 12), 0.004, 0.001), shift(on, -0.015, 0.02), picture)
			to.add(Painted.relief(blob([Vector2(-0.055, 0.0), Vector2(-0.02, 0.04), Vector2(0.02, 0.02), Vector2(0.055, 0.045), Vector2(0.055, 0.0)], 3), 0.004, 0.001), shift(on, 0.0, -0.065), PAPER)
	to.add(Painted.block(Vector3(size.x * 0.66, 0.012, 0.004), 0.0), shift(on, 0.0, size.y * 0.38), PAPER)


# ------------------------------------------------------------ toys

## A plush animal that sits, its face toward -Z: 0 mouse, 1 rabbit, 2 bear.
static func plush(to: Painted, at: Transform3D, which: int, size := 1.0) -> void:
	var it := at.scaled_local(Vector3.ONE * size)
	var fur: Array = FUR[which]
	var put := func(r: float, x: float, y: float, z: float, wide := Vector3.ONE, colors: Array = fur, turn := 0.0) -> void:
		to.add(Painted.ball(r, 9, 6), it * Transform3D(Basis(Vector3.BACK, turn).scaled_local(wide), Vector3(x, y, z)), colors)
	put.call(0.10, 0.0, 0.10, 0.0, Vector3(1.0, 1.05, 0.9))
	put.call(0.062, 0.0, 0.10, -0.045, Vector3.ONE, PAPER if which != 1 else BLUSH)
	put.call(0.098, 0.0, 0.255, 0.0, Vector3(1.08, 0.95, 0.95))
	for s: float in [-1.0, 1.0]:
		match which:
			0: put.call(0.056, s * 0.09, 0.335, 0.005, Vector3(1.0, 1.0, 0.45))
			1: put.call(0.034, s * 0.04, 0.40, 0.01, Vector3(0.9, 2.6, 0.6), fur, s * -0.14)
			2: put.call(0.036, s * 0.075, 0.335, 0.005, Vector3(1.0, 1.0, 0.6))
		put.call(0.040, s * 0.065, 0.028, -0.075, Vector3(0.9, 0.8, 1.3))
		put.call(0.032, s * 0.10, 0.135, -0.025, Vector3(0.8, 1.5, 0.8), fur, s * 0.4)
		put.call(0.012, s * 0.036, 0.268, -0.088, Vector3.ONE, NAVY)
	put.call(0.034, 0.0, 0.235, -0.076, Vector3(1.2, 0.8, 0.8), PAPER)
	put.call(0.012, 0.0, 0.245, -0.103, Vector3.ONE, NAVY)


## A toy car, its nose toward +X.
static func car(to: Painted, at: Transform3D, colors: Array, long := 0.2) -> void:
	var it := at.scaled_local(Vector3.ONE * long / 0.2)
	to.add(Painted.block(Vector3(0.2, 0.05, 0.1), 0.018), it.translated_local(Vector3(0, 0.05, 0)), colors)
	to.add(Painted.block(Vector3(0.105, 0.05, 0.088), 0.018), it.translated_local(Vector3(-0.012, 0.095, 0)), PAPER)
	for x: float in [-0.06, 0.062]:
		for s: float in [-1.0, 1.0]:
			to.add(Painted.drum(0.026, 0.026, 0.02, 10), it * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.026, s * 0.05 - 0.01)), NAVY)


## Rings on a stick, the biggest one lowest.
static func rings(to: Painted, at: Transform3D, size := 1.0) -> void:
	var it := at.scaled_local(Vector3.ONE * size)
	to.add(Painted.drum(0.075, 0.075, 0.02, 14), it, PINE)
	for k in 4:
		var r := 0.068 - 0.012 * k
		to.add(Painted.lathe([Vector2(0.01, 0.0), Vector2(r - 0.012, 0.0), Vector2(r, 0.016), Vector2(r - 0.012, 0.034), Vector2(0.01, 0.034)], 14), it.translated_local(Vector3(0, 0.02 + 0.034 * k, 0)), HUES[k][0])
	to.add(Painted.ball(0.02, 8, 5), it.translated_local(Vector3(0, 0.168, 0)), CHEEK)


## Wooden blocks piled up.
static func blocks(to: Painted, at: Transform3D, size := 0.07) -> void:
	for it: Array in [[-0.6, 0.0, 0, 0.2], [0.55, 0.05, 1, -0.3], [0.0, -0.05, 3, 0.1], [1.7, -0.1, 2, 0.5]]:
		var up := 1.5 if it[2] == 3 else 0.5
		to.add(Painted.block(Vector3.ONE * size, 0.008), at * Transform3D(Basis(Vector3.UP, it[3]), Vector3(it[0] * size, up * size, it[1])), HUES[it[2]][0])


## A big bouncing ball with a stripe.
static func ball(to: Painted, at: Transform3D, r: float, a: Array, c: Array) -> void:
	to.add(Painted.ball(r, 14, 9), at.translated_local(Vector3(0, r, 0)), a)
	to.add(Painted.lathe([Vector2(r * 0.985, -r * 0.2), Vector2(r * 1.012, 0.0), Vector2(r * 0.985, r * 0.2)], 18), at.translated_local(Vector3(0, r, 0)) * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), c)


## A doll's pram, its handle toward +X.
static func pram(to: Painted, at: Transform3D) -> void:
	var it := at
	to.add(Painted.sheet([Wear.ring(0.10, 0.07, 0.27, 14), Wear.ring(0.20, 0.13, 0.36, 14), Wear.ring(0.22, 0.14, 0.45, 14)], true), it, NAVY)
	to.add(Painted.sheet([Wear.ring(0.20, 0.125, 0.45, 14), Wear.ring(0.08, 0.05, 0.40, 14)], true, true), it, CHEEK)
	to.add(Painted.ball(0.14, 12, 8), it * Transform3D(Basis.from_scale(Vector3(0.75, 1.1, 1.0)), Vector3(-0.13, 0.47, 0.0)), CHEEK)
	plush(to, it * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.05, 0.36, 0.0)), 0, 0.55)
	to.add(Painted.tube([Vector3(0.16, 0.36, -0.10), Vector3(0.36, 0.62, -0.10), Vector3(0.36, 0.62, 0.10), Vector3(0.16, 0.36, 0.10)], 0.012, 6, 2), it, NAVY)
	for x: float in [-0.15, 0.16]:
		for s: float in [-1.0, 1.0]:
			to.add(Painted.drum(0.075, 0.075, 0.022, 14), it * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.075, s * 0.14 - 0.011)), NAVY)
			to.add(Painted.drum(0.045, 0.045, 0.026, 12), it * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.075, s * 0.14 - 0.013)), PAPER)
			to.add(Painted.tube([Vector3(x, 0.075, s * 0.13), Vector3(-x * 0.5, 0.30, s * 0.10)], 0.010, 5, 1), it, METAL)


## A toy vacuum cleaner with its hose.
static func vacuum(to: Painted, at: Transform3D) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.03), Vector2(0.13, 0.03), Vector2(0.14, 0.10), Vector2(0.13, 0.16), Vector2(0.0, 0.16)], 16), at, CHEEK)
	to.add(Painted.lathe([Vector2(0.132, 0.16), Vector2(0.12, 0.23), Vector2(0.06, 0.27), Vector2(0.0, 0.275)], 16), at, NAVY)
	to.add(Painted.tube([Vector3(0.0, 0.26, 0.0), Vector3(0.02, 0.42, 0.02), Vector3(0.20, 0.50, 0.03), Vector3(0.30, 0.36, 0.03), Vector3(0.34, 0.06, 0.02)], 0.020, 7, 4), at, NAVY)
	to.add(Painted.block(Vector3(0.05, 0.03, 0.16), 0.01), at.translated_local(Vector3(0.35, 0.03, 0.02)), NAVY)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.ball(0.034, 8, 5), at.translated_local(Vector3(0.05, 0.034, s * 0.11)), NAVY)


## A string of ivy leaves that hangs down along these points.
static func ivy(to: Painted, line: Array, dice: RandomNumberGenerator, thick := 15.0) -> void:
	to.add(Painted.tube(line, 0.008, 4, 1), Transform3D.IDENTITY, Pal.PINE)
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i + 1]
		for k in roundi(a.distance_to(c) * thick):
			var p := a.lerp(c, dice.randf()) + Vector3(dice.randf_range(-0.04, 0.04), dice.randf_range(-0.03, 0.03), dice.randf_range(-0.04, 0.04))
			var turn := Basis.from_euler(Vector3(dice.randf_range(2.2, 3.4), dice.randf() * TAU, dice.randf_range(-0.6, 0.6)))
			to.add(Building.leaf_shape(), Transform3D(turn.scaled_local(Vector3.ONE * dice.randf_range(0.10, 0.17)), p), [Pal.LEAF, Pal.GRASS, Pal.PINE][dice.randi() % 3])


## A toy mouse with round ears, sitting: looks toward -Z.
static func toy_mouse() -> Painted:
	var it := Painted.new()
	it.put(Painted.ball(0.12, 12, 8), Vector3(0, 0.12, 0.01), PAPER, Vector3.ZERO, Vector3(1.0, 1.05, 0.95))
	it.put(Painted.ball(0.075, 10, 6), Vector3(0, 0.12, -0.062), BLUSH)
	it.put(Painted.ball(0.125, 14, 9), Vector3(0, 0.31, 0.0), PAPER, Vector3.ZERO, Vector3(1.1, 0.95, 0.95))
	for s: float in [-1.0, 1.0]:
		it.put(Painted.ball(0.07, 10, 7), Vector3(s * 0.105, 0.42, 0.01), PAPER, Vector3.ZERO, Vector3(1.0, 1.0, 0.45))
		it.put(Painted.ball(0.045, 9, 6), Vector3(s * 0.106, 0.42, -0.014), CHEEK, Vector3.ZERO, Vector3(1.0, 1.0, 0.45))
		it.put(Painted.ball(0.026, 8, 5), Vector3(s * 0.076, 0.285, -0.098), CHEEK, Vector3.ZERO, Vector3(1.1, 0.8, 0.5))
		it.put(Painted.ball(0.014, 7, 5), Vector3(s * 0.045, 0.325, -0.112), NAVY)
		it.put(Painted.ball(0.045, 9, 6), Vector3(s * 0.075, 0.03, -0.07), PAPER, Vector3.ZERO, Vector3(0.9, 0.8, 1.3))
		it.put(Painted.ball(0.034, 8, 5), Vector3(s * 0.12, 0.16, -0.035), PAPER, Vector3(0, 0, s * 24.0), Vector3(0.8, 1.5, 0.8))
	it.put(Painted.ball(0.015, 7, 5), Vector3(0, 0.298, -0.122), NAVY)
	it.put(Painted.tube([Vector3(0, 0.05, 0.1), Vector3(0.05, 0.03, 0.18), Vector3(0.12, 0.05, 0.2), Vector3(0.14, 0.1, 0.17)], 0.011, 5, 3), Vector3.ZERO, CHEEK)
	it.put(Painted.tube([Vector3(-0.085, 0.205, -0.03), Vector3(0, 0.195, -0.095), Vector3(0.085, 0.205, -0.03)], 0.018, 6, 3), Vector3.ZERO, NAVY)
	return it
