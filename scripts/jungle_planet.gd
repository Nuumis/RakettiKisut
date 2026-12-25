extends "res://scripts/world.gd"
## Viidakkoplaneetta, the jungle planet, half as big again as the others. A dirt
## bike track (bike_track.gd) goes right round its middle without an end, and
## monkeys race there. On one side of the track is the monkeys' village, with
## huts on stilts, a kiosk, a lagoon with a waterfall and an old temple with
## stairs. On the other side it is wild, and partly night, where plants glow.
##
## It is made with the same tools as the home planet (world.gd); only what is
## different is written here. The plants are in jungle_plants.gd, and the story
## in jungle_quest.gd.

const Critter := preload("res://scripts/critter.gd")
const Monkey := preload("res://scripts/monkey.gd")
const BikeTrack := preload("res://scripts/bike_track.gd")
const DirtBike := preload("res://scripts/dirt_bike.gd")
const JungleQuest := preload("res://scripts/jungle_quest.gd")
const Plants := preload("res://scripts/jungle_plants.gd")

const SIZE := 60.0

## The colours of what the monkeys have built, each as [lit, shade].
const STRAW := [Color("ecc978"), Color("bd9650")]
const STONE := [Color("cbc6a4"), Color("979377")]
const MOSS := [Color("8fb765"), Color("5f8a4c")]

## Where things are, in metres east and south of the middle of the village. The
## start of the track is 27 metres south of it.
const LANDING_AT := Vector2(-12.0, 6.5)
const STALL_AT := Vector2(8.8, 3.2)
## The monkeys' huts: [where, how big, colour of the door].
const HUTS := [[Vector2(3.4, -14.0), 1.0, Pal.RED], [Vector2(-4.4, -13.5), 0.9, Pal.YELLOW], [Vector2(16.5, -2.6), 1.05, Pal.DENIM], [Vector2(17.0, 8.0), 0.9, Pal.PLUM]]
const TEMPLE_AT := Vector2(36.0, -26.0)
const LAGOON_AT := Vector2(-24.0, -20.0)
const LAGOON := 8.5
const FALLS_AT := Vector2(-32.2, -18.6)
const RIVER := [Vector2(-24.0, -20.0), Vector2(-20.0, -33.0), Vector2(-27.0, -44.0), Vector2(-15.0, -54.0)]
const POOL_AT := Vector2(-15.0, -54.0)
## In metres from the place right opposite the village, where it is night.
const NIGHT_POOL_AT := Vector2(8.0, -12.0)
const LOGS_AT := Vector2(-6.2, 17.2)
const KIKI_AT := Vector2(3.4, 15.2)

## The temple: how many terraces, how high each is, how wide the top is and how
## much wider each one below it. The stairs go down in front.
const TERRACES := 4
const TERRACE_HIGH := 1.6
const TOP_HALF := 2.9
const TERRACE_WIDER := 1.8
const STAIR_SLOPE := deg_to_rad(34.0)
const TEMPLE_HIGH := TERRACES * TERRACE_HIGH
## The planet is round, so the temple goes this far down into the ground.
const TEMPLE_DEEP := 2.2

const GIANTS := 80
const PALMS := 92
const BANANA_PLANTS := 70
const BAMBOOS := 50
const FERNS := 250
const BUSHES := 125
const ROCKS := 46
const TUFTS := 3000

var track: BikeTrack
var bike: DirtBike
## The temple: a frame standing on its top, in the doorway of the little house there.
var temple_top := Transform3D.IDENTITY
## The place on the ground right before the stairs.
var temple_foot := Vector3.UP

var _rest: Array = []  # open places: [where, how far round it is kept clear]
var _hidden_at: Array[Vector3] = []
var _by_track := 11.6  # how far from the middle of the track things have to be


func _init() -> void:
	title = "Viidakkoplaneetta"
	title_found = "Viidakkoplaneetan"
	house_at = Vector2(-12.5, -9.0)
	# Warm, misty air: pale green by day, pink in the evening, deep teal by night.
	sky = {
		"day_horizon": Color("f2fae0"), "day_zenith": Color("bfe9d3"),
		"dusk_horizon": Color("ffb38f"), "dusk_zenith": Color("7a5a86"),
		"night_horizon": Color("1f5560"), "night_zenith": Color("122436"),
		"cloud_day": Color("ffffff"), "cloud_day_under": Color("d8f0dc"),
		"cloud_dusk": Color("ffcfb0"), "cloud_night": Color("2c5a66"),
		"sun_color": Color("fffbe0"), "star_color": Color("eafff4"),
		"space_edge": Color("5fc48f"),
	}
	dusk_tint = Vector3(1.0, 0.84, 0.78)
	night_tint = Vector3(0.4, 0.52, 0.6)
	mote_color = Color("f4ffb8")
	no_landing_here = "Etsitään aukio puiden välistä…"


func _ready() -> void:
	track = BikeTrack.new()
	track.name = "BikeTrack"
	track.world = self
	track.prepare(SIZE)
	_build_jungle()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	add_child(track)
	await track.build()
	await rest()
	bike = DirtBike.new()
	bike.name = "DirtBike"
	bike.world = self
	bike.track = track
	track.bike = bike
	add_child(bike)
	await rest()
	_build_huts()
	await rest()
	_build_temple(rng)
	await rest()
	_build_falls(rng)
	await rest()
	_hidden_at = [village(Vector2(-9.5, -19.5)), track.place(track.length * 0.5, 15.5), village(Vector2(-10.0, -44.0)), night(Vector2(-4.0, -6.0))]
	await _build_plants(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(JungleQuest.new(), "JungleQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/jungle_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Uu-uu-aa! Tervetuloa takaisin viidakkoon!"


func _build_jungle() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.ground_radius = SIZE  # (first, as village() and night() measure with it)
	planet.hill_seed = 23
	planet.hill_height = 4.2
	planet.flat_spots = [[planet.plaza_dir, 19.0], [village(house_at), House.SIZE + 1.0], [village(TEMPLE_AT), 16.5], [village(FALLS_AT), 4.0]]
	planet.flat_strip = func(dir: Vector3) -> float: return track.roughly(dir) - BikeTrack.FLAT
	planet.pond_radius = 0.0
	planet.extra_pools = [[village(LAGOON_AT), LAGOON, 1.9, "jungle"], [village(POOL_AT), 5.5, 1.5, "jungle"], [night(NIGHT_POOL_AT), 7.0, 1.7, "jungle"]]
	var course: Array[Vector3] = []
	for at in RIVER:
		course.append(village(at))
	planet.more_rivers = [[course, "jungle"]]
	add_child(planet)
	var hub := village(Vector2.ZERO)
	temple_foot = village(TEMPLE_AT - TEMPLE_AT.normalized() * 16.2)
	var pieces := [[hub, village(STALL_AT * 0.7)], [hub, village(LANDING_AT * 0.75)], [hub, village(house_at * 0.62)],
		[hub, village(Vector2(0.0, 18.2))], [village(Vector2(0.2, 15.0)), village(Vector2(7.0, 16.0))],
		[hub, village(HUTS[0][0] * 0.78)], [hub, village(HUTS[1][0] * 0.78)], [hub, village(HUTS[2][0] * 0.8)],
		[hub, village(Vector2(5.0, 6.6))], [village(Vector2(5.0, 6.6)), village(HUTS[3][0] * 0.82)],  # (past the stall, not through it)
		[hub, temple_foot],
		[village(LANDING_AT * 0.75), village(Vector2(-18.5, -2.4))], [village(Vector2(-18.5, -2.4)), village(Vector2(-20.6, -11.2))]]
	planet.set_paths(pieces, [[hub, 4.2], [village(LANDING_AT), 3.6], [temple_foot, 2.4]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", Color("7cc46c"), Color("479660")], ["clover", Color("5fb061"), Color("37845a")],
			["path", Color("e8c592"), Color("bf9667")], ["sand", Color("f0dca6"), Color("c8ad76")]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("38b9a6"))
	water.set_shader_parameter("water_shade", Color("22857f"))
	water.set_shader_parameter("patch_color", Color("7fe3c4"))
	water.set_shader_parameter("sparkle_color", Color("f2ffe0"))


# ------------------------------------------------------------ the village

func _build_huts() -> void:
	_rest = [[LANDING_AT, 8.0], [STALL_AT, 4.5], [LOGS_AT, 3.5], [KIKI_AT, 4.5], [FALLS_AT, 5.0], [TEMPLE_AT, 13.5]]
	for hut in HUTS:
		_rest.append([hut[0], 4.2])
	var hub := village(Vector2.ZERO)
	stand(_totem(), hub, village(Vector2(0.0, 20.0)))
	var stall := Shop.new()
	stall.kind = "jungle"
	stand(stall, village(STALL_AT), hub)
	stall.keeper.look_target = player
	shops["jungle"] = stall
	for i in HUTS.size():
		var hut := _hut(HUTS[i][2])
		if i != 1:
			# Somebody sits on the edge of the floor and looks on.
			var monkey := Monkey.new()
			monkey.coat = [1, 0, 3, 4][i]
			monkey.position = Vector3(-1.1, 1.78, -1.45)
			monkey.rotation.y = 0.35
			hut.add_child(monkey)
			Build.no_shadows(monkey)
		stand(hut, village(HUTS[i][0]), hub)
		hut.scale = Vector3.ONE * float(HUTS[i][1])
	for at in [Vector2(-3.6, 5.2), Vector2(4.4, -4.8), Vector2(-6.4, -2.4), Vector2(-2.0, 13.5), Vector2(2.4, 11.6), Vector2(13.4, -10.8), Vector2(19.6, -15.4), Vector2(-17.0, -6.4)]:
		stand(_torch(), village(at), hub)
	# A log to sit on, with a view of the starting line.
	var bark := Mat.pair(Plants.BARK)
	var logs := Node3D.new()
	Build.cylinder(logs, 0.32, 0.34, 4.6, bark, Vector3(0.0, 0.24, 0.0), Vector3(0.0, 0.0, 90.0), 10)
	for end: float in [-1.0, 1.0]:
		Build.cylinder(logs, 0.26, 0.26, 0.05, Mat.pair(STRAW), Vector3(2.31 * end, 0.24, 0.0), Vector3(0.0, 0.0, 90.0), 10)
	Decor.solid_box(logs, Vector3(4.6, 0.6, 0.7), Vector3(0.0, 0.25, 0.0))
	for k in 3:
		var fan := Monkey.new()
		fan.coat = [4, 1, 2][k]
		fan.position = Vector3(-1.5 + k * 1.45, 0.55, 0.0)
		fan.rotation.y = (1 - k) * 0.2
		logs.add_child(fan)
		Build.no_shadows(fan)
	stand(logs, village(LOGS_AT), village(Vector2(-1.0, 27.0)))


## Three carved heads on top of each other: a monkey, a cat and a parrot.
func _totem() -> Node3D:
	var t := Node3D.new()
	var wood := Mat.pair(Plants.BARK)
	Build.cylinder(t, 1.15, 1.3, 0.4, Mat.pair(STONE), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 12)
	Build.cylinder(t, 0.62, 0.66, 4.0, wood, Vector3(0.0, 2.2, 0.0), Vector3.ZERO, 12)
	var dark := Mat.glow(Pal.COFFEE)
	var white := Mat.pair(Pal.WHITE)
	var heads := [[0.95, Pal.GINGER, Pal.CREAM], [2.2, Pal.PLUM, Pal.PINK], [3.4, Pal.RED, Pal.YELLOW]]
	for i in 3:
		var h := Build.pivot(t, Vector3(0.0, heads[i][0], 0.0))
		var main := Mat.pair(heads[i][1])
		var second := Mat.pair(heads[i][2])
		Build.cylinder(h, 0.74, 0.74, 1.05, main, Vector3.ZERO, Vector3.ZERO, 12)
		Build.torus(h, 0.66, 0.82, second, Vector3(0.0, 0.55, 0.0))
		for side: float in [-1.0, 1.0]:
			Build.sphere(h, 0.2, white, Vector3(0.26 * side, 0.12, -0.64), Vector3(1.0, 1.1, 0.5), 10)
			Build.sphere(h, 0.1, dark, Vector3(0.25 * side, 0.1, -0.74), Vector3(1.0, 1.2, 0.5), 8)
		match i:
			0:
				Build.sphere(h, 0.3, second, Vector3(0.0, -0.22, -0.66), Vector3(1.4, 0.75, 0.6), 10)
				Build.sphere(h, 0.07, dark, Vector3(0.0, -0.12, -0.86), Vector3(1.4, 0.8, 0.6), 6)
				for side: float in [-1.0, 1.0]:
					Build.sphere(h, 0.28, second, Vector3(0.82 * side, 0.08, 0.0), Vector3(0.6, 1.0, 0.5), 9)
			1:
				Build.sphere(h, 0.07, Mat.pair(Pal.ROSE), Vector3(0.0, -0.14, -0.77), Vector3(1.3, 0.9, 0.6), 6)
				for side: float in [-1.0, 1.0]:
					Build.cylinder(h, 0.0, 0.26, 0.5, main, Vector3(0.66 * side, 0.6, 0.0), Vector3(0.0, 0.0, -38.0 * side), 4)
					for k in 2:
						Build.box(h, Vector3(0.36, 0.03, 0.03), white, Vector3(0.36 * side, -0.16 - k * 0.1, -0.7), Vector3(0.0, 18.0 * side, (8.0 - k * 14.0) * side))
			2:
				Build.cylinder(h, 0.0, 0.2, 0.5, second, Vector3(0.0, -0.14, -0.92), Vector3(-104.0, 0.0, 0.0), 6)
				for k in 5:
					Build.sphere(h, 0.12, [second, Mat.pair(Pal.DENIM), Mat.pair(Plants.FRESH)][k % 3], Vector3((k - 2) * 0.17, 0.82 - absf(k - 2.0) * 0.09, 0.05), Vector3(0.7, 2.2, 0.6), 8)
				for side: float in [-1.0, 1.0]:
					# Its wings are spread.
					for k in 3:
						Build.sphere(h, 0.3, [main, second, Mat.pair(Pal.DENIM)][k], Vector3((0.95 + k * 0.26) * side, 0.1 - k * 0.14, 0.05), Vector3(1.2, 0.55, 0.3), 8)
	Decor.solid_cylinder(t, 1.15, 4.6)
	return t


## A round hut on stilts with a roof of straw.
func _hut(paint: Array) -> Node3D:
	var h := Node3D.new()
	var wood := Mat.pair(Plants.BARK)
	var straw := Mat.pair(STRAW)
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		Build.cylinder(h, 0.12, 0.15, 2.6, wood, Vector3(cos(a) * 1.65, 0.4, sin(a) * 1.65), Vector3.ZERO, 7)
	Build.cylinder(h, 2.1, 2.1, 0.16, wood, Vector3(0.0, 1.7, 0.0), Vector3.ZERO, 16)
	Build.cylinder(h, 1.5, 1.55, 1.6, Mat.pair(Pal.CREAM), Vector3(0.0, 2.5, 0.25), Vector3.ZERO, 16)
	Build.torus(h, 1.45, 1.62, wood, Vector3(0.0, 1.85, 0.25))
	# The roof: three rings of straw.
	for k in 3:
		Build.cylinder(h, 1.55 - k * 0.65, 2.35 - k * 0.66, 0.75, straw if k % 2 == 0 else Mat.pair([STRAW[0].darkened(0.08), STRAW[1].darkened(0.06)]),
				Vector3(0.0, 3.5 + k * 0.52, 0.25), Vector3.ZERO, 14)
	Build.sphere(h, 0.2, Mat.pair(paint), Vector3(0.0, 5.0, 0.25), Vector3.ONE, 9)
	# A door, two round windows and a ladder.
	Build.box(h, Vector3(0.8, 1.15, 0.1), Mat.pair(paint), Vector3(0.0, 2.3, -1.27))
	Build.sphere(h, 0.4, Mat.pair(paint), Vector3(0.0, 2.87, -1.27), Vector3(1.0, 0.8, 0.13), 12)
	Build.sphere(h, 0.06, Mat.glow(Pal.GOLD), Vector3(0.26, 2.3, -1.34), Vector3.ONE, 7)
	for side: float in [-1.0, 1.0]:
		Build.sphere(h, 0.26, wood, Vector3(1.0 * side, 2.6, -0.92), Vector3(1.0, 1.0, 0.6), 11)
		Build.sphere(h, 0.19, Mat.glow(Color("ffe9a8")), Vector3(1.03 * side, 2.6, -1.0), Vector3(1.0, 1.0, 0.6), 11)
		Critter.stick(h, Vector3(0.34 * side, -0.3, -3.1), Vector3(0.34 * side, 1.85, -2.0), 0.05, 0.05, wood)
	for k in 6:
		var part := (k + 0.8) / 6.5
		Build.cylinder(h, 0.035, 0.035, 0.7, wood, Vector3(0.0, lerpf(-0.3, 1.85, part), lerpf(-3.1, -2.0, part)), Vector3(0.0, 0.0, 90.0), 6)
	# Bananas hung up to ripen, and a few leaves on the roof.
	for k in 4:
		var fruit := BikeTrack.banana(0.75)
		fruit.position = Vector3(1.5 + (k % 2) * 0.12, 1.38 - k * 0.07, -1.35 + (k % 2) * 0.2)
		fruit.rotation_degrees = Vector3(0.0, k * 80.0, 60.0)
		h.add_child(fruit)
	for k in 5:
		Build.sphere(h, 0.5, Mat.pair(Plants.FRESH if k % 2 == 0 else Plants.DEEP), Vector3(cos(k * 1.4) * 1.6, 3.45 + (k % 2) * 0.35, 0.25 + sin(k * 1.4) * 1.6), Vector3(1.0, 0.28, 0.7), 8)
	Decor.solid_cylinder(h, 2.05, 5.0)
	return h


## A tall torch of bamboo with a warm light on top.
func _torch() -> Node3D:
	var t := Node3D.new()
	Build.cylinder(t, 0.055, 0.075, 2.1, Mat.pair(Plants.CANE), Vector3(0.0, 0.9, 0.0), Vector3.ZERO, 7)
	Build.cylinder(t, 0.17, 0.08, 0.28, Mat.pair(Plants.BARK), Vector3(0.0, 2.02, 0.0), Vector3.ZERO, 8)
	Build.sphere(t, 0.15, Mat.glow(Color("ffb84d")), Vector3(0.0, 2.27, 0.0), Vector3(0.85, 1.5, 0.85), 9)
	Build.sphere(t, 0.08, Mat.glow(Color("fff3b0")), Vector3(0.0, 2.22, -0.08), Vector3(0.85, 1.4, 0.85), 7)
	Build.bake(t)
	Critter.halo(t, Color("ffc46b"), Vector3(0.0, 2.28, 0.0), 1.5)
	Decor.solid_cylinder(t, 0.1, 2.2)
	return t


# ------------------------------------------------------------ the temple

func _build_temple(rng: RandomNumberGenerator) -> void:
	var t := Node3D.new()
	var stone := Mat.pair(STONE)
	var pale := Mat.pair([STONE[0].lightened(0.25), STONE[1].lightened(0.15)])
	var moss := Mat.pair(MOSS)
	for k in TERRACES:
		var half := TOP_HALF + TERRACE_WIDER * (TERRACES - 1 - k)
		var top := TERRACE_HIGH * (k + 1)
		var high := TERRACE_HIGH + (TEMPLE_DEEP if k == 0 else 0.4)
		Build.box(t, Vector3(half * 2.0, high, half * 2.0), stone, Vector3(0.0, top - high * 0.5, 0.0))
		Build.box(t, Vector3(half * 2.0 + 0.24, 0.26, half * 2.0 + 0.24), pale, Vector3(0.0, top - 0.13, 0.0))
		Decor.solid_box(t, Vector3(half * 2.0 + 0.2, high, half * 2.0 + 0.2), Vector3(0.0, top - high * 0.5, 0.0))
		for n in 9:
			# Moss on the ledges.
			var edge := rng.randf_range(-half, half)
			var at := Vector3(edge, top, half - 0.4) if n % 3 == 0 else Vector3((half - 0.4) * (1.0 if n % 3 == 1 else -1.0), top, edge)
			Build.sphere(t, rng.randf_range(0.35, 0.8), moss, at, Vector3(1.0, 0.16, 1.0), 9)
	# The stairs, down to the ground in front. She walks on a smooth slope
	# that goes through the middle of every step.
	var drop := TEMPLE_HIGH + TEMPLE_DEEP
	var long := drop / tan(STAIR_SLOPE)
	var steps := 24
	for k in steps:
		var part := (k + 0.5) / steps
		Build.box(t, Vector3(3.2, 1.6, long / steps + 0.02), pale if k % 2 == 0 else stone,
				Vector3(0.0, TEMPLE_HIGH - drop * part - 0.8, -TOP_HALF - long * part))
	var slope := Basis.from_euler(Vector3(-STAIR_SLOPE, 0.0, 0.0))
	var halfway := Vector3(0.0, TEMPLE_HIGH - drop * 0.5, -TOP_HALF - long * 0.5)
	var way := long / cos(STAIR_SLOPE)
	# It ends right at the brink of the top terrace, without a step to stumble on.
	_slab(t, Vector3(3.2, 0.6, way), Transform3D(slope, halfway + Vector3(0.0, 0.01, -0.1) - slope.y * 0.3))
	for side: float in [-1.0, 1.0]:
		var rail := Build.box(t, Vector3(0.6, 0.8, way + 0.5), stone)
		rail.transform = Transform3D(slope, halfway + Vector3(1.9 * side, 0.12, 0.0))
		_slab(t, Vector3(0.6, 0.8, way + 0.5), rail.transform)
		# A stone cat guards the stairs on either side.
		var cat := Build.pivot(t, Vector3(2.0 * side, TEMPLE_HIGH + 0.05, -TOP_HALF + 0.1))
		Build.sphere(cat, 0.34, pale, Vector3(0.0, 0.3, 0.1), Vector3(0.9, 1.05, 1.0), 10)
		Build.sphere(cat, 0.28, pale, Vector3(0.0, 0.82, -0.05), Vector3(1.1, 0.95, 1.0), 10)
		for ear: float in [-1.0, 1.0]:
			Build.cylinder(cat, 0.0, 0.11, 0.22, pale, Vector3(0.17 * ear, 1.1, -0.03), Vector3(0.0, 0.0, -14.0 * ear), 4)
			Build.sphere(cat, 0.045, Mat.glow(Plants.GLOW), Vector3(0.11 * ear, 0.86, -0.31), Vector3(0.9, 1.1, 0.6), 6)
	# The little house on top.
	for side: float in [-1.0, 1.0]:
		for z: float in [0.3, 2.4]:
			Build.box(t, Vector3(0.5, 2.0, 0.5), stone, Vector3(1.6 * side, TEMPLE_HIGH + 1.0, z))
			Decor.solid_box(t, Vector3(0.5, 2.0, 0.5), Vector3(1.6 * side, TEMPLE_HIGH + 1.0, z))
	Build.box(t, Vector3(4.2, 0.4, 3.4), pale, Vector3(0.0, TEMPLE_HIGH + 2.2, 1.3))
	Build.box(t, Vector3(3.2, 0.5, 2.5), stone, Vector3(0.0, TEMPLE_HIGH + 2.6, 1.35))
	Build.box(t, Vector3(2.2, 0.4, 1.6), pale, Vector3(0.0, TEMPLE_HIGH + 3.0, 1.4))
	Build.sphere(t, 0.8, moss, Vector3(0.6, TEMPLE_HIGH + 2.85, 0.8), Vector3(1.2, 0.2, 1.0), 9)
	Decor.solid_box(t, Vector3(4.2, 1.2, 3.4), Vector3(0.0, TEMPLE_HIGH + 2.6, 1.3))
	# A sun on the wall inside, shining softly.
	Build.box(t, Vector3(3.0, 2.0, 0.2), stone, Vector3(0.0, TEMPLE_HIGH + 1.0, 2.6))
	Decor.solid_box(t, Vector3(3.0, 2.0, 0.2), Vector3(0.0, TEMPLE_HIGH + 1.0, 2.6))
	Build.sphere(t, 0.42, Mat.glow(Pal.GOLD), Vector3(0.0, TEMPLE_HIGH + 1.15, 2.46), Vector3(1.0, 1.0, 0.25), 14)
	for k in 10:
		var a := k * TAU / 10.0
		Build.box(t, Vector3(0.09, 0.24, 0.06), Mat.glow(Pal.GOLD), Vector3(sin(a) * 0.62, TEMPLE_HIGH + 1.15 + cos(a) * 0.62, 2.47), Vector3(0.0, 0.0, -rad_to_deg(a)))
	# Vines hanging down the front.
	for k in 8:
		var row: int = [0, 1, 2, 3][k % 4]
		var x := (TOP_HALF + TERRACE_WIDER * row - 0.55) * (1.0 if k < 4 else -1.0)
		var top := TERRACE_HIGH * (TERRACES - row)
		var front := -(TOP_HALF + TERRACE_WIDER * row) - 0.16
		var down := rng.randf_range(0.8, 1.4)
		Build.cylinder(t, 0.04, 0.03, down, Mat.pair(Plants.DEEP), Vector3(x, top - down * 0.5, front), Vector3.ZERO, 5)
		for n in 4:
			Build.sphere(t, 0.13, Mat.pair(Plants.FRESH if n % 2 == 0 else Plants.DEEP), Vector3(x + 0.08 * (1 if n % 2 == 0 else -1), top - down * (n + 0.5) / 4.0, front - 0.03), Vector3(1.0, 0.7, 0.4), 6)
	var dir := village(TEMPLE_AT)
	stand(t, dir, planet.plaza_dir)
	temple_top = t.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, TEMPLE_HIGH, 0.2))
	for side: float in [-1.0, 1.0]:
		stand(_torch(), (t.transform * Vector3(3.2 * side, 0.0, -TOP_HALF - long + 0.6)).normalized(), planet.plaza_dir)


## Something solid that is not to be seen.
func _slab(parent: Node3D, size: Vector3, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.transform = at
	parent.add_child(body)


# ------------------------------------------------------------ the waterfall

func _build_falls(rng: RandomNumberGenerator) -> void:
	var f := Node3D.new()
	var rock := Mat.pair(Pal.ROCK)
	var grey := Mat.pair(STONE)
	for k in 13:
		# A wall of round rocks, highest in the middle.
		var x := (k - 6) * 0.95
		var high := 4.6 - absf(x) * 0.62 + rng.randf_range(-0.3, 0.3)
		for n in ceili(high / 1.15):
			var r := rng.randf_range(0.85, 1.15)
			Build.sphere(f, r, rock if (k + n) % 2 == 0 else grey, Vector3(x + rng.randf_range(-0.2, 0.2), 0.15 + n * 1.1, 0.55 + n * 0.22 + absf(x) * -0.12), Vector3(1.0, 0.85, 0.9), 9)
	for k in 9:
		Build.sphere(f, 0.75, Mat.pair(MOSS if k % 2 == 0 else Plants.DEEP), Vector3((k - 4) * 1.2, 4.9 - absf(k - 4.0) * 0.75, 1.1), Vector3(1.2, 0.5, 1.0), 8)
	# The water: strips of three blues side by side, falling into foam.
	var blues := [Mat.glow(Color("d9fff4")), Mat.glow(Color("93ecdc")), Mat.glow(Color("6fd6cb"))]
	for k in 9:
		var x := (k - 4) * 0.28
		Build.box(f, Vector3(0.3, 4.8, 0.1), blues[[1, 0, 2, 1, 0, 1, 2, 0, 1][k]], Vector3(x, 2.0, -0.62 + absf(x) * 0.12), Vector3(5.0, 0.0, 0.0))
	for k in 12:
		var a := k * TAU / 12.0
		Build.sphere(f, 0.3, blues[0], Vector3(cos(a) * 1.5, -0.28, -1.1 + sin(a) * 0.6), Vector3(1.1, 0.6, 1.0), 8)
	Decor.solid_box(f, Vector3(11.0, 3.4, 2.0), Vector3(0.0, 1.3, 0.9))
	Decor.solid_box(f, Vector3(4.6, 2.0, 1.6), Vector3(0.0, 3.6, 0.9))
	stand(f, village(FALLS_AT), village(LAGOON_AT))
	# Spray at the foot of it.
	var spray := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.06
	drop.height = 0.12
	drop.radial_segments = 5
	drop.rings = 3
	spray.mesh = drop
	spray.material_override = Mat.glow(Color("e6fff8"))
	spray.amount = 26
	spray.lifetime = 0.8
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(1.4, 0.05, 0.3)
	spray.direction = Vector3(0.0, 1.0, -0.6)
	spray.spread = 35.0
	spray.gravity = Vector3(0.0, -6.0, 0.0)
	spray.initial_velocity_min = 1.2
	spray.initial_velocity_max = 2.8
	spray.local_coords = true
	spray.position = Vector3(0.0, -0.2, -1.1)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(spray)


# ------------------------------------------------------------ plants

func _build_plants(rng: RandomNumberGenerator) -> void:
	# A few of each plant are made, and copied all over the planet.
	var plants := Plants.new(rng)
	var giants := plants.copies("giant", 5)
	await rest()
	var palms := plants.copies("palm", 5)
	await rest()
	var banana_plants := plants.copies("banana_plant", 4)
	await rest()
	var bamboos := plants.copies("bamboo", 4)
	await rest()
	var ferns := plants.copies("fern", 5)
	await rest()
	var bushes := plants.copies("bush", 6)
	await rest()
	var rocks := plants.copies("rock", 4)
	await rest()
	var lamps := plants.copies("lamp_flower", 3)
	await rest()
	# Some by hand round the village, so that it lies in a clearing.
	for at in [Vector2(-7.5, 10.5), Vector2(7.0, 10.0), Vector2(-19.5, 5.0), Vector2(10.5, -9.0), Vector2(-8.0, -17.5), Vector2(0.0, -19.5),
			Vector2(9.5, -17.0), Vector2(22.5, 3.0), Vector2(-16.0, 13.5), Vector2(13.0, 13.5), Vector2(-13.0, -27.5), Vector2(-31.0, -11.5)]:
		var dir := village(at)
		if is_free(dir, 6.0, 1.5):
			_trees.append(dir)
			_things.append(dir)
			scatter(palms.call(), dir, rng.randf() * TAU, rng.randf_range(0.85, 1.1))
	# Close along both sides of the track, so that she rides through the jungle.
	for i in 150:
		var half := 1.0 if i % 2 == 0 else -1.0
		var dir := track.place(track.length * (i + rng.randf() * 0.8) / 150.0, half * rng.randf_range(11.8, 15.0))
		if not is_free(dir, 21.0, 2.0) or _crowded(dir, 2.2):
			continue
		_things.append(dir)
		var which := rng.randf()
		if which < 0.62:
			_trees.append(dir)
		var plant: Callable = palms if which < 0.34 else (giants if which < 0.5 else (bamboos if which < 0.62 else (banana_plants if which < 0.78 else bushes)))
		scatter(plant.call(), dir, rng.randf() * TAU, rng.randf_range(0.8, 1.15))
		if i % 25 == 24:
			await rest()
	await _sprinkle(GIANTS, rng, giants, 24.0, 6.5, true)
	await rest()
	await _sprinkle(PALMS, rng, palms, 21.0, 4.0, true)
	await rest()
	await _sprinkle(BAMBOOS, rng, bamboos, 20.0, 5.0, true)
	await rest()
	await _sprinkle(BANANA_PLANTS, rng, banana_plants, 15.0, 4.0, false)
	await rest()
	await _sprinkle(BUSHES, rng, bushes, 12.0, 2.6, false)
	await rest()
	await _sprinkle(ROCKS, rng, rocks, 14.0, 3.0, false)
	await rest()
	_by_track = 8.6
	await _sprinkle(FERNS, rng, ferns, 10.0, 2.0, false)
	await rest()
	_by_track = 11.6
	for k in 26:
		# Where it is dark, plants glow.
		var dir := night(Vector2(rng.randfn() * 22.0, rng.randfn() * 18.0))
		if is_free(dir, 0.0, 2.0) and not _crowded(dir, 2.4):
			_things.append(dir)
			scatter(lamps.call(), dir, rng.randf() * TAU, rng.randf_range(0.8, 1.3))
	plants.free_molds()

	var tuft_spots := _spots(TUFTS, rng, 0.0, 1.2)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("5aa653"), Color("2f7a4c")))
	await rest()
	var stem := CylinderMesh.new()
	stem.top_radius = 0.015
	stem.bottom_radius = 0.018
	stem.height = 0.3
	stem.radial_segments = 4
	stem.rings = 1
	var head := SphereMesh.new()
	head.radius = 0.1
	head.height = 0.12
	head.radial_segments = 7
	head.rings = 4
	for petals in [Plants.HIBISCUS, Plants.MANGO, Plants.ORCHID]:
		var spots := _spots(300, rng, 0.0, 1.4)
		spots.append_array(_spots(50, rng, 20.0, 1.4))
		_carpet(stem, Mat.pair(Plants.DEEP), spots, 0.14)
		await rest()
		_carpet(head, Mat.pair(petals), spots, 0.31)
		await rest()
	var bud := SphereMesh.new()
	bud.radius = 0.075
	bud.height = 0.2
	bud.radial_segments = 7
	bud.rings = 4
	for paint in [[Plants.GLOW, 430], [Color("ff9be0"), 260]]:
		var lights := []
		for spot in _spots(int(paint[1]) * 3, rng, 0.0, 1.0):
			if (spot[0] as Vector3).dot(sun_dir) < -0.12 and lights.size() < int(paint[1]):
				lights.append(spot)
		_carpet(stem, Mat.pair(Plants.TEAL), lights, 0.14)
		await rest()
		_carpet(bud, Mat.glow(paint[0]), lights, 0.34)
		await rest()


## True if something big stands nearer than `metres` to this place already.
func _crowded(dir: Vector3, metres: float) -> bool:
	var near := cos(metres / SIZE)
	for other in _things:
		if dir.dot(other) > near:
			return true
	return false


# ------------------------------------------------------------ life

func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("monkey", 3, [0, 1, 2], village(Vector2(-2.0, 9.0)), 4.0)
	life.add_herd("monkey", 3, [3, 4, 0], village(Vector2(11.0, -12.0)), 4.0)
	life.add_herd("monkey", 6, [1, 4, 0, 2])
	life.add_herd("parrot", 4, [0, 1, 2], village(Vector2(6.0, -6.0)), 6.0)
	life.add_herd("parrot", 4, [2, 1, 0], village(Vector2(-18.0, -8.0)), 5.0)
	life.add_herd("parrot", 8, [0, 1, 2])
	life.add_herd("butterfly", 9, [0, 1, 2, 3], village(Vector2(-3.0, 2.0)), 13.0)
	life.add_herd("butterfly", 18, [0, 1, 2, 3])
	life.add_herd("capybara", 4, [0], village(LAGOON_AT + Vector2(8.0, 7.0)), 4.0)
	life.add_herd("frog", 4, [0, 1, 2], village(LAGOON_AT + Vector2(9.5, -1.0)), 2.5)
	life.add_herd("turtle", 3, [0], village(LAGOON_AT + Vector2(1.0, 10.5)), 2.5)
	life.add_herd("frog", 4, [2, 1], night(NIGHT_POOL_AT + Vector2(8.5, 0.0)), 2.5)
	life.add_herd("snail", 4, [0, 1])
	life.add_herd("ladybug", 6, [0, 1])
	preload("res://scripts/critters/more_life.gd").add(life, self, "jungle")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 7
	hidden.hide_thing("drum", _hidden_at[0])
	hidden.hide_thing("gold_banana", _hidden_at[1])
	hidden.hide_thing("explorer_hat", _hidden_at[2])
	hidden.hide_thing("carved_cat", _hidden_at[3])
	hidden.hide_thing("coconut")
	secrets = add_part(hidden, "Secrets")
	await rest()


## The rocket does not come down on the track or on the temple.
func may_land(dir: Vector3) -> bool:
	return track.distance(dir) > 13.5 and planet.arc(dir, village(TEMPLE_AT)) > 19.0 and planet.arc(dir, village(FALLS_AT)) > 8.0


## True if a big thing may stand at `dir`: not in the village or the open
## places, not on a path or the track, and not by the water.
func is_free(dir: Vector3, from_day_plaza: float, _from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza or planet.bank_distance(dir) < 1.4:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE + 1.5:
		return false
	for place in _rest:
		if planet.arc(dir, village(place[0])) < place[1]:
			return false
	for place in _hidden_at:
		if planet.arc(dir, place) < 1.5:
			return false
	if planet.arc(dir, temple_foot) < 4.5:
		return false
	return planet.path_distance(dir) > 1.8 and track.distance(dir) > _by_track


func is_plantable(dir: Vector3, from_path: float) -> bool:
	if planet.bank_distance(dir) < 0.4 or planet.path_distance(dir) < from_path:
		return false
	if planet.arc(dir, village(house_at)) < 5.2 or planet.arc(dir, village(TEMPLE_AT)) < 11.0:
		return false
	return track.distance(dir) > BikeTrack.SKIRT


## Animals stay off the track: the monkeys ride fast there.
func may_walk(dir: Vector3) -> bool:
	if planet.bank_distance(dir) < 0.5 or track.distance(dir) < 9.5 or planet.arc(dir, planet.plaza_dir) < 1.8:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE or planet.arc(dir, village(TEMPLE_AT)) < 16.0:
		return false
	if planet.arc(dir, village(JungleQuest.MAMMA_AT)) < 1.6:
		return false
	for place in _rest:
		# Round the huts, but right across the landing place.
		if place[0] != LANDING_AT and planet.arc(dir, village(place[0])) < float(place[1]) - 1.4:
			return false
	for thing in _things:
		if dir.dot(thing) > 0.99982:  # about a metre
			return false
	return true
