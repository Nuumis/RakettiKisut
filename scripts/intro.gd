extends SubViewport
## The moving picture behind the start screen: the girl and her cat walk on and
## on round a tiny planet, past her house and trees, while the rocket flies by
## under the stars and the other planets. It begins among the stars, and the
## view comes down to the little planet.
##
## It is drawn small and shown with big pixels, just like the game itself.
## title.gd makes this and shows its picture.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Girl := preload("res://scripts/girl.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const House := preload("res://scripts/house.gd")

## The little planet: its size, and how fast she walks on it, in metres.
const RADIUS := 16.0
const PACE := 1.7
## How long the view takes to come down from the stars.
const ARRIVAL := 2.6
## The rocket flies by this often, and takes this long.
const FLYBY_EVERY := 11.0
const FLYBY_TIME := 5.0

var _globe: Node3D
var _girl: Girl
var _cat: WalkingCat
var _camera: Camera3D
var _rocket: Node3D
var _flame: Node3D
var _smoke: CPUParticles3D
var _planets: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	own_world_3d = true
	transparent_bg = true  # title.gd paints the evening sky behind
	msaa_3d = Viewport.MSAA_DISABLED
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.global_shader_parameter_set(&"world_tint", Vector3.ONE)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 48.0
	_camera.far = 400.0
	add_child(_camera)

	_build_planet()
	_build_walkers()
	_build_sky()
	_build_rocket()
	_process(0.0)


## Jumps to the end of the arrival (when she cannot wait).
func hurry() -> void:
	_time = maxf(_time, ARRIVAL)


func _process(delta: float) -> void:
	_time += delta
	_globe.rotation.z = _time * PACE / RADIUS
	# The view comes down from the stars, and then sways a little.
	var k := 1.0 - pow(1.0 - clampf(_time / ARRIVAL, 0.0, 1.0), 3.0)
	var at := Vector3(sin(_time * 0.25) * 0.5, RADIUS + lerpf(9.0, 2.5, k), 10.5)
	_camera.position = at
	_camera.rotation_degrees = Vector3(lerpf(38.0, 4.0, k), rad_to_deg(sin(_time * 0.25) * 0.04), 0.0)
	_girl.speed = PACE * 1.5
	_cat.pace = PACE * 0.8
	for i in _planets.size():
		_planets[i].rotation.y = _time * (0.1 + 0.04 * i)
	_fly_by()


## The rocket comes from the left, climbs over the planets and is gone again.
func _fly_by() -> void:
	var t := fposmod(_time - 1.4, FLYBY_EVERY) / FLYBY_TIME
	var flying := _time > 1.4 and t < 1.0
	_rocket.visible = flying
	_smoke.emitting = flying and t < 0.95
	if not flying:
		return
	var here := _path(t)
	var way := (_path(t + 0.01) - here).normalized()
	_rocket.position = here
	_rocket.basis = Basis(Quaternion(Vector3.UP, way)).rotated(way, _time * 1.2)
	_flame.scale.y = 1.0 + 0.2 * sin(_time * 40.0)


func _path(t: float) -> Vector3:
	return Vector3(lerpf(-19.0, 21.0, t), RADIUS + 2.2 + sin(t * PI * 0.8) * 6.5 + t * 2.0, -12.0 + sin(t * PI) * 5.0)


# ------------------------------------------------------------ building

## A place on the planet: `along` metres ahead of the top, `aside` metres
## toward the camera from where she walks. Up is away from the middle.
func _place(node: Node3D, along: float, aside: float, size := 1.0, turn := 0.0) -> void:
	var dir := Vector3(0.0, 1.0, 0.0).rotated(Vector3.RIGHT, aside / RADIUS).rotated(Vector3.BACK, -along / RADIUS)
	var frame := Basis(Quaternion(Vector3.UP, dir)).rotated(dir, deg_to_rad(turn)).scaled(Vector3.ONE * size)
	node.transform = Transform3D(frame, dir * RADIUS)
	_globe.add_child(node)


func _build_planet() -> void:
	_globe = Node3D.new()
	add_child(_globe)
	Build.sphere(_globe, RADIUS, Mat.pair(Pal.GRASS), Vector3.ZERO, Vector3.ONE, 72)
	# The path she walks on goes all the way round.
	Build.cylinder(_globe, RADIUS + 0.02, RADIUS + 0.02, 1.3, Mat.pair(Pal.SAND), Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 96)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var round_it := TAU * RADIUS
	for k in 2:
		var house := House.new()
		# No way in from here: it is only a picture.
		_place(house, 5.5 + k * round_it * 0.5, -4.6, 0.42, 180.0)
		for part in house.find_children("*", "StaticBody3D", true, false):
			part.queue_free()
	for i in 34:
		var along := 11.5 + i * (round_it - 8.0) / 34.0
		if absf(wrapf(along - 5.5 - round_it * 0.5, -round_it * 0.5, round_it * 0.5)) < 4.2 or along > round_it + 1.5:
			continue
		var tree: Node3D = Decor.pine(rng) if rng.randf() < 0.4 else Decor.tree(rng)
		_place(tree, along, rng.randf_range(-6.5, -2.4), rng.randf_range(0.5, 0.8), rng.randf() * 360.0)
	for i in 40:
		var small: Node3D = Decor.bush(rng) if i % 3 == 0 else (Decor.mushroom() if i % 3 == 1 else Decor.rock(rng))
		_place(small, rng.randf() * round_it, rng.randf_range(1.1, 3.6) if i % 2 == 0 else rng.randf_range(-3.0, -1.2), rng.randf_range(0.4, 0.65), rng.randf() * 360.0)
	for i in 7:
		_place(Decor.lantern(), 9.0 + i * round_it / 7.0, -1.1, 0.55, 180.0)
	var paints := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE), Mat.pair(Pal.YELLOW)]
	for i in 130:
		var flower := Node3D.new()
		Build.cylinder(flower, 0.015, 0.015, 0.2, Mat.pair(Pal.LEAF), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 4)
		Build.sphere(flower, 0.06, paints[i % 4], Vector3(0.0, 0.22, 0.0), Vector3(1.0, 0.7, 1.0), 6)
		_place(flower, rng.randf() * round_it, rng.randf_range(0.8, 4.2) * (1.0 if rng.randf() < 0.65 else -1.0))


func _build_walkers() -> void:
	_girl = Girl.new()
	add_child(_girl)
	_girl.position = Vector3(0.35, RADIUS + 0.02, 0.1)
	_girl.rotation_degrees.y = -90.0
	_girl.on_floor = true
	_cat = WalkingCat.new()
	_cat.position = Vector3(-0.95, RADIUS, 0.3)
	_cat.rotation_degrees.y = -90.0
	_cat.scale = Vector3.ONE * 1.25
	add_child(_cat)


func _build_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var speck := SphereMesh.new()
	speck.radius = 0.16
	speck.height = 0.32
	speck.radial_segments = 4
	speck.rings = 2
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = speck
	batch.instance_count = 420
	for i in batch.instance_count:
		var at := Vector3(rng.randf_range(-95.0, 95.0), rng.randf_range(0.0, 130.0), -90.0 - rng.randf() * 20.0)
		batch.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.5, 1.8)), at))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = batch
	stars.material_override = Mat.glow(Pal.LEMON)
	add_child(stars)

	# The red planet with its ring, the water planet and the mushroom planet.
	var red := _far_planet(Vector3(29.0, RADIUS + 12.0, -42.0), 4.2, Mat.cel(Color("dd3a42"), Color("a82335")))
	red.rotation_degrees = Vector3(22.0, 0.0, 16.0)
	Build.torus(red, 6.0, 7.9, Mat.pair(Pal.CREAM), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.12, 1.0))
	var blue := _far_planet(Vector3(-25.0, RADIUS + 8.0, -46.0), 3.4, Mat.cel(Color("35b5d6"), Color("2391b8")))
	Build.sphere(blue, 1.2, Mat.pair(Pal.GRASS), Vector3(0.6, 1.2, 2.6), Vector3(1.0, 1.0, 0.5), 12)
	Build.sphere(blue, 0.9, Mat.pair(Pal.GRASS), Vector3(-1.4, -0.5, -2.7), Vector3(1.0, 1.0, 0.5), 12)
	var green := _far_planet(Vector3(13.0, RADIUS + 8.5, -50.0), 2.6, Mat.cel(Color("06d6a0"), Color("0aa787")))
	for i in 26:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		Build.sphere(green, rng.randf_range(0.25, 0.55), Mat.glow([Color("ef476f"), Color("ffd166"), Color("ff8fa8")][i % 3]), dir * 2.65, Vector3.ONE, 7)


func _far_planet(at: Vector3, size: float, mat: Material) -> Node3D:
	var tilt := Node3D.new()
	tilt.position = at
	add_child(tilt)
	var ball := Build.pivot(tilt)
	Build.sphere(ball, size, mat, Vector3.ZERO, Vector3.ONE, 28)
	_planets.append(ball)
	return tilt


func _build_rocket() -> void:
	_rocket = Node3D.new()
	add_child(_rocket)
	var model := Decor.rocket()
	for body in model.find_children("*", "StaticBody3D", true, false):
		body.free()
	model.scale = Vector3.ONE * 0.75
	_rocket.add_child(model)
	_flame = Build.pivot(_rocket, Vector3(0.0, 0.1, 0.0))
	Build.cylinder(_flame, 0.32, 0.0, 1.9, Mat.glow(Color("ff9a3c")), Vector3(0.0, -0.95, 0.0), Vector3.ZERO, 10)
	Build.cylinder(_flame, 0.19, 0.0, 1.1, Mat.glow(Color("fff0a8")), Vector3(0.0, -0.55, 0.0), Vector3.ZERO, 10)
	_smoke = CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.4
	puff.height = 0.8
	puff.radial_segments = 7
	puff.rings = 4
	_smoke.mesh = puff
	_smoke.material_override = Mat.pair(Pal.WHITE)
	_smoke.amount = 40
	_smoke.lifetime = 1.6
	_smoke.local_coords = false
	_smoke.gravity = Vector3.ZERO
	_smoke.direction = Vector3.DOWN
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 0.6
	_smoke.initial_velocity_max = 1.4
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.6))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	_smoke.scale_amount_curve = fade
	_smoke.position = Vector3(0.0, -1.9, 0.0)
	_smoke.emitting = false
	_rocket.add_child(_smoke)
	Build.no_shadows(_rocket)
