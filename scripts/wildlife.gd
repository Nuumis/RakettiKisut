extends Node3D
## The wild animals of one planet. They stroll (or hop, swim, flutter, float)
## about near their home spot, stop to look round, and turn to look at her when
## she comes near. She can pet the tame ones with □. Birds fly off a little way
## when she comes running.
##
## The animals have no physics: each is simply put on the ground (or the water)
## a little further along its way. What they look like is in critter.gd.
##
## A planet makes this, calls add_herd() for each group of animals, and adds it
## with world.gd's add_part().

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Critter := preload("res://scripts/critter.gd")

## How each kind gets about: [where, speed in metres per second, how far from home it goes].
const HABITS := {
	"rabbit": ["ground", 1.5, 7.0], "fox": ["ground", 1.3, 10.0], "hedgehog": ["ground", 0.45, 5.0],
	"frog": ["ground", 0.9, 3.5], "duck": ["water", 0.55, 4.0], "bird": ["ground", 0.8, 6.0],
	"penguin": ["ground", 0.7, 6.0], "turtle": ["ground", 0.3, 5.0], "crab": ["ground", 0.8, 5.0],
	"ladybug": ["ground", 0.5, 5.0], "snail": ["ground", 0.16, 4.0], "deer": ["ground", 1.0, 10.0],
	"doe": ["ground", 1.0, 10.0], "fawn": ["ground", 1.3, 8.0], "crane": ["ground", 0.6, 6.0],
	"monkey": ["ground", 1.4, 8.0], "parrot": ["ground", 0.7, 7.0],
	"cube_sheep": ["ground", 0.8, 6.0], "cube_chick": ["ground", 0.7, 4.0], "cube_pig": ["ground", 0.9, 6.0],
	"capybara": ["ground", 0.5, 5.0], "seal": ["ground", 0.35, 3.0],
	"butterfly": ["air", 0.9, 5.0], "jelly": ["air", 0.35, 9.0], "dolphin": ["leap", 4.2, 0.0],
}
## How high above the ground the ones in the air float: from and to, in metres.
const FLOATS := {"butterfly": [0.7, 1.7], "jelly": [2.6, 7.5]}
## The sound each makes when it is petted.
const VOICES := {"bird": "chirp", "penguin": "chirp", "duck": "bark", "seal": "bark", "deer": "bleat", "doe": "bleat",
		"fawn": "bleat", "crane": "chirp", "fox": "bark", "frog": "plop", "monkey": "monkey", "parrot": "chirp", "cube_sheep": "bleat", "cube_chick": "chirp", "cube_pig": "bark"}
## These do not mind being petted.
const TAME := ["rabbit", "fox", "hedgehog", "frog", "duck", "bird", "penguin", "turtle", "crab", "ladybug", "snail",
		"deer", "doe", "fawn", "crane", "capybara", "seal", "monkey", "parrot", "cube_sheep", "cube_chick", "cube_pig"]
const PET_REACH := 1.9
## They only move while she is at most this far away, in metres.
const AWAKE := 60.0
## A bird flies off when she comes this near, running.
const SCARED := 3.0


class Beast:
	var body: Critter
	var kind := ""
	var how := "ground"
	var home := Vector3.UP
	var place := Vector3.UP
	var goal := Vector3.UP
	var facing := Vector3.FORWARD
	var speed := 1.0
	var roam := 5.0
	var wait := 0.0
	var going := false
	var lift := 0.0
	var awake := true
	## The pool a water bird swims in: its middle and how far it may go from there.
	var pool_radius := 0.0
	## A bird in the air: how far along its flight it is (0 to 1), or -1 on the ground.
	var flight := -1.0
	var from := Vector3.UP
	var age := 0.0


## Set by the planet before this is added to it.
var world

var beasts: Array[Beast] = []

var _planet: Planet
var _rng := RandomNumberGenerator.new()
var _nearest: Beast
var _look_round := 0
var _planned: Array = []


## Asks for `count` animals of one kind. `variants` are the coats to pick from.
## Without a `home` each gets a place of its own somewhere on the planet.
func add_herd(kind: String, count: int, variants: Array, home := Vector3.ZERO, spread := 4.0) -> void:
	_planned.append([kind, count, variants, home, spread])


func _ready() -> void:
	add_to_group("interactable")
	_planet = world.planet
	_rng.seed = 4242
	for plan in _planned:
		_settle_herd(plan[0], plan[1], plan[2], plan[3], plan[4])


func _settle_herd(kind: String, count: int, variants: Array, home: Vector3, spread: float) -> void:
	var habit: Array = HABITS[kind]
	for i in count:
		var b := Beast.new()
		b.kind = kind
		b.how = habit[0]
		b.speed = habit[1] * _rng.randf_range(0.85, 1.15)
		b.roam = habit[2]
		b.age = _rng.randf() * 20.0
		var spot := _find_home(b, home, spread)
		if spot == Vector3.ZERO:
			continue
		b.home = spot
		b.place = spot
		b.goal = spot
		b.wait = _rng.randf_range(0.5, 6.0)
		b.facing = spot.cross(Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())).normalized()
		if FLOATS.has(kind):
			b.lift = _rng.randf_range(FLOATS[kind][0], FLOATS[kind][1])
		b.body = Critter.new()
		b.body.species = kind
		b.body.variant = variants[i % variants.size()]
		add_child(b.body)
		beasts.append(b)
		_show(b)


func _find_home(b: Beast, home: Vector3, spread: float) -> Vector3:
	if b.how == "water" or b.how == "leap":
		# `home` is the middle of the pool and `spread` how far from it they swim.
		b.pool_radius = spread
		return _near(home, spread * 0.7)
	for attempt in 60:
		var dir := _near(home, spread) if home != Vector3.ZERO else Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
		if b.how == "air" or (world.may_walk(dir) and (home != Vector3.ZERO or world.is_free(dir, 9.0, 0.5))):
			return dir
	return Vector3.ZERO


## A random place within `metres` of `middle`.
func _near(middle: Vector3, metres: float) -> Vector3:
	var east := middle.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var bearing := _rng.randf() * TAU
	return _planet.offset_dir(middle, east, middle.cross(east).normalized(),
			Vector2(cos(bearing), sin(bearing)) * sqrt(_rng.randf()) * metres)


# ------------------------------------------------------------ petting

func reach_distance(from: Vector3) -> float:
	_nearest = null
	var best := PET_REACH
	for b in beasts:
		if not b.awake or b.flight >= 0.0 or not TAME.has(b.kind):
			continue
		var distance := from.distance_to(b.body.global_position)
		if distance < best:
			best = distance
			_nearest = b
	# Anything else she can use there wins.
	return best + 0.45 if _nearest != null else INF


func prompt() -> String:
	return "[E]  Silitä (%s)" % Critter.NAMES.get(_nearest.kind, "eläin") if _nearest != null else ""


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest != null:
		pet(_nearest)


func pet(b: Beast) -> void:
	b.going = false
	b.wait = maxf(b.wait, 2.5)
	b.body.wiggle()
	Sfx.play(VOICES.get(b.kind, "blip"), -4.0, randf_range(0.9, 1.2))
	heart(self, b.body.global_position + b.place * (1.6 if b.kind in ["deer", "doe", "crane"] else (1.15 if b.kind == "monkey" else 0.75)), b.place)


## A dart or a snowball has landed at `point`: whoever is right there gives a hop.
func surprise(point: Vector3) -> void:
	for b in beasts:
		if b.awake and b.flight < 0.0 and b.body.global_position.distance_to(point) < 1.1:
			if b.kind in Critter.FLIERS:
				_take_wing(b)
				continue
			b.body.wiggle()
			Sfx.play(VOICES.get(b.kind, "blip"), -6.0, randf_range(1.1, 1.3))


## A little heart that floats up and is gone.
static func heart(parent: Node3D, at: Vector3, up: Vector3) -> void:
	var h := Node3D.new()
	var red := Mat.glow(Color("ff6f8f"))
	for side: float in [-1.0, 1.0]:
		Build.sphere(h, 0.07, red, Vector3(0.045 * side, 0.04, 0.0), Vector3(1.0, 1.0, 0.6), 8)
		Build.box(h, Vector3(0.09, 0.15, 0.05), red, Vector3(0.03 * side, -0.025, 0.0), Vector3(0.0, 0.0, 40.0 * side))
	Build.no_shadows(h)
	parent.add_child(h)
	h.global_position = at
	var camera := parent.get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(at) > 0.2:
		h.look_at(camera.global_position, up)
	var float_up := h.create_tween()
	float_up.tween_property(h, "global_position", at + up * 0.8, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	float_up.parallel().tween_property(h, "scale", Vector3.ONE * 0.05, 0.4).set_delay(0.7)
	float_up.tween_callback(h.queue_free)


# ------------------------------------------------------------ moving about

func _physics_process(delta: float) -> void:
	var girl: Vector3 = world.player.global_position
	var indoors: bool = world.player.indoors
	_look_round = (_look_round + 1) % 30
	for i in beasts.size():
		var b := beasts[i]
		if i % 30 == _look_round:
			# Those far away rest, to save work.
			b.awake = not indoors and b.body.global_position.distance_to(girl) < AWAKE
			b.body.set_process(b.awake)
		if not b.awake:
			continue
		b.age += delta
		match b.how:
			"leap":
				_leap(b, delta)
			_:
				if b.flight >= 0.0:
					_fly(b, delta)
				else:
					_live(b, delta, girl)


func _live(b: Beast, delta: float, girl: Vector3) -> void:
	var away := b.body.global_position.distance_to(girl)
	var notice := 8.0 if b.kind in ["deer", "doe", "fawn", "fox", "crane"] else 4.5
	b.body.watching = away < notice
	if b.body.watching:
		b.body.watch_point = girl + Planet.up(girl) * 0.8
	if b.kind in Critter.FLIERS and away < SCARED and world.player.velocity.length() > 5.0:
		_take_wing(b)
		return
	if away < 1.2 and b.how == "ground":
		b.going = false  # she is right beside it: wait for her
		b.wait = maxf(b.wait, 1.0)
	if not b.going:
		b.body.pace = 0.0
		b.wait -= delta
		if b.wait <= 0.0:
			_choose(b)
		if b.how != "ground":
			_show(b)
		return
	var flat := b.goal - b.place * b.goal.dot(b.place)
	var left := _planet.ground_radius * b.place.angle_to(b.goal)
	if left < 0.15 or flat.length() < 0.0001:
		b.going = false
		b.wait = _rng.randf_range(1.5, 7.0) if b.how != "air" else 0.3
		return
	var step := minf(b.speed * delta, left)
	b.place = b.place.slerp(b.goal, clampf(step / left, 0.0, 1.0)).normalized()
	b.body.pace = b.speed
	var want := (b.goal - b.place * b.goal.dot(b.place)).normalized()
	_turn(b, want, delta)
	_show(b)


func _turn(b: Beast, want: Vector3, delta: float) -> void:
	b.facing = (b.facing - b.place * b.facing.dot(b.place)).normalized()
	if want.length() > 0.5:
		var turn := b.facing.signed_angle_to(want, b.place)
		b.facing = b.facing.rotated(b.place, clampf(turn, -3.5 * delta, 3.5 * delta))


## Picks somewhere to go that it can get to in a straight line.
func _choose(b: Beast) -> void:
	b.wait = _rng.randf_range(1.0, 3.0)
	for attempt in 4:
		var spot := _near(b.home, b.roam if b.how != "water" else b.pool_radius)
		if b.how == "ground" and not _way_is_clear(b.place, spot):
			continue
		b.goal = spot
		b.going = true
		return


func _way_is_clear(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(1, ceili(_planet.ground_radius * from.angle_to(to) / 0.8))
	# (One that stands in something, because she has built it there, may first walk out.)
	var free: bool = world.may_walk(from)
	for i in range(1, steps + 1):
		if world.may_walk(from.slerp(to, float(i) / steps).normalized()):
			free = true
		elif free:
			return false
	return free


## Puts the body where the animal is.
func _show(b: Beast) -> void:
	var at: Vector3
	match b.how:
		"water":
			at = b.place * _planet.water_level
		"air":
			at = b.place * (maxf(_planet.height(b.place), _planet.ground_radius) + b.lift + sin(b.age * 0.7) * 0.3)
		_:
			at = _planet.ground_point(b.place)
	var up := _planet.up_at(at)
	if b.how == "air" and _planet.cube_edge > 0.0:
		at = _planet.ground_point(b.place)
		up = _planet.up_at(at)
		at += up * (b.lift + sin(b.age * 0.7) * 0.3)
	var facing := (b.facing - up * b.facing.dot(up)).normalized()
	b.body.transform = Transform3D(Basis.looking_at(facing, up), at)


# ---- a bird in the air

func _take_wing(b: Beast) -> void:
	for attempt in 8:
		var spot := _near(b.home, b.roam + 4.0)
		if world.may_walk(spot) and _planet.ground_radius * spot.angle_to(b.place) > 4.0:
			b.from = b.place
			b.goal = spot
			b.flight = 0.0
			b.going = false
			b.body.flying = true
			b.body.pace = 0.0
			Sfx.play("chirp", -10.0, randf_range(0.95, 1.3))
			return


func _fly(b: Beast, delta: float) -> void:
	var length := maxf(_planet.ground_radius * b.from.angle_to(b.goal), 1.0)
	b.flight = minf(b.flight + delta * 5.5 / length, 1.0)
	b.place = b.from.slerp(b.goal, b.flight).normalized()
	_turn(b, (b.goal - b.place * b.goal.dot(b.place)).normalized(), delta * 2.0)
	_show(b)
	b.body.global_position += _planet.up_at(b.body.global_position) * sin(b.flight * PI) * 3.2
	if b.flight >= 1.0:
		b.flight = -1.0
		b.body.flying = false
		b.wait = _rng.randf_range(2.0, 6.0)


# ---- a dolphin: swims round and round, and leaps out of the water now and then

func _leap(b: Beast, delta: float) -> void:
	var axis: Vector3 = b.home
	var east := axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var south := axis.cross(east).normalized()
	var round_it := _planet.ground_radius * sin(b.pool_radius / _planet.ground_radius)
	var angle := b.age * b.speed / round_it
	var out := b.pool_radius + 3.0 * sin(b.age * 0.21)
	b.place = _planet.offset_dir(axis, east, south, Vector2(cos(angle), sin(angle)) * out)
	var next := _planet.offset_dir(axis, east, south, Vector2(cos(angle + 0.02), sin(angle + 0.02)) * out)
	var ahead := (next - b.place * next.dot(b.place)).normalized()
	# One leap every few seconds; in between it is under water with its fin showing.
	var beat := fposmod(b.age, 5.0)
	var height := -0.45
	var tip := 0.0
	if beat < 1.3:
		height = -0.45 + sin(beat / 1.3 * PI) * 2.0
		tip = cos(beat / 1.3 * PI) * 0.9
		if beat < delta * 1.5 or beat > 1.3 - delta * 1.5:
			_planet.splash(b.place)
			if b.body.global_position.distance_to(world.player.global_position) < 25.0:
				Sfx.play("splash", -14.0)
	var frame := Basis.looking_at(ahead, b.place)
	frame = frame.rotated(frame.x, tip)
	b.body.transform = Transform3D(frame, b.place * (_planet.water_level + height))
