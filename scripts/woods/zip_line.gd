extends "res://scripts/playground/act.gd"
## The zip line: a rope from the lookout, over the ferns and the forest pond, to a bed of straw on the far shore. She takes hold
## of the bar, kicks off, hangs with her legs up while the wind takes her hair, and at the end she rings the bell. A jump on
## the way lets go. The bar goes back by itself. This node is the foot of the lookout tree; -Z is where the rope goes.

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const TreeHouse := preload("res://scripts/woods/tree_house.gd")
const Springy := preload("res://scripts/springy.gd")

const START := 0.95      # metres along the rope where the bar waits
const BAR := 0.66        # so far under the rope it hangs
const REACH := 0.84      # and so far under it are her feet
const SAG := 0.75
const TOP_SPEED := 8.2

var high := 5.0
var end := Vector3.UP    # where it comes down

var _a: Vector3
var _b: Vector3
var _long := 1.0
var _bar: Node3D
var _bell: Node3D
var _at := START         # where the bar is, metres along the rope
var _speed := 0.0
var _phase := 0
var _swing := 0.0        # how far she swings back (+) and forward, in radians
var _swinging := 0.0
var _side := 0.0
var _rest := 0.0
var _ring := 0.0
var _wet := 0.0
var _hum := 0.0
var _walk := 0.3


func _ready() -> void:
	add_to_group("interactable")
	carries = true
	_a = Vector3(0.0, high + 1.62, -0.40)
	var foot := to_local(world.planet.ground_point(end))
	var up := global_basis.inverse() * end
	_b = foot + up * 1.72
	_long = _a.distance_to(_b)
	_build(foot, up)
	_hang_bar()


## A place on the rope, `s` metres from the tree.
func rope(s: float) -> Vector3:
	var t := s / _long
	return _a.lerp(_b, t) - Vector3.UP * SAG * 4.0 * t * (1.0 - t)


func _up_at(place: Vector3) -> Vector3:
	return (global_basis.inverse() * (global_transform * place).normalized()).normalized()


func _build(foot: Vector3, up: Vector3) -> void:
	var paint := Painted.new()
	var way := (_b - _a).normalized()
	var line: Array[Vector3] = [Vector3(0.0, high + 1.64, 0.0)]
	for k in 13:
		line.append(rope(_long * k / 12.0))
	line.append(_b + way * 1.1)
	paint.add(Painted.tube(line, 0.022, 5, 2), Transform3D.IDENTITY, TreeHouse.ROPE)
	for k in 4:
		paint.put(Painted.lathe([Vector2(0.40, -0.03), Vector2(0.44, 0.0), Vector2(0.40, 0.03)], 12), Vector3(0.0, high + 1.55 + 0.06 * k, 0.0), TreeHouse.ROPE, Vector3(k * 2.0 - 3.0, k * 30.0, 0.0))
	# At the end three poles tied together over the straw.
	var flat := (way - up * way.dot(up)).normalized()
	var across := up.cross(flat).normalized()
	var knot := _b + way * 1.1
	for leg: Vector3 in [across * 0.95 + flat * 0.1, -across * 0.95 + flat * 0.1, flat * 1.25]:
		var base := foot + flat * 1.1 + leg - up * 0.35
		paint.add(Painted.tube([base, base.lerp(knot, 0.5) + leg * 0.04, knot + (knot - base).normalized() * 0.38], [0.075, 0.066, 0.05], 7, 2), Transform3D.IDENTITY, TreeHouse.POLE, 0.6)
	for k in 3:
		paint.put(Painted.ball(0.12, 8, 5), knot + up * (0.05 * k - 0.05), TreeHouse.ROPE, Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	var shown := paint.shown()
	shown.name = "Rope"
	add_child(shown)
	var hay := Springy.new()
	hay.world = world
	hay.size = Vector3(1.9, 0.62, 1.5)
	var bales := Props.make("haystack")
	bales.find_children("*", "StaticBody3D", true, false).map(func(it: Node) -> void: it.queue_free())
	bales.scale = Vector3(1.0, 0.55, 1.0)
	var lamp := Props.make("lantern")
	lamp.position = foot + flat * 0.4 + across * 1.7
	lamp.quaternion = Quaternion(Vector3.UP, up)
	add_child(lamp)
	hay.moving.add_child(bales)
	hay.transform = Transform3D(Basis.looking_at(-flat, up), foot + flat * 1.35)
	add_child(hay)
	_bell = Node3D.new()
	_bell.position = knot - flat * 0.10 - up * 0.10
	var brass := Painted.new()
	brass.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.05, -0.02), Vector2(0.075, -0.10), Vector2(0.125, -0.19), Vector2(0.125, -0.205), Vector2(0.0, -0.20)], 12), Transform3D.IDENTITY, [Color("f0c75e"), Color("c4953a")])
	brass.put(Painted.ball(0.03, 6, 4), Vector3(0.0, -0.23, 0.0), TreeHouse.POLE)
	_bell.add_child(brass.shown())
	add_child(_bell)
	# The bar: a block with a wheel, two ropes and a round stick worn smooth by many paws.
	_bar = Node3D.new()
	var bar := Painted.new()
	bar.put(Painted.block(Vector3(0.05, 0.16, 0.13), 0.014), Vector3(0.0, 0.0, 0.0), Pal.RED)
	bar.add(Painted.lathe([Vector2(0.0, -0.035), Vector2(0.05, -0.035), Vector2(0.036, 0.0), Vector2(0.05, 0.035), Vector2(0.0, 0.035)], 10), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.035, 0.0)), [Color("ecbd52"), Color("b27f2f")])
	for s: float in [-1.0, 1.0]:
		bar.add(Painted.tube([Vector3(0.0, -0.07, 0.0), Vector3(s * 0.21, -BAR, 0.0)], 0.013, 5, 1), Transform3D.IDENTITY, TreeHouse.ROPE)
		bar.put(Painted.ball(0.034, 6, 4), Vector3(s * 0.21, -BAR, 0.0), TreeHouse.ROPE)
	bar.add(Painted.bar([Vector3(-0.27, -BAR, 0.0), Vector3(0.27, -BAR, 0.0)], 0.046, 0.046, Vector3.UP, 0.014), Transform3D.IDENTITY, TreeHouse.WOOD[2], 0.5)
	_bar.add_child(bar.shown())
	add_child(_bar)


## The bar on the rope, swinging with her.
func _hang_bar() -> void:
	var at := rope(_at)
	var ahead := rope(_at + 0.1) - rope(_at - 0.1)
	var up := _up_at(at)
	ahead = (ahead - up * ahead.dot(up)).normalized()
	_bar.transform = Transform3D(Basis.looking_at(ahead, up) * Basis(Vector3.RIGHT, _swing) * Basis(Vector3.BACK, _side), at)


func _stand() -> Vector3:
	return Vector3(0.0, high, -TreeHouse.LOOKOUT + 0.40)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := to_local(from).distance_to(_stand())
	return away if away < 1.0 and _at < START + 0.3 else INF


func prompt() -> String:
	return "" if busy else "[E]  Liu'u köydellä"


func interact(_who: Node) -> void:
	if busy:
		if _phase == 2:
			_drop()
		return
	begin()
	_phase = 0
	_speed = 0.0
	_swing = 0.0
	_swinging = 0.0
	_wet = 0.0
	_walk = walk_time(_stand())
	Sfx.play("blip", -12.0)


func _act(delta: float) -> void:
	var rig: Node3D = player().rig
	# (a little aside, or the rope would run through the eye of the camera)
	var ahead := (global_basis * (_b - _a).normalized()).rotated(global_basis.y, 0.24)
	match _phase:
		0:
			walk_to(Transform3D(Basis.IDENTITY, _stand()), time / _walk, delta)
			rig.swing_behind(ahead, delta, 4.0)
			if time >= _walk:
				_phase = 1
				time = 0.0
				Sfx.play("creak", -12.0, 1.2)
		1:  # takes hold, sinks down, leans back ... and off
			var k := clampf(time / 0.55, 0.0, 1.0)
			seat.transform = Transform3D(Basis.IDENTITY, _stand() + Vector3(0.0, 0.0, 0.10 * smoothstep(0.3, 1.0, k)))
			body.want([0.35 * k, 0.35 * k, 0.7 * k, 0.7 * k, 2.5, 2.5, 0.2, 0.2, 0.25, 0.25, 0.05, 0.12 * k])
			body.up_goal = -0.07 * k
			for side: float in [-1.0, 1.0]:
				hold(side, _bar.transform * Vector3(side * 0.13, -BAR, 0.0))
			rig.swing_behind(ahead, delta, 4.0)
			if time >= 0.62:
				_phase = 2
				time = 0.0
				_speed = 2.4
				_swinging = 1.6
				Sfx.play("whoosh", -9.0, 1.1)
		2:
			_fly(delta)
			if busy:
				rig.swing_behind(ahead, delta, 1.6)


func _fly(delta: float) -> void:
	var left := _long - _at
	var push := 4.2 - _speed * 4.2 / TOP_SPEED
	if left < 3.2:
		push = -(_speed - 2.6) * 3.4
	_speed += push * delta
	_at += _speed * delta
	# She hangs like a pendulum: her feet stay behind when the bar goes, and fly up when it slows down.
	_swinging += (-(push / 1.1 + 9.0 * sin(_swing)) * 0.9 - _swinging * 1.5) * delta
	_swing = clampf(_swing + _swinging * delta, -0.7, 0.7)
	_side = 0.10 * sin(time * 2.3) * minf(time, 1.0)
	if time > 0.75 and time - delta <= 0.75:
		Sfx.play("wee", -5.0)
	_hum -= delta * _speed
	if _hum <= 0.0:
		_hum = 5.0
		Sfx.play("whoosh", -19.0, 0.8 + _speed * 0.05 + randf() * 0.06)
	_hang_bar()
	var place: Transform3D = _bar.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -BAR - REACH, 0.0))
	seat.transform = place
	var up_legs := smoothstep(0.2, 0.9, time) * smoothstep(0.6, 3.0, left)
	var kick := sin(time * 5.2) * 0.16 * up_legs
	body.up_goal = 0.0
	body.want([lerpf(-0.12, 1.18, up_legs) + kick, lerpf(-0.12, 1.05, up_legs) - kick, lerpf(0.35, 0.28, up_legs), lerpf(0.35, 0.42, up_legs), 2.9, 2.9, 0.15, 0.15, 0.1, 0.1, 0.12, 0.05])
	body.head_goal = Vector3(0.05, sin(time * 1.7) * 0.22, 0.0)
	body.laugh = time > 0.5
	for side: float in [-1.0, 1.0]:
		hold(side, place * Vector3(side * 0.13, REACH, 0.0))
	_spray(delta)
	if left < 0.05:
		_ring = 1.0
		Sfx.play("bell", -8.0, 1.25)
		_drop(true)
	elif not Game.input_blocked() and Input.is_action_just_pressed("jump"):
		_drop()


## Over the water her toes nearly touch it.
func _spray(delta: float) -> void:
	var feet := seat.global_transform * Vector3(0.0, 0.05, -0.2)
	var dir := feet.normalized()
	if world.planet.water_depth(dir) <= 0.05 or feet.length() - world.planet.water_level > 1.3:
		return
	_wet -= delta * _speed
	if _wet <= 0.0:
		_wet = 1.1
		Puffs.ring(self, dir * (world.planet.water_level + 0.04), dir, 5, 0.45)
		Sfx.play("plop", -17.0, randf_range(1.2, 1.5))


func _drop(at_end := false) -> void:
	var up := seat.global_position.normalized()
	var ahead := global_basis * (rope(_at + 0.05) - rope(_at - 0.05)).normalized()
	ahead = (ahead - up * ahead.dot(up)).normalized()
	_rest = 1.6
	let_go(ahead * (_speed * 0.95 if not at_end else 3.4) + up * (2.0 if not at_end else 3.6))
	if at_end:
		player().girl.celebrate()
	else:
		Sfx.play("jump", -4.0, 1.15)


func _stopped() -> void:
	_rest = maxf(_rest, 1.0)


func _process(delta: float) -> void:
	if _ring > 0.0:
		_ring = maxf(0.0, _ring - delta * 0.5)
		_bell.rotation.x = sin(_ring * 40.0) * 0.6 * _ring * _ring
	if busy:
		player().girl.visible = player().rig.reach() > 0.45
	if busy or _at <= START:
		return
	# The bar goes home by itself, first gently, then rattling along.
	_swinging += (-9.0 * sin(_swing) - _swinging * 1.8) * delta
	_swing += _swinging * delta
	_side *= 1.0 - minf(delta * 2.0, 1.0)
	_rest -= delta
	if _rest < 0.0:
		_at = maxf(START, _at - minf(-_rest * 3.0, 5.5) * delta)
		if _at <= START:
			_swinging = 1.4
	_hang_bar()
