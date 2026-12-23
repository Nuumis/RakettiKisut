extends "res://scripts/home/goods/thing.gd"
## Fishes of painted wood that swim round and round under the ceiling. (Its place is on the ceiling.)

var _ring: Node3D
var _time := 0.0


func set_up() -> void:
	_ring = joint()
	part(paint, Transform3D.IDENTITY, _ring, false)


func _process(delta: float) -> void:
	_time += delta
	_ring.rotation = Vector3(0.020 * sin(_time * 0.8), -_time * 0.16, 0.020 * sin(_time * 0.7 + 1.0))


static func paint_whole(p: Paint) -> void:
	p.take(paint, Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.0, 0.92, 0.0)))


static func _fish(p: Paint, at: Transform3D, s: float, one: Array, two: Array, which: int) -> void:
	# Its head is toward +X.
	var line := []
	for k in 25:
		var a := k * TAU / 24.0
		line.append(Vector2(cos(a) * 0.105, sin(a) * (0.062 if which != 1 else 0.080) * (1.0 - 0.18 * cos(a))) * s)
	line.pop_back()
	p.add(Paint.plate(line, 0.030 * s, 0.010 * s), at, one)
	p.add(Paint.plate([Vector2(-0.085, 0.0) * s, Vector2(-0.165, 0.062) * s, Vector2(-0.148, 0.0) * s, Vector2(-0.165, -0.062) * s], 0.022 * s, 0.007 * s), at, two)
	p.add(Paint.plate([Vector2(-0.040, 0.052) * s, Vector2(0.045, 0.054) * s, Vector2(0.0, 0.100) * s, Vector2(-0.055, 0.095) * s], 0.018 * s, 0.006 * s), at, two)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.013 * s, 9, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3(0.058, 0.014, side * 0.0155) * s), Pal.DARK)
		if which == 0:
			for k in 2:
				p.add(Paint.block(Vector3(0.020, 0.100 - k * 0.012, 0.003) * s, 0.001), at * Transform3D(Basis(), Vector3(0.012 - k * 0.050, 0.0, side * 0.0155) * s), two)
		elif which == 1:
			for k in 5:
				p.add(Paint.ball(0.012 * s, 8, 5), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.25)), Vector3(0.012 - 0.026 * (k % 3), 0.030 - 0.028 * (k / 2), side * 0.0155) * s), two)
		else:
			p.add(Paint.plate(Paint.heart(0.052 * s), 0.004, 0.001), at * Transform3D(Basis(), Vector3(-0.018, -0.002, side * 0.0155) * s), two)


static func paint(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, -0.030), Vector2(0.020, -0.028), Vector2(0.050, -0.008), Vector2(0.052, 0.0), Vector2(0.0, 0.0)], 14), Transform3D.IDENTITY, GOLD)
	p.add(Paint.tube([Vector3(0.0, -0.02, 0.0), Vector3(0.0, -0.26, 0.0)], 0.004, 5, 1), Transform3D.IDENTITY, GOLD)
	p.add(Paint.hoop(0.30, 0.013, 36, 7), Transform3D(Basis(), Vector3(0.0, -0.40, 0.0)), OAK)
	p.add(Paint.ball(0.024, 10, 7), Transform3D(Basis(), Vector3(0.0, -0.265, 0.0)), Join.VELVET)
	var paints := [[Pal.CLOTH["PEACH"], CREAM], [TEAL, GOLD], [ROSE, CREAM], [Pal.YELLOW, TEAL], [Pal.CLOTH["SKY"], CREAM], [Join.VELVET, GOLD]]
	for k in 6:
		var a := k * TAU / 6.0
		var rim := Vector3(cos(a) * 0.30, -0.40, sin(a) * 0.30)
		if k % 2 == 0:
			p.add(Paint.tube([rim, Vector3(0.0, -0.26, 0.0)], 0.003, 4, 1), Transform3D.IDENTITY, GOLD)
		var low := -0.60 - 0.13 * (k % 3)
		p.add(Paint.tube([rim, Vector3(rim.x, low + 0.05, rim.z)], 0.0025, 4, 1), Transform3D.IDENTITY, GOLD)
		_fish(p, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(rim.x, low, rim.z)), 1.0 - 0.10 * (k % 2), paints[k][0], paints[k][1], k % 3)
	p.add(Paint.tube([Vector3(0.0, -0.27, 0.0), Vector3(0.0, -0.66, 0.0)], 0.0025, 4, 1), Transform3D.IDENTITY, GOLD)
	p.add(Paint.plate(Paint.star(5, 0.075, 0.040), 0.030, 0.012), Transform3D(Basis(), Vector3(0.0, -0.70, 0.0)), Pal.YELLOW)
