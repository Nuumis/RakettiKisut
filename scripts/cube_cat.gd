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
var _ears: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _time := randf() * 5.0
var _joy := 0.0


func _ready() -> void:
	var fur := Mat.pair(Pal.GINGER)
	var band := Mat.pair([Color("c06a3a"), Color("98502c")])
	var pale := Mat.pair(Pal.CREAM)
	var dark := Mat.pair(Pal.COFFEE_PAIR)
	var yellow := Mat.pair(Pal.YELLOW)
	var pink := Mat.pair(Pal.PINK)
	_body = Build.pivot(self)
	# Sitting: a broad rump, a chest on top of it, and the front legs straight down.
	Build.box(_body, Vector3(0.70, 0.36, 0.60), fur, Vector3(0.0, 0.20, 0.08))
	Build.box(_body, Vector3(0.58, 0.40, 0.46), fur, Vector3(0.0, 0.56, 0.0))
	Build.box(_body, Vector3(0.34, 0.30, 0.06), pale, Vector3(0.0, 0.56, -0.24))
	Build.box(_body, Vector3(0.18, 0.10, 0.05), pale, Vector3(0.0, 0.36, -0.235))
	for side: float in [-1.0, 1.0]:
		Build.box(_body, Vector3(0.17, 0.40, 0.18), fur, Vector3(0.155 * side, 0.26, -0.24))
		Build.box(_body, Vector3(0.20, 0.11, 0.27), pale, Vector3(0.155 * side, 0.055, -0.29))
		Build.box(_body, Vector3(0.15, 0.30, 0.40), fur, Vector3(0.39 * side, 0.18, 0.08))
		Build.box(_body, Vector3(0.17, 0.10, 0.26), pale, Vector3(0.40 * side, 0.05, -0.19))
		for k in 2:
			Build.box(_body, Vector3(0.06, 0.07, 0.30 - 0.08 * k), band, Vector3(0.275 * side, 0.62 - 0.14 * k, 0.06))
	for k in 3:
		Build.box(_body, Vector3(0.44 - 0.08 * k, 0.07, 0.05), band, Vector3(0.0, 0.68 - 0.14 * k, 0.215))

	# The tail is a row of cubes that follow each other.
	var at := Vector3(0.0, 0.14, 0.36)
	var from := _body
	for k in 5:
		var joint := Build.pivot(from, at)
		Build.box(joint, Vector3.ONE * (0.17 - 0.008 * k), pale if k == 4 else (band if k % 2 == 1 else fur), Vector3(0.0, 0.0, 0.07) if k < 2 else Vector3(0.0, 0.07, 0.0))
		at = Vector3(0.0, 0.0, 0.15) if k < 1 else (Vector3(0.0, 0.02, 0.15) if k == 1 else Vector3(0.0, 0.15, 0.0))
		_tail.append(joint)
		from = joint

	_head = Build.pivot(_body, Vector3(0.0, 0.76, 0.0))
	Build.box(_head, Vector3(0.84, 0.62, 0.64), fur, Vector3(0.0, 0.34, 0.0))
	Build.box(_head, Vector3(0.96, 0.30, 0.50), fur, Vector3(0.0, 0.21, 0.0))
	for side: float in [-1.0, 1.0]:
		# A muzzle of two pads, whiskers, and stripes on cheek and forehead.
		Build.box(_head, Vector3(0.17, 0.15, 0.10), pale, Vector3(0.087 * side, 0.135, -0.355))
		Build.box(_head, Vector3(0.12, 0.025, 0.02), dark, Vector3(0.087 * side, 0.072, -0.40))
		Build.box(_head, Vector3(0.10, 0.07, 0.02), pink, Vector3(0.325 * side, 0.125, -0.325))
		for k in 2:
			Build.box(_head, Vector3(0.24, 0.016, 0.016), dark, Vector3(0.52 * side, 0.17 - 0.07 * k, -0.27), Vector3(0.0, 0.0, (8.0 - 16.0 * k) * side))
			Build.box(_head, Vector3(0.05, 0.05, 0.30), band, Vector3(0.465 * side, 0.30 - 0.11 * k, 0.06))
		Build.box(_head, Vector3(0.06, 0.12, 0.03), band, Vector3(0.13 * side, 0.585, -0.315))
		# Ears like little stairs.
		var ear := Build.pivot(_head, Vector3(0.295 * side, 0.64, 0.04))
		Build.box(ear, Vector3(0.28, 0.15, 0.16), fur, Vector3(0.0, 0.06, 0.0))
		Build.box(ear, Vector3(0.18, 0.12, 0.16), fur, Vector3(0.03 * side, 0.19, 0.0))
		Build.box(ear, Vector3(0.09, 0.09, 0.16), fur, Vector3(0.055 * side, 0.29, 0.0))
		Build.box(ear, Vector3(0.16, 0.10, 0.03), pink, Vector3(0.01 * side, 0.07, -0.075))
		Build.box(ear, Vector3(0.09, 0.10, 0.03), pink, Vector3(0.03 * side, 0.17, -0.075))
		_ears.append(ear)
	Build.box(_head, Vector3(0.14, 0.08, 0.10), pale, Vector3(0.0, 0.045, -0.33))
	Build.box(_head, Vector3(0.025, 0.06, 0.02), dark, Vector3(0.0, 0.135, -0.402))
	Build.box(_head, Vector3(0.12, 0.05, 0.05), Mat.pair(Pal.ROSE), Vector3(0.0, 0.215, -0.39))
	Build.box(_head, Vector3(0.07, 0.04, 0.05), Mat.pair(Pal.ROSE), Vector3(0.0, 0.18, -0.39))
	_eyes = Build.pivot(_head, Vector3(0.0, 0.345, -0.325))
	for side: float in [-1.0, 1.0]:
		Build.box(_eyes, Vector3(0.23, 0.27, 0.02), dark, Vector3(0.225 * side, 0.0, 0.0))
		Build.box(_eyes, Vector3(0.18, 0.22, 0.02), Mat.pair([Color("a9cf6a"), Color("7aa04a")]), Vector3(0.225 * side, -0.01, -0.006))
		Build.box(_eyes, Vector3(0.10, 0.19, 0.02), dark, Vector3(0.215 * side, -0.005, -0.012))
		Build.box(_eyes, Vector3(0.06, 0.07, 0.02), Mat.pair(Pal.WHITE), Vector3(0.225 * side + 0.035, 0.045, -0.018))
	# The helmet sits between the ears.
	Build.box(_head, Vector3(0.32, 0.18, 0.46), yellow, Vector3(0.0, 0.74, 0.02))
	Build.box(_head, Vector3(0.1, 0.06, 0.48), Mat.pair(Pal.WHITE), Vector3(0.0, 0.85, 0.02))
	Build.box(_head, Vector3(0.36, 0.05, 0.66), yellow, Vector3(0.0, 0.665, -0.05))
	Build.bake(_body)


func cheer() -> void:
	_joy = 1.6


func _process(delta: float) -> void:
	_time += delta
	_joy = maxf(0.0, _joy - delta)
	_body.position.y = absf(sin(_joy * 8.0)) * 0.35 if _joy > 0.0 else 0.0
	_body.scale = Vector3(1.0, 1.0 + 0.012 * sin(_time * 2.4), 1.0)
	for k in _tail.size():
		# Flat on the ground it swings sideways; the end that stands up leans with it.
		var sway := sin(_time * 2.0 - k * 0.5) * 0.22
		_tail[k].rotation = Vector3(0.0, sway, 0.0) if k < 2 else Vector3(0.0, 0.0, -sway)
	var blinks := fmod(_time, 4.1) < 0.12 or _joy > 0.0
	_eyes.scale.y = 0.14 if blinks else 1.0
	for k in 2:
		# Now and then an ear twitches.
		_ears[k].rotation.x = -0.35 * maxf(0.0, sin(_time * 14.0)) if fmod(_time + k * 2.3, 5.3) < 0.4 else 0.0
	var want := Vector3(0.0, sin(_time * 0.4) * 0.3, 0.0)
	if watching:
		var at := to_local(watch_point) - Vector3(0.0, 1.1, 0.0)
		want = Vector3(clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.3, 0.4), clampf(atan2(-at.x, -at.z), -1.0, 1.0), 0.0)
	_head.rotation = _head.rotation.lerp(want, 1.0 - exp(-6.0 * delta))
