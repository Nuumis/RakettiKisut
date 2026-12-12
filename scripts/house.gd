extends Node3D
## Her house, seen from outside. There is one on every planet, and they are all
## the same house: whichever door she goes in by, she comes into the same room
## (home.gd). It has a porch, a garden with a fence, a round tower, a chimney
## that smokes, and two cat ears on the roof, so that it can be told from afar.
##
## It stands on this node's position with its front toward -Z, and needs flat
## ground about SIZE metres round it. world.gd puts it up and sets `space`.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")

## How far round its middle the house and its garden reach, in metres.
const SIZE := 6.5
## Height of the floor above the ground, and of the walls above the floor.
const FLOOR := 0.35
const WALLS := 2.6
const WIDE := 6.0
const DEEP := 5.0
## The steepness of the roof, in degrees.
const PITCH := 43.0
## Where the tower stands, and how wide it is.
const TOWER_AT := Vector3(3.1, 0.0, -1.5)
const TOWER_RADIUS := 1.3

## Set by world.gd.
var space
## How round the ground under it is, in metres. The planet sets it.
var planet_radius := 40.0

var _wood: Material
var _dark: Material
var _cream: Material
var _red: Material


func _ready() -> void:
	_wood = Mat.pair(Pal.WOOD)
	_dark = Mat.pair(Pal.DARK)
	_cream = Mat.pair(Pal.CREAM)
	_red = Mat.pair(Pal.RED)
	_build_walls()
	_build_roof()
	_build_porch()
	_build_tower()
	_build_garden()
	Build.melt(self)
	var door := Door.new()
	door.house = self
	door.position = Vector3(0.0, FLOOR, -DEEP * 0.5 - 0.8)
	add_child(door)
	add_to_group("keep_clear")  # no rocket in the garden, please
	set_meta("radius", SIZE)


## The spot in front of the garden gate where she comes out.
func way_out() -> Vector3:
	return (global_transform * Vector3(0.0, 0.0, -5.6)).normalized()


## A place to look at from there: straight on, away from the house.
func view_out() -> Vector3:
	return (global_transform * Vector3(0.0, 0.0, -12.0)).normalized()


# ------------------------------------------------------------ building

func _build_walls() -> void:
	var top := FLOOR + WALLS
	# A stone foot, deep enough that the round ground never shows a gap under it.
	Build.box(self, Vector3(WIDE + 0.4, 1.3, DEEP + 0.4), Mat.pair(Pal.ROCK), Vector3(0.0, FLOOR - 0.65, 0.0))
	Build.box(self, Vector3(WIDE, WALLS, DEEP), _cream, Vector3(0.0, FLOOR + WALLS * 0.5, 0.0))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			Build.box(self, Vector3(0.26, WALLS, 0.26), _wood, Vector3(x * WIDE * 0.5, FLOOR + WALLS * 0.5, z * DEEP * 0.5))
	for z in [-1.0, 1.0]:
		Build.box(self, Vector3(WIDE + 0.2, 0.22, 0.2), _wood, Vector3(0.0, top, z * DEEP * 0.5))

	# The door: green with a round top, and a paw print on it.
	var front := -DEEP * 0.5
	for layer in [[0.64, 0.1, _wood], [0.5, 0.16, Mat.pair(Pal.LEAF)]]:
		var half: float = layer[0]
		Build.box(self, Vector3(half * 2.0, 1.55, layer[1]), layer[2], Vector3(0.0, FLOOR + 0.775, front - 0.02))
		Build.cylinder(self, half, half, layer[1], layer[2], Vector3(0.0, FLOOR + 1.55, front - 0.02), Vector3(90.0, 0.0, 0.0), 20)
	var paw := Build.pivot(self, Vector3(0.0, FLOOR + 1.45, front - 0.11))
	Build.sphere(paw, 0.13, _cream, Vector3(0.0, -0.06, 0.0), Vector3(1.0, 0.85, 0.2), 10)
	for toe in [Vector3(-0.15, 0.08, 0.0), Vector3(-0.05, 0.16, 0.0), Vector3(0.06, 0.16, 0.0), Vector3(0.16, 0.08, 0.0)]:
		Build.sphere(paw, 0.05, _cream, toe, Vector3(1.0, 1.2, 0.35), 8)
	Build.sphere(self, 0.06, Mat.glow(Pal.GOLD), Vector3(0.36, FLOOR + 0.85, front - 0.13), Vector3.ONE, 8)

	# Windows: a big one with a flower box beside the door, and some on the other walls.
	_window(Vector3(-1.95, FLOOR + 1.35, front), 0.0, 1.25, true)
	_window(Vector3(-WIDE * 0.5, FLOOR + 1.4, 0.2), 90.0, 1.3, true)
	_window(Vector3(WIDE * 0.5, FLOOR + 1.4, 1.1), -90.0, 1.1, true)
	_window(Vector3(-1.4, FLOOR + 1.4, -front), 180.0, 1.2, false)
	_window(Vector3(1.4, FLOOR + 1.4, -front), 180.0, 1.2, false)
	# The round window under the roof.
	Build.cylinder(self, 0.6, 0.6, 0.1, _wood, Vector3(0.0, top + 0.95, front - 0.03), Vector3(90.0, 0.0, 0.0), 20)
	Build.cylinder(self, 0.48, 0.48, 0.13, Mat.glow(Color("ffe9a0")), Vector3(0.0, top + 0.95, front - 0.03), Vector3(90.0, 0.0, 0.0), 20)
	Build.box(self, Vector3(0.96, 0.06, 0.06), _wood, Vector3(0.0, top + 0.95, front - 0.1))
	Build.box(self, Vector3(0.06, 0.96, 0.06), _wood, Vector3(0.0, top + 0.95, front - 0.1))

	Decor.solid_box(self, Vector3(WIDE + 0.3, WALLS + 2.6, DEEP + 0.3), Vector3(0.0, (WALLS + 2.6) * 0.5 - 0.4, 0.0))


## A window with warm light behind it, shutters, and maybe a box of flowers.
## `turn` is which way its wall faces: 0 is the front, 180 the back.
func _window(at: Vector3, turn: float, wide: float, flowers: bool) -> void:
	var w := Build.pivot(self, at, Vector3(0.0, turn, 0.0))
	Build.box(w, Vector3(wide + 0.16, 1.16, 0.1), _wood, Vector3(0.0, 0.0, -0.02))
	Build.box(w, Vector3(wide, 1.0, 0.13), Mat.glow(Color("ffe9a0")), Vector3(0.0, 0.0, -0.02))
	Build.box(w, Vector3(0.06, 1.0, 0.06), _wood, Vector3(0.0, 0.0, -0.1))
	Build.box(w, Vector3(wide, 0.06, 0.06), _wood, Vector3(0.0, 0.08, -0.1))
	for side in [-1.0, 1.0]:
		Build.box(w, Vector3(0.32, 1.16, 0.08), Mat.pair(Pal.LEAF), Vector3((wide * 0.5 + 0.27) * side, 0.0, -0.05))
		for y in [-0.3, 0.0, 0.3]:
			Build.box(w, Vector3(0.22, 0.05, 0.1), Mat.pair(Pal.GRASS), Vector3((wide * 0.5 + 0.27) * side, y, -0.05))
	if not flowers:
		return
	Build.box(w, Vector3(wide + 0.1, 0.22, 0.3), _wood, Vector3(0.0, -0.68, -0.18))
	var heads := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE)]
	for i in 6:
		var x := lerpf(-wide * 0.45, wide * 0.45, i / 5.0)
		Build.sphere(w, 0.1, Mat.pair(Pal.LEAF), Vector3(x, -0.53, -0.18), Vector3.ONE, 7)
		Build.sphere(w, 0.075, heads[i % 3], Vector3(x, -0.43 + (i % 2) * 0.05, -0.22), Vector3.ONE, 7)


func _build_roof() -> void:
	var top := FLOOR + WALLS
	var slope := deg_to_rad(PITCH)
	var rise := WIDE * 0.5 * tan(slope)
	# The wall under the roof, at the front and the back.
	var gable := PrismMesh.new()
	gable.size = Vector3(WIDE, rise, DEEP)
	Build.add(self, gable, _cream, Vector3(0.0, top + rise * 0.5, 0.0))

	var run := WIDE * 0.5 + 0.6
	var long := run / cos(slope)
	var deep := DEEP + 1.1
	var rows := Mat.cel(Pal.RED[0].lightened(0.1), Pal.RED[1].lightened(0.06))
	for side in [-1.0, 1.0]:
		# One half of the roof, hinged at the ridge. Down the slope is +x for the right half.
		var half := Build.pivot(self, Vector3(0.0, top + rise + 0.1, 0.0), Vector3(0.0, 0.0, -PITCH * side))
		Build.box(half, Vector3(long, 0.2, deep), _red, Vector3(long * 0.5 * side, 0.0, 0.0))
		for i in 4:
			Build.box(half, Vector3(0.16, 0.08, deep + 0.04), rows, Vector3((0.7 + i * 1.15) * side, 0.12, 0.0))
		for z in [-1.0, 1.0]:
			Build.box(half, Vector3(long, 0.32, 0.12), _cream, Vector3(long * 0.5 * side, -0.04, z * deep * 0.5))
		# A cat's ear, standing on the slope near the front.
		var ear := Build.pivot(half, Vector3(1.75 * side, 0.05, -1.7), Vector3(0.0, 0.0, (PITCH - 20.0) * side))
		Build.cylinder(ear, 0.0, 0.72, 1.5, _red, Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 10).scale.z = 0.6
		Build.cylinder(ear, 0.0, 0.45, 1.0, Mat.pair(Pal.PINK), Vector3(0.0, 0.5, -0.2), Vector3.ZERO, 10).scale.z = 0.6
	Build.cylinder(self, 0.14, 0.14, deep + 0.1, _cream, Vector3(0.0, top + rise + 0.2, 0.0), Vector3(90.0, 0.0, 0.0), 8)

	# The chimney, with smoke.
	var chimney := Vector3(-1.7, top + 2.1, 1.4)
	Build.box(self, Vector3(0.75, 2.4, 0.75), Mat.pair(Pal.ROCK), chimney)
	Build.box(self, Vector3(0.95, 0.2, 0.95), _dark, chimney + Vector3(0.0, 1.2, 0.0))
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	puff.radial_segments = 7
	puff.rings = 4
	smoke.mesh = puff
	smoke.material_override = Mat.pair(Pal.WHITE)
	smoke.amount = 7
	smoke.lifetime = 4.0
	smoke.local_coords = true  # it belongs to this planet, also when the planets are moved
	smoke.preprocess = 4.0
	smoke.direction = Vector3(0.25, 1.0, 0.0)
	smoke.spread = 8.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.5
	smoke.position = chimney + Vector3(0.0, 1.4, 0.0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)


func _build_porch() -> void:
	var front := -DEEP * 0.5
	# A wooden deck with two steps down. Underneath, the steps are a slope, so
	# that she can simply walk up.
	Build.box(self, Vector3(3.3, 0.6, 1.5), _wood, Vector3(0.0, FLOOR - 0.3, front - 0.75))
	for i in 4:
		Build.box(self, Vector3(3.3, 0.02, 0.04), _dark, Vector3(0.0, FLOOR + 0.005, front - 0.3 - i * 0.36))
	Build.box(self, Vector3(2.0, 0.6, 0.4), _wood, Vector3(0.0, FLOOR - 0.42, front - 1.7))
	Build.box(self, Vector3(2.0, 0.6, 0.4), _wood, Vector3(0.0, FLOOR - 0.56, front - 2.1))
	Decor.solid_box(self, Vector3(3.3, 0.8, 1.5), Vector3(0.0, FLOOR - 0.4, front - 0.75))
	var ramp := Build.pivot(self, Vector3(0.0, FLOOR, front - 1.45), Vector3(-19.0, 0.0, 0.0))
	Decor.solid_box(ramp, Vector3(2.4, 0.4, 2.0), Vector3(0.0, -0.21, -1.0))

	# A striped roof on two posts, and a lantern at each side of the door.
	for side in [-1.0, 1.0]:
		Build.box(self, Vector3(0.14, 2.3, 0.14), _wood, Vector3(1.5 * side, FLOOR + 1.1, front - 1.35))
		Decor.solid_box(self, Vector3(0.16, 2.3, 0.16), Vector3(1.5 * side, FLOOR + 1.1, front - 1.35))
		Build.box(self, Vector3(0.2, 0.28, 0.2), Mat.glow(Pal.GOLD), Vector3(0.92 * side, FLOOR + 1.6, front - 0.18))
		Build.box(self, Vector3(0.26, 0.06, 0.26), _dark, Vector3(0.92 * side, FLOOR + 1.77, front - 0.18))
		Build.box(self, Vector3(0.26, 0.06, 0.26), _dark, Vector3(0.92 * side, FLOOR + 1.43, front - 0.18))
	var awning := Build.pivot(self, Vector3(0.0, FLOOR + 2.42, front - 0.8), Vector3(-13.0, 0.0, 0.0))
	for i in 9:
		Build.box(awning, Vector3(0.4, 0.1, 1.75), _red if i % 2 == 0 else _cream, Vector3(-1.6 + i * 0.4, 0.0, 0.0))
		Build.sphere(awning, 0.2, _red if i % 2 == 0 else _cream, Vector3(-1.6 + i * 0.4, -0.05, -0.87), Vector3(1.0, 0.8, 0.25), 8)


func _build_tower() -> void:
	var t := Build.pivot(self, TOWER_AT)
	var high := FLOOR + 4.6
	Build.cylinder(t, TOWER_RADIUS + 0.12, TOWER_RADIUS + 0.2, 1.2, Mat.pair(Pal.ROCK), Vector3(0.0, FLOOR - 0.5, 0.0), Vector3.ZERO, 20)
	Build.cylinder(t, TOWER_RADIUS, TOWER_RADIUS, high, _cream, Vector3(0.0, high * 0.5, 0.0), Vector3.ZERO, 20)
	for y in [FLOOR + WALLS, high - 0.08]:
		Build.cylinder(t, TOWER_RADIUS + 0.08, TOWER_RADIUS + 0.08, 0.2, _wood, Vector3(0.0, y, 0.0), Vector3.ZERO, 20)
	Build.cylinder(t, 0.0, TOWER_RADIUS + 0.55, 2.4, _red, Vector3(0.0, high + 1.15, 0.0), Vector3.ZERO, 20)
	Build.cylinder(t, TOWER_RADIUS + 0.56, TOWER_RADIUS + 0.56, 0.1, _cream, Vector3(0.0, high - 0.02, 0.0), Vector3.ZERO, 20)
	# A flag that turns in the wind.
	Build.cylinder(t, 0.035, 0.035, 1.3, _dark, Vector3(0.0, high + 2.8, 0.0), Vector3.ZERO, 6)
	Build.sphere(t, 0.09, Mat.glow(Pal.GOLD), Vector3(0.0, high + 3.48, 0.0), Vector3.ONE, 8)
	var flag := Flag.new()
	flag.position = Vector3(0.0, high + 3.1, 0.0)
	t.add_child(flag)
	Build.box(flag, Vector3(0.85, 0.5, 0.03), Mat.pair(Pal.YELLOW), Vector3(0.45, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		Build.sphere(flag, 0.1, _red, Vector3(0.45, -0.04, 0.02 * side), Vector3(1.0, 0.8, 0.3), 8)
		for toe in [Vector3(0.33, 0.06, 0.0), Vector3(0.45, 0.12, 0.0), Vector3(0.57, 0.06, 0.0)]:
			Build.sphere(flag, 0.045, _red, toe + Vector3(0.0, 0.0, 0.02 * side), Vector3(1.0, 1.0, 0.5), 6)
	# Tall windows: low ones and high ones, toward the front and the side.
	for height in [FLOOR + 1.35, FLOOR + 3.5]:
		for turn in [10.0, -75.0]:
			var w := Build.pivot(t, Vector3(0.0, height, 0.0), Vector3(0.0, turn, 0.0))
			var out := -TOWER_RADIUS
			Build.box(w, Vector3(0.66, 1.06, 0.16), _wood, Vector3(0.0, 0.0, out + 0.02))
			Build.box(w, Vector3(0.52, 0.92, 0.2), Mat.glow(Color("ffe9a0")), Vector3(0.0, 0.0, out + 0.02))
			Build.box(w, Vector3(0.05, 0.92, 0.06), _wood, Vector3(0.0, 0.0, out - 0.08))
			Build.box(w, Vector3(0.52, 0.05, 0.06), _wood, Vector3(0.0, 0.1, out - 0.08))
	Decor.solid_cylinder(t, TOWER_RADIUS + 0.15, high + 1.0)


func _build_garden() -> void:
	# A white fence round the front, following the round ground, with a wide gate.
	var runs := [[Vector2(-4.4, -5.0), Vector2(-1.7, -5.0)], [Vector2(1.7, -5.0), Vector2(5.1, -5.0)],
			[Vector2(-4.4, -5.0), Vector2(-4.4, -1.6)], [Vector2(5.1, -5.0), Vector2(5.1, -2.4)]]
	var white := Mat.pair(Pal.WHITE)
	var places: Array[Vector2] = []
	for run in runs:
		var from: Vector2 = run[0]
		var to: Vector2 = run[1]
		var count := roundi(from.distance_to(to) / 0.34)
		for i in count + 1:
			places.append(from.lerp(to, float(i) / count))
		var middle := (from + to) * 0.5
		var turn := rad_to_deg(-(to - from).angle())
		var long := from.distance_to(to)
		for height in [0.24, 0.5]:
			Build.box(self, Vector3(long, 0.07, 0.05), white, _on_ground(middle) + Vector3(0.0, height, 0.0), Vector3(0.0, turn, 0.0))
		var barrier := Build.pivot(self, _on_ground(middle), Vector3(0.0, turn, 0.0))
		Decor.solid_box(barrier, Vector3(long, 0.9, 0.12), Vector3(0.0, 0.25, 0.0))
	var picket := CylinderMesh.new()
	picket.top_radius = 0.03
	picket.bottom_radius = 0.06
	picket.height = 0.85
	picket.radial_segments = 4
	picket.rings = 1
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = picket
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, _on_ground(places[i]) + Vector3(0.0, 0.32, 0.0)))
	var fence := MultiMeshInstance3D.new()
	fence.multimesh = batch
	fence.material_override = white
	add_child(fence)

	# Stepping stones, a letter box, and flowers along the wall.
	for at in [Vector2(0.1, -4.95), Vector2(-0.12, -5.5)]:
		Build.cylinder(self, 0.4, 0.44, 0.12, Mat.pair(Pal.ROCK), _on_ground(at) + Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 9)
	var post := _on_ground(Vector2(-1.75, -5.35))
	Build.cylinder(self, 0.05, 0.05, 1.0, _wood, post + Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 6)
	Build.box(self, Vector3(0.3, 0.24, 0.42), _red, post + Vector3(0.0, 0.95, 0.0))
	Build.box(self, Vector3(0.34, 0.06, 0.46), _cream, post + Vector3(0.0, 1.09, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for at in [Vector2(-3.6, -3.1), Vector2(-3.75, 1.6), Vector2(3.6, 2.0)]:
		var bush := Decor.bush(rng)
		bush.position = _on_ground(at)
		add_child(bush)
	var heads := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE), Mat.pair(Pal.YELLOW)]
	for i in 16:
		var x := -4.0 + i * 0.16 if i < 9 else 2.2 + (i - 9) * 0.4
		var at := _on_ground(Vector2(x, -4.5 + rng.randf() * 0.45))
		var high := rng.randf_range(0.25, 0.45)
		Build.cylinder(self, 0.02, 0.02, high, Mat.pair(Pal.LEAF), at + Vector3(0.0, high * 0.5, 0.0), Vector3.ZERO, 5)
		Build.sphere(self, 0.09, heads[i % 4], at + Vector3(0.0, high, 0.0), Vector3(1.0, 0.75, 1.0), 7)


## A point on the round ground, `at` metres to the right and back from the
## middle of the house, as measured from this node.
func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, -at.length_squared() / (2.0 * planet_radius), at.y)


# ------------------------------------------------------------ small helpers

## The flag on the tower, swinging in the wind.
class Flag extends Node3D:
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		rotation.y = 0.5 + sin(_time * 0.7) * 0.5 + sin(_time * 4.0) * 0.06


## The front door: □ takes her in.
class Door extends Node3D:
	var house

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position)

	func prompt() -> String:
		return "[E]  Mene kotiin"

	func interact(_who: Node) -> void:
		house.space.room.go(true)
