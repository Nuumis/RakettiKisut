extends Node3D
## A board on two ropes under the bough of a big tree. E: she sits down on it, and it begins to swing by itself, higher and
## higher. Jump: she lets go and flies. E again: she gets off.
## Zero is on the ground below the middle of the board; it swings along Z, and she looks along -Z.
##
##     var swing := TreeSwing.new()
##     swing.transform = ...
##     swing.ties = [here, there]        # where the ropes are tied, in its own frame: the left one, the right one
##     world.add_part(swing, "TreeSwing")

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const ROPE := [Color("e2c992"), Color("b1915f")]
const LOW := 0.50        # how high the board hangs
const HIGHEST := 0.74    # how far it swings at most (radians), and how soon
const PUMP := 0.13
const GRAVITY := 17.0
const HALF := 0.27       # from the middle of the board to a rope

## Set by add_part().
var world
var ties: Array[Vector3] = [Vector3(-0.3, 3.2, 0.0), Vector3(0.3, 3.2, 0.0)]

var _pivot: Node3D
var _seat: Node3D
var _ropes: Array[Node3D] = []
var _long := 2.7
var _amount := 0.0
var _phase := 0.0
var _riding := false


func _ready() -> void:
	add_to_group("interactable")
	process_physics_priority = -10  # (it moves before she copies it)
	var rope := Mat.pair(ROPE)
	var high := (ties[0].y + ties[1].y) * 0.5
	_long = high - LOW
	_pivot = Build.pivot(self, Vector3(0.0, high, 0.0))
	Build.box(_pivot, Vector3(0.70, 0.045, 0.26), Mat.pair(Pal.WOOD), Vector3(0.0, -_long, 0.0))
	for side in 2:
		var knot := Vector3((side * 2 - 1) * HALF, -_long, 0.0)
		Build.cylinder(_pivot, 0.032, 0.026, 0.07, rope, knot + Vector3.DOWN * 0.05, Vector3.ZERO, 6)
		# A few turns round the bough.
		Build.cylinder(self, 0.030, 0.034, 0.16, rope, ties[side] + Vector3.UP * 0.02, Vector3.ZERO, 6)
		_ropes.append(Build.pivot(self, ties[side]))
		Build.cylinder(_ropes[side], 0.017, 0.017, 1.0, rope, Vector3.DOWN * 0.5, Vector3.ZERO, 5)
	_seat = Build.pivot(_pivot, Vector3(0.0, -_long + 0.03, 0.0))
	_hang()


func reach_distance(from: Vector3) -> float:
	return -1.0 if _riding else from.distance_to(to_global(Vector3(0.0, 0.3, 0.0))) * 0.95


func prompt() -> String:
	return "[E]  Pois keinusta" if _riding else "[E]  Istu keinuun"  # ("Keinu" is the one of the playground: dev.gd looks for it by that word)


func interact(_who: Node) -> void:
	if _riding:
		_riding = false
		var spot := to_global(Vector3(0.0, 0.0, -1.15)).normalized()
		world.player.leave(spot, to_global(Vector3(0.0, 0.0, -3.0)).normalized())
		return
	_riding = true
	_amount = maxf(_amount, 0.06)
	world.player.board(_seat)
	Sfx.play("blip")


func _physics_process(delta: float) -> void:
	if _riding and not world.player.riding:
		_riding = false  # (something else took her off)
	if not _riding and _amount <= 0.0:
		return
	var speed := sqrt(GRAVITY / _long)
	_amount = move_toward(_amount, HIGHEST if _riding else 0.0, (PUMP if _riding else 0.12) * delta)
	_phase = fmod(_phase + speed * delta, TAU)
	_pivot.rotation.x = _amount * sin(_phase)
	_hang()
	if _riding and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
		_let_go(speed)


## The ropes run from the bough to the board, wherever it is.
func _hang() -> void:
	for side in 2:
		var end := _pivot.transform * Vector3((side * 2 - 1) * HALF, -_long, 0.0)
		var way := ties[side] - end
		var along := way.normalized()
		var across := along.cross(Vector3.BACK).normalized()
		_ropes[side].transform = Transform3D(Basis(across, along * way.length(), across.cross(along)), ties[side])


## She flies off the way the board is moving at that moment.
func _let_go(speed: float) -> void:
	var angle := _pivot.rotation.x
	var turning := _amount * speed * cos(_phase)
	var along := _pivot.global_basis * Vector3(0.0, sin(angle), -cos(angle)) * _long * turning
	var up: Vector3 = world.player.global_position.normalized()
	_riding = false
	world.player.launch(along * 1.3 + up * 5.6 - global_basis.z * 2.4)
	Sfx.play("jump", -2.0, 1.2)
