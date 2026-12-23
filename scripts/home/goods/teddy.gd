extends "res://scripts/home/goods/thing.gd"
## A teddy bear bigger than she is. It sits against the wall with its arms open; when she hugs it, it
## closes them round her.

const FUR := [Color("c48d5b"), Color("8d5c3e")]
const PALE := [Color("f0d9ae"), Color("c2a075")]

var _arms: Array[Node3D] = []
var _head: Node3D
var _hearts: Node3D
var _hug := 0.0      # 0 none to 1
var _left := 0.0
var _time := 0.0
var _from := Vector3.ZERO


func set_up() -> void:
	part(paint_body)
	_head = joint(Vector3(0.0, 0.82, 0.31))
	part(paint_head, Transform3D.IDENTITY, _head)
	for side: float in [-1.0, 1.0]:
		var arm := joint(Vector3(side * 0.27, 0.66, 0.34))
		part(paint_arm.bind(side), Transform3D.IDENTITY, arm)
		_arms.append(arm)
	_hearts = Rising.of("heart")
	add_child(_hearts)
	stands(Vector3(0.74, 1.1, 0.50), Vector3(0.0, 0.0, 0.29))
	shades(Vector2(0.9, 0.5), Vector3(0.0, 0.0, 0.55))
	spot(Vector3(0.0, 0.0, 0.78), func() -> String: return "[E]  Halaa nallea" if _left <= 0.0 else "", _embrace, Vector2(0.25, 0.10), 0.9)


func _embrace(who: Node) -> void:
	_left = 3.4
	# Close to its belly, whichever way she came.
	room.step_to(who, in_room() * Transform3D(Basis(), Vector3(0.0, 0.0, 0.76)))
	_from = there(Vector3(0.0, 0.0, 0.76))
	who.girl.pose_as(_hugging, 0.35)
	Tones.play("home_spring", -16.0, 0.6)


func _hugging(t: float, _girl: Node3D) -> Dictionary:
	var squeeze := 0.06 * sin(t * 2.6)
	return {"pose": [0.0, 0.0, 0.0, 0.0, 1.55 + squeeze, 1.55 + squeeze, 0.55, 0.55, 0.15, 0.15, 0.03, -0.12], "up": 0.0, "turn": Vector3.ZERO,
			"head": Vector3(0.10, 0.32, 0.10 + squeeze), "eyes": 1.0, "laugh": t > 0.5, "tail": 1.0}


func _process(delta: float) -> void:
	_time += delta
	if _left > 0.0:
		var before := _left
		_left -= delta
		if int(before / 0.75) != int(_left / 0.75):
			_hearts.fling(Vector3(randf_range(-0.25, 0.25), 1.05, 0.62), 1.1)
		if her.velocity.length() > 0.8 or her.riding or (_left < 2.8 and her.global_position.distance_to(_from) > 0.35):
			_left = 0.0
		if _left <= 0.0:
			_left = 0.0
			if her.girl._posture == Callable(self, "_hugging"):
				her.girl.pose_as(Callable(), 0.35)
	_hug = move_toward(_hug, 1.0 if _left > 0.0 else 0.0, delta * 2.6)
	var close := smoothstep(0.0, 1.0, _hug)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		_arms[k].rotation = Vector3(-0.35 * close, side * (-0.10 - 0.62 * close), side * 0.03 * sin(_time * 1.1))
	_head.rotation = Vector3(0.20 * close, 0.0, 0.045 * sin(_time * 0.7) + 0.12 * close)
	scale = Vector3(1.0 + 0.03 * close * absf(sin(_time * 2.6)), 1.0 - 0.02 * close * absf(sin(_time * 2.6)), 1.0)


static func paint_whole(p: Paint) -> void:
	paint_body(p)
	p.take(paint_head, Transform3D(Basis(), Vector3(0.0, 0.82, 0.31)))
	for side: float in [-1.0, 1.0]:
		p.take(paint_arm.bind(side), Transform3D(Basis(Vector3.UP, side * -0.1), Vector3(side * 0.27, 0.66, 0.34)))


static func paint_body(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.24, 0.01), Vector2(0.335, 0.10), Vector2(0.365, 0.25), Vector2(0.345, 0.42), Vector2(0.285, 0.59), Vector2(0.205, 0.72), Vector2(0.12, 0.79), Vector2(0.0, 0.81)], 26), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.82)), Vector3(0.0, 0.0, 0.30)), FUR)
	p.add(Paint.ball(0.245, 22, 14), Transform3D(Basis(Vector3.RIGHT, -0.18) * Basis.from_scale(Vector3(1.0, 1.12, 0.42)), Vector3(0.0, 0.33, 0.515)), PALE)
	# A seam with stitches down its belly, and a patch where it was once mended.
	for k in 7:
		var up := 0.15 + k * 0.058
		p.add(Paint.block(Vector3(0.036, 0.007, 0.008), 0.003), Transform3D(Basis(Vector3.BACK, 0.12 * (1.0 if k % 2 == 0 else -1.0)), Vector3(0.0, up, 0.624 - 0.55 * pow(up - 0.31, 2.0) * 1.6 - (up - 0.31) * 0.10)), NUT)
	var patch := Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, 0.2), Vector3(0.205, 0.245, 0.545))
	p.add(Paint.plate(Paint.round_rect(0.115, 0.115, 0.018, 4), 0.022, 0.005), patch, TEAL)
	for k in 12:
		var a := k * TAU / 12.0
		var edge := Vector3(clampf(cos(a) * 0.075, -0.056, 0.056), clampf(sin(a) * 0.075, -0.056, 0.056), 0.012)
		p.add(Paint.block(Vector3(0.018, 0.005, 0.005), 0.002), patch * Transform3D(Basis(Vector3.BACK, a), edge), CREAM)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(side * 0.20, 0.145, 0.34), Vector3(side * 0.27, 0.130, 0.52), Vector3(side * 0.305, 0.130, 0.72)], [0.130, 0.132, 0.122], 16, 3), Transform3D.IDENTITY, FUR)
		p.add(Paint.ball(0.126, 16, 10), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(side * 0.305, 0.130, 0.715)), FUR)
		var foot := Transform3D(Basis(Vector3.UP, side * 0.13), Vector3(side * 0.316, 0.137, 0.797))
		p.add(Paint.plate(Paint.round_edge(0.098, 22), 0.026, 0.011), foot, PALE)
		p.add(Paint.plate(Paint.round_edge(0.040, 16), 0.014, 0.005), foot * Transform3D(Basis.from_scale(Vector3(1.2, 1.0, 1.0)), Vector3(0.0, -0.022, 0.014)), ROSE)
		for k in 3:
			p.add(Paint.plate(Paint.round_edge(0.017, 12), 0.014, 0.005), foot * Transform3D(Basis(), Vector3((k - 1) * 0.040, 0.044 - 0.010 * absf(k - 1), 0.014)), ROSE)
	# The scarf round its neck.
	p.add(Paint.hoop(0.158, 0.050, 26, 10), Transform3D(Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3(1.0, 0.85, 0.92)), Vector3(0.0, 0.715, 0.315)), Join.VELVET)
	for k in 5:
		p.add(Paint.block(Vector3(0.095, 0.052, 0.030), 0.012), Transform3D(Basis(Vector3.RIGHT, -0.30 + k * 0.05) * Basis(Vector3.BACK, 0.10), Vector3(0.105 + k * 0.004, 0.660 - k * 0.050, 0.470 + k * 0.013)), Join.VELVET if k % 2 == 0 else CREAM)


static func paint_head(p: Paint) -> void:
	p.add(Paint.ball(0.252, 26, 16), Transform3D(Basis.from_scale(Vector3(1.08, 0.94, 0.98)), Vector3(0.0, 0.145, 0.020)), FUR)
	p.add(Paint.ball(0.118, 20, 12), Transform3D(Basis.from_scale(Vector3(1.12, 0.82, 0.80)), Vector3(0.0, 0.082, 0.222)), PALE)
	p.add(Paint.ball(0.036, 14, 9), Transform3D(Basis.from_scale(Vector3(1.25, 0.85, 0.7)), Vector3(0.0, 0.130, 0.306)), Pal.DARK)
	p.add(Paint.tube([Vector3(0.0, 0.112, 0.312), Vector3(0.0, 0.078, 0.318)], 0.005, 5, 1), Transform3D.IDENTITY, Pal.DARK)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.tube([Vector3(0.0, 0.078, 0.318), Vector3(side * 0.030, 0.060, 0.312), Vector3(side * 0.058, 0.072, 0.300)], [0.005, 0.0055, 0.003], 5, 2), Transform3D.IDENTITY, Pal.DARK)
		p.add(Paint.ball(0.030, 14, 9), Transform3D(Basis.from_scale(Vector3(0.95, 1.1, 0.6)), Vector3(side * 0.100, 0.192, 0.232)), Pal.DARK)
		p.add(Paint.ball(0.0085, 8, 5), Transform3D(Basis(), Vector3(side * 0.100 + 0.009, 0.204, 0.249)), [Color("ffffff")])
		p.add(Paint.ball(0.036, 12, 8), Transform3D(Basis(Vector3.UP, side * 0.75) * Basis.from_scale(Vector3(1.2, 0.8, 0.3)), Vector3(side * 0.182, 0.118, 0.190)), [Color("eba48c"), Color("c27a66")])
		var ear := Transform3D(Basis(Vector3.BACK, side * -0.55), Vector3(side * 0.205, 0.330, 0.0))
		p.add(Paint.ball(0.098, 18, 11), ear * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.52)), Vector3.ZERO), FUR)
		p.add(Paint.ball(0.064, 14, 9), ear * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.45)), Vector3(0.0, -0.004, 0.030)), PALE)


static func paint_arm(p: Paint, side: float) -> void:
	p.add(Paint.ball(0.100, 16, 10), Transform3D(Basis(), Vector3(side * -0.012, -0.030, -0.020)), FUR)
	p.add(Paint.tube([Vector3(side * -0.012, -0.030, -0.020), Vector3(side * 0.085, -0.085, 0.040), Vector3(side * 0.140, -0.165, 0.160), Vector3(side * 0.125, -0.190, 0.285)], [0.098, 0.098, 0.091, 0.085], 15, 3), Transform3D.IDENTITY, FUR)
	p.add(Paint.ball(0.088, 16, 10), Transform3D(Basis(), Vector3(side * 0.123, -0.190, 0.290)), FUR)
	p.add(Paint.plate(Paint.round_edge(0.052, 16), 0.018, 0.008), Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(side * 0.123, -0.188, 0.372)), PALE)
