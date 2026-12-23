extends Node3D
## A place to sit or to lie down: a bench, a hammock, a blanket. Props.rest() makes these.
##
## □ beside it and she hops on, swings her legs and looks round, and the camera stays hers.
## □ again, a new push of the stick, or ✕ and she hops off, to the side she pushes toward if
## there is room. It does nothing at all while nobody sits on it.

const Planet := preload("res://scripts/planet.gd")

## Metres from a seat where the button shows.
const NEAR := 1.3
## Seconds it takes to hop on, and off.
const HOP := 0.36
## How far from the seat she lands when she gets off.
const STEP := 0.62

## What the line with the button says, how high her marker is over the seat, and how
## high she hops. (Lying, she turns round a point half a metre above her marker.)
const POSES := {
	"sit": {"word": "Istu", "lift": 0.0, "hop": 0.16},
	"floor": {"word": "Istu", "lift": 0.035, "hop": 0.10},
	"recline": {"word": "Lepää", "lift": -0.17, "hop": 0.14},
	"lie": {"word": "Lepää", "lift": -0.405, "hop": 0.10},
	"hammock": {"word": "Lepää", "lift": -0.405, "hop": 0.18},
	"swing": {"word": "Keinu", "lift": 0.0, "hop": 0.12},
}

## Somebody has sat down on seat number `seat`, or has got up from it.
signal sat(seat: int)
signal rose(seat: int)

## One of POSES.
var pose := "sit"
## Where one sits: [place, turn in degrees] in this node's frame. She looks along -Z of it.
var seats: Array = []
## The numbers of the seats that somebody else has, a cat for instance.
var taken := {}
## The word on the button's line, if not the usual one of the pose.
var word := ""
## The seat is in a boat on this planet's water (afloat.gd): she steps ashore or onto a jetty from it, or plops into the lake.
var planet: Node3D
## The solid of that boat: she does not step onto its edge.
var hull: Array[RID] = []
## What swings under her (swing.gd) writes here how far it is through a swing, -1 to 1.
var beat := 0.0

var _who: Node3D
var _at := 0
var _mark: Node3D
var _start := Transform3D.IDENTITY  # where she came from: there is room for her there
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _time := 0.0
var _off := false       # she is on her way off
var _let_go := false    # she has let go of the stick since she sat down
var _how := Callable()
var _shift := randf() * 20.0
var _reach := 0.0


func _ready() -> void:
	add_to_group("interactable")
	process_physics_priority = -10
	set_physics_process(false)
	for seat: Array in seats:
		_reach = maxf(_reach, Vector2(seat[0].x, seat[0].z).length())


## True while the player is on it.
func in_use() -> bool:
	return _who != null


func reach_distance(from: Vector3) -> float:
	if _who != null:
		return -1.0 if not _off and _time > HOP else INF
	var far := global_position.distance_squared_to(from)
	if far > (_reach + NEAR + 1.0) * (_reach + NEAR + 1.0):
		return INF
	var nearest := _nearest(from)
	if nearest < 0:
		return INF
	var d := _flat_distance(nearest, from)
	# (A cat beside the bench goes first.)
	return d + 0.35 if d < NEAR else INF


func prompt() -> String:
	if _who != null:
		return "[E]  Nouse"
	return "[E]  " + (word if word != "" else String(POSES[pose]["word"]))


func interact(who: Node3D) -> void:
	if _who == null:
		_sit(who)
	elif not _off:
		get_up()


## Lets her get up, toward `way` (a direction in the world) if there is room.
func get_up(way := Vector3.ZERO) -> void:
	if _who == null or _off:
		return
	_off = true
	_time = 0.0
	_from = _mark.global_transform
	_to = _way_off(way)
	if _who.girl._posture == _how:
		_who.girl.pose_as(Callable(), HOP * 0.8)
	_who.girl.sit(false)
	_hush("step", -14.0)
	rose.emit(_at)


# ------------------------------------------------------------ sitting down

func _sit(who: Node3D) -> void:
	_at = _nearest(who.global_position)
	if _at < 0:
		return
	_who = who
	_off = false
	_let_go = false
	_time = 0.0
	_start = who.global_transform.orthonormalized()
	_from = _start
	if _mark == null:
		_mark = Node3D.new()
		_mark.name = "Seat"
		_mark.top_level = true
		add_child(_mark)
	_mark.global_transform = _from
	_how = _posture
	who.board(_mark)
	who.girl.pose_as(_how, HOP)
	_hush("jump", -20.0)
	set_physics_process(true)
	sat.emit(_at)


func _physics_process(delta: float) -> void:
	if _who == null or not is_instance_valid(_who):
		_forget()
		return
	if not _who.riding or _who._seat != _mark:
		# Something else has taken her along.
		if is_instance_valid(_who.girl) and _who.girl._posture == _how:
			_who.girl.pose_as()
		if not _off:
			rose.emit(_at)
		_forget()
		return
	_time += delta
	if _off:
		var gone := clampf(_time / (HOP * 0.85), 0.0, 1.0)
		_mark.global_transform = _arc(_from, _to, gone, 0.13)
		if gone >= 1.0:
			var who := _who
			_forget()
			who.launch(Vector3.ZERO)
		return
	var there := _place_of(_at)
	var part := clampf(_time / HOP, 0.0, 1.0)
	_mark.global_transform = _arc(_from, there, part, POSES[pose]["hop"]) if part < 1.0 else there
	if part >= 1.0 and _time - delta < HOP:
		_hush("land", -20.0)
	if not _who.girl._posture.is_valid():
		_who.girl.pose_as(_how)  # (she has eaten something, and sits as before)
	if Game.input_blocked():
		_let_go = false
		return
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if stick.length() < 0.3:
		_let_go = true
	if part < 1.0:
		return
	if Input.is_action_just_pressed("jump"):
		get_up()
	elif _let_go and stick.length() > 0.6:
		var up := there.basis.y
		var ahead: Vector3 = _who.rig.forward(up)
		get_up(ahead.cross(up) * stick.x - ahead * stick.y)


## The thing is taken away while she sits on it: she stands on her own feet.
func _exit_tree() -> void:
	if _who != null and is_instance_valid(_who) and _who.riding and _who._seat == _mark:
		_who.girl.pose_as()
		_who.launch(Vector3.ZERO)
	_forget()


func _forget() -> void:
	_who = null
	_off = false
	set_physics_process(false)


# ------------------------------------------------------------ places

## Where her marker is when she sits on seat number `i`.
func _place_of(i: int) -> Transform3D:
	var seat: Array = seats[i]
	var there := global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(float(seat[1]))), seat[0])
	there = there.orthonormalized()
	there.origin += there.basis.y * float(POSES[pose]["lift"])
	return there


func _nearest(from: Vector3) -> int:
	var best := -1
	var near := INF
	for i in seats.size():
		if taken.has(i):
			continue
		var d := _flat_distance(i, from)
		if d < near:
			near = d
			best = i
	return best


## Metres along the ground from `from` to a seat. (Far too much if the seat is on another floor.)
func _flat_distance(i: int, from: Vector3) -> float:
	var to: Vector3 = global_transform * (seats[i][0] as Vector3) - from
	var up := global_basis.y.normalized()
	var high := to.dot(up)
	if absf(high) > 1.3:
		return INF
	return (to - up * high).length()


## A hop from one place to another; `part` goes from 0 to 1.
func _arc(from: Transform3D, to: Transform3D, part: float, high: float) -> Transform3D:
	var soft := smoothstep(0.0, 1.0, part)
	var now := Transform3D(from.basis.slerp(to.basis, soft), from.origin.lerp(to.origin, soft))
	now.origin += to.basis.y * sin(part * PI) * high
	return now


## A free place on the ground beside the seat, `way` first of all.
func _way_off(way: Vector3) -> Transform3D:
	var seat: Transform3D = _place_of(_at)
	seat.origin -= seat.basis.y * float(POSES[pose]["lift"])
	var up: Vector3 = Planet.up(seat.origin)
	var ahead := -seat.basis.z
	var ways: Array[Vector3] = []
	if way != Vector3.ZERO:
		ways.append_array([way.normalized(), (way.normalized() + ahead * 0.8).normalized()])
	if pose in ["lie", "hammock", "recline"]:
		ways.append_array([seat.basis.x, -seat.basis.x, ahead])
	else:
		ways.append_array([ahead, (ahead + seat.basis.x).normalized(), (ahead - seat.basis.x).normalized(), seat.basis.x, -seat.basis.x])
	ways.append(-ahead)
	if planet != null:
		return _overboard(ways, way != Vector3.ZERO, seat.origin, up)
	for far: float in [STEP, STEP * 1.6]:
		for one in ways:
			one = (one - up * one.dot(up)).normalized()
			var spot: Variant = _free_spot(seat.origin + one * far, up)
			if spot != null:
				return Transform3D(Basis.looking_at(one, up), spot)
	return _start


## Out of a boat: where she pushes, if that is given, and else to dry land or a jetty close by before the water.
func _overboard(ways: Array[Vector3], chosen: bool, from: Vector3, up: Vector3) -> Transform3D:
	for one: Vector3 in (ways.slice(0, 2) if chosen else ways):
		one = (one - up * one.dot(up)).normalized()
		for far: float in [STEP, STEP * 1.6, STEP * 2.3]:
			var spot: Variant = _free_spot(from + one * far, up)
			if spot != null and (spot as Vector3).length() > float(planet.water_level) - 0.25:
				return Transform3D(Basis.looking_at(one, up), spot)
	var out := (ways[0] - up * ways[0].dot(up)).normalized()
	if not chosen and _start.origin.length() > float(planet.water_level):
		return _start
	if not chosen:
		out = global_basis.x
	var at := (from + out * 1.05).normalized()
	return Transform3D(Basis.looking_at(out, at), at * (float(planet.water_level) - 0.15))


## The floor near `at` where she can stand, or null.
func _free_spot(at: Vector3, up: Vector3) -> Variant:
	var space := get_world_3d().direct_space_state
	var not_her: Array[RID] = [_who.get_rid()]
	not_her.append_array(hull)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + up * 0.75, at - up * 1.2, 1 | 4, not_her))
	if hit.is_empty() or (hit["normal"] as Vector3).dot(up) < 0.6:
		return null
	var floor_at: Vector3 = hit["position"]
	if planet == null and (floor_at - _start.origin).dot(up) > 0.3:
		return null  # (on top of the table)
	var look := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.22
	body.height = 0.9
	look.shape = body
	look.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), floor_at + up * 0.57)
	look.collision_mask = 1 | 4
	look.exclude = not_her
	if not space.intersect_shape(look, 1).is_empty():
		return null
	return floor_at + up * 0.03


func _hush(sound: String, volume: float) -> void:
	Sfx.play(sound, volume, randf_range(0.94, 1.06))


# ------------------------------------------------------------ how she sits

## What she does there: see pose_as() in girl.gd. (Angles: the enum at the top of it.)
func _posture(seconds: float, _girl: Node) -> Dictionary:
	var t := seconds + _shift
	# She looks about: slowly from side to side, and now and then up.
	var look := Vector3(0.05 + 0.10 * sin(t * 0.41), 0.34 * sin(t * 0.55) + 0.24 * sin(t * 0.23 + 1.0), 0.05 * sin(t * 0.37 + 2.0))
	# Her legs dangle, sometimes more, sometimes less.
	var kick := 0.14 + 0.30 * smoothstep(-0.3, 0.6, sin(t * 0.42))
	var k := sin(t * 3.3)
	match pose:
		"floor":
			# (Her legs lie before her, from a cushion they slope down. Her knees bend so much that her heels touch the ground.)
			var toes := 0.05 * sin(t * 2.4)
			var high: float = seats[_at][0].y
			var left := lerpf(0.21, -0.34, smoothstep(0.02, 0.12, high))
			var right := left + 0.12
			var fall := (0.012 - high) / 0.13
			return {"pose": [PI * 0.5 + left, PI * 0.5 + right, left - asin(clampf(fall - sin(left), -1.0, 1.0)) + toes, right - asin(clampf(fall - sin(right), -1.0, 1.0)) - toes,
					-0.42, -0.42, 0.34, 0.34, 0.06, 0.06, 0.16, -0.14], "up": -0.29, "turn": Vector3.ZERO, "head": look}
		"recline":
			var rock := 0.06 * sin(t * 2.0)
			return {"pose": [1.02, 1.10, 0.36 + rock, 0.52 - rock, 0.16, 0.16, 0.30, 0.30, 0.55, 0.55, 0.06, 0.0], "up": -0.10, "turn": Vector3(0.80, 0.0, 0.0),
					"head": Vector3(-0.35, look.y * 0.6, 0.0), "eyes": _drowsy(seconds)}
		"hammock":
			# (the cloth is like a cradle: her head and her feet are higher than the middle of her)
			var toe := 0.10 * sin(t * 1.7)
			return {"pose": [0.34, 0.84, 0.10, 1.15 + toe, 2.75, 0.75, 0.42, 0.10, 1.55, 1.15, 0.10, 0.02 * sin(t * 1.3)], "up": 0.0, "turn": Vector3(1.36, 0.0, 0.0),
					"head": Vector3(0.05, look.y * 0.5, look.z), "eyes": _drowsy(seconds)}
		"lie":
			var breath := 0.02 * sin(t * 1.3)
			var foot := 0.10 * sin(t * 1.7)
			return {"pose": [0.10, 0.62, 0.08, 1.15 + foot, 2.75, 2.45, 0.42, 0.62, 1.55, 1.75, 0.10, breath], "up": 0.0, "turn": Vector3(1.52, 0.0, 0.0),
					"head": Vector3(-0.12, look.y * 0.5, look.z), "eyes": _drowsy(seconds)}
		"swing":
			# She helps it along: legs out on the way forward, tucked in on the way back.
			return {"pose": [1.42 + beat * 0.10, 1.42 + beat * 0.10, 0.95 - beat * 0.75, 0.95 - beat * 0.75, 0.10, 0.10, 0.30, 0.30, 0.45, 0.45, 0.04, -0.03 - beat * 0.10], "up": -0.29, "turn": Vector3.ZERO,
					"head": look * 0.6 + Vector3(beat * 0.08, 0.0, 0.0)}
	return {"pose": [1.44, 1.44, 1.22 + k * kick, 1.22 - k * kick, -0.14, -0.14, 0.24, 0.24, 0.10, 0.10, 0.05, -0.04 + 0.03 * sin(t * 0.8)], "up": -0.29, "turn": Vector3.ZERO, "head": look}


## Her eyes fall shut after a while, and open again now and then.
func _drowsy(seconds: float) -> float:
	return smoothstep(7.0, 10.0, seconds) * smoothstep(-0.75, -0.45, sin(seconds * 0.31 + 1.6))
