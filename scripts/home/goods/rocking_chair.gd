extends "res://scripts/home/goods/thing.gd"
## A rocking chair by the hearth, with a knitted blanket over its back. She sits down and it rocks.
## (Its front is toward -Z.)

const RUNNER := 0.92   # the runners are a part of a circle this big

var _frame: Node3D
var _rest: Node3D
var _swing := 0.0
var _time := 0.0
var _was := 0.0


func set_up() -> void:
	_frame = joint()
	part(paint, Transform3D.IDENTITY, _frame)
	_rest = Props.rest(_frame, "sit", [[Vector3(0.0, 0.335, -0.02), 0.0]])
	_rest.word = "Keinu"
	_rest.sat.connect(func(_seat: int) -> void: her.girl.pose_as(_rocking, 0.4))
	_rest.rose.connect(func(_seat: int) -> void: her.girl.pose_as(Callable(), 0.25))
	stands(Vector3(0.56, 0.45, 0.60))


func _rocking(t: float, _girl: Node3D) -> Dictionary:
	var beat := sin(_time * 2.6)
	return {"pose": [1.36, 1.36, 1.00 + beat * 0.22, 1.00 + beat * 0.22, 0.62, 0.62, 0.40, 0.40, 0.45, 0.45, 0.0, 0.10 + beat * 0.05],
			"up": -0.29, "turn": Vector3.ZERO, "head": Vector3(0.05 - beat * 0.05, 0.25 * sin(t * 0.35), 0.0), "eyes": 0.85 if fmod(t, 11.0) > 6.5 else 0.0, "tail": 0.4}


func _process(delta: float) -> void:
	_swing = move_toward(_swing, 0.15 if _rest.in_use() else 0.0, delta * (0.12 if _rest.in_use() else 0.045))
	if _swing <= 0.0:
		_time = 0.0
		return
	_time += delta
	var lean := _swing * sin(_time * 2.6)
	_frame.transform = Transform3D(Basis(Vector3.RIGHT, lean), Vector3(0.0, RUNNER, RUNNER * lean)) * Transform3D(Basis(), Vector3(0.0, -RUNNER, 0.0))
	if _was < 0.0 and lean >= 0.0:
		Tones.play("home_creak", -24.0, randf_range(0.8, 0.95))
	_was = lean


static func paint(p: Paint) -> void:
	for side: float in [-1.0, 1.0]:
		var line := []
		for k in 11:
			var z := -0.44 + 0.092 * k
			line.append(Vector3(side * 0.235, 0.017 + RUNNER - sqrt(RUNNER * RUNNER - z * z), z))
		p.add(Paint.bar(line, 0.038, [0.018, 0.026, 0.032, 0.034, 0.034, 0.034, 0.034, 0.034, 0.032, 0.026, 0.018], Vector3.UP, 0.010), Transform3D.IDENTITY, NUT, 0.8)
		for leg: Array in [[Vector3(side * 0.235, 0.045, -0.20), Vector3(side * 0.205, 0.285, -0.165)], [Vector3(side * 0.235, 0.045, 0.21), Vector3(side * 0.195, 0.285, 0.170)]]:
			p.add(Paint.tube([leg[0], (leg[0] as Vector3).lerp(leg[1], 0.35), (leg[0] as Vector3).lerp(leg[1], 0.55), (leg[0] as Vector3).lerp(leg[1], 0.75), leg[1]], [0.015, 0.023, 0.016, 0.022, 0.016], 8, 2), Transform3D.IDENTITY, OAK, 0.5)
		# The post of the back, the arm and what carries it.
		p.add(Paint.tube([Vector3(side * 0.205, 0.285, 0.175), Vector3(side * 0.212, 0.48, 0.215), Vector3(side * 0.225, 0.72, 0.290), Vector3(side * 0.232, 0.90, 0.345)], [0.018, 0.020, 0.018, 0.017], 8, 2), Transform3D.IDENTITY, OAK, 0.5)
		p.add(Paint.bar([Vector3(side * 0.222, 0.525, 0.235), Vector3(side * 0.258, 0.535, 0.06), Vector3(side * 0.262, 0.520, -0.13), Vector3(side * 0.250, 0.500, -0.205)], [0.042, 0.052, 0.062, 0.052], 0.026, Vector3.UP, 0.010), Transform3D.IDENTITY, OAK, 0.7)
		p.add(Paint.tube([Vector3(side * 0.215, 0.29, -0.145), Vector3(side * 0.240, 0.40, -0.150), Vector3(side * 0.256, 0.512, -0.145)], [0.013, 0.018, 0.013], 7, 2), Transform3D.IDENTITY, OAK, 0.5)
		p.add(Paint.bar([Vector3(side * 0.219, 0.165, -0.175), Vector3(side * 0.214, 0.170, 0.185)], 0.018, 0.018, Vector3.UP, 0.006, 0), Transform3D.IDENTITY, OAK, 0.5)
	p.add(Paint.bar([Vector3(-0.22, 0.150, -0.183), Vector3(0.22, 0.150, -0.183)], 0.020, 0.020, Vector3.UP, 0.007, 0), Transform3D.IDENTITY, OAK, 0.5)
	# The seat, hollowed a little, and a cushion sewn of four patches with a button in the middle.
	p.add(Paint.plate([Vector2(-0.235, -0.215), Vector2(-0.12, -0.235), Vector2(0.12, -0.235), Vector2(0.235, -0.215), Vector2(0.245, -0.05), Vector2(0.215, 0.205), Vector2(-0.215, 0.205), Vector2(-0.245, -0.05)], 0.036, 0.012), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.288, 0.0)), OAK, 0.8)
	for x in 2:
		for z in 2:
			p.add(Paint.cushion(Vector3(0.205, 0.062, 0.195), 0.012, 0.024, 3), Transform3D(Basis(), Vector3((x - 0.5) * 0.196, 0.332, (z - 0.5) * 0.186 - 0.012)), [Join.VELVET, Pal.YELLOW, TEAL, CREAM][x * 2 + (z if x == 0 else 1 - z)])
	p.add(Paint.ball(0.017, 8, 5), Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), Vector3(0.0, 0.358, -0.012)), GOLD)
	# Five rods and the top board with a cat's ears, a heart cut in its middle.
	for k in 5:
		var x := (k - 2) * 0.078
		p.add(Paint.tube([Vector3(x * 0.92, 0.295, 0.178), Vector3(x, 0.55, 0.238), Vector3(x * 1.04, 0.845, 0.328)], [0.008, 0.012, 0.008], 6, 2), Transform3D.IDENTITY, OAK, 0.4)
	var top := Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0.0, 0.865, 0.332))
	p.add(Paint.plate([Vector2(-0.250, -0.040), Vector2(-0.12, -0.060), Vector2(0.12, -0.060), Vector2(0.250, -0.040), Vector2(0.262, 0.055), Vector2(0.236, 0.165), Vector2(0.205, 0.168), Vector2(0.140, 0.088), Vector2(0.0, 0.078), Vector2(-0.140, 0.088), Vector2(-0.205, 0.168), Vector2(-0.236, 0.165), Vector2(-0.262, 0.055)], 0.034, 0.012), top, OAK, 0.7)
	p.add(Paint.plate(Paint.heart(0.080), 0.040, 0.004), top * Transform3D(Basis(), Vector3(0.0, 0.010, 0.0)), Join.VELVET)
	# The blanket hangs over one side of the back, in stripes, with tassels.
	var wool := [TEAL, CREAM, GOLD, CREAM, ROSE, CREAM, TEAL]
	var fall := [Vector3(0.0, 0.43, 0.158), Vector3(0.0, 0.62, 0.222), Vector3(0.0, 0.80, 0.286), Vector3(0.0, 0.955, 0.345), Vector3(0.0, 0.972, 0.378), Vector3(0.0, 0.93, 0.405), Vector3(0.0, 0.78, 0.372), Vector3(0.0, 0.62, 0.330)]
	for k in 7:
		var rows := []
		for j in range(fall.size() - 1, -1, -1):
			var row := PackedVector3Array()
			for i in 3:
				var x := 0.045 + (k + i * 0.5) * 0.029
				row.append(fall[j] + Vector3(x, 0.006 * sin(k * 1.9 + j), 0.006 * sin(k * 2.3 + i * 1.5) * (1.0 if j < 4 else -1.0)))
			rows.append(row)
		p.skin(rows, wool[k], false, 0.0, true)
		p.add(Paint.tube([fall[0] + Vector3(0.060 + k * 0.029, 0.0, -0.002), fall[0] + Vector3(0.060 + k * 0.029, -0.045, -0.008)], [0.005, 0.009], 5, 1), Transform3D.IDENTITY, CREAM)
