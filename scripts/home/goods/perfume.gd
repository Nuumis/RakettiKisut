extends "res://scripts/home/goods/thing.gd"
## A big bottle of scent with a ball to squeeze: puff, and stars and hearts fly over her. It stands on a small table.

var _ball: Node3D
var _stars: Node3D
var _hearts: Node3D
var _since := 9.0


func set_up() -> void:
	part(paint)
	_ball = joint(Vector3(0.155, 0.700, 0.0))
	part(_paint_ball, Transform3D.IDENTITY, _ball)
	_stars = Rising.of("star")
	add_child(_stars)
	_hearts = Rising.of("heart")
	add_child(_hearts)
	room.solid_round(0.19, 0.85, in_room().origin)
	shades(Vector2(0.34, 0.34))
	spot(Vector3(0.0, 0.0, 0.0), func() -> String: return "[E]  Tuoksuta" if _since > 1.6 else "", _puff, Vector2(0.12, 0.12), 0.95)


func _puff(who: Node) -> void:
	_since = 0.0
	Tones.play("home_blow", -9.0, 1.9)
	who.girl.react("laugh")
	var at: Vector3 = global_transform.affine_inverse() * (who.global_position + who.global_basis.y * 0.9)
	for k in 7:
		var place := at + Vector3(randf_range(-0.30, 0.30), randf_range(-0.35, 0.25), randf_range(-0.30, 0.30))
		(_stars if k % 3 != 0 else _hearts).fling(place, 0.9)
		await get_tree().create_timer(0.07).timeout
	Sfx.play("sparkle", -18.0, 1.2)


func _process(delta: float) -> void:
	_since += delta
	var squeeze := exp(-_since * 6.0) * absf(cos(_since * 12.0)) if _since < 1.5 else 0.0
	_ball.scale = Vector3(1.0 + 0.12 * squeeze, 1.0 - 0.42 * squeeze, 1.0 + 0.12 * squeeze)


static func paint_whole(p: Paint) -> void:
	paint(p)
	p.take(_paint_ball, Transform3D(Basis(), Vector3(0.155, 0.700, 0.0)))


static func paint(p: Paint) -> void:
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		p.add(Paint.tube([Vector3(cos(a) * 0.170, 0.0, sin(a) * 0.170), Vector3(cos(a) * 0.150, 0.06, sin(a) * 0.150), Vector3(cos(a) * 0.080, 0.24, sin(a) * 0.080), Vector3(cos(a) * 0.130, 0.440, sin(a) * 0.130)], [0.018, 0.014, 0.014, 0.018], 8, 3), Transform3D.IDENTITY, GOLD)
	p.add(Paint.ball(0.030, 10, 7), Transform3D(Basis(), Vector3(0.0, 0.245, 0.0)), GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.440), Vector2(0.182, 0.440), Vector2(0.194, 0.455), Vector2(0.182, 0.470), Vector2(0.0, 0.471)], 26), Transform3D.IDENTITY, CREAM, 0.4)
	p.add(Paint.plate(Paint.round_edge(0.150, 72, 12, 0.010), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.473, 0.0)), ROSE)
	# The bottle: a cat of pink glass, sitting, with a stopper of brass between its ears.
	var glass := [Color("f6b7c6"), Color("d583a2")]
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.080, 0.0), Vector2(0.098, 0.025), Vector2(0.098, 0.075), Vector2(0.070, 0.125), Vector2(0.046, 0.140), Vector2(0.0, 0.142)], 26), Transform3D(Basis(), Vector3(0.0, 0.475, 0.0)), glass)
	p.add(Paint.lathe([Vector2(0.076, 0.022), Vector2(0.0995, 0.030), Vector2(0.0995, 0.058), Vector2(0.092, 0.066)], 26), Transform3D(Basis(), Vector3(0.0, 0.475, 0.0)), [Color("fde4ea")])
	p.add(Paint.ball(0.066, 20, 12), Transform3D(Basis.from_scale(Vector3(1.10, 0.90, 1.0)), Vector3(0.0, 0.650, 0.0)), glass)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.026, -0.01), Vector2(0.026, -0.01), Vector2(0.004, 0.048), Vector2(-0.004, 0.048)], 0.020, 0.007), Transform3D(Basis(Vector3.BACK, side * -0.42), Vector3(side * 0.042, 0.696, 0.0)), glass)
		p.add(Paint.tube([Vector3(side * 0.036, 0.660, 0.056), Vector3(side * 0.024, 0.652, 0.062), Vector3(side * 0.012, 0.660, 0.065)], 0.0028, 5, 2), Transform3D.IDENTITY, Pal.DARK)
	p.add(Paint.ball(0.005, 7, 5), Transform3D(Basis(), Vector3(0.0, 0.642, 0.067)), Pal.DARK)
	p.add(Paint.hoop(0.050, 0.010, 20, 6), Transform3D(Basis(), Vector3(0.0, 0.612, 0.0)), GOLD)
	p.add(Paint.plate(Paint.heart(0.040), 0.014, 0.005), Transform3D(Basis(), Vector3(0.0, 0.596, 0.056)), GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.024), Vector2(0.026, 0.030), Vector2(0.022, 0.048), Vector2(0.0, 0.054)], 14), Transform3D(Basis(), Vector3(0.0, 0.700, 0.0)), GOLD)
	p.add(Paint.tube([Vector3(0.015, 0.728, 0.0), Vector3(0.070, 0.745, 0.0), Vector3(0.120, 0.715, 0.0)], 0.0055, 6, 3), Transform3D.IDENTITY, GOLD)


static func _paint_ball(p: Paint) -> void:
	p.add(Paint.ball(0.044, 16, 10), Transform3D(Basis.from_scale(Vector3(1.15, 0.92, 0.92)), Vector3.ZERO), Join.VELVET)
	p.add(Paint.hoop(0.018, 0.007, 14, 6), Transform3D(Basis(Vector3.BACK, 1.0), Vector3(-0.040, 0.018, 0.0)), GOLD)
	for k in 6:
		var a := k * TAU / 6.0
		p.add(Paint.tube([Vector3(0.050, 0.0, 0.0), Vector3(0.066 + cos(a) * 0.006, -0.030, sin(a) * 0.012), Vector3(0.066 + cos(a) * 0.010, -0.085, sin(a) * 0.016)], [0.006, 0.006, 0.005], 5, 2), Transform3D.IDENTITY, GOLD)
