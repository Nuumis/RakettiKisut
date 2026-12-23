extends "res://scripts/home/goods/thing.gd"
## A whale that blows soap bubbles: it stands on a stool and fills the room with them. They pop when
## she runs into them.

const Spray := preload("res://scripts/home/goods/spray.gd")
const MOUTH := Vector3(0.0, 0.690, 0.02)

var _spray: Spray
var _whale: Node3D
var _left := 0.0
var _next := 0.0
var _time := 0.0


func set_up() -> void:
	part(paint_stool)
	_whale = joint(Vector3(0.0, 0.40, 0.17))
	part(paint_whale, Transform3D.IDENTITY, _whale)
	_spray = Spray.new()
	add_child(_spray)
	_spray.thing = self
	room.solid_round(0.20, 0.75, in_room(Transform3D(Basis(), Vector3(0.0, 0.0, 0.17))).origin)
	shades(Vector2(0.30, 0.30), Vector3(0.0, 0.0, 0.17))
	spot(Vector3(0.0, 0.0, 0.35), func() -> String: return "[E]  Lopeta" if _left > 0.0 else "[E]  Puhalla kuplia", func(_who: Node) -> void:
		_left = 0.0 if _left > 0.0 else 22.0
		Tones.play("home_blow", -14.0, 1.3), Vector2(0.15, 0.15), 0.95)


func _process(delta: float) -> void:
	_time += delta
	var on := _left > 0.0
	_left = maxf(_left - delta, 0.0)
	_whale.scale = Vector3(1.0 + 0.035 * sin(_time * 7.0), 1.0 - 0.035 * sin(_time * 7.0), 1.0) if on else Vector3.ONE
	if on:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(0.10, 0.24)
			_spray.blow(MOUTH + Vector3(0.0, 0.0, 0.15), Vector3(randf_range(-0.45, 0.45), randf_range(0.45, 0.75), randf_range(0.15, 0.95)), randf_range(0.030, 0.085))


static func paint_whole(p: Paint) -> void:
	paint_stool(p)
	p.take(paint_whale, Transform3D(Basis(), Vector3(0.0, 0.40, 0.17)))


static func paint_stool(p: Paint) -> void:
	var at := Transform3D(Basis(), Vector3(0.0, 0.0, 0.17))
	for k in 4:
		var a := k * TAU / 4.0 + PI * 0.25
		p.add(Paint.tube([Vector3(cos(a) * 0.185, 0.0, sin(a) * 0.185), Vector3(cos(a) * 0.125, 0.37, sin(a) * 0.125)], [0.014, 0.022], 8, 1), at, CREAM, 0.4)
	p.add(Paint.hoop(0.158, 0.010, 24, 6), at * Transform3D(Basis(), Vector3(0.0, 0.16, 0.0)), GOLD)
	p.add(Paint.lathe([Vector2(0.0, 0.365), Vector2(0.175, 0.365), Vector2(0.190, 0.382), Vector2(0.175, 0.400), Vector2(0.0, 0.402)], 24), at, OAK, 0.6)


static func paint_whale(p: Paint) -> void:
	var blue := [Color("6fb2d2"), Color("4a84ab")]
	var pale := [Color("e9f1ee"), Color("b9c9d2")]
	# It looks to the left a little: head toward -X, tail up at +X.
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.008), Vector2(0.128, 0.045), Vector2(0.146, 0.100), Vector2(0.130, 0.160), Vector2(0.085, 0.202), Vector2(0.0, 0.218)], 24), Transform3D(Basis.from_scale(Vector3(1.28, 1.0, 1.0)), Vector3(-0.025, 0.0, 0.0)), blue)
	p.add(Paint.ball(0.120, 20, 12), Transform3D(Basis.from_scale(Vector3(1.32, 0.62, 0.98)), Vector3(-0.040, 0.066, 0.012)), pale)
	p.add(Paint.tube([Vector3(0.10, 0.085, 0.0), Vector3(0.185, 0.115, 0.0), Vector3(0.225, 0.185, 0.0), Vector3(0.215, 0.235, 0.0)], [0.090, 0.055, 0.032, 0.022], 14, 3), Transform3D.IDENTITY, blue)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.052, 12, 8), Transform3D(Basis(Vector3.UP, side * 0.7) * Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3(0.7, 0.26, 1.35)), Vector3(0.215, 0.250, side * 0.048)), blue)
		p.add(Paint.ball(0.038, 12, 8), Transform3D(Basis(Vector3.RIGHT, side * 0.5) * Basis.from_scale(Vector3(1.2, 0.3, 1.0)), Vector3(0.0, 0.055, side * 0.150)), blue)
		p.add(Paint.ball(0.0150, 10, 7), Transform3D(Basis(), Vector3(-0.122, 0.112, side * 0.102)), Pal.DARK)
		p.add(Paint.ball(0.0050, 6, 4), Transform3D(Basis(), Vector3(-0.129, 0.119, side * 0.115)), [Color("ffffff")])
		p.add(Paint.ball(0.019, 9, 6), Transform3D(Basis.from_scale(Vector3(1.1, 0.7, 0.4)), Vector3(-0.088, 0.082, side * 0.124)), ROSE)
	p.add(Paint.tube([Vector3(-0.196, 0.085, -0.055), Vector3(-0.205, 0.078, 0.0), Vector3(-0.196, 0.085, 0.055)], 0.005, 6, 2), Transform3D.IDENTITY, Pal.DARK)
	# Out of its back comes a brass horn, where the bubbles are blown.
	p.add(Paint.lathe([Vector2(0.018, 0.0), Vector2(0.016, 0.040), Vector2(0.026, 0.065), Vector2(0.046, 0.082), Vector2(0.050, 0.088), Vector2(0.040, 0.084), Vector2(0.012, 0.060), Vector2(0.0, 0.058)], 18), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.0, 0.205, 0.0)), GOLD)
