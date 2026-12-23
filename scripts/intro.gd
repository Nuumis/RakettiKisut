extends SubViewport
## The moving picture behind the start screen: the child who played last walks on and on round a
## tiny planet at sunset, past houses and trees, and her rocket flies by her
## side with a trail of magic dust.
##
## It has the same sky and the same light as the game, and looks.gd paints it in
## the look she has chosen. title.gd makes this and shows its picture.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const RocketModel := preload("res://scripts/rocket_model.gd")
const MagicDust := preload("res://scripts/magic_dust.gd")
const House := preload("res://scripts/house.gd")
const SKY := preload("res://shaders/sky.gdshader")

## The little planet: its size, and how fast she walks on it, in metres.
const RADIUS := 16.0
const PACE := 1.7
## How long the view takes to settle down at the beginning.
const ARRIVAL := 3.2
## What time of day it is: 0.5 is sunset, 0 is night (sky.gdshader).
const DAY := 0.42
const TINT := Vector3(1.0, 0.88, 0.8)
## Which way the sun is: low, behind the one who looks.
const SUN := Vector3(-0.55, 0.5, 0.67)
## The view shows this much from top to bottom, in degrees, on a screen of
## this shape. A narrower screen shows as much from side to side instead.
const VIEW := 48.0
const SHAPE := 16.0 / 9.0
## Where on the path she is, how big she is on this tiny planet, and how far she
## is turned toward the one who looks, in degrees.
const GIRL_AT := 1.9
const GIRL_SIZE := 1.85
const GIRL_TURNED := 34.0
## Where the middle of the rocket is, how big it is, how far it leans and how
## fast it seems to fly.
const ROCKET_AT := Vector3(7.0, RADIUS + 5.9, -4.0)
const ROCKET_SIZE := 1.2
const ROCKET_LEANS := 57.0
const ROCKET_SPEED := 9.0
## When the save slots come, the rocket is off: how fast it gains speed, and how
## long it can still be seen. The view rises into the sky by this much, in degrees.
const OFF := 26.0
const OFF_TIME := 1.6
const RISES := 20.0
const RISE_TIME := 0.9

## The sunset of the first planet (world.gd), only deeper at the top.
var _colors := {
	"day_horizon": Color("fdfbee"), "day_zenith": Color("faf5de"),
	"dusk_horizon": Color("f29a62"), "dusk_zenith": Color("2b1a5c"),
	"night_horizon": Color("4a2f3d"), "night_zenith": Color("17103a"),
	"cloud_dusk": Color("fac299"), "cloud_night": Color("5c4257"),
	"star_color": Pal.LEMON,
}
var _globe: Node3D
var _girl: Girl
var _camera: Camera3D
var _rocket: Node3D
var _flame: Node3D
var _dust: MagicDust
var _planets: Array[Node3D] = []
var _time := 0.0
## How long ago the save slots came, or below 0 if they have not.
var _since := -1.0


func _ready() -> void:
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.global_shader_parameter_set(&"world_tint", TINT)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _colors["dusk_zenith"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-SUN.normalized())
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	if Controls.light:
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	add_child(sun)
	_camera = Camera3D.new()
	_camera.far = 4000.0
	add_child(_camera)
	size_changed.connect(_fit)
	_fit()

	_build_sky()
	_build_planet()
	_girl = Girl.new()
	_girl.look = Look.of(Game.newest_look().get("look"))
	add_child(_girl)
	_girl.set_outfit(Game.newest_look().get("wearing", {}))
	var up := Vector3.UP.rotated(Vector3.BACK, -GIRL_AT / RADIUS)
	_girl.position = up * (RADIUS + 0.02)
	_girl.basis = Basis(Vector3.BACK, -GIRL_AT / RADIUS) * Basis(Vector3.UP, deg_to_rad(-90.0 - GIRL_TURNED)) * Basis.from_scale(Vector3.ONE * GIRL_SIZE)
	_girl.on_floor = true
	_build_far_planets()
	_build_rocket()
	_process(0.0)


func _fit() -> void:
	var shape := minf(float(size.x) / maxf(size.y, 1.0), SHAPE)
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(VIEW * 0.5)) * SHAPE / shape))


## The save slots come: the rocket flies off and the view rises into the sky,
## where it is quiet behind them. At once, if there was nothing to see before.
func rise(at_once := false) -> void:
	_since = maxf(_since, 0.0)
	if at_once:
		_time = ARRIVAL
		_since = OFF_TIME


## For looks.gd: see what_is_seen() in main.gd.
func what_is_seen() -> Dictionary:
	return {"camera": _camera, "girl": _girl.position + _girl.basis.y * 0.6, "sun": SUN.normalized(),
			"day": DAY, "sky": _colors, "spaceness": 0.0, "indoors": false}


func _process(delta: float) -> void:
	_time += minf(delta, 0.05)
	if _since >= 0.0:
		_since += minf(delta, 0.05)
	_globe.rotation.z = _time * PACE / RADIUS
	_girl.speed = PACE / GIRL_SIZE * 1.5
	# The view settles down, and then sways a little.
	var k := 1.0 - pow(1.0 - clampf(_time / ARRIVAL, 0.0, 1.0), 3.0)
	_camera.position = Vector3(sin(_time * 0.25) * 0.4, RADIUS + lerpf(5.0, 2.6, k), lerpf(14.0, 10.5, k))
	var up := smoothstep(0.0, RISE_TIME, _since) * (RISES + (_camera.fov - VIEW) * 0.5)
	_camera.rotation_degrees = Vector3(lerpf(-6.0, 2.5, k) + up, rad_to_deg(sin(_time * 0.25) * 0.03), 0.0)
	for i in _planets.size():
		_planets[i].rotation.y = _time * (0.1 + 0.04 * i)
	_fly(delta)


## The rocket stays by her side and rocks a little; it is the dust that streams
## past, as if it flew.
func _fly(delta: float) -> void:
	_rocket.visible = _since < OFF_TIME
	if not _rocket.visible:
		_dust.fly(delta, _rocket.global_transform, 0.0)
		return
	var gone := maxf(_since, 0.0)
	var lean := deg_to_rad(-ROCKET_LEANS + sin(_time * 0.7) * 3.0)
	_rocket.basis = Basis(Vector3.BACK, lean) * Basis(Vector3.UP, PI + 0.1 + sin(_time * 0.43) * 0.2) * Basis.from_scale(Vector3.ONE * ROCKET_SIZE)
	var way := _rocket.basis.y.normalized()
	_rocket.position = ROCKET_AT + Vector3(sin(_time * 0.5) * 0.25, sin(_time * 0.9) * 0.22, 0.0) - way * (2.4 * ROCKET_SIZE - OFF * 0.5 * gone * gone)
	_flame.scale.y = 0.75 + 0.1 * sin(_time * 40.0) + minf(gone, 0.5)
	_dust.shift(way * -ROCKET_SPEED * delta)
	_dust.fly(delta, _rocket.global_transform, 0.4 if gone == 0.0 else 1.0)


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


## The sky of the game (see space.gd).
func _build_sky() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SKY
	for part: String in _colors:
		paint.set_shader_parameter(part, _colors[part])
	paint.set_shader_parameter("sun_dir", SUN.normalized())
	paint.set_shader_parameter("day", DAY)
	var ball := SphereMesh.new()
	ball.radius = 1500.0
	ball.height = 3000.0
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.material_override = paint
	dome.position.y = RADIUS
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)


## The red planet with its ring, the water planet and the mushroom planet.
func _build_far_planets() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var red := _far_planet(Vector3(3.5, RADIUS + 20.5, -46.0), 2.7, Mat.cel(Color("dd3a42"), Color("a82335")))
	red.rotation_degrees = Vector3(22.0, 0.0, 16.0)
	Build.torus(red, 3.9, 5.1, Mat.pair(Pal.CREAM), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.12, 1.0))
	var blue := _far_planet(Vector3(35.0, RADIUS + 7.0, -46.0), 3.4, Mat.cel(Color("35b5d6"), Color("2391b8")))
	blue.scale.x = 0.82  # (so near the edge the view stretches things sideways)
	Build.sphere(blue, 1.2, Mat.pair(Pal.GRASS), Vector3(0.6, 1.2, 2.6), Vector3(1.0, 1.0, 0.5), 12)
	Build.sphere(blue, 0.9, Mat.pair(Pal.GRASS), Vector3(-1.4, -0.5, -2.7), Vector3(1.0, 1.0, 0.5), 12)
	var green := _far_planet(Vector3(-35.0, RADIUS + 20.0, -50.0), 2.6, Mat.cel(Color("06d6a0"), Color("0aa787")))
	for i in 26:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		Build.sphere(green, rng.randf_range(0.25, 0.55), Mat.glow([Color("ef476f"), Color("ffd166"), Color("ff8fa8")][i % 3]), dir * 2.65, Vector3.ONE, 7)


func _far_planet(at: Vector3, big: float, mat: Material) -> Node3D:
	var tilt := Node3D.new()
	tilt.position = at
	add_child(tilt)
	var ball := Build.pivot(tilt)
	Build.sphere(ball, big, mat, Vector3.ZERO, Vector3.ONE, 28)
	_planets.append(ball)
	return tilt


func _build_rocket() -> void:
	_rocket = Node3D.new()
	add_child(_rocket)
	var model := Decor.rocket()
	for body in model.find_children("*", "StaticBody3D", true, false):
		body.free()
	_rocket.add_child(model)
	_flame = RocketModel.flames()
	_flame.position.y = 0.07
	_rocket.add_child(_flame)
	Build.no_shadows(_rocket)
	_dust = MagicDust.new()
	add_child(_dust)
