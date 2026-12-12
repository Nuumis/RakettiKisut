extends Node3D
## A shopkeeper cat, built from simple shapes. It sits, sways its tail, blinks,
## and turns its head to watch whoever comes close. It faces -Z.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")

## [lit, shade] colour pairs; set these before adding the cat to the world.
var fur: Array = Pal.GINGER
var belly: Array = Pal.CREAM
## True for a martian kitty, which has feelers.
var feelers := false
## Who the cat watches (the player).
var look_target: Node3D

var _head: Node3D
var _tail: Node3D
var _eyes: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _time := 0.0
var _next_blink := 2.5
var _next_twitch := 3.0


func _ready() -> void:
	var coat := Mat.pair(fur)
	var pale := Mat.pair(belly)
	var pink := Mat.pair(Pal.PINK)
	var dark := Mat.glow(Pal.COFFEE)
	_time = randf() * 10.0

	Build.sphere(self, 0.23, coat, Vector3(0.0, 0.25, 0.0), Vector3(1.0, 1.15, 0.95), 12)
	Build.sphere(self, 0.16, pale, Vector3(0.0, 0.24, -0.14), Vector3(0.85, 1.0, 0.5), 10)
	for side in [-1.0, 1.0]:
		Build.sphere(self, 0.055, coat, Vector3(0.09 * side, 0.045, -0.17), Vector3.ONE, 8)

	_tail = Build.pivot(self, Vector3(0.0, 0.1, 0.19), Vector3(40.0, 0.0, 0.0))
	Build.capsule(_tail, 0.04, 0.42, coat, Vector3(0.0, 0.2, 0.0))
	Build.sphere(_tail, 0.05, pale, Vector3(0.0, 0.41, 0.0), Vector3.ONE, 8)

	_head = Build.pivot(self, Vector3(0.0, 0.62, -0.02))
	Build.sphere(_head, 0.19, coat, Vector3.ZERO, Vector3.ONE, 12)
	Build.sphere(_head, 0.02, pink, Vector3(0.0, -0.02, -0.19), Vector3(1.3, 0.9, 0.7), 8)
	for side in [-1.0, 1.0]:
		Build.sphere(_head, 0.06, pale, Vector3(0.045 * side, -0.05, -0.16), Vector3(1.0, 0.8, 0.7), 8)
		var eye := Build.sphere(_head, 0.027, dark, Vector3(0.075 * side, 0.03, -0.172), Vector3(1.0, 1.2, 0.5), 8)
		eye.set_meta("keep", true)  # it blinks
		_eyes.append(eye)
		var ear := Build.pivot(_head, Vector3(0.1 * side, 0.14, 0.0), Vector3(0.0, 0.0, -18.0 * side))
		Build.cylinder(ear, 0.0, 0.075, 0.15, coat, Vector3(0.0, 0.065, 0.0), Vector3.ZERO, 8)
		Build.cylinder(ear, 0.0, 0.045, 0.1, pink, Vector3(0.0, 0.05, -0.028), Vector3.ZERO, 8)
		_ears.append(ear)
	if feelers:
		Critter.feelers(_head, Vector3(0.0, 0.15, -0.04), 0.38, coat, Color("ffe98a"))
	Build.bake(self)


func _process(delta: float) -> void:
	_time += delta
	_tail.rotation.z = sin(_time * 1.6) * 0.4

	# Watch the player when she is close, otherwise look straight ahead.
	var turn := 0.0
	if look_target != null:
		var local := to_local(look_target.global_position)
		if local.length() < 9.0:
			turn = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
	_head.rotation.y = lerp_angle(_head.rotation.y, turn, 1.0 - exp(-5.0 * delta))
	_head.rotation.z = sin(_time * 0.7) * 0.05

	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.0, 5.5)
		for eye in _eyes:
			var blink := create_tween()
			blink.tween_property(eye, "scale:y", 0.12, 0.06)
			blink.tween_property(eye, "scale:y", 1.2, 0.1)

	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(2.5, 6.0)
		var ear: Node3D = _ears.pick_random()
		var twitch := create_tween()
		twitch.tween_property(ear, "rotation:x", 0.4, 0.07)
		twitch.tween_property(ear, "rotation:x", 0.0, 0.16)
