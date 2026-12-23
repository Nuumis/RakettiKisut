extends RefCounted
## Lays a fence along a chain of places: see Props.fence(). The pieces are models
## (models/props_fence.py), sheared so that they follow the ground, and sewn together.

const Paint := preload("res://scripts/props/paint.gd")
const Melt := preload("res://scripts/props/melt.gd")
const Gate := preload("res://scripts/props/gate.gd")
const Clay := preload("res://scripts/clay.gd")

## For each kind: how often each of its pieces is used, how thick it is, the kind whose gate it has, and
## whether it needs a pillar where it turns (the pieces of the others begin with a post).
const KINDS := {
	"picket": {"pieces": [6, 3, 1, 1], "thick": 0.14, "gate": "picket"},
	"rail": {"pieces": [6, 2, 1, 1], "thick": 0.20, "gate": "rail"},
	"log": {"pieces": [4, 2, 2], "thick": 0.24, "gate": "rail"},
	"stone": {"pieces": [4, 3, 2], "thick": 0.38, "gate": "rail", "pillars": true},
	"woven": {"pieces": [5, 2, 2], "thick": 0.16, "gate": "rail"},
}
## As high as the fence feels when she walks into it or jumps over it.
const HIGH := 0.6
## From gate post to gate post, in metres.
const GATE := 1.30
## A new skin begins after this many metres, so that what is out of sight need not be drawn.
const PIECE := 21.0
## A wall that turns more than this (in radians) has a pillar there.
const PILLAR := 0.2


static func lay(world: Node3D, kind: String, dirs: Array, gates := [], colors := {}) -> Node3D:
	var planet: Node3D = world.planet
	var whole := Node3D.new()
	whole.name = "Fence"
	world.add_child(whole)
	var how: Dictionary = KINDS[kind]
	var model := "prop_fence_" + kind
	var long := float(Clay.mesh(model + "_1").get_meta("marks")["long"][0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, dirs.size(), dirs[0]])
	var closed: bool = dirs.size() > 3 and (dirs[0] as Vector3).distance_to(dirs[-1]) < 0.002
	var openings := _openings(planet, dirs, gates)
	var piece := Piece.new(whole, planet, world, kind, colors, float(how["thick"]))
	# How much the line turns at each of its places.
	var turns: Array[float] = []
	for i in dirs.size():
		if i > 0 and i < dirs.size() - 1:
			turns.append(_turn(dirs[i - 1], dirs[i], dirs[i + 1]))
		else:
			turns.append(_turn(dirs[-2], dirs[0], dirs[1]) if closed else 0.0)
	var pillars := how.has("pillars")
	var last := 0
	for i in dirs.size() - 1:
		var a: Vector3 = dirs[i]
		var b: Vector3 = dirs[i + 1]
		var far: float = planet.arc(a, b)
		var from := 0.0
		var stops: Array = openings.get(i, [])
		for stop: float in stops + [INF]:
			var to := far if stop == INF else stop - GATE * 0.5 - 0.075
			var many := maxi(roundi((to - from) / long), 1 if to - from > 0.35 else 0)
			for k in many:
				var p: Vector3 = a.slerp(b, (from + (to - from) * k / many) / far)
				var q: Vector3 = a.slerp(b, (from + (to - from) * (k + 1.0) / many) / far)
				last = _which(how["pieces"], last, rng)
				# (without posts they reach into each other as far as a small turn makes them gape)
				var before: float = turns[i] if pillars and k == 0 and from == 0.0 and turns[i] <= PILLAR else 0.0
				var after: float = turns[i + 1] if pillars and k == many - 1 and stop == INF and turns[i + 1] <= PILLAR else 0.0
				piece.section("%s_%d" % [model, last + 1], long, p, q, pillars, before, after)
			if stop == INF:
				if (i == dirs.size() - 2 and not closed) or (pillars and turns[i + 1] > PILLAR):
					piece.post(model + "_post", b, a)
			else:
				var left: Vector3 = a.slerp(b, (stop - GATE * 0.5) / far)
				var right: Vector3 = a.slerp(b, (stop + GATE * 0.5) / far)
				if many > 0:
					piece.post(model + "_post", a.slerp(b, to / far), a)
				piece.post(model + "_gate_post", left, a)
				piece.post(model + "_gate_post", right, a)
				_gate(whole, planet, String(how["gate"]), left, right, colors)
				from = stop + GATE * 0.5 + 0.075
	piece.finish()
	return whole


## How much the way turns at `b`, in radians.
static func _turn(a: Vector3, b: Vector3, c: Vector3) -> float:
	var from := (b - a) - b * (b - a).dot(b)
	var to := (c - b) - b * (c - b).dot(b)
	return from.angle_to(to)


## For the studio: a panel, the gate and another panel on flat ground.
static func sample(kind: String) -> Node3D:
	var whole := Node3D.new()
	var model := "prop_fence_" + kind
	var gate := "prop_fence_%s_gate" % KINDS[kind]["gate"]
	var long := float(Clay.mesh(model + "_1").get_meta("marks")["long"][0])
	var all := long * 2.0 + GATE + 0.15
	for part: Array in [["_1", 0.0], ["_post", long], ["_gate_post", long + 0.075], ["_gate_post", long + 0.075 + GATE], ["_2", long + 0.15 + GATE], ["_post", all]]:
		Clay.still(whole, model + String(part[0]), {}, Vector3(float(part[1]) - all * 0.5, 0.0, 0.0)).material_override = Paint.of(model + "_1")
	Clay.still(whole, gate, {}, Vector3(long + 0.145 - all * 0.5, 0.0, 0.0)).material_override = Paint.of(gate)
	return whole


## Where the gates are: number of the leg -> metres from its beginning, in order.
static func _openings(planet: Node3D, dirs: Array, gates: Array) -> Dictionary:
	var found := {}
	for gate: Variant in gates:
		var leg := 0
		var at := 0.0
		if gate is Vector3:
			var best := INF
			for i in dirs.size() - 1:
				var far: float = planet.arc(dirs[i], dirs[i + 1])
				for k in 41:
					var d: float = planet.arc((dirs[i] as Vector3).slerp(dirs[i + 1], k / 40.0), gate)
					if d < best:
						best = d
						leg = i
						at = far * k / 40.0
		else:
			leg = clampi(int(gate), 0, dirs.size() - 2)
			at = planet.arc(dirs[leg], dirs[leg + 1]) * 0.5
		var whole: float = planet.arc(dirs[leg], dirs[leg + 1])
		at = clampf(at, GATE * 0.5 + 0.08, maxf(whole - GATE * 0.5 - 0.08, GATE * 0.5 + 0.08))
		if not found.has(leg):
			found[leg] = []
		found[leg].append(at)
		(found[leg] as Array).sort()
	return found


## The next piece: mostly a plain one, and never the same special one twice in a row.
static func _which(often: Array, last: int, rng: RandomNumberGenerator) -> int:
	var sum := 0
	for much: int in often:
		sum += much
	for tries in 4:
		var k := rng.randi_range(0, sum - 1)
		for i in often.size():
			k -= int(often[i])
			if k < 0:
				if i > 0 and i == last:
					break
				return i
	return 0


static func _gate(whole: Node3D, planet: Node3D, kind: String, left: Vector3, right: Vector3, colors: Dictionary) -> void:
	var gate := Gate.new()
	gate.name = "Gate"
	var a: Vector3 = planet.ground_point(left)
	var b: Vector3 = planet.ground_point(right)
	var up := (left + right).normalized()
	var x := b - a
	x = (x - up * x.dot(up)).normalized()
	gate.transform = Transform3D(Basis(x, up, x.cross(up)), a + x * 0.07 + up * maxf((b - a).dot(up), 0.0) * 0.5)
	Clay.still(gate, "prop_fence_%s_gate" % kind, colors).material_override = Paint.of("prop_fence_%s_gate" % kind, colors)
	whole.add_child(gate)


## About twenty metres of fence in one skin, with one body to walk into.
class Piece:
	var _whole: Node3D
	var _planet: Node3D
	var _world: Node3D
	var _kind: String
	var _colors: Dictionary
	var _thick: float
	var _skin := Melt.Hide.new()
	var _body: StaticBody3D
	var _middle := Vector3.INF
	var _far := 0.0
	var _reach := 0.0

	func _init(whole: Node3D, planet: Node3D, world: Node3D, kind: String, colors: Dictionary, thick: float) -> void:
		_whole = whole
		_planet = planet
		_world = world
		_kind = kind
		_colors = colors
		_thick = thick

	## One piece from post to post. `joined`: it has no posts, so its ends reach into the next ones as far as the round
	## ground and the turns there (`before` and `after`, in radians) would make them gape.
	func section(model: String, long: float, from: Vector3, to: Vector3, joined := false, before := 0.0, after := 0.0) -> void:
		var a: Vector3 = _planet.ground_point(from)
		var b: Vector3 = _planet.ground_point(to)
		_begin((a + b) * 0.5)
		if joined:
			var along := b - a
			var gape := HIGH * 0.5 / a.length()
			a -= along * (gape + _thick * 0.5 * tan(before * 0.5) / along.length())
			b += along * (gape + _thick * 0.5 * tan(after * 0.5) / along.length())
		var up := (from + to).normalized()
		var x := (b - a) / long
		var z := x.cross(up).normalized()
		_skin.add(Paint.shape(model), Transform3D(Basis(x, up, z), a - _middle), 0)
		var solid := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var far := (b - a).length()
		box.size = Vector3(far, HIGH + 0.3, _thick)
		solid.shape = box
		solid.transform = Transform3D(Basis(x.normalized(), z.cross(x.normalized()), z), (a + b) * 0.5 - _middle + up * (HIGH - 0.3) * 0.5)
		_body.add_child(solid)
		_far += far
		_reach = maxf(_reach, maxf(a.distance_to(_middle), b.distance_to(_middle)))
		if _world.has_method("note_thing"):
			_world.note_thing(from, 0.75)
			_world.note_thing((from + to).normalized(), 0.75)
		if _far > PIECE:
			finish()

	## A post of its own, at the end or beside a gate.
	func post(model: String, dir: Vector3, toward: Vector3) -> void:
		var at: Vector3 = _planet.ground_point(dir)
		_begin(at)
		_skin.add(Paint.shape(model), Transform3D(_planet.upright_basis(dir, toward).rotated(dir, -PI * 0.5), at - _middle), 0)
		var solid := CollisionShape3D.new()
		var round := CylinderShape3D.new()
		round.radius = maxf(_thick * 0.5, 0.08)
		round.height = 0.9
		solid.shape = round
		solid.transform = Transform3D(_planet.upright_basis(dir, toward), at - _middle + dir * 0.25)
		_body.add_child(solid)
		_reach = maxf(_reach, at.distance_to(_middle))
		if _world.has_method("note_thing"):
			_world.note_thing(dir, 0.6)

	func _begin(at: Vector3) -> void:
		if _middle != Vector3.INF:
			return
		_middle = at
		_body = StaticBody3D.new()
		_body.collision_layer = 4  # (she walks into it, and the camera looks over it)
		_body.collision_mask = 0

	func finish() -> void:
		if _middle == Vector3.INF:
			return
		var shape := MeshInstance3D.new()
		shape.mesh = _skin.done(false)
		shape.material_override = Paint.of("prop_fence_%s_1" % _kind, _colors)
		shape.position = _middle
		_body.position = _middle
		_whole.add_child(shape)
		_whole.add_child(_body)
		var horizon: Node = _world.get("horizon")
		if horizon != null:
			horizon.watch(shape, _middle.normalized(), _reach + 1.0, 1.0)
		_skin = Melt.Hide.new()
		_middle = Vector3.INF
		_far = 0.0
		_reach = 0.0
