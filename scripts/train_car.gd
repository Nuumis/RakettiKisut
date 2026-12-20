extends Node3D
## One car of the little train: the steam engine, or the open wagon behind it.
## Set `kind` before adding it to the world. A car stands on the rails at its
## own origin with its front toward -Z; train.gd puts it in the right place on
## the line and tells it how far it has rolled, and the car turns its own
## wheels, bobs, puffs smoke and lights its lamps.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Cat := preload("res://scripts/cat.gd")

const ENGINE := "engine"
const WAGON := "wagon"

## Each rail lies this far from the middle of the line, so the wheels do too.
const RAIL_ASIDE := 0.45
## How long the train is: from the middle of the engine to the tips of its
## buffers, from the middle of the wagon to its back end, and how far apart
## the two middles are when coupled together.
const ENGINE_NOSE := 1.5
const WAGON_TAIL := 1.25
const ENGINE_TO_WAGON := 2.8
## The doorways are in the middle of the wagon; she can get on from beside
## this much of its length, to either side of the middle.
const DOOR_HALF := 0.9

## The big wheels of the engine, and how far the rod that joins them swings.
const DRIVER_RADIUS := 0.28
const ROD_THROW := 0.13
## One gentle bob for every so many metres rolled.
const BOB_EVERY := 2.2

## The lamps: a warm colour, how bright, and how slowly the light thins out
## with distance (smaller gives a wider pool).
const LAMP_COLOR := Color("ffd27a")
const LAMP_ENERGY := 2.2
const LAMP_SPREAD := 0.5

## Brass for the shiny bits and paler wood for the wagon floor: close relatives
## of the colours in pal.gd.
const BRASS := [Color("f0c75e"), Color("c4953a")]
const PLANKS := [Color("b5835a"), Color("875a3c")]

## ENGINE or WAGON.
var kind := ENGINE
## The main colour, and who drives it (one of KEEPERS in cat_cast.gd).
var paint: Array = Pal.RED
var driver_kind := "train"
## Who the engine's driver (a cat) watches when they come near: the girl.
var watch: Node3D
## Wagon only: the spot on the bench where she sits. Its -Z is the way she faces.
var seat: Node3D

var _body: Node3D  # everything that bobs up and down
var _wheels: Array[Node3D] = []
var _wheel_radius: Array[float] = []
var _rods: Array[Node3D] = []
var _rod_z := 0.0
var _smoke: CPUParticles3D
var _lamps: Array[OmniLight3D] = []
var _solid_body: AnimatableBody3D


func _ready() -> void:
	_body = Build.pivot(self)
	if kind == WAGON:
		_build_wagon()
	else:
		_build_engine()
	no_small_shadows(self)


## Stops the small bits of a model (knobs, lamps, buffers) from casting
## shadows. Nobody would see shadows that small, and each one costs a little
## drawing time. "Small" is smaller than `size` metres in every direction.
static func no_small_shadows(node: Node, size := 0.22) -> void:
	var shape := node as MeshInstance3D
	if shape != null and shape.mesh != null:
		var extent := shape.mesh.get_aabb().size * shape.scale.abs()
		if maxf(extent.x, maxf(extent.y, extent.z)) < size:
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		no_small_shadows(child, size)


## Called every moment by train.gd. `metres` is how far the train has rolled
## altogether; `lively` is 0 standing still and 1 at full speed.
func roll(metres: float, lively: float) -> void:
	for i in _wheels.size():
		_wheels[i].rotation.x = -fposmod(metres / _wheel_radius[i], TAU)
	var turn := -fposmod(metres / DRIVER_RADIUS, TAU)
	for rod in _rods:
		rod.position.y = DRIVER_RADIUS + cos(turn) * ROD_THROW
		rod.position.z = _rod_z + sin(turn) * ROD_THROW

	var beat := fposmod(metres / BOB_EVERY, 2.0) * TAU
	if kind == WAGON:
		_body.position.y = sin(beat * 0.5 + 2.0) * 0.008 * lively
	else:
		_body.position.y = sin(beat) * 0.012 * lively
		_body.rotation.x = sin(beat + 1.3) * 0.006 * lively
		_smoke.emitting = lively > 0.1


## How brightly the lamps shine: 0 by day (a light would only make the sunlit
## ground too bright), 1 at night.
func set_night(amount: float) -> void:
	for lamp in _lamps:
		lamp.visible = amount > 0.02
		lamp.light_energy = LAMP_ENERGY * amount


## Solid means she bumps into the car instead of walking through it.
func set_solid(on: bool) -> void:
	_solid_body.collision_layer = 1 if on else 0


# ------------------------------------------------------------ the engine

func _build_engine() -> void:
	var red := Mat.pair(paint)
	var cream := Mat.pair(Pal.CREAM)
	var dark := Mat.pair(Pal.DARK)
	var brass := Mat.pair(BRASS)
	var lengthways := Vector3(90.0, 0.0, 0.0)  # lays a cylinder along the engine

	# The floor everything stands on, with a red beam and two buffers at the nose.
	Build.box(_body, Vector3(1.06, 0.07, 2.6), dark, Vector3(0.0, 0.6, 0.0))
	Build.box(_body, Vector3(1.2, 0.2, 0.1), red, Vector3(0.0, 0.5, -1.3))
	Build.box(_body, Vector3(1.2, 0.2, 0.1), dark, Vector3(0.0, 0.5, 1.3))
	for x: float in [-0.36, 0.36]:
		Build.cylinder(_body, 0.07, 0.07, 0.14, dark, Vector3(x, 0.5, -1.4), lengthways, 8)
		Build.cylinder(_body, 0.1, 0.1, 0.04, cream, Vector3(x, 0.5, -1.48), lengthways, 10)

	# The boiler: a red barrel with pale bands, a dark front with a brass ring,
	# and a brass dome on top.
	Build.cylinder(_body, 0.4, 0.4, 1.45, red, Vector3(0.0, 1.04, -0.42), lengthways, 16)
	Build.cylinder(_body, 0.43, 0.43, 0.36, dark, Vector3(0.0, 1.04, -1.03), lengthways, 16)
	for z: float in [-0.7, 0.02]:
		Build.cylinder(_body, 0.415, 0.415, 0.07, cream, Vector3(0.0, 1.04, z), lengthways, 16)
	Build.torus(_body, 0.23, 0.31, brass, Vector3(0.0, 1.04, -1.21), lengthways, Vector3(1.0, 0.4, 1.0))
	Build.sphere(_body, 0.06, brass, Vector3(0.0, 1.04, -1.23), Vector3.ONE, 8)
	Build.sphere(_body, 0.17, brass, Vector3(0.0, 1.44, -0.3), Vector3(1.0, 0.85, 1.0), 12)

	# The chimney, and a lamp in front of it.
	Build.cylinder(_body, 0.13, 0.1, 0.44, dark, Vector3(0.0, 1.66, -0.98), Vector3.ZERO, 10)
	Build.cylinder(_body, 0.17, 0.14, 0.08, brass, Vector3(0.0, 1.9, -0.98), Vector3.ZERO, 10)
	Build.box(_body, Vector3(0.18, 0.18, 0.12), dark, Vector3(0.0, 1.55, -1.19))
	Build.cylinder(_body, 0.07, 0.07, 0.03, Mat.glow(Pal.GOLD), Vector3(0.0, 1.55, -1.26), lengthways, 10)
	_add_lamp(Vector3(0.0, 1.6, -1.9), 6.0)

	# The driver's cab at the back: a floor, four red walls with a pale rim round
	# them, four posts and a roof. It is open inside, and there the driver sits.
	Build.box(_body, Vector3(1.2, 0.295, 0.96), red, Vector3(0.0, 0.7825, 0.8))
	Build.box(_body, Vector3(1.06, 0.02, 0.82), Mat.pair(PLANKS), Vector3(0.0, 0.925, 0.8))
	for side: float in [-1.0, 1.0]:
		Build.box(_body, Vector3(0.07, 0.445, 0.96), red, Vector3(0.565 * side, 1.1525, 0.8))
		Build.box(_body, Vector3(1.06, 0.445, 0.07), red, Vector3(0.0, 1.1525, 0.8 + 0.445 * side))
		Build.box(_body, Vector3(0.11, 0.08, 0.99), cream, Vector3(0.56 * side, 1.34, 0.8))
		Build.box(_body, Vector3(1.01, 0.08, 0.11), cream, Vector3(0.0, 1.34, 0.8 + 0.44 * side))
	for x: float in [-0.56, 0.56]:
		for z: float in [0.36, 1.24]:
			Build.box(_body, Vector3(0.08, 0.52, 0.08), dark, Vector3(x, 1.63, z))
	Build.box(_body, Vector3(1.4, 0.07, 1.26), cream, Vector3(0.0, 1.92, 0.8))
	Build.box(_body, Vector3(0.96, 0.06, 1.26), cream, Vector3(0.0, 1.98, 0.8))

	# The driver: a cat, who turns to look at her when she is near.
	var driver := Cat.new()
	driver.kind = driver_kind
	driver.look_target = watch
	driver.position = Vector3(0.0, 0.935, 0.86)
	_body.add_child(driver)
	Build.no_shadows(driver)  # it sits in the shade of the cab roof anyway

	# Puffs from the chimney while it is moving.
	_smoke = _make_smoke()
	_smoke.position = Vector3(0.0, 1.98, -0.98)
	_body.add_child(_smoke)

	# Wheels: two big pairs joined by a brass rod, and a small pair in front.
	_rod_z = 0.35
	for x: float in [-RAIL_ASIDE, RAIL_ASIDE]:
		_add_wheel(Vector3(x, DRIVER_RADIUS, -0.05), DRIVER_RADIUS)
		_add_wheel(Vector3(x, DRIVER_RADIUS, 0.75), DRIVER_RADIUS)
		_add_wheel(Vector3(x, 0.18, -0.9), 0.18)
		_rods.append(Build.box(self, Vector3(0.04, 0.06, 0.9), brass, Vector3(x * 1.2, DRIVER_RADIUS, _rod_z)))

	# The hook that pulls the wagon.
	Build.box(self, Vector3(0.08, 0.06, 0.34), dark, Vector3(0.0, 0.47, 1.45))

	_make_solid([
		[Vector3(1.2, 1.45, 2.8), Vector3(0.0, 0.725, 0.0)],
		[Vector3(1.36, 0.62, 1.2), Vector3(0.0, 1.7, 0.8)],
	])


## Soft puffs that drift up and are left behind as the engine moves on.
func _make_smoke() -> CPUParticles3D:
	var puff := SphereMesh.new()
	puff.radius = 0.19
	puff.height = 0.38
	puff.radial_segments = 8
	puff.rings = 4
	# Each puff swells quickly and then shrinks away to nothing.
	var size := Curve.new()
	size.add_point(Vector2(0.0, 0.45))
	size.add_point(Vector2(0.35, 1.0))
	size.add_point(Vector2(1.0, 0.0))

	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.material_override = Mat.pair(Pal.ROCK)
	smoke.amount = 9
	smoke.lifetime = 1.9
	smoke.local_coords = false
	smoke.add_to_group("loose_smoke")
	smoke.emitting = false
	smoke.direction = Vector3.UP
	smoke.spread = 14.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.5
	smoke.damping_min = 0.4
	smoke.damping_max = 0.6
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.3
	smoke.scale_amount_curve = size
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


# ------------------------------------------------------------ the wagon

func _build_wagon() -> void:
	var red := Mat.pair(paint)
	var cream := Mat.pair(Pal.CREAM)
	var dark := Mat.pair(Pal.DARK)
	var brass := Mat.pair(BRASS)

	# Frame, floor, and the bar that hooks onto the engine.
	Build.box(_body, Vector3(0.7, 0.1, 2.3), dark, Vector3(0.0, 0.47, 0.0))
	Build.box(_body, Vector3(1.26, 0.1, 2.4), Mat.pair(PLANKS), Vector3(0.0, 0.57, 0.0))
	Build.box(_body, Vector3(0.08, 0.06, 0.34), dark, Vector3(0.0, 0.47, -1.33))

	# Low pale walls with a red rail on top and a brass knob on each corner.
	# The gap in the middle of each side is the doorway.
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.79, 0.79]:
			Build.box(_body, Vector3(0.06, 0.4, 0.78), cream, Vector3(x, 0.82, z))
			Build.box(_body, Vector3(0.09, 0.05, 0.8), red, Vector3(x, 1.045, z))
		for z: float in [-1.17, 1.17]:
			Build.sphere(_body, 0.06, brass, Vector3(x, 1.1, z), Vector3.ONE, 8)
	for z: float in [-1.17, 1.17]:
		Build.box(_body, Vector3(1.26, 0.4, 0.06), cream, Vector3(0.0, 0.82, z))
		Build.box(_body, Vector3(1.29, 0.05, 0.09), red, Vector3(0.0, 1.045, z))

	# The bench across the back, facing forward. It has no back of its own (the
	# wagon's end wall does that job), so she can be seen sitting on it from behind.
	Build.box(_body, Vector3(1.06, 0.07, 0.46), Mat.pair(Pal.WOOD), Vector3(0.0, 0.955, 0.91))
	for x: float in [-0.44, 0.44]:
		Build.box(_body, Vector3(0.07, 0.32, 0.07), dark, Vector3(x, 0.78, 0.74))

	# A little lamp on a post at each back corner.
	for x: float in [-0.58, 0.58]:
		Build.box(_body, Vector3(0.05, 0.6, 0.05), dark, Vector3(x, 1.38, 1.17))
		Build.box(_body, Vector3(0.13, 0.15, 0.13), Mat.glow(Pal.GOLD), Vector3(x, 1.74, 1.17))
		Build.box(_body, Vector3(0.17, 0.04, 0.17), dark, Vector3(x, 1.83, 1.17))
	_add_lamp(Vector3(0.0, 2.0, 0.5), 5.0)

	# Where she sits. The marker does not bob with the wagon, so the camera
	# that follows her stays steady.
	seat = Build.pivot(self, Vector3(0.0, 0.99, 0.93))
	seat.name = "Seat"

	for x: float in [-RAIL_ASIDE, RAIL_ASIDE]:
		for z: float in [-0.72, 0.72]:
			_add_wheel(Vector3(x, 0.22, z), 0.22)

	# Solid: the floor, the six pieces of wall, and the bench.
	_make_solid([
		[Vector3(1.26, 0.62, 2.4), Vector3(0.0, 0.31, 0.0)],
		[Vector3(0.08, 0.42, 0.78), Vector3(-0.6, 0.83, -0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(0.6, 0.83, -0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(-0.6, 0.83, 0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(0.6, 0.83, 0.79)],
		[Vector3(1.26, 0.42, 0.08), Vector3(0.0, 0.83, -1.17)],
		[Vector3(1.26, 0.42, 0.08), Vector3(0.0, 0.83, 1.17)],
		[Vector3(1.06, 0.38, 0.46), Vector3(0.0, 0.8, 0.91)],
	])


# ------------------------------------------------------------ shared pieces

## A wheel that turns as the train rolls. `at` is its middle.
func _add_wheel(at: Vector3, radius: float) -> void:
	var hub := Build.pivot(self, at)
	var across := Vector3(0.0, 0.0, 90.0)  # lays a cylinder on its side, along the axle
	Build.cylinder(hub, radius, radius, 0.09, Mat.pair(Pal.DARK), Vector3.ZERO, across, 14)
	# The red middle, and two pale bars across it so that you can see the wheel
	# turning. The dark rim already casts the wheel's whole shadow.
	for part: MeshInstance3D in [
		Build.cylinder(hub, radius * 0.78, radius * 0.78, 0.11, Mat.pair(paint), Vector3.ZERO, across, 12),
		Build.box(hub, Vector3(0.125, radius * 1.5, 0.05), Mat.pair(Pal.CREAM)),
		Build.box(hub, Vector3(0.125, 0.05, radius * 1.5), Mat.pair(Pal.CREAM)),
	]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wheels.append(hub)
	_wheel_radius.append(radius)


## A light that set_night() switches on where it is dark.
func _add_lamp(at: Vector3, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = 0.0
	lamp.omni_range = reach
	lamp.omni_attenuation = LAMP_SPREAD
	lamp.shadow_enabled = false
	lamp.position = at
	lamp.visible = false
	_body.add_child(lamp)
	_lamps.append(lamp)


## Gives the car its solid shape out of boxes: `boxes` holds [size, middle] pairs.
func _make_solid(boxes: Array) -> void:
	_solid_body = AnimatableBody3D.new()
	_solid_body.sync_to_physics = false
	_solid_body.collision_layer = 1
	_solid_body.collision_mask = 0
	for entry in boxes:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = entry[0]
		shape.shape = box
		shape.position = entry[1]
		_solid_body.add_child(shape)
	add_child(_solid_body)
