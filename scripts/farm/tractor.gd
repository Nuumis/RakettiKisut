extends "res://scripts/farm/work.gd"
## Kaura's old red tractor. She climbs up to the seat, the engine coughs and shakes, and □ honks. It does not go
## anywhere: it has not for years, but it tells everybody that she is here. ✕ gets her down. Its nose is toward -Z.

const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")

const SEAT_AT := Vector3(0.0, 0.80, 0.52)
const RED := [Color("cf4f3d"), Color("933436")]
const DARK := [Color("5b5560"), Color("3c3843")]
const YELLOW := [Color("f4c95c"), Color("c8943c")]
const CREAM := [Color("fff3da"), Color("dcc6ae")]

var _all: Node3D
var _runs := 0.0
var _next := 0.0
var _honk := 9.0
var _walk := 0.4
var _up_from := Transform3D.IDENTITY


func _ready() -> void:
	add_to_group("interactable")
	_all = Node3D.new()
	add_child(_all)
	var p := Painted.new()
	# The bonnet, round at the top, with a grille that looks like whiskers and two lamps for eyes.
	p.add(Painted.block(Vector3(0.46, 0.44, 0.95), 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, -0.42)), RED, 0.4)
	p.add(Painted.block(Vector3(0.30, 0.26, 0.9), 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, -0.35)), DARK)
	p.add(Painted.block(Vector3(0.34, 0.30, 0.03), 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.70, -0.905)), CREAM)
	for i in 5:
		p.add(Painted.block(Vector3(0.025, 0.24, 0.02), 0.006), Transform3D(Basis.IDENTITY, Vector3((i - 2) * 0.06, 0.70, -0.925)), DARK)
	for s: float in [-1.0, 1.0]:
		p.add(Painted.tube([Vector3(s * 0.24, 0.86, -0.72), Vector3(s * 0.30, 0.90, -0.78)], 0.02, 6, 1), Transform3D.IDENTITY, DARK)
		p.add(Painted.lathe([Vector2(0.0, -0.05), Vector2(0.06, -0.04), Vector2(0.095, 0.04), Vector2(0.10, 0.055), Vector2(0.085, 0.05), Vector2(0.0, 0.052)], 12), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.31, 0.92, -0.80)), YELLOW)
		p.add(Painted.ball(0.07, 9, 6), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.35)), Vector3(s * 0.31, 0.92, -0.853)), CREAM)
		# Mudguards over the big wheels.
		var line := []
		for i in 8:
			var a := lerpf(-0.35, 2.5, i / 7.0)
			line.append(Vector3(s * 0.46, 0.52 + sin(a) * 0.60, 0.50 - cos(a) * 0.60))
		p.add(Painted.bar(line, 0.27, 0.04, Vector3.RIGHT, 0.012), Transform3D.IDENTITY, RED, 0.4)
		_wheel(p, Vector3(s * 0.47, 0.50, 0.50), 0.50, 0.20, 12)
		_wheel(p, Vector3(s * 0.36, 0.30, -0.62), 0.30, 0.13, 9)
	# The floor, the seat (a metal shell on a spring), the wheel, the pipe with a little lid.
	p.add(Painted.block(Vector3(0.60, 0.05, 0.62), 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.38)), DARK)
	p.add(Painted.tube([Vector3(0.0, 0.52, 0.60), Vector3(0.0, 0.76, 0.56)], 0.03, 7, 1), Transform3D.IDENTITY, DARK)
	p.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.015), Vector2(0.20, 0.06), Vector2(0.17, 0.045), Vector2(0.0, 0.03)], 14), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.75, 0.55)), YELLOW)
	p.add(Painted.bar([Vector3(-0.17, 0.80, 0.68), Vector3(0.0, 0.98, 0.75), Vector3(0.17, 0.80, 0.68)], 0.10, 0.03, Vector3.BACK, 0.01), Transform3D.IDENTITY, YELLOW)
	p.add(Painted.tube([Vector3(0.0, 0.80, 0.02), Vector3(0.0, 1.06, 0.16)], 0.022, 7, 1), Transform3D.IDENTITY, DARK)
	var ring := []
	for i in 17:
		var a := i * TAU / 16.0
		ring.append(Vector3(cos(a) * 0.15, 1.07, 0.17) + Vector3(0.0, sin(a) * 0.13, -sin(a) * 0.07))
	p.add(Painted.tube(ring, 0.017, 6, 1), Transform3D.IDENTITY, DARK)
	p.add(Painted.bar([Vector3(-0.15, 1.07, 0.17), Vector3(0.15, 1.07, 0.17)], 0.03, 0.02, Vector3.UP, 0.005), Transform3D.IDENTITY, DARK)
	p.add(Painted.tube([Vector3(0.12, 0.90, -0.45), Vector3(0.12, 1.30, -0.45)], 0.035, 8, 1), Transform3D.IDENTITY, DARK)
	p.add(Painted.lathe([Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.03)], 8), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.12, 1.31, -0.44)), RED)
	_all.add_child(p.shown(true))
	var body_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 0.95, 1.9)
	shape.shape = box
	shape.position = Vector3(0.0, 0.47, -0.02)
	body_.add_child(shape)
	add_child(body_)


func _wheel(p: Painted, at: Vector3, r: float, wide: float, lugs: int) -> void:
	var on := Transform3D(Basis(Vector3.BACK, PI * 0.5), at)
	p.add(Painted.lathe([Vector2(r * 0.55, -wide * 0.5), Vector2(r * 0.93, -wide * 0.5), Vector2(r, -wide * 0.3), Vector2(r, wide * 0.3), Vector2(r * 0.93, wide * 0.5), Vector2(r * 0.55, wide * 0.5)], 22), on, DARK)
	p.add(Painted.lathe([Vector2(0.0, -wide * 0.36), Vector2(r * 0.22, -wide * 0.40), Vector2(r * 0.30, -wide * 0.22), Vector2(r * 0.58, -wide * 0.36), Vector2(r * 0.58, wide * 0.36), Vector2(r * 0.30, wide * 0.22), Vector2(r * 0.22, wide * 0.40), Vector2(0.0, wide * 0.36)], 18), on, YELLOW)
	for i in lugs:
		var a := i * TAU / lugs
		p.add(Painted.block(Vector3(wide * 0.96, r * 0.10, r * 0.16), 0.012), Transform3D(Basis(Vector3.RIGHT, a), at + Vector3(0.0, cos(a) * r * 0.99, sin(a) * r * 0.99)), DARK)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	var away := Vector2(maxf(0.0, absf(at.x) - 0.55), maxf(0.0, absf(at.z) - 0.95)).length()
	return away if away < 0.9 and absf(at.y) < 1.2 else INF


func prompt() -> String:
	if busy:
		return "[E]  Töötä" if time > _walk and _honk > 8.0 else ""
	return "[E]  Kiipeä traktoriin"


func interact(_who: Node) -> void:
	if busy:
		if time > _walk + 0.6 and _honk > 0.25:
			_honk = 0.0
			Sfx.play("horn" if Sfx.has_sound("horn") else "boing", -5.0, randf_range(0.97, 1.03))
		return
	begin()
	_honk = 9.0
	var s := 1.0 if seat.position.x > 0.0 else -1.0
	_walk = clampf(seat.position.distance_to(Vector3(s * 0.95, 0.0, 0.0)) / 2.7, 0.15, 0.9)
	_up_from = Transform3D(Basis.looking_at(Vector3(-s, 0.0, 0.0), Vector3.UP), Vector3(s * 0.88, 0.0, 0.05))
	show_round(func() -> Array: return [Vector3(0.0, 0.3, 0.1), s * 42.0, 3.0, 0.95, Vector3(0.0, 0.55, 0.0)], 1.2)


func _act(delta: float) -> void:
	if time < _walk:
		walk_to(_up_from, time / _walk, delta)
		return
	var t := time - _walk
	var sit := Transform3D(Basis.IDENTITY, SEAT_AT + _all.position)
	if t < 0.6:
		var k := smoothstep(0.0, 1.0, t / 0.6)
		seat.transform = _up_from.interpolate_with(sit, k)
		seat.position.y += sin(k * PI) * 0.35
		body.want([1.1 * sin(k * PI) + 1.4 * k, 1.4 * k, 1.3 * k, 1.3 * k, 1.2, 1.2, 0.3, 0.3, 0.3, 0.3, 0.2, -0.1])
		body.up_goal = Puppet.SEAT * k
		return
	if _runs == 0.0:
		_runs = 0.01
		Sfx.play("chug", -6.0, 0.8)
	_runs += delta
	_honk += delta
	if not Game.input_blocked() and Input.is_action_just_pressed("jump"):
		let_go(global_basis * Vector3(signf(_up_from.origin.x) * 2.6, 3.2, 0.0))
		return
	seat.transform = seat.transform.interpolate_with(sit, 1.0 - exp(-20.0 * delta))
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back").x if not Game.input_blocked() else 0.0
	body.want([1.40, 1.40, 1.35, 1.35, null, null, 0.2, 0.2, 0.4, 0.4, 0.20, 0.02])
	body.up_goal = Puppet.SEAT
	for s: float in [-1.0, 1.0]:
		hold(s, Vector3(s * 0.13 * cos(stick * 0.8), 1.09 + s * 0.12 * sin(stick * 0.8) * -1.0, 0.18))
	body.head_goal = Vector3(0.05, -stick * 0.5, 0.0)
	body.laugh = _honk < 1.2
	_next -= delta
	if _next <= 0.0:
		_next = 0.30
		Sfx.play("chug", -17.0, randf_range(0.95, 1.05))
		var pipe := Vector3(0.12, 1.36, -0.45)
		Puffs._fly(world, to_global(pipe), to_global(pipe + Vector3(randf_range(-0.1, 0.1), 0.7, 0.35)), randf_range(0.05, 0.08), Mat.pair([Color("e9e1dc"), Color("bdb2b6")]), 0.9)


func _stopped() -> void:
	_runs = 0.0
	_all.transform = Transform3D.IDENTITY
	body.up_goal = 0.0
	body.laugh = false


func _process(delta: float) -> void:
	super._process(delta)
	if _runs <= 0.0:
		return
	var shake := 0.006 + 0.03 * exp(-_honk * 5.0)
	_all.position.y = shake * sin(_runs * 41.0)
	_all.rotation.z = shake * 0.5 * sin(_runs * 23.0)
