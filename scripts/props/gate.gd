extends Node3D
## A garden gate that swings open by itself when she comes, away from her, and falls shut behind
## her with a click. Its hinge is at zero and it reaches along x.

const WIDE := 1.16
## She is this near its middle: it opens.
const NEAR := 1.55
const OPEN := 1.75  # radians

var _angle := 0.0
var _speed := 0.0
var _want := 0.0
var _wait := randf() * 0.5


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 400.0:
		if _angle == 0.0:
			_wait = 0.4
			return
	delta = minf(delta, 0.05)
	var middle := global_transform * Vector3(WIDE * 0.5, 0.0, 0.0)
	var who: Node3D = null
	for girl: Node3D in get_tree().get_nodes_in_group("girl_body"):
		if girl.global_position.distance_squared_to(middle) < NEAR * NEAR:
			who = girl
	if who == null:
		if _want != 0.0 and _angle * _want > 0.0:
			_want = 0.0
	elif _want == 0.0:
		_want = OPEN if (who.global_position - middle).dot(global_basis.z) > 0.0 else -OPEN
		Sfx.play("creak", -17.0, randf_range(0.92, 1.1))
	# A spring that is a little too weak for the heavy gate: it swings past and comes back.
	var pull := 46.0 if _want != 0.0 else 26.0
	_speed += ((_want - _angle) * pull - _speed * (8.0 if _want != 0.0 else 4.6)) * delta
	var was := _angle
	_angle += _speed * delta
	if _want == 0.0 and absf(_angle) < 0.03 and absf(_speed) < 0.35:
		if was != 0.0:
			Sfx.play("stick", -24.0, 0.7)
		_angle = 0.0
		_speed = 0.0
	(get_child(0) as Node3D).rotation.y = _angle
	if _angle == 0.0 and who == null:
		_wait = 0.12
