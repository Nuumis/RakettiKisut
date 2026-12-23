extends RefCounted
## Jetties: planks on posts, out over the water, with a round end to sit on with one's feet in the lake.
## Props.jetty() lays one. All of it is sewn into one or two skins; it follows the shore down to the water
## and stands level over it.

const Paint := preload("res://scripts/props/paint.gd")
const Melt := preload("res://scripts/props/melt.gd")
const Rest := preload("res://scripts/props/rest.gd")

## How high over the water one walks.
const HIGH := 0.32
## A piece of deck (models/props_shore.py).
const LONG := 1.12
## What she bumps into reaches so far down: nobody can swim under the planks.
const DEEP := 1.1
## How steep it goes down a bank.
const STEEP := 0.5
## The round parts lie this much over the planks.
const STEP := 0.022
## A new skin begins after so many metres, so that what is behind the horizon is not drawn.
const PIECE := 24.0
## Where a post of its own begins to be a pile under the water.
const POST := 0.60


## See Props.jetty().
static func lay(world: Node3D, from: Variant, to: Vector3, width := 1.4, how := {}) -> Node3D:
	var planet: Node3D = world.planet
	var whole := Deck.new()
	whole.name = "Jetty"
	world.add_child(whole)
	var dirs: Array = []
	for dir: Vector3 in (from if from is Array else [from]) + [to]:
		dirs.append(dir.normalized())
	whole.lay(world, planet, dirs, width, how)
	return whole


## One jetty. What the builder of a lake wants of it: `long` (metres), spot() and end().
class Deck extends Node3D:
	## Its length from the shore to the middle of the round end.
	var long := 0.0
	## Half as wide as one walks, and the radius of the round end (0: it has none).
	var half := 0.7
	var head := 0.0
	## Where a rope is tied to each of its posts, in the world.
	var posts: Array[Vector3] = []

	var _planet: Node3D
	var _world: Node3D
	var _dirs: Array = []
	var _far: Array[float] = []    # how many metres from the shore each of its places is
	var _level := 0.0              # over the water one walks on this radius
	var _shore := [false, false]   # its ends stand on land
	var _colors := {}
	var _skin := Melt.Hide.new()
	var _body: StaticBody3D
	var _middle := Vector3.INF
	var _sewn := 0.0
	var _reach := 0.0

	## A place on the planks: `along` metres from the shore, `right` metres to the right of the middle; its -Z looks out over
	## the water, turned by `turn` degrees. For whatever shall stand there: add it to the jetty with this transform.
	func spot(along: float, right := 0.0, turn := 0.0) -> Transform3D:
		var dir := _dir(along)
		var ahead := _ahead(along)
		var up := dir
		var x := ahead.cross(up).normalized()
		var lift := STEP if (head > 0.0 and long - along < head) else 0.0
		var at := dir * (_radius(along) + lift) + x * right
		return Transform3D(Basis(x, up, -ahead).rotated(up, deg_to_rad(turn)), at)

	## The middle of its round end (or its last plank): out over the water looks -Z.
	func end() -> Transform3D:
		return spot(long)

	## The post nearest to a point: for a boat's rope, a lantern, a gull.
	func post_near(at: Vector3) -> Vector3:
		var best := Vector3.INF
		for post in posts:
			if best == Vector3.INF or post.distance_squared_to(at) < best.distance_squared_to(at):
				best = post
		return best

	func lay(world: Node3D, planet: Node3D, dirs: Array, width: float, how: Dictionary) -> void:
		_world = world
		_planet = planet
		_dirs = dirs
		_colors = how.get("colors", {})
		half = width * 0.5
		_far = [0.0]
		for i in range(1, dirs.size()):
			_far.append(_far[-1] + planet.arc(dirs[i - 1], dirs[i]))
		long = _far[-1]
		_level = planet.water_level + float(how.get("high", HIGH))
		_shore = [planet.water_depth(dirs[0]) < 0.05, planet.water_depth(dirs[-1]) < 0.05]
		head = float(how.get("head", 0.0 if _shore[1] else maxf(half + 0.42, 1.05)))
		var knee := half + 0.10
		var last := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([dirs.size(), snappedf(long, 0.01)])
		for i in dirs.size() - 1:
			# From one bend to the next; the planks end under the round parts.
			var a := _far[i] + (knee * 0.82 if i > 0 else 0.0)
			var b := _far[i + 1] - (knee * 0.82 if i < dirs.size() - 2 else head * 0.86)
			var many := maxi(roundi((b - a) / LONG), 1)
			var before := []
			for k in many + 1:
				var s := lerpf(a, b, float(k) / many)
				if k < many:
					last = (last + rng.randi_range(1, 2)) % 3
					_piece("prop_jetty_%d" % (last + 1), s, lerpf(a, b, (k + 1.0) / many))
				if k % 2 == 0 or k == many:
					if k == many and many % 2 == 1 and many > 1 and i < dirs.size() - 2:
						continue
					var pair := [_post(s, -half - 0.045), _post(s, half + 0.045)]
					if how.get("ropes", true) and not before.is_empty():
						for side in 2:
							_rope(before[side], pair[side])
					before = pair
			if i < dirs.size() - 2:
				_round(_far[i + 1], knee, "prop_jetty_head")
				var out := (_ahead(_far[i + 1] - 0.01) - _ahead(_far[i + 1] + 0.01)).normalized()
				_foot(_dir(_far[i + 1]) * _radius(_far[i + 1]) + out * (knee + 0.02))
		if head > 0.0:
			_end(how)
		_sew()
		if how.get("rests", true) and head > 0.0:
			_seats()

	# ---- where it goes

	func _leg(along: float) -> int:
		for i in range(1, _far.size() - 1):
			if along < _far[i]:
				return i - 1
		return _far.size() - 2

	func _dir(along: float) -> Vector3:
		var i := _leg(along)
		var part := (along - _far[i]) / maxf(_far[i + 1] - _far[i], 0.001)
		var a: Vector3 = _dirs[i]
		var b: Vector3 = _dirs[i + 1]
		if part >= 0.0 and part <= 1.0:
			return a.slerp(b, part)
		return a.rotated(a.cross(b).normalized(), a.angle_to(b) * part)

	func _ahead(along: float) -> Vector3:
		var i := _leg(along)
		var up := _dir(along)
		var way: Vector3 = _dirs[i + 1] - _dirs[i]
		return (way - up * way.dot(up)).normalized()

	func _ground(dir: Vector3) -> float:
		return (_planet.ground_point(dir) as Vector3).length()

	## How far from the middle of the planet one walks there: level over the water, down the bank at the shore.
	func _radius(along: float) -> float:
		var r := _level
		for e in 2:
			if _shore[e]:
				var from := _ground(_dirs[0 if e == 0 else -1]) + 0.035
				var s := maxf(along if e == 0 else long - along, 0.0)
				r = minf(r, from + s * 0.30) if from < _level else maxf(r, from - s * STEEP)
		return maxf(r, _ground(_dir(along)) + 0.045)

	# ---- its parts

	func _piece(model: String, from: float, to: float) -> void:
		var a := _dir(from) * _radius(from)
		var b := _dir(to) * _radius(to)
		_begin((a + b) * 0.5)
		var up := (a + b).normalized()
		var x := (b - a) / LONG
		var z := x.cross(up).normalized()
		up = z.cross(x.normalized())
		_skin.add(Paint.shape(model), Transform3D(Basis(x, up, z * half * 2.0), a - _middle), 0)
		var box := BoxShape3D.new()
		box.size = Vector3((b - a).length() + 0.02, DEEP, half * 2.0 + 0.04)
		_solid(box, Transform3D(Basis(x.normalized(), up, z), (a + b) * 0.5 - up * DEEP * 0.5))
		_sewn += (b - a).length()
		_note(a, half + 1.0)
		if _world.has_method("note_thing"):
			_world.note_thing((a + b).normalized(), half + 0.35)
		if _sewn > PIECE:
			_sew()

	## A post beside the planks and its pile down to the bottom. Gives the place where its rope is tied.
	func _post(along: float, right: float) -> Vector3:
		var dir := _dir(along)
		return _foot(dir * _radius(along) + _ahead(along).cross(dir).normalized() * right)

	func _foot(at: Vector3) -> Vector3:
		_begin(at)
		var up := at.normalized()
		posts.append(at + up * 0.10)
		var x := up.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(up, at.x * 7.0)
		var stand := Basis(x, up, x.cross(up))
		_skin.add(Paint.shape("prop_jetty_post"), Transform3D(stand, at - _middle), 0)
		var deep := at.length() - POST - _ground(up) + 0.25
		if deep > 0.03:
			_skin.add(Paint.shape("prop_jetty_pile"), Transform3D(Basis(x, up * deep, stand.z), at - up * POST - _middle), 0)
		return at

	func _rope(a: Vector3, b: Vector3) -> void:
		var up := (a + b).normalized()
		var x := b - a
		_skin.add(Paint.shape("prop_jetty_rope"), Transform3D(Basis(x, up, x.cross(up).normalized()), a - _middle), 0)

	## A round piece of deck.
	func _round(along: float, wide: float, model: String) -> void:
		var stand := spot(along)
		var up := stand.basis.y
		var at := _dir(along) * (_radius(along) + STEP)
		_begin(at)
		_skin.add(Paint.shape(model), Transform3D(Basis(stand.basis.x * wide, up, stand.basis.z * wide), at - _middle), 0)
		var disc := CylinderShape3D.new()
		disc.radius = wide
		disc.height = DEEP
		_solid(disc, Transform3D(stand.basis, at - up * DEEP * 0.5))
		_note(at, wide + 0.4)
		if _world.has_method("note_thing"):
			_world.note_thing(at.normalized(), wide + 0.3)

	func _end(how: Dictionary) -> void:
		_round(long, head, "prop_jetty_head" if head < 1.25 else "prop_jetty_head_big")
		var stand := end()
		var many := 4 if head < 1.35 else (8 if head < 2.7 else 12)
		for k in many:
			var a := (k + 0.5) / many * TAU
			var out := stand.basis * Vector3(sin(a), 0.0, -cos(a))
			if cos(a) < 0.0 and absf(sin(a)) * head < half + 0.16:
				continue
			_foot(stand.origin + out * (head - 0.02))
		if how.get("ladder", _planet.water_depth(_dir(long)) > 0.5):
			var turned := stand.basis.rotated(stand.basis.y, -PI * 0.5)
			_skin.add(Paint.shape("prop_jetty_ladder"), Transform3D(turned, stand.origin - turned.z * (head + 0.004) - _middle), 0)

	## Three places at the edge, with the feet over the water.
	func _seats() -> void:
		var rest := Rest.new()
		rest.name = "Rest"
		var stand := end()
		var seats := []
		for turn: float in [0.0, 27.0, -27.0]:
			var a := deg_to_rad(turn * 1.05 / head)
			seats.append([Vector3(-sin(a), 0.0, -cos(a)) * (head - 0.10) + Vector3(0.0, 0.004, 0.0), rad_to_deg(a)])
		rest.seats = seats
		rest.transform = stand
		add_child(rest)

	# ---- sewing

	func _begin(at: Vector3) -> void:
		if _middle != Vector3.INF:
			return
		_middle = at
		_body = StaticBody3D.new()
		_body.collision_layer = 4  # (she walks on it, and the camera looks through)
		_body.collision_mask = 0

	func _solid(shape: Shape3D, at: Transform3D) -> void:
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.transform = Transform3D(at.basis, at.origin - _middle)
		_body.add_child(solid)

	func _note(at: Vector3, wide: float) -> void:
		_reach = maxf(_reach, at.distance_to(_middle) + wide)

	func _sew() -> void:
		if _middle == Vector3.INF:
			return
		var shape := MeshInstance3D.new()
		shape.mesh = _skin.done(false)
		shape.material_override = Paint.of("prop_jetty_1", _colors)
		shape.position = _middle
		_body.position = _middle
		add_child(shape)
		add_child(_body)
		var horizon: Node = _world.get("horizon")
		if horizon != null:
			horizon.watch(shape, _middle.normalized(), _reach, 1.0)
		_skin = Melt.Hide.new()
		_middle = Vector3.INF
		_sewn = 0.0
		_reach = 0.0
