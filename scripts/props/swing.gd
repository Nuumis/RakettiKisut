extends Node3D
## Something that hangs and swings while she sits on it: a garden swing, a hammock. The model
## and the seat (rest.gd) hang under this node; zero is what it hangs from.

const Rest := preload("res://scripts/props/rest.gd")

var rest: Rest
## The rope it turns round, and how far it swings, in radians.
var axis := Vector3.RIGHT
var far := 0.21
## Seconds there and back.
var seconds := 2.7

var _much := 0.0
var _time := 0.0
var _side := 1.0


func _ready() -> void:
	process_physics_priority = -12
	set_physics_process(false)
	rest.sat.connect(func(_seat: int) -> void:
		if _much <= 0.0:
			_time = 0.0
		set_physics_process(true))


func _physics_process(delta: float) -> void:
	var used := rest.in_use()
	_much = move_toward(_much, far if used else 0.0, delta * far * (0.36 if used else 0.24))
	_time += delta
	var much := smoothstep(0.0, 1.0, _much / far) * far
	var through := sin(_time * TAU / seconds)
	rest.beat = through * much / far
	rotation = axis * through * much
	# The ropes creak a little at the end of each swing.
	var side := signf(cos(_time * TAU / seconds))
	if side != _side:
		_side = side
		if used and much > far * 0.6:
			Sfx.play("creak", -25.0, randf_range(0.78, 0.9) if side > 0.0 else randf_range(0.9, 1.02))
	if not used and _much <= 0.0:
		rotation = Vector3.ZERO
		set_physics_process(false)
