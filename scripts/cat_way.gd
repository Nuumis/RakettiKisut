extends RefCounted
## A cat goes from where it is to another place on its own four paws, in a soft bow, and
## jumps down from a bench or up on one when the way begins or ends on something high.
##
##   var way := CatWay.new(cat, to)          `to` is where it will stand and how it will be turned
##   if way.step(delta): it has come there   call this in every frame
##
## The cat (walking_cat.gd) must have nothing in its paws: `work = ""`, `sitting = false`.

const Planet := preload("res://scripts/planet.gd")

const PACE := 0.95
const TURNS := 5.0       # radians per second
const HOP_TIME := 0.40
## Higher than this above the floor it stands on something it must jump down from.
const HIGH := 0.10

var cat: Node3D
var to: Transform3D
var pace := PACE

var _up := Vector3.UP
var _part := 0            # 0: gets up, 1: jumps down, 2: walks, 3: jumps up, 4: is there
var _time := 0.0
var _points: Array[Vector3] = []
var _long: Array[float] = []
var _gone := 0.0
var _speed := 0.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _end := Vector3.ZERO   # on the floor
var _climbs := false


func _init(who: Node3D, where: Transform3D, quick := PACE) -> void:
	cat = who
	to = Transform3D(where.basis.orthonormalized(), where.origin)
	pace = quick
	_up = Planet.up(cat.global_position)


## Moves it on. True when it is there.
func step(delta: float) -> bool:
	_time += delta
	match _part:
		0:
			if cat.how_upright() > 0.92 or _time > 1.2:
				_set_out()
		1, 3:
			var s := clampf(_time / HOP_TIME, 0.0, 1.0)
			var rise := 0.10 + 0.6 * maxf(0.0, (_hop_to - _hop_from).dot(_up))
			cat.global_position = _hop_from.lerp(_hop_to, s) + _up * rise * 4.0 * s * (1.0 - s)
			if _part == 1:
				_turn_to(_hop_to - _hop_from, delta * 2.0)
			else:
				_turn_to(-to.basis.z, delta * 2.0)
			cat.leaping = sin(s * PI)
			if s >= 1.0:
				cat.leaping = 0.0
				_time = 0.0
				if _part == 1:
					_plan()
				else:
					_part = 4
		2:
			_walk(delta)
		4:
			cat.global_transform = Transform3D(cat.global_basis.orthonormalized().slerp(to.basis, minf(1.0, delta * 9.0)).scaled(cat.global_basis.get_scale()), cat.global_position.lerp(to.origin, minf(1.0, delta * 9.0)))
			cat.pace = 0.0
			if _time > 0.35:
				cat.global_transform = Transform3D(to.basis.scaled(cat.global_basis.get_scale()), to.origin)
				return true
	return false


func _set_out() -> void:
	_time = 0.0
	var here := cat.global_position
	_climbs = (to.origin - floor_under(cat, to.origin, _up)).dot(_up) > HIGH
	_end = to.origin
	if _climbs:
		# It jumps up from in front of the seat.
		_end = floor_under(cat, to.origin - to.basis.z * 0.36, _up)
	var ground := floor_under(cat, here, _up)
	if (here - ground).dot(_up) > HIGH:
		var ahead := _end - here
		ahead -= _up * ahead.dot(_up)
		_hop_from = here
		_hop_to = floor_under(cat, here + ahead.normalized() * minf(0.45, maxf(ahead.length(), 0.30)), _up)
		_part = 1
		Sfx.paws("cat_toss", -16.0, 1.3)
	else:
		_plan()


func _plan() -> void:
	_part = 2
	_gone = 0.0
	var from := cat.global_position
	var far := from.distance_to(_end)
	var ahead := -cat.global_basis.z.normalized()
	var last := -to.basis.z
	if _climbs:
		last = (to.origin - _end)
		last = (last - _up * last.dot(_up)).normalized()
	var k := clampf(far * 0.42, 0.05, 0.55)
	_points.clear()
	_long.clear()
	var long := 0.0
	for i in 17:
		var s := i / 16.0
		var at := from.bezier_interpolate(from + ahead * k, _end - last * k, _end, s)
		if i > 0:
			long += at.distance_to(_points[-1])
		_points.append(at)
		_long.append(long)


func _walk(delta: float) -> void:
	var whole: float = _long[-1]
	var left := whole - _gone
	if left <= 0.004:
		cat.pace = 0.0
		_time = 0.0
		if _climbs:
			_hop_from = cat.global_position
			_hop_to = to.origin
			_part = 3
			Sfx.paws("cat_toss", -16.0, 1.3)
		else:
			_part = 4
		return
	var ahead := _at(minf(_gone + 0.05, whole)) - _at(maxf(_gone - 0.02, 0.0))
	if left < 0.05:
		ahead = -to.basis.z if not _climbs else ahead
	var off := _turn_to(ahead, delta)
	# It slows down where it has to turn, and before it is there.
	var want := pace * clampf(1.25 - off * 0.85, 0.18, 1.0) * clampf(left / 0.22, 0.30, 1.0)
	_speed = move_toward(_speed, want, delta * 4.0)
	_gone = minf(whole, _gone + _speed * delta)
	cat.global_position = floor_under(cat, _at(_gone), _up)
	cat.pace = _speed


func _at(gone: float) -> Vector3:
	for i in range(1, _long.size()):
		if gone <= _long[i]:
			return _points[i - 1].lerp(_points[i], (gone - _long[i - 1]) / maxf(_long[i] - _long[i - 1], 0.0001))
	return _points[-1]


## Turns the cat that way, and tells how far it was from it, in radians.
func _turn_to(way: Vector3, delta: float) -> float:
	var up := _up
	way -= up * way.dot(up)
	if way.length_squared() < 0.0000001:
		return 0.0
	way = way.normalized()
	var ahead := -cat.global_basis.z.normalized()
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var angle := ahead.signed_angle_to(way, up)
	var turn := clampf(angle, -TURNS * delta, TURNS * delta)
	ahead = ahead.rotated(up, turn)
	cat.global_basis = Basis(ahead.cross(up), up, -ahead).scaled(cat.global_basis.get_scale())
	cat.spin = turn / maxf(delta, 0.001) if cat.pace < 0.1 else 0.0
	return absf(angle)


## The floor under a place: the ground, a jetty, a floor of boards.
static func floor_under(who: Node3D, at: Vector3, up: Vector3) -> Vector3:
	var look := PhysicsRayQueryParameters3D.create(at + up * 0.45, at - up * 1.6, 1 | 4)
	if not who.is_inside_tree():
		return at
	var space := who.get_world_3d().direct_space_state
	for k in 4:
		var hit := space.intersect_ray(look)
		if hit.is_empty():
			break
		# (not on another cat, nor on her)
		if hit["collider"].is_in_group("cat_body") or hit["collider"] is CharacterBody3D:
			look.exclude = look.exclude + [hit["rid"]]
			continue
		return hit["position"]
	return at
