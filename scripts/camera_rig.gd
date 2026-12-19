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
## Where the camera looks while she walks and jumps: it follows her softly.
var _eye_on := Vector3.ZERO
## How long since she last turned the view herself, in seconds, on the ground.
var _look_rest := 0.0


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

	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.15
	camera.far = 4000.0
	_arm.add_child(camera)
	camera.current = true


## Jumps straight to the target, looking the way it faces. Used when she is put somewhere new.
func snap_to(node: Node3D) -> void:
	target = node
	if node is CollisionObject3D:
		_arm.add_excluded_object(node.get_rid())
	var up := Planet.up(node.global_position)
	global_transform = Transform3D(node.global_basis.orthonormalized(), node.global_position + up * 0.95)
	_tilt.rotation.x = pitch
	_glide = Vector3.ZERO
	_arm.spring_length = distance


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
	if not Game.input_blocked():
		frame = frame.rotated(up, -look.x)
		# With the toy blaster in her hand she can look much further up, to aim at the sky.
		var highest := maxf(AIM_PITCH if Game.holding_tool() else MAX_PITCH, minf(pitch, AIM_PITCH))
		if target.get("boat") != null or target.get("swimming") or by_water:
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
		if zoom != 0:
			set_distance(distance - zoom * 0.6)
	var pace: Vector3 = target.get("velocity")
	var fast := smoothstep(6.0, 14.0, pace.length()) if not target.get("riding") else rush
	_settle(delta, distance, FOV + 9.0 * fast)
	if _ghost.is_valid() and _glide.length() < 0.3:
		_arm.remove_excluded_object(_ghost)
		_ghost = RID()
	global_transform = Transform3D(frame, _softly(delta, up) + up * 0.95 + _glide)
	_tilt.rotation.x = pitch
	# With the blaster in her hand the camera looks over her right shoulder, so
	# she is not in the way of the aiming dot.
	# Not at home: the walls there are too near.
	var aside := SHOULDER if Game.holding_tool() and not target.get("indoors") else 0.0
	_tilt.position.x = move_toward(_tilt.position.x, aside, delta * 2.5)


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
	camera.fov = lerpf(camera.fov, fov, ease_in)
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
	_tilt.rotation.x = 0.0
	_tilt.position.x = 0.0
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
		frame = Basis(Quaternion.IDENTITY.slerp(Quaternion(_was_up, up), level)) * frame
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
	_settle(delta, rocket_distance, FOV + 9.0 * clampf(rush - 0.4, 0.0, 1.0))
	global_transform = Transform3D(frame.orthonormalized(), centre + _glide)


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
func touch_down(up: Vector3, body: RID) -> void:
	_ghost = body
	var ahead := -global_basis.z
	pitch = clampf(asin(clampf(ahead.dot(up), -1.0, 1.0)), MIN_PITCH, MAX_PITCH)
	var flat := forward(up)
	global_basis = Basis.looking_at(flat, up)
	_tilt.rotation.x = pitch
	_glide = global_position - (target.global_position + up * 0.95)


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
	if _look_rest < 0.8 or strength < 0.05:
		return
	var up := global_basis.y.normalized()
	var turn := forward(up).signed_angle_to(ahead, up)
	if absf(turn) < 2.0:
		global_basis = global_basis.rotated(up, turn * (1.0 - exp(-0.6 * strength * delta))).orthonormalized()


## How far the camera really is from her right now (less than `distance` when
## something is in the way).
func reach() -> float:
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
