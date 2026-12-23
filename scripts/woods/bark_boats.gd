extends "res://scripts/playground/act.gd"
## Birch-bark boats on the bank of the river. She kneels down and lets one go: it sails with the stream, under the bridge and as far as
## the fishing pond, and she can run along the bank beside it. Zero is on the bank, the water toward -Z.

const Nature := preload("res://scripts/nature.gd")
const Puffs := preload("res://scripts/puffs.gd")
const SAILS := [[Color("8fc764"), Color("5fa05a")], [Color("f3b24a"), Color("c67f2f")], [Color("e8695e"), Color("b34248")]]
const SPEED := 1.05
const AT_ONCE := 4

var shore := Vector3.FORWARD   # the water's edge, in these metres: where she kneels is .5 before it
var _fleet: Array = []         # [boat, where (dir), which piece of the river, the time it has swum]
var _held: Node3D
var _walk := 0.3
var _next := 0
var _course: Array[Vector3] = []


func _ready() -> void:
	add_to_group("interactable")
	_course = world.planet.river_course
	for it: Array in [[Vector3(-0.62, 0.0, 0.25), 0.5, 0.0], [Vector3(-0.85, 0.0, -0.10), 1.9, 0.10], [Vector3(0.75, 0.0, 0.32), 2.7, -0.10]]:
		var boat := _boat()
		add_child(boat)
		var foot: Vector3 = to_local(world.planet.ground_point(to_global(it[0]).normalized()))
		boat.transform = Transform3D(Basis(Vector3.UP, it[1]) * Basis(Vector3.BACK, 0.16 + it[2]), foot + Vector3.UP * 0.085)


func _boat() -> Node3D:
	_next += 1
	return Nature.shape("woods_boat", {"sail": SAILS[_next % SAILS.size()]})


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := from.distance_to(global_position)
	return away if away < 1.6 else INF


func prompt() -> String:
	return "" if busy else "[E]  Laske kaarnavene"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_walk = walk_time(shore * 0.4)
	_held = _boat()
	add_child(_held)
	_held.visible = false


func _act(delta: float) -> void:
	var spot := shore + Vector3(0.0, 0.0, 0.42)
	spot.y = to_local(world.planet.ground_point(to_global(spot).normalized())).y
	var there := Transform3D(Basis.IDENTITY, spot)
	if time < _walk:
		walk_to(there, time / _walk, delta)
		return
	var t := time - _walk
	seat.transform = there
	var down := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(1.9, 2.3, t))
	body.want([1.05 * down, 0.5 * down, 1.9 * down, 1.9 * down, 0.9, 0.9, 0.12, 0.12, 0.5, 0.5, 0.08, -0.42 * down])
	body.up_goal = -0.17 * down
	body.head_goal = Vector3(-0.25, 0.0, 0.0)
	body.laugh = t > 1.3
	var water := spot + Vector3(0.0, -0.10, -0.62)
	var line: Vector3 = to_local(_on_water(to_global(water).normalized()))
	var before := spot + Vector3(0.0, 0.42, -0.24)
	var boat := before.lerp(line, smoothstep(0.35, 1.2, t))
	if _held != null:
		_held.visible = true
		_held.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), boat)
		hold(1.0, boat + Vector3(0.13, 0.05, 0.05))
		hold(-1.0, boat + Vector3(-0.13, 0.05, 0.05))
		if t > 1.35:
			Sfx.play("plop", -12.0, 1.3)
			_set_off(_held)
			_held = null
	if t > 2.25:
		let_go(Vector3.ZERO)


func _stopped() -> void:
	if _held != null:
		_held.queue_free()
		_held = null


func _on_water(dir: Vector3) -> Vector3:
	return dir * (world.planet.water_level + world.planet.swell(dir))


func _set_off(boat: Node3D) -> void:
	var dir: Vector3 = boat.global_position.normalized()
	var piece := 0
	var best := INF
	for i in _course.size() - 1:
		var away := dir.distance_to(_nearest(dir, i))
		if away < best:
			best = away
			piece = i
	boat.reparent(world)
	_fleet.append([boat, dir, piece, 0.0, boat.global_basis.orthonormalized()])
	if _fleet.size() > AT_ONCE:
		var old: Array = _fleet.pop_front()
		(old[0] as Node3D).queue_free()


func _nearest(dir: Vector3, i: int) -> Vector3:
	var a := _course[i]
	var b := _course[i + 1]
	return a.lerp(b, clampf((dir - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)).normalized()


func _process(delta: float) -> void:
	for one: Array in _fleet:
		var boat: Node3D = one[0]
		var dir: Vector3 = one[1]
		one[3] += delta
		var t: float = one[3]
		var pond: Vector3 = world.planet.pond_dir
		var home: float = world.planet.arc(dir, pond)
		var i: int = one[2]
		var way := Vector3.ZERO
		if home > 3.4:
			# With the stream: along the river, back toward its middle, and a little to this side and that.
			var middle := _nearest(dir, i)
			if world.planet.arc(middle, _course[i + 1]) < 1.2 and i < _course.size() - 2:
				one[2] = i + 1
			way = (_course[i + 1] - dir).normalized() + (middle - dir) * world.planet.ground_radius * 0.35
			way += dir.cross(way).normalized() * sin(t * 0.7 + boat.get_instance_id() % 7) * 0.32
		else:
			way = dir.cross(pond - dir).normalized() * 0.22   # there they go round, slowly
		way -= dir * way.dot(dir)
		var fast := SPEED * smoothstep(0.0, 2.0, t) * minf(way.length(), 1.15)
		dir = (dir + way.normalized() * fast * delta / world.planet.ground_radius).normalized()
		one[1] = dir
		var ahead := (way - dir * way.dot(dir)).normalized()
		var turned := Basis.looking_at(ahead, dir) * Basis(Vector3.BACK, 0.09 * sin(t * 2.3)) * Basis(Vector3.RIGHT, 0.06 * sin(t * 1.7))
		one[4] = Basis((one[4] as Basis).get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), 1.0 - exp(-delta * 1.6)))
		boat.global_transform = Transform3D(one[4], _on_water(dir) + dir * 0.012 * sin(t * 2.9))
