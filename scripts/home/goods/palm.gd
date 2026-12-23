extends "res://scripts/home/goods/cat_home.gd"
## A climbing tree for a cat, like a palm on a beach: a trunk wound with rope, a nest on a branch, a cave
## with two eyes in it, and a crown of felt leaves. A ginger cat lives in it.

var _ball: Node3D
var _crown: Node3D
var _time := 0.0

func set_up() -> void:
	part(paint_tree)
	_crown = joint(Vector3(0.05, 1.72, 0.20))
	part(paint_crown, Transform3D.IDENTITY, _crown)
	_ball = joint(Vector3(0.36, 1.13, 0.36))
	part(paint_toy, Transform3D.IDENTITY, _ball)
	stands(Vector3(0.62, 1.2, 0.50), Vector3(0.0, 0.0, 0.27))
	place = Transform3D(Basis(Vector3.UP, PI + 0.35), Vector3(-0.23, 0.865, 0.275))
	how = {"work": "sit", "also": ["loaf", "sleep", "wash"], "every": Vector2(20.0, 50.0), "coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "stripes": [Color("c9702f"), Color("9c5224")]}, "size": 0.78, "greets": false}
	hand = 0.20
	move_in(Vector3(-0.1, 0.0, 0.72))

func _process(delta: float) -> void:
	_time += delta
	var push := 0.10 + 0.5 * maxf(0.0, 1.0 - away(Vector3(0.36, 0.0, 0.36)) * 1.3)
	_ball.rotation = Vector3(sin(_time * 2.3) * push, 0.0, cos(_time * 1.9) * push)
	_crown.rotation = Vector3(sin(_time * 0.7) * 0.015, 0.0, cos(_time * 0.55) * 0.02)


static func palm(t: float) -> Vector3:
	return Vector3(-0.035 * sin(t * PI) + 0.05 * t, 0.05 + 1.67 * t, 0.22 - 0.02 * t)


static func paint_tree(p: Paint) -> void:
	var rope := [Color("d9bb84"), Color("a98a5a")]
	# The base, a small beach with a towel's edge, and the trunk wound with rope.
	p.add(Paint.plate(Paint.round_rect(0.68, 0.52, 0.16, 7), 0.050, 0.018), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.026, 0.27)), Pal.SAND)
	p.add(Paint.plate(Paint.round_rect(0.62, 0.46, 0.14, 7), 0.012, 0.004), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.054, 0.27)), [Color("f7efc9"), Color("d8c79a")])
	var trunk := []
	for k in 14:
		trunk.append(palm(k / 13.0))
	p.add(Paint.tube(trunk, 0.046, 12, 1), Transform3D.IDENTITY, Paint.tone(rope, -0.12))
	for k in 64:
		var t := (k + 0.5) / 64.0
		var way := (palm(t + 0.01) - palm(t - 0.01)).normalized()
		p.add(Paint.hoop(0.048, 0.0145, 14, 5), Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis(Vector3.RIGHT, 0.10), palm(t)), Paint.tones(rope, 0.05, 3)[k % 3] if (k / 8) % 3 != 1 else [Color("8fc0a0"), Color("63947a")])
	# The nest of the cat on a strong branch, soft inside, and a round step half way up.
	var nest := Vector3(-0.23, 0.80, 0.275)
	p.add(Paint.tube([palm(0.30), palm(0.30) + Vector3(-0.09, 0.10, 0.02), nest + Vector3(0.0, -0.02, 0.0)], [0.036, 0.038, 0.046], 10, 3), Transform3D.IDENTITY, NUT)
	p.add(Paint.lathe([Vector2(0.0, -0.030), Vector2(0.150, -0.026), Vector2(0.235, 0.020), Vector2(0.250, 0.068), Vector2(0.236, 0.088), Vector2(0.215, 0.066), Vector2(0.0, 0.055)], 24), Transform3D(Basis(), nest), Join.VELVET)
	p.add(Paint.lathe([Vector2(0.0, 0.050), Vector2(0.180, 0.050), Vector2(0.200, 0.070), Vector2(0.170, 0.085), Vector2(0.0, 0.070)], 20), Transform3D(Basis(), nest), CREAM)
	for k in 10:
		var a := k * TAU / 10.0
		p.add(Paint.plate(Paint.round_edge(0.020, 10), 0.010, 0.004), Transform3D(Basis(Vector3.UP, PI * 0.5 - a), nest + Vector3(cos(a) * 0.247, 0.030, sin(a) * 0.247)), GOLD)
	# A thin branch that a toy hangs from.
	p.add(Paint.tube([palm(0.60), palm(0.60) + Vector3(0.14, 0.10, 0.05), Vector3(0.30, 1.20, 0.33), Vector3(0.36, 1.13, 0.36)], [0.020, 0.015, 0.011, 0.007], 8, 4), Transform3D.IDENTITY, NUT)
	var step := Vector3(0.235, 0.470, 0.280)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.026, 0.40), Vector2(0.0, 0.40)], 10), Transform3D(Basis(), Vector3(step.x, 0.055, step.z)), rope)
	for k in 15:
		p.add(Paint.hoop(0.031, 0.0130, 12, 5), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(step.x, 0.070 + k * 0.0262, step.z)), Paint.tones(rope, 0.05, 3)[k % 3])
	p.add(Paint.lathe([Vector2(0.0, -0.020), Vector2(0.165, -0.018), Vector2(0.178, 0.0), Vector2(0.165, 0.020), Vector2(0.0, 0.026)], 22), Transform3D(Basis(), step), TEAL)
	p.add(Paint.hoop(0.175, 0.010, 26, 5), Transform3D(Basis(), step), GOLD)
	# A cave at the foot with two eyes in it, and a mouse that has lost its way.
	var cave := Vector3(-0.150, 0.055, 0.300)
	p.add(Paint.lathe([Vector2(0.175, 0.0), Vector2(0.182, 0.10), Vector2(0.158, 0.20), Vector2(0.100, 0.272), Vector2(0.0, 0.300)], 22), Transform3D(Basis(), cave), Pal.CLOTH["SKY"])
	var mouth := Transform3D(Basis(Vector3.RIGHT, -0.10), cave + Vector3(0.0, 0.112, 0.155))
	p.add(Paint.plate(Paint.round_edge(0.086, 20), 0.050, 0.008), mouth, Pal.COFFEE_PAIR)
	p.add(Paint.hoop(0.088, 0.013, 22, 6), mouth * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.024)), CREAM)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.010, 8, 5), mouth * Transform3D(Basis.from_scale(Vector3(1.0, 1.25, 0.5)), Vector3(side * 0.024, 0.006, 0.026)), [Color("ffe58a")])
		p.add(Paint.plate([Vector2(-0.055, 0.0), Vector2(0.055, 0.0), Vector2(0.0, 0.085)], 0.030, 0.010), Transform3D(Basis(Vector3.BACK, side * -0.45), cave + Vector3(side * 0.100, 0.245, 0.0)), Pal.CLOTH["SKY"])
	var mouse := Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.175, 0.060, 0.430))
	p.add(Paint.ball(0.032, 10, 7), mouse * Transform3D(Basis.from_scale(Vector3(0.85, 0.80, 1.35)), Vector3(0.0, 0.022, 0.0)), Pal.GREY)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.014, 8, 5), mouse * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.4)), Vector3(side * 0.020, 0.046, 0.022)), Pal.ROSE)
	p.add(Paint.tube([mouse * Vector3(0.0, 0.020, -0.040), mouse * Vector3(0.02, 0.012, -0.075), mouse * Vector3(-0.01, 0.010, -0.11)], [0.004, 0.003, 0.002], 5, 2), Transform3D.IDENTITY, Pal.ROSE)


## Nine long leaves of felt that bow outward, and three coconuts.
static func paint_crown(p: Paint) -> void:
	for k in 9:
		var a := k * TAU / 9.0 + 0.2
		var long := 0.46 + 0.08 * sin(k * 2.4)
		var lift := 0.17 + 0.07 * cos(k * 1.7)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a))
		var leaf: Array = Paint.tones(Pal.LEAF, 0.16, 4)[k % 4]
		for half: float in [-1.0, 1.0]:
			var rows := []
			for j in 9:
				var t := j / 8.0
				var spine := out * long * (t - 0.10 * t * t) + Vector3.UP * (lift * sin(t * PI * 0.62) * 1.25 - 0.36 * t * t)
				var wide := 0.088 * pow(sin(minf(t * 1.06 + 0.04, 1.0) * PI), 0.65) * (1.0 - 0.16 * float(j % 2 == 1))
				var drop := Vector3.DOWN * wide * 0.42
				rows.append(PackedVector3Array([spine, spine + side * half * wide * 0.55 + drop * 0.35, spine + side * half * wide + drop]))
			if half > 0.0:
				rows.reverse()
			p.skin(rows, leaf if half > 0.0 else Paint.tone(leaf, 0.07), false, 0.0, true)
	for k in 3:
		var a := k * TAU / 3.0 + 0.9
		p.add(Paint.ball(0.050, 11, 8), Transform3D(Basis(), Vector3(cos(a) * 0.060, -0.035, sin(a) * 0.060)), NUT)
		for j in 3:
			p.add(Paint.ball(0.007, 5, 4), Transform3D(Basis(), Vector3(cos(a) * 0.106, -0.028 - 0.012 * float(j == 1), sin(a) * 0.106) + Vector3(-sin(a), 0.0, cos(a)) * (j - 1) * 0.013), Pal.DARK)


static func paint_toy(p: Paint) -> void:
	p.add(Paint.tube([Vector3.ZERO, Vector3(0.0, -0.40, 0.0)], 0.0045, 5, 2), Transform3D.IDENTITY, CREAM)
	p.add(Paint.ball(0.038, 12, 8), Transform3D(Basis(), Vector3(0.0, -0.430, 0.0)), Join.VELVET)
	p.add(Paint.hoop(0.037, 0.005, 16, 5), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, -0.430, 0.0)), GOLD)
	for k in 3:
		p.add(Paint.plate([Vector2(0.0, 0.0), Vector2(0.012, -0.035), Vector2(0.0, -0.075), Vector2(-0.012, -0.035)], 0.004, 0.001), Transform3D(Basis(Vector3.UP, k * 2.1) * Basis(Vector3.BACK, 0.25), Vector3(0.0, -0.463, 0.0)), [TEAL, GOLD, Pal.CLOTH["SKY"]][k])


static func paint_tree_whole(p: Paint) -> void:
	paint_tree(p)
	p.take(paint_crown, Transform3D(Basis(), Vector3(0.05, 1.72, 0.20)))
	p.take(paint_toy, Transform3D(Basis(), Vector3(0.36, 1.13, 0.36)))
