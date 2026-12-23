extends "res://scripts/home/goods/thing.gd"
## A record player with a horn like a big flower, on a stand full of records. □ puts on the next
## record: that piece of the game's music plays at once (music.gd has three).

const LABELS := [Join.VELVET, Pal.YELLOW, Pal.CLOTH["SKY"]]
const PLATE := Vector3(-0.035, 0.602, 0.215)

var _record: Node3D
var _disc: MeshInstance3D
var _arm: Node3D
var _horn: Node3D
var _notes: Node3D
var _which := -1
var _change := -1.0     # seconds since she asked for another record, less than 0: none
var _time := 0.0
var _next := 0.0


func set_up() -> void:
	part(paint)
	_horn = joint(Vector3(0.13, 0.62, 0.10))
	part(paint_horn, Transform3D.IDENTITY, _horn)
	_record = joint(PLATE)
	_arm = joint(Vector3(-0.185, 0.632, 0.10))
	part(paint_arm, Transform3D.IDENTITY, _arm, false)
	_arm.rotation.y = -0.15
	_notes = Rising.of("note")
	add_child(_notes)
	stands(Vector3(0.62, 0.60, 0.42), Vector3(0.0, 0.0, 0.22))
	spot(Vector3(0.0, 0.0, 0.62), func() -> String: return "" if _change >= 0.0 else ("[E]  Soita levy" if _which < 0 else "[E]  Vaihda levy"), func(_who: Node) -> void:
		_change = 0.0
		Tones.play("home_creak", -12.0, 1.5))


func _put_on(which: int) -> void:
	if _disc != null:
		_disc.queue_free()
		room._painted.erase(_disc)
	_disc = part(func(p: Paint) -> void: _paint_record(p, LABELS[which]), Transform3D.IDENTITY, _record, false)


static func _paint_record(p: Paint, label: Array) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.128, 0.0), Vector2(0.131, 0.004), Vector2(0.128, 0.008), Vector2(0.0, 0.008)], 26), Transform3D.IDENTITY, Pal.CLOTH["BLACK"])
	for k in 3:
		p.add(Paint.hoop(0.070 + k * 0.021, 0.0016, 26, 4), Transform3D(Basis(), Vector3(0.0, 0.0085, 0.0)), Pal.GREY)
	p.add(Paint.plate(Paint.round_edge(0.045, 16), 0.004, 0.001), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.010, 0.0)), label)
	p.add(Paint.plate(Paint.heart(0.034), 0.004, 0.001), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.022, 0.012, 0.0)), CREAM)
	p.add(Paint.ball(0.006, 6, 4), Transform3D(Basis(), Vector3(0.0, 0.012, 0.0)), Join.BRASS)


func _process(delta: float) -> void:
	_time += delta
	var plays: bool = _which >= 0 and Sfx.music.is_playing() and Sfx.music.piece == Sfx.music.NAMES[_which]
	if _change >= 0.0:
		var before := _change
		_change += delta
		_arm.rotation.y = lerpf(_arm.rotation.y, -0.15, minf(1.0, delta * 9.0))
		# The old one flies up and away, the new one comes down, and the needle goes to it.
		if before < 0.75 and _change >= 0.75:
			_which = (_which + 1) % LABELS.size()
			_put_on(_which)
			Tones.play("home_spring", -12.0, 1.2)
		if _change < 0.75:
			_record.position = PLATE + Vector3(0.0, 0.42 * smoothstep(0.2, 0.75, _change), 0.0)
			_record.scale = Vector3.ONE * (1.0 - smoothstep(0.45, 0.72, _change) * 0.98)
		else:
			var t := minf((_change - 0.75) / 0.45, 1.0)
			_record.scale = Vector3.ONE * smoothstep(0.0, 0.5, t)
			_record.position = PLATE + Vector3(0.0, 0.30 * (1.0 - t * t) + 0.03 * sin(clampf((_change - 1.2) / 0.2, 0.0, 1.0) * PI), 0.0)
		if before < 1.75 and _change >= 1.75:
			Sfx.music.put_on(Sfx.music.NAMES[_which])
			_change = -1.0
	elif plays:
		_record.rotation.y -= delta * 3.4
		_arm.rotation.y = lerpf(_arm.rotation.y, 0.62, minf(1.0, delta * 3.0))
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(0.7, 1.3)
			_notes.fling(Vector3(0.13 + randf_range(-0.08, 0.08), 1.12, 0.42))
	else:
		_arm.rotation.y = lerpf(_arm.rotation.y, -0.15, minf(1.0, delta * 2.0))
	var beat := absf(sin(_time * 3.4)) if plays else 0.0
	_horn.scale = Vector3(1.0 + 0.035 * beat, 1.0 - 0.025 * beat, 1.0 + 0.035 * beat)
	_horn.rotation.z = 0.05 * sin(_time * 1.7) if plays else lerpf(_horn.rotation.z, 0.0, minf(1.0, delta * 3.0))


static func paint_whole(p: Paint) -> void:
	paint(p)
	p.take(paint_horn, Transform3D(Basis(), Vector3(0.13, 0.62, 0.10)))
	p.take(paint_arm, Transform3D(Basis(Vector3.UP, 0.62), Vector3(-0.185, 0.632, 0.10)))
	p.take(_paint_record.bind(LABELS[0]), Transform3D(Basis(), PLATE))


static func paint(p: Paint) -> void:
	# The stand: two boards on turned legs, and the records between them.
	for x: float in [-1.0, 1.0]:
		for z: float in [0.045, 0.395]:
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.024, 0.05), Vector2(0.018, 0.11), Vector2(0.022, 0.13), Vector2(0.017, 0.30), Vector2(0.024, 0.42), Vector2(0.0, 0.42)], 9), Transform3D(Basis(), Vector3(x * 0.27, 0.0, z)), NUT, 0.5)
	p.add(Paint.block(Vector3(0.62, 0.030, 0.42), 0.011), Transform3D(Basis(), Vector3(0.0, 0.435, 0.22)), NUT, 0.8)
	p.add(Paint.block(Vector3(0.56, 0.022, 0.37), 0.008), Transform3D(Basis(), Vector3(0.0, 0.135, 0.22)), NUT, 0.8)
	var covers := [Join.VELVET, Pal.CLOTH["SKY"], CREAM, Pal.YELLOW, TEAL, Pal.CLOTH["LILAC"], ROSE, Pal.LEAF, Pal.GINGER, Pal.CLOTH["NAVY"]]
	for k in 10:
		var x := -0.225 + k * 0.046
		var lean := 0.0 if k < 6 else 0.13
		p.add(Paint.block(Vector3(0.017, 0.245, 0.245), 0.003), Transform3D(Basis(Vector3.BACK, lean), Vector3(x + lean * 0.10, 0.270, 0.22 + 0.012 * sin(k * 2.7))), covers[k])
	# The box with its carved edge, a brass band, two paws in front, and the crank.
	p.add(Paint.block(Vector3(0.46, 0.115, 0.36), 0.020), Transform3D(Basis(), Vector3(0.0, 0.512, 0.22)), OAK, 0.8)
	p.add(Paint.block(Vector3(0.485, 0.024, 0.385), 0.010), Transform3D(Basis(), Vector3(0.0, 0.462, 0.22)), NUT, 0.8)
	p.add(Paint.block(Vector3(0.475, 0.020, 0.375), 0.008), Transform3D(Basis(), Vector3(0.0, 0.572, 0.22)), NUT, 0.8)
	p.add(Paint.plate(Paint.round_rect(0.32, 0.062, 0.028, 5), 0.010, 0.003), Transform3D(Basis(), Vector3(0.0, 0.516, 0.401)), GOLD)
	for side: float in [-1.0, 1.0]:
		var paw := Transform3D(Basis(), Vector3(side * 0.095, 0.510, 0.409))
		p.add(Paint.plate(Paint.round_edge(0.013, 10), 0.006, 0.002), paw, NUT)
		for k in 3:
			p.add(Paint.plate(Paint.round_edge(0.0058, 8), 0.006, 0.002), paw * Transform3D(Basis(), Vector3((k - 1) * 0.013, 0.017 - absf(k - 1) * 0.004, 0.0)), NUT)
	p.add(Paint.plate(Paint.heart(0.040), 0.008, 0.002), Transform3D(Basis(), Vector3(0.0, 0.516, 0.409)), Join.VELVET)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.138, 0.0), Vector2(0.142, 0.008), Vector2(0.136, 0.015), Vector2(0.0, 0.015)], 26), Transform3D(Basis(), Vector3(PLATE.x, 0.584, PLATE.z)), Join.VELVET)
	p.add(Paint.tube([Vector3(0.225, 0.515, 0.27), Vector3(0.275, 0.515, 0.27), Vector3(0.292, 0.500, 0.27), Vector3(0.292, 0.435, 0.27), Vector3(0.300, 0.425, 0.27), Vector3(0.335, 0.425, 0.27)], 0.008, 6, 2), Transform3D.IDENTITY, Join.BRASS)
	p.add(Paint.ball(0.017, 8, 6), Transform3D(Basis.from_scale(Vector3(1.5, 1.0, 1.0)), Vector3(0.345, 0.425, 0.27)), Join.VELVET)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.030, 0.018), Vector2(0.018, 0.045), Vector2(0.0, 0.045)], 12), Transform3D(Basis(), Vector3(0.13, 0.580, 0.10)), Join.BRASS)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.013, 0.020), Vector2(0.013, 0.045), Vector2(0.0, 0.050)], 10), Transform3D(Basis(), Vector3(-0.185, 0.580, 0.10)), Join.BRASS)


static func paint_arm(p: Paint) -> void:
	p.add(Paint.ball(0.016, 8, 5), Transform3D.IDENTITY, Join.BRASS)
	p.add(Paint.tube([Vector3.ZERO, Vector3(0.0, 0.010, 0.07), Vector3(0.0, 0.004, 0.125), Vector3(0.010, -0.010, 0.150)], [0.008, 0.007, 0.006, 0.006], 6, 2), Transform3D.IDENTITY, Join.BRASS)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.012), Vector2(0.0, 0.014)], 10), Transform3D(Basis(), Vector3(0.010, -0.018, 0.152)), GOLD)


## A tube that rises, bends forward and opens like a morning glory with nine petals.
static func paint_horn(p: Paint) -> void:
	var rows := []
	var inner := []
	var spine := [Vector3(0.0, -0.01, 0.0), Vector3(0.0, 0.14, -0.045), Vector3(0.0, 0.30, -0.030), Vector3(0.0, 0.42, 0.085), Vector3(0.0, 0.50, 0.26)]
	for k in 15:
		var t := k / 14.0
		var at := _along(spine, t)
		var way := (_along(spine, minf(t + 0.02, 1.0)) - _along(spine, maxf(t - 0.02, 0.0))).normalized()
		var radius := 0.014 + 0.030 * t + 0.185 * pow(t, 4.2)
		var side := Vector3.RIGHT
		var up := side.cross(way).normalized()
		var row := PackedVector3Array()
		var low := PackedVector3Array()
		for j in 36:
			var a := j * TAU / 36.0
			var petal := absf(cos(a * 4.5))
			var r := radius * (1.0 - 0.17 * smoothstep(0.75, 1.0, t) * (1.0 - pow(petal, 0.7)))
			var lip := way * (0.030 * smoothstep(0.8, 1.0, t) * petal)
			row.append(at + (side * cos(a) + up * sin(a)) * r - lip)
			low.append(at + (side * cos(a) + up * sin(a)) * r * 0.965 - lip + way * 0.004)
		rows.append(row)
		inner.append(low)
	p.add(Paint.sheet(rows, true, true), Transform3D.IDENTITY, Join.VELVET)
	p.add(Paint.sheet(inner.slice(6), true, false), Transform3D.IDENTITY, GOLD)
	var rim := Array(rows[14])
	rim.append(rows[14][0])
	p.add(Paint.tube(rim, 0.0065, 5, 1), Transform3D.IDENTITY, GOLD)
	p.add(Paint.hoop(0.026, 0.007, 14, 5), Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0.0, 0.13, -0.042)), GOLD)


static func _along(line: Array, t: float) -> Vector3:
	var at := clampf(t, 0.0, 1.0) * (line.size() - 1)
	var k := mini(int(at), line.size() - 2)
	var a: Vector3 = line[maxi(k - 1, 0)]
	var d: Vector3 = line[mini(k + 2, line.size() - 1)]
	return (line[k] as Vector3).cubic_interpolate(line[k + 1], a, d, at - k)
