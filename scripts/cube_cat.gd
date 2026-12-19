extends Node3D
## Palikka, the builder cat of the cube planet: a cat made of cubes, with a
## yellow helmet. It faces -Z and stands on this node's position. It looks at
## whoever comes near (story_cat.gd sets `watching` and `watch_point`), blinks,
## wags its tail and hops when it is happy.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

var watching := false
var watch_point := Vector3.ZERO

var _body: Node3D
var _head: Node3D
var _eyes: Node3D
var _tail: Node3D
var _time := randf() * 5.0
var _joy := 0.0


func _ready() -> void:
	var fur := Mat.pair(Pal.GINGER)
	var pale := Mat.pair(Pal.CREAM)
	var dark := Mat.pair(Pal.COFFEE_PAIR)
	var yellow := Mat.pair(Pal.YELLOW)
	_body = Build.pivot(self)
	Build.box(_body, Vector3(0.62, 0.6, 0.5), fur, Vector3(0.0, 0.44, 0.0))
	Build.box(_body, Vector3(0.42, 0.4, 0.04), pale, Vector3(0.0, 0.42, -0.26))
	for side: float in [-1.0, 1.0]:
		Build.box(_body, Vector3(0.22, 0.18, 0.26), fur, Vector3(0.17 * side, 0.09, -0.04))
		Build.box(_body, Vector3(0.16, 0.36, 0.2), fur, Vector3(0.39 * side, 0.48, -0.06), Vector3(-24.0, 0.0, 0.0))
		Build.box(_body, Vector3(0.18, 0.12, 0.22), pale, Vector3(0.39 * side, 0.3, -0.15), Vector3(-24.0, 0.0, 0.0))
	_tail = Build.pivot(_body, Vector3(0.0, 0.3, 0.26))
	Build.box(_tail, Vector3(0.12, 0.12, 0.36), fur, Vector3(0.0, 0.0, 0.16))
	Build.box(_tail, Vector3(0.12, 0.36, 0.12), fur, Vector3(0.0, 0.14, 0.34))
	Build.box(_tail, Vector3(0.13, 0.13, 0.13), pale, Vector3(0.0, 0.34, 0.34))
	_head = Build.pivot(_body, Vector3(0.0, 0.76, 0.0))
	Build.box(_head, Vector3(0.86, 0.66, 0.66), fur, Vector3(0.0, 0.32, 0.0))
	Build.box(_head, Vector3(0.4, 0.22, 0.06), pale, Vector3(0.0, 0.14, -0.34))
	Build.box(_head, Vector3(0.12, 0.08, 0.05), Mat.pair(Pal.ROSE), Vector3(0.0, 0.25, -0.37))
	for side: float in [-1.0, 1.0]:
		Build.box(_head, Vector3(0.1, 0.03, 0.02), dark, Vector3(0.05 * side, 0.12, -0.375))
		Build.box(_head, Vector3(0.13, 0.09, 0.02), Mat.pair(Pal.PINK), Vector3(0.3 * side, 0.18, -0.335))
		for k in 2:
			Build.box(_head, Vector3(0.24, 0.02, 0.02), dark, Vector3(0.5 * side, 0.2 - 0.07 * k, -0.3), Vector3(0.0, 0.0, (8.0 - 14.0 * k) * side))
		# Ears like little stairs.
		Build.box(_head, Vector3(0.26, 0.14, 0.2), fur, Vector3(0.29 * side, 0.7, 0.04))
		Build.box(_head, Vector3(0.14, 0.12, 0.2), fur, Vector3(0.31 * side, 0.83, 0.04))
	_eyes = Build.pivot(_head, Vector3(0.0, 0.36, -0.335))
	for side: float in [-1.0, 1.0]:
		Build.box(_eyes, Vector3(0.13, 0.18, 0.02), dark, Vector3(0.22 * side, 0.0, 0.0))
		Build.box(_eyes, Vector3(0.05, 0.06, 0.02), Mat.pair(Pal.WHITE), Vector3(0.22 * side + 0.03, 0.045, -0.008))
	# The helmet sits between the ears.
	Build.box(_head, Vector3(0.36, 0.2, 0.46), yellow, Vector3(0.0, 0.75, 0.02))
	Build.box(_head, Vector3(0.1, 0.06, 0.48), Mat.pair(Pal.WHITE), Vector3(0.0, 0.87, 0.02))
	Build.box(_head, Vector3(0.4, 0.05, 0.62), yellow, Vector3(0.0, 0.66, -0.03))
	Build.bake(_body)


func cheer() -> void:
	_joy = 1.6


func _process(delta: float) -> void:
	_time += delta
	_joy = maxf(0.0, _joy - delta)
	_body.position.y = absf(sin(_joy * 8.0)) * 0.35 if _joy > 0.0 else 0.0
	_body.scale = Vector3(1.0, 1.0 + 0.012 * sin(_time * 2.4), 1.0)
	_tail.rotation = Vector3(0.0, sin(_time * 2.0) * 0.4, 0.0)
	_eyes.scale.y = 0.12 if fmod(_time, 4.1) < 0.12 else 1.0
	var want := Vector3(0.0, sin(_time * 0.4) * 0.3, 0.0)
	if watching:
		var at := to_local(watch_point) - Vector3(0.0, 1.1, 0.0)
		want = Vector3(clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.3, 0.4), clampf(atan2(-at.x, -at.z), -1.0, 1.0), 0.0)
	_head.rotation = _head.rotation.lerp(want, 1.0 - exp(-6.0 * delta))
