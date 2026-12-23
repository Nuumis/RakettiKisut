extends "res://scripts/playground/act.gd"
## The ladder of the rocket: she climbs it with hands and feet, rung by rung, up to the
## platform, and down again. Another press on the way and she hurries.

const Timber := preload("res://scripts/playground/timber.gd")

const RUNG := 0.235
const RUNGS := 15
const TOP := 2.8          # so far up along it she climbs from rung to rung; then she swings herself in
const LAST := 0.72        # ...which takes her this long
const GAP := 0.14        # between her and the rungs
const PACE := 1.5        # metres per second
## Every hand and foot rests for this part of its round, then goes up two rungs.
const REST := 0.62

var _low: Vector3         # its foot, in the middle
var _up: Vector3          # the way up along it
var _out: Vector3         # away from the rocket, at right angles to it
var _side: Vector3        # to her right while she climbs
var _going := 1.0         # 1 up, -1 down
var _climbed := 0.0       # metres along it; beyond TOP she is on her way in over the edge
var _phase := 0
var _hurry := 0.0
var _walk := 0.3
var _stepped := 0


func _ready() -> void:
	add_to_group("interactable")
	_low = Timber.spot("playground_rocket", "rung00")
	_up = Timber.spot("playground_rocket", "ladder_up").normalized()
	_out = (_low - _up * _low.dot(_up)).normalized()
	_side = (-_out).cross(_up).normalized()


func rung(k: float) -> Vector3:
	return _low + _up * RUNG * k


## Where she stands before she climbs, and where she comes out on the platform.
func foot() -> Vector3:
	return _low + _flat(_out) * 0.42


func head() -> Vector3:
	var in_ := -_flat(_out)
	return Vector3(0.0, 3.6, 0.0) - in_ * 1.12


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if at.y > 3.2:
		var away := at.distance_to(head())
		return away if away < 0.75 else INF
	var near := at.distance_to(foot())
	return near if near < 1.5 and at.y < 0.9 else INF


func prompt() -> String:
	if busy:
		return ""
	return "[E]  Kiipeä alas" if to_local(player().global_position).y > 3.2 else "[E]  Kiipeä rakettiin"


func interact(_who: Node) -> void:
	if busy:
		_hurry = 1.0
		return
	_going = -1.0 if to_local(player().global_position).y > 3.2 else 1.0
	begin()
	_phase = 0
	_hurry = 0.0
	_climbed = 0.0 if _going > 0.0 else TOP + 1.0
	_walk = walk_time(foot() if _going > 0.0 else head())
	Sfx.play("blip", -12.0)
	show_round(_shot, 1.0)


func _act(delta: float) -> void:
	_hurry = maxf(0.0, _hurry - delta * 1.1)
	if _phase == 0:
		var to := foot() if _going > 0.0 else head()
		walk_to(Transform3D(Basis.looking_at(-_flat(_out), Vector3.UP), to), time / _walk, delta)
		if time >= _walk:
			_phase = 1
			_stepped = 0
		return
	# Each pull is a push of its own: she goes up in soft jerks.
	var round_ := _climbed / (RUNG * 2.0)
	var pace := PACE * (1.0 + 0.32 * sin(round_ * TAU * 2.0 - 0.6)) * (1.0 + 0.75 * smoothstep(0.0, 1.0, _hurry))
	if _climbed > TOP:
		pace = (1.0 + 0.4 * _hurry) / LAST
	elif _going < 0.0:
		pace *= 1.15
	_climbed += pace * _going * delta
	if _going > 0.0 and _climbed >= TOP + 1.0:
		player().girl.land(0.45)
		let_go(global_basis * _flat(_out) * -0.9)
		return
	if _going < 0.0 and _climbed <= 0.55:
		# The last bit she jumps.
		player().girl.jump()
		let_go(global_basis * (_flat(_out) * 1.7 + Vector3(0.0, 1.9, 0.0)))
		return
	var step := floori(round_ * 2.0)
	if step != _stepped and _climbed < TOP:
		_stepped = step
		Sfx.play("step", -15.0, 1.25 + 0.12 * (step % 3))
	if _climbed <= TOP:
		_hang(_climbed)
	else:
		_swing_in(_climbed - TOP)


## On the rungs, `c` metres up along the ladder.
func _hang(c: float) -> void:
	var beat := c / (RUNG * 2.0)
	# She sways a little from side to side as she reaches.
	var sway := sin(beat * TAU)
	var on := smoothstep(0.0, 0.35, c)
	seat.transform = Transform3D(Basis.looking_at(-_out, _up) * Basis(Vector3.BACK, sway * 0.11) * Basis(Vector3.UP, -sway * 0.14),
			_low + _up * c + _out * lerpf(0.36, GAP, on) + _side * sway * 0.03)
	body.want([0.9, 0.9, 1.3, 1.3, 2.4, 2.4, 0.25, 0.25, 0.6, 0.6, 0.1, -0.13])
	body.up_goal = 0.0
	body.turn_goal = Vector3.ZERO
	body.head_goal = Vector3(0.42, -sway * 0.12, 0.0) if _going > 0.0 else Vector3(-0.35, 0.35, 0.0)
	body.laugh = false
	for side: float in [-1.0, 1.0]:
		var hand := _hand(beat, side)
		var foot_ := _limb(beat, 0.23 if side > 0.0 else 0.73, 1 if side > 0.0 else 0)
		hold(side, rung(minf(hand.x, RUNGS)) + _side * side * 0.135 + _out * (0.018 + 0.075 * hand.y) + _up * 0.012)
		if foot_.x > 0.2 or c > 0.2:
			stand_on(side, rung(foot_.x) + _side * side * 0.075 + _out * (0.05 + 0.06 * foot_.y) + _up * 0.024)


func _hand(beat: float, side: float) -> Vector2:
	return _limb(beat, 0.13 if side < 0.0 else 0.63, 3 if side < 0.0 else 2)


## Which rung a hand or foot holds, and how far off it is lifted on its way to the next.
func _limb(beat: float, late: float, first: int) -> Vector2:
	var at := beat + late
	var n := floorf(at)
	var f := at - n
	if f < REST:
		return Vector2(2.0 * n + first, 0.0)
	var k := (f - REST) / (1.0 - REST)
	return Vector2(2.0 * n + first + 2.0 * smoothstep(0.0, 1.0, k), sin(k * PI))


## Up the last bit by the handles, and in over the edge. `t` goes from 0 to 1.
func _swing_in(t: float) -> void:
	var in_ := -_flat(_out)
	var from := _low + _up * TOP + _out * GAP
	var to := head()
	var a := from + _up * 0.72
	var b := Vector3(0.0, 3.8, 0.0) - in_ * 1.74
	var at := from.bezier_interpolate(a, b, to, t)
	var upright := smoothstep(0.1, 0.75, t)
	seat.transform = Transform3D(Basis.looking_at(in_, _up.slerp(Vector3.UP, upright)), at)
	body.want([0.35, 0.35, 0.6, 0.6, 1.2, 1.2, 0.3, 0.3, 0.6, 0.6, 0.05, -0.28 * sin(clampf(t * 1.2, 0.0, 1.0) * PI)])
	body.head_goal = Vector3(0.25 * (1.0 - t), 0.0, 0.0)
	var beat := TOP / (RUNG * 2.0)
	for side: float in [-1.0, 1.0]:
		var hand := _hand(beat, side)
		var first := rung(minf(hand.x, RUNGS)) + _side * side * 0.135 + _out * 0.018
		var rail := Vector3(0.0, 4.02, 0.0) - in_ * 1.83 + _side * side * 0.215
		var grip := Vector3(0.0, 4.35, 0.0) - in_ * 1.62 + _side * side * 0.235
		var late := 0.0 if side < 0.0 else 0.14
		if t < 0.84:
			hold(side, track(t, first, [[0.0 + late, 0.16 + late, rail], [0.34 + late, 0.52 + late, grip]], _out * 0.05))
		var foot_ := _limb(beat, 0.23 if side > 0.0 else 0.73, 1 if side > 0.0 else 0)
		var start := rung(foot_.x) + _side * side * 0.075 + _out * 0.05 + _up * 0.024
		var top := rung(RUNGS - (0 if side < 0.0 else 1)) + _side * side * 0.075 + _out * 0.05 + _up * 0.024
		var edge := Vector3(0.0, 3.6, 0.0) - in_ * (1.46 if side > 0.0 else 1.2) + _side * side * 0.075
		var wait := 0.0 if side < 0.0 else 0.16
		if t < 0.93:
			stand_on(side, track(t, start, [[0.02 + wait, 0.2 + wait, top], [0.46 + wait, 0.72 + wait, edge]], _out * 0.04 + _up * 0.07))


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z).normalized()


## From beside her, and a little from below: one sees how high it is. [show_round() in act.gd]
func _shot() -> Array:
	var high := clampf(seat.position.y, 0.0, 3.6)
	return [Vector3(seat.position.x, high, seat.position.z), -84.0, lerpf(3.4, 3.7, high / 3.6), 0.5 - high * 0.06, Vector3(0.0, 0.62, 0.0)]
