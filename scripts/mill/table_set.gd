extends Node3D
## What lies on the baking table round the dough: a round board dusty with flour, the open bag with its scoop, a blue jug
## of milk, eggs in a nest of checked cloth, and a small bowl with what is laid on top. (baking.gd puts it on the table.)

const Painted := preload("res://scripts/painted.gd")

const BOARD := [Color("ecc58f"), Color("c08d5a")]
const EDGE := [Color("c98f58"), Color("95623c")]
const FLOUR := [Color("fffaf0"), Color("e9dccb")]
const DUST := [Color("ead2b0"), Color("c9a885")]
const PAPER := [Color("e9d3ab"), Color("bd9a70")]
const INK := [Color("d5503f"), Color("9c3335")]
const JUG := [Color("7fb0cb"), Color("4c7899")]
const MILK := [Color("fffdf4"), Color("e6e3e2")]
const SHELLS := [[Color("fbeedc"), Color("d9bfa3")], [Color("eec39a"), Color("c08e68")], [Color("f7dcbf"), Color("cfa684")]]
const CLOTH := [Color("fff6e6"), Color("e0cdb8")]
const CHECK := [Color("dd6a56"), Color("a8433d")]
const STEEL := [Color("d8dde0"), Color("9aa4ae")]
const WOOD := [Color("b77c4c"), Color("83532f")]
const GLAZE := [Color("f2c14e"), Color("bf8b30")]

var _bowl: Node3D


func _ready() -> void:
	var p := Painted.new()
	_board(p)
	_flour(p, Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.53, 0.0, 0.10)))
	_milk(p, Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.47, 0.0, -0.22)))
	_eggs(p, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.51, 0.0, -0.17)))
	# Flour, as it falls: a few thin drifts with ragged edges, and a cat's paw in one of them.
	for it: Array in [[Vector3(0.30, 0.0, 0.27), 0.075, 1], [Vector3(-0.19, 0.0, -0.32), 0.06, 2], [Vector3(0.33, 0.0, -0.33), 0.03, 3]]:
		_drift(p, it[0], it[1], it[2])
	for i in 5:
		var toe := i > 0
		var a := lerpf(-0.8, 0.8, (i - 1) / 3.0) if toe else 0.0
		var spot := Vector3(0.27, 0.0015, -0.31) + (Vector3(sin(a), 0.0, -cos(a)) * 0.033 if toe else Vector3.ZERO)
		p.add(Painted.lathe([Vector2(0.010 if toe else 0.021, 0.0), Vector2(0.0, 0.0015)], 9), Transform3D(Basis.IDENTITY, spot), FLOUR)
	add_child(p.shown(true))


func _drift(p: Painted, at: Vector3, wide: float, seed: int) -> void:
	var edge := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var turn := rng.randf() * TAU
	for i in 26:
		var a := i * TAU / 26.0
		edge.append(Vector2(cos(a) * 1.4, sin(a) * 0.75).rotated(turn) * wide * (0.9 + 0.13 * sin(a * 3.0 + turn) + 0.08 * sin(a * 5.0)))
	p.add(Painted.plate(edge, 0.002, 0.0008), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 0.001), DUST)


## Round, with a handle and a hole to hang it by.
func _board(p: Painted) -> void:
	var at := Vector3(0.0, 0.0, 0.06)
	p.add(Painted.lathe([Vector2(0.315, 0.0), Vector2(0.325, 0.006), Vector2(0.325, 0.014), Vector2(0.316, 0.020)], 40), Transform3D(Basis.IDENTITY, at), EDGE)
	p.add(Painted.lathe([Vector2(0.318, 0.0185), Vector2(0.30, 0.0205), Vector2(0.0, 0.0205)], 40), Transform3D(Basis.IDENTITY, at), BOARD)
	var way := Vector3(-0.78, 0.0, -0.62).normalized()
	p.add(Painted.bar([at + way * 0.30 + Vector3.UP * 0.010, at + way * 0.36 + Vector3.UP * 0.010, at + way * 0.43 + Vector3.UP * 0.010], [0.12, 0.066, 0.078], 0.0195, Vector3.UP, 0.008), Transform3D.IDENTITY, EDGE)
	p.add(Painted.lathe([Vector2(0.013, 0.0), Vector2(0.0, 0.001)], 10), Transform3D(Basis.IDENTITY, at + way * 0.405 + Vector3.UP * 0.0200), [Color("6d4630"), Color("4c3024")])
	# (thinly strewn with flour, uneven at its edge)
	var edge := PackedVector2Array()
	for i in 34:
		var a := i * TAU / 34.0
		edge.append(Vector2(cos(a), sin(a)) * (0.255 + 0.020 * sin(a * 5.0 + 1.0) + 0.012 * sin(a * 11.0)))
	p.add(Painted.plate(edge, 0.0016, 0.0006), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 0.0215), [Color("f8e6c9"), Color("d8bd98")])


func _flour(p: Painted, at: Transform3D) -> void:
	# The bag: its top is rolled down.
	var ring := func(y: float, x: float, z: float, wave: float) -> Array:
		var out := []
		for i in 20:
			var a := i * TAU / 20.0
			var c := Vector2(cos(a), sin(a))
			var square := 1.0 / pow(pow(absf(c.x), 5.0) + pow(absf(c.y), 5.0), 0.2)
			out.append(Vector3(c.x * square * x, y + wave * sin(a * 3.0), c.y * square * z))
		return out
	p.add(Painted.sheet([ring.call(0.0, 0.082, 0.062, 0.0), ring.call(0.05, 0.094, 0.072, 0.0), ring.call(0.12, 0.090, 0.068, 0.002), ring.call(0.155, 0.092, 0.070, 0.004), ring.call(0.168, 0.101, 0.078, 0.004), ring.call(0.158, 0.106, 0.083, 0.004), ring.call(0.138, 0.103, 0.080, 0.004)], true), at, PAPER)
	p.add(Painted.sheet([ring.call(0.168, 0.099, 0.076, 0.004), ring.call(0.150, 0.088, 0.066, 0.004)], true, true), at, PAPER)
	p.add(Painted.lathe([Vector2(0.088, 0.0), Vector2(0.06, 0.018), Vector2(0.0, 0.032)], 16), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.78)), Vector3(0.0, 0.140, 0.0)), FLOUR)
	# A red ear of grain on it.
	for side: float in [-1.0, 1.0]:
		for i in 3:
			p.add(Painted.ball(0.012, 7, 4), at * Transform3D(Basis(Vector3(0, 0, 1), side * 0.6) * Basis.from_scale(Vector3(0.6, 1.3, 0.3)), Vector3(side * 0.012, 0.055 + 0.022 * i, -0.0735)), INK)
	p.add(Painted.tube([Vector3(0.0, 0.028, -0.073), Vector3(0.0, 0.118, -0.0725)], 0.0035, 5, 1), at, INK)
	# The scoop, stuck into the flour.
	var stuck := at * Transform3D(Basis(Vector3(0.7, 0.0, 0.5).normalized(), 0.55), Vector3(0.02, 0.155, 0.02))
	p.add(Painted.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.05, 0.004), Vector3(0.0, 0.115, 0.0)], [0.012, 0.0085, 0.012], 8, 2), stuck, WOOD)
	p.add(Painted.lathe([Vector2(0.034, -0.03), Vector2(0.030, -0.005), Vector2(0.0, 0.004)], 12), stuck, STEEL)


func _milk(p: Painted, at: Transform3D) -> void:
	p.add(Painted.lathe([Vector2(0.046, 0.0), Vector2(0.062, 0.012), Vector2(0.066, 0.045), Vector2(0.052, 0.085), Vector2(0.044, 0.105), Vector2(0.050, 0.126), Vector2(0.046, 0.126), Vector2(0.040, 0.106)], 20), at, JUG)
	p.add(Painted.lathe([Vector2(0.0605, 0.066), Vector2(0.0625, 0.070), Vector2(0.0575, 0.079), Vector2(0.056, 0.0785)], 20), at, MILK)
	p.add(Painted.lathe([Vector2(0.044, 0.110), Vector2(0.0, 0.112)], 16), at, MILK)
	p.add(Painted.tube([Vector3(0.046, 0.108, 0.0), Vector3(0.088, 0.106, 0.0), Vector3(0.092, 0.066, 0.0), Vector3(0.062, 0.038, 0.0)], [0.008, 0.0075, 0.0075, 0.009], 8, 4), at, JUG)
	p.add(Painted.tube([Vector3(-0.040, 0.108, 0.0), Vector3(-0.060, 0.128, 0.0)], [0.016, 0.009], 8, 2), at, JUG)


## A checked cloth with its corners up, and eggs in it.
func _eggs(p: Painted, at: Transform3D) -> void:
	var rows := []
	var n := 8
	for j in n + 1:
		var row := []
		for i in n + 1:
			var x := (i / float(n) - 0.5) * 2.0
			var z := (j / float(n) - 0.5) * 2.0
			var far := maxf(absf(x), absf(z))
			row.append(Vector3(x * 0.125, 0.004 + 0.050 * smoothstep(0.35, 1.0, far) * (0.55 + 0.45 * absf(x * z)) + 0.007 * sin(x * 6.0 + z * 4.0) * far, z * 0.125))
		rows.append(row)
	for j in n:
		for i in n:
			var paint: Array = CLOTH if (i + j) % 2 == 0 else (CHECK if i % 2 == 0 else Painted.mixed(CLOTH, CHECK, 0.5))
			var one := [[rows[j][i], rows[j][i + 1]], [rows[j + 1][i], rows[j + 1][i + 1]]]
			p.add(Painted.sheet(one), at, paint)
			p.add(Painted.sheet(one, false, true), at, paint)
	var i := 0
	for spot: Vector3 in [Vector3(-0.036, 0.030, 0.018), Vector3(0.030, 0.030, 0.034), Vector3(0.004, 0.030, -0.038), Vector3(0.002, 0.070, 0.006)]:
		var lies := Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 1.25 + 0.2 * i)
		p.add(Painted.lathe([Vector2(0.0, -0.028), Vector2(0.018, -0.022), Vector2(0.0265, -0.004), Vector2(0.024, 0.012), Vector2(0.014, 0.028), Vector2(0.0, 0.036)], 12), at * Transform3D(lies, spot), SHELLS[i % 3])
		i += 1


## The bowl with the berries (or what it is) for this bake: `bit` makes one of them.
func fill(bit: Callable, id: String) -> void:
	if is_instance_valid(_bowl):
		_bowl.queue_free()
	_bowl = Node3D.new()
	add_child(_bowl)
	_bowl.position = Vector3(-0.50, 0.0, 0.17)
	var p := Painted.new()
	p.add(Painted.lathe([Vector2(0.045, 0.0), Vector2(0.050, 0.008), Vector2(0.088, 0.040), Vector2(0.098, 0.066), Vector2(0.103, 0.068), Vector2(0.095, 0.060), Vector2(0.080, 0.036), Vector2(0.0, 0.026)], 22), Transform3D.IDENTITY, GLAZE)
	p.add(Painted.lathe([Vector2(0.0915, 0.048), Vector2(0.0945, 0.051), Vector2(0.0965, 0.058), Vector2(0.0955, 0.060)], 22), Transform3D.IDENTITY, MILK)
	_bowl.add_child(p.shown(true))
	for i in 15:
		var a := i * 2.4
		var r := 0.0175 * sqrt(i)
		var it: Node3D = bit.call(id, i)
		it.position = Vector3(cos(a) * r, 0.052 - r * 0.22 + 0.006 * (i % 3), sin(a) * r)
		it.rotation = Vector3(0.25 * sin(a), a, 0.25 * cos(a))
		_bowl.add_child(it)
	_bowl.scale = Vector3.ONE * 0.5
	create_tween().tween_property(_bowl, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
