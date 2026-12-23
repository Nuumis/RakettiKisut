extends "res://scripts/home/goods/thing.gd"
## A crescent moon that shines and sways on its cord, with a kitten asleep in it. (Its place is on the ceiling.)

const DROP := 1.02

var _swing: Node3D
var _time := 0.0


func set_up() -> void:
	_swing = joint()
	part(paint, Transform3D.IDENTITY, _swing, false)
	room.lamp(Vector3(0.0, -DROP, 0.25), Color(1.0, 0.86, 0.58), 0.55, 3.0, _swing)


func _process(delta: float) -> void:
	_time += delta
	_swing.rotation = Vector3(0.0, 0.30 * sin(_time * 0.23), 0.030 * sin(_time * 0.9))


static func paint_whole(p: Paint) -> void:
	p.take(paint, Transform3D(Basis(), Vector3(0.0, DROP, 0.0)))


static func paint(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, -0.036), Vector2(0.022, -0.034), Vector2(0.056, -0.010), Vector2(0.058, 0.0), Vector2(0.0, 0.0)], 14), Transform3D.IDENTITY, Join.BRASS)
	p.add(Paint.tube([Vector3(0.0, -0.02, 0.0), Vector3(0.0, -DROP + 0.26, 0.0)], 0.004, 5, 1), Transform3D.IDENTITY, Join.BRASS)
	var moon := Transform3D(Basis(Vector3.BACK, -0.95), Vector3(0.03, -DROP, 0.0))
	# A thick crescent: round tubes that taper toward both horns.
	var line := []
	var thick := []
	for k in 17:
		var t := k / 16.0
		var a := PI * 0.62 + t * PI * 1.30
		line.append(Vector3(cos(a), sin(a), 0.0) * 0.215)
		thick.append(0.006 + 0.082 * pow(sin(t * PI), 0.75))
	p.add(Paint.tube(line, thick, 16, 1), moon * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.80)), Vector3.ZERO), [Color("ffe594")])
	for k in 5:
		var a := PI * (0.95 + 0.16 * k)
		p.add(Paint.ball([0.020, 0.014, 0.024, 0.012, 0.017][k], 10, 6), moon * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.35)), Vector3(cos(a) * 0.235, sin(a) * 0.235, 0.058)), [Color("f8cf6c")])
	# The kitten: curled up in the hollow, its tail hangs down, a nightcap on.
	var fur := [Color("8d97a8"), Color("626c80")]
	var bed := Vector3(0.010, -DROP - 0.075, 0.0)
	p.add(Paint.ball(0.088, 16, 10), Transform3D(Basis(Vector3.BACK, 0.10) * Basis.from_scale(Vector3(1.40, 0.78, 0.92)), bed), fur)
	Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, PI + 0.25) * Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3.ONE * 0.36), bed + Vector3(-0.095, -0.022, 0.045)), {"wood": fur, "foot": fur})
	p.add(Paint.tube([bed + Vector3(0.105, 0.0, 0.02), bed + Vector3(0.150, -0.030, 0.060), bed + Vector3(0.140, -0.120, 0.075), bed + Vector3(0.165, -0.190, 0.070)], [0.024, 0.022, 0.018, 0.014], 9, 3), Transform3D.IDENTITY, fur)
	for k in 2:
		p.add(Paint.ball(0.024, 9, 6), Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 1.2)), bed + Vector3(-0.030 + 0.055 * k, -0.045, 0.078)), CREAM)
	# Two stars on strings under it.
	for k in 2:
		var x := -0.12 + 0.25 * k
		var y := -DROP - 0.36 - 0.10 * k
		p.add(Paint.tube([Vector3(x, -DROP - 0.20, 0.0), Vector3(x, y + 0.04, 0.0)], 0.002, 4, 1), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.plate(Paint.star(5, 0.048, 0.022), 0.020, 0.007), Transform3D(Basis(), Vector3(x, y, 0.0)), [Color("ffeeb4")])
