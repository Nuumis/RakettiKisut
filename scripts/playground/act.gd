extends Node3D
## Something the child does on a toy, from the press of the button until she is on her own
## feet again. The toy says where she is at every moment by moving `seat`, and how she holds
## herself through `body` (puppet.gd). This is what all of them have in common: getting on
## from where she stands, walking the first steps, the camera, letting go, and tidying up
## when something else takes her away in the middle of it.
##
##   func interact(_who): begin()
##   func _act(delta):    seat.transform = ...; body.goal[...] = ...; when done: let_go(speed)
##   func _stopped():     what must be put right however it ended

const Puppet := preload("res://scripts/playground/puppet.gd")

## For pictures of a movement from where one likes (scripts/tests/leikkipuisto.gd): a
## function that gives the camera's place in place of the one the toy has chosen.
static var watched := Callable()

## Set before it is added to the world.
var world
var seat: Node3D
var body := Puppet.new()
var busy := false
var time := 0.0
## It carries her about (a swing): in the other player's copy it stands still, and she is shown on a little cloud
## there. On a slide or a ladder she needs none (twin.gd).
var carries := false

var _from := Transform3D.IDENTITY
var _steps := 0.0
var _showing := false


func _enter_tree() -> void:
	if seat == null:
		process_physics_priority = -10  # the seat moves before she is put on it
		seat = Node3D.new()
		seat.name = "Seat"
		add_child(seat)


func player() -> Node3D:
	return world.player


## She lets go of everything else and is ours. The seat begins where she stands.
func begin() -> void:
	var who := player()
	busy = true
	time = 0.0
	_steps = 0.0
	seat.global_transform = Transform3D(who.girl.global_basis.orthonormalized(), who.global_position)
	_from = seat.transform
	who.board(seat)
	who.girl.sit(false)
	body.start()
	who.girl.pose_as(body.pose, 0.12)


## She is on her own again, on her feet and moving with `speed` (in the world).
func let_go(speed: Vector3, soft := 0.24) -> void:
	busy = false
	var who := player()
	who.girl.pose_as(Callable(), soft)
	who.launch(speed)
	stop_showing()
	_stopped()


func show_from(from: Callable, seconds := 0.8) -> void:
	_showing = true
	player().rig.show_from(watched if watched.is_valid() else from, seconds)


## The camera goes round her, from where it happens to be, to a place that `goal` gives: it
## is asked every frame for [where she is, the angle round her in degrees (0 is the toy's
## front, 90 its right), how far off, how much higher, where to look from where she is], all in the toy's
## own metres. So it never flies through her or cuts from one picture to another.
func show_round(goal: Callable, seconds := 1.2) -> void:
	var home := global_transform.orthonormalized()
	var eye: Transform3D = home.affine_inverse() * player().rig.camera.global_transform
	var off := eye.origin - seat.position
	var from := Vector3(rad_to_deg(atan2(off.x, -off.z)), Vector2(off.x, off.z).length(), off.y)
	var from_look := off - eye.basis.z.normalized() * Vector2(off.x, off.z).length()
	var clock := [0.0]
	show_from(func() -> Transform3D:
		clock[0] += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, clampf(clock[0] / seconds, 0.0, 1.0))
		var to: Array = goal.call()
		var angle := from.x + wrapf(float(to[1]) - from.x, -180.0, 180.0) * k
		var out := Vector3(sin(deg_to_rad(angle)), 0.0, -cos(deg_to_rad(angle)))
		var at: Vector3 = (to[0] as Vector3) + out * lerpf(from.y, to[2], k) + Vector3(0.0, lerpf(from.z, to[3], k), 0.0)
		var look: Vector3 = (to[0] as Vector3) + from_look.lerp(to[4], k)
		return global_transform.orthonormalized() * Transform3D(Basis.looking_at(look - at, Vector3.UP), at), 0.01)


func stop_showing(seconds := 0.9) -> void:
	if _showing:
		_showing = false
		player().rig.stop_showing(seconds)


func _physics_process(delta: float) -> void:
	if not busy:
		return
	if not player().riding or player()._seat != seat:
		# Something else has taken her: a story, another planet, the way home.
		busy = false
		player().girl.pose_as()
		stop_showing(0.3)
		_stopped()
		return
	time += delta
	_act(delta)
	if busy:
		body.step(delta)


## One step of it.
func _act(_delta: float) -> void:
	pass


## It is over, however it ended.
func _stopped() -> void:
	pass


## Moves the seat from where she stood to `to` (in the toy's own metres) while `part` goes
## from 0 to 1, with real steps on the way. She looks where she goes and turns at the end.
func walk_to(to: Transform3D, part: float, delta: float) -> void:
	var k := smoothstep(0.0, 1.0, clampf(part, 0.0, 1.0))
	var was := seat.position
	var way := to.origin - _from.origin
	way.y = 0.0
	seat.position = _from.origin.lerp(to.origin, k)
	var facing := to.basis.get_rotation_quaternion()
	if way.length() > 0.35:
		var there := Basis.looking_at(way.normalized(), Vector3.UP).get_rotation_quaternion()
		facing = there.slerp(facing, smoothstep(0.45, 1.0, k))
	seat.basis = Basis(_from.basis.get_rotation_quaternion().slerp(facing, smoothstep(0.0, 0.45, k)))
	var moved := seat.position.distance_to(was)
	_steps += moved * 9.5
	var stride := clampf(moved / maxf(delta, 0.001) / 2.6, 0.0, 1.0)
	var s := sin(_steps) * stride
	var c := cos(_steps) * stride
	body.want([s * 0.62, -s * 0.62, 0.12 + maxf(0.0, c) * 0.7, 0.12 + maxf(0.0, -c) * 0.7, -s * 0.5, s * 0.5, 0.2, 0.2, 0.35, 0.35, 0.0, -0.05 * stride])


## Walks round something in the middle to `goal`, never nearer to it than `keep`.
func walk_round(goal: Vector3, facing: Basis, keep: float, part: float, delta: float) -> void:
	var k := smoothstep(0.0, 1.0, clampf(part, 0.0, 1.0))
	var from := atan2(_from.origin.x, -_from.origin.z)
	var turn := from + wrapf(atan2(goal.x, -goal.z) - from, -PI, PI) * k
	var far := Vector2(_from.origin.x, _from.origin.z).length()
	var out := maxf(lerpf(far, Vector2(goal.x, goal.z).length(), k), minf(keep, lerpf(far, keep, minf(k * 4.0, 1.0))))
	var was := seat.position
	seat.position = Vector3(sin(turn) * out, lerpf(_from.origin.y, goal.y - out * out / 120.0, k), -cos(turn) * out)
	step_along(was, facing, k, delta)


## For a way of one's own: the seat has just been moved on from `was`. She turns to where she goes and, as `k` nears 1,
## to `facing`, and takes steps as long as the way is.
func step_along(was: Vector3, facing: Basis, k: float, delta: float) -> void:
	var way := seat.position - was
	way.y = 0.0
	var turned := facing.get_rotation_quaternion()
	if way.length() > 0.002:
		turned = Basis.looking_at(way.normalized(), Vector3.UP).get_rotation_quaternion().slerp(turned, smoothstep(0.6, 1.0, k))
	seat.basis = Basis(seat.basis.get_rotation_quaternion().slerp(turned, 1.0 - exp(-delta * 12.0)))
	_steps += way.length() * 9.5
	var stride := clampf(way.length() / maxf(delta, 0.001) / 2.6, 0.0, 1.35)
	var s := sin(_steps) * stride
	var c := cos(_steps) * stride
	body.want([s * 0.62, -s * 0.62, 0.12 + maxf(0.0, c) * 0.7, 0.12 + maxf(0.0, -c) * 0.7, -s * 0.5, s * 0.5, 0.2, 0.2, 0.35, 0.35, 0.0, -0.05 * stride])


## Where a hand or a foot is at the moment `t` that goes from place to place: `moves` is a
## list of [when it leaves, when it arrives, where]. On its way it is lifted by `lift`.
static func track(t: float, first: Vector3, moves: Array, lift := Vector3.ZERO) -> Vector3:
	var at := first
	for move: Array in moves:
		if t >= float(move[1]):
			at = move[2]
		elif t > float(move[0]):
			var k := (t - float(move[0])) / (float(move[1]) - float(move[0]))
			return at.lerp(move[2], smoothstep(0.0, 1.0, k)) + lift * sin(k * PI)
	return at


## When she leans, she leans from the hips: on a seat her feet would go forward or back otherwise.
## The frame `on` moved so that her hips stay where they are however she leans.
func seated(on: Transform3D) -> Transform3D:
	var lean := body.lean()
	return on * Transform3D(Basis.IDENTITY, Vector3(0.0, Puppet.HIP.y * (1.0 - cos(lean)), -Puppet.HIP.y * sin(lean)))


## Her right or left hand holds a place given in the toy's own metres.
func hold(side: float, place: Vector3) -> void:
	body.grip(side, seat.transform.affine_inverse() * place)


func stand_on(side: float, place: Vector3) -> void:
	body.step_on(side, seat.transform.affine_inverse() * place)


## How long it takes her to walk there.
func walk_time(to: Vector3) -> float:
	return clampf(_from.origin.distance_to(to) / 2.7, 0.12, 0.9)
