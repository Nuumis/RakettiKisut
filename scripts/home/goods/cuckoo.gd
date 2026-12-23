extends "res://scripts/home/goods/thing.gd"
## A cuckoo clock in which no cuckoo lives: when she presses the button the little door under the
## roof flies open and a kitten comes out on a spring and calls three times.

const DOOR := Vector3(0.0, 0.135, 0.115)

var _flaps: Array[Node3D] = []
var _kitten: Node3D
var _pendulum: Node3D
var _cones: Array[Node3D] = []
var _hand: Array[Node3D] = []
var _call := -1.0
var _time := 0.0


func set_up() -> void:
	part(paint)
	for side: float in [-1.0, 1.0]:
		var flap := joint(DOOR + Vector3(side * 0.052, 0.0, 0.006))
		part(_paint_flap.bind(side), Transform3D.IDENTITY, flap, false)
		_flaps.append(flap)
	_kitten = joint(DOOR + Vector3(0.0, -0.015, -0.10))
	part(_paint_kitten, Transform3D.IDENTITY, _kitten, false)
	_kitten.visible = false
	_pendulum = joint(Vector3(0.0, -0.19, 0.085))
	part(_paint_pendulum, Transform3D.IDENTITY, _pendulum, false)
	for side: float in [-1.0, 1.0]:
		var cone := joint(Vector3(side * 0.075, -0.19, 0.075))
		part(_paint_cone.bind(0.30 if side < 0.0 else 0.42), Transform3D.IDENTITY, cone, false)
		_cones.append(cone)
	for k in 2:
		var hand := joint(Vector3(0.0, -0.035, 0.150 + k * 0.004))
		part(func(p: Paint) -> void:
			var long: float = [0.046, 0.066][k]
			p.add(Paint.bar([Vector3(0.0, -0.012, 0.0), Vector3(0.0, long * 0.7, 0.0), Vector3(0.0, long, 0.0)], [0.009, 0.013, 0.002], 0.003, Vector3.BACK, 0.001), Transform3D.IDENTITY, CREAM), Transform3D.IDENTITY, hand, false)
		_hand.append(hand)
	var floor_at: float = -(get_parent() as Node3D).position.y + room.ground
	spot(Vector3(0.0, floor_at, 0.45), func() -> String: return "[E]  Kukkuu" if _call < 0.0 else "", func(_who: Node) -> void: _call = 0.0, Vector2(0.25, 0.15), 0.9)


func _process(delta: float) -> void:
	_time += delta
	_pendulum.rotation.z = 0.22 * sin(_time * 3.6)
	_hand[0].rotation.z = -_time * 0.004 - 2.2
	_hand[1].rotation.z = -_time * 0.05 - 0.7
	if _call < 0.0:
		return
	var before := _call
	_call += delta
	# Open, three calls, back in.
	var open := smoothstep(0.0, 0.14, _call) * (1.0 - smoothstep(3.05, 3.25, _call))
	var out := 0.0
	for k in 3:
		var t := _call - 0.12 - k * 0.95
		if t > 0.0:
			out = maxf(out, smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.62, 0.80, t)) * (1.0 + 0.30 * exp(-t * 7.0) * sin(t * 34.0)))
		if before < 0.17 + k * 0.95 and _call >= 0.17 + k * 0.95:
			Tones.play("home_cuckoo", -7.0, [1.0, 1.0, 1.12][k])
	if before < 0.02:
		Tones.play("home_spring", -11.0)
	for k in 2:
		_flaps[k].rotation.y = (-1.0 if k == 0 else 1.0) * open * 2.0
	_kitten.visible = open > 0.05
	_kitten.position.z = DOOR.z - 0.10 + 0.20 * out
	_kitten.rotation.z = 0.16 * sin(_call * 9.0) * out
	_cones[0].position.y = -0.19 - 0.02 * out
	_cones[1].position.y = -0.19 + 0.02 * out
	if _call > 3.3:
		_call = -1.0
		Sfx.play("close", -16.0, 1.5)


static func paint_whole(p: Paint) -> void:
	paint(p)
	for side: float in [-1.0, 1.0]:
		p.take(_paint_flap.bind(side), Transform3D(Basis(Vector3.UP, side * 2.0), DOOR + Vector3(side * 0.052, 0.0, 0.006)))
		p.take(_paint_cone.bind(0.30 if side < 0.0 else 0.42), Transform3D(Basis(), Vector3(side * 0.075, -0.19, 0.075)))
	p.take(_paint_kitten, Transform3D(Basis(), DOOR + Vector3(0.0, -0.015, 0.09)))
	p.take(_paint_pendulum, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, -0.19, 0.085)))


static func paint(p: Paint) -> void:
	# The little house, its gable with a door, a base with carved scallops.
	p.add(Paint.plate([Vector2(-0.145, -0.17), Vector2(0.145, -0.17), Vector2(0.145, 0.085), Vector2(0.0, 0.245), Vector2(-0.145, 0.085)], 0.13, 0.010), Transform3D(Basis(), Vector3(0.0, 0.0, 0.068)), OAK, 0.8)
	p.add(Paint.block(Vector3(0.34, 0.026, 0.165), 0.010), Transform3D(Basis(), Vector3(0.0, -0.180, 0.080)), NUT, 0.7)
	for k in 5:
		p.add(Paint.plate(Paint.round_edge(0.034, 12), 0.020, 0.006), Transform3D(Basis(), Vector3((k - 2) * 0.062, -0.196, 0.142)), NUT)
	for side: float in [-1.0, 1.0]:
		# The roof with its shingles, and carved leaves along it.
		var slope := Transform3D(Basis(Vector3.BACK, side * -0.835), Vector3(side * 0.098, 0.182, 0.088))
		p.add(Paint.block(Vector3(0.300, 0.022, 0.215), 0.008), slope, [Color("b3453d"), Color("83302f")], 0.5)
		for k in 4:
			for j in 4:
				p.add(Paint.block(Vector3(0.078, 0.012, 0.050), 0.005), slope * Transform3D(Basis(Vector3.BACK, side * 0.09), Vector3(side * (-0.105 + k * 0.070), 0.016, -0.078 + j * 0.052 + 0.006 * (k % 2))), Paint.tones([Color("c4544a"), Color("8f3936")], 0.10, 4)[(k * 3 + j) % 4])
		for k in 4:
			var along := -0.09 + k * 0.060
			p.add(Paint.plate([Vector2(0.0, 0.0), Vector2(0.026, 0.020), Vector2(0.022, 0.050), Vector2(0.0, 0.072), Vector2(-0.022, 0.050), Vector2(-0.026, 0.020)], 0.014, 0.005),
					slope * Transform3D(Basis(Vector3.BACK, PI + side * 0.5), Vector3(side * along, 0.012, 0.118)), Paint.tones(Pal.LEAF, 0.14, 3)[k % 3])
		p.add(Paint.plate(Paint.heart(0.034), 0.012, 0.003), Transform3D(Basis(), Vector3(side * 0.100, 0.035, 0.137)), Join.VELVET)
	p.add(Paint.ball(0.022, 9, 6), Transform3D(Basis(), Vector3(0.0, 0.292, 0.186)), GOLD)
	# The dial, and the dark room behind the door.
	p.add(Paint.plate(Paint.round_edge(0.086, 26), 0.020, 0.006), Transform3D(Basis(), Vector3(0.0, -0.035, 0.134)), NUT)
	p.add(Paint.hoop(0.084, 0.007, 26, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.035, 0.144)), GOLD)
	for k in 12:
		var a := k * TAU / 12.0
		p.add(Paint.block(Vector3(0.007, 0.016 if k % 3 == 0 else 0.009, 0.004), 0.001), Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.069, -0.035 + cos(a) * 0.069, 0.146)), CREAM)
	p.add(Paint.plate(Paint.round_rect(0.102, 0.100, 0.03, 5), 0.010, 0.002), Transform3D(Basis(), Vector3(0.0, DOOR.y, 0.131)), Pal.COFFEE_PAIR)


static func _paint_flap(p: Paint, side: float) -> void:
	p.add(Paint.plate(Paint.round_rect(0.050, 0.100, 0.012, 4), 0.009, 0.003), Transform3D(Basis(), Vector3(-side * 0.026, 0.0, 0.018)), Pal.LEAF)
	p.add(Paint.plate(Paint.heart(0.022), 0.012, 0.002), Transform3D(Basis(), Vector3(-side * 0.026, 0.0, 0.019)), GOLD)


static func _paint_kitten(p: Paint) -> void:
	Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.24), Vector3(0.0, -0.030, 0.0)), {"foot": Pal.GINGER, "wood": Pal.GINGER})
	p.add(Paint.lathe([Vector2(0.0, -0.045), Vector2(0.030, -0.040), Vector2(0.034, -0.026), Vector2(0.0, -0.018)], 10), Transform3D.IDENTITY, Join.VELVET)
	var coil := []
	for k in 25:
		coil.append(Vector3(cos(k * 1.05) * 0.015, -0.010 + sin(k * 1.05) * 0.015, -0.015 - k * 0.006))
	p.add(Paint.tube(coil, 0.0028, 4, 1), Transform3D.IDENTITY, Join.BRASS)


static func _paint_pendulum(p: Paint) -> void:
	p.add(Paint.bar([Vector3.ZERO, Vector3(0.0, -0.20, 0.0)], 0.007, 0.005, Vector3.BACK, 0.001), Transform3D.IDENTITY, NUT)
	p.add(Paint.plate([Vector2(0.0, 0.045), Vector2(0.030, 0.018), Vector2(0.036, -0.012), Vector2(0.018, -0.040), Vector2(0.0, -0.052), Vector2(-0.018, -0.040), Vector2(-0.036, -0.012), Vector2(-0.030, 0.018)], 0.014, 0.005), Transform3D(Basis(), Vector3(0.0, -0.22, 0.004)), GOLD)


static func _paint_cone(p: Paint, long: float) -> void:
	for k in int(long / 0.022):
		p.add(Paint.hoop(0.0055, 0.0018, 7, 4), Transform3D(Basis(Vector3.BACK, PI * 0.5) if k % 2 == 0 else Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.011 - k * 0.022, 0.0)), Join.BRASS)
	var cone := []
	for k in 7:
		var r: float = [0.012, 0.026, 0.031, 0.030, 0.026, 0.019, 0.010][k]
		cone.append(Vector2(r, -long - 0.016 * k))
		cone.append(Vector2(r * 0.80, -long - 0.016 * k - 0.010))
	cone.reverse()
	p.add(Paint.lathe([Vector2(0.0, -long - 0.115)] + cone + [Vector2(0.0, -long + 0.006)], 11), Transform3D.IDENTITY, NUT)
