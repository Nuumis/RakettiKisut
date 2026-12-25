extends RefCounted
## What she has got to remember the planets by: one small thing for each story that she has seen to its
## end, on a shelf in the kokoelmahuone. Each is painted round (0, 0, 0) on its foot, its front toward +Z.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")

const GOLD := [Color("f0c95e"), Color("bb8f36")]
const SNOW := [Color("fdfbf2"), Color("cbd3da")]
const RED := [Color("d1443f"), Color("962f38")]
const TEAL := [Color("4fa39b"), Color("357873")]
const WOOD := [Color("a86f45"), Color("764a33")]
const LEAF := [Color("5fa35f"), Color("3d7552")]

## Under which name the step of the story is saved, and at which step it is done.
const STORIES := [["rocket_fixed", 1], ["snail", 3], ["race", 3], ["seal", 2], ["fawn", 3], ["mars", 4], ["jungle", 4], ["maze", 3], ["winter", 3], ["cube", 5], ["climb", 3], ["sky", 6]]


## Which of them she has.
static func hers() -> Array:
	return range(STORIES.size()).filter(func(k: int) -> bool: return int(Game.extra.get(STORIES[k][0], 0)) >= STORIES[k][1])


static func paint(p: Paint, k: int) -> void:
	[_rocket, _snail, _sled, _seal, _antlers, _rover, _banana, _maze, _tree, _house, _bell, _stone][k].call(p)


static func _at(x: float, y: float, z: float, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(turn).scaled_local(size), Vector3(x, y, z))


static func _rocket(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.03), Vector2(0.040, 0.03), Vector2(0.062, 0.10), Vector2(0.058, 0.17), Vector2(0.040, 0.215), Vector2(0.0, 0.215)], 18), Transform3D.IDENTITY, SNOW)
	p.add(Paint.lathe([Vector2(0.0, 0.20), Vector2(0.044, 0.208), Vector2(0.026, 0.250), Vector2(0.0, 0.285)], 18), Transform3D.IDENTITY, RED)
	for k in 3:
		var a := k * TAU / 3.0 + PI * 0.5
		p.add(Paint.plate([Vector2(0.040, 0.10), Vector2(0.040, 0.03), Vector2(0.095, 0.0), Vector2(0.085, 0.055)], 0.014, 0.004), Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO), RED)
	p.add(Paint.hoop(0.022, 0.006, 16, 6), _at(0.0, 0.150, 0.060), GOLD)
	p.add(Paint.plate(Paint.round_edge(0.021, 14), 0.006, 0.002), _at(0.0, 0.150, 0.059), [Color("8fd0e6"), Color("5c9ab6")])


## The flying stone of the two planets side by side, on a little foot, with two meteors.
static func _stone(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.056, 0.016), Vector2(0.022, 0.026), Vector2(0.026, 0.050), Vector2(0.0, 0.050)], 16), Transform3D.IDENTITY, GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.045), Vector2(0.050, 0.115), Vector2(0.044, 0.155), Vector2(0.0, 0.225)], 6), Transform3D.IDENTITY, [Color("a884e6"), Color("7250b4")])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.020, 7, 5), _at(0.088 * side, 0.020, 0.02), [Color("e07a3a"), Color("a14a2c")])


static func _snail(p: Paint) -> void:
	var body := [Color("f3d9a6"), Color("c9a577")]
	p.add(Paint.tube([Vector3(0.105, 0.016, 0.0), Vector3(0.02, 0.022, 0.0), Vector3(-0.065, 0.030, 0.0), Vector3(-0.100, 0.070, 0.0), Vector3(-0.105, 0.115, 0.0)], [0.006, 0.022, 0.028, 0.026, 0.030], 10, 4), Transform3D.IDENTITY, body)
	for k in 26:
		var t := k / 25.0
		var a := t * TAU * 2.1 + 2.6
		var r := 0.078 * (1.0 - t * 0.86)
		p.add(Paint.ball(0.036 * (1.0 - 0.45 * t), 9, 6), _at(0.025 + cos(a) * r, 0.110 + sin(a) * r, 0.012 * sin(t * 9.0) + t * 0.016), Paint.tones([Color("b679c9"), Color("80529a")], 0.10, 4)[k % 4])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(-0.108, 0.135, side * 0.012), Vector3(-0.120, 0.185, side * 0.026)], 0.0055, 6, 2), Transform3D.IDENTITY, body)
		p.add(Paint.ball(0.012, 8, 6), _at(-0.121, 0.190, side * 0.027), Pal.DARK)
		p.add(Paint.ball(0.008, 6, 4), _at(-0.126 + 0.004, 0.108, side * 0.026), Pal.ROSE)


static func _sled(p: Paint) -> void:
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(-0.115, 0.050, side * 0.045), Vector3(-0.105, 0.014, side * 0.045), Vector3(-0.03, 0.010, side * 0.045), Vector3(0.115, 0.010, side * 0.045)], 0.007, 7, 4), Transform3D.IDENTITY, GOLD)
		for x: float in [-0.055, 0.075]:
			p.add(Paint.tube([Vector3(x, 0.010, side * 0.045), Vector3(x, 0.062, side * 0.038)], 0.006, 6, 1), Transform3D.IDENTITY, GOLD)
	for k in 4:
		p.add(Paint.block(Vector3(0.205, 0.012, 0.024), 0.004), _at(0.008, 0.070, (k - 1.5) * 0.028), Paint.tones(GOLD, 0.08, 3)[k % 3])
	p.add(Paint.tube([Vector3(-0.115, 0.050, -0.045), Vector3(-0.125, 0.085, 0.0), Vector3(-0.115, 0.050, 0.045)], 0.006, 7, 4), Transform3D.IDENTITY, GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.018, 0.010), Vector2(0.008, 0.022), Vector2(0.010, 0.040), Vector2(0.036, 0.062), Vector2(0.040, 0.100), Vector2(0.034, 0.100), Vector2(0.0, 0.070)], 16), _at(0.03, 0.077, 0.0), GOLD)
	p.add(Paint.plate(Paint.star(5, 0.022, 0.010), 0.008, 0.002), _at(0.03, 0.155, 0.038), RED)


static func _seal(p: Paint) -> void:
	var fur := [Color("8fa6b8"), Color("647b92")]
	p.add(Paint.tube([Vector3(0.115, 0.020, 0.0), Vector3(0.06, 0.040, 0.0), Vector3(-0.01, 0.060, 0.0), Vector3(-0.050, 0.105, 0.0), Vector3(-0.055, 0.150, 0.0)], [0.010, 0.040, 0.056, 0.044, 0.040], 12, 5), Transform3D.IDENTITY, fur)
	p.add(Paint.ball(0.046, 14, 9), _at(-0.060, 0.165, 0.0), fur)
	p.add(Paint.ball(0.024, 10, 7), _at(-0.096, 0.156, 0.0, Vector3.ZERO, Vector3(1.0, 0.75, 1.3)), SNOW)
	p.add(Paint.ball(0.009, 7, 5), _at(-0.119, 0.166, 0.0), Pal.DARK)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0085, 8, 5), _at(-0.092, 0.182, side * 0.027), Pal.DARK)
		p.add(Paint.plate([Vector2(0.0, 0.0), Vector2(0.03, -0.045), Vector2(0.07, -0.052), Vector2(0.045, -0.010)], 0.012, 0.004), Transform3D(Basis(Vector3.RIGHT, -side * 0.7), Vector3(-0.045, 0.060, side * 0.045)), Paint.tone(fur, -0.10))
		p.add(Paint.plate([Vector2(0.0, 0.0), Vector2(0.05, 0.018), Vector2(0.045, -0.016)], 0.010, 0.003), Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, side * 0.45), Vector3(0.105, 0.022, 0.0)), Paint.tone(fur, -0.10))
	p.add(Paint.ball(0.046, 16, 10), _at(-0.088, 0.258, 0.0), GOLD)
	for k in 3:
		p.add(Paint.hoop(0.0455, 0.006, 22, 6), _at(-0.088, 0.258, 0.0, Vector3(0.3, k * PI / 3.0, 0.2)), RED)


static func _antlers(p: Paint) -> void:
	# A little wooden fawn with antlers that glow.
	var fur := [Color("d39a63"), Color("9d6b4a")]
	p.add(Paint.ball(0.050, 14, 9), _at(0.02, 0.105, 0.0, Vector3.ZERO, Vector3(1.30, 0.86, 0.80)), fur)
	for k in 4:
		p.add(Paint.tube([Vector3(-0.022 + 0.082 * (k % 2), 0.092, (k / 2 - 0.5) * 0.044), Vector3(-0.026 + 0.090 * (k % 2), 0.004, (k / 2 - 0.5) * 0.050)], [0.012, 0.009], 8, 1), Transform3D.IDENTITY, fur)
	p.add(Paint.tube([Vector3(-0.025, 0.115, 0.0), Vector3(-0.055, 0.165, 0.0)], [0.028, 0.020], 10, 1), Transform3D.IDENTITY, fur)
	p.add(Paint.ball(0.030, 12, 8), _at(-0.066, 0.182, 0.0, Vector3(0.0, 0.0, 0.35), Vector3(1.25, 0.95, 0.92)), fur)
	p.add(Paint.ball(0.007, 6, 4), _at(-0.103, 0.172, 0.0), Pal.DARK)
	for k in 5:
		p.add(Paint.ball(0.007, 6, 4), _at(0.0 + 0.016 * k, 0.146 - 0.003 * absf(k - 2.0), 0.012 * (k % 2) + 0.006), SNOW)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0065, 6, 4), _at(-0.080, 0.190, side * 0.023), Pal.DARK)
		p.add(Paint.ball(0.013, 8, 5), _at(-0.046, 0.204, side * 0.032, Vector3(side * 0.7, 0.0, 0.0), Vector3(0.7, 0.6, 1.6)), fur)
		for branch: Array in [[Vector3(-0.055, 0.206, side * 0.012), Vector3(-0.045, 0.245, side * 0.035), Vector3(-0.058, 0.290, side * 0.050)], [Vector3(-0.047, 0.238, side * 0.030), Vector3(-0.080, 0.262, side * 0.040)], [Vector3(-0.050, 0.262, side * 0.042), Vector3(-0.024, 0.286, side * 0.058)]]:
			p.add(Paint.tube(branch, 0.0055, 7, 3), Transform3D.IDENTITY, [Color("a8f0dc")])


static func _rover(p: Paint) -> void:
	p.add(Paint.ball(0.12, 16, 9), _at(0.0, 0.004, 0.0, Vector3.ZERO, Vector3(1.0, 0.22, 0.75)), [Color("d4754f"), Color("9b4d3e")])
	for x: float in [-0.055, 0.055]:
		for side: float in [-1.0, 1.0]:
			p.add(Paint.drum(0.030, 0.030, 0.024, 14, 0.006), _at(x, 0.052, side * 0.060 - 0.012, Vector3(PI * 0.5, 0.0, 0.0)), Pal.DARK)
			p.add(Paint.drum(0.013, 0.013, 0.028, 10, 0.003), _at(x, 0.052, side * 0.060 - 0.014, Vector3(PI * 0.5, 0.0, 0.0)), GOLD)
	p.add(Paint.block(Vector3(0.160, 0.040, 0.082), 0.014), _at(0.0, 0.084, 0.0), SNOW)
	p.add(Paint.block(Vector3(0.080, 0.036, 0.070), 0.014), _at(0.026, 0.118, 0.0), [Color("8fd0e6"), Color("5c9ab6")])
	p.add(Paint.tube([Vector3(-0.055, 0.10, 0.0), Vector3(-0.055, 0.19, 0.0)], 0.005, 6, 1), Transform3D.IDENTITY, GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.016), Vector2(0.034, 0.021), Vector2(0.0, 0.006)], 14), _at(-0.055, 0.188, 0.0, Vector3(0.5, 0.0, 0.3)), RED)


static func _banana(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.044, 0.018), Vector2(0.016, 0.030), Vector2(0.014, 0.055), Vector2(0.0, 0.060)], 16), Transform3D.IDENTITY, WOOD)
	for k in 3:
		var line := []
		for i in 9:
			var a := -0.35 + i * 0.235
			line.append(Vector3(cos(a) * 0.115 - 0.070, 0.130 + sin(a) * 0.115 - 0.040, 0.0))
		p.add(Paint.tube(line, [0.007, 0.018, 0.024, 0.026, 0.026, 0.024, 0.019, 0.010, 0.007], 9, 2), Transform3D(Basis(Vector3.UP, (k - 1) * 0.75 + 0.2), Vector3.ZERO), Paint.tones(GOLD, 0.10, 3)[k])
	p.add(Paint.ball(0.016, 9, 6), _at(-0.105, 0.178, 0.0), WOOD)


static func _maze(p: Paint) -> void:
	# A corner of the hedges, and a butterfly over it.
	for k in 9:
		var at := Vector2(k % 3 - 1, k / 3 - 1)
		if k in [1, 4, 5]:
			continue
		p.add(Paint.block(Vector3(0.064, 0.075, 0.064), 0.016), _at(at.x * 0.062, 0.040, at.y * 0.062), Paint.tones(LEAF, 0.08, 3)[k % 3])
	p.add(Paint.block(Vector3(0.196, 0.010, 0.196), 0.004), _at(0.0, 0.005, 0.0), [Color("e9cf9a"), Color("b99a6c")])
	p.add(Paint.tube([Vector3(0.062, 0.07, 0.0), Vector3(0.05, 0.15, 0.01), Vector3(0.02, 0.185, 0.02)], 0.003, 5, 3), Transform3D.IDENTITY, GOLD)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate(Paint.round_edge(0.040, 14), 0.006, 0.002), _at(0.02 + side * 0.036, 0.222, 0.026, Vector3(0.0, side * -0.45, side * 0.4), Vector3(0.95, 1.15, 1.0)), [Color("f29bb0"), Color("bd6782")])
		p.add(Paint.plate(Paint.round_edge(0.026, 12), 0.006, 0.002), _at(0.02 + side * 0.028, 0.178, 0.026, Vector3(0.0, side * -0.45, 0.0)), [Color("f7c76a"), Color("c08d43")])
		p.add(Paint.plate(Paint.round_edge(0.015, 10), 0.004, 0.001), _at(0.02 + side * 0.040, 0.226, 0.031, Vector3(0.0, side * -0.45, 0.0)), SNOW)
	p.add(Paint.ball(0.010, 8, 6), _at(0.02, 0.200, 0.030, Vector3.ZERO, Vector3(0.8, 3.4, 0.8)), Pal.DARK)


static func _tree(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.020, 0.045), Vector2(0.0, 0.045)], 10), Transform3D.IDENTITY, WOOD)
	p.add(Paint.ball(0.095, 14, 7), _at(0.0, 0.0, 0.0, Vector3.ZERO, Vector3(1.0, 0.16, 1.0)), SNOW)
	for k in 3:
		var y := 0.040 + k * 0.062
		var r := 0.090 - k * 0.022
		p.add(Paint.lathe([Vector2(0.0, y + 0.010), Vector2(r, y), Vector2(r * 0.55, y + 0.050), Vector2(0.0, y + 0.092)], 18), Transform3D.IDENTITY, Paint.tone(LEAF, -0.08 + 0.06 * k))
		p.add(Paint.hoop(r * 0.95, 0.007, 20, 5), _at(0.0, y + 0.003, 0.0, Vector3(PI * 0.5, 0.0, 0.0)), SNOW)
		for j in 6 - k:
			var a := j * TAU / (6 - k) + k * 0.7
			p.add(Paint.ball(0.0105, 8, 5), _at(cos(a) * r * 0.80, y + 0.026, sin(a) * r * 0.80), [[Color("ff8f7a")], [Color("ffe38c")], [Color("9fe3f0")]][(j + k) % 3])
	p.add(Paint.plate(Paint.star(5, 0.030, 0.013), 0.010, 0.003), _at(0.0, 0.272, 0.0), [Color("ffe38c")])


static func _house(p: Paint) -> void:
	p.add(Paint.block(Vector3(0.170, 0.050, 0.170), 0.006), _at(0.0, 0.025, 0.0), [Color("a9744c"), Color("754a37")])
	p.add(Paint.block(Vector3(0.174, 0.018, 0.174), 0.006), _at(0.0, 0.056, 0.0), LEAF)
	for k in 8:
		p.add(Paint.block(Vector3(0.050, 0.050, 0.100), 0.005), _at((k % 2 - 0.5) * 0.052 if k < 4 else (k % 2 - 0.5) * 0.052, 0.090 + (k / 2 % 2) * 0.050, 0.0), Paint.tones(SNOW if k % 3 else [Color("f3d9a6"), Color("c9a577")], 0.05, 3)[k % 3])
	p.add(Paint.plate([Vector2(-0.074, 0.0), Vector2(0.074, 0.0), Vector2(0.0, 0.070)], 0.120, 0.006), _at(0.0, 0.164, 0.0), RED)
	p.add(Paint.block(Vector3(0.032, 0.056, 0.006), 0.003), _at(-0.018, 0.094, 0.052), TEAL)
	p.add(Paint.block(Vector3(0.026, 0.026, 0.006), 0.003), _at(0.028, 0.112, 0.052), [Color("ffe9a6")])


static func _bell(p: Paint) -> void:
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(side * 0.085, 0.0, 0.0), Vector3(side * 0.074, 0.215, 0.0)], 0.011, 10, 1), Transform3D.IDENTITY, RED)
	p.add(Paint.tube([Vector3(-0.125, 0.236, 0.0), Vector3(0.0, 0.222, 0.0), Vector3(0.125, 0.236, 0.0)], 0.013, 9, 4), Transform3D.IDENTITY, RED)
	p.add(Paint.block(Vector3(0.170, 0.014, 0.016), 0.004), _at(0.0, 0.180, 0.0), RED)
	p.add(Paint.lathe([Vector2(0.0, 0.110), Vector2(0.020, 0.106), Vector2(0.034, 0.080), Vector2(0.040, 0.035), Vector2(0.054, 0.012), Vector2(0.046, 0.012), Vector2(0.0, 0.050)], 20), _at(0.0, 0.052, 0.0), GOLD)
	p.add(Paint.ball(0.014, 9, 6), _at(0.0, 0.062, 0.0), GOLD)
	p.add(Paint.hoop(0.011, 0.004, 12, 5), _at(0.0, 0.170, 0.0), GOLD)
