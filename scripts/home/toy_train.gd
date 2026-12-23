extends Node3D
## A toy train that goes round and round a room on a shelf over the doors. `whistle()` makes it hurry for a while.

const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Pal := preload("res://scripts/pal.gd")
const Plush := preload("res://scripts/home/plush.gd")

const WOOD := [Color("c79058"), Color("8f5f3d")]
const APART := 0.355

var _room: Node3D
var _line: Array[Vector3] = []
var _run := PackedFloat32Array()
var _cars: Array[Node3D] = []
var _puffs: Array[MeshInstance3D] = []
var _at := 0.0
var _fast := 0.0
var _time := 0.0


## `a` and `b` are two corners of the track in the plan, `up` its height there. Walls are numbered as in room.gd.
func set_up(room: Node3D, a: Vector2, b: Vector2, up: float) -> void:
	_room = room
	var bend := 0.42
	var corner := [Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]
	var flat := PackedVector2Array()
	for k in 4:
		var from := -PI * 0.5 + k * PI * 0.5
		var middle: Vector2 = corner[k] + Vector2(-1.0 if k < 2 else 1.0, 1.0 if k in [0, 3] else -1.0) * bend
		for j in 9:
			var turn := from + j * PI / 16.0
			flat.append(middle + Vector2(cos(turn), sin(turn)) * bend)
	flat.append(flat[0])
	_run.append(0.0)
	for k in flat.size():
		_line.append(Vector3(flat[k].x, up, flat[k].y))
		if k > 0:
			_run.append(_run[k - 1] + flat[k].distance_to(flat[k - 1]))
	room.part(_paint_track, Transform3D.IDENTITY, self, false)
	for k in 4:
		var car := Node3D.new()
		add_child(car)
		room.part([_paint_engine, _paint_coal, _paint_coach, _paint_last][k], Transform3D.IDENTITY, car, false)
		_cars.append(car)
	for k in 3:
		_puffs.append(room.part(func(p: Paint) -> void: p.add(Paint.ball(0.045, 8, 6), Transform3D.IDENTITY, [Color("fbf6ea"), Color("ddd3c6")]), Transform3D.IDENTITY, self, false))


## How a place on the track lies: -Z goes on along it.
func _place(at: float) -> Transform3D:
	var long := _run[_run.size() - 1]
	at = fposmod(at, long)
	var k := 0
	while k < _run.size() - 2 and _run[k + 1] < at:
		k += 1
	var here := _line[k].lerp(_line[k + 1], (at - _run[k]) / maxf(_run[k + 1] - _run[k], 0.0001))
	return Transform3D(Basis.looking_at(_line[k + 1] - _line[k], Vector3.UP), here)


func _paint_track(p: Paint) -> void:
	var walls := 4
	for k in walls:
		# (From the middle of one corner to the middle of the next: each melts away with its wall.)
		p.group = k
		var from := posmod(k * 9 - 5, 36)
		var under := []
		var rails := [[], []]
		for j in 10:
			var i := (from + j) % 36
			var way := (_line[(i + 1) % 36] - _line[posmod(i - 1, 36)]).normalized()
			var side := way.cross(Vector3.UP).normalized()
			under.append(_line[i] - Vector3.UP * 0.050)
			rails[0].append(_line[i] - side * 0.042 - Vector3.UP * 0.010)
			rails[1].append(_line[i] + side * 0.042 - Vector3.UP * 0.010)
		p.add(Paint.bar(under, 0.20, 0.034, Vector3.UP, 0.010), Transform3D.IDENTITY, WOOD, 0.9)
		for side in 2:
			p.add(Paint.tube(rails[side], 0.008, 5, 1), Transform3D.IDENTITY, Join.BRASS)
	var long := _run[_run.size() - 1]
	var count := int(long / 0.22)
	for k in count:
		var here := _place((k + 0.5) * long / count)
		p.group = _wall_of(here.origin)
		p.add(Paint.block(Vector3(0.13, 0.014, 0.036), 0.004), here * Transform3D(Basis(), Vector3(0.0, -0.026, 0.0)), Paint.tone(WOOD, -0.14))
		if k % 6 == 3:
			p.add(Paint.tube([here * Vector3(0.0, -0.06, 0.0), here * Vector3(0.05, -0.12, 0.0), here * Vector3(0.10, -0.24, 0.0)] if _room.is_inside(here * Vector3(-0.3, 0.0, 0.0)) else [here * Vector3(0.0, -0.06, 0.0), here * Vector3(-0.05, -0.12, 0.0), here * Vector3(-0.10, -0.24, 0.0)], 0.013, 5, 2), Transform3D.IDENTITY, Join.BRASS)


func _wall_of(at: Vector3) -> int:
	var best := 0
	for i in _room.walls.size():
		if -_room.behind(i, at) < -_room.behind(best, at):
			best = i
	return best


static func _wheels(p: Paint, places: Array, size: float) -> void:
	for z: float in places:
		for side: float in [-1.0, 1.0]:
			p.add(Paint.drum(size, size, 0.016, 12, 0.004), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * 0.050 + 0.008, size, z)), Join.VELVET)
			p.add(Paint.ball(size * 0.35, 6, 4), Transform3D(Basis(), Vector3(side * 0.060, size, z)), Join.BRASS)


static func _paint_engine(p: Paint) -> void:
	var green := [Color("4f8f7f"), Color("31635f")]
	_wheels(p, [-0.095, -0.02], 0.026)
	_wheels(p, [0.075], 0.038)
	p.add(Paint.block(Vector3(0.10, 0.026, 0.29), 0.008), Transform3D(Basis(), Vector3(0.0, 0.046, 0.0)), Join.VELVET)
	p.add(Paint.drum(0.046, 0.046, 0.165, 14, 0.010), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.103, 0.035)), green)
	for z: float in [-0.115, -0.04]:
		p.add(Paint.hoop(0.047, 0.005, 14, 4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.103, z)), Join.BRASS)
	# (Its front is the face of a cat.)
	p.add(Paint.drum(0.040, 0.040, 0.012, 14, 0.004), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.103, -0.128)), Join.LINEN)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.006, 6, 4), Transform3D(Basis(), Vector3(side * 0.016, 0.110, -0.141)), Pal.DARK)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.0, 0.034)], 6), Transform3D(Basis(Vector3.BACK, -side * 0.35), Vector3(side * 0.028, 0.138, -0.112)), green)
	p.add(Paint.ball(0.006, 6, 4), Transform3D(Basis(), Vector3(0.0, 0.098, -0.142)), Join.VELVET)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.013, 0.036), Vector2(0.024, 0.058), Vector2(0.018, 0.058), Vector2(0.0, 0.050)], 10), Transform3D(Basis(), Vector3(0.0, 0.140, -0.078)), Pal.DARK)
	p.add(Paint.ball(0.016, 8, 5), Transform3D(Basis(), Vector3(0.0, 0.150, -0.020)), Join.BRASS)
	p.add(Paint.block(Vector3(0.10, 0.115, 0.085), 0.010), Transform3D(Basis(), Vector3(0.0, 0.115, 0.082)), green)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate(Paint.round_rect(0.044, 0.044, 0.012, 2), 0.006, 0.002), Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 0.050, 0.135, 0.082)), Join.GLOW)
	p.add(Paint.block(Vector3(0.122, 0.016, 0.110), 0.006), Transform3D(Basis(), Vector3(0.0, 0.181, 0.082)), Join.VELVET)


static func _bed(p: Paint, colors: Array, high := 0.050) -> void:
	_wheels(p, [-0.075, 0.075], 0.026)
	p.add(Paint.block(Vector3(0.09, 0.022, 0.25), 0.007), Transform3D(Basis(), Vector3(0.0, 0.046, 0.0)), WOOD)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.block(Vector3(0.012, high, 0.225), 0.004), Transform3D(Basis(), Vector3(side * 0.050, 0.055 + high * 0.5, 0.0)), colors)
		p.add(Paint.block(Vector3(0.10, high, 0.012), 0.004), Transform3D(Basis(), Vector3(0.0, 0.055 + high * 0.5, side * 0.108)), colors)
	p.add(Paint.tube([Vector3(0.0, 0.046, -0.12), Vector3(0.0, 0.046, -0.20)], 0.006, 5, 1), Transform3D.IDENTITY, Join.BRASS)


static func _paint_coal(p: Paint) -> void:
	_bed(p, Pal.YELLOW)
	for k in 9:
		p.add(Paint.plate(Paint.star(5, 0.030, 0.014), 0.012, 0.004), Transform3D(Basis.from_euler(Vector3(-1.2 + 0.5 * sin(k * 2.0), k * 1.3, 0.0)), Vector3(-0.026 + 0.026 * (k % 3), 0.105 + 0.006 * (k % 2), -0.075 + 0.075 * floorf(k / 3.0))), [Color("ffd76a"), Color("d99b3a")])


static func _paint_coach(p: Paint) -> void:
	_bed(p, Pal.CLOTH["SKY"], 0.040)
	Plush.kitten(p, Transform3D(Basis(), Vector3(0.0, 0.055, -0.040)), 0.150, {}, Join.VELVET)
	Plush.bear(p, Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.0, 0.055, 0.062)), 0.135)


static func _paint_last(p: Paint) -> void:
	_bed(p, Join.VELVET, 0.030)
	for z: float in [-0.095, 0.095]:
		for side: float in [-1.0, 1.0]:
			p.add(Paint.tube([Vector3(side * 0.045, 0.06, z), Vector3(side * 0.045, 0.165, z)], 0.006, 5, 1), Transform3D.IDENTITY, Join.BRASS)
	p.add(Paint.block(Vector3(0.125, 0.014, 0.245), 0.006), Transform3D(Basis(), Vector3(0.0, 0.170, 0.0)), Pal.LEAF)
	Plush.bunny(p, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.055, 0.025)), 0.125)


func whistle() -> void:
	_fast = 7.0
	Sfx.play("whistle", -12.0, 1.5)


func _process(delta: float) -> void:
	if _cars.is_empty() or not is_visible_in_tree():
		return
	_time += delta
	_fast = maxf(_fast - delta, 0.0)
	_at += delta * lerpf(0.42, 1.55, smoothstep(0.0, 1.2, _fast))
	for k in _cars.size():
		_cars[k].transform = _place(_at - k * APART) * Transform3D(Basis(Vector3.BACK, 0.02 * sin(_time * 9.0 + k)), Vector3(0.0, 0.0, 0.0))
	for k in _puffs.size():
		var part := fposmod(_time * 0.7 + k / 3.0, 1.0)
		_puffs[k].position = _place(_at - 0.08 - part * 0.42) * Vector3(0.0, 0.20 + part * 0.16, -0.16)
		_puffs[k].scale = Vector3.ONE * (0.25 + 0.85 * part) * (1.0 - smoothstep(0.75, 1.0, part))
