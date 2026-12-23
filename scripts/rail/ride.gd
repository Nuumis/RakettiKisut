extends Node
## What she does in the wagon of a train (train.gd makes one of these for each):
##
##   - She sits by the window. The camera comes in to her, and she can look round with it.
##   - The stick toward the window: she kneels on the bench and leans out, with the wind in
##     her hair. Away from it: she sits down again, and slides over to the other window.
##   - The cord of the whistle hangs beside her, and another one over the front window. It
##     blows as long as she pulls it. Leaning out she cannot reach it, so she asks for it as
##     children do, with a fist in the air, and the driver blows it for her.
##
## While she walks about in the wagon, its roof is off, so that she can be seen.

const Whistle := preload("res://scripts/rail/whistle.gd")
const Smoke := preload("res://scripts/rail/smoke.gd")

## Where she can be, from left to right.
enum { OUT_LEFT, LEFT, RIGHT, OUT_RIGHT }

## How far from the middle of the wagon she sits, and where she kneels to lean out.
const SEAT_X := 0.30
const LEAN_X := 0.20
const SEAT_Z := 0.93
const LEAN_Z := 0.82
const SEAT_HIGH := 0.99
## How far she is turned toward the window while she sits.
const TURNED := 0.55

## The camera inside: how far from her head, how wide it sees, and the room it has there.
const NEAR := 0.98
const NEAR_FOV := 56.0
const ROOM_LOW := Vector3(-0.44, 1.02, -0.98)
const ROOM_HIGH := Vector3(0.44, 1.76, 1.05)
## ...and outside, while she leans out.
const FAR := 2.7
const FAR_FOV := 60.0

## The stick has to be let go, or held this long, before she moves on to the next place.
const STEP_AGAIN := 0.55

var train
var spot := LEFT
var whistle: Whistle

var _player
var _wagon: Node3D
var _engine: Node3D
var _seat: Node3D
var _on := false
var _side := -1.0     # the window she is at: -1 left, 1 right
var _at := Vector3.ZERO  # where the seat marker is, and how she is turned
var _yaw := 0.0
var _out := 0.0       # how far she is out of the window
var _slide := 0.0     # what is left of a slide from one window to the other
var _wait := 0.0
var _turn_left := 0.0 # what is left of turning the view to the window
var _turn_time := 0.0
var _reach := 0.0     # how far her arm is up at the cord
var _reaching := false
var _hearts: Smoke
var _heart_wait := 0.0
var _by_hand := false # she holds the cord by the front window
var _time := 0.0


func _ready() -> void:
	_player = train._player
	_wagon = train._wagon
	_engine = train._engine
	_seat = train.seat
	whistle = Whistle.new()
	whistle.gong = train.style != "steam"
	add_child(whistle)
	_hearts = Smoke.new()
	_hearts.model = "rail_heart"
	train.add_child(_hearts)
	add_to_group("interactable")


func is_on() -> bool:
	return _on


# ------------------------------------------------------------ sitting down and getting up

func sit_down() -> void:
	var here: Vector3 = _wagon.to_local(_player.global_position)
	var ahead: Vector3 = _wagon.global_basis.inverse() * _player.facing
	_side = signf(here.x) if absf(here.x) > 0.14 else (signf(ahead.x) if absf(ahead.x) > 0.3 else -1.0)
	spot = LEFT if _side < 0.0 else RIGHT
	_on = true
	_out = 0.0
	_slide = 0.0
	_wait = 0.3
	_time = 0.0
	_at = Vector3(SEAT_X * _side, SEAT_HIGH, SEAT_Z)
	_yaw = -TURNED * _side
	_place_seat()
	_player.board(_seat)
	_player.girl.pose_as(_pose, 0.3)
	_player.rig.show_from(_view, 0.9)
	_look_out_of_the_window()


## She gets up (or something else has taken her away).
func let_go() -> void:
	if not _on:
		return
	_on = false
	_reaching = false
	whistle.blow(false)
	_player.girl.pose_as()
	_player.rig.stop_showing(0.7)
	_player.rig.pitch = clampf(_player.rig.pitch, deg_to_rad(-30.0), deg_to_rad(-10.0))


## The view turns to her and the window by itself, unless she turns it.
func _look_out_of_the_window() -> void:
	var up: Vector3 = _wagon.global_basis.y
	var want: Vector3 = _wagon.global_basis * Vector3(_side * 0.86, 0.0, 0.5 if spot == LEFT or spot == RIGHT else -0.75)
	_turn_left = _player.rig.forward(up).signed_angle_to(want, up)
	_turn_time = 0.9


# ------------------------------------------------------------ while she rides

## One step of riding, before the train moves (train.gd).
func step(delta: float) -> void:
	_time += delta
	var blocked: bool = Game.input_blocked()
	_wait -= delta
	_heart_wait -= delta
	var stick := Vector2.ZERO if blocked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if stick.length() < 0.4:
		_wait = minf(_wait, 0.0)
	elif _wait <= 0.0:
		# Toward which window does she push, as she sees it?
		var up: Vector3 = _wagon.global_basis.y
		var ahead: Vector3 = _player.rig.forward(up)
		var way: Vector3 = _wagon.global_basis.inverse() * (ahead.cross(up) * stick.x - ahead * stick.y)
		if absf(way.x) > 0.35:
			_go(clampi(spot + int(signf(way.x)), OUT_LEFT, OUT_RIGHT))
			_wait = STEP_AGAIN

	var out := spot == OUT_LEFT or spot == OUT_RIGHT
	_out = move_toward(_out, 1.0 if out else 0.0, delta / 0.45)
	_slide = maxf(0.0, _slide - delta / 0.4)
	var soft := 1.0 - exp(-9.0 * delta)
	var part := smoothstep(0.0, 1.0, _out)
	_at = _at.lerp(Vector3(lerpf(SEAT_X, LEAN_X, part) * _side, SEAT_HIGH, lerpf(SEAT_Z, LEAN_Z, part)), soft)
	_yaw = lerp_angle(_yaw, -lerpf(TURNED, PI * 0.5, part) * _side, soft)
	_place_seat()

	_turn_view(delta)
	_pull_the_cord(not blocked and Input.is_action_pressed("jump"), not blocked and Input.is_action_just_pressed("jump"), delta)


func _go(to: int) -> void:
	if to == spot:
		return
	var from := spot
	spot = to
	var side := -1.0 if to <= LEFT else 1.0
	if side != _side:
		_slide = 1.0
		_side = side
		Sfx.play("step", -8.0, randf_range(0.8, 0.95))
		_look_out_of_the_window()
	elif from == LEFT or from == RIGHT:
		Sfx.play("dash", -13.0, randf_range(0.75, 0.85))
		_look_out_of_the_window()
	else:
		Sfx.play("step", -10.0, randf_range(0.95, 1.1))
		_look_out_of_the_window()


func _place_seat() -> void:
	# From one window to the other it is a little hop on the cushions.
	var hop := 0.07 * sin(_slide * PI)
	_seat.transform = Transform3D(Basis(Vector3.UP, _yaw), _at + Vector3(0.0, hop, 0.0))


func _turn_view(delta: float) -> void:
	if _turn_time <= 0.0:
		return
	if _player.rig._look_rest < 0.05 and _time > 0.2:
		_turn_time = 0.0
		return
	var step_now := _turn_left * minf(1.0, delta * 2.4 / maxf(_turn_time, delta))
	_turn_left -= step_now
	_turn_time -= delta
	var rig: Node3D = _player.rig
	rig.global_basis = rig.global_basis.rotated(rig.global_basis.y.normalized(), step_now).orthonormalized()
	rig.pitch = lerpf(rig.pitch, deg_to_rad(-6.0), 1.0 - exp(-3.0 * delta))


# ------------------------------------------------------------ the whistle

func _pull_the_cord(held: bool, just_now: bool, _delta: float) -> void:
	if just_now:
		_reaching = true
		_blow(0 if _out < 0.5 else -1)
	elif not held and _reaching:
		_reaching = false
		whistle.blow(false)


## She pulls the cord (`hand` 0 by the bench, 1 at the front), or asks the driver for it (-1).
func _blow(hand: int) -> void:
	whistle.near = 1.0
	whistle.blow(true)
	if hand >= 0:
		_wagon.pull(hand)
	_engine.whistle()
	_engine.cat.wave(1.6)
	if _heart_wait <= 0.0:
		# A cloud like a heart comes out of the chimney.
		_heart_wait = 1.1
		_engine.heart(_hearts)


func _physics_process(_delta: float) -> void:
	if not _by_hand:
		return
	if Input.is_action_pressed("interact") and reach_distance(_player.global_position) < 0.0:
		return
	_by_hand = false
	whistle.blow(false)
	_player.girl.pose_as()


## The other cord hangs over the front window, for when she walks about in the wagon.
func reach_distance(_from: Vector3) -> float:
	if _on or _player.riding or not train._in_wagon():
		return INF
	return -0.5 if _wagon.to_local(_player.global_position).z < -0.24 else INF


func prompt() -> String:
	return "[E]  Vihellä" if train.style == "steam" else "[E]  Kilauta"


func interact(_who: Node) -> void:
	_by_hand = true
	_blow(1)
	_player.girl.pose_as(_reach_up, 0.12)


func _reach_up(seconds: float, _girl: Node) -> Dictionary:
	var tug := exp(-seconds * 7.0) * sin(seconds * 24.0) * 0.25
	return {"pose": [null, null, null, null, null, 2.75 - tug, null, 0.12, null, 0.15 + tug, null, 0.05], "head": Vector3(0.28, 0.0, 0.0), "laugh": true}


# ------------------------------------------------------------ how she sits

func _pose(_seconds: float, _girl: Node) -> Dictionary:
	var delta := get_process_delta_time()
	_reach = move_toward(_reach, 1.0 if _reaching else 0.0, delta / 0.1)
	var part := smoothstep(0.0, 1.0, _out)
	# Her legs dangle, one and then the other, a little quicker when the train runs.
	var beat := _time * 3.1
	var kick_l := 0.34 + 0.34 * sin(beat)
	var kick_r := 0.34 + 0.34 * sin(beat + 2.4)
	var sit := [1.42, 1.42, kick_l, kick_r, 0.42, 0.42, 0.22, 0.22, 0.4, 0.4, 0.03, -0.03]
	# Leaning out: on her knees on the bench, her hands on the edge of the window.
	var wind := sin(_time * 5.3) * 0.03
	var lean := -0.86 + wind
	var kneel := [0.86, 0.80, 1.62, 1.74, 0.62, 0.62, 0.34, 0.34, 0.95, 0.95, 0.08, lean]
	var pose := []
	for i in 12:
		pose.append(lerpf(sit[i], kneel[i], part))
	# She looks out of the window: sideways while she sits, ahead along the train when she leans out.
	var drift := sin(_time * 0.7) * 0.16 + sin(_time * 0.31 + 1.0) * 0.12
	var toward := lerpf(-_side * (0.62 + drift), _side * (0.95 + drift * 0.5), part)
	var head := Vector3(lerpf(0.02, 0.18, part), toward, 0.0)
	if _reach > 0.0:
		var up := smoothstep(0.0, 1.0, _reach)
		# The arm on the side of the cord goes up; leaning out, the fist pumps in the air.
		var pump := sin(_time * 13.0) * 0.5
		var arm := 1 if _side < 0.0 else 0
		var high := lerpf(2.72, 2.95, part)
		pose[4 + arm] = lerpf(pose[4 + arm], high, up)
		pose[6 + arm] = lerpf(pose[6 + arm], lerpf(0.62, 0.3, part), up)
		pose[8 + arm] = lerpf(pose[8 + arm], lerpf(0.05, 0.9 + pump, part), up)
	return {"pose": pose, "up": lerpf(-0.29, -0.037, part), "head": head, "laugh": _reach > 0.3 or part > 0.6}


# ------------------------------------------------------------ the camera

## Where the camera is while she sits: near her head, inside the wagon, or beside the train
## when she leans out. It looks the way the usual camera would, so the stick turns it as ever.
func _view() -> Transform3D:
	var rig: Node3D = _player.rig
	var look: Basis = rig.global_basis.orthonormalized()
	look = look.rotated(look.x, rig.pitch)
	var wagon := _wagon.global_transform
	var ahead := wagon.basis.inverse() * -look.z
	var part := smoothstep(0.0, 1.0, _out)

	# Inside. She is a little aside from the middle of the picture, so that the window shows.
	var head := Vector3(_at.x, SEAT_HIGH + 0.50, _at.z)
	var eye_in := (head + Vector3(0.0, 0.06, -0.10) - ahead * NEAR).clamp(ROOM_LOW, ROOM_HIGH)
	# Outside, never nearer to the wagon than beside its steps.
	var head_out := Vector3(0.80 * _side, 1.50, LEAN_Z)
	var eye_out := head_out + Vector3(0.0, 0.05, -0.35) - ahead * FAR
	eye_out.x = _side * maxf(eye_out.x * _side, 1.02)
	eye_out.y = maxf(eye_out.y, 0.5)
	var eye := eye_in.lerp(eye_out, part)
	return Transform3D(look, wagon * eye)


func _process(_delta: float) -> void:
	if not _on:
		return
	if not _player.riding or _player._seat != _seat:
		let_go()
		return
	var rig: Node3D = _player.rig
	rig.camera.fov = lerpf(NEAR_FOV, FAR_FOV, smoothstep(0.0, 1.0, _out))
	# Right behind her head there is nothing to see but hair.
	var head: Vector3 = _wagon.global_transform * Vector3(_at.x, SEAT_HIGH + 0.5, _at.z)
	_player.girl.visible = _out > 0.3 or rig.camera.global_position.distance_to(head) > 0.42
