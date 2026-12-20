extends Node3D
## Everything there is: all the planets, the girl, her camera, the rocket, her
## home from the inside, the sky and the light.
##
## The planet she is on always has its centre at (0, 0, 0), so on any planet
## "up" is simply the arrow from (0, 0, 0) to wherever something is. The other
## planets hang far away as something to look at, and stand still. Halfway
## through a flight between two of them everything (the planets, the girl, the
## rocket and the camera) is moved by the same amount, so that the planet ahead
## becomes the one at (0, 0, 0). Nothing moves on the screen, so it cannot be
## seen. See _change_planet().
##
## main.gd makes this. The planets are in `lands`, in the order of LANDS.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const World := preload("res://scripts/world.gd")
const MushroomPlanet := preload("res://scripts/mushroom_planet.gd")
const RingPlanet := preload("res://scripts/ring_planet.gd")
const WaterPlanet := preload("res://scripts/water_planet.gd")
const SakuraPlanet := preload("res://scripts/sakura_planet.gd")
const MarsPlanet := preload("res://scripts/mars_planet.gd")
const JunglePlanet := preload("res://scripts/jungle_planet.gd")
const MazePlanet := preload("res://scripts/maze_planet.gd")
const WinterPlanet := preload("res://scripts/winter_planet.gd")
const CubePlanet := preload("res://scripts/cube_planet.gd")
const ClimbPlanet := preload("res://scripts/climb_planet.gd")
const Home := preload("res://scripts/home.gd")
const Planet := preload("res://scripts/planet.gd")
const Player := preload("res://scripts/player.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Rocket := preload("res://scripts/rocket.gd")
const Rover := preload("res://scripts/rover.gd")
const MyBike := preload("res://scripts/my_bike.gd")
const Blaster := preload("res://scripts/blaster.gd")
const Aiming := preload("res://scripts/aiming.gd")
const Hook := preload("res://scripts/hook.gd")
const Pointer := preload("res://scripts/pointer.gd")
const SKY_SHADER := preload("res://shaders/sky.gdshader")
const DUST_SHADER := preload("res://shaders/stardust.gdshader")
const GLITTER_SHADER := preload("res://shaders/glitter.gdshader")
const MagicDust := preload("res://scripts/magic_dust.gd")

## Every planet: [its script, its name in the scene tree, which way it lies
## from home, how far away its middle is]. A saved game remembers the planet by
## its number (1 is the first), so add new ones at the end.
## No two may be nearer to each other than about 340 metres.
const LANDS := [
	[World, "World", Vector3.ZERO, 0.0],
	[MushroomPlanet, "MushroomPlanet", Vector3(-0.62, 0.55, -0.56), 360.0],
	[RingPlanet, "RingPlanet", Vector3(0.3, 0.17, -0.94), 380.0],
	[WaterPlanet, "WaterPlanet", Vector3(-0.28, -0.37, -0.62), 380.0],
	[SakuraPlanet, "SakuraPlanet", Vector3(0.78, 0.62, 0.0), 380.0],
	[MarsPlanet, "MarsPlanet", Vector3(0.8, -0.6, 0.0), 380.0],
	[JunglePlanet, "JunglePlanet", Vector3(-0.5, 0.45, 0.74), 400.0],
	[MazePlanet, "MazePlanet", Vector3(0.52, 0.03, 0.85), 400.0],
	[WinterPlanet, "WinterPlanet", Vector3(-0.76, -0.52, 0.4), 400.0],
	[CubePlanet, "CubePlanet", Vector3(-0.07, -1.0, -0.03), 420.0],
	[ClimbPlanet, "ClimbPlanet", Vector3(-0.09, 0.99, 0.11), 420.0],
]
## Nothing on any planet is higher than this above the ground, in metres.
const TALLEST := 14.0
## How high above the ground the sky begins to turn into space, and where it is all space.
const SPACE_BEGINS := 22.0
## It is never darker than this in her home, whatever the planet outside.
const ROOM_TINT := Vector3(0.46, 0.42, 0.6)
const SPACE_FULL := 85.0
## Specks of stardust that show how fast the rocket is going: how many, and the
## size of the box round the camera they are in, in metres.
const DUST_COUNT := 220
const DUST_BOX := 60.0
## Wisps of magic dust that twinkle between the planets: how many, how many stars
## there are in each, and the size of the box round the camera they are in.
const WISPS := 16
const WISP_STARS := 46
const GLITTER_BOX := 84.0
## Petals on the wind: how many there are round her at a time.
const PETALS := 320

var lands: Array[World] = []
## The first planet, where the story happens.
var home: World
## The planet she is on (or nearest to): the one whose centre is at (0, 0, 0).
var here: World

var player: Player
var rig: CameraRig
var fishing: Fishing
var rocket: Rocket
## Her rover, put away until she calls it (rover.gd).
var rover: Rover
## Her own dirt bike, which she calls in the same way (my_bike.gd).
var my_bike: MyBike
var blaster: Blaster
var hook: Hook
var aiming: Aiming
## Her home from the inside, the same for every planet.
var room: Home
## The sled, while she is riding it on the ring of the ringed planet
## (sled.gd). There "up" is not away from the planet.
var sled: Node3D

## 0 on the ground, 1 out between the planets.
var spaceness := 0.0
var _greeted := false  # she has been welcomed, and may be given what is waiting for her

var _sky: ShaderMaterial
var _sky_dome: MeshInstance3D
var _motes: CPUParticles3D
var _petals: CPUParticles3D
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
## Which way along the ground the low sun lies from her, on a planet with one.
var _sunward := Vector3.RIGHT
var _dust: MultiMeshInstance3D
var _dust_material: ShaderMaterial
var _drift := Vector3.ZERO
var _glitter: MultiMeshInstance3D
var _glitter_material: ShaderMaterial
var _glitter_drift := Vector3.ZERO


func _ready() -> void:
	_build_light_and_sky()
	_build_girl()
	rocket = Rocket.new()
	rocket.name = "Rocket"
	rocket.space = self

	room = Home.new()
	room.name = "Home"
	room.space = self
	add_child(room)
	for entry in LANDS:
		var land: World = entry[0].new()
		land.name = entry[1]
		lands.append(land)
		_add_planet(land)
		land.position = (entry[2] as Vector3).normalized() * float(entry[3])
		if lands.size() > 1:
			land.process_mode = Node.PROCESS_MODE_DISABLED
	home = lands[0]
	here = home
	Planet.under = here.planet
	room.settle()

	add_child(rocket)
	rover = Rover.new()
	rover.name = "Rover"
	rover.space = self
	add_child(rover)
	my_bike = MyBike.new()
	my_bike.name = "MyBike"
	my_bike.space = self
	add_child(my_bike)
	blaster = Blaster.new()
	blaster.name = "Blaster"
	blaster.world = self
	add_child(blaster)
	hook = Hook.new()
	hook.name = "Hook"
	hook.world = self
	player.hook = hook
	add_child(hook)
	aiming = Aiming.new()
	aiming.name = "Aiming"
	aiming.world = self
	player.aiming = aiming
	add_child(aiming)
	var pointer := Pointer.new()
	pointer.space = self
	add_child(pointer)
	_build_motes()
	_build_petals()
	_build_dust()
	_build_glitter()
	_dress_sky()

	var number := clampi(int(Game.extra.get("planet", 1)), 1, lands.size())
	if number > 1:
		_change_planet(lands[number - 1])
		rocket.put_back()
		# A little way off with the rocket at her side, so that the camera behind her has room.
		var aside: Vector3 = -rocket.global_basis.z.normalized()
		player.place((rocket.global_position + aside * 3.9).normalized(), (rocket.global_position + aside * 3.9 + rocket.global_basis.y.cross(aside) * 8.0).normalized())
	elif home.is_new_game():
		rocket.put_back()
		home.show_rocket()
	else:
		rocket.put_back()
		if home.planet.arc(player.global_position.normalized(), rocket.global_position.normalized()) < 3.5:
			player.place(rocket.beside(), home.planet.plaza_dir)  # it stands where she would start
	_say_hello.call_deferred()


func _add_planet(land: World) -> void:
	land.space = self
	land.player = player
	land.rig = rig
	land.fishing = fishing
	add_child(land)
	_spare_far_details.call_deferred(land)  # when everything on it is there


## Small things are not drawn when they are so far away that they would be less
## than a dot on the screen. That saves a lot of work, as all the planets are
## always there.
func _spare_far_details(node: Node) -> void:
	for child in node.get_children():
		_spare_far_details(child)
	var shape := node as MeshInstance3D
	if shape != null and shape.visibility_range_end == 0.0:
		var big := (shape.global_basis * shape.get_aabb().size).length()
		if big < 3.0:
			shape.visibility_range_end = 36.0 + big * 28.0 if Controls.light else 90.0 + big * 45.0
		if big < 0.4 and Controls.light:
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Grass, flowers and the like: all of a planet's in one batch.
	var batch := node as MultiMeshInstance3D
	if batch != null and batch.visibility_range_end == 0.0 and batch.multimesh.mesh.get_aabb().size.length() < 0.6:
		batch.visibility_range_end = 140.0 if Controls.light else 200.0


## A first message that says what to do, once everything is on screen.
func _say_hello() -> void:
	await get_tree().create_timer(1.2).timeout
	Game.toast.emit(here.hello())
	await get_tree().create_timer(7.0).timeout
	_greeted = true


# ------------------------------------------------------------ which planet

## The number of the planet she is on: 1 for the first, and so on.
func planet_number() -> int:
	return lands.find(here) + 1


## Moves everything so that `land` is the planet at (0, 0, 0), and wakes it up.
## The others stand still until she goes there.
func _change_planet(land: World) -> void:
	if land == here:
		return
	here.left()
	var shift := -land.position
	for other in lands:
		other.position += shift
	land.position = Vector3.ZERO
	player.global_position += shift
	rocket.global_position += shift
	rocket.dust.shift(shift)
	rig.global_position += shift
	here.process_mode = Node.PROCESS_MODE_DISABLED
	land.process_mode = Node.PROCESS_MODE_INHERIT
	here = land
	Planet.under = land.planet
	player.planet = land.planet
	fishing.planet = land.planet
	room.settle()
	# Magic copies and darts belong to the planet she has left.
	for node in get_children():
		if node.get_script() == Player.Clone:
			node.queue_free()
	blaster.clear()
	hook.clear()
	aiming.clear()
	rover.put_away()
	my_bike.put_away()
	# Smoke hangs in the air where it was made, so it does not move with its planet.
	for smoke in get_tree().get_nodes_in_group("loose_smoke"):
		smoke.visible = here.is_ancestor_of(smoke)
	_dress_sky()
	# The list in the corner shows what there is to do on this planet.
	Game.changed.emit.call_deferred()


## Called by the rocket as it flies: whichever planet is nearest is the one she is at.
func check_planet() -> void:
	for land in lands:
		if land != here and rocket.global_position.distance_to(land.position) + 4.0 < rocket.global_position.length():
			_change_planet(land)
			return


## What she called with a remote control and is riding now (the rover or her bike), or null.
func vehicle() -> Rover:
	if rover.is_ridden():
		return rover
	return my_bike if my_bike.is_ridden() else null


## Kiki gives her the remote control of her own dirt bike after the first ride
## on the jungle track (and at once to those who rode there before it existed).
func give_bike() -> void:
	if Game.has("bike_remote") or int(Game.extra.get("bike_rides", 0)) <= 0:
		return
	Game.add("bike_remote")
	var at := Game.bar_items().find("bike_remote")
	if at >= 0:
		Game.bar_index = at
		Game.changed.emit()
	Sfx.play("catch")
	Game.toast.emit("Lahja Kikiltä: crossipyörän kaukosäädin! Paina △, niin pyörä tulee luoksesi.")


## The dirt bike she is riding on the track of the jungle planet, or null (dirt_bike.gd).
func bike() -> Node3D:
	return here.bike if "bike" in here and here.bike.is_ridden() else null


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	var at := player.global_position
	var up := Planet.up(at)
	# Her room at home floats far out, but it is not a place to see stars from.
	var height := 0.0 if player.indoors else here.planet.high(at)
	spaceness = smoothstep(SPACE_BEGINS, SPACE_FULL, height)
	var day := smoothstep(-0.3, 0.25, up.dot(here.sun_dir)) * here.most_day
	if here.always >= 0.0:
		day = here.always
	_place_sun(up)
	if sled != null:
		# On the ring: sunshine, and stars all round.
		up = sled.up()
		day = here.most_day
		spaceness = sled.spaceness()
	here.day = day
	var tint := here.dusk_tint.lerp(here.day_tint, (day - 0.5) * 2.0)
	if day < 0.5:
		tint = here.night_tint.lerp(here.dusk_tint, day * 2.0)
	if player.indoors:
		tint = tint.max(ROOM_TINT)
	# Seen from space, the planets have their own plain colours.
	tint = tint.lerp(Vector3.ONE, spaceness)
	RenderingServer.global_shader_parameter_set(&"world_tint", tint)
	player.daylight = day
	player.dark = clampf(tint.x / ROOM_TINT.x, 0.06, 1.0)
	if _greeted and not Game.ui_open and not player.riding and not player.indoors and not rocket.in_flight() and player.is_on_floor():
		give_bike()
	_sky.set_shader_parameter("up_dir", up)
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("space", spaceness)
	var eye := rig.camera.global_position
	_sky_dome.global_position = eye
	_motes.global_transform = Transform3D(rig.global_basis, at + up * 1.6)
	_motes.emitting = not rocket.in_flight()
	_petals.emitting = here.petals and not player.indoors and spaceness < 0.5
	_petals.visible = here.petals and not player.indoors
	if _petals.visible:
		# The wind blows across the sunlight, the same way all the time.
		var wind := _sunward.cross(up).normalized()
		_petals.global_transform = Transform3D(Basis.looking_at(wind, up), at + up * 3.0 - wind * 4.0)
		_petals.gravity = up * -0.16

	_dust.visible = spaceness > 0.02 and rocket.in_flight()
	if _dust.visible:
		_dust.global_position = eye
		# How far she has come is added up from the speed, so the dust does not
		# jump when everything is moved at the halfway point.
		_drift += rocket.velocity * delta
		_drift = Vector3(fposmod(_drift.x, DUST_BOX), fposmod(_drift.y, DUST_BOX), fposmod(_drift.z, DUST_BOX))
		_dust_material.set_shader_parameter("drift", _drift)
		_dust_material.set_shader_parameter("streak", rocket.velocity * 0.02)
		_dust_material.set_shader_parameter("amount", spaceness)
	_glitter.visible = _dust.visible
	if _glitter.visible:
		_glitter.global_position = eye
		_glitter_drift += rocket.velocity * delta
		_glitter_drift = Vector3(fposmod(_glitter_drift.x, GLITTER_BOX), fposmod(_glitter_drift.y, GLITTER_BOX), fposmod(_glitter_drift.z, GLITTER_BOX))
		_glitter_material.set_shader_parameter("drift", _glitter_drift)
		_glitter_material.set_shader_parameter("amount", smoothstep(0.3, 1.0, spaceness))


## The sun stands still, so one side of each planet has day and the other night.
## Only where it is always twilight does it follow her about, low over the edge
## of the world. High up in space it is back in its own place.
func _place_sun(up: Vector3) -> void:
	var toward := World.SUN_DIR.normalized()
	if here.always >= 0.0:
		_sunward -= up * _sunward.dot(up)
		if _sunward.length() < 0.01:
			_sunward = up.cross(Vector3(0.31, 0.2, 0.93))
		_sunward = _sunward.normalized()
		var low := _sunward * cos(here.sun_slope) + up * sin(here.sun_slope)
		toward = low.slerp(toward, spaceness) if low.dot(toward) > -0.99 else low
	if toward.is_equal_approx(_sun.global_basis.z):
		return
	var side := up if absf(up.dot(toward)) < 0.95 else Vector3.RIGHT
	_sun.basis = Basis.looking_at(-toward, side)
	_moon.basis = Basis.looking_at(toward, side)
	_sky.set_shader_parameter("sun_dir", toward)


## Which way the sun is.
func sun_way() -> Vector3:
	return _sun.global_basis.z


# ------------------------------------------------------------ building

func _build_girl() -> void:
	player = Player.new()
	player.name = "Player"
	rig = CameraRig.new()
	rig.name = "CameraRig"
	fishing = Fishing.new()
	fishing.name = "Fishing"
	player.rig = rig
	player.fishing = fishing
	fishing.player = player
	add_child(player)
	add_child(rig)
	add_child(fishing)


func _build_light_and_sky() -> void:
	var sun_dir := World.SUN_DIR.normalized()
	# No ambient light: the two-tone materials decide their own shade colour.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Pal.LEMON
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.basis = Basis.looking_at(-sun_dir, Vector3.RIGHT)
	sun.light_color = Color.WHITE
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	if Controls.light:
		# One shadow picture, close by, instead of a near one and a far one.
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 42.0
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	add_child(sun)
	_sun = sun

	# A gentle moon straight opposite the sun, so the night side still has form.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.basis = Basis.looking_at(sun_dir, Vector3.RIGHT)
	moon.light_color = Color(0.82, 0.84, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = false
	add_child(moon)
	_moon = moon

	_sky = ShaderMaterial.new()
	_sky.shader = SKY_SHADER
	_sky.set_shader_parameter("sun_dir", sun_dir)
	var ball := SphereMesh.new()
	ball.radius = 1500.0
	ball.height = 3000.0
	ball.radial_segments = 32
	ball.rings = 16
	_sky_dome = MeshInstance3D.new()
	_sky_dome.name = "Sky"
	_sky_dome.mesh = ball
	_sky_dome.material_override = _sky
	_sky_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky_dome)


## Gives the sky and the air the colours of the planet she is on.
func _dress_sky() -> void:
	for part in here.sky:
		_sky.set_shader_parameter(part, here.sky[part])
	if _motes != null:
		_motes.material_override = Mat.glow(here.mote_color)


## Slow drifting specks around her: pollen by day, fireflies by night.
func _build_motes() -> void:
	var speck := SphereMesh.new()
	speck.radius = 0.026
	speck.height = 0.052
	speck.radial_segments = 6
	speck.rings = 3

	_motes = CPUParticles3D.new()
	_motes.name = "Motes"
	_motes.mesh = speck
	_motes.amount = 40
	_motes.lifetime = 7.0
	_motes.preprocess = 7.0
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(11.0, 2.0, 11.0)
	_motes.direction = Vector3.UP
	_motes.spread = 180.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.08
	_motes.initial_velocity_max = 0.3
	_motes.scale_amount_min = 0.6
	_motes.scale_amount_max = 1.3
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


## Petals that float by on the wind, for a planet that has them (world.gd `petals`).
func _build_petals() -> void:
	# One petal: a small cupped leaf with a notch at its tip, seen from both sides.
	var edge := [Vector3(0.0, -0.085, 0.0), Vector3(0.055, -0.02, 0.018), Vector3(0.05, 0.06, 0.024), Vector3(0.0, 0.045, 0.0),
			Vector3(-0.05, 0.06, 0.024), Vector3(-0.055, -0.02, 0.018)]
	var corners := PackedVector3Array()
	for k in edge.size():
		corners.append_array([Vector3.ZERO, edge[k], edge[(k + 1) % edge.size()], Vector3.ZERO, edge[(k + 1) % edge.size()], edge[k]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	var petal := ArrayMesh.new()
	petal.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_petals = CPUParticles3D.new()
	_petals.name = "Petals"
	_petals.mesh = petal
	_petals.amount = PETALS
	_petals.lifetime = 9.0
	_petals.preprocess = 9.0
	_petals.local_coords = false
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.emission_box_extents = Vector3(13.0, 3.4, 12.0)
	_petals.direction = Vector3(0.0, -0.1, -1.0)
	_petals.spread = 22.0
	_petals.initial_velocity_min = 0.5
	_petals.initial_velocity_max = 1.5
	# They turn over and over as they fly.
	_petals.particle_flag_align_y = true
	_petals.particle_flag_rotate_y = true
	_petals.angle_max = 360.0
	_petals.angular_velocity_min = -200.0
	_petals.angular_velocity_max = 200.0
	_petals.scale_amount_min = 1.1
	_petals.scale_amount_max = 2.3
	var fade := Curve.new()
	for point in [Vector2(0.0, 0.0), Vector2(0.12, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)]:
		fade.add_point(point)
	_petals.scale_amount_curve = fade
	# From deep pink to nearly white, so that some always stand out against the pink sky.
	var pinks := Gradient.new()
	pinks.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	pinks.colors = PackedColorArray([Color("e8609a"), Color("ff8fbd"), Color("ffc4dc"), Color("fff4f8")])
	_petals.color_initial_ramp = pinks
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	_petals.material_override = skin
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_petals.visible = false
	add_child(_petals)


## Stardust: specks at random places in a box that always surrounds the camera.
## The shader slides them past as the rocket flies (see stardust.gdshader).
func _build_dust() -> void:
	var speck := SphereMesh.new()
	speck.radius = 0.05
	speck.height = 0.1
	speck.radial_segments = 4
	speck.rings = 2
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = speck
	batch.instance_count = DUST_COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in DUST_COUNT:
		batch.set_instance_transform(i, Transform3D.IDENTITY)
		batch.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_dust_material = ShaderMaterial.new()
	_dust_material.shader = DUST_SHADER
	_dust_material.set_shader_parameter("box", DUST_BOX)
	_dust = MultiMeshInstance3D.new()
	_dust.name = "Stardust"
	_dust.multimesh = batch
	_dust.material_override = _dust_material
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.custom_aabb = AABB(Vector3.ONE * -DUST_BOX, Vector3.ONE * DUST_BOX * 2.0)
	_dust.visible = false
	add_child(_dust)


## Magic dust: curling wisps of little coloured stars in a box of their own
## round the camera (see glitter.gdshader).
func _build_glitter() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = MagicDust.star_mesh()
	batch.instance_count = WISPS * (WISP_STARS if not Controls.light else WISP_STARS >> 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var each := batch.instance_count / WISPS
	for w in WISPS:
		var at := Vector3(rng.randf(), rng.randf(), rng.randf())
		var way := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var bend := Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.12
		var paint := Color(MagicDust.COLORS[w % MagicDust.COLORS.size()])
		for k in each:
			var t := float(k) / each
			way = (way + bend).normalized()
			at += way * 0.34 / each
			# Dense along its middle, and loose round it.
			var loose := 0.012 + 0.03 * sin(t * PI)
			var place := at + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * loose
			var i := w * each + k
			batch.set_instance_transform(i, Transform3D.IDENTITY)
			batch.set_instance_custom_data(i, Color(fposmod(place.x, 1.0), fposmod(place.y, 1.0), fposmod(place.z, 1.0), rng.randf()))
			batch.set_instance_color(i, (paint if rng.randf() < 0.65 else Color(MagicDust.COLORS[rng.randi() % MagicDust.COLORS.size()])).srgb_to_linear())
	_glitter_material = ShaderMaterial.new()
	_glitter_material.shader = GLITTER_SHADER
	_glitter_material.set_shader_parameter("box", GLITTER_BOX)
	_glitter = MultiMeshInstance3D.new()
	_glitter.name = "Glitter"
	_glitter.multimesh = batch
	_glitter.material_override = _glitter_material
	_glitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glitter.custom_aabb = AABB(Vector3.ONE * -GLITTER_BOX, Vector3.ONE * GLITTER_BOX * 2.0)
	_glitter.visible = false
	add_child(_glitter)


# ------------------------------------------------------------ open ground

## A place on the ground of the planet she is on, at `dir` or as near to it as
## possible, with nothing solid within `radius` metres, no water, no railway
## and nothing that can be used with □ close by. The rocket lands on such a
## place, and the meteor falls on one (with `for_rocket` false, as it must not
## fall on the rocket). Gives Vector3.ZERO if there is none
## within `furthest` metres.
## In the hedge maze the place is also in sight of `seen_from`, if that is given:
## not in the next passage.
func open_ground(dir: Vector3, radius: float, furthest: float, for_rocket := true, seen_from := Vector3.ZERO) -> Vector3:
	var planet: Planet = here.planet
	var tall := CylinderShape3D.new()
	tall.radius = radius
	tall.height = TALLEST
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = tall
	query.collision_mask = 1 | 4  # (4: the greenhouse on Mars and what she has built)
	query.exclude = [planet.get_rid(), rocket.body_rid()] if for_rocket else [planet.get_rid()]
	var things: Array[Node] = []
	for thing in get_tree().get_nodes_in_group("interactable"):
		if (thing != rocket or not for_rocket) and thing != fishing and thing.can_process():
			things.append(thing)
	var space_state := get_world_3d().direct_space_state
	var east := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var south := dir.cross(east).normalized()
	var hedges := seen_from != Vector3.ZERO and "maze" in here
	var away := 0.0
	while away <= furthest:
		var around := maxi(1, roundi(TAU * away / 2.5))
		for k in around:
			var bearing := k * TAU / around
			var spot := planet.offset_dir(dir, east, south, Vector2(cos(bearing), sin(bearing)) * away)
			if _is_open(spot, radius, query, things, space_state, for_rocket) and (not hedges or _in_sight(seen_from, spot, space_state)):
				return spot
		away += 2.0
	return Vector3.ZERO


## No hedge between two places on the ground.
func _in_sight(from: Vector3, spot: Vector3, space_state: PhysicsDirectSpaceState3D) -> bool:
	var planet: Planet = here.planet
	var up := from.normalized()  # (only asked on the maze planet, which is round)
	var ray := PhysicsRayQueryParameters3D.create(planet.ground_point(up) + up * 0.8, planet.ground_point(spot) + spot * 0.8, 1, [planet.get_rid()])
	return space_state.intersect_ray(ray).is_empty()


func _is_open(spot: Vector3, radius: float, query: PhysicsShapeQueryParameters3D, things: Array[Node],
		space_state: PhysicsDirectSpaceState3D, for_rocket: bool) -> bool:
	var planet: Planet = here.planet
	if planet.bank_distance(spot) < radius or planet.track_distance(spot) < radius + 2.6 \
			or planet.high_distance(spot) < radius + 3.8:
		return false
	if for_rocket and not here.may_land(spot):
		return false
	if "track" in here and here.track.distance(spot) < here.track.SKIRT + radius:
		return false  # the dirt bike track is higher than the ground under it
	var ground := planet.ground_point(spot)
	for thing in things:
		if thing.reach_distance(ground) < radius + 0.8:
			return false
	for place in get_tree().get_nodes_in_group("keep_clear"):
		if place.can_process() and place.global_position.distance_to(ground) < radius + float(place.get_meta("radius")):
			return false
	query.transform = Transform3D(planet.upright_basis(spot, Vector3.UP), ground + planet.up_at(ground) * (0.4 + TALLEST * 0.5))
	return space_state.intersect_shape(query, 1).is_empty()
