extends "res://scripts/train.gd"
## The second railway of the first planet (Siltajuna): the line runs on a long
## wooden bridge all the way round, high enough for the first train to pass
## underneath where the two lines cross. Everything about how the train behaves
## is in train.gd; here are the bridge, the stairs up to its two stations, and
## the colours.
##
## world.gd decides where the line goes (planet.high_axis and high_start).

## How high above the smooth ground the line runs.
const HIGH := 4.2
const DECK_WIDE := 2.1
const LEGS_EVERY := 4.6
## No leg of the bridge stands nearer to the first railway than this.
const CLEAR_OF_TRACK := 2.3
## The stairs go on from the end of the platform, along the line. From and to,
## in metres from the middle of the line, and how long they are.
const STAIRS_NEAR := 1.3
const STAIRS_FAR := 3.4
const STAIRS_LONG := 7.8
const STAIR_STEPS := 24


## Beams, posts and steps, which all become a few big shapes in the end.
var _frame: Node3D


func _init() -> void:
	raise = HIGH
	paint = [Color("3f8f8a"), Color("2c6a6c")]
	driver_coat = [Pal.WHITE, Pal.CREAM]
	station_name = "SILTAJUNA"


func _find_line() -> void:
	_axis = _planet.high_axis
	_start = _planet.high_start


## Where the foot of the stairs of a station is: 0 by the day town, 1 by the night town.
static func stairs_foot(axis: Vector3, start: Vector3, which: int) -> Vector3:
	var flip := 1.0 - 2.0 * which
	var r := R + HIGH
	var angle := PI * which + flip * (PLATFORM_HALF + STAIRS_LONG + 0.6) / r
	var along := (start * cos(angle) + axis.cross(start) * sin(angle)).normalized()
	var aside := flip * (STAIRS_NEAR + STAIRS_FAR) * 0.5 / r
	return (along * cos(aside) + axis * sin(aside)).normalized()


# ------------------------------------------------------------ the long bridge

func _build_bridges() -> void:
	_frame = Build.pivot(self)
	var round := TAU * _r
	# The floor: planks all the way round, on two long beams, with an edge on both sides.
	var plank_count := roundi(round / 0.34)
	var plank := BoxMesh.new()
	plank.size = Vector3(DECK_WIDE, PLANK_THICK, 0.3)
	var planks: Array[Transform3D] = []
	for i in plank_count:
		planks.append(_on_track(TAU * i / plank_count, DECK_TOP - PLANK_THICK * 0.5))
	_batch(plank, Mat.pair(PLANKS), planks, true)
	var piece_count := roundi(round / 1.5)
	var piece_long := round / piece_count + 0.03
	var beam := BoxMesh.new()
	beam.size = Vector3(0.16, 0.22, piece_long)
	var edge := BoxMesh.new()
	edge.size = Vector3(0.1, 0.12, piece_long)
	var beams: Array[Transform3D] = []
	var edges: Array[Transform3D] = []
	var deck := StaticBody3D.new()
	deck.collision_layer = 1
	deck.collision_mask = 0
	var walk := BoxShape3D.new()
	walk.size = Vector3(DECK_WIDE, 0.16, piece_long + 0.02)
	for i in piece_count:
		var angle := TAU * i / piece_count
		for side: float in [-1.0, 1.0]:
			beams.append(_on_track(angle, -0.15).translated_local(Vector3(0.62 * side, 0.0, 0.0)))
			edges.append(_on_track(angle, 0.06).translated_local(Vector3((DECK_WIDE * 0.5 - 0.05) * side, 0.0, 0.0)))
		var shape := CollisionShape3D.new()
		shape.shape = walk
		shape.transform = _on_track(angle, DECK_TOP - 0.08)
		deck.add_child(shape)
	add_child(deck)
	_batch(beam, Mat.pair(Pal.DARK), beams)
	_batch(edge, Mat.pair(paint), edges)
	_build_legs()
	_build_spans()
	Build.bake(_frame)


## Pairs of leaning legs under the whole bridge, with a cross between each pair.
## None stands on the first railway or too near to it.
func _build_legs() -> void:
	var legs: Array[Transform3D] = []
	var braces: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var count := roundi(TAU * _r / LEGS_EVERY)
	for i in count:
		var frame := _on_track(TAU * (i + 0.5) / count, -0.26)
		var tops: Array[Vector3] = []
		var feet: Array[Vector3] = []
		var fits := true
		for side: float in [-1.0, 1.0]:
			var below := (frame * Vector3(1.35 * side, -raise, 0.0)).normalized()
			if _planet.track_distance(below) < CLEAR_OF_TRACK:
				fits = false
			tops.append(frame * Vector3(0.72 * side, 0.0, 0.0))
			feet.append(below * (_planet.height(below) - 0.35))
		if not fits:
			continue
		caps.append(frame)
		for k in 2:
			legs.append(_stick(tops[k], feet[k]))
			braces.append(_stick(tops[k].lerp(feet[k], 0.15), tops[1 - k].lerp(feet[1 - k], 0.72)))
			var shape := CollisionShape3D.new()
			var post := CylinderShape3D.new()
			post.radius = 0.16
			post.height = tops[k].distance_to(feet[k])
			shape.shape = post
			shape.transform = _stick(tops[k], feet[k]).orthonormalized()
			solid.add_child(shape)
	add_child(solid)
	var leg := BoxMesh.new()
	leg.size = Vector3(0.2, 1.0, 0.2)
	var brace := BoxMesh.new()
	brace.size = Vector3(0.08, 1.0, 0.1)
	var cap := BoxMesh.new()
	cap.size = Vector3(2.0, 0.18, 0.24)
	_batch(leg, Mat.pair(Pal.WOOD), legs, true)
	_batch(brace, Mat.pair(Pal.DARK), braces)
	_batch(cap, Mat.pair(Pal.DARK), caps)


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
			_build_span(from - 0.8 / _r, angle + 0.8 / _r)
			from = -1.0


func _build_span(from: float, to: float) -> void:
	var red := Mat.pair(Pal.RED)
	var white := Mat.pair(Pal.WHITE)
	var panels := 8
	for side: float in [-1.0, 1.0]:
		var low: Array[Vector3] = []
		var high: Array[Vector3] = []
		for k in panels + 1:
			var part := float(k) / panels
			var angle := lerpf(from, to, part)
			low.append(_on_track(angle, 0.0) * Vector3(1.12 * side, 0.0, 0.0))
			high.append(_on_track(angle, 0.12 + 1.35 * sin(part * PI)) * Vector3(1.12 * side, 0.0, 0.0))
		for k in panels:
			_bar(high[k], high[k + 1], 0.16, red)
			_bar(low[k], low[k + 1], 0.14, red)
			if k > 0:
				_bar(low[k], high[k], 0.1, white)
			_bar(low[k] if k % 2 == 0 else high[k], high[k + 1] if k % 2 == 0 else low[k + 1], 0.07, white)


func _bar(a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	if a.distance_to(b) < 0.05:
		return
	var bar := Build.box(_frame, Vector3(thick, a.distance_to(b) + thick * 0.5, thick), mat)
	bar.transform = _stick(a, b).orthonormalized()
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------ the stations up there

func _build_station(which: int) -> void:
	_frame = Build.pivot(self)
	super(which)
	var dark := Mat.pair(Pal.DARK)
	var wood := Mat.pair(Pal.WOOD)
	# Legs under the platform.
	for x: float in [-3.9, -1.3, 1.3, 3.9]:
		for aside: float in [1.5, 3.35]:
			var dir := _station_spot(which, x, -aside)
			_bar(dir * (_r + 0.05), dir * (_planet.height(dir) - 0.3), 0.18, wood)
	for aside: float in [1.5, 3.35]:
		for x: float in [-2.6, 0.0, 2.6]:
			_bar(_station_spot(which, x - 1.35, -aside) * (_r - 0.02), _station_spot(which, x + 1.35, -aside) * (_r - 0.02), 0.2, dark)
	# A railing along the back and at the far end, so that she does not walk off by mistake.
	var corners: Array[Vector3] = []
	for x: float in [4.1, 2.75, 1.4, 0.0, -1.4, -2.75, -4.1]:
		corners.append(_station_spot(which, x, -PLATFORM_FAR + 0.06))
	corners.append(_station_spot(which, -4.1, -PLATFORM_NEAR - 1.0))
	_railing(corners, func(_k: int) -> float: return raise + PLATFORM_HIGH)
	_build_stairs(which)
	Build.bake(_frame)


## Posts and a handrail through these places. `lift` tells how high the floor is at each.
func _railing(places: Array[Vector3], lift: Callable) -> void:
	var dark := Mat.pair(Pal.DARK)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	add_child(solid)
	for k in places.size():
		var foot := places[k] * (R + float(lift.call(k)))
		_bar(foot, foot + places[k] * 0.85, 0.09, dark)
		if k == 0:
			continue
		var before := places[k - 1] * (R + float(lift.call(k - 1)))
		for high: float in [0.45, 0.85]:
			_bar(before + places[k - 1] * high, foot + places[k] * high, 0.07, Mat.pair(paint))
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
	var wood := Mat.pair(PLANKS)
	var dark := Mat.pair(Pal.DARK)
	var middle := (STAIRS_NEAR + STAIRS_FAR) * 0.5
	var wide := STAIRS_FAR - STAIRS_NEAR
	for i in STAIR_STEPS:
		var at := _stairs_point(which, (i + 0.5) / STAIR_STEPS, middle)
		var next := _stairs_point(which, (i + 1.5) / STAIR_STEPS, middle)
		var tread := Build.box(_frame, Vector3(wide, 0.07, STAIRS_LONG / STAIR_STEPS + 0.05), wood)
		tread.transform = Transform3D(_planet.upright_basis(at.normalized(), next.normalized()), at)
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
				_bar(here - here.normalized() * 0.12, _stairs_point(which, (k + 1) / 5.0, aside) - here.normalized() * 0.12, 0.14, dark)
			if k in [1, 2, 3]:
				var dir := here.normalized()
				_bar(here, dir * (_planet.height(dir) - 0.3), 0.16, Mat.pair(Pal.WOOD))
		_railing(places, func(k: int) -> float: return _stairs_point(which, k / 5.0, aside).length() - R)
	# A sign at the foot of the stairs.
	var foot := _station_spot(which, PLATFORM_HALF + STAIRS_LONG + 0.3, -STAIRS_FAR - 0.8)
	var sign := Node3D.new()
	world.stand(sign, foot, _station_spot(which, PLATFORM_HALF + STAIRS_LONG + 8.0, -middle - 3.0))
	Build.box(sign, Vector3(0.12, 1.9, 0.12), Mat.pair(Pal.WOOD), Vector3(0.0, 0.8, 0.0))
	Build.box(sign, Vector3(1.9, 0.66, 0.1), dark, Vector3(0.0, 1.6, 0.0))
	Build.box(sign, Vector3(1.78, 0.54, 0.13), Mat.pair(Pal.CREAM), Vector3(0.0, 1.6, 0.0))
	var words := Label3D.new()
	words.text = "SILTAJUNA"
	words.font_size = 80
	words.pixel_size = 0.0042
	words.modulate = Pal.COFFEE
	words.outline_size = 0
	words.double_sided = false
	words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	words.position = Vector3(0.0, 1.6, -0.08)
	words.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	sign.add_child(words)
	Decor.solid_cylinder(sign, 0.15, 2.0)
