extends "res://scripts/playground/act.gd"
## A ladder up to a deck high in a tree: she climbs it with hands and feet, rung by rung, and down again. Another press on
## the way and she hurries. (The movement is the one of the rocket on the playground: playground/ladder.gd.)
##
##     ladder.low = ...; ladder.top = ...      its foot and where it leans on the edge of the deck, in the parent's metres
##     ladder.deck = ...                       where she stands when she is up

const RUNG := 0.235
const LAST := 0.72       # she swings herself in, which takes her this long
const GAP := 0.14
const PACE := 1.7
const REST := 0.62

var low := Vector3.ZERO
var top := Vector3.UP
var deck := Vector3.ZERO
var up_word := "Kiipeä puumajaan"

var _up: Vector3
var _out: Vector3
var _side: Vector3
var _long := 0.0         # so far up along it she climbs from rung to rung
var _rungs := 0
var _going := 1.0
var _climbed := 0.0
var _phase := 0
var _hurry := 0.0
var _walk := 0.3
var _stepped := 0


func _ready() -> void:
	add_to_group("interactable")
	_up = (top - low).normalized()
	_rungs = floori(low.distance_to(top) / RUNG)
	_long = (_rungs - 3) * RUNG
	var away := low - deck
	_out = (away - _up * away.dot(_up)).normalized()
	_side = (-_out).cross(_up).normalized()


func rung(k: float) -> Vector3:
	return low + _up * RUNG * k


func foot() -> Vector3:
	return low + _flat(_out) * 0.42


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if at.y > deck.y - 0.5:
		var away := at.distance_to(deck)
		return away if away < 0.75 else INF
	var near := at.distance_to(foot())
	return near if near < 1.6 and at.y < low.y + 1.0 else INF


func prompt() -> String:
	if busy:
		return ""
	return "[E]  Kiipeä alas" if to_local(player().global_position).y > deck.y - 0.5 else "[E]  " + up_word


func interact(_who: Node) -> void:
	if busy:
		_hurry = 1.0
		return
	_going = -1.0 if to_local(player().global_position).y > deck.y - 0.5 else 1.0
	begin()
	_phase = 0
	_hurry = 0.0
	_climbed = 0.0 if _going > 0.0 else _long + 1.0
	_walk = walk_time(foot() if _going > 0.0 else deck)
	Sfx.play("blip", -12.0)
	show_round(_shot, 1.0)


func _act(delta: float) -> void:
	_hurry = maxf(0.0, _hurry - delta * 1.1)
	if _phase == 0:
		walk_to(Transform3D(Basis.looking_at(-_flat(_out), Vector3.UP), foot() if _going > 0.0 else deck), time / _walk, delta)
		if time >= _walk:
			_phase = 1
			_stepped = 0
		return
	var round_ := _climbed / (RUNG * 2.0)
	var pace := PACE * (1.0 + 0.32 * sin(round_ * TAU * 2.0 - 0.6)) * (1.0 + 0.9 * smoothstep(0.0, 1.0, _hurry))
	if _climbed > _long:
		pace = (1.0 + 0.4 * _hurry) / LAST
	elif _going < 0.0:
		pace *= 1.3
	_climbed += pace * _going * delta
	if _going > 0.0 and _climbed >= _long + 1.0:
		player().girl.land(0.45)
		let_go(global_basis * _flat(_out) * -0.9)
		return
	if _going < 0.0 and _climbed <= 0.55:
		player().girl.jump()
		let_go(global_basis * (_flat(_out) * 1.7 + Vector3(0.0, 1.9, 0.0)))
		return
	var step := floori(round_ * 2.0)
	if step != _stepped and _climbed < _long:
		_stepped = step
		Sfx.play("step", -15.0, 1.25 + 0.12 * (step % 3))
	if _climbed <= _long:
		_hang(_climbed)
	else:
		_swing_in(_climbed - _long)


func _hang(c: float) -> void:
	var beat := c / (RUNG * 2.0)
	var sway := sin(beat * TAU)
	var on := smoothstep(0.0, 0.35, c)
	seat.transform = Transform3D(Basis.looking_at(-_out, _up) * Basis(Vector3.BACK, sway * 0.11) * Basis(Vector3.UP, -sway * 0.14),
			low + _up * c + _out * lerpf(0.36, GAP, on) + _side * sway * 0.03)
	body.want([0.9, 0.9, 1.3, 1.3, 2.4, 2.4, 0.25, 0.25, 0.6, 0.6, 0.1, -0.13])
	body.up_goal = 0.0
	body.turn_goal = Vector3.ZERO
	body.head_goal = Vector3(0.42, -sway * 0.12, 0.0) if _going > 0.0 else Vector3(-0.35, 0.35, 0.0)
	body.laugh = false
	for side: float in [-1.0, 1.0]:
		var hand := _hand(beat, side)
		var foot_ := _limb(beat, 0.23 if side > 0.0 else 0.73, 1 if side > 0.0 else 0)
		hold(side, rung(minf(hand.x, _rungs)) + _side * side * 0.135 + _out * (0.018 + 0.075 * hand.y) + _up * 0.012)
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


## Up the last bit by its long posts, and in over the edge. `t` goes from 0 to 1.
func _swing_in(t: float) -> void:
	var in_ := -_flat(_out)
	var from := low + _up * _long + _out * GAP
	var edge := Vector3(top.x, deck.y, top.z)
	var at := from.bezier_interpolate(from + _up * 0.72, edge + Vector3.UP * 0.22 + in_ * 0.1, deck, t)
	seat.transform = Transform3D(Basis.looking_at(in_, _up.slerp(Vector3.UP, smoothstep(0.1, 0.75, t))), at)
	body.want([0.35, 0.35, 0.6, 0.6, 1.2, 1.2, 0.3, 0.3, 0.6, 0.6, 0.05, -0.28 * sin(clampf(t * 1.2, 0.0, 1.0) * PI)])
	body.head_goal = Vector3(0.25 * (1.0 - t), 0.0, 0.0)
	var beat := _long / (RUNG * 2.0)
	for side: float in [-1.0, 1.0]:
		var hand := _hand(beat, side)
		var first := rung(minf(hand.x, _rungs)) + _side * side * 0.135 + _out * 0.018
		var grip := top + _up * 0.62 + _side * side * 0.23
		var late := 0.0 if side < 0.0 else 0.14
		if t < 0.84:
			hold(side, track(t, first, [[0.05 + late, 0.32 + late, grip]], _out * 0.05))
		var foot_ := _limb(beat, 0.23 if side > 0.0 else 0.73, 1 if side > 0.0 else 0)
		var start := rung(foot_.x) + _side * side * 0.075 + _out * 0.05 + _up * 0.024
		var last := rung(_rungs - (0 if side < 0.0 else 1)) + _side * side * 0.075 + _out * 0.05 + _up * 0.024
		var on := edge + in_ * (0.16 if side > 0.0 else 0.34) + _side * side * 0.075
		var wait := 0.0 if side < 0.0 else 0.16
		if t < 0.93:
			stand_on(side, track(t, start, [[0.02 + wait, 0.2 + wait, last], [0.46 + wait, 0.72 + wait, on]], _out * 0.04 + _up * 0.07))


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z).normalized()


## From beside her and a little from below, and from further off the higher she is: one sees how high it is.
func _shot() -> Array:
	var part := clampf((seat.position.y - low.y) / (deck.y - low.y), 0.0, 1.0)
	var turn := rad_to_deg(atan2(_out.x, -_out.z)) - 58.0
	return [seat.position, turn, lerpf(3.3, 4.2, part), 0.6 - part * 0.5, Vector3(0.0, 0.62, 0.0)]
