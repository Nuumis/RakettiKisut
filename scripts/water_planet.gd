extends "res://scripts/world.gd"
## The water planet (Vesiplaneetta): the sea all the way round, and one small
## island. On the island are her house, a lighthouse, palms, a beach and a
## jetty with boats she can take out to sea (boat.gd). Cats are out there in
## boats of their own, fishing (cat_boat.gd). Sea fish bite everywhere.
##
## Positions are in metres from the middle of the island; south (+y) is where
## the jetty is.

const Boat := preload("res://scripts/boat.gd")
const CatBoat := preload("res://scripts/cat_boat.gd")
const Waves := preload("res://scripts/waves.gd")
const Surfboard := preload("res://scripts/surfboard.gd")
const BubbleQuest := preload("res://scripts/bubble_quest.gd")

const ISLAND := 16.0
const LANDING_AT := Vector2(7.0, 1.5)
const LIGHTHOUSE_AT := Vector2(8.5, -8.5)
const FIRE_AT := Vector2(-6.0, 8.0)
const CAPTAIN_AT := Vector2(2.2, 11.5)
const PARASOL_AT := Vector2(8.0, 9.0)
## The jetty runs from the beach out to sea, this far from the island's middle.
const JETTY_FROM := 15.2
const JETTY_TO := 26.0
const JETTY_HALF := 0.95
## Boats cannot come nearer to the island's middle than this.
const SHORE := ISLAND + 2.9

const SEA := [Color("35b5d6"), Color("2391b8")]

## Everything boats must go round: [where, how far from its middle to keep], and
## true as a third thing if it is small, like a buoy. Cat boats move, so they
## are asked where they are (see boat.gd).
var obstacles: Array = []
var boats: Array[Boat] = []
var cat_boats: Array[CatBoat] = []
var waves: Waves
var surfboard: Surfboard

var _gulls: Array[Node3D] = []
var _lamp: Node3D
var _time := 0.0


func _init() -> void:
	title = "Vesiplaneetta"
	no_landing_here = "Täällä on vain merta! Lennetään saarelle."
	house_at = Vector2(-5.5, -5.5)
	house_faces = Vector2(1.5, 6.0)
	sky = {
		"day_horizon": Color("effcfb"), "day_zenith": Color("b4e6f2"),
		"dusk_horizon": Color("ffb88e"), "dusk_zenith": Color("6f7fbd"),
		"night_horizon": Color("2b4a76"), "night_zenith": Color("141f40"),
		"cloud_day": Color("ffffff"), "cloud_day_under": Color("cfeaf0"),
		"cloud_dusk": Color("ffd3b5"), "cloud_night": Color("3b5682"),
		"sun_color": Pal.WHITE[0], "star_color": Pal.LEMON,
		"space_edge": Color("4fa8d8"),
	}
	dusk_tint = Vector3(1.0, 0.88, 0.82)
	night_tint = Vector3(0.45, 0.5, 0.72)


func _ready() -> void:
	_build_sea()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	_build_jetty()
	await rest()
	_build_lighthouse()
	await rest()
	await _build_beach(rng)
	await rest()
	waves = Waves.new()
	waves.name = "Waves"
	waves.world = self
	add_child(waves)
	await rest()
	planet.waves = waves
	_build_boats()
	await rest()
	_build_rocks(rng)
	await rest()
	_build_gulls()
	await rest()
	await _add_life()
	await rest()
	quest = add_part(BubbleQuest.new(), "BubbleQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/water_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Tervetuloa takaisin Vesiplaneetalle!"


## The rocket can only come down on the island.
func nearest_land(dir: Vector3) -> Vector3:
	if planet.bank_distance(dir) > 3.0:
		return dir
	return rocket_home()


func _build_sea() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	# The island is on the sunny side, where it can be seen from home.
	planet.plaza_dir = Vector3(0.36, 0.48, 0.8).normalized()
	planet.plaza_south = (planet.plaza_dir * planet.plaza_dir.y - Vector3.UP).normalized()
	planet.plaza_east = planet.plaza_dir.cross(planet.plaza_south).normalized()
	planet.island_dir = planet.plaza_dir
	planet.island_radius = ISLAND
	planet.pond_radius = 0.0
	planet.flat_spots = [[planet.plaza_dir, ISLAND]]
	add_child(planet)
	var hub := village(Vector2(0.0, 2.0))
	planet.set_paths([
		[hub, village(Vector2(0.0, JETTY_FROM - 1.0))],
		[hub, village(house_at + (house_faces - house_at).normalized() * 5.4)],
		[hub, village(LANDING_AT * 0.6)],
		[hub, village(LIGHTHOUSE_AT * 0.75)],
	], [[village(LANDING_AT), 2.8]])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", SEA[0])
	water.set_shader_parameter("water_shade", SEA[1])
	water.set_shader_parameter("patch_color", Color("62cfe6"))
	water.set_shader_parameter("sparkle_color", Color("f2fdff"))


## A place at sea: `bearing` degrees round the island (0 is east, 90 is south)
## and `away` metres from its middle.
func at_sea(bearing: float, away: float) -> Vector3:
	return village(Vector2.from_angle(deg_to_rad(bearing)) * away)


# ------------------------------------------------------------ the island

func _build_jetty() -> void:
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	var high: float = Planet.RADIUS + 0.14
	var step := 1.2
	var along := JETTY_FROM + step * 0.5
	var number := 0
	while along < JETTY_TO:
		# Piece by piece, so that it follows the round sea.
		var dir := village(Vector2(0.0, along))
		var piece := Node3D.new()
		piece.transform = Transform3D(planet.upright_basis(dir, village(Vector2(0.0, along + 5.0))), dir * high)
		add_child(piece)
		for k in 3:
			Build.box(piece, Vector3(JETTY_HALF * 2.0, 0.09, step / 3.0 - 0.04), wood, Vector3(0.0, -0.045, (k - 1) * step / 3.0))
		for side in [-1.0, 1.0]:
			Build.box(piece, Vector3(0.12, 0.14, step + 0.04), dark, Vector3(0.8 * side, -0.15, 0.0))
		Decor.solid_box(piece, Vector3(JETTY_HALF * 2.0, 0.3, step + 0.02), Vector3(0.0, -0.15, 0.0))
		if number % 3 == 1:
			for side in [-1.0, 1.0]:
				Build.cylinder(piece, 0.09, 0.1, 3.2, dark, Vector3(0.95 * side, -1.2, 0.0), Vector3.ZERO, 8)
				Build.cylinder(piece, 0.12, 0.12, 0.06, Mat.pair(Pal.WHITE), Vector3(0.95 * side, 0.42, 0.0), Vector3.ZERO, 8)
		obstacles.append([dir, JETTY_HALF])
		along += step
		number += 1
	# A sloping plank up from the beach.
	var foot := village(Vector2(0.0, JETTY_FROM - 1.5)) * (Planet.RADIUS - 0.06)
	var top := village(Vector2(0.0, JETTY_FROM + 0.1)) * (high + 0.005)
	var ramp := Node3D.new()
	ramp.transform = Transform3D(Basis.looking_at((top - foot).normalized(), foot.normalized()), (foot + top) * 0.5)
	add_child(ramp)
	var long := foot.distance_to(top)
	Build.box(ramp, Vector3(JETTY_HALF * 2.0 - 0.1, 0.08, long), wood, Vector3(0.0, -0.04, 0.0))
	Decor.solid_box(ramp, Vector3(JETTY_HALF * 2.0, 0.1, long), Vector3(0.0, -0.05, 0.0))
	# A lantern at the end.
	var end := village(Vector2(0.65, JETTY_TO - 0.9))
	var lantern := Decor.lantern()
	lantern.transform = Transform3D(planet.upright_basis(end, planet.plaza_dir).scaled(Vector3.ONE * 0.8), end * high)
	add_child(lantern)

	var sign := Node3D.new()
	stand(sign, village(Vector2(-1.9, JETTY_FROM - 1.8)), village(Vector2(-1.2, 0.0)))
	Build.box(sign, Vector3(0.12, 1.7, 0.12), wood, Vector3(0.0, 0.7, 0.0))
	Build.box(sign, Vector3(1.9, 0.7, 0.1), dark, Vector3(0.0, 1.5, 0.0))
	Build.box(sign, Vector3(1.78, 0.58, 0.13), Mat.pair(Pal.CREAM), Vector3(0.0, 1.5, 0.0))
	var words := Label3D.new()
	words.text = "VENEET"
	words.font_size = 80
	words.pixel_size = 0.005
	words.modulate = Pal.COFFEE
	words.outline_size = 0
	words.double_sided = false
	words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	words.position = Vector3(0.0, 1.5, -0.08)
	words.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	sign.add_child(words)
	Decor.solid_cylinder(sign, 0.2, 2.0)


func _build_lighthouse() -> void:
	var t := Node3D.new()
	stand(t, village(LIGHTHOUSE_AT), planet.plaza_dir)
	var red := Mat.pair(Pal.RED)
	var white := Mat.pair(Pal.WHITE)
	var dark := Mat.pair(Pal.DARK)
	Build.cylinder(t, 1.7, 1.9, 1.0, Mat.pair(Pal.ROCK), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 18)
	for k in 6:
		var low := 1.45 - k * 0.11
		Build.cylinder(t, low - 0.11, low, 1.25, red if k % 2 == 0 else white, Vector3(0.0, 1.2 + k * 1.25, 0.0), Vector3.ZERO, 18)
	Build.cylinder(t, 1.15, 1.15, 0.16, dark, Vector3(0.0, 8.15, 0.0), Vector3.ZERO, 18)
	Build.torus(t, 1.05, 1.13, dark, Vector3(0.0, 8.65, 0.0))
	for k in 10:
		var a := k * TAU / 10.0
		Build.cylinder(t, 0.025, 0.025, 0.5, dark, Vector3(cos(a) * 1.09, 8.4, sin(a) * 1.09), Vector3.ZERO, 4)
	Build.cylinder(t, 0.6, 0.6, 1.1, Mat.glow(Color("fff0a8")), Vector3(0.0, 8.75, 0.0), Vector3.ZERO, 14)
	Build.cylinder(t, 0.0, 0.95, 0.9, red, Vector3(0.0, 9.75, 0.0), Vector3.ZERO, 16)
	Build.sphere(t, 0.13, Mat.glow(Pal.GOLD), Vector3(0.0, 10.25, 0.0), Vector3.ONE, 8)
	Build.box(t, Vector3(0.8, 1.5, 0.2), Mat.pair(Pal.LEAF), Vector3(0.0, 1.15, -1.42))
	for y in [3.6, 6.0]:
		Build.box(t, Vector3(0.42, 0.6, 0.2), Mat.glow(Color("ffe9a0")), Vector3(0.0, y, -1.15 + (y - 3.6) * 0.08))
	_lamp = Build.pivot(t, Vector3(0.0, 8.75, 0.0))
	for side in [-1.0, 1.0]:
		Build.box(_lamp, Vector3(0.9, 0.5, 0.1), Mat.glow(Color("fffbe2")), Vector3(0.0, 0.0, 0.6 * side))
	Decor.solid_cylinder(t, 1.85, 9.0)


func _build_beach(rng: RandomNumberGenerator) -> void:
	stand(Campfire.new(), village(FIRE_AT), planet.plaza_dir)
	add_cat("Kippari", village(CAPTAIN_AT), {"fur": Pal.DENIM, "belly": Pal.WHITE, "socks": Pal.WHITE},
			["Ahoi! Minä olen Kippari.", "Veneet ovat laiturissa. Ota niistä mikä tahansa!",
			"Merellä voi kalastaa suoraan veneestä.", "Siellä on muitakin kissoja kalassa. Käy moikkaamassa!",
			"Ja hylje Nelli tuolla rannalla etsii surffaajaa."])
	for at in [Vector2(-2.0, 4.5), Vector2(2.4, 8.2), Vector2(4.0, -3.5)]:
		stand(Decor.lantern(), village(at), planet.plaza_dir)

	# A parasol, a towel and a beach ball.
	var shade := Node3D.new()
	stand(shade, village(PARASOL_AT), village(PARASOL_AT * 1.5))
	var pole := Build.pivot(shade, Vector3.ZERO, Vector3(8.0, 0.0, 6.0))
	Build.cylinder(pole, 0.04, 0.04, 2.3, Mat.pair(Pal.WOOD), Vector3(0.0, 1.05, 0.0), Vector3.ZERO, 6)
	# Rings that get smaller toward the top, red and white in turn.
	for k in 4:
		var wide := 1.35 - k * 0.32
		Build.cylinder(pole, wide - 0.32, wide, 0.17, Mat.pair(Pal.RED) if k % 2 == 0 else Mat.pair(Pal.WHITE),
				Vector3(0.0, 2.0 + k * 0.17, 0.0), Vector3.ZERO, 10)
	for k in 5:
		Build.box(shade, Vector3(0.2, 0.03, 1.9), Mat.pair(Pal.DENIM) if k % 2 == 0 else Mat.pair(Pal.CREAM), Vector3(0.7 + k * 0.2, 0.03, 0.0))
	Build.sphere(shade, 0.3, Mat.pair(Pal.YELLOW), Vector3(-1.1, 0.28, 0.5), Vector3.ONE, 14)
	Build.torus(shade, 0.25, 0.315, Mat.pair(Pal.RED), Vector3(-1.1, 0.28, 0.5), Vector3(40.0, 0.0, 30.0))

	# Palms, mostly along the beach.
	for at in [Vector2(12.6, 4.2), Vector2(13.2, -2.8), Vector2(5.4, 12.2), Vector2(-4.2, 12.8), Vector2(-10.8, 7.8),
			Vector2(-13.0, 2.6), Vector2(1.5, -13.2), Vector2(3.6, -11.6), Vector2(11.4, -0.8)]:
		_trees.append(village(at))
		scatter(_palm(rng), village(at), rng.randf() * TAU, rng.randf_range(0.85, 1.15))
	# Shells and starfish on the sand, some bushes, flowers and grass inland.
	for k in 26:
		var dir := at_sea(rng.randf() * 360.0, rng.randf_range(13.8, 16.4))
		if planet.arc(dir, village(Vector2(0.0, 15.0))) < 2.0:
			continue
		scatter(_shell(rng), dir, rng.randf() * TAU)
	for at in [Vector2(2.6, -8.2), Vector2(12.0, -6.4), Vector2(-9.8, 4.2), Vector2(3.6, 5.2), Vector2(-3.0, 7.0)]:
		scatter(Decor.bush(rng), village(at), rng.randf() * TAU, 0.8)
	var tuft_spots := _island_spots(300, rng)
	await rest()
	_tufts(tuft_spots)
	await rest()
	var head := SphereMesh.new()
	head.radius = 0.075
	head.height = 0.1
	head.radial_segments = 7
	head.rings = 4
	for paint in [Pal.RED, Pal.WHITE, Pal.YELLOW]:
		_carpet(head, Mat.pair(paint), _island_spots(36, rng), 0.2)
		await rest()


## Random spots for small plants on the island, off the paths and the house.
func _island_spots(tries: int, rng: RandomNumberGenerator) -> Array:
	var spots := []
	for i in tries:
		var dir := village(Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 12.5)
		if planet.path_distance(dir) > 1.0 and planet.arc(dir, village(house_at)) > 5.4 and planet.arc(dir, village(LIGHTHOUSE_AT)) > 2.0:
			spots.append([dir, rng.randf_range(0.8, 1.3), rng.randf() * TAU])
	return spots


func _palm(rng: RandomNumberGenerator) -> Node3D:
	var p := Node3D.new()
	var trunk := Mat.pair(Pal.WOOD)
	var ring := Mat.pair(Pal.DARK)
	var lean := rng.randf_range(5.0, 9.0)
	# A trunk that bends more and more, in short pieces.
	var joint := Build.pivot(p, Vector3(0.0, -0.1, 0.0))
	for k in 6:
		Build.cylinder(joint, 0.15 - k * 0.012, 0.18 - k * 0.012, 0.62, trunk, Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 8)
		Build.cylinder(joint, 0.17 - k * 0.012, 0.17 - k * 0.012, 0.05, ring, Vector3(0.0, 0.58, 0.0), Vector3.ZERO, 8)
		joint = Build.pivot(joint, Vector3(0.0, 0.58, 0.0), Vector3(0.0, 0.0, -lean))
	var crown := Build.pivot(joint, Vector3.ZERO, Vector3(0.0, 0.0, lean * 4.0))
	for k in 7:
		var leaf := Build.pivot(crown, Vector3(0.0, 0.1, 0.0), Vector3(0.0, k * 360.0 / 7.0 + rng.randf_range(-9.0, 9.0), 0.0))
		var green := Mat.pair(Pal.LEAF) if k % 2 == 0 else Mat.pair(Pal.GRASS)
		# Each leaf is three pieces, drooping at the end.
		var first := Build.pivot(leaf, Vector3.ZERO, Vector3(18.0, 0.0, 0.0))
		Build.box(first, Vector3(0.32, 0.05, 0.72), green, Vector3(0.0, 0.0, -0.36))
		var second := Build.pivot(first, Vector3(0.0, 0.0, -0.7), Vector3(-32.0, 0.0, 0.0))
		Build.box(second, Vector3(0.42, 0.05, 0.72), green, Vector3(0.0, 0.0, -0.36))
		var third := Build.pivot(second, Vector3(0.0, 0.0, -0.7), Vector3(-34.0, 0.0, 0.0))
		Build.cylinder(third, 0.0, 0.21, 0.8, green, Vector3(0.0, 0.0, -0.4), Vector3(-90.0, 0.0, 0.0), 4).scale = Vector3(1.0, 1.0, 0.16)
	for k in 3:
		Build.sphere(crown, 0.13, ring, Vector3(cos(k * 2.1) * 0.17, -0.03, sin(k * 2.1) * 0.17), Vector3.ONE, 8)
	Decor.solid_cylinder(p, 0.22, 2.6)
	Build.melt(p)
	# The pieces are small but the palm is not. Without this the whole palm would
	# pop up while it is already big enough to see (see _spare_far_details in space.gd).
	for piece in p.find_children("*", "MeshInstance3D", true, false):
		piece.visibility_range_end = 260.0
	return p


func _shell(rng: RandomNumberGenerator) -> Node3D:
	var s := Node3D.new()
	if rng.randf() < 0.45:
		for k in 5:
			var arm := Build.pivot(s, Vector3(0.0, 0.03, 0.0), Vector3(0.0, k * 72.0, 0.0))
			Build.cylinder(arm, 0.0, 0.06, 0.2, Mat.pair(Pal.ROSE), Vector3(0.0, 0.0, -0.1), Vector3(-90.0, 0.0, 0.0), 5)
	else:
		Build.sphere(s, 0.1, Mat.pair([Pal.WHITE, Pal.PINK, Pal.YELLOW][rng.randi() % 3]), Vector3(0.0, 0.03, 0.0), Vector3(1.0, 0.55, 0.85), 8)
	Build.no_shadows(s)
	return s


# ------------------------------------------------------------ the sea

func _build_boats() -> void:
	# Her boats, tied up along the jetty.
	var looks := ["rowboat", "sailboat", "catboat"]
	var places := [Vector2(2.7, 20.6), Vector2(-2.7, 22.4), Vector2(2.7, 25.0)]
	for i in looks.size():
		var boat := Boat.new()
		boat.name = "Boat%d" % (i + 1)
		boat.world = self
		boat.look = looks[i]
		boat.mooring = village(places[i])
		boat.mooring_toward = village(places[i] + Vector2(0.0, 8.0))
		add_child(boat)
		boats.append(boat)

	surfboard = Surfboard.new()
	surfboard.name = "Surfboard"
	surfboard.world = self
	surfboard.mooring = at_sea(124.0, SHORE + 0.7)
	surfboard.mooring_toward = at_sea(150.0, SHORE + 6.0)
	add_child(surfboard)

	# The cats' boats, as [bearing, distance, sails round the island]. Most lie and fish.
	var crews := [
		[40.0, 27.0, false], [140.0, 29.0, false], [205.0, 31.0, false], [315.0, 28.0, false],
		[80.0, 41.0, true], [260.0, 48.0, true], [95.0, 66.0, false], [280.0, 78.0, false],
	]
	for i in crews.size():
		var boat := CatBoat.new()
		boat.name = "CatBoat%d" % (i + 1)
		boat.world = self
		boat.number = i
		boat.anchor = at_sea(crews[i][0], crews[i][1])
		boat.bearing = deg_to_rad(crews[i][0])
		boat.away = crews[i][1]
		boat.sails = crews[i][2]
		add_child(boat)
		cat_boats.append(boat)

	# Buoys, so that the sea is not empty further out.
	for spot in [[10.0, 24.0], [170.0, 24.5], [70.0, 35.0], [112.0, 35.0], [0.0, 56.0], [120.0, 56.0], [235.0, 57.0], [45.0, 70.0],
			[190.0, 74.0], [320.0, 62.0], [150.0, 92.0], [20.0, 95.0], [265.0, 100.0]]:
		var dir := at_sea(spot[0], spot[1])
		var buoy := Buoy.new()
		buoy.planet = planet
		buoy.transform = Transform3D(planet.upright_basis(dir, planet.plaza_dir), dir * Planet.WATER_LEVEL)
		add_child(buoy)
		obstacles.append([dir, 0.5, true])


## Rocks far out at sea, some with a palm or a flag on top, and an old wreck.
func _build_rocks(rng: RandomNumberGenerator) -> void:
	var stone := Mat.pair(Pal.ROCK)
	var number := 0
	for spot in [[25.0, 46.0], [155.0, 50.0], [215.0, 68.0], [340.0, 45.0], [300.0, 92.0], [60.0, 96.0], [128.0, 80.0]]:
		var dir := at_sea(spot[0], spot[1])
		var rock := Node3D.new()
		rock.transform = Transform3D(planet.upright_basis(dir, planet.plaza_dir), dir * Planet.WATER_LEVEL)
		add_child(rock)
		for k in 4:
			var a := k * 1.7 + number
			Build.sphere(rock, rng.randf_range(0.9, 1.5), stone, Vector3(cos(a) * 1.0, -0.15, sin(a) * 1.0), Vector3(1.1, rng.randf_range(0.5, 0.9), 1.0), 8)
		Build.sphere(rock, 1.7, Mat.pair(Pal.SAND), Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.55, 1.0), 12)
		Build.cylinder(rock, 2.6, 2.75, 0.03, Mat.glow(Color("dff8fb")), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 20)
		if number % 2 == 0:
			var palm := _palm(rng)
			palm.position = Vector3(0.0, 0.7, 0.0)
			palm.rotation.y = rng.randf() * TAU
			rock.add_child(palm)
		else:
			Build.cylinder(rock, 0.04, 0.05, 2.0, Mat.pair(Pal.WOOD), Vector3(0.0, 1.7, 0.0), Vector3.ZERO, 6)
			Build.box(rock, Vector3(0.75, 0.42, 0.03), Mat.pair([Pal.RED, Pal.YELLOW, Pal.ROSE][number % 3]), Vector3(0.4, 2.45, 0.0))
			Build.sphere(rock, 0.08, Mat.pair(Pal.WHITE), Vector3(0.0, 2.75, 0.0), Vector3.ONE, 7)
		Decor.solid_cylinder(rock, 1.9, 1.0)
		obstacles.append([dir, 2.7, true])
		number += 1
	# The wreck: an old ship on its side, half under water.
	var place := at_sea(248.0, 39.0)
	var wreck := Node3D.new()
	wreck.transform = Transform3D(planet.upright_basis(place, at_sea(280.0, 39.0)), place * Planet.WATER_LEVEL)
	add_child(wreck)
	var ship := Build.pivot(wreck, Vector3(0.0, -0.5, 0.0), Vector3(9.0, 0.0, 24.0))
	Boat.hull(ship, Pal.WOOD, 2.6)
	Build.cylinder(ship, 0.1, 0.14, 6.0, Mat.pair(Pal.DARK), Vector3(0.0, 3.2, -0.9), Vector3.ZERO, 8)
	Build.box(ship, Vector3(2.6, 0.14, 0.14), Mat.pair(Pal.DARK), Vector3(0.0, 4.6, -0.9))
	for k in 3:
		# What is left of its sail.
		Build.box(ship, Vector3(0.6, 1.9 - k * 0.5, 0.04), Mat.pair(Pal.CREAM), Vector3(-0.8 + k * 0.72, 3.65 + k * 0.25, -0.9), Vector3(0.0, 0.0, 3.0 * k))
	Decor.solid_box(wreck, Vector3(3.4, 2.4, 7.0), Vector3(0.0, 0.2, 0.0))
	for along: float in [-2.6, 0.0, 2.6]:
		obstacles.append([(wreck.transform * Vector3(0.0, 0.0, along)).normalized(), 2.3, true])


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("dolphin", 3, [0], planet.island_dir, 34.0)
	life.add_herd("dolphin", 3, [0], planet.island_dir, 52.0)
	life.add_herd("seal", 2, [0], village(Vector2(-11.8, 9.6)), 1.6)
	life.add_herd("turtle", 2, [0], village(Vector2(9.0, 12.0)), 2.0)
	life.add_herd("turtle", 2, [0], village(Vector2(-14.0, -2.0)), 2.0)
	life.add_herd("crab", 3, [0, 1], village(Vector2(13.6, 6.6)), 2.0)
	life.add_herd("crab", 3, [1, 0], village(Vector2(-9.0, -11.5)), 2.5)
	life.add_herd("bird", 3, [1, 0], village(Vector2(3.0, -5.0)), 3.0)
	life.add_herd("butterfly", 5, [0, 1, 2], village(Vector2(0.0, 4.0)), 5.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "water")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()
	var hidden := Secrets.new()
	hidden.number = 4
	hidden.hide_thing("shell", village(Vector2(-13.8, -6.4)))
	hidden.hide_thing("sand_castle", village(Vector2(14.6, 0.8)))
	hidden.hide_thing("bottle", village(Vector2(-2.6, -15.2)))
	hidden.hide_thing("parrot", village(Vector2(12.6, -5.4)))
	hidden.hide_thing("anchor", village(Vector2(4.4, 14.4)))
	secrets = add_part(hidden, "Secrets")
	await rest()


func may_walk(dir: Vector3) -> bool:
	for place in [[LIGHTHOUSE_AT, 2.7], [FIRE_AT, 1.6], [PARASOL_AT, 2.0], [CAPTAIN_AT, 1.0], [BubbleQuest.NELLI_AT, 1.4], [Vector2(0.0, 15.0), 1.6]]:
		if planet.arc(dir, village(place[0])) < place[1]:
			return false
	return super(dir)


func _build_gulls() -> void:
	for i in 6:
		var gull := Node3D.new()
		add_child(gull)
		Build.sphere(gull, 0.16, Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3(0.8, 0.75, 1.9), 8)
		Build.sphere(gull, 0.11, Mat.pair(Pal.WHITE), Vector3(0.0, 0.07, -0.3), Vector3.ONE, 8)
		Build.cylinder(gull, 0.0, 0.04, 0.13, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.05, -0.43), Vector3(-90.0, 0.0, 0.0), 5)
		for side in [-1.0, 1.0]:
			var wing := Build.pivot(gull, Vector3(0.08 * side, 0.05, 0.0))
			wing.name = "Left" if side < 0.0 else "Right"
			Build.box(wing, Vector3(0.5, 0.03, 0.24), Mat.pair(Pal.WHITE), Vector3(0.25 * side, 0.0, 0.0))
			Build.box(wing, Vector3(0.36, 0.03, 0.17), Mat.pair(Pal.GREY), Vector3(0.66 * side, 0.0, 0.04), Vector3(0.0, -14.0 * side, 0.0))
		Build.no_shadows(gull)
		_gulls.append(gull)


func _process(delta: float) -> void:
	_time += delta
	_lamp.rotation.y = _time * 0.9
	for i in _gulls.size():
		# Round and round over the island, now and then gliding.
		var turn := _time * (0.22 + 0.03 * (i % 3)) + i * 1.9
		var wide := 13.0 + 4.0 * (i % 3)
		var here := village(Vector2.from_angle(turn) * wide)
		var ahead := village(Vector2.from_angle(turn + 0.1) * wide)
		var high := 9.0 + i * 0.7 + sin(_time * 0.5 + i) * 0.8
		_gulls[i].transform = Transform3D(planet.upright_basis(here, ahead), here * (Planet.RADIUS + high))
		var flap := sin(_time * 7.0 + i * 2.0) * 0.45 * smoothstep(-0.2, 0.4, sin(_time * 0.6 + i))
		_gulls[i].get_node("Left").rotation.z = -flap - 0.1
		_gulls[i].get_node("Right").rotation.z = flap + 0.1


## A red and white buoy that bobs on the sea.
class Buoy extends Node3D:
	var planet
	var _body: Node3D
	var _time := randf() * 10.0

	func _ready() -> void:
		_body = Build.pivot(self)
		Build.cylinder(_body, 0.3, 0.5, 0.5, Mat.pair(Pal.RED), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 12)
		Build.cylinder(_body, 0.16, 0.3, 0.45, Mat.pair(Pal.WHITE), Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 12)
		Build.cylinder(_body, 0.1, 0.16, 0.4, Mat.pair(Pal.RED), Vector3(0.0, 0.95, 0.0), Vector3.ZERO, 12)
		Build.sphere(_body, 0.13, Mat.glow(Pal.GOLD), Vector3(0.0, 1.22, 0.0), Vector3.ONE, 8)
		Build.no_shadows(_body)

	func _process(delta: float) -> void:
		_time += delta
		_body.position.y = sin(_time * 1.4) * 0.06 + planet.swell(position.normalized())
		_body.rotation = Vector3(sin(_time * 1.1) * 0.12, 0.0, sin(_time * 0.9 + 1.0) * 0.12)
