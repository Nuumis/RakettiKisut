extends Node3D
## Small birds on the ridges of the shops: three little flocks. They look about, preen and sing; now and then a flock
## changes its roof, and when the bell in the tower rings they all fly up, go round the tower and come down somewhere else.
##
## village.gd makes this part and sets `village`. New places to sit: gd.sh pic kyla p --only --stage=kyla:perches prints the ridges.

const Critter := preload("res://scripts/critter.gd")

## Where a flock may sit: the shop, places on its roof in its own metres (one for each bird). Without a shop: on these lamps.
const PERCHES := [
	["furniture", [Vector3(-0.38, 7.73, 1.2), Vector3(0.0, 7.73, 1.2), Vector3(0.36, 7.73, 1.2)]],
	["fishing", [Vector3(-0.6, 5.4, 0.2), Vector3(0.05, 5.4, 0.2), Vector3(1.1, 5.36, 0.2)]],
	["goods", [Vector3(-0.62, 6.56, -2.8), Vector3(-1.2, 5.88, -2.8), Vector3(1.2, 5.88, -2.8)]],
	["", [Vector2(-1.95, -8.4), Vector2(1.95, -8.4), Vector2(-9.7, -1.2)]],
	["clothes", [Vector3(-0.55, 7.38, 0.4), Vector3(0.0, 7.36, 0.4), Vector3(0.6, 7.38, 0.4)]],
	["fishing", [Vector3(2.4, 5.12, 0.2), Vector3(3.0, 4.88, 0.2), Vector3(-2.0, 5.22, 0.2)]]]
## The kinds of birds in each flock (critters/bird.gd).
const FLOCKS := [[4, 4, 4], [0, 3, 0], [1, 6]]
const FAR := 27.0
## How high the top of a lamp is.
const LAMP := 2.68
## They are seen from the square: a little bigger than the birds on the ground.
const SIZE := 1.6
## Metres a second in the air.
const QUICK := 6.2


class Bird:
	var body: Node3D
	var spot := Transform3D.IDENTITY
	var way: Curve3D          # its way through the air (nothing: it sits)
	var gone := 0.0
	var late := 0.0
	var phase := 0.0


class Flock:
	var birds: Array[Bird] = []
	var at := 0
	var wait := 0.0

var world
var village

var _flocks: Array[Flock] = []
var _spots := []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12
	process_physics_priority = 5
	if village != null and village.tower != null:
		village.tower.rung.connect(func() -> void:
			for flock in _flocks:
				take_wing(flock))
	for perch: Array in PERCHES:
		var shop: Node3D = world.shops.get(perch[0])
		if shop != null or perch[0] == "":
			_spots.append([shop, perch[1]])
	for k in mini(FLOCKS.size(), _spots.size()):
		var flock := Flock.new()
		flock.at = k
		flock.wait = _rng.randf_range(15.0, 40.0)
		_flocks.append(flock)
		for i in (FLOCKS[k] as Array).size():
			await get_tree().process_frame  # (one bird in each frame: the game starts quicker)
			var bird := Bird.new()
			bird.body = Critter.new()
			bird.body.species = "bird"
			bird.body.variant = FLOCKS[k][i]
			bird.phase = _rng.randf() * TAU
			add_child(bird.body)
			bird.spot = _seat(k, i)
			bird.body.transform = bird.spot
			for shape: GeometryInstance3D in bird.body.find_children("*", "GeometryInstance3D", true, false):
				shape.visibility_range_end = FAR
			flock.birds.append(bird)
			_sits(bird)


## Where bird number i sits on perch number k; each looks a little its own way, most of them toward the square.
func _seat(k: int, i: int) -> Transform3D:
	var shop: Node3D = _spots[k][0]
	var at: Vector3
	if shop == null:
		var dir: Vector3 = world.village(_spots[k][1][i])
		at = world.planet.ground_point(dir) + dir * LAMP
	else:
		at = shop.transform * (_spots[k][1][i] as Vector3)
	var up := at.normalized()
	var front: Vector3 = village.fountain.position - at if shop == null else -shop.transform.basis.z
	var ahead := front.rotated(up, _rng.randf_range(-0.9, 0.9))
	return Transform3D(Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up).scaled_local(Vector3.ONE * SIZE), at)


func _sits(bird: Bird) -> void:
	bird.way = null
	bird.body.flying = false
	bird.body.pace = 0.0
	bird.body.transform = bird.spot
	if bird.body.own != null:
		bird.body.own.perched = true
		bird.body.own.settle()


## Up, round the tower and down on another roof, one bird after another.
func take_wing(flock: Flock) -> void:
	if flock.birds.any(func(b: Bird) -> bool: return b.way != null):
		return
	var free := range(_spots.size()).filter(func(k: int) -> bool: return _flocks.all(func(f: Flock) -> bool: return f.at != k))
	if free.is_empty():
		return
	flock.at = free[_rng.randi() % free.size()]
	flock.wait = _rng.randf_range(35.0, 80.0)
	var middle: Vector3 = village.tower.position
	var up := middle.normalized()
	for i in flock.birds.size():
		var bird := flock.birds[i]
		var from := bird.body.position
		bird.spot = _seat(flock.at, i)
		var to := bird.spot.origin
		# Round the tower's hat, a bit wider and higher for each.
		var high := 9.4 + _rng.randf_range(-0.6, 1.2)
		var wide := 6.0 + _rng.randf_range(-0.7, 1.4)
		var side := from - middle
		side = (side - up * side.dot(up)).normalized()
		var end := to - middle
		end = (end - up * end.dot(up)).normalized()
		var round_ := side.signed_angle_to(end, up)
		round_ = round_ - TAU if round_ > -1.2 else round_
		var points: Array[Vector3] = [from, from + from.normalized() * 1.6 + side.rotated(up, -PI * 0.5) * 1.8]
		var steps := maxi(4, int(absf(round_) / 0.7))
		for s in range(1, steps):
			var a := round_ * s / steps
			points.append(middle + up * (high + sin(a * 2.0 + i) * 0.7) + side.rotated(up, a) * wide)
		points.append(to + to.normalized() * 1.3 + (points[-1] - to).normalized() * 2.2)
		points.append(to)
		bird.way = _curve(points)
		bird.gone = 0.0
		bird.late = i * 0.16 + _rng.randf() * 0.15
	Sfx.play("chirp", -13.0 - _away() * 0.25, _rng.randf_range(1.0, 1.25))


func _curve(points: Array[Vector3]) -> Curve3D:
	var way := Curve3D.new()
	way.bake_interval = 0.4
	for k in points.size():
		var before := points[maxi(k - 1, 0)]
		var after := points[mini(k + 1, points.size() - 1)]
		var lean := (after - before) / 6.0
		way.add_point(points[k], -lean, lean)
	return way


func _away() -> float:
	return world.player.global_position.distance_to(village.tower.global_position)


func _physics_process(delta: float) -> void:
	var near := _away() < 70.0
	for flock in _flocks:
		if near:
			flock.wait -= delta
			if flock.wait <= 0.0:
				take_wing(flock)
		for bird in flock.birds:
			if bird.way != null:
				_fly(bird, delta)


func _fly(bird: Bird, delta: float) -> void:
	if bird.late > 0.0:
		bird.late -= delta
		return
	var body := bird.body
	if not body.flying:
		body.flying = true
		if body.own != null:
			body.own.perched = false
	var long := bird.way.get_baked_length()
	# Quick away, slower when it comes in to land.
	var quick := QUICK * clampf(0.45 + bird.gone * 0.6, 0.0, 1.0) * clampf(0.28 + (long - bird.gone) * 0.3, 0.0, 1.0)
	bird.gone += quick * delta
	if bird.gone >= long - 0.03:
		_sits(bird)
		return
	var at := bird.way.sample_baked(bird.gone, true)
	var next := bird.way.sample_baked(minf(bird.gone + 0.35, long), true)
	var up := at.normalized()
	# Small birds fly in little waves.
	at += up * sin(bird.gone * 1.9 + bird.phase) * 0.16 * smoothstep(0.0, 2.0, minf(bird.gone, long - bird.gone))
	var ahead := next - at
	var flat := ahead - up * ahead.dot(up)
	if flat.length() < 0.02:
		flat = -body.transform.basis.z
	var way := (flat.normalized() + up * clampf(ahead.dot(up) / maxf(ahead.length(), 0.01), -0.5, 0.5) * 0.6).normalized()
	var turn := Basis.looking_at(way, up)
	body.transform = Transform3D(body.transform.basis.orthonormalized().slerp(turn, 1.0 - exp(-7.0 * delta)).scaled_local(Vector3.ONE * SIZE), at)


## (For tests.) How many are in the air.
func in_the_air() -> int:
	var many := 0
	for flock in _flocks:
		for bird in flock.birds:
			many += int(bird.way != null)
	return many
