extends Node3D
## A toy on a string: it sways a little by itself, and a lot when she bumps into it.

var _time := randf() * 10.0
var _push := 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 1600.0:
		return
	_time += delta
	var girls := get_tree().get_nodes_in_group("girl_body")
	if not girls.is_empty():
		var tip: Vector3 = global_position - global_basis.y.normalized() * 1.2
		if (girls[0] as Node3D).global_position.distance_to(tip) < 1.5 and _push < 0.2:
			_push = 0.7
			Sfx.play("blip", -10.0, 1.6)
	_push = move_toward(_push, 0.0, delta * 0.22)
	rotation = Vector3(sin(_time * 2.6) * (0.07 + _push), 0.0, cos(_time * 2.1) * (0.06 + _push * 0.7))
