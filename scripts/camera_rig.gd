extends Node3D
## The camera. It circles around the girl and always keeps "up" pointing away
## from the planet, so the view stays level wherever she walks.

const MIN_PITCH := deg_to_rad(-65.0)
const MAX_PITCH := deg_to_rad(20.0)
const AIM_PITCH := deg_to_rad(70.0)
## How far to the side the camera moves while she holds the blaster, in metres.
const SHOULDER := 0.85
const MIN_DISTANCE := 2.4
const MAX_DISTANCE := 9.0

var target: Node3D
var camera: Camera3D
## How far the camera is tipped: negative looks down at her from above.
var pitch := deg_to_rad(-14.0)
## How far behind her the camera sits, in metres. The mouse wheel changes it.
var distance := 4.8

var _tilt: Node3D
var _arm: SpringArm3D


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
	camera.fov = 62.0
	camera.near = 0.15
	camera.far = 4000.0
	_arm.add_child(camera)
	camera.current = true


## Jumps straight to the target, looking the way it faces. Used when she is put somewhere new.
func snap_to(node: Node3D) -> void:
	target = node
	if node is CollisionObject3D:
		_arm.add_excluded_object(node.get_rid())
	var up := node.global_position.normalized()
	global_transform = Transform3D(node.global_basis.orthonormalized(), node.global_position + up * 0.95)
	_tilt.rotation.x = pitch


## Called by the player after she has moved each physics step.
func follow(delta: float) -> void:
	if target == null:
		return
	var up := target.global_position.normalized()
	# Carry our own frame along the curve of the planet, then turn it by the look input.
	var frame := (Basis(Quaternion(global_basis.y.normalized(), up)) * global_basis).orthonormalized()
	var look := Controls.take_look(delta)
	var zoom := Controls.take_zoom()
	if not Game.input_blocked():
		frame = frame.rotated(up, -look.x)
		# With the foam blaster in her hand she can look much further up, to aim at the sky.
		var highest := AIM_PITCH if Game.bar_selected() == "blaster" else MAX_PITCH
		pitch = clampf(pitch - look.y, MIN_PITCH, maxf(highest, minf(pitch, AIM_PITCH)))
		if zoom != 0:
			set_distance(distance - zoom * 0.6)
	global_transform = Transform3D(frame, target.global_position + up * 0.95)
	_tilt.rotation.x = pitch
	# With the blaster in her hand the camera looks over her right shoulder, so
	# she is not in the way of the aiming dot.
	var aside := SHOULDER if Game.bar_selected() == "blaster" else 0.0
	_tilt.position.x = move_toward(_tilt.position.x, aside, delta * 2.5)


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
	return (f - up * f.dot(up)).normalized()


## Turns the camera to look toward a point in the world (used by the test helpers).
func look_toward(point: Vector3) -> void:
	var up := global_position.normalized()
	var to := point - global_position
	to -= up * to.dot(up)
	if to.length() > 0.001:
		global_basis = Basis.looking_at(to.normalized(), up)
