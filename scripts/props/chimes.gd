extends Node3D
## The sound of wind chimes: now and then a soft note while she is close by, and a few when she walks right under them or past
## them; then they swing too.

const NEAR := 7.0
## Metres on the level, and how far under them she may be.
const TOUCH := 0.55
const UNDER := 2.6
## Notes that sound well in any order.
const NOTES: Array[float] = [1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0]

var _skin: Node3D
var _wait := 0.0
var _next := randf_range(4.0, 12.0)
var _near := false
var _with_her := false
var _swing := 0.0
var _speed := 0.0
var _round := 0.0
var _axis := Vector3.RIGHT


static func of(skin: MeshInstance3D) -> Node3D:
	var node := new()
	node.name = "Chimes"
	node._skin = skin
	skin.set_meta("keep", true)
	return node


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.12 if _near else 0.6
		_look()
	if absf(_swing) + absf(_speed) > 0.002:
		_speed += (-_swing * 26.0 - _speed * 0.9) * delta
		_swing += _speed * delta
		_round += delta * 0.8 * signf(_speed) * absf(_swing)
		_skin.basis = Basis(_axis, _swing) * Basis(Vector3.UP, _round)
	if not _near:
		return
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(9.0, 20.0)
		_ring(2, -27.0)


func _look() -> void:
	var up := global_position.normalized()
	_near = false
	var close: Node3D = null
	for girl: Node3D in get_tree().get_nodes_in_group("girl_body"):
		var off := girl.global_position - global_position
		_near = _near or off.length() < NEAR
		var high := off.dot(up)
		if high > -UNDER and high < 0.3 and (off - up * high).length() < TOUCH:
			close = girl
	if close != null and not _with_her:
		var way: Vector3 = global_basis.inverse() * ((close.velocity if close.get("velocity") is Vector3 else Vector3.ZERO) as Vector3)
		way.y = 0.0
		if way.length() > 0.3:
			_axis = Vector3.DOWN.cross(way.normalized()).normalized()
			_speed += minf(way.length(), 4.5) * 0.42
			_ring(5, -17.0)
	_with_her = close != null


## So many notes one after another, each a little softer.
func _ring(many: int, volume: float) -> void:
	var tween := create_tween()
	var last := -1
	for k in many:
		var note := randi() % NOTES.size()
		if note == last:
			note = (note + 2) % NOTES.size()
		last = note
		tween.tween_callback(Sfx.play.bind("tube", volume - k * 1.5, NOTES[note]))
		tween.tween_interval(randf_range(0.10, 0.24))
