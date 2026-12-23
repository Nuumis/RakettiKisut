extends Node3D
## The bell tower of the village: a slim crooked tower with a copper hat that has the ears of a cat, a clock whose hand is a
## paw (it shows the real time), and a stair that winds round it, up to a balcony from which she sees the whole village.
## There hangs the bell: it swings with weight, all birds take wing and every cat in the village looks up and waves.
##
## It stands on this node's position with its front (the clock, the foot of the stair) toward -Z. village.gd puts it up and sets `world`.
##
##     tower.ring()                         rings the bell (she does it with the button on the balcony)
##     tower.rung.connect(...)              somebody has rung it
##     tower.balcony(turn, out)             a Transform3D on the floor of the balcony, for a cat: `turn` degrees round it
##                                          (0 is the front, 90 toward +X; there is no floor from 278 to 350), `out` metres from the middle

const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")

const Telescope := preload("res://scripts/village/telescope.gd")

signal rung

## The wall, the balcony, where the balcony's floor is, and the hat.
const WALL := 1.25
const OUT := 2.95
const FLOOR := 6.3
const EAVE := 8.6
const TOP := 12.5
## The stair: from where to where it goes round (degrees), and how far from the middle.
const STAIR_FROM := 32.0
const STAIR_TO := 350.0
const STAIR_IN := 1.24
const STAIR_OUT := 2.42
## The balcony has no floor where one comes up: from here to STAIR_TO.
const GAP := 278.0
const STEPS := 34
## Where the telescope stands on the balcony: toward the square.
const TELESCOPE := 32.0
const COPPER := [Color("5fa79a"), Color("35747a")]

var world

var telescope: Telescope
var _bell: Node3D
var _tongue: Node3D
var _hands: Array[Node3D] = []
var _angle := 0.0
var _speed := 0.0
var _tongue_angle := 0.0
var _tongue_speed := 0.0
var _side := 0.0
var _rings := 0
var _rest := 0.0
var _minute := -1


func _ready() -> void:
	var b := Building.new(12)
	b.crook = Vector4(-0.004, 0.03, 0.01, 0.0)
	b.seen_from(5.0)
	_build_wall(b)
	_build_stair(b)
	_build_balcony(b)
	_build_hat(b)
	add_child(b.finish())
	_solid_ways()
	_build_bell(b)
	_build_clocks(b)
	telescope = Telescope.new()
	telescope.world = world
	telescope.transform = balcony(TELESCOPE, 2.5)
	add_child(telescope)
	add_to_group("interactable")
	add_to_group("keep_clear")
	set_meta("radius", 3.2)
	set_process(false)
	_look_at_the_time()
	var ticking := Timer.new()
	ticking.wait_time = 5.0
	ticking.autostart = true
	ticking.timeout.connect(_look_at_the_time)
	add_child(ticking)


## A place on the balcony, looking out.
func balcony(turn: float, out := 2.4) -> Transform3D:
	var a := deg_to_rad(turn)
	return Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * out, FLOOR, -cos(a) * out))


# ------------------------------------------------------------ building

static func _round(turn: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(turn)
	return Vector3(sin(a) * r, y, -cos(a) * r)


## A piece of a round floor or a step: from r0 to r1, between two angles (degrees), its under side and its top.
static func wedge(r0: float, r1: float, a0: float, a1: float, y0: float, y1: float) -> Array:
	var it := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
	var p := [_round(a0, r0, y0), _round(a0, r1, y0), _round(a1, r1, y0), _round(a1, r0, y0), _round(a0, r0, y1), _round(a0, r1, y1), _round(a1, r1, y1), _round(a1, r0, y1)]
	var middle := Vector3.ZERO
	for q: Vector3 in p:
		middle += q / 8.0
	for face: Array in [[4, 5, 6, 7], [0, 1, 2, 3], [1, 2, 6, 5], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4]]:
		var n: Vector3 = (p[face[1]] - p[face[0]]).cross(p[face[2]] - p[face[0]])
		if n.length() < 0.00001:
			n = (p[face[2]] - p[face[0]]).cross(p[face[3]] - p[face[0]])
		if n.length() < 0.00001:
			continue
		n = n.normalized()
		var out := n.dot((p[face[0]] + p[face[2]]) * 0.5 - middle) > 0.0
		if not out:
			n = -n
		var first: int = it[0].size()
		for k: int in face:
			it[0].append(p[k])
			it[1].append(n)
			it[2].append(Vector2(Vector2(p[k].x, p[k].z).length(), p[k].y + (0.3 if k in [2, 3, 6, 7] else 0.0)))
		it[3].append_array([first, first + 2, first + 1, first, first + 3, first + 2] if out else [first, first + 1, first + 2, first, first + 2, first + 3])
	return it


static func _climb(turn: float) -> float:
	return FLOOR * clampf((turn - STAIR_FROM) / (STAIR_TO - STAIR_FROM), 0.0, 1.0)


func _build_wall(b: Building) -> void:
	b.room(WALL * 2.0, WALL * 2.0, 0.42, FLOOR - 0.25)
	b.round_wall(WALL, Building.PLASTER_WARM)
	# A band of brick under the clock and a ring of beams under the balcony.
	for ring: Array in [[2.9, 0.16, 1.275, Building.STONE_WARM], [FLOOR - 0.62, 0.2, 1.33, Building.TIMBER], [FLOOR - 0.1, 0.12, 1.3, Building.TIMBER]]:
		b.out.add(Painted.lathe([Vector2(1.1, 0.0), Vector2(ring[2], 0.02), Vector2(ring[2] + 0.02, ring[1] * 0.5), Vector2(ring[2], ring[1]), Vector2(1.1, ring[1] + 0.02)], 24), b.frame.translated_local(Vector3(0.0, ring[0], 0.0)), ring[3])
	# Some stones show where the plaster has come off.
	for spot: Array in [[-52.0, 1.0], [-50.0, 3.7], [44.0, 5.2], [170.0, 1.1], [205.0, 4.9], [285.0, 2.6]]:
		for k in 4:
			var at := b.on_round(spot[0] + [0.0, 14.0, 6.0, 20.0][k], spot[1] + [0.0, 0.02, 0.19, 0.2][k], WALL * 1.0)
			b.out.add(b.stone_shape((k + int(spot[1] * 7.0)) % 6), b.sized(at, Vector3(0.29, 0.17, 0.09)), b.pick([Building.STONE, Building.STONE_WARM, Building.STONE_DARK]))
	# The bell-ringer's door.
	b.part("front")
	var at := b.on_round(-20.0, 0.0, WALL * 1.05)
	var way := {"x": 0.0, "y": 0.3, "wide": 0.74, "high": 1.3, "arch": 1.0, "low": 0.0}
	b.stone_arch(b.shift(at, 0.0, 0.0, -0.06), way, 0.17, Building.STONE, 0.26)
	b.out.add(b.flat([[-0.38, 0.38, 0.3, 0.3, 1.3, 1.3]], 0.0), b.shift(at, 0.0, 0.0, 0.02), Pal.DARK)
	b.door_leaf(b.shift(at, -0.37, 0.3, 0.045), 0.74, 1.3, Pal.DENIM, 1.0, 0.0, "heart")
	b.steps(b.shift(at, 0.0, 0.0, 0.1), 0.26, 0.95)
	b.lamp(b.on_round(-62.0, 1.62, WALL + 0.02), 0.22, 0.8)
	# Windows, where the stair leaves room for them.
	b.round_window(64.0, 2.75, 0.46, 0.66, WALL, 1.0, 0.0, {"curtains": Pal.WHITE, "frame": 0.09})
	b.round_window(-66.0, 2.9, 0.5, 0.7, WALL, 1.0, 0.0, {"cat": 0.0, "frame": 0.09, "flowers": [0, 1, 0]})
	b.round_window(178.0, 1.15, 0.46, 0.66, WALL, 1.0, 0.0, {"frame": 0.09})
	b.round_window(180.0, 4.2, 0.46, 0.66, WALL, 1.0, 0.0, {"curtains": Pal.WHITE, "frame": 0.09})
	b.creeper(b.on_round(-92.0, 0.0, WALL * 1.03), [Vector2(0.1, 0.2), Vector2(-0.12, 1.0), Vector2(0.08, 1.8), Vector2(-0.05, 2.6), Vector2(0.14, 3.3)], 0.2, 34, 0)


func _build_stair(b: Building) -> void:
	b.part("middle")
	var each := (STAIR_TO - STAIR_FROM) / STEPS
	var rail := []
	var low_rail := []
	var beam := []
	for i in STEPS:
		var a := STAIR_FROM + i * each
		var y := FLOOR * (i + 1.0) / STEPS
		var plank: Array = b.pick([Building.TIMBER_PALE, Building.LOG, Building.TIMBER_PALE])
		b.out.add(wedge(STAIR_IN - 0.06, STAIR_OUT + b.near(0.03, 0.025), a - 1.2, a + each + 0.4, y - 0.085, y), b.frame, Painted.tone(plank, b.near(0.02, 0.07)), 0.7)
	for i in 41:
		var a := lerpf(STAIR_FROM - 1.0, STAIR_TO, i / 40.0)
		beam.append(_round(a, STAIR_OUT - 0.1, maxf(_climb(a) - 0.12, 0.0)))
		rail.append(_round(a, STAIR_OUT, _climb(a) + 0.64))
		low_rail.append(_round(a, STAIR_OUT, _climb(a) + 0.36))
	b.out.add(Painted.bar(beam, 0.09, 0.22, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.5)
	b.out.add(Painted.bar(rail, 0.085, 0.06, Vector3.UP, 0.016), b.frame, Building.TIMBER_PALE, 0.6)
	b.out.add(Painted.tube(low_rail, 0.018, 5, 1), b.frame, [Color("d9b27c"), Color("a87f55")])
	var posts := 17
	for i in posts:
		var a := lerpf(STAIR_FROM + 1.5, STAIR_TO - 2.0, i / (posts - 1.0))
		var big := i == 0
		_post(b, _round(a, STAIR_OUT, _climb(a) - 0.16), 0.84 if not big else 1.12, 0.06 if not big else 0.1, big)
	# What carries it: beams from the wall, and posts to the ground while it is low.
	for i in 9:
		var a := STAIR_FROM + 30.0 + i * 32.0
		var y := _climb(a) - 0.24
		if y > 0.9:
			b.out.add(Painted.bar([_round(a, WALL - 0.05, y - 0.85), _round(a, 1.62, y - 0.5), _round(a, STAIR_OUT - 0.1, y)], 0.1, 0.12, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.6)
		b.out.add(Painted.bar([_round(a, WALL - 0.05, y + 0.06), _round(a, STAIR_OUT - 0.06, y + 0.06)], 0.1, 0.09, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.6)
	for a: float in [70.0, 112.0]:
		b.post(_round(a, STAIR_OUT - 0.1, 0.0), _climb(a) - 0.14, 0.13)
	# The first step is a stone.
	b.out.add(wedge(STAIR_IN, STAIR_OUT + 0.1, STAIR_FROM - 13.0, STAIR_FROM + 1.0, -0.3, 0.1), b.frame, Building.STONE_WARM)


## A turned post with a round head.
func _post(b: Building, at: Vector3, tall: float, thick: float, big := false) -> void:
	b.out.put(Painted.lathe([Vector2(thick * 0.5, 0.0), Vector2(thick * 0.5, tall * 0.3), Vector2(thick * 0.75, tall * 0.55), Vector2(thick * 0.42, tall * 0.75), Vector2(thick * 0.6, tall * 0.96), Vector2(thick * 0.45, tall)], 7), at, Building.TIMBER_PALE)
	if big:
		b.out.put(Painted.ball(thick * 0.85, 9, 6), at + Vector3(0.0, tall + thick * 0.5, 0.0), Building.GILT)


func _build_balcony(b: Building) -> void:
	b.part("middle")
	var from := STAIR_TO
	var to := GAP + 360.0
	var many := 32
	for i in many:
		var a := lerpf(from, to, float(i) / many)
		var next := lerpf(from, to, (i + 1.0) / many) - 0.35
		var plank: Array = b.pick([Building.TIMBER_PALE, Building.LOG, Building.TIMBER_PALE])
		b.out.add(wedge(0.02, OUT + b.near(0.0, 0.03), a, next, FLOOR - 0.09, FLOOR), b.frame, Painted.tone(plank, b.near(0.02, 0.07)), 0.7)
	b.out.add(wedge(0.02, WALL + 0.05, GAP - 0.3, 314.0, FLOOR - 0.09, FLOOR), b.frame, Building.TIMBER_PALE, 0.7)
	b.out.add(wedge(0.02, WALL + 0.05, 314.4, STAIR_TO - 0.3, FLOOR - 0.09, FLOOR), b.frame, Building.LOG, 0.7)
	# The rim under it with its brackets, and the railing.
	var rim := []
	var rail := []
	var low := []
	for i in 37:
		var a := lerpf(from, to, i / 36.0)
		rim.append(_round(a, OUT - 0.1, FLOOR - 0.17))
		rail.append(_round(a, OUT - 0.08, FLOOR + 0.64))
		low.append(_round(a, OUT - 0.08, FLOOR + 0.12))
	rail.push_front(_round(from + 0.5, STAIR_OUT, FLOOR + 0.64))
	low.push_front(_round(from + 0.5, STAIR_OUT, FLOOR + 0.12))
	# Back along the end of the floor, to the post of the hat.
	rail.append(_round(GAP - 1.5, WALL - 0.02, FLOOR + 0.64))
	low.append(_round(GAP - 1.5, WALL - 0.02, FLOOR + 0.12))
	b.out.add(Painted.bar(rim, 0.1, 0.17, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.5)
	b.out.add(Painted.bar(rail, 0.09, 0.06, Vector3.UP, 0.016), b.frame, Building.TIMBER_PALE, 0.6)
	b.out.add(Painted.bar(low, 0.06, 0.045, Vector3.UP, 0.012), b.frame, Building.TIMBER_PALE, 0.6)
	var last := 31
	for i in last:
		var a := lerpf(from + 1.0, to - 1.5, i / (last - 1.0))
		if i % 6 == 0:
			_post(b, _round(a, OUT - 0.08, FLOOR - 0.02), 0.8, 0.1, true)
		else:
			_picket(b, _round(a, OUT - 0.08, FLOOR + 0.1))
	for i in 3:
		_picket(b, _round(GAP - 1.5, lerpf(WALL, OUT, (i + 0.8) / 3.0), FLOOR + 0.1))
	for i in 9:
		var a := lerpf(from + 8.0, to - 6.0, i / 8.0)
		b.out.add(Painted.bar([_round(a, WALL - 0.02, FLOOR - 1.35), _round(a, 1.55, FLOOR - 0.8), _round(a, OUT - 0.12, FLOOR - 0.2)], 0.11, 0.12, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.6)
	# Between the posts of the hat, over the stair.
	var inner := [_round(GAP, WALL - 0.02, FLOOR + 0.5), _round(296.0, WALL - 0.02, FLOOR + 0.5), _round(314.0, WALL - 0.02, FLOOR + 0.5), _round(332.0, WALL - 0.02, FLOOR + 0.5), _round(STAIR_TO, WALL - 0.02, FLOOR + 0.5)]
	b.out.add(Painted.tube(inner, 0.022, 6, 3), b.frame, [Color("d9b27c"), Color("a87f55")])
	# Boxes of flowers hang on the railing, toward the square.
	for a: float in [22.0, 75.0]:
		var at := b.on_round(a, FLOOR - 0.12, OUT + 0.02)
		b.flower_box(at, 0.8, Building.TIMBER_PALE, [0, 1, 2] if a < 40.0 else [3, 1, 0])


func _picket(b: Building, at: Vector3) -> void:
	b.out.put(Painted.lathe([Vector2(0.018, 0.0), Vector2(0.018, 0.1), Vector2(0.034, 0.24), Vector2(0.018, 0.38), Vector2(0.018, 0.53)], 6), at, Building.CORNER)


func _build_hat(b: Building) -> void:
	b.part("roof")
	var posts := 6
	var high := EAVE + 0.12 - FLOOR
	for i in posts:
		var a := STAIR_TO + 0.0 + i * 360.0 / posts
		var foot := _round(a, WALL - 0.05, FLOOR)
		b.post(foot, high, 0.16, Building.TIMBER)
		for s: float in [-1.0, 1.0]:
			# Bent braces make round arches between the posts.
			var line := []
			for k in 6:
				var t := k / 5.0
				line.append(_round(a + s * 30.0 * (1.0 - cos(t * PI * 0.5)), WALL - 0.05, FLOOR + high - 0.72 + 0.66 * sin(t * PI * 0.5)))
			b.out.add(Painted.bar(line, 0.09, 0.1, Vector3.UP, 0.02), b.frame, Building.TIMBER, 0.6)
	b.out.add(Painted.lathe([Vector2(WALL - 0.16, 0.0), Vector2(WALL + 0.07, 0.0), Vector2(WALL + 0.09, 0.1), Vector2(WALL + 0.05, 0.2), Vector2(WALL - 0.16, 0.2)], 24), b.frame.translated_local(Vector3(0.0, FLOOR + high - 0.08, 0.0)), Building.TIMBER)
	var it: Callable = b.round_roof(b.frame, 2.7, EAVE, TOP, COPPER, Vector2(0.62, 0.15), {"each": 0.33, "tile": "point", "bell": 0.75})
	for s: float in [-1.0, 1.0]:
		var u := 0.5 + s * 0.135
		var foot_at: Vector3 = it.call(u, 0.62)
		var up_it: Vector3 = it.call(u, 0.44)
		var out_way := Vector3(foot_at.x, 0.0, foot_at.z).normalized()
		var z := -Vector3(0.0, 0.0, -1.0).slerp(out_way, 0.3).normalized()
		var x := Vector3.UP.cross(z).normalized()
		b.ear(b.frame * Transform3D(Basis(x, Vector3.UP, z).rotated(z, -0.24 * s), foot_at.lerp(up_it, 0.75) - Vector3(0.0, 0.16, 0.0)), 1.95, COPPER, 0.08 * s)
	var tip: Vector3 = it.call(0.0, 0.0)
	b.out.put(Painted.ball(0.12, 9, 6), tip + Vector3(0.0, 0.03, 0.0), Building.GILT)
	b.weather_cat(tip + Vector3(0.0, 0.08, 0.0), 0.95)
	b.solid_post(b.frame * Transform3D(Basis.IDENTITY, Vector3(0.0, EAVE + 0.1, 0.0)), 2.55, 0.5)
	b.solid_post(b.frame * Transform3D(Basis.IDENTITY, Vector3(0.0, EAVE + 0.6, 0.0)), 1.2, 1.4)


## The stair and the balcony to walk on: a smooth way round, railings and the posts of the hat. The camera looks through railings and posts (layer 3).
func _solid_ways() -> void:
	var floor_faces := PackedVector3Array()
	var rail_faces := PackedVector3Array()
	var quad := func(to: PackedVector3Array, a: Vector3, c: Vector3, d: Vector3, e: Vector3) -> void:
		to.append_array([a, c, d, a, d, e])
	var n := 40
	for i in n:
		var a := lerpf(STAIR_FROM - 6.0, STAIR_TO, float(i) / n)
		var z := lerpf(STAIR_FROM - 6.0, STAIR_TO, (i + 1.0) / n)
		var ya := FLOOR * (a - STAIR_FROM + 6.0) / (STAIR_TO - STAIR_FROM + 6.0)
		var yz := FLOOR * (z - STAIR_FROM + 6.0) / (STAIR_TO - STAIR_FROM + 6.0)
		quad.call(floor_faces, _round(a, STAIR_IN - 0.2, ya), _round(a, STAIR_OUT + 0.05, ya), _round(z, STAIR_OUT + 0.05, yz), _round(z, STAIR_IN - 0.2, yz))
		quad.call(rail_faces, _round(a, STAIR_OUT, ya - 0.1), _round(z, STAIR_OUT, yz - 0.1), _round(z, STAIR_OUT, yz + 0.64), _round(a, STAIR_OUT, ya + 0.64))
	n = 36
	for i in n:
		var a := lerpf(STAIR_TO, GAP + 360.0, float(i) / n)
		var z := lerpf(STAIR_TO, GAP + 360.0, (i + 1.0) / n)
		quad.call(floor_faces, Vector3(0.0, FLOOR, 0.0), _round(a, OUT, FLOOR), _round(z, OUT, FLOOR), Vector3(0.0, FLOOR, 0.0))
		quad.call(rail_faces, _round(a, OUT - 0.08, FLOOR - 0.1), _round(z, OUT - 0.08, FLOOR - 0.1), _round(z, OUT - 0.08, FLOOR + 0.64), _round(a, OUT - 0.08, FLOOR + 0.64))
	for i in 8:
		var a := lerpf(GAP, STAIR_TO, i / 8.0)
		var z := lerpf(GAP, STAIR_TO, (i + 1.0) / 8.0)
		quad.call(floor_faces, Vector3(0.0, FLOOR, 0.0), _round(a, WALL, FLOOR), _round(z, WALL, FLOOR), Vector3(0.0, FLOOR, 0.0))
		quad.call(rail_faces, _round(a, WALL, FLOOR - 0.1), _round(z, WALL, FLOOR - 0.1), _round(z, WALL, FLOOR + 0.6), _round(a, WALL, FLOOR + 0.6))
	quad.call(rail_faces, _round(STAIR_TO + 0.5, STAIR_OUT, FLOOR), _round(STAIR_TO + 0.5, OUT, FLOOR), _round(STAIR_TO + 0.5, OUT, FLOOR + 0.64), _round(STAIR_TO + 0.5, STAIR_OUT, FLOOR + 0.64))
	quad.call(rail_faces, _round(GAP - 1.5, WALL, FLOOR), _round(GAP - 1.5, OUT, FLOOR), _round(GAP - 1.5, OUT, FLOOR + 0.64), _round(GAP - 1.5, WALL, FLOOR + 0.64))
	for it: Array in [["Ways", floor_faces, 4], ["Rails", rail_faces, 4]]:
		var body := StaticBody3D.new()
		body.name = it[0]
		body.collision_layer = it[2]
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var faces := ConcavePolygonShape3D.new()
		faces.backface_collision = true
		faces.set_faces(it[1])
		shape.shape = faces
		body.add_child(shape)
		if it[0] == "Rails":
			for i in 6:
				var post := CollisionShape3D.new()
				var round_post := CylinderShape3D.new()
				round_post.radius = 0.1
				round_post.height = 2.4
				post.shape = round_post
				post.position = _round(STAIR_TO + i * 60.0, WALL - 0.05, FLOOR + 1.2)
				body.add_child(post)
		add_child(body)
	# Nobody stands right under the bell. The camera does not go behind it either: at the railing it stays close to her
	# back, and she sees the village and not the bell.
	var column := StaticBody3D.new()
	column.collision_layer = 1
	column.collision_mask = 0
	var shape := CollisionShape3D.new()
	var pillar := CylinderShape3D.new()
	pillar.radius = 0.98
	pillar.height = 2.4
	shape.shape = pillar
	shape.position = Vector3(0.0, FLOOR + 1.2, 0.0)
	column.add_child(shape)
	add_child(column)


# ------------------------------------------------------------ the bell

func _build_bell(b: Building) -> void:
	var beam := Painted.new()
	beam.add(Painted.bar([Vector3(-1.2, 0.0, 0.0), Vector3(0.0, 0.04, 0.0), Vector3(1.2, 0.0, 0.0)], 0.16, 0.16, Vector3.UP, 0.03), Transform3D.IDENTITY, Building.TIMBER, 0.6)
	var held := beam.shown()
	held.position = b.crooked(Vector3(0.0, EAVE + 0.02, 0.0))
	add_child(held)
	_bell = Node3D.new()
	_bell.name = "Bell"
	_bell.position = held.position - Vector3(0.0, 0.06, 0.0)
	add_child(_bell)
	var gold := [Color("e8b64c"), Color("b07c33")]
	var it := Painted.new()
	it.add(Painted.block(Vector3(0.62, 0.13, 0.15), 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.0)), Building.TIMBER, 0.6)
	it.add(Painted.tube([Vector3(-0.09, -0.1, 0.0), Vector3(-0.07, -0.24, 0.0), Vector3(0.07, -0.24, 0.0), Vector3(0.09, -0.1, 0.0)], 0.032, 7, 3), Transform3D.IDENTITY, Building.IRON)
	it.add(Painted.lathe([Vector2(0.44, -1.0), Vector2(0.5, -1.02), Vector2(0.515, -0.97), Vector2(0.44, -0.86), Vector2(0.37, -0.72), Vector2(0.325, -0.55), Vector2(0.3, -0.4), Vector2(0.24, -0.28), Vector2(0.13, -0.22), Vector2(0.0, -0.21)], 22), Transform3D.IDENTITY, gold)
	it.add(Painted.lathe([Vector2(0.0, -0.36), Vector2(0.2, -0.36), Vector2(0.27, -0.55), Vector2(0.34, -0.8), Vector2(0.45, -1.0)], 18), Transform3D.IDENTITY, [Color("8a5f2c"), Color("5f3f24")])
	for y: float in [-0.44, -0.84]:
		var r := 0.315 if y > -0.6 else 0.442
		it.add(Painted.lathe([Vector2(r - 0.03, y - 0.03), Vector2(r + 0.012, y - 0.012), Vector2(r + 0.012, y + 0.012), Vector2(r - 0.04, y + 0.03)], 22), Transform3D.IDENTITY, [Color("f6d47c"), Color("c4953a")])
	for k in 5:
		var a := k * TAU / 5.0
		var out := Vector3(sin(a), 0.0, -cos(a))
		b.paw(Transform3D(Basis(Vector3.UP, -a).rotated(Vector3(cos(a), 0.0, sin(a)), -0.18), out * 0.36 + Vector3(0.0, -0.64, 0.0)), 0.17, [Color("f9e08f"), Color("c4953a")], it, 0.035)
	_bell.add_child(it.shown())
	_tongue = Node3D.new()
	_tongue.position = Vector3(0.0, -0.4, 0.0)
	_bell.add_child(_tongue)
	var tongue := Painted.new()
	tongue.add(Painted.tube([Vector3.ZERO, Vector3(0.0, -0.6, 0.0)], 0.02, 5, 1), Transform3D.IDENTITY, Building.IRON)
	tongue.put(Painted.ball(0.09, 9, 6), Vector3(0.0, -0.66, 0.0), Building.IRON)
	# The rope she pulls, with a red tassel.
	tongue.add(Painted.tube([Vector3(0.0, -0.7, 0.0), Vector3(0.02, -0.85, 0.0), Vector3(0.0, -1.02, 0.0)], 0.018, 6, 2), Transform3D.IDENTITY, [Color("ead3a0"), Color("b8976a")])
	tongue.put(Painted.lathe([Vector2(0.0, -0.17), Vector2(0.055, -0.16), Vector2(0.045, -0.06), Vector2(0.03, -0.03), Vector2(0.035, 0.0), Vector2(0.0, 0.02)], 8), Vector3(0.0, -1.02, 0.0), Pal.RED)
	_tongue.add_child(tongue.shown())


## It swings like a real one: first a pull, then heavily to and fro, slower and smaller, until it hangs still.
func _process(delta: float) -> void:
	_rest += delta
	_speed += (-7.2 * sin(_angle) - 0.32 * _speed) * delta
	_angle += _speed * delta
	# The tongue comes after; where it hits the side, it sounds.
	var hang := -_angle
	_tongue_speed += (16.0 * (hang - _tongue_angle) - 0.8 * _tongue_speed) * delta
	_tongue_angle += _tongue_speed * delta
	if absf(_tongue_angle) > 0.4:
		var side := signf(_tongue_angle)
		_tongue_angle = 0.4 * side
		if side != _side:
			_side = side
			var loud := clampf(absf(_tongue_speed - _speed) / 3.0, 0.0, 1.0)
			if _rings > 0:
				_toll(loud)
		_tongue_speed *= -0.3
	_bell.rotation.x = _angle
	_tongue.rotation.x = _tongue_angle
	if absf(_angle) < 0.008 and absf(_speed) < 0.02:
		_bell.rotation.x = 0.0
		_tongue.rotation.x = 0.0
		_angle = 0.0
		_speed = 0.0
		set_process(false)


func _toll(loud: float) -> void:
	_rings -= 1
	var player: Node3D = world.player if world != null else null
	if player == null or not is_visible_in_tree():
		return
	var far := maxf(player.global_position.distance_to(_bell.global_position), 2.0)
	if far < 45.0:
		Sfx.play("tower_bell", linear_to_db(maxf(0.25, loud)) - 2.0 - 8.0 * log(far / 2.0) / log(6.0), [0.995, 1.0, 1.004][_rings % 3])


func ring() -> void:
	_speed += 2.7 if _speed >= 0.0 else -2.7
	_speed = clampf(_speed, -3.4, 3.4)
	_rings = 7
	_side = 0.0
	_rest = 0.0
	set_process(true)
	rung.emit()


func reach_distance(from: Vector3) -> float:
	var at := global_transform.affine_inverse() * from
	if at.y < FLOOR - 0.6 or at.y > FLOOR + 1.6 or Vector2(at.x, at.z).length() > OUT + 0.2:
		return INF
	return 0.4 + Vector2(at.x, at.z).length() * 0.4


func prompt() -> String:
	return "[E]  Soita kelloa"


func interact(_who: Node) -> void:
	ring()


# ------------------------------------------------------------ the clocks

func _build_clocks(b: Building) -> void:
	for turn: float in [0.0, 128.0]:
		var up := 3.95 if turn == 0.0 else 3.9
		var at: Transform3D = b.on_round(turn, 0.0, WALL + 0.12)
		at.origin = b.crooked(at.origin + Vector3(0.0, up, 0.0))
		var face := Painted.new()
		face.with_plain()
		var flat := at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)  # +Y of a turned shape comes out of the wall
		face.add(Painted.lathe([Vector2(0.86, -0.4), Vector2(0.86, -0.02), Vector2(0.82, 0.05), Vector2(0.73, 0.05), Vector2(0.7, 0.0)], 28), flat, Building.TIMBER, 0.3)
		face.add(Painted.lathe([Vector2(0.72, 0.0), Vector2(0.0, 0.006)], 24), flat, [Color("fdf5d8"), Color("e6d5a4")])
		face.add(Painted.lathe([Vector2(0.71, 0.015), Vector2(0.68, 0.03), Vector2(0.65, 0.012)], 28), flat, Building.GILT)
		for k in 12:
			var a := k * TAU / 12.0
			var spot := at * Transform3D(Basis.IDENTITY, Vector3(-sin(a) * 0.55, cos(a) * 0.55, -0.012))
			if k % 3 == 0:
				b.paw(spot, 0.17, Pal.RED, face, 0.02)
			else:
				face.add(Painted.relief(Painted.round_edge(0.03, 8), 0.016, 0.005), spot, Building.TIMBER)
		# Two little ears on the frame, and a roof of a leaf.
		for s: float in [-1.0, 1.0]:
			face.add(Painted.plate([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.03, 0.34), Vector2(-0.03, 0.34)], 0.12, 0.02), at * Transform3D(Basis(Vector3.BACK, 0.62 * s), Vector3(-0.47 * s, 0.68, 0.06)), Building.TIMBER)
			face.add(Painted.plate([Vector2(-0.1, 0.05), Vector2(0.1, 0.05), Vector2(0.0, 0.24)], 0.13, 0.01), at * Transform3D(Basis(Vector3.BACK, 0.62 * s), Vector3(-0.47 * s, 0.68, 0.055)), Pal.ROSE)
		for shown in face.shown_all():
			add_child(shown)
		var hands := Node3D.new()
		hands.transform = at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.03))
		add_child(hands)
		var hour := Painted.new()
		hour.add(Painted.plate([Vector2(-0.045, -0.1), Vector2(0.045, -0.1), Vector2(0.06, 0.24), Vector2(0.0, 0.36), Vector2(-0.06, 0.24)], 0.025, 0.006), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.015)), Building.TIMBER)
		hands.add_child(hour.shown(false))
		var minute := Painted.new()
		minute.add(Painted.plate([Vector2(-0.035, -0.14), Vector2(0.035, -0.14), Vector2(0.03, 0.42), Vector2(-0.03, 0.42)], 0.022, 0.006), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.045)), Building.TIMBER)
		b.paw(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -0.045)), 0.2, Building.TIMBER, minute, 0.03)
		minute.add(Painted.relief(Painted.round_edge(0.06, 10), 0.03, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.05)), Building.GILT)
		hands.add_child(minute.shown(false))
		_hands.append(hands)


## The hands show the time of the real clock. (At twelve o'clock nothing rings: she does that herself.)
func _look_at_the_time() -> void:
	var now := Time.get_time_dict_from_system()
	var minute := int(now["hour"]) % 12 * 60 + int(now["minute"])
	if minute == _minute:
		return
	_minute = minute
	for hands in _hands:
		# -Z looks out of the wall, so for who looks at it clockwise is the way round +Z.
		(hands.get_child(0) as Node3D).rotation.z = minute / 720.0 * TAU
		(hands.get_child(1) as Node3D).rotation.z = minute % 60 / 60.0 * TAU


## For the studio.
static func sample() -> Node3D:
	return (load("res://scripts/village/bell_tower.gd") as GDScript).new()
