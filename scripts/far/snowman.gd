extends Node3D
## A snowman that she builds herself on the ringed planet: four presses of the button (a big ball, a middle one, the head
## with its carrot, the hat and the scarf). Then it waves, and waves again whenever she comes back. When she has been
## away for a while there is a new heap of snow, and she can build another; each wears other colours.
## It stands at zero and faces -Z.

const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")
const Puffs := preload("res://scripts/puffs.gd")
const SNOW := [Color("fffdf4"), Color("c3cde4")]
const STEPS := 4
const NEW_AFTER := 45.0      # seconds that she is away
const HATS := [Pal.RED, Pal.LEAF, Pal.YELLOW, Pal.DENIM, Pal.PLUM]

var world: Node3D
## How far it is: 0 a heap of snow, 4 ready.
var step := 0

var _parts: Array[Node3D] = []
var _heap: Node3D
var _arm: Node3D
var _busy := 0.0
var _wave := 0.0
var _away := 0.0
var _near := false
var _number := 0


func _ready() -> void:
	add_to_group("interactable")
	_heap = Node3D.new()
	add_child(_heap)
	Build.sphere(_heap, 0.42, Mat.pair(SNOW), Vector3(0.0, 0.0, 0.0), Vector3(1.2, 0.62, 1.0), 12)
	Build.sphere(_heap, 0.26, Mat.pair(SNOW), Vector3(0.40, 0.0, -0.14), Vector3(1.0, 0.7, 1.0), 10)
	Build.melt(_heap)


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position)
	return far * 0.8 if step < STEPS and _busy <= 0.0 and far < 2.0 else INF


func prompt() -> String:
	return "[E]  Tee lumiukko"


func interact(_who: Node) -> void:
	if step >= STEPS or _busy > 0.0:
		return
	step += 1
	_busy = 0.55
	var part := _make(step)
	add_child(part)
	_parts.append(part)
	part.scale = Vector3.ONE * 0.05
	var tween := create_tween()
	tween.tween_property(part, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if step == 1:
		tween.parallel().tween_property(_heap, "scale", Vector3(1.25, 0.4, 1.25), 0.5)
	Sfx.play("snow", -3.0, 0.8 + 0.12 * step)
	Puffs.ring(self, to_global(Vector3(0.0, [0.2, 0.7, 1.05, 1.3][step - 1], 0.0)), global_basis.y.normalized(), 7, 0.6)
	if step == STEPS:
		_number += 1
		_wave = 3.0
		Sfx.play("sparkle", -6.0)
		Puffs.stars(self, to_global(Vector3(0.0, 1.3, 0.0)), global_basis.y.normalized())
		world.player.girl.celebrate()


func _make(which: int) -> Node3D:
	var node := Node3D.new()
	var snow := Mat.pair(SNOW)
	var dark := Mat.pair(Pal.DARK)
	match which:
		1:
			Build.sphere(node, 0.40, snow, Vector3(0.0, 0.33, 0.0), Vector3(1.0, 0.92, 1.0), 16)
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var round_one := CapsuleShape3D.new()
			round_one.radius = 0.36
			round_one.height = 1.3
			shape.shape = round_one
			shape.position.y = 0.62
			body.add_child(shape)
			node.add_child(body)
		2:
			Build.sphere(node, 0.29, snow, Vector3(0.0, 0.85, 0.0), Vector3(1.0, 0.94, 1.0), 14)
			for k in 3:
				Build.sphere(node, 0.028, dark, Vector3(0.0, 0.74 + 0.10 * k, -0.275 + 0.02 * absf(k - 1.0)), Vector3.ONE, 6)
			for side: float in [-1.0, 1.0]:
				var arm := Build.pivot(node, Vector3(0.25 * side, 0.92, 0.0))
				Build.rope(arm, [Vector3.ZERO, Vector3(0.16 * side, 0.05, -0.02), Vector3(0.32 * side, 0.18, -0.02)], [0.020, 0.016, 0.010], Mat.pair(Pal.WOOD), 6, 3)
				Build.rope(arm, [Vector3(0.24 * side, 0.12, -0.02), Vector3(0.33 * side, 0.10, -0.05)], [0.010, 0.006], Mat.pair(Pal.WOOD), 5, 2)
				if side > 0.0:
					_arm = arm
		3:
			Build.sphere(node, 0.215, snow, Vector3(0.0, 1.24, 0.0), Vector3.ONE, 14)
			for side: float in [-1.0, 1.0]:
				Build.sphere(node, 0.026, dark, Vector3(0.075 * side, 1.29, -0.195), Vector3(1.0, 1.3, 0.7), 8)
				# (On this planet snowmen have the ears of a cat.)
				Build.cylinder(node, 0.0, 0.075, 0.13, snow, Vector3(0.125 * side, 1.43, 0.0), Vector3(0.0, 0.0, -18.0 * side), 8)
			Build.cylinder(node, 0.0, 0.034, 0.20, Mat.pair(Pal.GINGER), Vector3(0.0, 1.235, -0.29), Vector3(-90.0, 0.0, 0.0), 8)
			for k in 5:
				var a := deg_to_rad(-40.0 + 20.0 * k)
				Build.sphere(node, 0.013, dark, Vector3(sin(a) * 0.12, 1.185 - cos(a) * 0.045, -0.196 + 0.03 * absf(k - 2.0) * 0.5), Vector3.ONE, 6)
		4:
			var cloth: Array = HATS[_number % HATS.size()]
			Build.torus(node, 0.17, 0.25, Mat.pair(cloth), Vector3(0.0, 1.075, 0.0))
			Build.box(node, Vector3(0.09, 0.30, 0.03), Mat.pair(cloth), Vector3(0.10, 0.93, -0.27), Vector3(8.0, 0.0, 8.0))
			Build.lathe(node, [Vector3(0.0, 0.26, 0.0), Vector3(0.07, 0.235, 0.0), Vector3(0.125, 0.14, 0.0), Vector3(0.150, 0.03, 0.0), Vector3(0.150, 0.0, 0.0)], Mat.pair(cloth), Vector3(0.0, 1.39, 0.0), Vector3(0.0, 0.0, 6.0))
			Build.torus(node, 0.115, 0.180, Mat.pair(Pal.WHITE), Vector3(0.0, 1.41, 0.0), Vector3(0.0, 0.0, 6.0))
			Build.sphere(node, 0.055, Mat.pair(Pal.WHITE), Vector3(-0.03, 1.67, 0.0), Vector3.ONE, 8)
	if which != 2:
		Build.melt(node)
	return node


func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	if step < STEPS:
		return
	var far: float = world.player.global_position.distance_to(global_position)
	if far < 4.0 and not _near:
		_wave = maxf(_wave, 2.2)
	_near = far < 6.0
	if _wave > 0.0 and _arm != null:
		_wave -= delta
		_arm.rotation.z = (0.75 + 0.45 * sin(_wave * 9.0)) * smoothstep(0.0, 0.4, _wave)
	_away = 0.0 if far < 14.0 else _away + delta
	if _away > NEW_AFTER:
		begin_again()


## It has gone home, and there is a new heap of snow.
func begin_again() -> void:
	step = 0
	_away = 0.0
	_arm = null
	for part in _parts:
		part.queue_free()
	_parts.clear()
	_heap.scale = Vector3.ONE


## (The corner sleeps when she is far away, and it may be that she never came back to look: then it is time as well.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED and step == STEPS:
		begin_again()
