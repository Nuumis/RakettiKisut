extends "res://scripts/home/goods/thing.gd"
## A suit of armour with a cat's ears. It stands on guard by the door and salutes when she comes by; its
## visor opens then, and somebody small looks out. Its front is toward -Z.

const STEEL := [Color("b9c4cf"), Color("7f8c9f")]
const DARKER := [Color("8f9cae"), Color("616d82")]

var _arm: Node3D
var _visor: Node3D
var _eyes: Node3D
var _spear: Node3D
var _salute := 0.0
var _time := 0.0
var _near := false
var _left := 0.0


func set_up() -> void:
	part(paint)
	_arm = joint(Vector3(0.175, 0.735, 0.0))
	part(paint_arm, Transform3D.IDENTITY, _arm)
	_visor = joint(Vector3(0.0, 0.985, 0.0))
	part(_paint_visor, Transform3D.IDENTITY, _visor)
	_eyes = joint(Vector3(0.0, 0.965, -0.095))
	part(_paint_eyes, Transform3D.IDENTITY, _eyes, false)
	stands(Vector3(0.50, 1.2, 0.42))
	spot(Vector3(0.0, 0.0, -0.2), "[E]  Tervehdi", func(_who: Node) -> void: _greet(true), Vector2(0.2, 0.1), 0.95)


func _greet(loud: bool) -> void:
	if _left > 0.0:
		return
	_left = 2.6
	Tones.play("home_snap", -12.0 if loud else -19.0, 0.62)
	if loud:
		her.girl.react("wave")
		await get_tree().create_timer(0.55).timeout
		Sfx.play("meow", -14.0, 1.5)


func _process(delta: float) -> void:
	_time += delta
	var near := away() < 1.5
	if near and not _near:
		_greet(false)
	_near = near
	_left = maxf(_left - delta, 0.0)
	_salute = move_toward(_salute, 1.0 if _left > 0.4 else 0.0, delta * 3.6)
	var up := smoothstep(0.0, 1.0, _salute)
	_arm.rotation = Vector3(1.0 * up, 0.0, -2.35 * up)
	_visor.rotation.x = 0.95 * up
	_eyes.scale = Vector3(1.0, 0.12 if fmod(_time, 3.7) < 0.12 else 1.0, 1.0)


static func paint_whole(p: Paint) -> void:
	paint(p)
	p.take(paint_arm, Transform3D(Basis(), Vector3(0.175, 0.735, 0.0)))
	p.take(_paint_visor, Transform3D(Basis(), Vector3(0.0, 0.985, 0.0)))


static func paint(p: Paint) -> void:
	p.add(Paint.plate(Paint.round_rect(0.50, 0.40, 0.06, 5), 0.075, 0.016), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0375, 0.0)), NUT, 0.6)
	p.add(Paint.plate(Paint.round_rect(0.44, 0.34, 0.05, 5), 0.014, 0.005), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.080, 0.0)), Join.VELVET)
	for side: float in [-1.0, 1.0]:
		# Shoes with toes, greaves, knees, thighs.
		p.add(Paint.ball(0.060, 14, 9), Transform3D(Basis.from_scale(Vector3(0.90, 0.68, 1.35)), Vector3(side * 0.080, 0.118, -0.028)), STEEL)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.046, 0.0), Vector2(0.054, 0.055), Vector2(0.046, 0.150), Vector2(0.0, 0.150)], 16), Transform3D(Basis(), Vector3(side * 0.080, 0.130, 0.0)), STEEL)
		p.add(Paint.ball(0.053, 12, 8), Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.05)), Vector3(side * 0.080, 0.300, -0.006)), GOLD)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.066, 0.080), Vector2(0.070, 0.150), Vector2(0.0, 0.150)], 16), Transform3D(Basis(), Vector3(side * 0.082, 0.320, 0.0)), DARKER)
	# The skirt of plates, the chest with a heart, the collar.
	for k in 3:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.182 - k * 0.012, 0.0), Vector2(0.168 - k * 0.014, 0.052), Vector2(0.0, 0.052)], 24), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.80)), Vector3(0.0, 0.428 + k * 0.042, 0.0)), [STEEL, DARKER, STEEL][k])
	p.add(Paint.hoop(0.134, 0.020, 26, 7), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.82)), Vector3(0.0, 0.560, 0.0)), NUT)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.128, 0.0), Vector2(0.165, 0.080), Vector2(0.172, 0.150), Vector2(0.140, 0.220), Vector2(0.070, 0.252), Vector2(0.0, 0.254)], 26), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.84)), Vector3(0.0, 0.562, 0.0)), STEEL)
	p.add(Paint.plate(Paint.heart(0.105), 0.018, 0.006), Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.10), Vector3(0.0, 0.690, -0.145)), Join.VELVET)
	p.add(Paint.hoop(0.074, 0.018, 22, 7), Transform3D(Basis(), Vector3(0.0, 0.818, 0.0)), GOLD)
	# The helmet with ears and a plume; where the visor opens it is dark inside.
	p.add(Paint.ball(0.132, 24, 14), Transform3D(Basis.from_scale(Vector3(1.05, 0.98, 1.0)), Vector3(0.0, 0.955, 0.012)), STEEL)
	p.add(Paint.ball(0.104, 18, 11), Transform3D(Basis.from_scale(Vector3(1.0, 0.72, 0.5)), Vector3(0.0, 0.955, -0.078)), Pal.DARK)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.052, -0.01), Vector2(0.052, -0.01), Vector2(0.007, 0.098), Vector2(-0.007, 0.098)], 0.034, 0.012), Transform3D(Basis(Vector3.BACK, side * -0.42), Vector3(side * 0.082, 1.050, 0.010)), STEEL)
	for k in 7:
		var t := k / 6.0
		p.add(Paint.ball(0.036 - 0.012 * t, 10, 7), Transform3D(Basis.from_scale(Vector3(0.75, 1.0, 1.1)), Vector3(0.0, 1.105 + 0.075 * sin(t * 2.2), 0.010 + 0.165 * t * t + 0.02 * t)), Join.VELVET)
	# Its left arm holds a spear with a pennant (a mouse on it).
	p.add(Paint.ball(0.070, 14, 9), Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.0)), Vector3(-0.185, 0.755, 0.0)), GOLD)
	p.add(Paint.tube([Vector3(-0.190, 0.735, 0.0), Vector3(-0.232, 0.620, -0.010), Vector3(-0.222, 0.530, -0.110)], [0.043, 0.045, 0.036], 12, 2), Transform3D.IDENTITY, STEEL)
	p.add(Paint.ball(0.043, 11, 8), Transform3D(Basis(), Vector3(-0.222, 0.525, -0.125)), DARKER)
	p.add(Paint.tube([Vector3(-0.222, 0.085, -0.140), Vector3(-0.222, 1.330, -0.140)], 0.013, 8, 1), Transform3D.IDENTITY, OAK)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.030, 0.030), Vector2(0.0, 0.115)], 10), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3(-0.222, 1.325, -0.140)), STEEL)
	var rows := []
	for j in 3:
		var row := PackedVector3Array()
		for k in 9:
			var t := k / 8.0
			row.append(Vector3(-0.222 - t * 0.30, 1.285 - j * 0.085 + (j - 1) * 0.070 * t, -0.140 + 0.022 * sin(t * 7.0)))
		rows.append(row)
	p.skin(rows, Join.VELVET, false, 0.0, true)
	p.add(Paint.ball(0.024, 9, 6), Transform3D(Basis.from_scale(Vector3(1.3, 0.8, 0.4)), Vector3(-0.300, 1.200, -0.140 + 0.022 * sin(1.8))), CREAM)


static func paint_arm(p: Paint) -> void:
	p.add(Paint.ball(0.070, 14, 9), Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.0)), Vector3(0.010, 0.020, 0.0)), GOLD)
	p.add(Paint.tube([Vector3(0.015, 0.0, 0.0), Vector3(0.046, -0.110, 0.0), Vector3(0.036, -0.215, -0.045)], [0.043, 0.045, 0.036], 12, 2), Transform3D.IDENTITY, STEEL)
	p.add(Paint.ball(0.043, 11, 8), Transform3D(Basis.from_scale(Vector3(0.7, 1.25, 1.0)), Vector3(0.034, -0.245, -0.055)), DARKER)


static func _paint_visor(p: Paint) -> void:
	var at := Transform3D(Basis(), Vector3(0.0, -0.030, 0.0))
	for k in 4:
		var line := []
		for j in 9:
			var a := PI * 1.5 + (j - 4) * 0.27
			var far := 0.150 + 0.016 * cos((j - 4) * 0.27 * 2.0) - 0.008 * absf(k - 1.5)
			line.append(Vector3(cos(a) * far * 0.98, 0.050 - k * 0.034, sin(a) * far))
		p.add(Paint.bar(line, 0.027, 0.014, Vector3.BACK, 0.005), at, STEEL if k % 2 == 0 else DARKER)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.023, 10, 7), at * Transform3D(Basis.from_scale(Vector3(0.6, 1.0, 1.0)), Vector3(side * 0.138, 0.012, -0.040)), GOLD)


static func _paint_eyes(p: Paint) -> void:
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.019, 10, 7), Transform3D(Basis.from_scale(Vector3(0.9, 1.1, 0.5)), Vector3(side * 0.040, 0.0, -0.038)), [Color("bdf08a")])
		p.add(Paint.ball(0.0085, 8, 5), Transform3D(Basis.from_scale(Vector3(0.6, 1.4, 0.6)), Vector3(side * 0.040, 0.0, -0.047)), [Color("2a2430")])
