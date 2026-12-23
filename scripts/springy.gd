extends Node3D
## Something soft to jump on: hay, a jelly, a cushion. She bounces like on the trampoline of the park but lower, and it
## gives way under her and comes up again a little too far. What is under `moving` is squashed; its foot is on the ground.
##
##     var soft := Springy.new()
##     soft.world = world
##     soft.size = Vector3(1.3, 0.8, 1.6)            # how big it is; she lands a little below its top
##     soft.moving.add_child(mesh)
##     add_child(soft)

const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

var world  # may be missing (in the studio)
var size := Vector3(1.2, 0.8, 1.2)
## How high she bounces, against the trampoline of the park (1).
var bounce := 0.85
## How stiff it is and how soon it is still again: hay settles at once, a jelly wobbles.
var stiff := 150.0
var still := 9.0
var give := 1.0
## What one hears, and the colours of the bits that fly out of it (none: nothing flies).
var sound := "hay"
var pitch := 1.0
var bits: Array = []
var moving := Node3D.new()

var _pressed := 0.0
var _speed := 0.0
var _falling := 0.0


func _ready() -> void:
	add_child(moving)
	var body := StaticBody3D.new()
	body.add_to_group("trampoline")
	body.set_meta("bounce", bounce)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y * 0.8, size.z)
	shape.shape = box
	shape.position.y = size.y * 0.4
	body.add_child(shape)
	add_child(body)


## Pushes it down as if somebody had landed on it, `hard` from 0 to 1.
func press(hard: float) -> void:
	_speed = give * lerpf(3.0, 9.0, clampf(hard, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if world == null or world.player == null:
		return
	var girl: CharacterBody3D = world.player
	if girl.global_position.distance_squared_to(global_position) > 900.0:
		return
	var at := to_local(girl.global_position)
	var rising: float = girl.velocity.dot(global_basis.y.normalized())
	var over := absf(at.x) < size.x * 0.5 + 0.3 and absf(at.z) < size.z * 0.5 + 0.3 and at.y > size.y * 0.4 and at.y < size.y + 0.7
	if over and rising > 3.0 and _falling < -1.0:
		press(-_falling / 12.0)
		Sfx.play(sound, -5.0, pitch * randf_range(0.93, 1.07))
		var up := global_basis.y.normalized()
		for i in (7 if bits.size() > 0 else 0):
			var a := i * TAU / 7.0 + randf() * 0.6
			var way := global_basis * Vector3(cos(a) * size.x, 0.0, sin(a) * size.z) * 0.4
			var from := global_position + up * size.y * 0.8 + way * 0.6
			Puffs._fly(self, from, from + way + up * randf_range(0.2, 0.7), randf_range(0.035, 0.06), Mat.pair(bits), 0.5)
	_falling = rising if over else 0.0
	if _pressed == 0.0 and _speed == 0.0:
		return
	_speed += (-stiff * _pressed - still * _speed) * delta
	_pressed += _speed * delta
	if absf(_pressed) < 0.002 and absf(_speed) < 0.03:
		_pressed = 0.0
		_speed = 0.0
	moving.scale = Vector3(1.0 + 0.45 * _pressed, maxf(0.35, 1.0 - _pressed), 1.0 + 0.45 * _pressed)
