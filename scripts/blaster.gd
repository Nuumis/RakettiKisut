extends Node3D
## The foam blaster. While it is chosen in the action bar she holds it, an
## aiming dot shows in the middle of the screen, and △ (or R2, or a mouse
## click) shoots a chunky foam dart where the camera looks. Darts fly in a
## soft arc, stick to whatever they hit for a moment and pop away. Cats just
## say "Miau!" when hit. Anything in the group "dart_target" with a method
## hit_by_dart(point) is told when a dart reaches it (the meteor is one), and
## aiming is forgiving: a dart passing near enough counts.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## How fast a dart leaves the blaster, and how quickly it falls.
const SPEED := 26.0
const FALL := 7.0
## Shortest time between two shots, in seconds.
const RELOAD := 0.3
## How long a dart lives, and how long it stays stuck to something.
const LIFE := 3.0
const STUCK := 2.5
## Pointing within this angle of a target sends the dart straight at it.
const AIM_HELP := deg_to_rad(22.0)
## How near a dart must pass a target to count as a hit, in metres.
const NEAR_ENOUGH := 1.2

## Set by world.gd before this part is added to the world.
var world

var _darts: Array[Dictionary] = []  # {node, velocity, age, stuck}
var _ready_in := 0.0
var _dot: Control
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	add_to_group("blaster")
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_dot = AimDot.new()
	screen.add_child(_dot)
	_ray.collision_mask = 1


func held() -> bool:
	return Game.bar_selected() == "blaster" and not Game.ui_open and not world.player.riding


## Shoots one dart, if the blaster is in her hand and has had time to reload.
func fire() -> void:
	if not held() or _ready_in > 0.0:
		return
	_ready_in = RELOAD
	var camera: Camera3D = world.rig.camera
	var aim := -camera.global_basis.z
	# Forgiving aim: pointing roughly at a target (within AIM_HELP) sends the dart straight at it.
	var start_point: Vector3 = world.player.global_position + world.player.global_position.normalized() * 1.0
	for target in get_tree().get_nodes_in_group("dart_target"):
		var to: Vector3 = (target as Node3D).global_position - start_point
		if to.length() < 60.0 and aim.angle_to(to) < AIM_HELP:
			aim = to.normalized()
			break
	var up: Vector3 = world.player.global_position.normalized()
	var start: Vector3 = world.player.global_position + up * 1.0 + aim * 0.6
	var dart := _make_dart()
	add_child(dart)
	dart.global_position = start
	_darts.append({"node": dart, "velocity": aim * SPEED + up * 0.8, "age": 0.0, "stuck": -1.0})
	Sfx.play("plop", -4.0, 1.6)


func _physics_process(delta: float) -> void:
	_ready_in = maxf(0.0, _ready_in - delta)
	_dot.visible = held()
	if held() and not Game.input_blocked() and Input.is_action_pressed("fire"):
		fire()
	var space := get_world_3d().direct_space_state
	for i in range(_darts.size() - 1, -1, -1):
		var d := _darts[i]
		var node: Node3D = d["node"]
		d["age"] += delta
		if d["stuck"] >= 0.0:
			d["stuck"] += delta
			if d["stuck"] > STUCK:
				_pop(i)
			continue
		if d["age"] > LIFE:
			_pop(i)
			continue
		var velocity: Vector3 = d["velocity"]
		velocity -= node.global_position.normalized() * FALL * delta
		d["velocity"] = velocity
		var from := node.global_position
		var to := from + velocity * delta
		# Targets first: a near miss still counts.
		var target := _target_near(from, to)
		if target != null:
			target.call("hit_by_dart", to)
			Sfx.play("blip", -2.0, 1.4)
			_pop(i)
			continue
		_ray.from = from
		_ray.to = to
		_ray.exclude = [world.player.get_rid()]
		var hit := space.intersect_ray(_ray)
		if not hit.is_empty():
			node.global_position = hit["position"]
			d["stuck"] = 0.0
			Sfx.play("plop", -10.0, 1.2)
			_tell_cats(hit["position"])
			continue
		node.global_position = to
		node.look_at(to + velocity, node.global_position.normalized())


## Something in the group "dart_target" close to the dart's path this step.
func _target_near(from: Vector3, to: Vector3) -> Node3D:
	for target in get_tree().get_nodes_in_group("dart_target"):
		var spot: Vector3 = (target as Node3D).global_position
		var reach: float = NEAR_ENOUGH + float(target.get("radius") if "radius" in target else 0.0)
		var closest := Geometry3D.get_closest_point_to_segment(spot, from, to)
		if closest.distance_to(spot) < reach:
			return target
	return null


## Cats near where a dart lands are not hurt, only surprised: "Miau!"
func _tell_cats(point: Vector3) -> void:
	for keeper in get_tree().get_nodes_in_group("cat_keeper"):
		for s in keeper.cats:
			if s.cat.global_position.distance_to(point) < 0.8:
				keeper.talk_to(s)
				return


func _pop(index: int) -> void:
	var node: Node3D = _darts[index]["node"]
	_darts.remove_at(index)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.05, 0.15)
	tween.tween_callback(node.queue_free)


## A chunky foam dart: blue body, orange suction-cup tip, nose toward -Z.
func _make_dart() -> Node3D:
	var dart := Node3D.new()
	Build.cylinder(dart, 0.045, 0.045, 0.28, Mat.cel(Color("4a8fd0"), Color("2f6aa0")), Vector3.ZERO,
			Vector3(90.0, 0.0, 0.0), 8)
	Build.cylinder(dart, 0.06, 0.04, 0.05, Mat.cel(Color("f08a3c"), Color("c86a26")), Vector3(0.0, 0.0, -0.16),
			Vector3(90.0, 0.0, 0.0), 8)
	for k in 3:
		var fin := Build.pivot(dart, Vector3(0.0, 0.0, 0.12), Vector3(0.0, 0.0, k * 120.0))
		Build.box(fin, Vector3(0.01, 0.07, 0.08), Mat.cel(Color("f08a3c"), Color("c86a26")), Vector3(0.0, 0.06, 0.0))
	Build.no_shadows(dart)
	return dart


## The small aiming dot in the middle of the screen.
class AimDot extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if visible:
			position = get_tree().root.get_visible_rect().size * 0.5
			queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 7.0, Pal.COFFEE)
		draw_circle(Vector2.ZERO, 4.5, Pal.LEMON)
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 24, Pal.COFFEE, 2.5)
