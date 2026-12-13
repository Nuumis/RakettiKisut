extends Node3D
## A monkey of the jungle planet (Viidakkoplaneetta), built from simple shapes
## and moved in code. It faces -Z and its feet, or what it sits on, are at this
## node's position. Set `coat` and `pose` before adding it.
##
## The wild ones that stroll about are critters (critter.gd) that borrow their
## body from here; the ones that talk, and the ones that race on dirt bikes
## (bike_track.gd), are made of this.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Voices := preload("res://scripts/voices.gd")

## Each coat: [fur, face and tummy].
const COATS := [
	[[Color("a06a42"), Color("71462c")], [Color("f6d9b4"), Color("d3ad86")]],
	[[Color("6b4a3c"), Color("472e26")], [Color("eec6a0"), Color("c69a76")]],
	[[Color("e0a14e"), Color("b07434")], [Color("fdebc8"), Color("dcc096")]],
	[[Color("8a8f9c"), Color("5f6470")], [Color("f4e0d0"), Color("cfb4a4")]],
	[[Color("c4693e"), Color("8e452b")], [Color("fbdcbc"), Color("d8ae8c")]],
]

var coat := 0
## "sit" on the ground, "ride" with its hands on the handlebars, or "hug" (the
## little one that holds on to somebody's back).
var pose := "sit"
## True makes it turn its head toward `watch_point` (a point in the world).
var watching := false
var watch_point := Vector3.ZERO
## Whose voice it has (voices.gd).
var voice := "Apina"
## A racer leans its head into the turns.
var lean := 0.0

var _joints := {}
var _bubble: Label3D
var _pop: Tween
var _say_left := 0.0
var _joy := 0.0
var _time := randf() * 10.0


func _ready() -> void:
	_joints = body(self, coat, pose)
	Build.bake(self)
	_bubble = Label3D.new()
	_bubble.font_size = 56
	_bubble.pixel_size = 0.006
	_bubble.modulate = Pal.COFFEE
	_bubble.outline_size = 16
	_bubble.outline_modulate = Pal.WHITE[0]
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.position = Vector3(0.0, 1.15, 0.0)
	_bubble.visible = false
	add_child(_bubble)


## A few words over its head.
func say(text: String, seconds := 1.6) -> void:
	var words := Voices.find(voice, text)
	var camera := get_viewport().get_camera_3d()
	if words != null and camera != null:
		# Each has its own voice, a little higher or lower than the others.
		Sfx.call_out(self, words, camera.global_position.distance_to(global_position), Voices.pitch(voice) * (0.92 + 0.04 * (get_instance_id() / 64 % 5)))
	_bubble.text = text
	_bubble.visible = true
	_say_left = seconds
	_joy = 1.0
	if _pop != null:
		_pop.kill()
	_bubble.scale = Vector3.ONE * 0.5
	_pop = create_tween()
	_pop.tween_property(_bubble, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Both arms up in the air for a moment.
func cheer() -> void:
	_joy = 1.6


func _process(delta: float) -> void:
	_time += delta
	_joy = move_toward(_joy, 0.0, delta)
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_bubble.visible = false
	var up := smoothstep(0.0, 0.35, _joy)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var arm: Node3D = _joints["arms"][i]
		var rest: Vector3 = _joints["arm_rest"]
		var waving := Vector3(2.7 + sin(_time * 14.0 + i) * 0.25, 0.0, 0.25 * side)
		# On a bike one hand stays on the handlebars.
		arm.rotation = Vector3(rest.x, 0.0, rest.z * side).lerp(waving, up if pose != "ride" or i == 1 else 0.0)
	(_joints["tail"] as Node3D).rotation = Vector3(sin(_time * 1.9) * 0.12, sin(_time * 1.3) * 0.35, 0.0)
	var want := Vector3(0.0, sin(_time * 0.6) * 0.35, sin(_time * 0.9) * 0.05)
	var head: Node3D = _joints["head"]
	if pose == "ride":
		want = Vector3(0.0, -lean * 0.8, -lean * 0.35)
	elif watching:
		var at := head.get_parent_node_3d().to_local(watch_point) - head.position
		want = Vector3(clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.4, 0.6), clampf(atan2(-at.x, -at.z), -1.2, 1.2), 0.0)
	head.rotation = head.rotation.lerp(want, 1.0 - exp(-6.0 * delta))


## Builds the body onto `parent` and returns its joints: {"head", "arms", "legs",
## "tail", "arm_rest"}. In the "stand" pose it is about 0.85 m high.
static func body(parent: Node3D, which: int, how: String) -> Dictionary:
	var look: Array = COATS[which % COATS.size()]
	var fur := Mat.pair(look[0])
	var skin := Mat.pair(look[1])
	var sits := how != "stand"
	var hips := 0.02 if sits else 0.25
	# A pear-shaped body with a pale tummy.
	Build.sphere(parent, 0.15, fur, Vector3(0.0, hips + 0.12, 0.0), Vector3(1.02, 1.0, 0.95), 12)
	Build.sphere(parent, 0.125, fur, Vector3(0.0, hips + 0.26, -0.005), Vector3(1.0, 1.05, 0.92), 12)
	Build.sphere(parent, 0.115, skin, Vector3(0.0, hips + 0.15, -0.055), Vector3(0.95, 1.2, 0.85), 11)
	var legs: Array[Node3D] = []
	var arms: Array[Node3D] = []
	var leg_turn := {"stand": Vector3.ZERO, "sit": Vector3(82.0, 0.0, 18.0), "ride": Vector3(48.0, 0.0, 24.0), "hug": Vector3(70.0, 0.0, 34.0)}[how] as Vector3
	for side: float in [-1.0, 1.0]:
		var leg := Build.pivot(parent, Vector3(0.08 * side, hips + (0.05 if sits else 0.02), 0.0), Vector3(leg_turn.x, 0.0, leg_turn.z * side))
		Build.cylinder(leg, 0.055, 0.04, 0.24, fur, Vector3(0.0, -0.11, 0.0), Vector3.ZERO, 8)
		Build.sphere(leg, 0.055, skin, Vector3(0.0, -0.235, -0.03), Vector3(0.9, 0.6, 1.5), 8)
		legs.append(leg)
	var rest := {"stand": Vector3(0.1, 0.0, 0.18), "sit": Vector3(0.55, 0.0, 0.22), "ride": Vector3(1.12, 0.0, 0.2), "hug": Vector3(1.35, 0.0, 0.05)}[how] as Vector3
	for side: float in [-1.0, 1.0]:
		var arm := Build.pivot(parent, Vector3(0.115 * side, hips + 0.33, 0.0))
		arm.rotation = Vector3(rest.x, 0.0, rest.z * side)
		Build.cylinder(arm, 0.042, 0.034, 0.28, fur, Vector3(0.0, -0.13, 0.0), Vector3.ZERO, 8)
		Build.sphere(arm, 0.046, skin, Vector3(0.0, -0.285, 0.0), Vector3(0.9, 1.1, 0.9), 8)
		arms.append(arm)
	# A long tail that curls up at the end.
	var tail := Build.pivot(parent, Vector3(0.0, hips + 0.08, 0.12))
	var at := Vector3.ZERO
	for k in 11:
		var bend := 0.5 + k * 0.34
		var to := at + Vector3(0.0, -cos(bend) * 0.8 if k > 1 else 0.02, sin(bend)).normalized() * 0.068
		var rod := Build.cylinder(tail, 0.024, 0.026, at.distance_to(to) + 0.012, fur, (at + to) * 0.5, Vector3.ZERO, 6)
		rod.basis = Basis(Quaternion(Vector3.UP, (to - at).normalized()))
		at = to
	# The head: a pale face shaped like a heart, round ears and a tuft of hair.
	var head := Build.pivot(parent, Vector3(0.0, hips + 0.39, 0.0))
	Build.sphere(head, 0.155, fur, Vector3(0.0, 0.1, 0.0), Vector3(1.05, 0.95, 0.98), 14)
	for side: float in [-1.0, 1.0]:
		Build.sphere(head, 0.068, skin, Vector3(0.05 * side, 0.125, -0.1), Vector3(1.0, 1.15, 0.85), 10)
		Build.sphere(head, 0.062, fur, Vector3(0.175 * side, 0.115, 0.01), Vector3(0.95, 1.1, 0.5), 10)
		Build.sphere(head, 0.042, skin, Vector3(0.18 * side, 0.115, -0.018), Vector3(0.9, 1.1, 0.4), 8)
		Build.sphere(head, 0.021, Mat.glow(Pal.COFFEE), Vector3(0.052 * side, 0.135, -0.153), Vector3(0.8, 1.25, 0.6), 8)
		Build.sphere(head, 0.007, Mat.glow(Pal.WHITE[0]), Vector3(0.058 * side, 0.146, -0.166), Vector3.ONE, 5)
		Build.sphere(head, 0.02, Mat.pair(Pal.PINK), Vector3(0.095 * side, 0.085, -0.137), Vector3(1.0, 0.7, 0.4), 7)
		Build.sphere(head, 0.008, Mat.pair(Pal.DARK), Vector3(0.014 * side, 0.072, -0.192), Vector3.ONE, 5)
	Build.sphere(head, 0.085, skin, Vector3(0.0, 0.05, -0.115), Vector3(1.15, 0.75, 0.9), 11)
	# A wide smile.
	for k in 5:
		var a := lerpf(-1.0, 1.0, k / 4.0)
		Build.sphere(head, 0.0085, Mat.glow(Pal.COFFEE), Vector3(a * 0.045, 0.022 + a * a * 0.014, -0.186 + a * a * 0.016), Vector3(1.3, 0.8, 0.6), 5)
	for k in 3:
		Build.cylinder(head, 0.0, 0.026, 0.09, fur, Vector3((k - 1) * 0.03, 0.255, -0.02), Vector3(-18.0, 0.0, -20.0 * (k - 1)), 5)
	return {"head": head, "arms": arms, "legs": legs, "tail": tail, "arm_rest": rest}
