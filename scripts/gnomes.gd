extends Node3D
## The gnomes of the mushroom houses (wild.gd). By night they dance in a ring; by day one of them potters about before his house.
## They are shy: when she comes running they scamper home and shut the door. But if she stands still for a while, they come out
## again one by one, and go on with their dance, even if she stands in the middle of it.
##
##     var folk := Gnomes.new()
##     world.add_part(folk, "NightGnomes")
##     folk.dance(middle, 1.6)              # where, and how wide the ring is
##     folk.live(door)                      # one that dances and has his door there: once for each of them
##     folk.potter(door, [here, there])     # one that goes from one place to the next instead

const Nature := preload("res://scripts/nature.gd")

const HATS := [
	{},
	{"hat": [Color("f0b43c"), Color("b8742c")], "coat": [Color("7a9a5e"), Color("4d6e4c")]},
	{"hat": [Color("5f9fc0"), Color("3a6a92")], "coat": [Color("b06a4c"), Color("7d4640")]},
	{"hat": [Color("7fb05c"), Color("4b7d4c")], "coat": [Color("a8628c"), Color("744468")]},
	{"hat": [Color("e07a94"), Color("a44a70")], "coat": [Color("5b8a94"), Color("3c6070")]},
]
const FAR := 46.0        # from so far away they are not seen, and do nothing
const STILL := 2.6       # seconds she must stand still before they come out again
const WALKS := 0.95      # metres in a second
const RUNS := 2.7

enum { INSIDE, OUT, HOME }

## Set by add_part().
var world

var _all: Array[Dictionary] = []  # {node, door, place, state, wait, places, next, phase, size}
var _middle := Vector3.UP
var _wide := 1.6
var _still := 0.0
var _speed := 0.0
var _was := Vector3.ZERO
var _turn := 0.0


func dance(middle: Vector3, wide: float) -> void:
	_middle = middle
	_wide = wide


func live(door: Vector3, places: Array = []) -> void:
	var i := _all.size()
	var node := Nature.shape("gnome", HATS[i % HATS.size()])
	var size: float = [1.0, 0.88, 1.08, 0.94, 0.82][i % 5]
	# (He is at his door from the beginning, or horizon.gd would not know where on the planet he is.)
	node.transform = Transform3D(world.planet.upright_basis(door, world.planet.plaza_dir) * size, world.planet.ground_point(door))
	node.visible = false
	add_child(node)
	_all.append({"node": node, "door": door, "place": door, "state": INSIDE, "wait": 0.6 + 0.7 * i, "places": places, "next": 0, "phase": i * 1.7, "size": size, "ahead": Vector3.ZERO})


func potter(door: Vector3, places: Array) -> void:
	_middle = door
	live(door, places)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	visible = camera != null and camera.global_position.distance_to(to_global(world.planet.ground_point(_middle))) < FAR
	if not visible:
		return
	delta = minf(delta, 0.1)
	var her: Node3D = world.get("player")
	var here: bool = her != null and her.get("planet") == world.planet and her.is_visible_in_tree()
	var she := to_local(her.global_position) if here else Vector3.INF
	if here:
		_speed = lerpf(_speed, she.distance_to(_was) / maxf(delta, 0.001), minf(delta * 8.0, 1.0)) if _was.is_finite() else 0.0
	_was = she
	_still = _still + delta if _speed < 0.35 else 0.0
	_turn += delta * 0.22
	for i in _all.size():
		var one := _all[i]
		# How near she may come depends on how fast she comes.
		if one["state"] == OUT and here and (one["node"] as Node3D).position.distance_to(she) < 1.1 + minf(_speed, 9.0) * 0.72 and _speed > 0.9:
			_scatter()
			break
	var calm: bool = not here or _still > STILL or she.distance_to(world.planet.ground_point(_middle)) > _wide + 9.0
	for i in _all.size():
		_live(_all[i], i, delta, calm, she)


## All of them have seen her: a little jump, and home.
func _scatter() -> void:
	var ran := 0
	for one in _all:
		if one["state"] == OUT:
			one["state"] = HOME
			one["wait"] = 0.05 + 0.07 * ran
			ran += 1
	if ran > 0:
		Sfx.paws("gnome_giggle", -9.0, randf_range(0.95, 1.1))


func _live(one: Dictionary, i: int, delta: float, calm: bool, she: Vector3) -> void:
	var planet: Node3D = world.planet
	var node: Node3D = one["node"]
	var place: Vector3 = one["place"]
	var goal: Vector3 = one["door"]
	var fast := RUNS
	var look := Vector3.ZERO       # where he looks when he does not walk
	var steps := 9.0
	one["wait"] = float(one["wait"]) - delta if one["state"] != INSIDE or calm else 0.5 + 0.55 * i
	match one["state"]:
		INSIDE:
			if float(one["wait"]) <= 0.0:
				one["state"] = OUT
				one["wait"] = 0.0
				one["place"] = one["door"]
				node.visible = true
				node.scale = Vector3.ONE * 0.02
			return
		OUT:
			fast = WALKS
			if (one["places"] as Array).is_empty():
				# Round and round, each at his own place in the ring, with his face to the middle.
				var frame: Basis = planet.upright_basis(_middle, planet.plaza_dir)
				goal = planet.offset_dir(_middle, frame.x, frame.z, Vector2.from_angle(_turn + i * TAU / _all.size()) * _wide)
				look = _middle
			else:
				goal = one["places"][one["next"]]
				if place.distance_to(goal) * planet.ground_radius < 0.08:
					look = she.normalized() if she.is_finite() and she.distance_to(node.position) < 7.0 else goal.lerp(one["door"], -1.0).normalized()
					if float(one["wait"]) < -5.0 - 2.0 * i:
						one["wait"] = 0.0
						one["next"] = (int(one["next"]) + 1) % (one["places"] as Array).size()
				else:
					one["wait"] = 0.0
			if she.is_finite():
				# (Round her, if she stands in the way.)
				var off: Vector3 = goal - she.normalized()
				if off.length() * planet.ground_radius < 0.62:
					goal = (she.normalized() + (off if off.length() > 0.0001 else planet.upright_basis(goal, _middle).x).normalized() * 0.62 / planet.ground_radius).normalized()
		HOME:
			steps = 17.0
			if float(one["wait"]) > 0.0:
				goal = place
	var way := goal - place
	var left: float = way.length() * planet.ground_radius
	var moves := left > 0.03
	if moves:
		var step: float = minf(fast * delta, left) / float(planet.ground_radius)
		one["place"] = (place + way.normalized() * step).normalized()
		look = goal if look == Vector3.ZERO or left > 0.35 else look
	place = one["place"]
	var phase: float = float(one["phase"]) + delta * (steps if left > 0.012 or look == _middle else 0.0)
	one["phase"] = phase
	# At his door he is gone in the twinkling of an eye; and he comes out of it in the same way.
	var size: float = one["size"]
	var small := node.scale.x / size
	if one["state"] == HOME and left < 0.06:
		small = move_toward(small, 0.0, delta * 8.0)
		if small <= 0.02:
			one["state"] = INSIDE
			one["wait"] = 0.5 + 0.55 * i
			node.visible = false
			node.scale = Vector3.ONE * 0.02
			return
	else:
		small = move_toward(small, 1.0, delta * 5.0)
	# Which way he faces: he turns there softly, waddles, and hops a little at each step.
	var ahead: Vector3 = one["ahead"]
	var wish: Vector3 = look - place * look.dot(place) if look != Vector3.ZERO else ahead
	if wish.length() > 0.0001:
		ahead = wish.normalized() if ahead == Vector3.ZERO else ahead.slerp(wish.normalized(), minf(delta * 9.0, 1.0)).normalized()
	ahead = (ahead - place * ahead.dot(place)).normalized()
	one["ahead"] = ahead
	var beat := sin(phase)
	var steady := Basis(ahead.cross(place).normalized(), place, -ahead)
	var hop := absf(beat) * (0.05 if steps < 10.0 else 0.09) * size
	if one["state"] == HOME and float(one["wait"]) > 0.0:
		hop = 0.14 * size  # (startled)
	node.transform = Transform3D((steady * Basis(Vector3.BACK, beat * 0.13)).scaled_local(Vector3.ONE * maxf(size * small, 0.02)), planet.ground_point(place) + place * hop)
