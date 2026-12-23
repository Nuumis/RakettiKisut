extends Node3D
## A place to sit down: a stool, a bench, a rocking chair ("[E]  Istu"). It stands on the floor, -Z is the way she
## will face. She gets up with the same button, or hops off with a jump.
##
##     var seat := Seat.new()
##     seat.world = world
##     seat.high = 0.42                      # how high she sits (metres)
##     seat.position = ...
##     house.add_child(seat)
##
## What is put under `moving` moves with her: a rocking chair (`rocks`) or the cushion of a stool that turns to and fro
## a little when she sits down on it (`turns`).

var world  # may be missing (in the studio)
var high := 0.3
## From how near it is offered (metres from the place to her feet).
var near := 1.05
## How far it rocks when she sits on it (radians), on runners `runner` metres round; 0: it does not.
var rocks := 0.0
var runner := 0.7
## True for a stool whose seat turns.
var turns := false
## Where she stands when she gets up, from here.
var off := Vector3(0.0, 0.0, -0.62)
var moving := Node3D.new()

var _seat := Node3D.new()
var _on := false
var _amount := 0.012
var _phase := 0.0
var _spin := 0.0
var _spinning := 0.0


func _ready() -> void:
	add_to_group("interactable")
	process_physics_priority = -10  # move the seat before she copies it
	add_child(moving)
	moving.add_child(_seat)
	_seat.position = Vector3(0.0, high, 0.0)


## Less than nothing while she sits on it, so that the button stays ours; otherwise it is offered only from quite near.
func reach_distance(from: Vector3) -> float:
	if _on:
		return -1.0
	var at := to_local(from)
	if absf(at.y) > 0.8:
		return INF
	return at.length() * 2.3 / near


func prompt() -> String:
	return "[E]  Nouse" if _on else "[E]  Istu"


func interact(_who: Node) -> void:
	if _on:
		_stand_up()
		return
	_on = true
	_spinning = 2.4
	_amount = maxf(_amount, rocks * 0.6)
	world.player.board(_seat)
	Sfx.play("blip", -4.0)


func _stand_up() -> void:
	_on = false
	var girl: Node3D = world.player
	var to := global_transform * Transform3D(Basis.IDENTITY, off + Vector3(0.0, 0.04, 0.0))
	girl.leave(to.origin.normalized(), to * Vector3(0.0, 0.0, -1.0))
	girl.global_transform = to.orthonormalized()
	girl.facing = -girl.global_basis.z
	Sfx.play("blip", -4.0, 0.8)


func _physics_process(delta: float) -> void:
	if world == null or world.player == null:
		return
	if _on:
		if not world.player.riding:
			_on = false  # something else took her off
		elif not Game.input_blocked() and Input.is_action_just_pressed("jump"):
			_on = false
			var up: Vector3 = global_basis.y.normalized()
			world.player.global_position += up * 0.12
			world.player.launch(up * 5.2 - global_basis.z.normalized() * 2.4)
			Sfx.play("jump", -4.0, 1.15)
	elif global_position.distance_squared_to(world.player.global_position) > 900.0:
		return
	if rocks > 0.0:
		_amount = move_toward(_amount, rocks if _on else 0.012, delta * (0.05 if _on else 0.03))
		_phase += delta * 2.6
		var a := _amount * sin(_phase)
		moving.rotation.x = a
		moving.position.z = runner * a
	if turns:
		# Round it goes a little too far and comes back.
		_spinning = move_toward(_spinning, 0.0, delta * 2.0) if _on else 0.0
		_spin = 0.32 * sin(_spinning * 5.0) * _spinning / 2.4
		moving.rotation.y = _spin
