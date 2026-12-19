extends Node3D
## A little Christmas elf (joulutonttu): a tall red hat pulled down to its round
## nose, a big white beard and a green coat. It sways a little, hops when it is
## glad, and turns toward her. StoryCat uses it in place of a cat (see `model`
## there).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## Set by StoryCat.
var watching := false
var watch_point := Vector3.ZERO

var _body: Node3D
var _tip: Node3D
var _arms: Array[Node3D] = []
var _time := randf() * 10.0
var _joy := 0.0
var _turn := 0.0


func _ready() -> void:
	var red := Mat.pair(Pal.RED)
	var white := Mat.pair(Pal.WHITE)
	var green := Mat.pair(Pal.LEAF)
	var dark := Mat.pair(Pal.DARK)
	_body = Build.pivot(self)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_body, 0.1, dark, Vector3(0.1 * side, 0.06, -0.04), Vector3(0.95, 0.75, 1.5), 12)
	# The coat, with a white hem and a belt.
	Build.lathe(_body, [Vector3(0.09, 0.62, 0.0), Vector3(0.17, 0.55, 0.0), Vector3(0.23, 0.36, 0.0), Vector3(0.28, 0.14, 0.0), Vector3(0.2, 0.1, 0.0)], green, Vector3.ZERO, Vector3.ZERO, 24)
	Build.lathe(_body, [Vector3(0.262, 0.19, 0.0), Vector3(0.3, 0.17, 0.0), Vector3(0.308, 0.12, 0.0), Vector3(0.27, 0.09, 0.0)], white, Vector3.ZERO, Vector3.ZERO, 24)
	Build.lathe(_body, [Vector3(0.222, 0.39, 0.0), Vector3(0.244, 0.38, 0.0), Vector3(0.252, 0.33, 0.0), Vector3(0.238, 0.31, 0.0)], dark, Vector3.ZERO, Vector3.ZERO, 24)
	Build.box(_body, Vector3(0.09, 0.075, 0.02), Mat.pair(Pal.YELLOW), Vector3(0.0, 0.35, -0.252))
	# The beard: soft locks side by side, and a round nose over it.
	for k in 7:
		var a := (k - 3) * 0.3
		var long := 0.34 - absf(k - 3) * 0.045
		Build.rope(_body, [Vector3(sin(a) * 0.13, 0.66, -cos(a) * 0.13), Vector3(sin(a) * 0.2, 0.6, -cos(a) * 0.21), Vector3(sin(a) * 0.17, 0.7 - long, -cos(a) * 0.26), Vector3(sin(a) * 0.1, 0.62 - long, -cos(a) * 0.26)],
				[0.05, 0.07, 0.055, 0.02], white, 9)
	Build.sphere(_body, 0.13, Mat.pair(Pal.SKIN), Vector3(0.0, 0.69, 0.0), Vector3(1.1, 0.8, 1.0), 14)
	Build.sphere(_body, 0.062, Mat.pair([Color("f7b49a"), Color("dc8672")]), Vector3(0.0, 0.69, -0.2), Vector3(1.1, 1.0, 1.0), 12)
	# The hat: a fluffy edge and a long soft tip with a bell.
	for k in 14:
		var a := k * TAU / 14.0
		Build.sphere(_body, 0.058, white, Vector3(sin(a) * 0.16, 0.765, cos(a) * 0.16), Vector3.ONE, 9)
	Build.rope(_body, [Vector3(0.0, 0.74, 0.0), Vector3(0.0, 0.88, 0.0), Vector3(0.01, 1.02, 0.02), Vector3(0.04, 1.14, 0.03)], [0.185, 0.155, 0.11, 0.075], red, 16)
	_tip = Build.pivot(_body, Vector3(0.04, 1.14, 0.03))
	Build.rope(_tip, [Vector3.ZERO, Vector3(0.07, 0.07, 0.01), Vector3(0.15, 0.04, 0.02), Vector3(0.19, -0.05, 0.02)], [0.075, 0.058, 0.04, 0.026], red, 12)
	Build.sphere(_tip, 0.045, Mat.pair(Pal.YELLOW), Vector3(0.2, -0.09, 0.02), Vector3.ONE, 10)
	for side: float in [-1.0, 1.0]:
		var arm := Build.pivot(_body, Vector3(0.16 * side, 0.54, -0.02), Vector3(0.0, 0.0, 24.0 * side))
		Build.capsule(arm, 0.055, 0.26, green, Vector3(0.0, -0.1, 0.0))
		Build.sphere(arm, 0.058, white, Vector3(0.0, -0.21, 0.0), Vector3(1.05, 0.6, 1.05), 9)
		Build.sphere(arm, 0.062, red, Vector3(0.0, -0.265, -0.01), Vector3(0.9, 1.1, 1.0), 9)
		_arms.append(arm)
	Build.bake(_body)


func wiggle() -> void:
	_joy = 1.0


func _process(delta: float) -> void:
	_time += delta
	_joy = move_toward(_joy, 0.0, delta * 0.5)
	var hop := absf(sin(_time * 9.0)) * _joy
	_body.position.y = hop * 0.16
	_body.scale = Vector3(1.0 - 0.02 * sin(_time * 2.0), 1.0 + 0.025 * sin(_time * 2.0), 1.0 - 0.02 * sin(_time * 2.0))
	_tip.rotation.z = 0.12 * sin(_time * 2.0) - hop * 0.3
	_arms[0].rotation.z = deg_to_rad(-24.0) - _joy * (1.6 + 0.4 * sin(_time * 14.0))
	_arms[1].rotation.z = deg_to_rad(24.0) + _joy * (1.6 + 0.4 * sin(_time * 14.0))
	var toward := 0.0
	if watching:
		var at := to_local(watch_point)
		toward = clampf(atan2(-at.x, -at.z), -1.2, 1.2)
	_turn = lerpf(_turn, toward, minf(1.0, 5.0 * delta))
	_body.rotation.y = _turn
