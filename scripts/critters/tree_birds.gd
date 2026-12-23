extends Node3D
## Birds that live in the trees: a woodpecker that hops up a trunk, taps and flies to the next one when she comes,
## and an owl that sits on a branch and turns its head after her. Add one for a whole wood:
##
##   var birds := TreeBirds.new()
##   birds.world = world
##   add_child(birds)                                     its parent must stand at the middle of the planet
##   birds.woodpecker(dir, 9.0)                           on one of the world's trunks within 9 m (world.trunks, from planting.gd)
##   birds.owl(dir, 9.0, 0)                               on a branch of its own, on a trunk near there; 0 brown, 1 white, 2 violet
##   birds.sit("owl", 2, Transform3D(basis, spot))        on anything: a post, a sign, a gable (y up, -Z where it looks)
##   birds.on_trunk("woodpecker", 0, foot, axis, thick, high)   on a trunk nobody has told the world about
##
## She can pet them, and hearts fly. They rest while she is far away.

const Critter := preload("res://scripts/critter.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

const SEEN := 42.0

var world: Node

class Bird:
	var body: Node3D
	var trunk: Array = []   # [foot, axis, how thick, how high]; empty: it only sits
	var high := 1.0
	var side := 0.0
	var climbs := 0.0
	var wait := 2.0
	var flight := -1.0      # how far it has flown, 0 to 1
	var long := 1.0
	var from := Transform3D.IDENTITY
	var to: Array = []
	var home := Vector3.ZERO

var birds: Array[Bird] = []
var _nearest: Bird
var _rng := RandomNumberGenerator.new()
var _clock := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_rng.seed = 41


# ------------------------------------------------------------ who sits where

func woodpecker(dir: Vector3, metres := 9.0) -> void:
	_when_grown(func() -> void:
		var t := _some_trunk(dir, metres, null)
		if not t.is_empty():
			on_trunk("woodpecker", 0, t[0], t[1], t[2], t[3]).home = dir)


func owl(dir: Vector3, metres := 9.0, variant := 0) -> void:
	_when_grown(func() -> void:
		var t := _some_trunk(dir, metres, null)
		if not t.is_empty():
			on_branch("owl", variant, t[0], t[1], t[2], minf(t[3] * 0.6, 1.75)))


func on_trunk(species: String, variant: int, foot: Vector3, axis: Vector3, thick: float, high: float) -> Bird:
	var b := _new(species, variant)
	b.trunk = [foot, axis.normalized(), thick, high]
	b.high = minf(high * 0.4, 1.15)
	b.side = _rng.randf() * TAU
	b.home = foot.normalized()
	b.body.transform = _on(b.trunk, b.high, b.side)
	b.body.own.settle()
	return b


## A bird on a little branch that grows out of a trunk `high` metres up, on the side `toward` (if it is not given: any).
func on_branch(species: String, variant: int, foot: Vector3, axis: Vector3, thick: float, high: float, toward := Vector3.ZERO) -> Bird:
	var up := axis.normalized()
	var out := toward - foot
	out = (out - up * out.dot(up)) if toward != Vector3.ZERO else _east_of(up).rotated(up, _rng.randf() * TAU)
	out = out.normalized()
	var branch := Node3D.new()
	branch.transform = Transform3D(Basis.looking_at(out, up), foot + up * high)
	add_child(branch)
	var bark := Mat.pair(Pal.WOOD)
	Build.rope(branch, [Vector3(0.0, -0.10, -thick * 0.6), Vector3(0.0, -0.03, -thick - 0.12), Vector3(0.02, 0.0, -thick - 0.30), Vector3(0.05, 0.05, -thick - 0.52)], [0.046, 0.036, 0.028, 0.013], bark)
	Build.rope(branch, [Vector3(0.02, -0.01, -thick - 0.33), Vector3(-0.07, 0.05, -thick - 0.45), Vector3(-0.10, 0.12, -thick - 0.50)], [0.017, 0.012, 0.007], bark)
	for k in 4:
		var leaf := Build.sphere(branch, 0.05, Mat.pair(Pal.CLOVER if k % 2 == 0 else Pal.GRASS), [Vector3(0.09, 0.08, -thick - 0.55), Vector3(0.02, 0.10, -thick - 0.57), Vector3(-0.13, 0.15, -thick - 0.50), Vector3(-0.07, 0.17, -thick - 0.53)][k], Vector3(0.75, 0.22, 1.25), 7)
		leaf.rotation = Vector3(0.4 - 0.2 * k, 0.9 * k, 0.3)
	Build.bake(branch)
	return sit(species, variant, branch.transform * Transform3D(Basis(), Vector3(0.01, 0.028, -thick - 0.22)))


func sit(species: String, variant: int, there: Transform3D) -> Bird:
	var b := _new(species, variant)
	b.body.transform = there
	b.home = there.origin.normalized()
	b.body.own.perched = true
	b.body.own.settle()
	return b


func _new(species: String, variant: int) -> Bird:
	var b := Bird.new()
	b.body = Critter.new()
	b.body.species = species
	b.body.variant = variant
	add_child(b.body)
	b.wait = _rng.randf_range(1.0, 4.0)
	birds.append(b)
	return b


## The trees of a wood are planted after its places are made: this waits for them.
func _when_grown(what: Callable) -> void:
	for i in 40:
		if not is_inside_tree():
			await ready
		await get_tree().process_frame
		if world.get("trunks") != null and not (world.get("trunks") as Array).is_empty() and i > 4:
			break
	what.call()


## One of the world's trunks near `dir`, as [foot, axis, thick, high]; not `other`, and none that has a bird.
func _some_trunk(dir: Vector3, metres: float, other: Variant) -> Array:
	var all: Variant = world.get("trunks")
	if all == null:
		return []
	var near := cos(metres / float(world.planet.ground_radius))
	var good := []
	for t: Array in all:
		if dir.dot(t[0]) > near and float(t[4]) > 2.2 and (other == null or (t[1] as Vector3).distance_to((other as Array)[0]) > 2.0):
			if not birds.any(func(b: Bird) -> bool: return not b.trunk.is_empty() and (b.trunk[0] as Vector3).is_equal_approx(t[1])):
				good.append([t[1], (t[2] as Vector3).normalized(), t[3], t[4]])
	return good[_rng.randi() % good.size()] if not good.is_empty() else []


static func _east_of(axis: Vector3) -> Vector3:
	return axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()


## The place on a trunk's bark, `high` up and on that side of it: the bark is its ground, and the sky is ahead.
static func _on(t: Array, high: float, side: float) -> Transform3D:
	var axis: Vector3 = t[1]
	var out := _east_of(axis).rotated(axis, side)
	var thick := float(t[2]) * lerpf(1.0, 0.74, clampf(high / maxf(float(t[3]), 0.1), 0.0, 1.0))
	return Transform3D(Basis.looking_at(axis, out), (t[0] as Vector3) + axis * high + out * thick)


# ------------------------------------------------------------ living

func _physics_process(delta: float) -> void:
	_clock -= delta
	var her: Vector3 = world.player.global_position
	for b in birds:
		var away := her.distance_to(b.body.global_position)
		if _clock <= 0.0:
			b.body.visible = away < SEEN
			b.body.set_process(away < SEEN)
		if away > SEEN:
			continue
		b.body.watching = away < 6.0 and b.flight < 0.0
		b.body.watch_point = her + her.normalized() * 0.8
		if not b.trunk.is_empty():
			_climb(b, delta, away, her)
	if _clock <= 0.0:
		_clock = 0.5


func _climb(b: Bird, delta: float, away: float, her: Vector3) -> void:
	if b.flight >= 0.0:
		_fly(b, delta)
		return
	b.wait -= delta
	var most := minf(float(b.trunk[3]) * 0.6, 1.9)
	if b.climbs != 0.0:
		b.high += b.climbs * delta * 0.42
		b.side += delta * 0.35 * (1.0 if b.climbs > 0.0 else -1.0)
		b.body.pace = 0.42
		if b.high > most or b.high < 0.55 or b.wait <= 0.0:
			b.high = clampf(b.high, 0.5, most)
			b.climbs = 0.0
			b.body.pace = 0.0
			b.wait = _rng.randf_range(4.0, 9.0)
			b.body.own.play("drum")
	elif b.wait <= 0.0:
		if _rng.randf() < 0.18 and _off(b, 13.0):
			return
		# (It backs down with its head up, as they do.)
		b.climbs = 1.0 if b.high < most * 0.7 else -1.0
		b.wait = _rng.randf_range(0.5, 1.3)
	b.body.transform = _on(b.trunk, b.high, b.side)
	# She comes running: away to another tree.
	if away < 4.0 and world.player.velocity.length() > 5.5:
		_off(b, 16.0)
	elif away < 5.0 and b.climbs == 0.0:
		# It looks at her round the edge of the trunk.
		var axis: Vector3 = b.trunk[1]
		var to_her := her - (b.trunk[0] as Vector3)
		var hers := _east_of(axis).signed_angle_to((to_her - axis * to_her.dot(axis)).normalized(), axis)
		var edge := hers + (1.15 if angle_difference(hers, b.side) > 0.0 else -1.15)
		b.side += clampf(angle_difference(b.side, edge), -delta * 0.7, delta * 0.7)


## Off to another trunk near its home, if there is one.
func _off(b: Bird, metres: float) -> bool:
	var next := _some_trunk(b.home, metres, b.trunk)
	if next.is_empty():
		return false
	b.from = b.body.transform
	b.to = next
	b.side = _rng.randf() * TAU
	b.high = minf(float(next[3]) * 0.4, 1.3)
	b.long = maxf((next[0] as Vector3).distance_to(b.trunk[0]) / 5.0, 0.9)
	b.flight = 0.0
	b.body.pace = 0.0
	b.body.flying = true
	return true


func _fly(b: Bird, delta: float) -> void:
	b.flight = minf(b.flight + delta / b.long, 1.0)
	var end := _on(b.to, b.high, b.side)
	var k := b.flight
	# Out from the bark, in an arc, and up onto the other one from below.
	var a := b.from.origin
	var d := end.origin
	var out_a := a + b.from.basis.y * 1.2 - a.normalized() * 0.2
	var out_d := d + end.basis.y * 1.4 - d.normalized() * 0.5
	var spot := a.bezier_interpolate(out_a, out_d, d, k)
	var on := a.bezier_interpolate(out_a, out_d, d, minf(k + 0.02, 1.0))
	var up := spot.normalized()
	var way := on - spot
	way = way - up * way.dot(up)
	var air := Basis.looking_at(way.normalized(), up) if way.length() > 0.001 else end.basis
	var frame := b.from.basis.slerp(air, smoothstep(0.0, 0.22, k)).slerp(end.basis, smoothstep(0.80, 1.0, k))
	b.body.transform = Transform3D(frame.orthonormalized(), spot)
	if k >= 1.0:
		b.trunk = b.to
		b.flight = -1.0
		b.body.flying = false
		b.wait = _rng.randf_range(1.5, 4.0)


# ------------------------------------------------------------ petting

func reach_distance(from: Vector3) -> float:
	_nearest = null
	var best := 1.95
	for b in birds:
		var away := from.distance_to(b.body.global_position)
		if away < best and b.flight < 0.0:
			best = away
			_nearest = b
	return 2.25 + best * 0.06 if _nearest != null else INF  # (after everything else: see LAST in wildlife.gd)


func prompt() -> String:
	return "[E]  Silitä (%s)" % _nearest.body.own.NAME if _nearest != null else ""


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest == null:
		return
	_nearest.climbs = 0.0
	_nearest.wait = 4.0
	_nearest.body.wiggle()
	Sfx.play(_nearest.body.own.VOICE, -10.0, randf_range(0.95, 1.08))
	var up := world.planet.up_at(_nearest.body.global_position) as Vector3
	Wildlife.heart(self, _nearest.body.global_position + up * _nearest.body.own.top(), up)
