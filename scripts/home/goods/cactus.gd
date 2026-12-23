extends "res://scripts/home/goods/thing.gd"
## A cactus with a flower on its head and a face. It dances from side to side when she waters it, and one more flower opens.

var _body: Node3D
var _buds: Array[Node3D] = []
var _open := 0
var _dance := 0.0
var _time := 0.0
var _hearts: Node3D

const BUDS := [[Vector3(0.150, 0.315, 0.0), 0.75], [Vector3(-0.158, 0.255, 0.0), 0.65], [Vector3(-0.060, 0.375, 0.045), 0.6], [Vector3(0.070, 0.300, 0.075), 0.55]]


func set_up() -> void:
	part(paint_pot)
	_body = joint(Vector3(0.0, 0.145, 0.0))
	part(paint_body, Transform3D.IDENTITY, _body)
	for k in BUDS.size():
		var one := joint(BUDS[k][0], _body)
		one.scale = Vector3.ONE * 0.001
		one.visible = false
		part(func(p: Paint) -> void: _flower(p, Transform3D(Basis(Vector3.RIGHT, 0.5 if k > 1 else 0.15), Vector3.ZERO), BUDS[k][1]), Transform3D.IDENTITY, one)
		_buds.append(one)
	_open = clampi(int(Game.extra.get("cactus", 0)), 0, BUDS.size())
	for k in _open:
		_buds[k].visible = true
		_buds[k].scale = Vector3.ONE
	_hearts = Rising.of("heart")
	add_child(_hearts)
	var down: float = room.ground - in_room().origin.y
	spot(Vector3(0.0, down, 0.45), func() -> String: return "[E]  Kastele" if _dance <= 0.0 else "", func(_who: Node) -> void:
		_dance = 3.2
		if _open < BUDS.size():
			_buds[_open].visible = true
			_open += 1
			Game.extra["cactus"] = _open
		Sfx.play("plop", -14.0, 1.5)
		for k in 6:
			Tones.play("home_wood", -15.0, Tones.up([0, 4, 7, 4, 7, 12][k]))
			await get_tree().create_timer(0.42).timeout
		_hearts.fling(Vector3(0.0, 0.60, 0.0), 0.8), Vector2(0.2, 0.1), 0.95)


func _process(delta: float) -> void:
	_time += delta
	_dance = maxf(_dance - delta, 0.0)
	var much := smoothstep(0.0, 0.5, _dance)
	_body.rotation = Vector3(0.0, 0.20 * sin(_time * 3.7) * much, (0.17 * much + 0.012) * sin(_time * 7.48 if much > 0.0 else _time))
	_body.scale = Vector3(1.0, 1.0 + 0.06 * much * absf(sin(_time * 7.48)), 1.0)
	for k in _open:
		_buds[k].scale = _buds[k].scale.lerp(Vector3.ONE, minf(delta * 2.0, 1.0))


static func paint_whole(p: Paint) -> void:
	paint_pot(p)
	p.take(paint_body, Transform3D(Basis(), Vector3(0.0, 0.145, 0.0)))


static func _flower(p: Paint, at: Transform3D, s: float) -> void:
	for j in 7:
		var a := j * TAU / 7.0
		p.add(Paint.ball(0.024 * s, 10, 6), at * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.45) * Basis.from_scale(Vector3(1.35, 0.35, 0.8)), Vector3(cos(a) * 0.028, 0.010, sin(a) * 0.028) * s), Pal.CLOTH["BLUSH"] if j % 2 == 0 else ROSE)
	p.add(Paint.ball(0.014 * s, 9, 6), at * Transform3D(Basis(), Vector3(0.0, 0.012, 0.0) * s), Pal.YELLOW)


static func paint_pot(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.100, 0.110), Vector2(0.112, 0.112), Vector2(0.116, 0.140), Vector2(0.106, 0.156), Vector2(0.092, 0.156), Vector2(0.088, 0.138), Vector2(0.0, 0.142)], 24), Transform3D.IDENTITY, Pal.CLOTH["BRICK"])
	for k in 10:
		var a := k * TAU / 10.0
		p.add(Paint.plate([Vector2(-0.022, -0.016), Vector2(0.022, -0.016), Vector2(0.0, 0.020)], 0.008, 0.002), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, 0.22), Vector3(cos(a) * 0.090, 0.060, sin(a) * 0.090)), CREAM)


## Ribs all the way round: the outline is a round edge with bumps, lifted row by row.
static func _ribbed(p: Paint, at: Transform3D, wide: float, tall: float, ribs: int, colors: Array) -> void:
	var rows := []
	for j in 11:
		var t := j / 10.0
		var r := wide * (sin(pow(t, 0.72) * PI * 0.5 + 0.0) if t < 0.35 else 1.0) if t < 0.35 else wide * sqrt(maxf(1.0 - pow((t - 0.35) / 0.65, 3.0), 0.0004))
		r = maxf(r, wide * 0.80) if t < 0.35 else r
		var row := PackedVector3Array()
		for k in ribs * 4 + 1:
			var a := k * TAU / (ribs * 4)
			var out := r * (1.0 + 0.085 * cos(a * ribs))
			row.append(Vector3(cos(a) * out, t * tall, sin(a) * out))
		rows.append(row)
	p.add(Paint.sheet(rows, true), at, colors)


static func paint_body(p: Paint) -> void:
	var green := [Color("7db57a"), Color("4f8260")]
	_ribbed(p, Transform3D.IDENTITY, 0.092, 0.400, 12, green)
	for side: float in [-1.0, 1.0]:
		var y := 0.180 if side > 0.0 else 0.130
		p.add(Paint.tube([Vector3(side * 0.070, y, 0.0), Vector3(side * 0.130, y, 0.0), Vector3(side * 0.158, y + 0.045, 0.0), Vector3(side * 0.156, y + 0.120, 0.0)], [0.036, 0.036, 0.037, 0.028], 12, 3), Transform3D.IDENTITY, green)
		p.add(Paint.ball(0.028, 10, 7), Transform3D(Basis(), Vector3(side * 0.156, y + 0.120, 0.0)), green)
		p.add(Paint.ball(0.0115, 9, 6), Transform3D(Basis(), Vector3(side * 0.034, 0.265, 0.090)), Pal.DARK)
		p.add(Paint.ball(0.015, 9, 6), Transform3D(Basis(Vector3.UP, side * 0.6) * Basis.from_scale(Vector3(1.2, 0.75, 0.35)), Vector3(side * 0.058, 0.240, 0.079)), ROSE)
	p.add(Paint.tube([Vector3(-0.016, 0.248, 0.096), Vector3(0.0, 0.238, 0.099), Vector3(0.016, 0.248, 0.096)], 0.0035, 5, 3), Transform3D.IDENTITY, Pal.DARK)
	for k in 34:
		var a := k * 2.39996
		if sin(a) > 0.55 and k % 34 > 14 and k % 34 < 27:
			continue
		var y := 0.045 + 0.320 * (k + 0.5) / 34.0
		for j in 2:
			p.add(Paint.tube([Vector3(cos(a) * 0.096, y, sin(a) * 0.096), Vector3(cos(a + 0.12 * (j - 0.5)) * 0.112, y + 0.010, sin(a + 0.12 * (j - 0.5)) * 0.112)], 0.0018, 4, 1), Transform3D.IDENTITY, CREAM)
	_flower(p, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.010, 0.392, 0.0)), 1.6)
