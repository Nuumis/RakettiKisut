extends Node3D
## Builds the whole little planet: ground, water, the day town, scenery, sky
## and the girl. Also turns day into dusk into night as she walks round to the
## far side.
##
## Bigger additions live in their own scripts, listed in PARTS below. Each part
## is a Node3D script with a `world` variable; this script creates it, sets
## `world` to itself and adds it as a child, and the part builds itself in
## _ready(). A part can use everything here: `planet`, `player`, `rig`, `day`,
## `sun_dir`, village(), night(), stand(), scatter() and the positions below.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Player := preload("res://scripts/player.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Shop := preload("res://scripts/shop.gd")
const Pond := preload("res://scripts/pond.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Campfire := preload("res://scripts/campfire.gd")
const SKY_SHADER := preload("res://shaders/sky.gdshader")

## Extra parts of the world. A script that does not exist yet is simply skipped.
const PARTS := [
	"res://scripts/night_town.gd",
	"res://scripts/train.gd",
	"res://scripts/wander_cats.gd",
	"res://scripts/park.gd",
	"res://scripts/mushrooms.gd",
	"res://scripts/lily_pads.gd",
	"res://scripts/blaster.gd",
	"res://scripts/meteor.gd",
	"res://scripts/home.gd",
	"res://scripts/quests.gd",
]

## Where things are in the DAY town, in metres from the middle of its plaza:
## x is east (+) or west (-), y is south (+) or north (-). Use village() to
## turn one of these into a place on the planet. She starts a little to one
## side, looking at the goods shop, so that walking straight ahead leads to
## its counter and not into the flower bed in the middle of the plaza.
const SPAWN := Vector2(3.0, 4.5)
const PLAZA_RADIUS := 3.6
const KIOSK_AT := Vector2(-6.0, -4.5)
const GOODS_AT := Vector2(0.0, -7.5)
const CLOTHES_AT := Vector2(6.0, -4.5)
const POND_AT := Vector2(14.5, 5.5)
const ROCKET_AT := Vector2(-13.0, 6.0)
## The river: from its spring in the hills, through the pond, to a small pool.
const RIVER_COURSE := [
	Vector2(34.0, -22.0), Vector2(28.0, -12.0), Vector2(22.0, -3.0), Vector2(14.5, 5.5),
	Vector2(20.0, 14.0), Vector2(22.0, 21.0), Vector2(21.5, 29.0),
]
const SMALL_POOL_AT := Vector2(21.5, 29.0)
## More water, each [where, radius, depth, kind]. The kind decides which fish
## live there (see items.gd). Day-town metres for these...
const DAY_WATERS := [
	[Vector2(38.0, -16.0), 9.0, 2.2, "lake"],
	[Vector2(-36.0, 0.0), 4.0, 1.4, "pond"],
	[Vector2(4.0, -36.0), 4.5, 1.4, "pond"],
]
## ...and night-town metres for these.
const NIGHT_WATERS := [
	[Vector2(15.0, -13.0), 4.5, 1.6, "night"],
]
## A river on the night side, in night-town metres.
const NIGHT_RIVER := [
	Vector2(-38.0, -4.0), Vector2(-30.0, -14.0), Vector2(-22.0, -24.0), Vector2(-16.0, -36.0), Vector2(-14.0, -46.0),
]

## The footbridge crosses the river here, a little upstream of the pond.
const BRIDGE_AT := Vector2(20.8, -1.6)
## Where the meteor crashes (meteor.gd), in night-town metres.
const METEOR_CRASH_AT := Vector2(-14.0, -15.0)
## Her home (home.gd), north-west of the plaza.
const HOME_AT := Vector2(-10.0, -13.0)
## The playground (park.gd), west of the plaza, and how far round it is kept clear.
const PARK_AT := Vector2(-19.0, -2.0)
const PARK_SIZE := 8.5
## A campfire by the pond, for cooking the catch straight away.
const DAY_CAMPFIRE_AT := Vector2(8.3, 8.6)

## Where things are in the NIGHT town, on the far side of the planet, in metres
## from the middle of its plaza. Use night() for these. x is the same world
## direction as in the day town; y is positive toward its railway station.
const NIGHT_PLAZA_RADIUS := 4.2
const NIGHT_KIOSK_AT := Vector2(0.0, -7.5)
const CAMPFIRE_AT := Vector2(0.0, 0.0)
## How far around each plaza is kept free of wild trees.
const DAY_TOWN_SIZE := 26.0
const NIGHT_TOWN_SIZE := 20.0

## Each town's railway station is here in that town's own metres. That puts the
## two stations exactly opposite each other on the planet, and the track is the
## circle that runs through both (east-west past each station).
const STATION_AT := Vector2(0.0, 14.0)

## How everything is coloured by day, at the sunset line, and at night.
const DAY_TINT := Vector3(1.0, 1.0, 1.0)
const DUSK_TINT := Vector3(1.0, 0.84, 0.72)
const NIGHT_TINT := Vector3(0.46, 0.42, 0.6)

## Which way the sun is. It never moves, so one side of the planet is always
## day and the far side is always night.
var sun_dir := Vector3(0.4, 0.67, 0.62).normalized()
## 1 on the sunny side, 0.5 at the sunset line, 0 on the night side (where she is now).
var day := 1.0

var planet: Planet
var player: Player
var rig: CameraRig
var pond: Pond
var fishing: Fishing
var shops := {}

var _sky: ShaderMaterial
var _sky_dome: MeshInstance3D
var _motes: CPUParticles3D
var _trees: Array[Vector3] = []


func _ready() -> void:
	_build_planet()
	_build_light_and_sky()
	_build_village()
	_build_nature()
	_build_player()
	_build_motes()
	_build_parts()
	_say_hello.call_deferred()


## A first message that says what to do, once everything is on screen.
func _say_hello() -> void:
	await get_tree().create_timer(1.2).timeout
	if Game.best_rod() != "":
		Game.toast.emit("Tervetuloa takaisin!")
	else:
		Game.toast.emit("Tervetuloa! Osta onki tavarakaupasta.")


func _process(_delta: float) -> void:
	var up := player.global_position.normalized()
	day = smoothstep(-0.3, 0.25, up.dot(sun_dir))
	var tint := DUSK_TINT.lerp(DAY_TINT, (day - 0.5) * 2.0)
	if day < 0.5:
		tint = NIGHT_TINT.lerp(DUSK_TINT, day * 2.0)
	RenderingServer.global_shader_parameter_set(&"world_tint", tint)
	player.daylight = day
	_sky.set_shader_parameter("up_dir", up)
	_sky.set_shader_parameter("day", day)
	_sky_dome.global_position = rig.camera.global_position
	_motes.global_transform = Transform3D(rig.global_basis, player.global_position + up * 1.6)


# ------------------------------------------------------------ for parts to use

## Turns a day-town position (metres east and south of its plaza) into a place on the planet.
func village(at: Vector2) -> Vector3:
	return planet.plaza_to_dir(at)


## Turns a night-town position (metres from its plaza) into a place on the planet.
func night(at: Vector2) -> Vector3:
	return planet.offset_dir(-planet.plaza_dir, planet.plaza_east, -planet.plaza_south, at)


## Stands something on the ground at `dir`, with its front (-Z) turned toward
## the place `toward`, and adds it to the world.
func stand(node: Node3D, dir: Vector3, toward: Vector3) -> void:
	node.transform = Transform3D(planet.upright_basis(dir, toward), planet.ground_point(dir))
	add_child(node)


## Stands something on the ground at `dir`, turned by `turn` radians and resized.
func scatter(node: Node3D, dir: Vector3, turn: float, size := 1.0) -> void:
	var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
	node.transform = Transform3D(frame, planet.ground_point(dir))
	add_child(node)


## True if a big thing (tree, bush, rock) may stand at `dir`: not in a town,
## not on a path, not in or beside water, not on the track or at a station.
func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza:
		return false
	if planet.arc(dir, -planet.plaza_dir) < NIGHT_TOWN_SIZE:
		return false
	if planet.bank_distance(dir) < 1.2:
		return false
	if planet.track_distance(dir) < 3.4:
		return false
	if planet.arc(dir, village(STATION_AT)) < 8.0 or planet.arc(dir, night(STATION_AT)) < 8.0:
		return false
	if planet.arc(dir, village(PARK_AT)) < PARK_SIZE:
		return false
	if planet.arc(dir, village(HOME_AT)) < 5.5:
		return false
	if planet.arc(dir, night(METEOR_CRASH_AT)) < 5.0:
		return false
	if planet.arc(dir, village(DAY_CAMPFIRE_AT)) < 3.0 or planet.arc(dir, village(BRIDGE_AT)) < 5.0:
		return false
	return planet.path_distance(dir) > from_path


## True if a small plant (flower, grass tuft) may grow at `dir`.
func is_plantable(dir: Vector3, from_path: float) -> bool:
	if planet.bank_distance(dir) < 0.4:
		return false
	if planet.track_distance(dir) < 1.5:
		return false
	return planet.path_distance(dir) > from_path


# ------------------------------------------------------------ building

func _build_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	# Smooth ground under both towns; the night town is exactly opposite the day town.
	planet.flat_spots = [[planet.plaza_dir, DAY_TOWN_SIZE], [-planet.plaza_dir, NIGHT_TOWN_SIZE]]
	planet.pond_dir = planet.plaza_to_dir(POND_AT)
	var pools := [[planet.plaza_to_dir(SMALL_POOL_AT), 3.4, 1.3, "pond"]]
	for water in DAY_WATERS:
		pools.append([planet.plaza_to_dir(water[0]), water[1], water[2], water[3]])
	for water in NIGHT_WATERS:
		pools.append([night(water[0]), water[1], water[2], water[3]])
	planet.extra_pools = pools
	var night_course: Array[Vector3] = []
	for at in NIGHT_RIVER:
		night_course.append(night(at))
	planet.more_rivers = [[night_course, "night"]]
	var course: Array[Vector3] = []
	for at in RIVER_COURSE:
		course.append(planet.plaza_to_dir(at))
	planet.river_course = course
	# The track: the circle through both stations, running east-west past each.
	planet.track_start = planet.plaza_to_dir(STATION_AT)
	planet.track_axis = planet.track_start.cross(planet.plaza_east).normalized()
	add_child(planet)

	# Sandy paths from each plaza to the things around it.
	var hub := Vector2.ZERO
	var day_paths := [
		KIOSK_AT - KIOSK_AT.normalized() * 2.2,
		GOODS_AT - GOODS_AT.normalized() * 2.2,
		CLOTHES_AT - CLOTHES_AT.normalized() * 2.2,
		POND_AT - POND_AT.normalized() * (planet.pond_radius + 0.4),
		ROCKET_AT - ROCKET_AT.normalized() * 2.6,
		STATION_AT - STATION_AT.normalized() * 2.2,
		PARK_AT - PARK_AT.normalized() * 6.0,
		HOME_AT - HOME_AT.normalized() * 3.6,
	]
	var night_paths := [
		NIGHT_KIOSK_AT - NIGHT_KIOSK_AT.normalized() * 2.2,
		STATION_AT - STATION_AT.normalized() * 2.2,
	]
	var pieces := []
	for end in day_paths:
		pieces.append([village(hub), village(end)])
	for end in night_paths:
		pieces.append([night(hub), night(end)])
	planet.set_paths(pieces, [[village(hub), PLAZA_RADIUS], [night(hub), NIGHT_PLAZA_RADIUS]])


func _build_light_and_sky() -> void:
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
	add_child(sun)

	# A gentle moon straight opposite the sun, so the night side still has form.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.basis = Basis.looking_at(sun_dir, Vector3.RIGHT)
	moon.light_color = Color(0.82, 0.84, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = false
	add_child(moon)

	_sky = ShaderMaterial.new()
	_sky.shader = SKY_SHADER
	_sky.set_shader_parameter("sun_dir", sun_dir)
	# A pale, nearly white day sky, so the cream clouds show against it.
	_sky.set_shader_parameter("day_horizon", Color("fdfbee"))
	_sky.set_shader_parameter("day_zenith", Color("faf5de"))
	_sky.set_shader_parameter("cloud_day", Pal.LEMON)
	_sky.set_shader_parameter("cloud_day_under", Pal.CREAM[1])
	_sky.set_shader_parameter("dusk_horizon", Color("f29a62"))
	_sky.set_shader_parameter("dusk_zenith", Color("7c4a5c"))
	_sky.set_shader_parameter("night_horizon", Color("4a2f3d"))
	_sky.set_shader_parameter("night_zenith", Color("21161f"))
	_sky.set_shader_parameter("sun_color", Pal.WHITE[0])
	_sky.set_shader_parameter("star_color", Pal.LEMON)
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

	# Other planets hanging in the sky: one day the rocket will fly to them.
	_sky_planet(Vector3(0.3, 0.17, -0.94), 560.0, 58.0, Pal.RED, true)
	_sky_planet(Vector3(-0.78, 0.3, -0.4), 640.0, 34.0, Pal.LEAF, false)
	_sky_planet(-sun_dir + Vector3(0.12, 0.3, 0.0), 600.0, 44.0, Pal.CREAM, false)


func _sky_planet(toward: Vector3, distance: float, radius: float, colors: Array, ring: bool) -> void:
	var body := Node3D.new()
	body.position = toward.normalized() * distance
	Build.sphere(body, radius, Mat.pair(colors, false), Vector3.ZERO, Vector3.ONE, 24)
	if ring:
		Build.torus(body, radius * 1.45, radius * 1.9, Mat.pair(Pal.CREAM, false), Vector3.ZERO,
				Vector3(24.0, 0.0, 12.0), Vector3(1.0, 0.06, 1.0))
	Build.no_shadows(body)
	add_child(body)


func _build_village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	for entry in [["kiosk", KIOSK_AT], ["goods", GOODS_AT], ["clothes", CLOTHES_AT]]:
		var shop := Shop.new()
		shop.kind = entry[0]
		stand(shop, village(entry[1]), planet.plaza_dir)
		shops[entry[0]] = shop

	pond = Pond.new()
	pond.planet = planet
	add_child(pond)

	stand(Decor.planter(rng), planet.plaza_dir, village(Vector2(0.0, -5.0)))

	# The footbridge lies square across the river. It sits at the height of the
	# smooth ground, not down on the river bed.
	var flow: Vector2 = RIVER_COURSE[3] - RIVER_COURSE[2]
	var across := Vector2(-flow.y, flow.x).normalized()
	var bridge_dir := village(BRIDGE_AT)
	var bridge := Decor.bridge(7.0)
	bridge.transform = Transform3D(planet.upright_basis(bridge_dir, village(BRIDGE_AT + across * 6.0)),
			bridge_dir * Planet.RADIUS)
	add_child(bridge)

	stand(Campfire.new(), village(DAY_CAMPFIRE_AT), pond.dir)

	# Lanterns beside the paths, each turned toward the plaza.
	for at in [Vector2(-3.4, -6.7), Vector2(3.4, -6.7), Vector2(7.4, 5.4), Vector2(-5.2, 5.2)]:
		stand(Decor.lantern(), village(at), planet.plaza_dir)


func _build_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128

	# Trees placed by hand around the day town, so the shops sit in a clearing.
	var by_hand := [
		Vector2(-10.5, -8.5), Vector2(-4.5, -12.0), Vector2(4.5, -12.5), Vector2(10.5, -9.0),
		Vector2(0.0, -14.5), Vector2(-14.5, -3.0), Vector2(13.0, -3.5), Vector2(-8.0, 9.5),
		Vector2(7.0, 10.0), Vector2(-17.0, -9.0), Vector2(17.0, -10.0), Vector2(-7.0, 19.0),
		Vector2(-19.0, 12.5), Vector2(8.0, 19.5), Vector2(-11.0, -15.0), Vector2(9.0, -16.0),
		Vector2(-22.0, 2.0),
	]
	for at in by_hand:
		var dir := village(at)
		if not is_free(dir, 0.0, 1.5):
			continue
		_trees.append(dir)
		var tree := Decor.pine(rng) if rng.randf() < 0.4 else Decor.tree(rng)
		scatter(tree, dir, rng.randf() * TAU)

	# The rest of the planet is wild: more trees, bushes, rocks and mushrooms.
	_sprinkle(46, rng, func() -> Node3D: return Decor.tree(rng), DAY_TOWN_SIZE + 1.0, 4.5, true)
	_sprinkle(46, rng, func() -> Node3D: return Decor.pine(rng), DAY_TOWN_SIZE + 1.0, 4.0, true)
	_sprinkle(60, rng, func() -> Node3D: return Decor.bush(rng), 16.0, 2.0, false)
	_sprinkle(45, rng, func() -> Node3D: return Decor.rock(rng), 14.0, 2.0, false)
	_sprinkle(50, rng, func() -> Node3D: return Decor.mushroom(), 18.0, 1.5, false)

	# Little tufts of grass everywhere, and flowers: thinly all over, thickly near the day town.
	_tufts(_spots(3400, rng, 0.0, 1.2))

	var stem := CylinderMesh.new()
	stem.top_radius = 0.015
	stem.bottom_radius = 0.015
	stem.height = 0.26
	stem.radial_segments = 4
	stem.rings = 1
	var head := SphereMesh.new()
	head.radius = 0.075
	head.height = 0.1
	head.radial_segments = 7
	head.rings = 4
	var petals := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE)]
	for i in 3:
		var spots := _spots(260, rng, 0.0, 1.6)
		spots.append_array(_spots(110, rng, 34.0, 1.6))
		_carpet(stem, Mat.pair(Pal.LEAF), spots, 0.13)
		_carpet(head, petals[i], spots, 0.28)


## Places `count` things made by `make` at random spots, at least `from_day_plaza`
## metres from the day plaza and `spacing` metres from each other.
func _sprinkle(count: int, rng: RandomNumberGenerator, make: Callable, from_day_plaza: float,
		spacing: float, is_tree: bool) -> void:
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_free(dir, from_day_plaza, 2.0):
			continue
		var crowded := false
		for other in placed:
			if planet.arc(dir, other) < spacing:
				crowded = true
				break
		for trunk in _trees:
			if planet.arc(dir, trunk) < 1.6:
				crowded = true
				break
		if crowded:
			continue
		placed.append(dir)
		if is_tree:
			_trees.append(dir)
		scatter(make.call(), dir, rng.randf() * TAU, rng.randf_range(0.85, 1.2))


## Picks random spots for small plants as [direction, size, turn] entries.
## `near_plaza` 0 means anywhere on the planet; otherwise within that many metres of the day plaza.
func _spots(count: int, rng: RandomNumberGenerator, near_plaza: float, from_path: float) -> Array:
	var spots := []
	var tries := 0
	while spots.size() < count and tries < count * 30:
		tries += 1
		var dir: Vector3
		if near_plaza > 0.0:
			var bearing := rng.randf() * TAU
			dir = village(Vector2(cos(bearing), sin(bearing)) * sqrt(rng.randf()) * near_plaza)
		else:
			dir = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_plantable(dir, from_path):
			continue
		spots.append([dir, rng.randf_range(0.8, 1.35), rng.randf() * TAU])
	return spots


## Draws one small shape at every spot in a single batch, lifted `lift` metres off the ground.
func _carpet(mesh: Mesh, mat: Material, spots: Array, lift: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		batch.set_instance_transform(i, Transform3D(frame, planet.ground_point(dir) + dir * lift * size))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## A tuft of grass at every spot: three thin blades leaning apart, all drawn in one batch.
func _tufts(spots: Array) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.034
	blade.height = 0.24
	blade.radial_segments = 4
	blade.rings = 1
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = blade
	batch.instance_count = spots.size() * 3
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		var clump := Transform3D(frame, planet.ground_point(dir))
		for b in 3:
			var lean := Basis.from_euler(Vector3(0.4, b * TAU / 3.0, 0.0))
			batch.set_instance_transform(i * 3 + b, clump * Transform3D(lean, lean * Vector3(0.0, 0.11, 0.0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = Mat.cel(Pal.GRASS[1], Pal.LEAF[1])
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _build_player() -> void:
	player = Player.new()
	player.name = "Player"
	rig = CameraRig.new()
	rig.name = "CameraRig"
	fishing = Fishing.new()
	fishing.name = "Fishing"

	player.planet = planet
	player.rig = rig
	player.fishing = fishing
	fishing.player = player
	fishing.planet = planet

	add_child(player)
	add_child(rig)
	add_child(fishing)
	for shop in shops.values():
		shop.keeper.look_target = player
	if Game.extra.get("just_flew", false):
		# Back from the other planet: she steps out beside the rocket.
		Game.extra.erase("just_flew")
		player.place(village(ROCKET_AT + Vector2(3.0, -2.0)), village(Vector2.ZERO))
	else:
		player.place(village(SPAWN), village(GOODS_AT))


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
	_motes.material_override = Mat.glow(Pal.WHITE[0])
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


## Loads the extra parts listed in PARTS.
func _build_parts() -> void:
	for path in PARTS:
		if not ResourceLoader.exists(path):
			continue
		var part: Node3D = load(path).new()
		part.set("world", self)
		part.name = String(path).get_file().get_basename().to_pascal_case()
		add_child(part)
