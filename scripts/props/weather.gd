extends Node3D
## The two cats of a weather house on their beam. One of them comes out while the other goes in: by turns, or as tell() says.

const NEAR := 24.0
const FAR := deg_to_rad(45.0)

var _wait := randf_range(4.0, 12.0)
var _by_itself := true
var _rains := false
var _tween: Tween


func _ready() -> void:
	rotation.y = FAR


## True: the one with the umbrella comes out, and stays there until told otherwise.
func tell(rains: bool) -> void:
	_by_itself = false
	_turn(rains)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _by_itself:
		return
	_wait = randf_range(9.0, 17.0)
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(global_position) < NEAR * NEAR:
		_turn(not _rains)


func _turn(rains: bool) -> void:
	if rains == _rains:
		return
	_rains = rains
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation:y", -FAR if rains else FAR, 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
