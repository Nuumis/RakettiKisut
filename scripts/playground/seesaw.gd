extends "res://scripts/playground/act.gd"
## The seesaw: a giant pencil over a trestle, with a kitten at its sharp end who has been waiting for
## somebody. She sits down at the other end, sinks to the ground, pushes off with her legs, and up and down
## it goes. A press as she touches the ground is a strong push: the higher she comes, the harder she lands,
## and then the kitten flies up from its seat and comes down on it again.

const Timber := preload("res://scripts/playground/timber.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, SIT, RIDE}

const HIGH := 0.47            # its axle (models/playground_things.py)
const ARM := 1.22
const TIP := 0.262            # so far it goes to either side, in radians
const FALL := 2.6             # how fast her weight pulls her down

var tilt := -TIP              # + : her end is up. When she is away the kitten's end is down...
var going := 0.0
var beam: Node3D
var kitten: Node3D

var _phase := WALK
var _since := 0.0
var _walk := 0.4
var _on: Vector3
var _grip: Vector3
var _push := 0.0              # how strong the next push is
var _low := 0.0               # seconds since she touched the ground
var _pressed := -9.0
var _stick := 0.0
var _hop := 0.0               # how far the kitten is above its seat
var _hopping := 0.0
var _seat_of_kitten: Node3D
var _time := 0.0


func _ready() -> void:
	carries = true
	add_to_group("interactable")
	tilt = TIP
	beam = Node3D.new()
	beam.position.y = HIGH
	add_child(beam)
	Timber.still(beam, "playground_seesaw_beam")
	_on = Timber.spot("playground_seesaw_beam", "seat")
	_grip = Timber.spot("playground_seesaw_beam", "grip")
	_seat_of_kitten = Node3D.new()
	beam.add_child(_seat_of_kitten)
	_seat_of_kitten.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, _on.y, -ARM + 0.02))
	kitten = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"seat": _seat_of_kitten, "moves": true, "work": "", "also": ["sit"], "pet": false,
			"coat": {"build": "kitten", "fur": [Color("6b5a58"), Color("47394a")], "belly": [Color("fbf6ea"), Color("d3c6cf")], "socks": [Color("fbf6ea"), Color("d3c6cf")], "bib": 0.9, "tail_tip": [Color("fbf6ea"), Color("d3c6cf")]}})
	beam.rotation.x = -tilt


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if absf(at.y) > 1.3:
		return INF
	return Vector2(at.x, at.z - clampf(at.z, -1.5, 1.5)).length() * 0.9 + 0.1


func prompt() -> String:
	return "[E]  Keinulauta" if not busy else ("[E]  Ponnista" if _phase == RIDE else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_stick = 0.0
		_push = 0.8
		_pressed = -9.0
		_next(WALK)
		var at := Vector2(seat.position.x, seat.position.z)
		_walk = clampf((absf(wrapf(at.angle() - PI * 0.5, -PI, PI)) * 1.4 + absf(at.length() - 1.6)) / 2.6, 0.3, 1.9)
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.4)
	elif _phase == RIDE:
		_pressed = _time
		if _low < 0.22:
			_spring()


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


## A strong push, pressed at the right moment.
func _spring() -> void:
	if _push > 1.2:
		return
	_push = 1.32
	going = maxf(going, 0.0) + 0.55
	Sfx.play("whoosh", -9.0, 1.2)
	Puffs.ring(player(), to_global(Vector3(0.0, 0.03, ARM - 0.2)), global_basis.y.normalized(), 5, 0.4)


func _physics_process(delta: float) -> void:
	if not busy and absf(going) < 0.001 and _hop <= 0.0 and is_equal_approx(tilt, TIP):
		return
	_time += delta
	_low += delta
	_move(delta)
	super(delta)


## `tilt` is how far up her end is.
func _move(delta: float) -> void:
	var rides := busy and _phase == RIDE
	going += (-FALL if rides else (FALL * 1.4 if not busy or _phase == WALK else 0.0)) * delta
	if busy and _phase == SIT:
		going = 0.0
		return
	tilt += going * delta
	if tilt <= -TIP and going <= 0.0:
		# Her end is on the ground: the kitten feels it, and she pushes off.
		var hard := -going
		tilt = -TIP
		_low = 0.0
		if hard > 0.35:
			_hopping = hard * 1.9
			Sfx.play("step", -12.0 + 5.0 * minf(hard, 1.6), 0.7)
			body.jolt(-0.5 * hard)
			if hard > 1.45:
				Sfx.play("meow2", -9.0, randf_range(1.25, 1.45))
		going = 0.0
		_push = 0.8
		if rides:
			going = sqrt(2.0 * FALL * 2.0 * TIP * _push)
			if _time - _pressed < 0.24:
				_spring()
	elif tilt >= TIP and going > 0.0:
		# The kitten's end is on the ground, and its spring sends her down again.
		tilt = TIP
		if going > 0.25:
			Sfx.play("step", -15.0, 1.1)
		if rides:
			body.jolt(0.6 * going)
			going = -0.35 * going
		else:
			_hopping = maxf(_hopping, going * 0.5)
			going = -0.25 * going if going > 0.3 else 0.0
	beam.rotation.x = -tilt
	if _hop > 0.0 or _hopping > 0.0:
		_hopping -= 7.0 * delta
		_hop = maxf(0.0, _hop + _hopping * delta)
		if _hop <= 0.0:
			_hopping = 0.0
	_seat_of_kitten.position.y = _on.y + _hop
	kitten.body.leaping = clampf(_hop * 5.0, 0.0, 1.0)


func _place() -> Transform3D:
	return beam.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, _on.y, ARM - 0.02))


func _act(delta: float) -> void:
	_since += delta
	match _phase:
		WALK:
			_come(delta)
		SIT:
			# She pulls it down to her and sits on it.
			var k := clampf(_since / 0.55, 0.0, 1.0)
			tilt = lerpf(TIP, -TIP * 0.55, smoothstep(0.1, 0.9, k))
			beam.rotation.x = -tilt
			_seat_of_kitten.position.y = _on.y
			seat.transform = _from.interpolate_with(_place(), smoothstep(0.25, 1.0, k))
			body.up_goal = Puppet.SEAT * smoothstep(0.4, 1.0, k)
			body.want([1.2 * k, 1.2 * k, 0.9 * k, 0.9 * k, 1.3, 1.3, 0.3, 0.3, 0.3, 0.3, 0.24, -0.15 * sin(k * PI)])
			_take_hold()
			if k >= 1.0:
				going = -0.8
				_next(RIDE)
		RIDE:
			_ride()
			_leave_if_she_wants(delta)


## Round the outside to her end; it never goes through the beam.
func _come(delta: float) -> void:
	var k := smoothstep(0.0, 1.0, clampf(time / _walk, 0.0, 1.0))
	var a := Vector2(_from.origin.x, _from.origin.z)
	var turn := a.angle() + wrapf(PI * 0.5 - a.angle(), -PI, PI) * k
	var out := maxf(lerpf(a.length(), 1.62, k), minf(1.62, lerpf(a.length(), 1.62, minf(k * 3.0, 1.0))))
	var was := seat.position
	var at := Vector2.from_angle(turn) * out
	seat.position = Vector3(at.x, _from.origin.y * (1.0 - k), at.y)
	step_along(was, Basis.IDENTITY, k, delta)
	if time >= _walk:
		_from = seat.transform
		_next(SIT)


func _take_hold() -> void:
	for side: float in [-1.0, 1.0]:
		hold(side, beam.transform * Vector3(_grip.x * side, _grip.y, _grip.z))


func _ride() -> void:
	seat.transform = _place()
	var high := inverse_lerp(-TIP, TIP, tilt)
	var push := clampf(going / 1.6, 0.0, 1.0) * (1.0 - high)
	body.up_goal = Puppet.SEAT + 0.035 * push + 0.06 * smoothstep(0.86, 1.0, high) * clampf(_push, 0.0, 1.3)
	body.want([lerpf(1.42, 1.0, high), lerpf(1.42, 0.94, high), lerpf(1.35, 0.7, high) - 0.5 * push, lerpf(1.35, 0.8, high) - 0.5 * push,
			1.2, 1.2, 0.3, 0.3, 0.3, 0.3, 0.26, 0.10 - 0.34 * push + 0.16 * high])
	body.head_goal = Vector3(0.10 * high - 0.12, 0.0, 0.05 * sin(_time * 2.0))
	body.laugh = _push > 1.0 or high > 0.7
	body.eyes_goal = 1.0 if _push > 1.0 and high > 0.75 else 0.0
	_take_hold()
	if high < 0.30:
		for side: float in [-1.0, 1.0]:
			stand_on(side, Vector3(0.13 * side, 0.0, ARM - 0.27))


func _leave_if_she_wants(delta: float) -> void:
	if Game.input_blocked():
		return
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
	_stick = _stick + delta if wish and _since > 0.5 else 0.0
	if Input.is_action_just_pressed("jump"):
		player().girl.jump()
		Sfx.play("jump", -8.0, 1.2)
		let_go(global_basis * Vector3(1.2, 3.6 + maxf(0.0, going) * 1.6, 1.6), 0.26)
	elif _stick > 0.25 and tilt < -TIP * 0.6:
		let_go(global_basis * Vector3(0.6, 1.5, 1.4), 0.26)


## Without her the kitten's end comes down with a bump, and it looks after her.
func _stopped() -> void:
	going = maxf(going, 0.0)


func _shot() -> Array:
	return [Vector3(0.0, 0.66, 0.10), 57.0, 2.35, 0.34, Vector3(0.0, 0.10, 0.0)]
