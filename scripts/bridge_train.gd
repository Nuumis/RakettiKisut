extends "res://scripts/train.gd"
## The second railway of the first planet (Siltajuna): a small wooden tram on a long bridge all the way
## round, high enough for the first train to pass underneath where the two lines cross. Everything about how
## a train behaves is in train.gd; here are the bridge, the stairs up to its two stations, and the lamps
## whose posts carry the wire of the tram.
##
## home_planet.gd decides where the line goes (planet.high_axis and high_start).
##
## The bridge is made of bays, each as long as the way from one pair of legs to the next (models/tram.py).
## Those that stand near each other are drawn together, and only while they are to be seen.

const Clay := preload("res://scripts/clay.gd")
const Critter := preload("res://scripts/critter.gd")

## How high above the smooth ground the line runs.
const HIGH := 4.2
const DECK_WIDE := 2.1
## One bay after another, all round. (The models are made for just so many.)
const BAYS := 88
const TOGETHER := 8
## The legs begin this far under the line, and are so long in the model.
const LEGS_DOWN := 0.26
const LEG_HIGH := 4.2
## No leg of the bridge stands nearer to the first railway than this.
const CLEAR_OF_TRACK := 2.3
## The wire is this high over the rails.
const WIRE := 3.05
## The stairs go on from the end of the platform, along the line. From and to,
## in metres from the middle of the line, and how long they are.
const STAIRS_NEAR := 1.3
const STAIRS_FAR := 3.4
const STAIRS_LONG := 7.8
const STAIR_STEPS := 24

const HONEY := [Color("d79a55"), Color("a56a3c")]
const DARK := [Color("6e4833"), Color("4b2f24")]
const TEAL := [Color("3f8f8a"), Color("2c6a6c")]
const WHITE := [Color("fbf4dc"), Color("d9cba6")]

## Beams, posts and steps of what is being built.
var _wood: Painted


func _init() -> void:
	raise = HIGH
	style = Car.TRAM
	end_slope = 0.05  # (the stairs begin right at the end of the platform)
	driver_kind = "bridge_train"
	station_name = "SILTAJUNA"


func _find_line() -> void:
	_axis = _planet.high_axis
	_start = _planet.high_start


## Where the foot of the stairs of a station is: 0 by the day town, 1 by the night town.
static func stairs_foot(planet: Planet, which: int) -> Vector3:
	var axis := planet.high_axis
	var start := planet.high_start
	var flip := 1.0 - 2.0 * which
	var r := planet.ground_radius + HIGH
	var angle := PI * which + flip * (PLATFORM_HALF + STAIRS_LONG + 0.6) / r
	var along := (start * cos(angle) + axis.cross(start) * sin(angle)).normalized()
	var aside := flip * (STAIRS_NEAR + STAIRS_FAR) * 0.5 / r
	return (along * cos(aside) + axis * sin(aside)).normalized()


# ------------------------------------------------------------ the long bridge

func _build_bridges() -> void:
	_build_deck()
	# What stands together is drawn together.
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	add_child(solid)
	for first in range(0, BAYS, TOGETHER):
		_build_bays(first, mini(first + TOGETHER, BAYS), solid)
	# The wire over the line.
	var from_centre := _r + RAIL_TOP + WIRE
	var wire := TorusMesh.new()
	wire.inner_radius = from_centre - 0.011
	wire.outer_radius = from_centre + 0.011
	wire.rings = 180
	wire.ring_segments = 4
	var shown := Build.add(self, wire, Mat.pair(Pal.DARK))
	shown.basis = Basis(Quaternion(Vector3.UP, _axis))
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.set_meta("keep", true)
	_build_spans()


## What she walks on: a row of flat pieces.
func _build_deck() -> void:
	var piece_count := roundi(TAU * _r / 1.5)
	var deck := StaticBody3D.new()
	deck.collision_layer = 1
	deck.collision_mask = 0
	var walk := BoxShape3D.new()
	walk.size = Vector3(DECK_WIDE, 0.16, TAU * _r / piece_count + 0.05)
	for i in piece_count:
		var shape := CollisionShape3D.new()
		shape.shape = walk
		shape.transform = _on_track(TAU * i / piece_count, DECK_TOP - 0.08)
		deck.add_child(shape)
	add_child(deck)


## The bays from one number to another: their floor, their legs and their lamps.
func _build_bays(from: int, to: int, solid: StaticBody3D) -> void:
	var bays := {}  # model -> where they stand
	var middle := _dir(TAU * (from + to) * 0.5 / BAYS)
	for i in range(from, to):
		var angle := TAU * (i + 0.5) / BAYS
		var frame := _on_track(angle, 0.0)
		if i % 2 == 1:
			frame = frame.rotated_local(Vector3.UP, PI)
		_more(bays, "bridge_bay_a" if (i * 7) % 5 < 3 else "bridge_bay_b", frame)
		_add_legs(bays, i, _on_track(TAU * float(i) / BAYS, -LEGS_DOWN), solid)
		if i % 2 == 0:
			_add_lamp_post(bays, i, TAU * (i + 0.02) / BAYS)
	var part := Node3D.new()
	part.name = "Bays%d" % from
	add_child(part)
	for model: String in bays:
		var glows := model.ends_with("_glow")
		var it := _many(Clay.mesh(model), Clay.paint(model), bays[model], part)
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if model.begins_with("bridge_bay") or model.begins_with("bridge_legs") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if glows:
			_light_lamps(it, middle, bays[model])
	world.horizon.watch(part, middle, TAU * 60.0 / BAYS * TOGETHER * 0.5 + 1.5, 9.0)


func _more(list: Dictionary, model: String, frame: Transform3D) -> void:
	if not list.has(model):
		list[model] = [] as Array[Transform3D]
	list[model].append(frame)


## The same shape many times, in one go.
func _many(mesh: Mesh, mat: Material, frames: Array[Transform3D], parent: Node3D) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = frames.size()
	for i in frames.size():
		batch.set_instance_transform(i, frames[i])
	var it := MultiMeshInstance3D.new()
	it.multimesh = batch
	it.material_override = mat
	parent.add_child(it)
	return it


## A pair of leaning legs, or a pier of old stones with moss on it: where the ground is wet, and now and then
## elsewhere. None stands on the first railway or too near to it.
func _add_legs(bays: Dictionary, i: int, frame: Transform3D, solid: StaticBody3D) -> void:
	var tops: Array[Vector3] = []
	var feet: Array[Vector3] = []
	var deep := 0.0
	var wet := false
	for side: float in [-1.0, 1.0]:
		var below := (frame * Vector3(1.35 * side, -raise, 0.0)).normalized()
		if _planet.track_distance(below) < CLEAR_OF_TRACK:
			return
		var ground: float = _planet.height(below)
		wet = wet or ground < R - 0.35
		deep = maxf(deep, frame.origin.length() - ground)
		tops.append(frame * Vector3(0.72 * side, 0.0, 0.0))
		feet.append(below * (ground - 0.35))
	var stone := wet or i % 7 == 3
	_more(bays, "bridge_legs_stone" if stone else ("bridge_legs_a" if i % 3 != 1 else "bridge_legs_b"), frame.scaled_local(Vector3(1.0, deep / LEG_HIGH, 1.0)))
	for k in 2:
		var shape := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = 0.42 if stone else 0.16
		post.height = tops[k].distance_to(feet[k])
		shape.shape = post
		shape.transform = _stick(tops[k], feet[k]).orthonormalized()
		solid.add_child(shape)


## A lamp post at the edge of the bridge, on the one side and then on the other. Its arm carries the wire.
func _add_lamp_post(bays: Dictionary, i: int, angle: float) -> void:
	var side := 1.0 if i % 4 == 0 else -1.0
	for which in 2:
		# Not where a platform or its stairs are.
		var x := wrapf(angle - PI * which, -PI, PI) * _r * (1.0 - 2.0 * which)
		if x > -PLATFORM_HALF - 1.0 and x < PLATFORM_HALF + STAIRS_LONG + 1.0:
			side = 1.0 if which == 0 else -1.0
	if _planet.track_distance(_dir(angle)) < CLEAR_OF_TRACK + 1.0:
		return  # (the painted arches are there)
	var frame := _on_track(angle, 0.0).translated_local(Vector3(1.0 * side, 0.0, 0.0))
	if side < 0.0:
		frame = frame.rotated_local(Vector3.UP, PI)
	_more(bays, "bridge_lamp", frame)
	_more(bays, "bridge_lamp_glow", frame)


## They shine where it is dark: a warm glass, and a soft ring of light round each.
func _light_lamps(it: MultiMeshInstance3D, middle: Vector3, frames: Array[Transform3D]) -> void:
	var dark := 1.0 - smoothstep(-0.3, 0.25, middle.dot(_sun))
	it.material_override = Mat.glow(Car.GLASS_BY_DAY.lerp(Car.LAMP_COLOR, dark))
	if dark < 0.3:
		return
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 1.35
	var m := ShaderMaterial.new()
	m.shader = Critter.HALO_SHADER
	m.set_shader_parameter("glow_color", Car.LAMP_COLOR)
	m.set_shader_parameter("strength", 0.17)
	var places: Array[Transform3D] = []
	for frame in frames:
		places.append(Transform3D(Basis.IDENTITY, frame * Vector3(0.48, 2.38, 0.0)))
	var halos := _many(square, m, places, it.get_parent())
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.extra_cull_margin = 2.0


## A beam from one place to another, made from a shape that is 1 metre tall.
func _stick(a: Vector3, b: Vector3) -> Transform3D:
	var along := (b - a).normalized()
	var side := along.cross(a.normalized())
	side = side.normalized() if side.length() > 0.001 else along.cross(_axis).normalized()
	return Transform3D(Basis(side, along * a.distance_to(b), side.cross(along)), (a + b) * 0.5)


## Where the first railway passes under it there are no legs, so the bridge has
## strong painted arches on both sides there.
func _build_spans() -> void:
	var step := 0.25 / _r
	var from := -1.0
	for i in int(TAU / step) + 1:
		var angle := i * step
		var near := _planet.track_distance(_dir(angle)) < CLEAR_OF_TRACK + 1.2
		if near and from < 0.0:
			from = angle
		elif not near and from >= 0.0:
			_wood = Painted.new()
			_build_span(from - 0.8 / _r, angle + 0.8 / _r)
			_show_wood(_dir((from + angle) * 0.5), 6.0, 7.0)
			from = -1.0


## Two bowed beams with uprights between them and the floor, and a flat cat's ear on each end.
func _build_span(from: float, to: float) -> void:
	var panels := 8
	for side: float in [-1.0, 1.0]:
		var low := []
		var high := []
		var top := []
		for k in panels + 1:
			var part := float(k) / panels
			var angle := lerpf(from, to, part)
			low.append(_on_track(angle, -0.10) * Vector3(1.13 * side, 0.0, 0.0))
			high.append(_on_track(angle, 0.10 + 1.42 * pow(sin(part * PI), 0.8)) * Vector3(1.13 * side, 0.0, 0.0))
		for k in panels * 2 + 1:
			var part := float(k) / panels / 2.0
			top.append(_on_track(lerpf(from, to, part), 0.10 + 1.42 * pow(sin(part * PI), 0.8)) * Vector3(1.13 * side, 0.0, 0.0))
		var up := _dir((from + to) * 0.5)
		_wood.add(Painted.bar(top, 0.13, 0.20, _axis, 0.03), Transform3D.IDENTITY, Pal.RED, 0.4)
		_wood.add(Painted.bar(low, 0.12, 0.20, _axis, 0.03), Transform3D.IDENTITY, Pal.RED, 0.4)
		for k in range(1, panels):
			_bar(low[k], high[k], 0.10, WHITE)
			# A round knot where they meet, with a brass head.
			_wood.add(Painted.ball(0.055, 7, 4), Transform3D(Basis.IDENTITY, high[k] + _axis * -0.075 * side), [Color("f0c75e"), Color("c4953a")])
		for k in range(0, panels):
			var rising := k < panels / 2
			_bar(low[k] if rising else high[k], high[k + 1] if rising else low[k + 1], 0.06, WHITE)
		for end: int in [0, panels]:
			_wood.add(Painted.block(Vector3(0.24, 0.55, 0.34), 0.04), Transform3D(_planet.upright_basis(up, _dir(from)), low[end] + up * 0.05), DARK, 0.6)


func _bar(a: Vector3, b: Vector3, thick: float, colors: Array, flat := 1.0) -> void:
	if a.distance_to(b) < 0.05:
		return
	var up := _axis if absf((b - a).normalized().dot(a.normalized())) > 0.7 else a.normalized()
	_wood.add(Painted.bar([a, b], thick, thick * flat, up, minf(0.02, thick * 0.25)), Transform3D.IDENTITY, colors, 0.7)


## Shows what has been put together in _wood, as one thing.
func _show_wood(at: Vector3, wide: float, high: float) -> void:
	var shown := _wood.shown(true)
	add_child(shown)
	world.horizon.watch(shown, at, wide, high)
	_wood = null


# ------------------------------------------------------------ the stations up there

func _build_station(which: int) -> void:
	_wood = Painted.new()
	super(which)
	# Legs under the platform, with braces and beams.
	for x: float in [-3.9, -1.3, 1.3, 3.9]:
		for aside: float in [1.5, 3.35]:
			var dir := _station_spot(which, x, -aside)
			var top := dir * (_r + 0.05)
			_bar(top, dir * (_planet.height(dir) - 0.3), 0.19, HONEY)
			for s: float in [-1.0, 1.0]:
				if absf(x + s) < 4.2:
					_bar(dir * (_r - 0.95), _station_spot(which, x + s * 0.85, -aside) * (_r - 0.10), 0.09, DARK)
		_bar(_station_spot(which, x, -1.2) * (_r - 0.06), _station_spot(which, x, -3.62) * (_r - 0.06), 0.17, DARK)
		_bar(_station_spot(which, x, -1.5) * (_r - 2.9), _station_spot(which, x, -3.35) * (_r - 0.9), 0.09, DARK)
	for aside: float in [1.5, 3.35]:
		for x: float in [-2.6, 0.0, 2.6]:
			_bar(_station_spot(which, x - 1.35, -aside) * (_r - 0.02), _station_spot(which, x + 1.35, -aside) * (_r - 0.02), 0.2, DARK)
	# A railing along the back and at the far end, so that she does not walk off by mistake.
	var corners: Array[Vector3] = []
	for x: float in [4.1, 2.75, 1.4, 0.0, -1.4, -2.75, -4.1]:
		corners.append(_station_spot(which, x, -PLATFORM_FAR + 0.06))
	corners.append(_station_spot(which, -4.1, -PLATFORM_NEAR - 1.0))
	_railing(corners, func(_k: int) -> float: return raise + PLATFORM_HIGH)
	_build_stairs(which)
	_show_wood(_station_spot(which, 3.0, -2.4), 10.0, 6.0)


## Posts and a handrail through these places. `lift` tells how high the floor is at each.
func _railing(places: Array[Vector3], lift: Callable) -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	add_child(solid)
	for k in places.size():
		var foot := places[k] * (R + float(lift.call(k)))
		_bar(foot - places[k] * 0.1, foot + places[k] * 0.92, 0.10, WHITE)
		_wood.add(Painted.ball(0.075, 7, 4), Transform3D(_planet.upright_basis(places[k], places[(k + 1) % places.size()]), foot + places[k] * 0.95), TEAL)
		if k == 0:
			continue
		var before := places[k - 1] * (R + float(lift.call(k - 1)))
		_bar(before + places[k - 1] * 0.84, foot + places[k] * 0.84, 0.085, TEAL)
		_bar(before + places[k - 1] * 0.16, foot + places[k] * 0.16, 0.06, TEAL)
		var many := maxi(2, roundi(before.distance_to(foot) / 0.24))
		for i in range(1, many):
			var t := float(i) / many
			var up := places[k - 1].lerp(places[k], t).normalized()
			var at := before.lerp(foot, t)
			_bar(at + up * 0.16, at + up * 0.84, 0.035, WHITE)
		var shape := CollisionShape3D.new()
		var fence := BoxShape3D.new()
		fence.size = Vector3(0.1, before.distance_to(foot), 0.9)
		shape.shape = fence
		var middle := _stick(before + places[k - 1] * 0.45, foot + places[k] * 0.45).orthonormalized()
		shape.transform = middle
		solid.add_child(shape)


func _stairs_point(which: int, part: float, aside: float) -> Vector3:
	var dir := _station_spot(which, PLATFORM_HALF + part * STAIRS_LONG, -aside)
	return dir * (R + lerpf(raise + PLATFORM_HIGH, _planet.height(dir) - R, part))


func _build_stairs(which: int) -> void:
	var middle := (STAIRS_NEAR + STAIRS_FAR) * 0.5
	var wide := STAIRS_FAR - STAIRS_NEAR
	var tones := Painted.tones(PLANKS, 0.07)
	for i in STAIR_STEPS:
		var at := _stairs_point(which, (i + 0.5) / STAIR_STEPS, middle)
		var next := _stairs_point(which, (i + 1.5) / STAIR_STEPS, middle)
		_wood.add(Painted.block(Vector3(wide + 0.06, 0.07, STAIRS_LONG / STAIR_STEPS + 0.05), 0.018), Transform3D(_planet.upright_basis(at.normalized(), next.normalized()), at), tones[(i * 5) % 4], 1.0)
	# What she walks on is a smooth slope through the steps.
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	add_child(solid)
	var pieces := 8
	for i in pieces:
		var a := _stairs_point(which, float(i) / pieces, middle)
		var b := _stairs_point(which, float(i + 1) / pieces, middle)
		var shape := CollisionShape3D.new()
		var slope := BoxShape3D.new()
		slope.size = Vector3(wide, 0.2, a.distance_to(b) + 0.06)
		shape.shape = slope
		var up := ((a + b) * 0.5).normalized()
		var frame := Basis.looking_at((b - a).normalized(), up)
		shape.transform = Transform3D(frame, (a + b) * 0.5 - frame.y * 0.07)
		solid.add_child(shape)
	for aside: float in [STAIRS_NEAR + 0.05, STAIRS_FAR - 0.05]:
		var places: Array[Vector3] = []
		for k in 6:
			var here := _stairs_point(which, k / 5.0, aside)
			places.append(here.normalized())
			if k < 5:
				_bar(here - here.normalized() * 0.12, _stairs_point(which, (k + 1) / 5.0, aside) - here.normalized() * 0.12, 0.16, DARK)
			if k in [1, 2, 3]:
				var dir := here.normalized()
				_bar(here, dir * (_planet.height(dir) - 0.3), 0.16, HONEY)
		_railing(places, func(k: int) -> float: return _stairs_point(which, k / 5.0, aside).length() - R)
	# A board at the foot of the stairs.
	var foot := _station_spot(which, PLATFORM_HALF + STAIRS_LONG + 0.3, -STAIRS_FAR - 0.8)
	var b := (load("res://scripts/building.gd") as GDScript).new(4) as RefCounted
	b.crook = Vector4(0.0, 0.01, 0.0, 0.0)
	b.room(1.0, 1.0, 0.0, 1.0)
	for x: float in [-0.62, 0.62]:
		b.post_on(Transform3D.IDENTITY, Vector3(x, -0.2, 0.0), 1.75, 0.12, HONEY)
	b.sign_board(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.12, -0.10)), "SILTAJUNA", 0.25, WHITE, DARK)
	b.greens(Transform3D(Basis.IDENTITY, Vector3(-0.62, 0.02, -0.06)), 0.5, 0.4)
	b.solid_post(Transform3D.IDENTITY, 0.12, 1.8)
	var sign: Node3D = b.finish()
	world.stand(sign, foot, _station_spot(which, PLATFORM_HALF + STAIRS_LONG + 8.0, -middle - 3.0))
	world.horizon.watch(sign, foot, 1.5, 2.4)
