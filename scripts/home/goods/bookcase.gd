extends "res://scripts/home/goods/thing.gd"
## A bookcase like a small house. She takes a book, sits down on the floor before it and reads as long
## as she likes; now and then she turns the page and laughs.

var _reads := false
var _from := Vector3.ZERO
var _time := 0.0


func set_up() -> void:
	part(paint)
	stands(Vector3(0.98, 1.4, 0.32), Vector3(0.0, 0.0, 0.17))
	spot(Vector3(0.0, 0.0, 0.62), func() -> String: return "" if _reads else "[E]  Lue kirjaa", _read, Vector2(0.35, 0.12), 0.95)


func _read(who: Node) -> void:
	_reads = true
	_time = 0.0
	_from = who.global_position
	who.facing = global_basis.z.normalized()
	who.girl.hold_thing(in_hand(_paint_open.bind(randi() % 4), Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(-0.10, 0.02, -0.06))))
	who.girl.pose_as(_reading, 0.4)
	Sfx.play("cloth", -15.0, 2.1)


func _reading(t: float, _girl: Node3D) -> Dictionary:
	var turns := smoothstep(0.0, 0.25, fmod(t, 5.0) - 4.4) * (1.0 - smoothstep(0.35, 0.6, fmod(t, 5.0) - 4.4))
	return {"pose": [1.42, 1.42, 0.15, 0.15, 0.62 + 0.35 * turns, 0.62, -0.10, -0.10, 1.05, 1.05, 0.14, -0.04], "up": -0.255, "turn": Vector3.ZERO,
			"head": Vector3(-0.32, 0.10 * sin(t * 1.3), 0.0), "gaze": Vector2(0.4 * sin(t * 1.3), -0.6), "laugh": fmod(t, 9.0) > 6.8, "tail": 0.25}


func _process(delta: float) -> void:
	if not _reads:
		return
	var before := _time
	_time += delta
	if fmod(before, 5.0) < 4.5 and fmod(_time, 5.0) >= 4.5:
		Sfx.play("cloth", -19.0, randf_range(2.0, 2.3))
	if her.velocity.length() > 0.8 or her.riding or her.global_position.distance_to(_from) > 0.35:
		_reads = false
		if her.girl._posture == Callable(self, "_reading"):
			her.girl.pose_as(Callable(), 0.3)
		her.girl.hold_thing(null)


static func _paint_open(p: Paint, which: int) -> void:
	var cover: Array = [Join.VELVET, TEAL, Pal.YELLOW, Pal.CLOTH["LILAC"]][which]
	for side: float in [-1.0, 1.0]:
		var half := Transform3D(Basis(Vector3.BACK, side * 0.16), Vector3(side * 0.055, 0.0, 0.0))
		p.add(Paint.block(Vector3(0.112, 0.008, 0.150), 0.003), half, cover)
		p.add(Paint.block(Vector3(0.102, 0.012, 0.138), 0.004), half * Transform3D(Basis(), Vector3(side * -0.003, 0.008, 0.0)), Pal.WHITE)
		if side < 0.0:
			p.add(Paint.plate(Paint.heart(0.05) if which % 2 == 0 else Paint.star(5, 0.030, 0.014), 0.003, 0.0005), half * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.015, -0.01)), cover)
		else:
			for k in 5:
				p.add(Paint.block(Vector3(0.070 if k < 4 else 0.040, 0.002, 0.004), 0.0005), half * Transform3D(Basis(), Vector3(-0.002 - (0.015 if k == 4 else 0.0), 0.0148, -0.042 + k * 0.021)), Pal.GREY)


static func paint(p: Paint) -> void:
	var wall := [Color("f0d9a8"), Color("c6a978")]
	var red := [Color("c65a4c"), Color("923c39")]
	# The back, the sides, four boards.
	p.add(Paint.plate([Vector2(-0.46, 0.02), Vector2(0.46, 0.02), Vector2(0.46, 1.02), Vector2(0.0, 1.46), Vector2(-0.46, 1.02)], 0.022, 0.006), Transform3D(Basis(), Vector3(0.0, 0.0, 0.014)), [Color("8fbfae"), Color("63917f")])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.block(Vector3(0.040, 1.02, 0.30), 0.012), Transform3D(Basis(), Vector3(side * 0.462, 0.535, 0.155)), wall)
		p.add(Paint.ball(0.036, 10, 7), Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 1.0)), Vector3(side * 0.40, 0.022, 0.255)), OAK)
		# The roof with round shingles in rows.
		var slope := Transform3D(Basis(Vector3.BACK, side * -0.763), Vector3(side * 0.252, 1.262, 0.165))
		p.add(Paint.block(Vector3(0.730, 0.030, 0.370), 0.010), slope, red, 0.4)
		for k in 7:
			for j in 5:
				p.add(Paint.plate([Vector2(-0.036, 0.055), Vector2(-0.036, -0.018), Vector2(-0.020, -0.044), Vector2(0.0, -0.053), Vector2(0.020, -0.044), Vector2(0.036, -0.018), Vector2(0.036, 0.055)], 0.012, 0.004),
						slope * Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.10), Vector3(side * (-0.30 + k * 0.098), 0.022, -0.148 + j * 0.074)), Paint.tones([Color("d5695a"), Color("a0463f")], 0.10, 4)[(k * 3 + j * 5) % 4])
	p.add(Paint.bar([Vector3(0.0, 1.530, -0.02), Vector3(0.0, 1.530, 0.355)], 0.070, 0.034, Vector3.UP, 0.014), Transform3D.IDENTITY, wall)
	p.add(Paint.block(Vector3(0.115, 0.22, 0.115), 0.012), Transform3D(Basis(), Vector3(0.27, 1.475, 0.12)), Pal.CLOTH["BRICK"])
	p.add(Paint.block(Vector3(0.145, 0.030, 0.145), 0.010), Transform3D(Basis(), Vector3(0.27, 1.590, 0.12)), wall)
	for k in 4:
		p.add(Paint.block(Vector3(0.90, 0.030, 0.285), 0.010), Transform3D(Basis(), Vector3(0.0, [0.075, 0.400, 0.715, 1.020][k], 0.155)), wall, 0.4)
	# Books, and small things between them.
	Join.books(p, Transform3D(Basis(), Vector3(-0.19, 0.090, 0.028)), 0.50, 0.275, 31)
	Join.books(p, Transform3D(Basis(), Vector3(0.0, 0.415, 0.028)), 0.86, 0.265, 32)
	Join.books(p, Transform3D(Basis(), Vector3(0.20, 0.730, 0.028)), 0.46, 0.255, 33)
	Plush.bunny(p, Transform3D(Basis(Vector3.UP, PI - 0.25), Vector3(0.25, 0.090, 0.165)), 0.27)
	Plush.kitten(p, Transform3D(Basis(Vector3.UP, PI + 0.3), Vector3(-0.27, 0.730, 0.155)), 0.24, {}, TEAL)
	# Under the roof a round window, in it a light and the shape of a cat.
	p.add(Paint.plate(Paint.round_edge(0.125, 24), 0.020, 0.005), Transform3D(Basis(), Vector3(0.0, 1.215, 0.035)), [Color("ffe6a0")])
	p.add(Paint.hoop(0.130, 0.018, 26, 7), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.215, 0.050)), wall)
	p.add(Paint.ball(0.044, 12, 8), Transform3D(Basis.from_scale(Vector3(1.0, 0.9, 0.3)), Vector3(0.0, 1.195, 0.055)), Pal.COFFEE_PAIR)
	p.add(Paint.ball(0.056, 12, 8), Transform3D(Basis.from_scale(Vector3(1.0, 0.9, 0.3)), Vector3(0.0, 1.128, 0.055)), Pal.COFFEE_PAIR)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.0, 0.034)], 0.012, 0.004), Transform3D(Basis(Vector3.BACK, side * -0.25), Vector3(side * 0.026, 1.222, 0.056)), Pal.COFFEE_PAIR)
	p.add(Paint.plate(Paint.heart(0.07), 0.016, 0.005), Transform3D(Basis(), Vector3(0.0, 1.462, 0.352)), Join.VELVET)
