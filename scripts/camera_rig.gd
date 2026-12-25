extends Node3D
## The camera. It circles around the girl and always keeps "up" pointing away
## from the planet, so the view stays level wherever she walks.

const Planet := preload("res://scripts/planet.gd")

const MIN_PITCH := deg_to_rad(-65.0)
const MAX_PITCH := deg_to_rad(20.0)
const AIM_PITCH := deg_to_rad(70.0)
const WATER_PITCH := deg_to_rad(2.0)
const FLYING_PITCH := deg_to_rad(-32.0)
## How far to the side the camera moves while she holds the blaster, in metres.
const SHOULDER := 0.85
const MIN_DISTANCE := 2.4
const MAX_DISTANCE := 9.0
## The same, for looking at the rocket from outside while she flies it.
const MIN_ROCKET_DISTANCE := 8.0
const MAX_ROCKET_DISTANCE := 24.0
const FOV := 62.0
## While she takes aim (aiming.gd): how wide the view is, how high her eye is above
## her feet, and how much more slowly the view turns, also over something to shoot at.
const AIM_FOV := 44.0
const EYE := 0.86
const AIM_LOOK := 0.5
const STICKY := 0.6
## The camera turns by itself at most this far so that what she pointed at stays
## in the middle when it comes to her eye, or goes back.
const AIM_TURN := deg_to_rad(24.0)

var target: Node3D
var camera: Camera3D
## How far the camera is tipped: negative looks down at her from above.
var pitch := deg_to_rad(-14.0)
## How far behind her the camera sits, in metres. The mouse wheel changes it.
var distance := 4.8

var rocket_distance := 13.0

var _tilt: Node3D
var _arm: SpringArm3D
## What is left of a move from one thing to look at to another. It shrinks to
## nothing, so the camera glides over instead of jumping.
var _glide := Vector3.ZERO
## The rocket she has just climbed out of: the camera may still pass through it
## until it has glided over to her.
var _ghost := RID()
## Which way was up a step ago, while flying.
var _was_up := Vector3.UP
## How long since she last turned the view herself, in seconds, while flying.
var _hands_off := 0.0
## How far she has turned the view away from straight ahead, while sledding.
var _aside := Vector2.ZERO
## True while she floats in something that is not a boat (the rover).
var by_water := false
## How fast what she drives goes: 1 is as fast as it can (rover.gd, my_bike.gd).
var rush := 0.0
## She has just jumped over to the planet next door, where down is up: what is left of turning over with her (1 to 0).
var _turning := 0.0
const TURN_TIME := 1.05
var _leap := [Vector3.BACK, 0.0]  # the way back to how the picture was when it began: round this axis, so far
var _picture := Transform3D.IDENTITY  # how it was: the way the camera looked, and the place it looked at
var _fresh := false
## How far behind her the camera is while she flies through space without the rocket, or 0 (soar.gd).
var near_flight := 0.0
## Where the camera looks while she walks and jumps: it follows her softly.
var _eye_on := Vector3.ZERO
## How long since she last turned the view herself, in seconds, on the ground.
var _look_rest := 0.0
## How far the camera has come to her eye: 0 to 1 (aiming.gd).
var aim := 0.0
## True while what she could shoot at is in the middle of the picture.
var sticky := false
var _over := 0.0     # how far it is over her shoulder now
var _turn := Vector2.ZERO  # what is left to turn so that the same thing stays in the middle
var _turn_for := 1.0       # how much of the way to her eye, or back, is left
var _shake := 0.0
var _shake_speed := 0.0
var _holder: Node3D  # where the arm puts the camera; the camera itself can be somewhere else for a while
## (kalastus) While she fishes: how far beside her the camera looks, in metres, how many
## degrees narrower the view is, and how much nearer the camera comes. All are reached softly.
var beside := Vector3.ZERO
var narrow := 0.0
var nearer := 0.0
var _beside := Vector3.ZERO
var _narrow := 0.0
var _wide := FOV
var _shot := Callable()
var _shot_at := Transform3D.IDENTITY
var _shot_part := 0.0
var _shot_quick := 1.5
var _shot_round := false
var _shot_turn := 0.0


func _ready() -> void:
	_tilt = Node3D.new()
	add_child(_tilt)

	# The arm shortens by itself when something is between the camera and her.
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.margin = 0.25
	_arm.collision_mask = 1
	var ball := SphereShape3D.new()
	ball.radius = 0.25
	_arm.shape = ball
	_tilt.add_child(_arm)
	_holder = Node3D.new()
	_arm.add_child(_holder)

	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.15
	camera.far = 4000.0
	_holder.add_child(camera)
	camera.current = true


## Shows something from a place of its own for a while: a slide from beside it, a fish she
## holds up, a picnic. `from` is a function that gives the camera's place and turn in the
## world (a Transform3D, looking along its -Z); it is asked every frame, so it can follow
## what moves. The camera glides there in `seconds`, and back when stop_showing() is called.
## Keep it calm: only for moments she has chosen herself, and never take the view from her
## while she is walking.
##
##     player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), at).looking_at(face, up))
## (kalastus) With `round_her` it goes round her on its way there and back, and always sees her.
func show_from(from: Callable, seconds := 0.8, round_her := false) -> void:
	_shot = from
	_shot_round = round_her
	_shot_quick = 1.0 / maxf(seconds, 0.05)


func stop_showing(seconds := 0.8) -> void:
	_shot = Callable()
	_shot_quick = 1.0 / maxf(seconds, 0.05)


func _process(delta: float) -> void:
	if not _shot.is_valid() and _shot_part <= 0.0:
		return
	if _shot.is_valid():
		_shot_at = _shot.call()
	_shot_part = move_toward(_shot_part, 1.0 if _shot.is_valid() else 0.0, delta * _shot_quick)
	var usual := _holder.global_transform.orthonormalized()
	if _shot_round and is_instance_valid(target):
		camera.global_transform = _round_her(usual, _shot_at, smoothstep(0.0, 1.0, _shot_part))
	else:
		camera.global_transform = usual.interpolate_with(_shot_at, smoothstep(0.0, 1.0, _shot_part))
	if _shot_part <= 0.0:
		camera.transform = Transform3D.IDENTITY


## (kalastus) Between two views of her: a part of the way round her, not straight past her nose.
func _round_her(a: Transform3D, b: Transform3D, part: float) -> Transform3D:
	var up := Planet.up(target.global_position)
	var middle := target.global_position + up * 0.8
	var from := a.origin - middle
	var to := b.origin - middle
	var flat := from - up * from.dot(up)
	var flat_to := to - up * to.dot(up)
	var turn := flat.signed_angle_to(flat_to, up)
	if absf(turn) > 2.0 and absf(_shot_turn) > 1.0 and signf(turn) != signf(_shot_turn):
		turn += TAU * signf(_shot_turn)  # (right behind her: the same way round as it began)
	_shot_turn = turn
	var at := middle + flat.normalized().rotated(up, turn * part) * lerpf(flat.length(), flat_to.length(), part)
	at += up * lerpf(from.dot(up), to.dot(up), part)
	var one := (Basis(up, turn * part) * a.basis).orthonormalized()
	var other := (Basis(up, turn * (part - 1.0)) * b.basis).orthonormalized()
	return Transform3D(one.slerp(other, part), at)


## Jumps straight to the target, looking the way it faces. Used when she is put somewhere new.
func snap_to(node: Node3D) -> void:
	target = node
	if node is CollisionObject3D:
		_arm.add_excluded_object(node.get_rid())
	var up := Planet.up(node.global_position)
	global_transform = Transform3D(node.global_basis.orthonormalized(), node.global_position + up * 0.95)
	_tilt.rotation = Vector3(pitch, 0.0, 0.0)
	_turning = 0.0
	_glide = Vector3.ZERO
	_turn = Vector2.ZERO
	_arm.spring_length = distance
	_shot = Callable()
	_shot_part = 0.0
	camera.transform = Transform3D.IDENTITY


## Everything is moved by `by` (space.gd): so is what is being looked at.
func shift(by: Vector3) -> void:
	global_position += by
	_eye_on += by


## Up is down from now on (she has jumped over to the planet next door). The picture stays as it is and turns round
## slowly, about the way the camera looks, so that what is ahead of her stays ahead of her.
func turn_over() -> void:
	_picture = Transform3D(_tilt.global_basis.orthonormalized(), global_position)
	_fresh = true
	global_basis = global_basis.rotated(global_basis.z.normalized(), PI).orthonormalized()
	_turning = 1.0
	_eye_on = target.global_position
	_glide = Vector3.ZERO


## The other planet next door is solid for the camera too: how long its arm may be at most.
func _room_behind(length: float) -> float:
	var next: Node3D = target.get_parent().get("here").neighbour if target != null and target.get_parent() != null and target.get_parent().get("here") != null else null
	if next == null or next.planet == null or not next.is_inside_tree() or target.get("indoors"):
		return length
	var from := global_position - next.global_position
	var ball: float = next.planet.ground_radius + 0.8
	if from.length() > ball + length:
		return length
	var way := (_tilt.global_basis.z).normalized()
	var toward := from.dot(way)
	var inside := toward * toward - from.length_squared() + ball * ball
	if toward >= 0.0 or inside <= 0.0:
		return length
	return clampf(-toward - sqrt(inside), 0.5, length)


## She is about to be put somewhere else, close by: glide over instead of
## jumping. `point` is what the camera will look at there.
func glide_to(point: Vector3) -> void:
	_glide = global_position - point


## Called by the player after she has moved each physics step.
func follow(delta: float) -> void:
	if target == null:
		return
	var up := Planet.up(target.global_position)
	# Carry our own frame along the curve of the planet, then turn it by the look input.
	var frame := (Basis(Quaternion(global_basis.y.normalized(), up)) * global_basis).orthonormalized()
	var look := Controls.take_look(delta)
	var zoom := Controls.take_zoom()
	_look_rest = _look_rest + delta if look.length() < 0.0005 else 0.0
	look *= lerpf(1.0, AIM_LOOK * (STICKY if sticky else 1.0), aim)
	if not Game.input_blocked():
		frame = frame.rotated(up, -look.x)
		# With the toy blaster in her hand she can look much further up, to aim at the sky.
		var highest := maxf(AIM_PITCH if Game.holding_tool() else MAX_PITCH, minf(pitch, AIM_PITCH))
		if aim < 0.5 and (target.get("boat") != null or target.get("swimming") or by_water):
			# Any lower and the camera would be under water. It eases up to there.
			highest = maxf(WATER_PITCH, pitch - 1.5 * delta)
		pitch = clampf(pitch - look.y, MIN_PITCH, highest)
		# High up with the jetpack it looks down a little by itself, so that she
		# can see what she is flying over.
		# (Only in the air: not while she stands or sits somewhere high, like the high railway.)
		var held_up: bool = target.get("riding") or target.call("is_on_floor")
		_hands_off = _hands_off + delta if look.length() < 0.0005 and not held_up else 0.0
		var jetpack = target.get("jetpack")
		if jetpack != null and maxf(jetpack.height, target.wings.height) > 3.0 and _hands_off > 0.6 and pitch > FLYING_PITCH:
			pitch = move_toward(pitch, FLYING_PITCH, 0.45 * delta)
		if zoom != 0 and aim <= 0.0:
			set_distance(distance - zoom * 0.6)
	var pace: Vector3 = target.get("velocity")
	var fast := smoothstep(6.0, 14.0, pace.length()) if not target.get("riding") else rush
	_settle(delta, maxf(distance - nearer, MIN_DISTANCE), FOV + 9.0 * fast)
	if aim > 0.0:
		_arm.spring_length = lerpf(distance, 0.0, aim)
		camera.fov = lerpf(FOV, AIM_FOV, aim)
	camera.near = lerpf(0.15, 0.06, aim)
	if _ghost.is_valid() and _glide.length() < 0.3:
		_arm.remove_excluded_object(_ghost)
		_ghost = RID()
	_beside = _beside.lerp(beside, 1.0 - exp(-3.2 * delta))
	var at := _softly(delta, up).lerp(target.global_position, aim * 0.8) + _beside * (1.0 - aim)
	global_transform = Transform3D(frame, at + up * lerpf(0.95, EYE, aim) + _glide * (1.0 if _turning > 0.0 else 1.0 - aim))
	_recoil(delta)
	_tilt.rotation = Vector3(pitch + _shake, 0.0, 0.0)
	var over := 0.0
	if _turning > 0.0:
		if _fresh:
			_fresh = false
			_glide = _picture.origin - global_position
			global_position += _glide
			var back := Quaternion((_tilt.global_basis.orthonormalized().inverse() * _picture.basis).orthonormalized())
			var angle := back.get_angle()
			_leap = [back.get_axis().normalized() if angle > 0.01 else Vector3.BACK, angle if angle > 0.01 else 0.0]
			if _leap[0].z > 0.0 and _leap[1] > 2.0:
				_leap = [-_leap[0], TAU - _leap[1]]  # (the same way round as she turns, see player.gd)
		over = smoothstep(0.0, 1.0, _turning)
		_tilt.basis = _tilt.basis * Basis(_leap[0], _leap[1] * over)
		_turning = maxf(0.0, _turning - delta / TURN_TIME)
	# With the blaster in her hand the camera looks over her right shoulder, so
	# she is not in the way of the aiming dot.
	# Not at home: the walls there are too near.
	_over = move_toward(_over, SHOULDER if Game.holding_tool() and not target.get("indoors") else 0.0, delta * 2.5)
	_tilt.position.x = _over * (1.0 - aim) * cos(PI * over)
	_arm.spring_length = _room_behind(_arm.spring_length)


# ------------------------------------------------------------ taking aim

## How far the camera has come to her eye (0 to 1): aiming.gd says so at every step.
func set_aim(part: float) -> void:
	if part == aim:
		return
	# What she pointed at stays in the middle: the view turns a little on the way.
	var left := absf((1.0 if part > aim else 0.0) - aim)
	var step := _turn * clampf(absf(part - aim) / maxf(left, 0.001), 0.0, 1.0)
	_turn -= step
	global_basis = global_basis.rotated(global_basis.y.normalized(), step.x).orthonormalized()
	pitch = clampf(pitch + step.y, MIN_PITCH, AIM_PITCH)
	if part == 0.0:
		_arm.spring_length = distance
		camera.near = 0.15
	aim = part


## She starts to take aim at the place `point`: it will be in the middle when the
## camera is at her eye.
func begin_aim(point: Vector3) -> void:
	var up := Planet.up(target.global_position)
	_turn_to(point - target.global_position - up * EYE, up, 0.0)


## ...and the other way, when it goes back behind her shoulder.
func end_aim(point: Vector3) -> void:
	var up := Planet.up(target.global_position)
	_turn_to(point - target.global_position - up * 0.95, up, _over)


func _turn_to(way: Vector3, up: Vector3, aside: float) -> void:
	var flat := way - up * way.dot(up)
	if flat.length() < 1.0:
		_turn = Vector2.ZERO
		return
	# From over her shoulder the same thing is further to the left.
	var yaw := forward(up).signed_angle_to(flat, up) + asin(clampf(aside / flat.length(), -0.9, 0.9))
	var slope := atan2(way.dot(up), flat.length()) - pitch
	_turn = Vector2(clampf(yaw, -AIM_TURN, AIM_TURN), clampf(slope, -AIM_TURN, AIM_TURN))


## The kick of a shot: the view jumps up by about `degrees` and comes back by itself.
func shake(degrees: float) -> void:
	_shake_speed += deg_to_rad(degrees) * 42.0


func _recoil(delta: float) -> void:
	_shake_speed += (-420.0 * _shake - 34.0 * _shake_speed) * delta
	_shake += _shake_speed * delta


## The place to look at: hers, but a moment late, so that her jumps, dashes and
## landings can be seen as movement. On anything that carries her there is no delay.
func _softly(delta: float, up: Vector3) -> Vector3:
	var at := target.global_position
	var late := _eye_on - at
	if target.get("riding") or late.length() > 4.0:
		_eye_on = at
		return at
	# Up and down more slowly than along the ground.
	var high := up * late.dot(up)
	var aside := (late - high) * exp(-13.0 * delta)
	high *= exp(-(9.0 if target.call("is_on_floor") else 6.0) * delta)
	_eye_on = at + aside.limit_length(0.8) + high.limit_length(1.1)
	return _eye_on


## Eases the camera's distance, its width of view and any glide toward where they belong.
func _settle(delta: float, length: float, fov: float) -> void:
	var ease_in := 1.0 - exp(-3.0 * delta)
	_arm.spring_length = lerpf(_arm.spring_length, length, ease_in)
	_wide = lerpf(_wide, fov, ease_in)
	_narrow = lerpf(_narrow, narrow, 1.0 - exp(-7.0 * delta))
	camera.fov = _wide - _narrow
	_glide *= exp(-3.5 * delta)


# ------------------------------------------------------------ flying the rocket

## She has climbed into the rocket: from now on the camera looks at it from
## outside. `centre` is the middle of the rocket and `body` its solid shape,
## which the camera may pass through.
func take_off(body: RID, centre: Vector3) -> void:
	if body.is_valid():
		_arm.add_excluded_object(body)
	_ghost = RID()
	_aside = Vector2.ZERO
	_glide = global_position - centre
	# The tilt becomes part of the whole turn, which can now go every way.
	global_basis = global_basis.rotated(global_basis.x.normalized(), pitch).orthonormalized()
	_tilt.rotation = Vector3.ZERO
	_turning = 0.0
	_tilt.position.x = 0.0
	_over = 0.0
	_was_up = Planet.up(centre)


## One step of looking at the flying rocket. `level` says how much the ground
## matters here (1 low down, 0 in space): near the ground the horizon is kept
## straight. `slope` is how far down (a minus angle) it is good to look at this
## height, so that the ground can be seen. The view turns to it gently: at once
## if `now`, otherwise near the ground when she leaves the view alone for a
## moment and is not looking up. `rush` is how fast the rocket goes, 1 being its usual top speed.
func fly(delta: float, centre: Vector3, up: Vector3, level: float, slope: float, now: bool, rush: float) -> void:
	var look := Controls.take_look(delta)
	var zoom := Controls.take_zoom()
	var frame := global_basis.orthonormalized()
	if level > 0.0:
		# Low down the view follows the curve of the planet, as it does on foot.
		# (Not all at once where another planet begins to pull.)
		var turn := _was_up.angle_to(up)
		if turn > 0.0001:
			var axis := _was_up.cross(up)
			axis = axis.normalized() if axis.length() > 0.01 else frame.z
			frame = Basis(axis, minf(turn, 1.9 * delta) * level) * frame
			_was_up = _was_up.rotated(axis, minf(turn, 1.9 * delta)).normalized()
		up = _was_up
	else:
		_was_up = up
	if not Game.input_blocked():
		frame = frame.rotated(up if level > 0.5 else frame.y, -look.x)
		frame = _tip(frame, up, -look.y, level)
		if zoom != 0:
			rocket_distance = clampf(rocket_distance - zoom * 1.2, MIN_ROCKET_DISTANCE, MAX_ROCKET_DISTANCE)
	_hands_off = _hands_off + delta if look.length() < 0.0005 else 0.0
	var is_slope := asin(clampf((-frame.z).dot(up), -1.0, 1.0))
	if now:
		frame = _tip(frame, up, (slope - is_slope) * minf(1.0, 1.4 * delta), 0.0)
	elif level > 0.0 and _hands_off > 1.0 and is_slope > slope and is_slope < deg_to_rad(8.0):
		frame = _tip(frame, up, (slope - is_slope) * minf(1.0, level * 0.9 * delta), 0.0)
	if level > 0.0:
		# Roll until the horizon is straight. (Looking straight down there is no horizon.)
		var ahead := -frame.z
		var right := ahead.cross(up)
		if right.length() > 0.12:
			var roll := frame.x.signed_angle_to(right.normalized(), ahead)
			frame = frame.rotated(ahead, roll * minf(1.0, level * 3.5 * delta))
	_settle(delta, near_flight if near_flight > 0.0 else rocket_distance, FOV + 9.0 * clampf(rush - 0.4, 0.0, 1.0))
	global_transform = Transform3D(frame.orthonormalized(), centre + _glide)
	_arm.spring_length = _room_behind(_arm.spring_length)


## One step of looking at something that rushes along (the sled), from behind.
## `ahead` is the way it goes and `up` the way up there, `length` how far behind
## to stay, `slope` how far down to look (a minus angle), and `rush` how fast it
## goes (1 is the fastest). She can look round as usual; when she lets go, the
## view swings back behind.
func chase(delta: float, centre: Vector3, ahead: Vector3, up: Vector3, length: float, slope: float, rush: float) -> void:
	var look := Controls.take_look(delta)
	Controls.take_zoom()
	if Game.input_blocked():
		look = Vector2.ZERO
	_hands_off = _hands_off + delta if look.length() < 0.0005 else 0.0
	_aside += look
	_aside.x = wrapf(_aside.x, -PI, PI)
	_aside.y = clampf(_aside.y, -0.7, 0.8)
	if _hands_off > 0.8:
		_aside *= exp(-2.5 * delta)
	var wanted := Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up)
	wanted = wanted.rotated(up, -_aside.x)
	wanted = wanted.rotated(wanted.x, slope - _aside.y)
	var frame := global_basis.orthonormalized().slerp(wanted, 1.0 - exp(-7.0 * delta))
	_settle(delta, length, FOV + 14.0 * rush)
	global_transform = Transform3D(frame.orthonormalized(), centre + _glide)


## Turns the view up (+) or down (-) by `angle`. Near the ground it stops
## before going over the top.
func _tip(frame: Basis, up: Vector3, angle: float, level: float) -> Basis:
	var next := frame.rotated(frame.x, angle)
	if level > 0.5 and absf((-next.z).dot(up)) > 0.985 and absf((-next.z).dot(up)) > absf((-frame.z).dot(up)):
		return frame
	return next


## Turns the view sideways a little (the rocket does this when she steers sideways).
func lean_look(angle: float) -> void:
	global_basis = global_basis.rotated(global_basis.y.normalized(), -angle)


## The ride is over and she stands at `up` on the ground: back to walking about.
## `body` is the solid shape of what she has climbed out of, if it has one.
## With `softly` nothing in the picture jumps: it turns to where it should be in a second.
func touch_down(up: Vector3, body: RID, softly := false) -> void:
	_picture = Transform3D(global_basis.orthonormalized(), global_position)
	_ghost = body
	var ahead := -global_basis.z
	pitch = clampf(asin(clampf(ahead.dot(up), -1.0, 1.0)), MIN_PITCH, MAX_PITCH)
	var flat := forward(up)
	global_basis = Basis.looking_at(flat, up)
	_tilt.rotation = Vector3(pitch, 0.0, 0.0)
	_turning = 1.0 if softly else 0.0
	_fresh = softly
	_glide = global_position - (target.global_position + up * 0.95)
	if softly:
		_eye_on = target.global_position
		_glide = Vector3.ZERO


## Lets the camera pass through the solid shape `body`, or no more. (She is
## sitting in it, and it must not push the camera up to her.)
func let_through(body: RID, on: bool) -> void:
	if on:
		_arm.add_excluded_object(body)
	else:
		_arm.remove_excluded_object(body)


## Turns the view gently until it looks along `ahead`, unless she has just
## turned it herself or drives toward the camera. `strength` is 1 at full speed.
func swing_behind(ahead: Vector3, delta: float, strength: float) -> void:
	if _look_rest < 0.8 or strength < 0.05 or aim > 0.0:
		return
	var up := global_basis.y.normalized()
	var turn := forward(up).signed_angle_to(ahead, up)
	if absf(turn) < 2.0:
		global_basis = global_basis.rotated(up, turn * (1.0 - exp(-0.6 * strength * delta))).orthonormalized()


## How far the camera really is from her right now (less than `distance` when
## something is in the way).
func reach() -> float:
	if _shot_part > 0.15 and is_instance_valid(target):
		return camera.global_position.distance_to(target.global_position)  # (elaimet1: a moment shown from elsewhere)
	return _arm.get_hit_length()


func set_distance(metres: float) -> void:
	distance = clampf(metres, MIN_DISTANCE, MAX_DISTANCE)
	_arm.spring_length = distance


## The way the camera is looking, flattened onto the ground at `up`.
func forward(up: Vector3) -> Vector3:
	var f := -global_basis.z
	var flat := f - up * f.dot(up)
	if flat.length() < 0.01:
		flat = global_basis.y - up * global_basis.y.dot(up)  # looking straight down
	return flat.normalized()


## Turns the camera to look toward a point in the world (used by the test helpers).
func look_toward(point: Vector3) -> void:
	var up := Planet.up(global_position)
	var to := point - global_position
	to -= up * to.dot(up)
	if to.length() > 0.001:
		global_basis = Basis.looking_at(to.normalized(), up)
