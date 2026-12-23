extends Node3D
## The big wooden rocket in the middle of the playground: a ladder up to its platform
## (ladder.gd), a long slide down from there (slide.gd) and a fireman's pole (pole.gd).
##
## The model is made in models/playground.py; the numbers below are the same as there.
## Angles go round it from its front (-Z, toward the village): 90 is +X.

const Timber := preload("res://scripts/playground/timber.gd")
const Ladder := preload("res://scripts/playground/ladder.gd")
const Slide := preload("res://scripts/playground/slide.gd")
const Pole := preload("res://scripts/playground/pole.gd")
const Flames := preload("res://scripts/playground/flames.gd")

const FLOOR := 3.6
const LADDER := -20.0
const SLIDE := 100.0
const POLE := 220.0
const FINS: Array[float] = [40.0, 160.0, 280.0]
const HALF := 23.0        # each opening goes this many degrees to both sides of its middle
const CEILING := 5.25
## What blocks her but not the camera, which sees through it (player.gd).
const GLASS := 4

## Set by playground.gd before it is added.
var world
var hull: MeshInstance3D
var chute: MeshInstance3D
var ladder: Ladder
var slide: Slide
var pole: Pole
var flames: Flames        # ribbons under its engine

var _solid: StaticBody3D
var _peek := 0.0
var _hides := false
var _look := 0.0


func _ready() -> void:
	hull = Timber.still(self, "playground_rocket")
	chute = Timber.still(self, "playground_slide")
	_make_solid()
	slide = Slide.new()
	ladder = Ladder.new()
	pole = Pole.new()
	for toy: Node3D in [slide, ladder, pole]:
		toy.set("world", world)
		add_child(toy)
	_add_shape(slide.surface())
	flames = Flames.new()
	add_child(flames)


## The way out from its middle at this angle.
static func way(angle: float) -> Vector3:
	var a := deg_to_rad(angle)
	return Vector3(sin(a), 0.0, -cos(a))


static func round_at(angle: float, out: float, high: float) -> Vector3:
	return way(angle) * out + Vector3(0.0, high, 0.0)


## Is this place (in the world) up on the platform?
func is_up(place: Vector3) -> bool:
	var at := to_local(place)
	return at.y > FLOOR - 0.4 and at.y < CEILING and Vector2(at.x, at.z).length() < 1.62


## On the platform the camera would see only the outside of the rocket, and behind it nothing but its back: what is
## between it and her is cut away, as if somebody had torn a hole in the page (shaders/timber.gdshader).
func _process(delta: float) -> void:
	var who: Node3D = world.player
	var open := _hides or is_up(who.global_position)
	if not open and _peek <= 0.0:
		return
	_peek = move_toward(_peek, 1.0 if open else 0.0, delta * 3.5)
	var at: Vector3 = who.global_position + who.global_basis.y * 0.62
	Timber.paint().set_shader_parameter(&"peek", Vector4(at.x, at.y, at.z, smoothstep(0.0, 1.0, _peek) * 1.12))


## Is the rocket, or its slide, in front of her? (Not while a toy has her: then the camera knows where to be.)
func _physics_process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.13
	var who: Node3D = world.player
	_hides = false
	var eye := get_viewport().get_camera_3d()
	if eye == null or who.riding or who.global_position.distance_squared_to(global_position) > 180.0:
		return
	for high: float in [0.80, 0.35]:
		var ray := PhysicsRayQueryParameters3D.create(eye.global_position, who.global_position + who.global_basis.y * high, GLASS)
		ray.hit_from_inside = true  # (the camera may be under its bell)
		if get_world_3d().direct_space_state.intersect_ray(ray).get("collider") != _solid:
			return
	_hides = true


# ------------------------------------------------------------ what she bumps into

func _make_solid() -> void:
	_solid = StaticBody3D.new()
	_solid.collision_layer = GLASS
	_solid.collision_mask = 0
	add_child(_solid)
	# The hull with the platform's floor on top of it, the bell of the engine, the nose.
	_add_rings([Vector2(1.74, 0.93), Vector2(2.2, 1.25), Vector2(2.8, 1.5), Vector2(3.44, 1.7), Vector2(FLOOR, 1.7)])
	_add_rings([Vector2(1.25, 0.86), Vector2(1.76, 0.62)])
	_add_rings([Vector2(CEILING, 1.62), Vector2(6.1, 1.45), Vector2(6.8, 1.11), Vector2(7.45, 0.66), Vector2(8.05, 0.17)])
	# The wall round the platform.
	for k in 3:
		var middle: float = FINS[k]
		for i in 3:
			_add_wedge(middle - HALF + i * HALF / 1.5, middle - HALF + (i + 1) * HALF / 1.5, FLOOR, FLOOR + 0.63)
	for k in 6:
		_add_wedge(-20.0 + k * 60.0 + HALF, -20.0 + k * 60.0 + 60.0 - HALF, FLOOR, CEILING)
	for angle in FINS:
		_add_blade(angle, [Vector2(2.12, 0.0), Vector2(2.56, 0.0), Vector2(2.53, 1.1), Vector2(2.08, 0.62)])
		_add_blade(angle, [Vector2(2.08, 0.62), Vector2(2.53, 1.1), Vector2(2.45, 1.78), Vector2(1.62, 1.42), Vector2(1.9, 1.06)])
		_add_blade(angle, [Vector2(1.62, 1.42), Vector2(2.45, 1.78), Vector2(2.28, 2.36), Vector2(2.02, 2.84), Vector2(1.72, 3.16), Vector2(1.42, 3.26), Vector2(1.1, 1.84)])
	# The ladder and the pole.
	var side := Vector3(cos(deg_to_rad(LADDER)), 0.0, sin(deg_to_rad(LADDER)))
	var low := Timber.spot("playground_rocket", "rung00")
	var high := Timber.spot("playground_rocket", "rung15")
	var points := PackedVector3Array()
	for end: Vector3 in [low, high]:
		for x: float in [-0.26, 0.26]:
			for z: float in [-0.04, 0.05]:
				points.append(end + side * x + way(LADDER) * z)
	_add_points(points)
	var post := CylinderShape3D.new()
	post.radius = 0.05
	post.height = 4.9
	_add_shape(post, Timber.spot("playground_rocket", "pole") + Vector3(0.0, 2.4, 0.0))


func _add_shape(what: Shape3D, at := Vector3.ZERO) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = what
	shape.position = at
	_solid.add_child(shape)


func _add_points(points: PackedVector3Array) -> void:
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	_add_shape(hull)


## Something round: (how high, how wide from the middle) of each ring.
func _add_rings(rings: Array) -> void:
	var points := PackedVector3Array()
	for ring: Vector2 in rings:
		for k in 16:
			points.append(round_at(k * 22.5, ring.y, ring.x))
	_add_points(points)


func _add_wedge(from: float, to: float, low: float, high: float) -> void:
	var points := PackedVector3Array()
	for angle: float in [from, to]:
		for out: float in [1.47, 1.64]:
			for y: float in [low, high]:
				points.append(round_at(angle, out, y))
	_add_points(points)


## A part of a fin: its outline is (how far out, how high).
func _add_blade(angle: float, outline: Array) -> void:
	var points := PackedVector3Array()
	var side := way(angle + 90.0) * 0.09
	for corner: Vector2 in outline:
		points.append(round_at(angle, corner.x, corner.y) + side)
		points.append(round_at(angle, corner.x, corner.y) - side)
	_add_points(points)
