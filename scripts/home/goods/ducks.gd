extends "res://scripts/home/goods/thing.gd"
## Three ducklings that swim after the captain in the tub. (The place is the middle of the tub on the
## floor.) When she calls them they hop and quack, each in turn.

const WET := 0.440

var _all: Array[Node3D] = []
var _time := 0.0
var _hop := 9.0


func set_up() -> void:
	for k in 3:
		var one := joint()
		part(paint_one.bind(k), Transform3D(Basis.from_scale(Vector3.ONE * (0.92 - 0.10 * k)), Vector3.ZERO), one)
		_all.append(one)
	spot(Vector3(0.0, 0.0, 0.50), "[E]  Kutsu ankkoja", func(_who: Node) -> void:
		if _hop > 1.6:
			_hop = 0.0
			for k in 3:
				Tones.play("home_beep", -20.0, 0.52 + 0.10 * k)
				await get_tree().create_timer(0.22).timeout, Vector2(0.20, 0.1), 0.85)


func _process(delta: float) -> void:
	_time += delta
	_hop += delta
	for k in 3:
		# One behind the other along a slow bend between the foam and the board.
		var t := _time * 0.22 - k * 0.42
		var place := Vector3(-0.20 + 0.155 * sin(t * 2.0), 0.0, 0.215 * cos(t))
		var ahead := Vector3(0.310 * cos(t * 2.0), 0.0, -0.215 * sin(t))
		var own := _hop - k * 0.22
		var up := maxf(0.0, sin(own * PI / 0.42)) * 0.11 if own > 0.0 and own < 0.84 else 0.0
		_all[k].position = place + Vector3(0.0, WET + 0.004 * sin(_time * 2.3 + k * 2.0) + up, 0.0)
		_all[k].rotation = Vector3(0.0, atan2(-ahead.x, -ahead.z), 0.09 * sin(_time * 3.1 + k))


static func paint_whole(p: Paint) -> void:
	for k in 3:
		p.take(paint_one.bind(k), Transform3D(Basis(Vector3.UP, 0.25 - 0.2 * k) * Basis.from_scale(Vector3.ONE * (0.92 - 0.10 * k)), Vector3((k - 1) * -0.135, 0.030, 0.02 * k)))


static func paint_one(p: Paint, k: int) -> void:
	var down: Array = [[Color("f7d25a"), Color("cf9c38")], [Color("f3a9a0"), Color("c97a78")], [Color("9fd3e8"), Color("6fa3c2")]][k]
	p.add(Paint.ball(0.056, 16, 10), Transform3D(Basis.from_scale(Vector3(0.86, 0.74, 1.15)), Vector3(0.0, 0.018, 0.008)), down)
	p.add(Paint.tube([Vector3(0.0, 0.026, 0.050), Vector3(0.0, 0.046, 0.072), Vector3(0.0, 0.068, 0.076)], [0.022, 0.014, 0.004], 8, 2), Transform3D.IDENTITY, down)
	p.add(Paint.ball(0.039, 16, 10), Transform3D(Basis(), Vector3(0.0, 0.083, -0.028)), down)
	p.add(Paint.ball(0.017, 10, 6), Transform3D(Basis.from_scale(Vector3(1.15, 0.42, 1.0)), Vector3(0.0, 0.078, -0.069)), Pal.CLOTH["PEACH"])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0062, 8, 5), Transform3D(Basis(), Vector3(side * 0.021, 0.094, -0.058)), Pal.DARK)
		p.add(Paint.ball(0.027, 10, 7), Transform3D(Basis(Vector3.UP, side * 0.2) * Basis.from_scale(Vector3(0.35, 0.62, 1.15)), Vector3(side * 0.046, 0.026, 0.016)), Paint.tone(down, -0.06))
	match k:
		0:  # a sailor's collar
			p.add(Paint.hoop(0.030, 0.0065, 18, 6), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.0, 0.054, -0.020)), Join.VELVET)
		1:  # a bow
			for side: float in [-1.0, 1.0]:
				p.add(Paint.ball(0.014, 9, 6), Transform3D(Basis(Vector3.BACK, side * 0.4) * Basis.from_scale(Vector3(1.2, 0.8, 0.5)), Vector3(side * 0.015, 0.124, -0.026)), Join.VELVET)
			p.add(Paint.ball(0.007, 8, 5), Transform3D(Basis(), Vector3(0.0, 0.123, -0.030)), CREAM)
		_:  # a bathing cap
			p.add(Paint.lathe([Vector2(0.036, 0.0), Vector2(0.041, 0.004), Vector2(0.034, 0.022), Vector2(0.018, 0.034), Vector2(0.0, 0.037)], 16), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.092, -0.026)), Join.VELVET)
