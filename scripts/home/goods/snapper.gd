extends "res://scripts/home/goods/thing.gd"
## A plant with a mouth. It follows her with its head and opens it when she comes near; when she gives
## it a biscuit it snaps, munches and smacks its lips. Its front is toward -Z.

const NECK := Vector3(0.0, 0.50, 0.02)

var _stem: Node3D
var _low: Node3D
var _high: Node3D
var _cookie: Node3D
var _hearts: Node3D
var _time := 0.0
var _turn := 0.0
var _open := 0.0
var _eats := -1.0
var _snapped := false


func set_up() -> void:
	part(paint_pot)
	_stem = joint(NECK)
	_low = joint(Vector3(0.0, 0.145, -0.020), _stem)
	_high = joint(Vector3(0.0, 0.145, -0.020), _stem)
	part(_paint_stem, Transform3D.IDENTITY, _stem)
	part(_paint_jaw.bind(false), Transform3D.IDENTITY, _low)
	part(_paint_jaw.bind(true), Transform3D.IDENTITY, _high)
	_cookie = joint()
	_cookie.visible = false
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.001), Vector2(0.036, 0.007), Vector2(0.0, 0.012)], 14), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Pal.CLOTH["MUSTARD"]), Transform3D.IDENTITY, _cookie)
	_hearts = Rising.of("heart")
	add_child(_hearts)
	room.solid_round(0.19, 0.9, in_room().origin)
	shades(Vector2(0.32, 0.32))
	spot(Vector3(0.0, 0.0, -0.1), func() -> String: return "[E]  Anna keksi" if _eats < 0.0 else "", func(_who: Node) -> void:
		_eats = 0.0
		_snapped = false, Vector2(0.12, 0.12), 0.95)


func _process(delta: float) -> void:
	_time += delta
	var off := global_transform.affine_inverse() * her.global_position
	var near := Vector2(off.x, off.z).length()
	_turn = lerp_angle(_turn, clampf(atan2(-off.x, -off.z), -1.3, 1.3) if near < 3.2 else 0.3 * sin(_time * 0.4), delta * 3.0)
	var wants := 0.0
	var nod := 0.10 * sin(_time * 1.2)
	if _eats >= 0.0:
		_eats += delta
		if _eats < 0.75:
			wants = 1.0
			var t := _eats / 0.75
			var to: Vector3 = _stem.transform * Vector3(0.0, 0.150, -0.17)
			_cookie.visible = true
			_cookie.position = (off + Vector3(0.0, 0.55, 0.0)).lerp(to, t) + Vector3(0.0, 0.35 * sin(t * PI), 0.0)
			_cookie.rotation = Vector3(t * 7.0, 0.0, 0.0)
		elif _eats < 2.6:
			if not _snapped:
				_snapped = true
				_cookie.visible = false
				_open = 0.0
				Tones.play("home_snap", -8.0)
				_stem.scale = Vector3(1.15, 0.80, 1.15)
			wants = 0.22 * maxf(0.0, sin(_eats * 15.0))
			if fmod(_eats, 0.42) < delta:
				Sfx.play("crunch", -20.0, randf_range(1.1, 1.3))
			nod = 0.12 * sin(_eats * 15.0)
		else:
			_eats = -1.0
			_hearts.fling(NECK + Vector3(0.0, 0.42, 0.0), 1.0)
			Tones.play("home_spring", -14.0, 1.2)
	elif near < 1.1:
		wants = 0.45 + 0.12 * sin(_time * 3.0)
	_open = move_toward(_open, wants, delta * (9.0 if wants < _open else 3.5))
	_stem.scale = _stem.scale.lerp(Vector3.ONE, minf(delta * 7.0, 1.0))
	_stem.basis = Basis(Vector3.UP, _turn).scaled_local(_stem.scale) * Basis(Vector3.RIGHT, nod)
	_low.rotation.x = -0.52 * _open
	_high.rotation.x = 0.62 * _open


static func paint_whole(p: Paint) -> void:
	paint_pot(p)
	var at := Transform3D(Basis(Vector3.UP, 0.25), NECK)
	p.take(_paint_stem, at)
	p.take(_paint_jaw.bind(false), at * Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0.0, 0.145, -0.020)))
	p.take(_paint_jaw.bind(true), at * Transform3D(Basis(Vector3.RIGHT, 0.34), Vector3(0.0, 0.145, -0.020)))


static func paint_pot(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.105, 0.0), Vector2(0.125, 0.030), Vector2(0.158, 0.180), Vector2(0.176, 0.186), Vector2(0.182, 0.210), Vector2(0.172, 0.236), Vector2(0.148, 0.236), Vector2(0.144, 0.205), Vector2(0.0, 0.205)], 26), Transform3D.IDENTITY, Pal.CLOTH["SKY"])
	p.add(Paint.lathe([Vector2(0.0, 0.200), Vector2(0.080, 0.214), Vector2(0.148, 0.206)], 20), Transform3D.IDENTITY, Pal.COFFEE_PAIR)
	for k in 12:
		var a := k * TAU / 12.0
		p.add(Paint.ball(0.016, 9, 6), Transform3D(Basis(), Vector3(cos(a) * 0.146, 0.095 + 0.035 * (k % 2), sin(a) * 0.146)), CREAM)
	p.add(Paint.tube([Vector3(0.0, 0.20, 0.0), Vector3(0.045, 0.30, 0.02), Vector3(0.020, 0.42, 0.045), Vector3(0.0, 0.51, 0.02)], [0.032, 0.027, 0.024, 0.025], 11, 3), Transform3D.IDENTITY, Pal.PINE)
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		var out := Vector3(cos(a), 0.0, sin(a))
		p.add(Paint.bar([out * 0.02 + Vector3.UP * 0.215, out * 0.12 + Vector3.UP * (0.32 + 0.02 * (k % 2)), out * 0.24 + Vector3.UP * 0.345, out * 0.32 + Vector3.UP * 0.275], [0.030, 0.100, 0.085, 0.010], 0.010, Vector3.UP, 0.004), Transform3D.IDENTITY, Paint.tones(Pal.PINE, 0.10, 3)[k % 3])


static func _paint_stem(p: Paint) -> void:
	p.add(Paint.tube([Vector3(0.0, -0.01, 0.0), Vector3(0.0, 0.07, 0.035), Vector3(0.0, 0.145, 0.0)], [0.026, 0.030, 0.050], 11, 3), Transform3D.IDENTITY, Pal.PINE)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.bar([Vector3(side * 0.02, 0.02, 0.02), Vector3(side * 0.10, 0.075, 0.035), Vector3(side * 0.18, 0.035, 0.03)], [0.022, 0.066, 0.008], 0.010, Vector3.UP, 0.004), Transform3D.IDENTITY, Paint.tone(Pal.PINE, 0.08))


## Half a head like a round pod, open toward -Z; the upper half has the eyes.
static func _paint_jaw(p: Paint, upper: bool) -> void:
	var skin := [Color("d95b52"), Color("a03b42")]
	var inside := [Color("f2a08c"), Color("c86f68")]
	var up := 1.0 if upper else -1.0
	var rows := []
	for j in 7:
		var t := j / 6.0
		var row := PackedVector3Array()
		for k in 25:
			var a := k * TAU / 24.0
			row.append(Vector3(cos(a) * 0.158 * cos(t * PI * 0.5), up * (0.004 + sin(t * PI * 0.5) * (0.125 if upper else 0.095)), -0.115 + sin(a) * 0.170 * cos(t * PI * 0.5)))
		rows.append(row)
	p.add(Paint.sheet(rows, true, not upper), Transform3D.IDENTITY, skin)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.156, 0.0), Vector2(0.158, 0.004), Vector2(0.0, 0.005)], 24), Transform3D(Basis.from_scale(Vector3(1.0, up, 1.076)), Vector3(0.0, 0.002 * up, -0.115)), inside)
	var lip := []
	for k in 25:
		var a := k * TAU / 24.0
		lip.append(Vector3(cos(a) * 0.160, 0.004 * up, -0.115 + sin(a) * 0.172))
	p.add(Paint.tube(lip, 0.0125, 7, 1), Transform3D.IDENTITY, CREAM)
	for k in 7:
		var a := PI * (1.12 + 0.76 * k / 6.0) + (0.0 if upper else 0.06)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.010, 0.018), Vector2(0.0, 0.034)], 9), Transform3D(Basis.from_scale(Vector3(1.0, -up, 1.0)), Vector3(cos(a) * 0.148, 0.0, -0.115 + sin(a) * 0.160)), Pal.WHITE)
	if upper:
		for side: float in [-1.0, 1.0]:
			p.add(Paint.ball(0.036, 14, 9), Transform3D(Basis(), Vector3(side * 0.058, 0.128, -0.125)), Pal.WHITE)
			p.add(Paint.ball(0.017, 10, 7), Transform3D(Basis(), Vector3(side * 0.054, 0.134, -0.150)), Pal.DARK)
		for spot2: Array in [[0.10, 0.075, -0.055, 0.020], [-0.115, 0.060, -0.085, 0.017], [0.0, 0.115, -0.045, 0.022], [-0.055, 0.105, -0.035, 0.014], [0.125, 0.045, -0.13, 0.015]]:
			p.add(Paint.ball(spot2[3], 9, 6), Transform3D(Basis(), Vector3(spot2[0], spot2[1], spot2[2])), CREAM)
	else:
		p.add(Paint.bar([Vector3(0.0, 0.012, -0.03), Vector3(0.0, 0.022, -0.14), Vector3(0.0, 0.012, -0.24)], [0.050, 0.066, 0.040], 0.018, Vector3.UP, 0.008), Transform3D.IDENTITY, Join.VELVET)
