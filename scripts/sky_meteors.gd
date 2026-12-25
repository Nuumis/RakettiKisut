extends Node3D
## What flies about the two planets that hang close together (sky_quest.gd): six small meteors, three in a ring round the
## clearing of the lake planet and three over the forest planet, and after them one that is big and fast and flies between
## the two. They are quiet, hit nobody, and fall softly on open ground away from her.
##
## There is one of this for both planets, in space itself (space.gd moves the planets under it), so that the meteors go on
## when she jumps from one to the other.

const Meteor := preload("res://scripts/meteor.gd")
const Painted := preload("res://scripts/painted.gd")
const Critter := preload("res://scripts/critter.gd")
const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const World := preload("res://scripts/world.gd")

## The small ones: metres a second, metres above the ground, how wide their circles are (radians round the planet).
const PACE := 2.2
const HIGH := 9.0
const RINGS := [0.55, 0.35]
## The big one: how far from the line between the two planets, metres a second, and how slowly it goes for a moment after a
## hit, or when nobody has hit it for a long time.
const BIG_RING := 23.0
const BIG_PACE := 8.0
const BIG_SLOW := 3.2
const BIG_HITS := 3
const PATIENT := 25.0
## All of them together are no louder than one: only the nearest is heard.
const LOUDEST := -27.0
const HEARD := 38.0
const SILENT := -60.0

## Set by sky_quest.gd.
var space

var rocks: Array[Rock] = []
var _look: Node3D
var _rumble: AudioStreamPlayer
var _time := 0.0
var _angle := 0.0
var _pace := BIG_PACE
var _since_hit := 0.0


func _ready() -> void:
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = Sfx.rumble()
	_rumble.volume_db = SILENT
	add_child(_rumble)


## How far the story is, when it is told here now; otherwise -1.
func _step() -> int:
	if space.here == null or space.here.neighbour == null or not space.here.built or not space.here.neighbour.built:
		return -1
	return int(Game.extra.get("sky", 0))


func _process(delta: float) -> void:
	var step := _step()
	var wanted := 6 if step == 1 else 1 if step == 3 else 0
	if wanted == 0 or rocks.is_empty() or rocks[0].big != (step == 3):
		_set_out(step)
	_time += delta
	var near := INF
	for rock in rocks.duplicate():
		if rock.falling >= 0.0:
			_fall(rock, delta)
		elif rock.big:
			_fly_big(rock, delta)
		else:
			_fly(rock)
		if is_instance_valid(rock) and not rock.is_queued_for_deletion():
			rock.look.rotation += Vector3(0.5, 0.8, 0.3) * delta * (3.0 if rock.falling >= 0.0 else 1.0)
			near = minf(near, rock.global_position.distance_to(space.player.global_position))
	var heard: bool = near < HEARD and not space.player.indoors
	if heard and not _rumble.playing:
		_rumble.play()
	elif not heard and _rumble.playing:
		_rumble.stop()
	_rumble.volume_db = lerpf(LOUDEST, SILENT, clampf((near - 8.0) / (HEARD - 8.0), 0.0, 1.0))


## Puts in the sky what belongs there at this step of the story, and takes away the rest.
func _set_out(step: int) -> void:
	for rock in rocks:
		if rock.falling < 0.0:
			rock.queue_free()
	rocks = rocks.filter(func(rock: Rock) -> bool: return rock.falling >= 0.0)
	if step == 1:
		var done: Array = preload("res://scripts/sky_quest.gd").shot()
		for k in 6:
			if not done.has(k) and not rocks.any(func(rock: Rock) -> bool: return rock.number == k):
				_add(k, false)
	elif step == 3 and rocks.is_empty():
		_add(0, true)
		_angle = randf() * TAU
		_since_hit = 0.0


func _add(k: int, big: bool) -> void:
	if _look == null:
		var wood := Painted.new()
		Meteor._stone(wood, Transform3D.IDENTITY, [Color("ffb650")], [[Color("b04a35")], [Color("8d3833")], [Color("c65b3a")], [Color("9c4034")]])
		_look = wood.shown(false)
	var rock := Rock.new()
	rock.number = k
	rock.big = big
	rock.sky = self
	rock.left = BIG_HITS if big else 1
	rock.radius = 2.6 if big else 1.3
	rock.look = Build.pivot(rock)
	rock.look.add_child(_look.duplicate())
	rock.look.scale = Vector3.ONE * (1.7 if big else 0.62)
	Critter.halo(rock, Color("ff8a3c"), Vector3.ZERO, 10.0 if big else 4.2).material_override.set_shader_parameter("strength", 0.26)
	rock.add_child(_trail(big))
	Build.no_shadows(rock)
	add_child(rock)
	rocks.append(rock)
	if big:
		_fly_big(rock, 0.0)
	else:
		_fly(rock)


func _trail(big: bool) -> CPUParticles3D:
	var trail := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.5 if big else 0.22
	puff.height = puff.radius * 2.0
	puff.radial_segments = 6
	puff.rings = 3
	trail.mesh = puff
	trail.material_override = Mat.glow(Color("f0c080"))
	trail.amount = 26 if big else 14
	trail.lifetime = 1.6 if big else 2.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	trail.scale_amount_curve = shrink
	trail.local_coords = false
	trail.add_to_group("loose_smoke")
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.5
	trail.scale_amount_min = 0.4
	return trail


## The planet a small one goes round: the first three the lake planet, the others the forest planet.
func _land_of(rock: Rock) -> Node3D:
	var first: Node3D = space.here if space.here.neighbour_is_ahead() else space.here.neighbour
	return first if rock.number < 3 else first.neighbour


func _fly(rock: Rock) -> void:
	var land := _land_of(rock)
	var own := 0 if rock.number < 3 else 1
	# (On the lake planet round the clearing, on the forest planet round the wood south of the landing place.)
	var middle: Vector3 = land.clearing() if own == 0 else land.village(Vector2(0.0, 18.5))
	var frame: Basis = land.planet.upright_basis(middle, land.planet.plaza_dir if own == 0 else land.clearing())
	var wide: float = RINGS[own]
	var round_it: float = _time * PACE / ((land.planet.ground_radius + HIGH) * sin(wide)) + rock.number * TAU / 3.0
	var dir: Vector3 = (middle * cos(wide) + (frame.x * cos(round_it) + frame.z * sin(round_it)) * sin(wide)).normalized()
	rock.global_position = land.global_position + dir * (land.planet.ground_radius + HIGH + 0.5 * sin(_time * 0.9 + rock.number))


func _fly_big(rock: Rock, delta: float) -> void:
	_since_hit += delta
	var wanted := BIG_SLOW if (rock.left < BIG_HITS and _since_hit < 1.6) or _since_hit > PATIENT else BIG_PACE
	_pace = move_toward(_pace, wanted, delta * 6.0)
	_angle += _pace / BIG_RING * delta
	rock.global_position = _on_the_ring(_angle)


## A place on the big one's circle, half way between the two planets.
func _on_the_ring(angle: float) -> Vector3:
	var axis := World.ACROSS.normalized()
	var x := axis.cross(Vector3.UP).normalized()
	var z := axis.cross(x)
	var middle: Vector3 = (space.here.global_position + space.here.neighbour.global_position) * 0.5
	return middle + (x * cos(angle) + z * sin(angle)) * BIG_RING + axis * 0.9 * sin(_time * 0.8)


## Somebody hit it.
func hit(rock: Rock) -> void:
	if rock.falling >= 0.0:
		return
	rock.left -= 1
	_since_hit = 0.0
	Sfx.play("land", -10.0, 1.4)
	if rock.left > 0:
		# It wobbles, and a layer of its crust is gone.
		var tween := rock.create_tween()
		tween.tween_property(rock.look, "scale", rock.look.scale * 1.18, 0.08)
		tween.tween_property(rock.look, "scale", rock.look.scale * 0.86, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for k in 2:
			Puffs.stars(space.player, rock.global_position, rock.global_position.normalized())
		return
	rock.falling = 0.0
	rock.land = space.here if rock.big else _land_of(rock)
	rock.from = rock.global_position - rock.land.global_position
	rock.spot = rock.land.clearing(5.0) if rock.big else _open_place(rock.land, rock.from.normalized())


## Open ground near `under`, not close to her. (By sums alone: the planet next door has no solid things while she is here.)
func _open_place(land: Node3D, under: Vector3) -> Vector3:
	var frame: Basis = land.planet.upright_basis(under, land.planet.plaza_dir)
	for k in 160:
		var far := 1.4 * sqrt(k + 0.0)
		var a := k * 2.39996
		var dir: Vector3 = (under + (frame.x * cos(a) + frame.z * sin(a)) * far / land.planet.ground_radius).normalized()
		if land.may_walk(dir) and land.planet.bank_distance(dir) > 1.0 and (land.global_position + land.planet.ground_point(dir)).distance_to(space.player.global_position) > 6.0:
			return dir
	return under


func _fall(rock: Rock, delta: float) -> void:
	rock.falling += delta / (2.4 if rock.big else 1.7)
	var k := minf(rock.falling, 1.0)
	var to: Vector3 = rock.land.planet.ground_point(rock.spot) + rock.spot * 0.3
	# In a bow, ever slower at the end: it comes down like a feather.
	var part := smoothstep(0.0, 1.0, k)
	rock.global_position = rock.land.global_position + rock.from.lerp(to, part).normalized() * lerpf(rock.from.length(), to.length(), part * part)
	rock.look.scale *= 1.0 - delta * (0.55 if rock.big else 0.35)
	if k < 1.0:
		return
	if rock.land == space.here:
		Puffs.stars(space.player, rock.global_position, rock.spot)
	Sfx.play("land", -14.0, 0.8)
	Sfx.play("sparkle", -12.0)
	rocks.erase(rock)
	rock.queue_free()
	if rock.big:
		preload("res://scripts/sky_quest.gd").big_down(space.lands.find(rock.land) + 1)
	else:
		preload("res://scripts/sky_quest.gd").down(rock.number)


## The one nearest to `from`, or null: on `land` alone, or the big one.
func nearest(from: Vector3, land: Node3D) -> Node3D:
	var best: Node3D = null
	for rock in rocks:
		if rock.falling < 0.0 and (rock.big or _land_of(rock) == land) and (best == null or rock.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = rock
	return best


## One meteor. The darts, snowballs and stars of blaster.gd ask it whether they have hit it.
class Rock extends Node3D:
	var sky: Node3D
	var number := 0
	var big := false
	var left := 1
	var radius := 1.3
	var look: Node3D
	## How far it has fallen (0 to 1), or -1 while it flies.
	var falling := -1.0
	var land: Node3D
	var from := Vector3.ZERO
	var spot := Vector3.UP

	func _ready() -> void:
		add_to_group("dart_target")

	func can_be_hit() -> bool:
		return falling < 0.0

	func hit_by_dart(_point: Vector3) -> void:
		sky.hit(self)
