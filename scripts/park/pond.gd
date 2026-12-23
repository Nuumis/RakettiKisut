extends Node3D
## Life on the duck pond of the park: a duck family that swims in a row (mother, father, four ducklings, the smallest
## last) and comes to the shore for bread; a toy sailing boat that goes once round the pond with the wind and comes home.
## Two things to do on the shore, each a Spot (spot.gd): the bread box, and the post where the boat is tied.
##
## town_park.gd makes it, sets `world`, `middle` (a village position), `radius` and the two places on the shore.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Critter := preload("res://scripts/critter.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Spot := preload("res://scripts/park/spot.gd")
const LilyPads := preload("res://scripts/lily_pads.gd")

const FAMILY := [[0, 1.0], [1, 1.0], [0, 0.58], [0, 0.55], [0, 0.56], [0, 0.47]]   # [variant, size]
const DUCKLING := true
const GAP := [0.0, 0.62, 1.10, 1.46, 1.82, 2.18]    # how far behind the first each one swims
const CRUMBS := 7
const QUACKS := 5.0

## Set by town_park.gd.
var world
var middle := Vector2.ZERO
var radius := 4.0
var bread_at := Vector2.ZERO      # on the shore, from the middle: the box
var boat_at := Vector2.ZERO       # the post

var fed := 0

var _ducks: Array = []            # each {"node", "at", "way", "eats", "own"}
var _trail: PackedVector2Array = [] # where the first one has been, the newest last
var _goal := Vector2.ZERO
var _speed := 0.32
var _wait := 0.0
var _crumbs: Array = []           # [node, at, seconds until it lands]
var _boat: Node3D
var _post: Node3D
var _sail := -1.0                 # seconds since the boat left; less than 0: it is at home
var _boat_pos := Vector2.ZERO
var _boat_way := 0.0
var _boat_dock := Vector2.ZERO
var _calls := false
var _hand: Callable
var _hand_time := 9.0
var _dice := RandomNumberGenerator.new()
var _time := 0.0


var _big_leaves: Array = []
var _looked := false


func _ready() -> void:
	_dice.seed = 77
	var toward := (bread_at * 0.45)
	_goal = toward
	for k in 90:
		_trail.append(toward + Vector2(-0.4 + 0.03 * k, 2.2 - 0.024 * k).rotated(0.3))
	for k in FAMILY.size():
		var body := Critter.new()
		body.species = "duck"
		body.variant = FAMILY[k][0]
		var node := Node3D.new()
		node.add_child(body)
		body.scale = Vector3.ONE * float(FAMILY[k][1])
		body.swimming = true
		add_child(node)
		_ducks.append({"node": node, "body": body, "at": _trail[-1], "way": Vector2.UP, "eats": 0.0, "goal": Vector2.INF})
	# The box with bread.
	var box := Props.make("bread_box")
	world.stand(box, _dir(bread_at * 1.16 + bread_at.orthogonal().normalized() * 0.55), _dir(Vector2.ZERO))
	world.note_thing(_dir(bread_at * 1.16), 0.4)
	var feeding := Spot.new()
	feeding.words = func() -> String: return "" if _hand_time < 1.4 or world.player.riding else "Syötä sorsia"
	feeding.does = _throw
	add_child(feeding)
	feeding.global_position = _shore(bread_at * 1.10)
	# The boat, tied to its post.
	var post := Props.make("bucket")
	world.stand(post, _dir(boat_at * 1.18 + boat_at.orthogonal().normalized() * 0.5), _dir(Vector2.ZERO))
	_boat = Props.make("toy_boat")
	add_child(_boat)
	_boat_dock = boat_at * 0.66
	_boat_pos = _boat_dock
	_boat_way = boat_at.orthogonal().angle()
	var sailing := Spot.new()
	sailing.words = func() -> String:
		if world.player.riding:
			return ""
		return "Lähetä vene matkaan" if _sail < 0.0 else ("" if _calls else "Kutsu vene")
	sailing.does = _send
	add_child(sailing)
	sailing.global_position = _shore(boat_at * 1.10)
	_float_boat(0.0)


func _dir(at: Vector2) -> Vector3:
	return world.around(middle, at)


func _shore(at: Vector2) -> Vector3:
	return world.planet.ground_point(_dir(at)) + _dir(at) * 0.3


func _on_water(at: Vector2) -> Vector3:
	return _dir(at) * float(world.planet.water_level)


# ------------------------------------------------------------ bread

## The big leaves one can jump on (lily_pads.gd): ducks, bread and the boat go round them. [middle, how wide]
func _off_leaves(at: Vector2, room: float) -> Vector2:
	if not _looked:
		_looked = true
		var here := _dir(Vector2.ZERO)
		var east := (_dir(Vector2.RIGHT) - here).normalized()
		var south := (_dir(Vector2.DOWN) - here).normalized()
		for part in world.get_children():
			if part.get_script() == LilyPads:
				for leaf: Dictionary in part._leaves:
					var there := (leaf["node"] as Node3D).global_position.normalized()
					var at_leaf := Vector2(there.dot(east), there.dot(south)) * float(world.planet.ground_radius)
					if there.dot(here) > 0.9 and at_leaf.length() < radius + 1.0:
						_big_leaves.append([at_leaf, float(leaf["size"])])
	for leaf: Array in _big_leaves:
		var out := at - (leaf[0] as Vector2)
		var need: float = float(leaf[1]) + room
		if out.length() < need:
			at = (leaf[0] as Vector2) + (out.normalized() if out.length() > 0.01 else Vector2.RIGHT) * need
	return at


func _throw() -> void:
	var player = world.player
	player.face_toward(_dir(bread_at * 0.3))
	fed += 1
	_hand_time = 0.0
	_hand = _posture
	player.girl.pose_as(_hand, 0.12)
	Sfx.play("cloth", -16.0, 1.5)
	var from: Vector3 = player.global_position + player.global_position.normalized() * 0.75
	for k in CRUMBS:
		var crumb := MeshInstance3D.new()
		var lump := SphereMesh.new()
		lump.radius = 0.030
		lump.height = 0.045
		lump.radial_segments = 6
		lump.rings = 3
		lump.material = Mat.cel(Color("f2d59b"), Color("c99a58"))
		crumb.mesh = lump
		crumb.top_level = true
		crumb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(crumb)
		var at := bread_at * _dice.randf_range(0.42, 0.72) + bread_at.orthogonal().normalized() * _dice.randf_range(-1.1, 1.1)
		at = _off_leaves(at, 0.18 + 0.12 * (k % 3))
		_crumbs.append([crumb, at, 0.30 + 0.45 + 0.05 * k, from, 0.45 + 0.05 * k])
	_wait = 0.0
	for duck: Dictionary in _ducks:
		duck["goal"] = Vector2.INF
	get_tree().create_timer(0.9).timeout.connect(func() -> void: Sfx.play("bark", -16.0, 1.7))


## Her right arm swings back and throws.
func _posture(_seconds: float, _girl: Node) -> Dictionary:
	var t := _hand_time
	var back := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.24, 0.36, t))
	var out := smoothstep(0.24, 0.40, t) * (1.0 - smoothstep(0.7, 1.0, t))
	return {"pose": [null, null, null, null, 0.1 * out, -0.7 * back + 1.55 * out, 0.12, 0.25, 0.25, 0.7 * back + 0.1 * out, null, null], "turn": Vector3.ZERO, "up": 0.0, "laugh": t > 0.4, "tail": 0.9}


# ------------------------------------------------------------ the boat

func _send() -> void:
	if _sail < 0.0:
		_sail = 0.0
		_calls = false
		Sfx.play("splash", -16.0, 1.5)
		world.player.face_toward(_dir(Vector2.ZERO))
	else:
		_calls = true
		Sfx.play("whistle", -8.0)


func _sail_on(delta: float) -> void:
	_sail += delta
	var goal := Vector2.from_angle(boat_at.angle() + 0.35 + _sail * 0.115) * radius * (0.62 + 0.10 * sin(_sail * 0.31))
	var home := _calls or _sail > 48.0
	if home:
		goal = _boat_dock
	goal = _off_leaves(goal, 0.6)
	var want := (goal - _boat_pos).angle() if goal.distance_to(_boat_pos) > 0.05 else _boat_way
	var turn := clampf(angle_difference(_boat_way, want), -1.1 * delta, 1.1 * delta)
	_boat_way += turn
	var speed := 0.62 + 0.20 * sin(_sail * 0.8)
	if home:
		speed *= clampf(goal.distance_to(_boat_pos) / 0.8, 0.25, 1.0)
		if goal.distance_to(_boat_pos) < 0.10:
			_sail = -1.0
			Sfx.play("wood", -14.0, 1.2)
	var next := _boat_pos + Vector2.from_angle(_boat_way) * speed * delta
	var beside := _off_leaves(next, 0.3)
	if beside != next:
		# It slides along the edge of the leaf, whichever way is nearer.
		var along := (beside - next).normalized().orthogonal()
		along *= signf(along.dot(goal - _boat_pos) + 0.001)
		_boat_way = rotate_toward(_boat_way, along.angle(), delta * 4.0)
		beside = _off_leaves(beside + along * speed * delta, 0.3)
	_boat_pos = beside
	if _boat_pos.length() > radius * 0.86:
		_boat_pos = _boat_pos.normalized() * radius * 0.86


func _float_boat(delta: float) -> void:
	if _sail >= 0.0:
		_sail_on(delta)
	var here := _on_water(_boat_pos)
	var ahead := _on_water(_boat_pos + Vector2.from_angle(_boat_way) * 0.3)
	var frame: Basis = world.planet.upright_basis(here.normalized(), ahead.normalized())
	var heel := 0.20 * clampf(_sail, 0.0, 1.0) + 0.05 * sin(_time * 1.7)
	_boat.global_transform = Transform3D(frame * Basis(Vector3.FORWARD, heel) * Basis(Vector3.RIGHT, 0.04 * sin(_time * 1.2)), here + here.normalized() * 0.012 * sin(_time * 1.5))


# ------------------------------------------------------------ the ducks

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(_boat.global_position) > 3000.0:
		return
	_time += delta
	if _hand_time < 1.4:
		_hand_time += delta
		if _hand_time >= 1.05 and _hand.is_valid():
			if world.player.girl._posture == _hand:
				world.player.girl.pose_as()
			_hand = Callable()
	_fly_crumbs(delta)
	_float_boat(delta)
	_swim(delta)


func _fly_crumbs(delta: float) -> void:
	for crumb: Array in _crumbs:
		if crumb[2] <= 0.0:
			continue
		crumb[2] -= delta
		var part := clampf(1.0 - crumb[2] / float(crumb[4]), 0.0, 1.0)
		var to := _on_water(crumb[1])
		var from: Vector3 = crumb[3]
		crumb[0].visible = part > 0.0
		crumb[0].global_position = from.lerp(to, part) + to.normalized() * 0.7 * sin(part * PI)
		if crumb[2] <= 0.0:
			crumb[0].global_position = to
			world.planet.splash(to)
			Sfx.play("plop", -20.0, _dice.randf_range(1.4, 1.8))


func _swim(delta: float) -> void:
	var lead: Dictionary = _ducks[0]
	var bread := _crumbs.any(func(c: Array) -> bool: return c[2] <= 0.0)
	if bread:
		_goal = bread_at * 0.62
	elif _goal.distance_to(lead["at"]) < 0.3 or _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_goal = Vector2.from_angle(_dice.randf() * TAU) * radius * _dice.randf_range(0.2, 0.74)
			_wait = _dice.randf_range(2.0, 6.0) if _dice.randf() < 0.4 else 0.0
	_speed = move_toward(_speed, 0.95 if bread else 0.32, delta * 0.7)
	for k in _ducks.size():
		var duck: Dictionary = _ducks[k]
		var old: Vector2 = duck["at"]
		var goal: Vector2
		var speed := _speed
		var own := _own_crumb(k) if bread else -1
		if own >= 0:
			goal = _crumbs[own][1]
			speed = 1.05 if FAMILY[k][1] > 0.9 else 0.86
			if old.distance_to(goal) < 0.16 + 0.12 * float(FAMILY[k][1]):
				duck["eats"] += delta
				goal = old
				if duck["eats"] > 0.7:
					duck["eats"] = 0.0
					(_crumbs[own][0] as Node).queue_free()
					_crumbs.remove_at(own)
					bread = _crumbs.any(func(c: Array) -> bool: return c[2] <= 0.0)
		elif k == 0:
			goal = _goal
		else:
			goal = _behind(GAP[k])
			speed = clampf(old.distance_to(goal) * 2.4, 0.0, 1.35)
		var way := goal - old
		if way.length() > 0.02:
			var step := way.limit_length(speed * delta)
			duck["at"] = _off_leaves(old + step, 0.10 + 0.16 * float(FAMILY[k][1]))
			duck["way"] = (duck["way"] as Vector2).slerp(way.normalized(), 1.0 - exp(-4.0 * delta)).normalized() if (duck["way"] as Vector2).dot(way) > -0.99 * way.length() else way.normalized()
			if step.length() > way.length() * 0.9 and k > 0 and own < 0:
				pass
		var here := _on_water(duck["at"])
		var ahead := _on_water(duck["at"] + (duck["way"] as Vector2) * 0.4)
		var bob := 0.010 * sin(_time * 2.1 + k * 1.3)
		(duck["node"] as Node3D).global_transform = Transform3D(world.planet.upright_basis(here.normalized(), ahead.normalized()), here + here.normalized() * bob)
		duck["body"].pace = (duck["at"] as Vector2).distance_to(old) / maxf(delta, 0.001)
		duck["body"].mood = "eat" if duck["eats"] > 0.0 else ""
	if _trail.is_empty() or _trail[-1].distance_to(lead["at"]) > 0.05:
		_trail.append(lead["at"])
		if _trail.size() > 90:
			_trail.remove_at(0)


## Which crumb is hers: each takes the nearest one that nobody before her in the row wants. The little ones come last.
func _own_crumb(k: int) -> int:
	var free: Array = range(_crumbs.size()).filter(func(i: int) -> bool: return _crumbs[i][2] <= 0.0)
	for j in k + 1:
		if free.is_empty():
			return -1
		var best: int = free[0]
		for i: int in free:
			if (_ducks[j]["at"] as Vector2).distance_to(_crumbs[i][1]) < (_ducks[j]["at"] as Vector2).distance_to(_crumbs[best][1]):
				best = i
		if j == k:
			return best
		free.erase(best)
	return -1


## The place so many metres behind the first one, along the way it has swum.
func _behind(metres: float) -> Vector2:
	var left := metres
	var at: Vector2 = _ducks[0]["at"]
	for i in range(_trail.size() - 1, -1, -1):
		var step := at.distance_to(_trail[i])
		if step >= left:
			return at.lerp(_trail[i], left / maxf(step, 0.001))
		left -= step
		at = _trail[i]
	return at
