extends Node
## When she runs straight at one of the low fences of the farm, she hops over it, as the ponies do. (Walking up to a
## fence still stops her there: she may want to lean on it and look at the animals.)

const Puffs := preload("res://scripts/puffs.gd")
## How fast she must run, and how fast she leaves the ground: high enough for a rail fence, and no higher.
const FAST := 5.5
const UP := 6.0
const NEAR := 26.0

var world
## The fences (what Props.fence() gives), and round which place they stand.
var fences: Array = []
var middle := Vector3.UP
var _rests := 0.0


func _physics_process(delta: float) -> void:
	_rests -= delta
	if world == null or world.player == null or _rests > 0.0:
		return
	var girl: CharacterBody3D = world.player
	if girl.riding or girl.swimming or not girl.is_physics_processing() or not girl.is_on_floor() or Game.input_blocked():
		return
	var up := girl.global_position.normalized()
	if world.planet.arc(up, middle) > NEAR:
		return
	var along: Vector3 = girl.velocity - up * girl.velocity.dot(up)
	var fast := along.length()
	if fast < FAST:
		return
	var ahead := along / fast
	var space := girl.get_world_3d().direct_space_state
	var from := girl.global_position + up * 0.32
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * (fast * 0.19 + 0.4), 1 | 4, [girl.get_rid()]))
	if hit.is_empty() or (hit["normal"] as Vector3).dot(ahead) > -0.5 or not fences.any(func(fence: Node) -> bool: return fence.is_ancestor_of(hit["collider"])):
		return
	# (Is there room beyond it?)
	var high := girl.global_position + up * 1.0
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(high, high + ahead * 3.0, 1 | 4, [girl.get_rid()])).is_empty():
		return
	_rests = 0.35
	girl.launch(along + up * UP)
	girl.girl.jump()
	Puffs.ring(girl, girl.global_position, up, 4, 0.4)
	Sfx.play("jump", -7.0, randf_range(1.08, 1.2))
