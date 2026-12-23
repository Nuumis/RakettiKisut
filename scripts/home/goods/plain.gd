extends RefCounted
## Things to buy for her home that only have to be beautiful: each function paints one (offer() in room.gd). What hangs
## on a wall is measured from its place there: x to the right, y up, +Z toward the room.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")

const CREAM := [Color("f5ecd3"), Color("cfbc98")]
const GOLD := [Color("f0c95e"), Color("bb8f36")]
const ROSE := [Color("e9938a"), Color("bd6c6b")]
const TEAL := [Color("4fa39b"), Color("357873")]
const OAK := [Color("bd8656"), Color("8a5b3c")]
const NUT := [Color("8d5d40"), Color("633d2d")]


# ------------------------------------------------------------ the rose that climbs round a doorway

## `line`: the points of its stem along the wall (Vector2: x, y), from the foot of one side to that of the other.
static func rose_vine(p: Paint, line: Array) -> void:
	var stem := []
	for k in line.size():
		var at: Vector2 = line[k]
		stem.append(Vector3(at.x + 0.020 * sin(k * 1.9), at.y, 0.050 + 0.018 * sin(k * 1.3)))
	p.add(Paint.tube(stem, 0.017, 7, 2), Transform3D.IDENTITY, NUT)
	var second := []
	for k in range(0, stem.size()):
		second.append(stem[k] + Vector3(0.030 * cos(k * 1.4), 0.030 * sin(k * 1.4), 0.012 * cos(k * 1.4 + 1.0)))
	p.add(Paint.tube(second, 0.009, 6, 2), Transform3D.IDENTITY, Paint.tone(Pal.LEAF, -0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var greens := Paint.tones(Pal.LEAF, 0.18, 5)
	var leaf := [Vector2(0.0, 0.0), Vector2(0.024, 0.018), Vector2(0.032, 0.044), Vector2(0.020, 0.074), Vector2(0.0, 0.092), Vector2(-0.020, 0.074), Vector2(-0.032, 0.044), Vector2(-0.024, 0.018)]
	var length := stem.size() - 1
	for k in 150:
		var t := (k + rng.randf()) / 150.0 * length
		var i := mini(int(t), length - 1)
		var at: Vector3 = (stem[i] as Vector3).lerp(stem[i + 1], t - i)
		var turn := rng.randf_range(-PI, PI)
		p.add(Paint.plate(leaf, 0.008, 0.003), Transform3D(Basis(Vector3.BACK, turn) * Basis(Vector3.RIGHT, rng.randf_range(0.15, 0.75)) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.75, 1.25)), at + Vector3(rng.randf_range(-0.045, 0.045), rng.randf_range(-0.045, 0.045), rng.randf_range(0.0, 0.03))), greens[k % 5])
	# Roses in groups, big and small, and buds between them.
	for k in 19:
		var t := (k + 0.5 + rng.randf_range(-0.3, 0.3)) / 19.0 * length
		var i := mini(int(t), length - 1)
		var at: Vector3 = (stem[i] as Vector3).lerp(stem[i + 1], t - i) + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.04, 0.04), 0.050)
		rose(p, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.3), rng.randf_range(-0.5, 0.5), rng.randf() * TAU)), at), [0.058, 0.044, 0.050, 0.036][k % 4], [Join.VELVET, ROSE, [Color("f7c9bb"), Color("d8988e")]][k % 3])


## A rose seen from its front (+Z): petals in rings round a bud.
static func rose(p: Paint, at: Transform3D, size: float, colors: Array) -> void:
	for ring in 3:
		var many: int = [6, 5, 3][ring]
		var far: float = [0.66, 0.40, 0.17][ring] * size
		for k in many:
			var a := (k + ring * 0.5) * TAU / many
			p.add(Paint.ball(size * [0.50, 0.40, 0.28][ring], 8, 5), at * Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.55) * Basis.from_scale(Vector3(0.80, 1.10, 0.46)), Vector3(cos(a) * far, sin(a) * far, size * (0.10 + 0.20 * ring))), Paint.tone(colors, 0.05 - ring * 0.06))
	p.add(Paint.ball(size * 0.20, 7, 5), at * Transform3D(Basis(), Vector3(0.0, 0.0, size * 0.62)), Paint.tone(colors, -0.16))


## As it looks in the shop: a pot from which it climbs over a small arch.
static func rose_photo(p: Paint) -> void:
	var line := []
	for k in 17:
		var a := PI * k / 16.0
		line.append(Vector2(-cos(a) * 0.52, 0.25 + sin(a) * 0.60))
	rose_vine(p, [Vector2(-0.53, 0.0)] + line + [Vector2(0.53, 0.0)])


# ------------------------------------------------------------ strings of small lamps

## Along one wall, `wide` metres, in bows. The middle of the upper edge is the place.
static func fairy_lights(p: Paint, wide: float, bows: int) -> void:
	var each := wide / bows
	var glow := [[Color("ffdf94")], [Color("ffb39c")], [Color("ffdf94")], [Color("bfe6c4")], [Color("ffdf94")], [Color("a9d8ee")]]
	for k in bows:
		var from := Vector3(-wide * 0.5 + k * each, 0.0, 0.045)
		Join.lights(p, from, from + Vector3(each, 0.0, 0.0), 0.20, 7, glow, 0.026)
		p.add(Paint.ball(0.017, 7, 5), Transform3D(Basis(), from), Join.BRASS)
	p.add(Paint.ball(0.017, 7, 5), Transform3D(Basis(), Vector3(wide * 0.5, 0.0, 0.045)), Join.BRASS)


static func lights_photo(p: Paint) -> void:
	# (Fewer and bigger ones, so that one sees them in a small picture.)
	var glow := [[Color("ffd873")], [Color("ff9f86")], [Color("a9dfb0")], [Color("8fcdf0")]]
	for k in 2:
		Join.lights(p, Vector3(-0.45 + k * 0.45, 0.0, 0.0), Vector3(k * 0.45, 0.0, 0.0), 0.15, 4, glow, 0.052)


# ------------------------------------------------------------ rugs

## Braided of rags: rings of plaits in all the colours of old clothes.
static func rag_rug(p: Paint) -> void:
	var cloths := [Join.VELVET, CREAM, Pal.DENIM, GOLD, CREAM, TEAL, Join.LINEN, Pal.GINGER, Pal.CLOTH["SKY"], CREAM, ROSE, Pal.DENIM]
	p.add(Paint.plate(Paint.round_edge(1.225, 60), 0.010, 0.004), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.006, 0.0)), Paint.tone(NUT, 0.1))
	for ring in 12:
		var radius := 0.075 + ring * 0.100
		var many := maxi(10, int(radius * 38.0))
		var colors: Array = cloths[ring]
		for k in many:
			# Each stitch of the plait lies a little askew.
			var a := k * TAU / many
			p.add(Paint.ball(0.050, 6, 4), Transform3D(Basis(Vector3.UP, -a + 0.42 * (1.0 if k % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(0.80, 0.26, TAU * radius / many * 13.5)), Vector3(cos(a) * radius, 0.014, sin(a) * radius)), Paint.tone(colors, 0.05 if k % 2 == 0 else -0.05))


static func rag_rug_photo(p: Paint) -> void:
	rag_rug(p)


## A cloud to stand on with bare feet: high soft wool, with a small sleeping face.
static func cloud_rug(p: Paint) -> void:
	var wool := [Color("fbf7ec"), Color("d8d5dc")]
	var puffs := [[0.0, 0.05, 0.36], [-0.36, 0.10, 0.27], [0.36, 0.08, 0.28], [-0.60, 0.16, 0.17], [0.62, 0.17, 0.18], [-0.20, -0.16, 0.27], [0.20, -0.18, 0.28], [-0.22, 0.26, 0.22], [0.20, 0.27, 0.23], [0.45, -0.08, 0.20], [-0.46, -0.06, 0.20]]
	for k in puffs.size():
		var one: Array = puffs[k]
		p.add(Paint.ball(one[2], 24, 8), Transform3D(Basis.from_scale(Vector3(1.0, 0.17, 1.0)), Vector3(one[0], 0.004 + 0.0015 * k, one[1])), Paint.tones(wool, 0.025, 3)[k % 3])
	# Tufts round its edge and here and there on it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 70:
		var one: Array = puffs[k % puffs.size()]
		var a := rng.randf() * TAU
		var far: float = one[2] * rng.randf_range(0.35, 0.92)
		p.add(Paint.ball(0.040, 7, 4), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.3, 0.45, 0.8)), Vector3(one[0] + cos(a) * far, 0.012 + float(one[2]) * 0.17 * sqrt(1.0 - pow(far / float(one[2]), 2.0)), one[1] + sin(a) * far)), Paint.tones(wool, 0.04, 3)[k % 3])


static func cloud_photo(p: Paint) -> void:
	cloud_rug(p)
