extends "res://scripts/playground/act.gd"
## The climbing dome, half a planet of sticks and brass balls. She climbs up over it hand over hand and stands on
## the top by the mast. Every press is a pull at the rope: three of them, and the flag is up. From there she jumps.

const Cloth := preload("res://scripts/cloth.gd")
const Timber := preload("res://scripts/playground/timber.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, CLIMB, TOP, DOWN}

const PLATE := 1.54           # how high the plate on its top is
const LONG := 3.1             # seconds up
## Her hips on the way up: [when, how far from the middle, how high, how far she is bent forward].
const HIPS := [[0.0, 1.80, 0.29, 0.0], [0.16, 1.66, 0.43, 0.10], [0.40, 1.44, 0.93, 0.30], [0.64, 1.02, 1.32, 0.90], [0.85, 0.50, 1.73, 0.70], [1.0, 0.16, 1.83, 0.0]]

var raised := 0.0             # how high the flag is, 0 to 1

var _phase := WALK
var _since := 0.0
var _walk := 0.4
var _part := 0.0
var _hurry := 0.0
var _side_angle := 0.0        # where she goes up, in degrees: 0 is the front
var _out: Vector3
var _side: Vector3
var _goal := 0.0
var _pull := 0.0
var _turned := 0.0
var _stick := 0.0
var _steps_heard := 0
var _flag: Node3D
var _land: Transform3D


func _ready() -> void:
	add_to_group("interactable")
	_flag = Cloth.flag("long")
	add_child(_flag)
	_hang_flag()


func _hang_flag() -> void:
	_flag.position = Vector3(0.0, PLATE + lerpf(0.20, 0.98, raised), 0.0)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return maxf(0.0, Vector2(at.x, at.z).length() - 1.25) if absf(at.y) < 1.3 else INF


func prompt() -> String:
	if not busy:
		return "[E]  Kiipeä huipulle"
	return "" if _phase != TOP else ("[E]  Nosta lippu" if _goal < 0.99 else "[E]  Laske lippu")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_stick = 0.0
		_part = 0.0
		_hurry = 0.0
		_pull = 0.0
		_turned = 0.0
		_steps_heard = 0
		var here := rad_to_deg(atan2(seat.position.x, -seat.position.z))
		_side_angle = clampf(roundf(here / 45.0) * 45.0, -90.0, 90.0)
		var a := deg_to_rad(_side_angle)
		_out = Vector3(sin(a), 0.0, -cos(a))
		_side = (-_out).cross(Vector3.UP)
		_walk = clampf((absf(deg_to_rad(wrapf(_side_angle - here, -180.0, 180.0))) * 1.9 + absf(Vector2(seat.position.x, seat.position.z).length() - 1.8)) / 2.8, 0.25, 1.8)
		_next(WALK)
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.2)
	elif _phase == CLIMB:
		_hurry = 1.0
	elif _phase == TOP and _pull <= 0.25:
		if _goal > 0.99:
			_goal = 0.0
			Sfx.play("whoosh", -11.0, 0.8)
		else:
			_goal = minf(1.0, _goal + 0.3334)
			_pull = 1.0
			Sfx.play("creak", -13.0, 1.2 + 0.25 * _goal)
		_since = 0.0


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


func _physics_process(delta: float) -> void:
	if raised != _goal:
		raised = move_toward(raised, _goal, delta * (0.9 if _goal > raised else 1.7))
		_hang_flag()
		if raised >= 1.0:
			Sfx.play("wee", -9.0, 1.1)
			Puffs.stars(player(), to_global(Vector3(0.0, PLATE + 1.15, 0.0)), global_basis.y.normalized())
	super(delta)


func _act(delta: float) -> void:
	_since += delta
	_hurry = maxf(0.0, _hurry - delta)
	match _phase:
		WALK:
			walk_round(_out * 1.8, Basis.looking_at(-_out, Vector3.UP), 1.95, time / _walk, delta)
			if time >= _walk:
				_next(CLIMB)
		CLIMB:
			# Every pull is a push of its own.
			_part += delta / LONG * (1.0 + 0.35 * sin(_part * TAU * 4.0 - 0.8)) * (1.0 + 0.7 * smoothstep(0.0, 1.0, _hurry))
			_climb(minf(_part, 1.0))
			var step := int(_part * 9.0)
			if step != _steps_heard:
				_steps_heard = step
				Sfx.play("step", -15.0, 1.2 + 0.1 * (step % 3))
			if _part >= 1.0:
				_next(TOP)
		TOP:
			_stand(delta)
			if not Game.input_blocked():
				var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
				_stick = _stick + delta if wish and _since > 0.3 else 0.0
				if Input.is_action_just_pressed("jump") or _stick > 0.25:
					jump_off()
		DOWN:
			_fall()


## Off she jumps, where the stick points; but never over the fence: the front of the dome looks to the middle of the place.
func jump_off() -> void:
	var turn := 0.0
	var wish := Vector2.ZERO if Game.input_blocked() else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if wish.length() > 0.5:
		var eye := get_viewport().get_camera_3d().global_basis
		var way := global_basis.inverse() * (eye.x * wish.x + eye.z * wish.y)
		turn = clampf(atan2(way.x, -way.z), -1.6, 1.6)
	var ahead := Vector3(sin(turn), 0.0, -cos(turn))
	_from = seat.transform
	_land = Transform3D(Basis.looking_at(ahead, Vector3.UP), ahead * 2.7 - Vector3(0.0, 2.7 * 2.7 / 120.0, 0.0))
	player().girl.jump()
	Sfx.play("jump", -6.0, 1.15)
	stop_showing(1.0)
	_next(DOWN)


## In a high arc, arms and legs apart, over the bars and down on both feet.
func _fall() -> void:
	const AIR := 0.68
	const DROP := 16.0
	var t := minf(_since, AIR)
	var k := t / AIR
	var rise := (_land.origin.y - _from.origin.y + 0.5 * DROP * AIR * AIR) / AIR
	seat.transform = Transform3D(_from.basis.slerp(_land.basis, smoothstep(0.0, 0.45, k)), _from.origin.lerp(_land.origin, k))
	seat.position.y = _from.origin.y + rise * t - 0.5 * DROP * t * t
	var spread := sin(minf(k * 1.25, 1.0) * PI)
	body.up_goal = 0.0
	body.want([0.25 + 0.55 * spread, 0.25 - 0.45 * spread, 0.25 + 0.7 * spread, 0.25 + 0.5 * spread, 0.6 + 0.9 * spread, 0.6 + 0.5 * spread,
			0.5 + 1.2 * spread, 0.5 + 1.2 * spread, 0.2, 0.2, 0.14, 0.12 * spread - 0.1])
	body.head_goal = Vector3(-0.15 * k, 0.0, 0.0)
	body.laugh = true
	if _since >= AIR:
		Sfx.play("step", -6.0, 0.85)
		Puffs.ring(player(), to_global(_land.origin + Vector3(0.0, 0.04, 0.0)), global_basis.y.normalized(), 6, 0.45)
		player().girl.land(0.7)
		let_go(Vector3.ZERO, 0.3)


## A place seen from the side she climbs: how far from the middle, how high, how far to her right.
func _spot(far: float, high: float, right := 0.0) -> Vector3:
	return _out * far + Vector3(0.0, high, 0.0) + _side * right


func _climb(t: float) -> void:
	var i := 0
	while i < HIPS.size() - 2 and t > HIPS[i + 1][0]:
		i += 1
	var a: Array = HIPS[i]
	var b: Array = HIPS[i + 1]
	var before: Array = HIPS[maxi(i - 1, 0)]
	var after: Array = HIPS[mini(i + 2, HIPS.size() - 1)]
	var k := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var at := PackedFloat32Array()
	for n in range(1, 4):
		at.append(cubic_interpolate(a[n], b[n], before[n], after[n], k))
	var sway := sin(t * TAU * 2.6)
	var turned := Basis.looking_at(-_out, Vector3.UP) * Basis(Vector3.BACK, sway * 0.09 * sin(t * PI)) * Basis(Vector3.RIGHT, -at[2])
	seat.transform = Transform3D(turned, _spot(at[0], at[1], 0.03 * sway * sin(t * PI)) - turned * Vector3(0.0, 0.29, 0.0))
	body.up_goal = 0.0
	body.want([0.7, 0.7, 1.0, 1.0, 1.9, 1.9, 0.25, 0.25, 0.5, 0.5, 0.12, -0.08])
	body.head_goal = Vector3(0.25 + 0.45 * at[2], -sway * 0.12, 0.0)
	body.laugh = t > 0.85
	# The bars and balls she takes hold of (models/playground_things.py, dome()).
	for side: float in [-1.0, 1.0]:
		var late := 0.0 if side < 0.0 else 0.06
		var lift := _out * 0.06 + Vector3(0.0, 0.05, 0.0)
		if t > 0.03:
			hold(side, track(t, _spot(1.375, 0.70, 0.11 * side), [[0.20 + late, 0.32 + late, _spot(1.10, 1.225, 0.045 * side)],
					[0.46 + late, 0.58 + late, _spot(0.54, 1.485, 0.09 * side)], [0.72 + late, 0.84 + late, _spot(0.035, PLATE + 0.36 + 0.10 * side, 0.02 * side)]], lift))
		stand_on(side, track(t, _spot(1.80, -0.025, 0.07 * side), [[0.03 + late, 0.15 + late, _spot(1.60, 0.185, 0.13 * side)],
				[0.27 + late, 0.40 + late, _spot(1.375, 0.715, 0.08 * side)], [0.52 + late, 0.64 + late, _spot(1.20, 1.13, 0.11 * side)],
				[0.70 + late, 0.82 + late, _spot(0.54, 1.485, 0.07 * side)], [0.86 + late, 0.94 + late, _spot(0.16, PLATE, 0.07 * side)]], lift))


## At the mast: she pulls at the rope, and when she does not she turns round and looks out over the place.
func _stand(delta: float) -> void:
	_pull = maxf(0.0, _pull - delta * 2.1)
	var up := raised >= 0.99
	_turned = lerpf(_turned, 1.0 if _pull <= 0.0 and (_since > 1.1 or (up and _goal > 0.99)) else 0.0, 1.0 - exp(-7.0 * delta))
	var shot: Array = _shot()
	var toward := wrapf(deg_to_rad(_side_angle + 180.0 - float(shot[1])), -PI, PI)
	var work := sin(_pull * PI)
	seat.transform = Transform3D(Basis.looking_at(-_out, Vector3.UP) * Basis(Vector3.UP, toward * _turned), _spot(0.16, PLATE))
	body.up_goal = -0.09 * work
	var wave := sin(time * 9.0) * 0.30 if up else 0.0
	var joy := _turned * (1.0 if up else 0.25)
	body.want([0.05 + 0.25 * work, 0.05 + 0.25 * work, 0.1 + 0.5 * work, 0.1 + 0.5 * work, 0.5, 0.4, lerpf(0.35, 2.35, joy) + wave * joy, 0.35, 0.25, 0.4, 0.12, 0.05 + 0.16 * work])
	body.head_goal = Vector3(lerpf(0.30, 0.05, _turned), 0.0, 0.08 * sin(time * 2.0) * _turned)
	body.laugh = up or work > 0.2
	if _turned < 0.5:
		# Hand over hand along the rope.
		for side: float in [-1.0, 1.0]:
			var high := lerpf(0.40, 0.70, _pull if side > 0.0 else 1.0 - _pull) if _pull > 0.0 else 0.46 + 0.07 * side
			hold(side, _spot(0.035, PLATE + high, 0.015 * side))


func _shot() -> Array:
	var high := clampf(smoothstep(0.1, 1.0, _part), 0.0, 1.0) if _phase != WALK else 0.0
	var angle := _side_angle * 0.5 + (56.0 if _side_angle <= 0.0 else -56.0)
	return [Vector3(0.0, 0.80 + 1.15 * high, 0.0) + _out * lerpf(0.6, 0.0, high), angle, 2.7, 0.42, Vector3(0.0, 0.05, 0.0)]
