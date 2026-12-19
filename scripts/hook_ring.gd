extends Node3D
## A golden ring under a balloon. The grappling hook takes hold of it, and it
## throws her on, up and forward (hook.gd).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

var _time := randf() * 10.0
var _jolt := 0.0
var _shape: Node3D


func _ready() -> void:
	add_to_group("hook_ring")
	_shape = Build.pivot(self)
	var gold := Mat.cel(Color("ffd75a"), Color("d8982c"))
	Build.torus(_shape, 0.36, 0.5, gold, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	Build.torus(_shape, 0.36, 0.5, gold, Vector3.ZERO, Vector3(90.0, 90.0, 0.0))
	Build.cylinder(_shape, 0.02, 0.02, 1.1, Mat.pair(Pal.WHITE), Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 5)
	# The balloon is a cat's head.
	var red := Mat.cel(Color("f2606c"), Color("c03a52"))
	Build.sphere(_shape, 0.62, red, Vector3(0.0, 2.1, 0.0), Vector3(1.05, 1.0, 1.0), 16)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(_shape, 0.0, 0.2, 0.36, red, Vector3(0.34 * side, 2.68, 0.0), Vector3(0.0, 0.0, -24.0 * side), 8)
	Build.cylinder(_shape, 0.0, 0.09, 0.14, red, Vector3(0.0, 1.46, 0.0), Vector3.ZERO, 6)
	Build.bake(_shape)


## She has been here.
func pulled() -> void:
	_jolt = 1.0
	Sfx.play("chime", -8.0, 1.3)


func _process(delta: float) -> void:
	_time += delta
	_jolt = move_toward(_jolt, 0.0, delta * 0.9)
	_shape.position.y = sin(_time * 1.4) * 0.12 - sin(_jolt * 12.0) * _jolt * 0.35
	_shape.rotation.y = _time * 0.5
