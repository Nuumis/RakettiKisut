extends Node3D
## Something that turns in the wind, or slowly by itself: a paper windmill, a wheel, a globe. It rests while nobody is near.
## When she runs by close to it, it whirls, and comes to itself again.

const NEAR := 34.0

## Round what it turns, radians a second, and how much the wind plays with it (0: evenly).
var axis := Vector3.BACK
var pace := 2.6
var gusts := 1.0
## How fast she can make it turn, and from how near (metres).
var whirl := 13.0
var reach := 0.85

var _extra := 0.0
var _time := randf() * 40.0
var _wait := 0.0
var _near := false


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.6
		var camera := get_viewport().get_camera_3d()
		_near = camera != null and camera.global_position.distance_squared_to(global_position) < NEAR * NEAR
	if not _near:
		return
	_time += delta
	_extra *= exp(-delta * 0.85)
	for girl: Node3D in get_tree().get_nodes_in_group("girl_body"):
		var off := girl.global_position - global_position
		var up := global_position.normalized()
		if absf(off.dot(up)) < 2.0 and off.slide(up).length_squared() < reach * reach and girl.get("velocity") is Vector3:
			_extra = maxf(_extra, minf((girl.velocity as Vector3).length() * 0.28, 1.0) * whirl)
	var wind := 1.0 + gusts * (0.55 * sin(_time * 0.47) + 0.30 * sin(_time * 1.13 + 1.0))
	rotate_object_local(axis, delta * (pace * wind + _extra))
