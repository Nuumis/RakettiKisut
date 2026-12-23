extends "res://scripts/home/goods/thing.gd"
## A sweeping robot with a cat's face. It hums round the living room at its ease, and a kitten rides on
## it. It waits when she is in its way; with □ it whirls round.

const BusyCat := preload("res://scripts/busy_cat.gd")
const SPEED := 0.34

## Its way round the room (metres on the plan), set by the room. It ends where it begins.
static var way: PackedVector2Array = []

var _it: Node3D
var _eyes: MeshInstance3D
var _rides: Node3D
var _aim := 1
var _turn := 0.0
var _pace := 0.0
var _whirl := 0.0
var _waits := 0.0
var _time := 0.0
var _spot: Node3D


func set_up() -> void:
	_it = Node3D.new()
	add_child(_it)
	part(paint, Transform3D.IDENTITY, _it)
	_eyes = part(_paint_eyes, Transform3D(Basis(), Vector3(0.0, 0.064, 0.0)), _it, false)
	_rides = joint(Vector3(0.0, 0.098, 0.02), _it)
	BusyCat.place(room.home.space.here, Vector3.UP, Vector3.FORWARD, {"on": _rides, "moves": true, "work": "sit", "also": ["loaf", "sit", "sleep"], "every": Vector2(14.0, 30.0), "size": 0.72, "greets": false, "solid": false,
			"coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER]}})
	_it.position = Vector3(way[0].x, room.ground, way[0].y)
	_turn = _toward(1)
	_spot = spot(Vector3.ZERO, func() -> String: return "[E]  Pyöräytä" if _whirl <= 0.0 else "", func(_who: Node) -> void:
		_whirl = 1.6
		Tones.play("home_beep", -10.0), Vector2(0.10, 0.10), 0.85)


func _toward(k: int) -> float:
	var off := way[k] - Vector2(_it.position.x, _it.position.z)
	return atan2(-off.x, -off.y)


func _process(delta: float) -> void:
	_time += delta
	var to_her: Vector3 = global_transform.affine_inverse() * her.global_position - _it.position
	var ahead := Vector2(-sin(_turn), -cos(_turn)).dot(Vector2(to_her.x, to_her.z))
	var far := Vector2(to_her.x, to_her.z).length()
	var blocked: bool = far < 0.62 and ahead > -0.05
	if _whirl > 0.0:
		_whirl -= delta
		_turn += delta * TAU * 2.0 / 1.6 * smoothstep(0.0, 0.35, _whirl) * smoothstep(1.6, 1.3, _whirl) * 1.25
		_pace = 0.0
		if _whirl <= 0.0:
			Tones.play("home_beep", -13.0, 1.2)
	elif blocked:
		if _waits == 0.0:
			Tones.play("home_beep", -16.0, randf_range(0.95, 1.05))
		_waits += delta
		_pace = move_toward(_pace, 0.0, delta * 1.5)
	else:
		_waits = 0.0 if far > 0.9 else _waits
		var off := way[_aim] - Vector2(_it.position.x, _it.position.z)
		if off.length() < 0.22:
			_aim = (_aim + 1) % way.size()
			off = way[_aim] - Vector2(_it.position.x, _it.position.z)
		var wanted := angle_difference(_turn, atan2(-off.x, -off.y))
		_turn += clampf(wanted, -delta * 1.1, delta * 1.1)
		_pace = move_toward(_pace, SPEED * clampf(1.0 - absf(wanted) * 1.1, 0.0, 1.0), delta * 0.5)
	_it.position += Vector3(-sin(_turn), 0.0, -cos(_turn)) * _pace * delta
	_it.rotation.y = _turn
	_eyes.scale.y = 0.12 if fmod(_time, 4.1) < 0.12 or (blocked and fmod(_time, 0.9) < 0.12) else 1.0
	_spot.position = _it.position
	_rides.rotation.y = 0.12 * sin(_time * 0.8)


static func paint_whole(p: Paint) -> void:
	paint(p)
	p.take(_paint_eyes, Transform3D(Basis(), Vector3(0.0, 0.064, 0.0)))


static func paint(p: Paint) -> void:
	var shell := [Color("f3ede0"), Color("c8bda8")]
	p.add(Paint.lathe([Vector2(0.0, 0.010), Vector2(0.180, 0.010), Vector2(0.200, 0.022), Vector2(0.204, 0.045), Vector2(0.196, 0.050), Vector2(0.196, 0.058), Vector2(0.204, 0.063), Vector2(0.198, 0.080), Vector2(0.178, 0.090), Vector2(0.0, 0.094)], 32), Transform3D.IDENTITY, shell)
	p.add(Paint.hoop(0.199, 0.0055, 32, 5), Transform3D(Basis(), Vector3(0.0, 0.054, 0.0)), TEAL)
	# A soft mat for who rides on it, and the face in front.
	p.add(Paint.plate(Paint.round_edge(0.135, 48, 12, 0.006), 0.010, 0.004), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.097, 0.030)), Join.VELVET)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate([Vector2(-0.036, 0.0), Vector2(0.036, 0.0), Vector2(0.006, 0.066), Vector2(-0.006, 0.066)], 0.024, 0.009), Transform3D(Basis(Vector3.BACK, side * -0.30), Vector3(side * 0.095, 0.084, -0.140)), shell)
		p.add(Paint.plate([Vector2(-0.018, 0.006), Vector2(0.018, 0.006), Vector2(0.0, 0.044)], 0.006, 0.002), Transform3D(Basis(Vector3.BACK, side * -0.30), Vector3(side * 0.095, 0.084, -0.154)), ROSE)
		for k in 2:
			p.add(Paint.tube([Vector3(side * 0.055, 0.040 - 0.010 * k, -0.198), Vector3(side * 0.105, 0.042 - 0.018 * k, -0.200), Vector3(side * 0.150, 0.046 - 0.028 * k, -0.190)], [0.0028, 0.0026, 0.0014], 5, 2), Transform3D.IDENTITY, Pal.DARK)
	p.add(Paint.ball(0.0085, 8, 5), Transform3D(Basis.from_scale(Vector3(1.4, 0.9, 0.8)), Vector3(0.0, 0.044, -0.204)), ROSE)
	# Two little brooms that stick out in front.
	for side: float in [-1.0, 1.0]:
		for k in 7:
			var a := k * TAU / 7.0
			p.add(Paint.tube([Vector3(side * 0.135, 0.016, -0.135), Vector3(side * 0.135 + cos(a) * 0.055, 0.006, -0.135 + sin(a) * 0.055)], [0.004, 0.002], 4, 1), Transform3D.IDENTITY, GOLD)


static func _paint_eyes(p: Paint) -> void:
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0135, 9, 6), Transform3D(Basis.from_scale(Vector3(0.9, 1.15, 0.5)), Vector3(side * 0.050, 0.0, -0.193)), [Color("7fe0d0")])
