extends "res://scripts/home/goods/thing.gd"
## Lanterns of paper on cords under the ceiling: a cat, a moon, a fish and three round ones. They sway a little. (The place is the middle of the room on its floor.)

const HANG := [[-1.55, -0.35, 1.05], [-0.70, 0.75, 0.80], [0.35, -0.55, 1.20], [1.15, 0.65, 0.85], [2.0, -0.45, 1.10], [-2.3, 0.85, 0.75]]

var _all: Array[Node3D] = []
var _time := 0.0


func set_up() -> void:
	for k in HANG.size():
		var x: float = HANG[k][0]
		var z: float = HANG[k][1]
		var top: float = room.ceiling_at(get_parent().position.x + x, get_parent().position.z + z)
		var one := joint(Vector3(x, top, z))
		var drop: float = maxf(HANG[k][2], top - 2.75 + 0.15 * (k % 3))
		part(paint_one.bind(k, drop), Transform3D.IDENTITY, one, false)
		_all.append(one)
	room.lamp(Vector3(-1.0, 1.95, 0.2), Color(1.0, 0.84, 0.62), 0.5, 3.6, self)
	room.lamp(Vector3(1.2, 1.95, 0.2), Color(1.0, 0.80, 0.70), 0.5, 3.6, self)


func _process(delta: float) -> void:
	_time += delta
	for k in _all.size():
		_all[k].rotation = Vector3(0.028 * sin(_time * 0.9 + k * 1.7), 0.35 * sin(_time * 0.21 + k), 0.028 * sin(_time * 1.05 + k))


static func paint_whole(p: Paint) -> void:
	for k in 3:
		p.take(paint_one.bind([0, 1, 2][k], 0.42 + 0.16 * (k % 2)), Transform3D(Basis(), Vector3((k - 1) * 0.40, 0.95, 0.0)))


static func paint_one(p: Paint, k: int, drop: float) -> void:
	p.add(Paint.lathe([Vector2(0.0, -0.022), Vector2(0.030, -0.018), Vector2(0.036, 0.0), Vector2(0.0, 0.0)], 12), Transform3D.IDENTITY, GOLD)
	p.add(Paint.tube([Vector3.ZERO, Vector3(0.0, -drop + 0.12, 0.0)], 0.0035, 5, 1), Transform3D.IDENTITY, NUT)
	var at := Transform3D(Basis(), Vector3(0.0, -drop, 0.0))
	var paper: Color = [Color("ffb26b"), Color("ffe08a"), Color("ff9c93"), Color("a8dca0"), Color("9ccdf0"), Color("d5b0ee")][k]
	# Ribs of the paper: every other ring stands out a little.
	var profile := [Vector2(0.050, -0.150)]
	for j in 15:
		var a := -1.22 + 2.44 * j / 14.0
		profile.append(Vector2(cos(a) * (0.182 if j % 2 == 0 else 0.172), sin(a) * 0.160))
	profile.append(Vector2(0.050, 0.150))
	p.add(Paint.lathe(profile, 26), at, [paper])
	for y: float in [-0.153, 0.153]:
		p.add(Paint.hoop(0.052, 0.008, 18, 6), at * Transform3D(Basis(), Vector3(0.0, y, 0.0)), NUT)
	if k == 0 or k == 4:
		# A cat: ears, closed eyes, whiskers, on both sides.
		for side: float in [-1.0, 1.0]:
			p.add(Paint.plate([Vector2(-0.055, 0.0), Vector2(0.055, 0.0), Vector2(0.008, 0.096), Vector2(-0.008, 0.096)], 0.030, 0.010), at * Transform3D(Basis(Vector3.BACK, side * -0.50), Vector3(side * 0.105, 0.120, 0.0)), [paper])
		for front: float in [0.0, PI]:
			var face := at * Transform3D(Basis(Vector3.UP, front), Vector3.ZERO)
			for side: float in [-1.0, 1.0]:
				p.add(Paint.tube([Vector3(side * 0.095, 0.022, 0.156), Vector3(side * 0.068, 0.002, 0.171), Vector3(side * 0.040, 0.022, 0.179)], 0.0055, 5, 3), face, Pal.DARK)
				p.add(Paint.ball(0.022, 9, 6), face * Transform3D(Basis(Vector3.UP, side * 0.55) * Basis.from_scale(Vector3(1.2, 0.8, 0.25)), Vector3(side * 0.100, -0.030, 0.148)), [Color("ff8478")])
				for j in 2:
					p.add(Paint.tube([Vector3(side * 0.095, -0.012 - j * 0.028, 0.157), Vector3(side * 0.165, 0.0 - j * 0.045, 0.125)], 0.0025, 4, 1), face, Pal.DARK)
			p.add(Paint.ball(0.011, 8, 5), face * Transform3D(Basis.from_scale(Vector3(1.3, 0.9, 0.6)), Vector3(0.0, -0.014, 0.184)), Pal.DARK)
	else:
		for j in 8:
			var a := j * TAU / 8.0
			p.add(Paint.plate(Paint.star(5, 0.036, 0.016) if k % 2 == 1 else Paint.heart(0.062), 0.006, 0.001), at * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 0.181, 0.0, sin(a) * 0.181)), [Color("fffbee")])
	p.add(Paint.ball(0.016, 9, 6), at * Transform3D(Basis(), Vector3(0.0, -0.175, 0.0)), Join.VELVET)
	for j in 6:
		var a := j * TAU / 6.0
		p.add(Paint.tube([at * Vector3(cos(a) * 0.006, -0.185, sin(a) * 0.006), at * Vector3(cos(a) * 0.015, -0.275, sin(a) * 0.015)], 0.0045, 5, 1), Transform3D.IDENTITY, Join.VELVET)
