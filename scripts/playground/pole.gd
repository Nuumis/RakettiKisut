extends "res://scripts/playground/act.gd"
## The fireman's pole: she takes hold of it from the platform, swings out and slides down,
## turning round it once.

const Timber := preload("res://scripts/playground/timber.gd")

const GRIP := 0.45        # seconds from the platform's edge until she hangs on it
const FAR := 0.2          # her middle from the pole

var _at: Vector3          # the pole on the ground
var _out: Vector3
var _phase := 0
var _walk := 0.3
var _high := 3.6
var _speed := 0.0
var _turn := 0.0
var _since := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_at = Timber.spot("playground_rocket", "pole")
	_out = Vector3(_at.x, 0.0, _at.z).normalized()


func edge() -> Vector3:
	return _out * 1.42 + Vector3(0.0, 3.6, 0.0)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	var away := at.distance_to(edge())
	return away if at.y > 3.2 and away < 0.85 else INF


func prompt() -> String:
	return "" if busy else "[E]  Liu'u tankoa alas"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_phase = 0
	_high = 3.6
	_speed = 0.0
	_turn = 0.0
	_walk = walk_time(edge())
	Sfx.play("blip", -12.0)
	show_round(_shot, 1.0)


func _act(delta: float) -> void:
	if _phase == 0:
		walk_to(Transform3D(Basis.looking_at(_out, Vector3.UP), edge()), time / _walk, delta)
		if time >= _walk:
			_phase = 1
			_since = 0.0
		return
	_since += delta
	if _phase == 1:
		# She reaches out, takes hold, and hops onto it.
		var k := clampf(_since / GRIP, 0.0, 1.0)
		var on := smoothstep(0.35, 1.0, k)
		seat.position = edge().lerp(_on_pole(0.0), on) + Vector3(0.0, 0.14 * sin(on * PI), 0.0)
		seat.basis = Basis.looking_at(_out, Vector3.UP)
		_cling(k, smoothstep(0.4, 1.0, k))
		if k >= 1.0:
			_phase = 2
			Sfx.play("whoosh", -14.0, 1.5)
		return
	# Down: faster and faster, and the legs brake at the end.
	var low := _ground()
	var left := _high - low
	_speed = minf(_speed + 7.5 * delta, 4.4)
	_speed = minf(_speed, 1.1 + left * 3.4)
	_high -= _speed * delta
	_turn += delta * _speed * 1.15
	if _high <= low + 0.02:
		var ahead := seat.basis.x if absf(_turn) > 0.1 else -seat.basis.z
		player().girl.land(1.1)
		Sfx.play("land", -6.0)
		let_go(global_basis * (ahead * 0.8))
		return
	seat.position = _on_pole(_turn) + Vector3(0.0, _high - 3.6, 0.0)
	seat.basis = Basis.looking_at(Vector3(_at.x, 0.0, _at.z) - Vector3(seat.position.x, 0.0, seat.position.z), Vector3.UP)
	_cling(1.0, 1.0)
	var brake := smoothstep(0.9, 0.2, left)
	body.want([lerpf(1.0, 0.5, brake), lerpf(0.75, 0.4, brake), lerpf(1.35, 0.7, brake), lerpf(1.1, 0.6, brake), null, null, null, null, null, null, 0.02, 0.12])
	body.laugh = true


func _on_pole(turned: float) -> Vector3:
	return Vector3(_at.x, 3.6, _at.z) - _out.rotated(Vector3.UP, turned) * FAR


func _ground() -> float:
	return -(_at.x * _at.x + _at.z * _at.z) / 120.0 + 0.12


## `reach`: how far she has stretched out her hands to it; `legs`: how far they are round it.
func _cling(reach: float, legs: float) -> void:
	body.want([lerpf(0.1, 1.0, legs), lerpf(0.1, 0.75, legs), lerpf(0.2, 1.35, legs), lerpf(0.2, 1.1, legs), 1.9, 1.7, 0.0, 0.0, 0.5, 0.9, 0.02, lerpf(-0.15, 0.1, legs)])
	body.head_goal = Vector3(-0.1, 0.25, 0.0)
	if reach > 0.25:
		var high := seat.position.y
		hold(1.0, Vector3(_at.x, high + 0.74, _at.z))
		hold(-1.0, Vector3(_at.x, high + 0.62, _at.z))


func _shot() -> Array:
	return [Vector3(_at.x, clampf(seat.position.y, 0.0, 3.6), _at.z), 172.0, 3.7, 0.55, Vector3(0.0, 0.5, 0.0)]
