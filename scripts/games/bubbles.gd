extends Node3D
## Soap bubbles by the field for games: a tub of foam on a stump. She dips the hoop and blows:
## a tap gives a string of small ones, and the longer □ is held the bigger the bubble grows, until it
## is as big as a barrel (or bursts on her nose). They sail off with the wind, and two kittens run after them. A
## really big one takes a kitten along for a little flight, and one that has swallowed small ones grows. The
## ring of the obstacle course stands down the wind: each bubble that sails through it plays the next note of a tune.

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Hopscotch := preload("res://scripts/games/hopscotch.gd")
const SOAP := preload("res://shaders/game_bubble.gdshader")

## East of the football field's fence (village metres); she stands before the stump and blows eastward.
const AT := Vector2(50.7, 0.3)
const MOST := 22
const STANDS := Vector2(0.62, 0.35)
const BIGGEST := 0.60
## Held for longer than this it bursts.
const TOO_LONG := 2.7


class Bubble:
	var node: MeshInstance3D
	var at := Vector3.ZERO     # on the patch: right, up, back
	var speed := Vector3.ZERO
	var size := 0.1
	var age := 0.0
	var lasts := 7.0
	var on := false
	var rider = null           # a kitten inside
	var phase := 0.0
	var side := 0.0            # before or behind the ring, metres
	var rang := false
	var wobble := 0.0          # it has just swallowed another


## Set before it is added.
var world
var games

var ground: Patch
var stance: Stance
## "rest", "ready", "blows"
var phase := "rest"
var bubbles: Array[Bubble] = []
var cats: Array = []
var held := 0.0

var _t := 0.0
var _since := 9.0
var _growing: MeshInstance3D
var _hoop: Node3D
var _to_come := 0
var _next := 0.0
var _rides := {}              # kitten -> {"bubble", "time", "falls"}
var _again := {}              # kitten -> seconds before it leaps again
var _shot := Transform3D.IDENTITY
var _idle := 3.0
var _ring_at := Vector3.ZERO

var _hoop_at := Vector3.ZERO
var _hoop_way := Vector3.ZERO
var _tune := 0
var _note := 0


func _ready() -> void:
	ground = Patch.new()
	ground.name = "BubblePlace"
	ground.lay(world, world.village(AT), world.village(AT + Vector2(6.0, 2.2)))
	add_child(ground)
	var table := Node3D.new()
	Clay.still(table, "game_soap_table")
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.36
	round_.height = 0.62
	shape.shape = round_
	shape.position.y = 0.31
	body.add_child(shape)
	table.add_child(body)
	ground.stand_at(table, Vector2.ZERO, Vector2(0.0, 5.0))
	stance = Stance.new()
	stance.world = world
	stance.widest = 0.6
	stance.turning = 1.1
	stance.gone.connect(_leave)
	add_child(stance)
	var spot := Spot.new()
	spot.line = "[E]  Puhalla saippuakuplia"
	spot.near = 1.5
	spot.may = func() -> bool: return phase == "rest"
	spot.used.connect(begin)
	ground.add_child(spot)
	spot.position = ground.spot(Vector2(0.2, 0.1), 0.45)
	var soap := ShaderMaterial.new()
	soap.shader = SOAP
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 14
	for k in MOST + 1:
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = soap
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		if k == MOST:
			_growing = node
		else:
			var one := Bubble.new()
			one.node = node
			bubbles.append(one)
	for k in 2:
		var cat := FieldCat.new()
		Cast.dress(cat, Cast.named(["Kupla", "Hilla"][k]))
		cat.name = ["Kupla", "Hilla"][k]
		cat.voice = cat.name
		cat.ground = ground
		cat.at = _home(k)
		cat.way = Vector2(0.0, -1.0)
		cat.sitting = true
		cat.watching = true
		add_child(cat)
		cat.settle(0.016)
		cats.append(cat)
	ground.keep(Vector2(0.0, -1.5), Vector2(1.6, 2.4))
	world.horizon.watch(self, ground.dir(Vector2(0.0, -2.5)), 6.0, 3.0, true)


func _home(k: int) -> Vector2:
	return [Vector2(-1.05, -0.9), Vector2(1.75, -0.75)][k]


func begin() -> void:
	stance.start(ground.frame(STANDS, STANDS + Vector2(0.0, -5.0)))
	stance.line = "[E]  Puhalla"
	_hoop = Node3D.new()
	Clay.still(_hoop, "game_soap_hoop").rotation.x = -PI * 0.5 - 0.12
	world.player.girl.hold_thing(_hoop)
	world.player.girl.pose_as(_pose, 0.25)
	var from := ground.spot(STANDS + Vector2(2.35, 1.25), 1.15)
	var to := Transform3D(Basis(), from).looking_at(ground.spot(STANDS + Vector2(-0.15, -1.15), 0.85), from.normalized())
	_shot = to
	world.player.rig.show_from(func() -> Transform3D: return _shot, 0.9)
	phase = "ready"
	_t = 0.0
	_since = 9.0
	held = 0.0


func _leave() -> void:
	stance.stop()
	phase = "rest"
	held = 0.0
	_to_come = 0
	_growing.visible = false
	_hoop = null


func _physics_process(delta: float) -> void:
	_t += delta
	_since += delta
	if phase != "rest":
		_blow(delta)
	else:
		_idle -= delta
		if _idle < 0.0 and world.player.global_position.distance_to(ground.spot(Vector2.ZERO)) < 14.0:
			# The tub bubbles over by itself: come and see!
			_idle = randf_range(1.6, 3.4)
			_let_go(Vector3(0.05, 0.75, 0.0), Vector3(randf_range(-0.15, 0.25), 0.5, -0.2), randf_range(0.05, 0.11))
	if _hoop_at == Vector3.ZERO:
		_find_the_hoop()
	for one: Bubble in bubbles:
		if one.on:
			_drift(one, delta)
	for k in cats.size():
		_mind(cats[k], k, delta)


func _mouth() -> Vector3:
	return _ring_at if _ring_at != Vector3.ZERO else ground.spot(STANDS, 0.8)


## The hoop is where her hand has come to now.
func _process(_delta: float) -> void:
	if phase == "rest" or not is_instance_valid(_hoop) or not _hoop.is_inside_tree():
		_ring_at = Vector3.ZERO
		return
	_ring_at = _hoop.to_global(Vector3(0.0, -0.03, -0.253))
	if _growing.visible:
		var size := _size(held)
		_growing.global_position = _ring_at + stance.ahead() * size * 0.92 + _up_a_bit(size)


func _blow(delta: float) -> void:
	var player: CharacterBody3D = world.player
	var ahead := stance.ahead()
	if _to_come > 0:
		_next -= delta
		if _next <= 0.0:
			_to_come -= 1
			_next = 0.09
			var way := ground.flat(player.global_position, ahead)
			_let_go(_here(_mouth()), way * randf_range(1.3, 1.9) + Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.6), 0.0), randf_range(0.06, 0.13))
	var down := Input.is_action_pressed("interact") and _t > 0.45 and not Game.input_blocked()
	if down and _since > 0.30:
		held += delta
		phase = "blows"
		var size := _size(held)
		_growing.visible = held > 0.12
		var soft := 1.0 + 0.05 * sin(_t * 9.0)
		_growing.global_transform = Transform3D(Basis(player.global_basis.orthonormalized()).scaled(Vector3(size * soft, size / soft, size * (1.0 + 0.25 * exp(-held * 2.0)))), _mouth() + ahead * size * 0.92 + _up_a_bit(size))
		if held > TOO_LONG:
			# On her nose!
			_burst(_growing.global_position, size)
			_growing.visible = false
			held = 0.0
			_since = -0.55
			phase = "ready"
			player.girl.blink() if player.girl.has_method("blink") else null
	elif phase == "blows":
		phase = "ready"
		_growing.visible = false
		var size := _size(held)
		var way := ground.flat(player.global_position, ahead)
		if held < 0.30:
			_to_come = 5
			_next = 0.0
			Noises.play("bubble", -9.0, 1.7)
		else:
			_let_go(_here(_growing.global_position), way * lerpf(1.5, 0.75, size / BIGGEST) + Vector3(0.0, 0.25, 0.0), size)
			Noises.play("bubble", -4.0, lerpf(1.5, 0.6, size / BIGGEST))
		games.count("bubbles", "blown")
		held = 0.0
		_since = 0.0
	stance.may_turn = true


static func _size(seconds: float) -> float:
	return 0.07 + (BIGGEST - 0.07) * pow(clampf((seconds - 0.1) / 2.2, 0.0, 1.0), 0.8)


func _up_a_bit(size: float) -> Vector3:
	return world.player.global_position.normalized() * maxf(0.0, size - 0.45)


## A place in the world as metres on the patch: right, above the ground, back.
func _here(point: Vector3) -> Vector3:
	var flat := ground.where(point)
	return Vector3(flat.x, point.length() - ground.spot(flat).length(), flat.y)


func _let_go(at: Vector3, speed: Vector3, size: float) -> void:
	var oldest: Bubble = null
	for one: Bubble in bubbles:
		if not one.on:
			oldest = one
			break
		if one.rider == null and (oldest == null or one.age > oldest.age):
			oldest = one
	if oldest.on:
		_pop(oldest)
	oldest.on = true
	oldest.at = at
	oldest.speed = speed
	oldest.size = size
	oldest.age = 0.0
	oldest.lasts = randf_range(5.0, 9.0) + size * 5.0
	oldest.rider = null
	oldest.phase = randf() * TAU
	oldest.side = 0.0
	oldest.rang = false


func _drift(one: Bubble, delta: float) -> void:
	one.age += delta
	var t := one.age
	# The wind: slow, from the west, and it turns.
	var wind := Vector3(0.22 * sin(_t * 0.5 + one.phase), 0.0, -0.42 - 0.15 * sin(_t * 0.31))
	var wish := 1.15 + 0.55 * sin(one.phase * 3.0) + one.size * 0.8
	if one.rider != null:
		wish = 2.1
	wind.y = clampf((wish - one.at.y) * 0.5, -0.25, 0.42) + 0.10 * sin(t * 1.7 + one.phase)
	if _hoop_at != Vector3.ZERO and not one.rang:
		wind = _to_the_hoop(one, wind)
	one.speed = one.speed.lerp(wind, 1.0 - exp(-1.6 * delta))
	one.at += one.speed * delta
	if _hoop_at != Vector3.ZERO and not one.rang:
		_through_the_hoop(one)
	if one.size > 0.20 and one.age > 0.6:
		_swallow(one)
	var up := ground.dir(Vector2(one.at.x, one.at.z))
	var point := ground.spot(Vector2(one.at.x, one.at.z), one.at.y)
	one.wobble = maxf(0.0, one.wobble - delta * 1.6)
	var wave := 0.13 * one.wobble * sin(t * 15.0) + 0.035 * sin(t * 5.0 + one.phase) + 0.16 * exp(-t * 2.4) * sin(t * 17.0)
	one.node.visible = true
	one.node.global_transform = Transform3D(Basis(up.cross(ground.dir(Vector2(one.at.x, one.at.z - 1.0)) * -1.0).normalized(), up, Vector3.BACK).orthonormalized().scaled(Vector3(1.0 + wave, 1.0 - wave, 1.0 + wave) * one.size * smoothstep(-0.05, 0.12, t)), point)
	var girl: Vector3 = world.player.global_position + world.player.global_position.normalized() * 0.65
	if t > one.lasts or one.at.y < one.size * 0.7 and one.rider == null and t > 0.5 or t > 0.9 and one.rider == null and girl.distance_to(point) < one.size + 0.30:
		_pop(one)


## Where the ring of the course is on this patch, when that stands.
func _find_the_hoop() -> void:
	var course: Node = games.games.get("course")
	if course == null or course.pieces.size() < 5:
		return
	var ring: Node3D = course.pieces[4].node
	_hoop_at = _here(ring.to_global(Vector3(0.0, 1.06, 0.0)))
	var ahead := _here(ring.to_global(Vector3(0.0, 1.06, -1.0))) - _hoop_at
	ahead.y = 0.0
	_hoop_way = ahead.normalized() * (1.0 if ahead.dot(_hoop_at) > 0.0 else -1.0)


## The air is drawn through it a little: what comes near finds the middle.
func _to_the_hoop(one: Bubble, wind: Vector3) -> Vector3:
	var off := one.at - _hoop_at
	var before := -off.dot(_hoop_way)
	if before < -0.1 or before > 3.0 or off.length() > 3.2 or one.rider != null or one.size > 0.42:
		return wind
	# (First toward a place before it, then straight through.)
	var goal := _hoop_at - _hoop_way * maxf(0.0, before - 0.7) - one.at
	goal = goal if before > 0.7 else _hoop_way * 0.6 + goal * 1.5
	one.lasts = maxf(one.lasts, one.age + 1.5)
	return wind.lerp(goal.limit_length(0.75), smoothstep(3.0, 1.4, before))


func _through_the_hoop(one: Bubble) -> void:
	var off := one.at - _hoop_at
	var side := off.dot(_hoop_way)
	var was := one.side
	one.side = side
	if was >= 0.0 or side < 0.0 or (off - _hoop_way * side).length() > 0.62:
		return
	one.rang = true
	var tune: Array = Hopscotch.TUNES[(_tune + 3) % Hopscotch.TUNES.size()]
	var point := one.node.global_position
	Noises.at(world, point, "mallet", 0.0, pow(2.0, tune[_note] / 12.0))
	Puffs.stars(self, point, point.normalized())
	_note += 1
	if _note < tune.size():
		return
	_note = 0
	_tune += 1
	Noises.play("cheer", -10.0, 1.2)
	for cat: FieldCat in cats:
		if not _rides.has(cat):
			cat.play("leap", 0.08)
			Noises.at(world, cat.global_position, "giggle", -4.0, 1.15)
	games.reward("bubbles", 5)


## A big one takes in the small ones it meets.
func _swallow(one: Bubble) -> void:
	for other: Bubble in bubbles:
		if other == one or not other.on or other.rider != null or other.size > one.size or other.age < 0.6:
			continue
		if other.at.distance_to(one.at) > one.size + other.size * 0.6:
			continue
		one.size = minf(BIGGEST * 1.05, pow(pow(one.size, 3.0) + pow(other.size, 3.0) * 2.5, 1.0 / 3.0))
		one.lasts += 0.6
		one.wobble = 1.0
		other.on = false
		other.node.visible = false
		Noises.at(world, one.node.global_position, "bubble", -4.0, lerpf(1.4, 0.6, one.size / BIGGEST))


func _pop(one: Bubble) -> void:
	one.on = false
	one.node.visible = false
	_burst(one.node.global_position, one.size)
	if one.rider != null and _rides.has(one.rider):
		_rides[one.rider].falls = 0.0
		one.rider = null


func _burst(at: Vector3, size: float) -> void:
	Noises.at(world, at, "pop_soft", -6.0 + size * 8.0, clampf(1.5 - size * 1.2, 0.6, 1.5))
	var up := at.normalized()
	var side := up.cross(Vector3(0.3, 0.8, 0.5)).normalized()
	var other := up.cross(side)
	var many := clampi(int(4 + size * 12.0), 4, 10)
	for k in many:
		var a := TAU * k / many
		var way := (side * cos(a) + other * sin(a) + up * 0.6 * sin(a * 2.0 + 0.5)).normalized()
		Puffs.one(self, at + way * size * 0.8, way * (0.12 + size * 0.5), 0.016 + size * 0.03)


# ------------------------------------------------------------ the kittens

func _mind(cat: FieldCat, k: int, delta: float) -> void:
	_again[k] = float(_again.get(k, 0.0)) - delta
	if _rides.has(cat):
		_ride(cat, delta)
		return
	# The nearest bubble that is low enough and not too far.
	var goal: Bubble = null
	var best := 5.5
	for one: Bubble in bubbles:
		if not one.on or one.rider != null or one.age < 0.5:
			continue
		# (What sails for the ring is let be: they watch that.)
		if one.side < 0.0 and one.side > -2.7 and not one.rang and one.size < 0.42:
			continue
		var flat := Vector2(one.at.x, one.at.z)
		var far := flat.distance_to(cat.at) + maxf(0.0, one.at.y - 1.3) * 3.0 - one.size * 3.0 + (2.0 if (k == 0) != (one.phase < PI) else 0.0)
		if far < best and flat.length() < 7.5 and flat.y < 1.5:
			best = far
			goal = one
	cat.watch_point = goal.node.global_position if goal != null else (_growing.global_position if _growing.visible else world.player.global_position + world.player.global_position.normalized() * 0.6)
	if goal == null:
		if cat.come(_home(k), 2.2, delta, 0.15):
			cat.linger(delta, STANDS, 1.0)
	else:
		var flat := Vector2(goal.at.x, goal.at.z)
		var low := goal.at.y - goal.size
		if cat.playing == "leap" or cat.playing == "bat":
			cat.stay(delta)
			if cat.play_time > 0.26 and flat.distance_to(cat.at) < 0.45 + goal.size and low < 1.15:
				if goal.size > 0.42 and _rides.is_empty():
					_take_along(cat, goal)
				else:
					_pop(goal)
				_again[k] = randf_range(0.8, 2.2)
		elif cat.come(flat + goal_ahead(goal), 3.3, delta, 0.25) or flat.distance_to(cat.at) < 0.4:
			cat.stay(delta)
			cat.face(flat + Vector2(0.0, 0.01), delta)
			if low < 1.05 and _again[k] < 0.0:
				cat.play("leap" if low > 0.45 else "bat", 0.08)
				_again[k] = 1.0
	cat.at += (cat.at.normalized() * 0.55 - cat.at) * 0.3 if cat.at.length() < 0.55 else Vector2.ZERO
	cat.settle(delta)


func goal_ahead(one: Bubble) -> Vector2:
	return Vector2(one.speed.x, one.speed.z) * 0.35


## Into the big one: up it goes, all four paws in the air.
func _take_along(cat: FieldCat, one: Bubble) -> void:
	one.rider = cat
	one.lasts = one.age + 4.2
	_rides[cat] = {"bubble": one, "time": 0.0, "falls": -1.0, "from": Vector3(cat.at.x, 0.35, cat.at.y)}
	Noises.at(world, cat.global_position, "bubble", 0.0, 0.5)
	Noises.at(world, cat.global_position, "giggle", -2.0, 1.2)
	games.count("bubbles", "flights")


func _ride(cat: FieldCat, delta: float) -> void:
	var ride: Dictionary = _rides[cat]
	ride.time += delta
	cat.play("", 0.15)
	cat.sitting = false
	cat.going = Vector2.ZERO
	if ride.falls < 0.0:
		var one: Bubble = ride.bubble
		var into := smoothstep(0.0, 0.35, ride.time)
		var at: Vector3 = (ride.from as Vector3).lerp(one.at, into)
		cat.at = Vector2(at.x, at.z)
		cat.leaping = 0.75 + 0.25 * sin(ride.time * 7.0)
		cat.size = lerpf(1.0, 0.92, into)
		ride.high = at.y - 0.27
		cat.air = Transform3D(Basis(Vector3.RIGHT, 0.35 * sin(ride.time * 1.9)) * Basis(Vector3.BACK, 0.45 * sin(ride.time * 1.3)), Vector3(0.0, ride.high, 0.0))
	else:
		ride.falls += delta
		var high: float = float(ride.high) - 4.2 * ride.falls * ride.falls
		cat.size = 1.0
		cat.leaping = 0.8
		cat.air = Transform3D(Basis(), Vector3(0.0, maxf(0.0, high), 0.0))
		if high <= 0.0:
			cat.air = Transform3D.IDENTITY
			cat.leaping = 0.0
			_rides.erase(cat)
			cat.play("shake", 0.08)
			Noises.at(world, cat.global_position, "giggle", -3.0, 1.1)
			Puffs.ring(self, cat.global_position, cat.global_position.normalized(), 5, 0.3)
	cat.settle(delta)


# ------------------------------------------------------------ how she blows

func _pose(t: float, _girl: Node3D) -> Dictionary:
	var breath := clampf(held / 0.5, 0.0, 1.0) if phase == "blows" else 0.0
	var dip := sin(PI * clampf(_since / 0.30, 0.0, 1.0)) if _since >= 0.0 else 0.0
	var oh := 1.0 if _since < 0.0 else 0.0
	var follow := clampf(_since / 0.35, 0.0, 1.0)
	var arm := lerpf(0.98, 1.06, breath) - 0.75 * dip
	var sway := 0.03 * sin(t * 1.8)
	return {
		"pose": [0.10 + 0.10 * breath, -0.12 - 0.05 * breath, 0.08, 0.10, 0.25 + 0.5 * oh, arm + 0.2 * oh, 0.30 + 0.5 * oh, 0.06, 0.6, lerpf(0.42, 0.34, breath) + 0.3 * dip, 0.06, -0.04 - 0.12 * breath + 0.16 * oh],
		"up": -0.01 * breath,
		"turn": Vector3(0.0, sway, 0.0),
		"head": Vector3(-0.08 * breath + 0.22 * (1.0 - breath) * follow * (1.0 if _since < 3.0 else 0.0), 0.0, 0.0),
		"laugh": oh > 0.5 or _since > 0.5 and _since < 1.8,
		"eyes": 0.0 if _since < -0.25 else 1.0,
	}
