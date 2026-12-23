extends "res://scripts/playground/act.gd"
## She holds an apple or a carrot out to a pony: she steps in front of it, stretches her hand out, it sniffs, takes it and
## munches, and she strokes its brow. pony.gd uses it.

const Decor := preload("res://scripts/decor.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

const HIGH := 0.60
const LONG := 3.4

var pony
var _id := "apple"
var _own_one := false  # out of her own bag
var _walk := 0.4
var _place := Transform3D.IDENTITY
var _eaten := false
var _munched := false
var _far := 0.0


func give(id: String, from_bag: bool) -> void:
	_id = id
	_own_one = from_bag
	_eaten = false
	_munched = false
	_far = pony.critter.own.reach_to(HIGH) + 0.36
	begin()
	_place = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -_far))
	_walk = walk_time(_place.origin) + 0.1
	player().girl.hold_thing(Decor.held(_id))
	show_round(func() -> Array: return [Vector3(0.0, 0.1, -_far * 0.62), -72.0, 2.5, 0.75, Vector3(0.0, 0.52, 0.0)], 1.1)


func _act(delta: float) -> void:
	if time < _walk:
		walk_to(_place, time / _walk, delta)
		return
	var t := time - _walk
	seat.transform = seat.transform.interpolate_with(_place, 1.0 - exp(-12.0 * delta))
	var mouth := Vector3(0.0, HIGH, -_far + 0.36)
	body.head_goal = Vector3(0.05, 0.0, 0.0)
	if t < 1.9:
		# Her right hand with the apple; it is the pony's left, looking at each other.
		body.want([0.05, 0.05, 0.12, 0.12, 0.1, 1.25, 0.2, 0.05, 0.25, 0.3, 0.02, -0.08])
		hold(1.0, mouth + Vector3(0.0, -0.05 + 0.01 * sin(t * 5.0), -0.03))
		if t > 0.25 and not _munched:
			_munched = true
			pony.critter.own.begin("munch")
		if t > 1.15 and not _eaten:
			_eaten = true
			player().girl.hold_thing(null)
			if _own_one:
				Game.consume(_id)
			Sfx.play("crunch" if Sfx.has_sound("crunch") else "blip", -8.0)
	else:
		# And then its brow is stroked.
		var s := 0.5 + 0.5 * sin(t * 4.2)
		var brow: Vector3 = (global_transform.affine_inverse() * (pony.critter.own.brow(s) as Transform3D)).origin
		body.want([0.05, 0.05, 0.1, 0.1, 0.15, 1.5, 0.2, 0.1, 0.3, 0.2, 0.03, -0.12])
		hold(1.0, brow + Vector3(0.0, 0.02, -0.02))
		body.laugh = true
		pony.critter.own.stroked = 1.0
		if t - delta < 2.0 and t >= 2.0:
			pony.critter.own.begin("petted")
			Wildlife.heart(world, pony.critter.global_position + pony.global_basis * Vector3(0.0, 1.25, -0.5), pony.global_basis.y)
			Sfx.play("neigh", -9.0, 1.1)
	if t > LONG or (t > 2.2 and Input.is_action_just_pressed("interact")):
		let_go(global_basis * Vector3(0.0, 0.0, -0.4))


func _stopped() -> void:
	player().girl.hold_thing(null)
	pony.critter.own.stroked = 0.0
	pony.fed(_eaten)
