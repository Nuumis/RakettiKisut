extends Node3D
## A ball that lives: when she runs into it, it rolls away and hops, bounces off what stands in its way, swims on the water, and
## comes to rest. If it has gone far and nobody has touched it for a while, it is found where it lay at first.
## Props.make("ball", {}, {"rolls": true}).

const Planet := preload("res://scripts/planet.gd")

const NEAR := 16.0
const GRAVITY := 11.0
## It goes home from further away than this, when it has been left alone for so many seconds.
const AWAY := 9.0
const PATIENCE := 25.0

## Its own radius.
var wide := 0.14
## What rolls: its zero is the middle of the ball.
var shape: Node3D
## Where it likes to go (a point in the world): pushed about that way it rolls a little more that way.
var goal := Vector3.INF

var _planet: Node3D
var _home := Transform3D.IDENTITY
var _speed := Vector3.ZERO   # along the ground
var _rise := 0.0             # upward
var _over := 0.0             # metres above the ground
var _left := 0.0             # since somebody touched it
var _wait := 0.0
var _near := false
var _back := -1.0            # on its way home: 0 to 1
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY


## It hops back to where it lay at first. (If she stands there: before her feet.)
func go_home() -> void:
	if global_position.distance_to(_home.origin) > 0.3 and _back < 0.0:
		_back = 0.0
		_from = global_transform
		_to = _home
		for girl: Node3D in get_tree().get_nodes_in_group("girl_body"):
			if girl.global_position.distance_to(_home.origin) < 0.55 and goal != Vector3.INF:
				var up := _home.origin.normalized()
				var dir := (girl.global_position + (goal - girl.global_position).slide(up).normalized() * 0.42).normalized()
				_to.origin = _planet.ground_point(dir)
		_speed = Vector3.ZERO
		_rise = 0.0
		_over = 0.0


func _ready() -> void:
	add_to_group("rolling_ball")
	_home = global_transform
	for node in get_tree().get_nodes_in_group("planet"):
		_planet = node
	if _planet == null:
		var up := get_parent()
		while up != null and _planet == null:
			if up.get("planet") is Node3D:
				_planet = up.get("planet")
			up = up.get_parent()
	set_physics_process(_planet != null)


func _physics_process(delta: float) -> void:
	_wait -= delta
	var girls := get_tree().get_nodes_in_group("girl_body")
	if _wait <= 0.0:
		_wait = 0.4
		_near = false
		for girl: Node3D in girls:
			_near = _near or girl.global_position.distance_squared_to(global_position) < NEAR * NEAR
	_left += delta
	if not _near:
		if _left > PATIENCE and global_position.distance_to(_home.origin) > AWAY:
			global_transform = _home
			_speed = Vector3.ZERO
			_over = 0.0
		return
	var up := global_position.normalized()
	if _back >= 0.0:
		_back = minf(_back + delta / clampf(_from.origin.distance_to(_to.origin) * 0.16, 0.5, 1.3), 1.0)
		global_transform = _from.interpolate_with(_to, smoothstep(0.0, 1.0, _back))
		global_position += up * sin(_back * PI) * 0.9
		if _back >= 1.0:
			_back = -1.0
			Sfx.play("wood", -18.0, 0.8)
		return
	for girl: Node3D in girls:
		var off := global_position - girl.global_position
		var high := off.dot(up)
		off -= up * high
		var reach := wide + 0.17
		if off.length() < reach and high > -0.35 and high < 0.7:
			var how_fast: Vector3 = girl.get("velocity") if girl.get("velocity") is Vector3 else Vector3.ZERO
			how_fast -= up * how_fast.dot(up)
			var way := off.normalized() if off.length() > 0.01 else girl.global_basis.x
			var push := maxf(how_fast.dot(way), 0.0)
			if goal != Vector3.INF:
				var there := (goal - global_position).slide(up).normalized()
				if there.dot(way) > 0.72:
					way = way.slerp(there, 0.65).normalized()
			if _speed.dot(way) < push + 0.9:
				_speed = way * minf(push * 1.25 + 0.8, 5.2)
				_rise = maxf(_rise, 0.6 + push * 0.42)
				_left = 0.0
				if push > 0.4:
					Sfx.play("pop", -20.0, randf_range(0.62, 0.74))
	if _speed.length() < 0.03 and _over <= 0.0 and _rise <= 0.0:
		_speed = Vector3.ZERO
		return
	var step := _speed * delta
	if step.length() > 0.001:
		var from := global_position + up * wide
		var ray := PhysicsRayQueryParameters3D.create(from, from + step + _speed.normalized() * wide, 5)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and not (hit["collider"] as Node).is_in_group("girl_body") and absf((hit["normal"] as Vector3).dot(up)) < 0.6:
			var wall: Vector3 = hit["normal"]
			wall = (wall - up * wall.dot(up)).normalized()
			_speed = (_speed - wall * _speed.dot(wall) * 1.65)
			step = _speed * delta
	var dir := (global_position + step).normalized()
	var wet: bool = _planet.water_depth(dir) > 0.06
	var ground: float = maxf((_planet.ground_point(dir) as Vector3).length(), (_planet.water_level + _planet.swell(dir) - wide * 0.55) if wet else 0.0)
	_rise -= GRAVITY * delta
	_over += _rise * delta
	if _over <= 0.0:
		_over = 0.0
		_rise = -_rise * 0.52 if _rise < -0.7 and not wet else 0.0
	_speed *= exp(-delta * ((2.0 if wet else 1.25) if _over <= 0.0 else 0.05))
	_speed -= dir * _speed.dot(dir)
	# It stands upright on the round ground, and only its skin rolls.
	var turn := Quaternion(up, dir)
	global_transform = Transform3D(Basis(turn) * global_basis, dir * (ground + _over)).orthonormalized()
	var axis := up.cross(_speed)
	if axis.length() > 0.001:
		shape.global_basis = Basis(axis.normalized(), _speed.length() * delta / wide) * shape.global_basis
