extends "res://scripts/world.gd"
## The sakura planet (Sakuraplaneetta): a magic forest of cherry trees where it
## is always twilight. White and pink petals float by on the wind, paper and
## stone lanterns glow, and white and brown deer with shining antlers walk
## among the trees. Everything is white, pink or dark brown.
##
## A row of gates leads from the landing place to a pagoda. A winding path with
## stone lanterns leads right round to the far side, where the biggest tree of
## all stands. A lost fawn needs help to get there (fawn_quest.gd).
##
## It is made with the same tools as the home planet (world.gd); only what is
## different is written here.

const Critter := preload("res://scripts/critter.gd")
const FawnQuest := preload("res://scripts/fawn_quest.gd")

## This planet's colours, each as [lit, shade].
const PINK := [Color("f7b3c8"), Color("d080a0")]
const PALE := [Color("ffe1ea"), Color("e2acc0")]
const SNOW := [Color("fff8f6"), Color("e3ccd2")]
const BARK := [Color("6b4238"), Color("432724")]
const EARTH := [Color("8f6a5f"), Color("664640")]
const STONE := [Color("d9c8c9"), Color("a88f95")]
const GLOW := Color("ffe3cf")

const TREES := 112
const BUSHES := 60
const STONES := 34
const TUFTS := 2400
const FALLEN := 1500

const LANDING_AT := Vector2(0.0, 0.0)
const PAGODA_AT := Vector2(0.0, -27.0)
const TEAHOUSE_AT := Vector2(13.5, -9.0)
const POND_PLACE := Vector2(13.0, 8.0)
## The winding path to the far side: the first places in metres from the
## landing place, the last ones in metres from the middle of the far side.
const TRAIL_NEAR := [Vector2(0.0, 4.5), Vector2(-5.0, 14.0), Vector2(1.0, 24.0), Vector2(9.0, 33.0), Vector2(4.0, 44.0)]
const TRAIL_FAR := [Vector2(10.0, 66.0), Vector2(0.0, 55.0), Vector2(-8.0, 44.0), Vector2(-3.0, 33.0), Vector2(6.0, 24.0), Vector2(2.0, 12.0)]
## How far round the biggest tree is kept open.
const GLADE := 12.0

var _molds: Array[Node3D] = []
var _rest: Array[Vector3] = []  # open places: no trees here


func _init() -> void:
	title = "Sakuraplaneetta"
	house_at = Vector2(-13.0, -8.0)
	var horizon := Color("e995ad")
	var high := Color("3d2848")
	sky = {
		"day_horizon": horizon, "day_zenith": high, "dusk_horizon": horizon, "dusk_zenith": high,
		"night_horizon": horizon, "night_zenith": high,
		"cloud_day": Color("ffdfe6"), "cloud_day_under": PINK[0], "cloud_dusk": Color("e9a3bb"), "cloud_night": Color("a86c95"),
		"sun_color": Color("fff4ea"), "star_color": Color("fff3f5"), "space_edge": Color("8a5f86"),
	}
	always = 0.3
	most_day = 0.5
	day_tint = Vector3(0.82, 0.72, 0.84)
	dusk_tint = day_tint
	night_tint = day_tint
	mote_color = Color("ffe9f1")
	petals = true
	no_landing_here = "Etsitään aukea puiden välistä…"


func _ready() -> void:
	_build_sakura_planet()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3939
	_build_places(rng)
	await rest()
	await _build_forest(rng)
	await rest()
	await _build_small(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(FawnQuest.new(), "FawnQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/sakura_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Tervetuloa takaisin sakurametsään!"


## The places the path to the far side goes through, from the landing place on.
func trail() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for at in TRAIL_NEAR:
		places.append(village(at))
	for at in TRAIL_FAR:
		places.append(night(at))
	return places


func glade() -> Vector3:
	return night(Vector2.ZERO)


func _build_sakura_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 77
	planet.hill_height = 3.0
	planet.flat_spots = [[planet.plaza_dir, 10.0], [village(house_at), House.SIZE + 1.0], [village(PAGODA_AT), 7.0],
			[-planet.plaza_dir, 9.0], [village(TEAHOUSE_AT), 4.0]]
	planet.pond_radius = 0.0
	planet.extra_pools = [
		[village(POND_PLACE), 5.5, 1.5, "pond"],
		[village(Vector2(34.0, 20.0)), 7.0, 1.8, "lake"],
		[village(Vector2(-36.0, 8.0)), 5.5, 1.5, "pond"],
		[night(Vector2(22.0, -18.0)), 6.0, 1.6, "night"],
	]
	planet.river_half_width = 2.3
	planet.river_depth = 0.95
	planet.more_rivers = [[[village(POND_PLACE), village(Vector2(22.0, 12.0)), village(Vector2(28.0, 13.0)), village(Vector2(34.0, 20.0))], "river"]]
	add_child(planet)
	var pieces := []
	var places := trail()
	for i in range(1, places.size()):
		pieces.append([places[i - 1], places[i]])
	pieces.append([village(Vector2.ZERO), village(PAGODA_AT + Vector2(0.0, 3.5))])
	pieces.append([village(Vector2.ZERO), village(TEAHOUSE_AT * 0.8)])
	pieces.append([village(Vector2.ZERO), village(POND_PLACE * 0.62)])
	planet.set_paths(pieces, [[village(LANDING_AT), 3.4], [village(PAGODA_AT), 5.0], [glade(), 4.6]])
	var ground: ShaderMaterial = planet.ground_material
	ground.set_shader_parameter("grass_lit", Color("f0c3cf"))
	ground.set_shader_parameter("grass_shade", Color("c890a6"))
	ground.set_shader_parameter("clover_lit", Color("fbdfe5"))
	ground.set_shader_parameter("clover_shade", Color("dba9ba"))
	ground.set_shader_parameter("path_lit", EARTH[0])
	ground.set_shader_parameter("path_shade", EARTH[1])
	ground.set_shader_parameter("sand_lit", SNOW[0])
	ground.set_shader_parameter("sand_shade", SNOW[1])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("a88fb4"))
	water.set_shader_parameter("water_shade", Color("836a96"))
	water.set_shader_parameter("patch_color", Color("efc6d6"))
	water.set_shader_parameter("sparkle_color", Color("fff3f6"))


# ------------------------------------------------------------ gates, pagoda and lanterns

func _build_places(rng: RandomNumberGenerator) -> void:
	_rest = [village(LANDING_AT), village(PAGODA_AT), village(TEAHOUSE_AT)]
	# The big gate, then a row of smaller pink ones up to the pagoda.
	stand(_gate(1.5, BARK, SNOW), village(Vector2(0.0, -6.2)), village(Vector2(0.0, -20.0)))
	for k in 7:
		stand(_gate(1.0, PINK, BARK), village(Vector2(0.0, -9.2 - k * 1.75)), village(Vector2(0.0, -30.0)))
	stand(_pagoda(), village(PAGODA_AT), village(Vector2.ZERO))
	stand(_teahouse(), village(TEAHOUSE_AT), village(Vector2(0.0, 0.0)))

	# Strings of paper lanterns round the landing place.
	for at in [Vector2(-5.4, 2.6), Vector2(5.2, 4.4), Vector2(5.4, -3.4), Vector2(-5.0, -4.6)]:
		stand(_paper_lantern(), village(at), village(Vector2.ZERO))

	# A footbridge where the stream leaves the pond.
	var bridge_dir := village(Vector2(25.0, 12.5))
	var bridge := Decor.bridge(6.4)
	bridge.transform = Transform3D(planet.upright_basis(bridge_dir, village(Vector2(24.2, 30.0))), bridge_dir * Planet.RADIUS)
	add_child(bridge)

	# The biggest tree of all, on the far side.
	var mother := _cherry(rng, 2.3, PALE, true)
	scatter(mother, glade(), 0.6)
	_trees.append(glade())
	_things.append(glade())
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		stand(_paper_lantern(), night(Vector2(cos(a), sin(a)) * 7.6), glade())


## A wooden gate (torii) `size` times as big as a small one, which is about
## 2.6 metres high. One walks through it along -Z.
func _gate(size: float, wood: Array, trim: Array) -> Node3D:
	var g := Node3D.new()
	var main := Mat.pair(wood)
	var other := Mat.pair(trim)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(g, 0.085, 0.11, 2.6, main, Vector3(1.05 * side, 1.1, 0.0), Vector3(0.0, 0.0, 2.2 * side), 9)
		Build.cylinder(g, 0.16, 0.18, 0.3, other, Vector3(1.09 * side, 0.1, 0.0), Vector3.ZERO, 9)
		# The ends of the top beam curve up.
		Build.box(g, Vector3(0.62, 0.17, 0.26), main, Vector3(1.3 * side, 2.5, 0.0), Vector3(0.0, 0.0, 9.0 * side))
		Build.box(g, Vector3(0.66, 0.07, 0.32), other, Vector3(1.31 * side, 2.61, 0.0), Vector3(0.0, 0.0, 9.0 * side))
	Build.box(g, Vector3(2.1, 0.17, 0.25), main, Vector3(0.0, 2.45, 0.0))
	Build.box(g, Vector3(2.1, 0.07, 0.31), other, Vector3(0.0, 2.56, 0.0))
	Build.box(g, Vector3(2.5, 0.13, 0.13), main, Vector3(0.0, 1.98, 0.0))
	Build.box(g, Vector3(0.24, 0.34, 0.09), other, Vector3(0.0, 2.2, 0.0))
	Build.bake(g)
	for side: float in [-1.0, 1.0]:
		Decor.solid_box(g, Vector3(0.24, 2.6, 0.24), Vector3(1.06 * side, 1.2, 0.0))
	g.scale = Vector3.ONE * size
	var holder := Node3D.new()
	holder.add_child(g)
	return holder


## Three roofs on top of one another, about ten metres high.
func _pagoda() -> Node3D:
	var p := Node3D.new()
	var wall := Mat.pair(SNOW)
	var wood := Mat.pair(BARK)
	var roof := Mat.pair(BARK)
	var edge := Mat.pair(PINK)
	var light := Mat.glow(GLOW)
	Build.box(p, Vector3(5.2, 0.9, 5.2), Mat.pair(STONE), Vector3(0.0, 0.0, 0.0))
	for k in 3:
		Build.box(p, Vector3(1.8, 0.15, 0.3), Mat.pair(STONE), Vector3(0.0, 0.07 + k * 0.15, -3.15 + k * 0.27))
	var floor_at := 0.45
	for k in 3:
		var wide := 3.4 - k * 0.72
		var tall := 2.0 - k * 0.16
		Build.box(p, Vector3(wide, tall, wide), wall, Vector3(0.0, floor_at + tall * 0.5, 0.0))
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				Build.box(p, Vector3(0.18, tall, 0.18), wood, Vector3(x * wide * 0.5, floor_at + tall * 0.5, z * wide * 0.5))
		for turn in 4:
			# A glowing paper window on every side (a door at the bottom in front).
			var side := Build.pivot(p, Vector3(0.0, floor_at, 0.0), Vector3(0.0, 90.0 * turn, 0.0))
			var door := k == 0 and turn == 0
			Build.box(side, Vector3(0.95, 1.35 if door else 0.75, 0.06), light, Vector3(0.0, 0.7 if door else tall * 0.55, -wide * 0.5 - 0.01))
			for bar: float in [-0.24, 0.0, 0.24]:
				Build.box(side, Vector3(0.04, 1.35 if door else 0.75, 0.08), wood, Vector3(bar, 0.7 if door else tall * 0.55, -wide * 0.5 - 0.02))
			# The roof: one sloping board on each side with a pale edge.
			var slope := Build.cylinder(side, wide * 0.36, wide * 0.94, 0.62, roof, Vector3(0.0, tall + 0.27, 0.0), Vector3(0.0, 45.0, 0.0), 4) if turn == 0 else null
			if slope != null:
				Build.cylinder(side, wide * 0.95, wide * 0.97, 0.1, edge, Vector3(0.0, tall - 0.06, 0.0), Vector3(0.0, 45.0, 0.0), 4)
			# Turned-up corners.
			Build.cylinder(side, 0.0, 0.1, 0.42, edge, Vector3(wide * 0.67, tall + 0.1, -wide * 0.67), Vector3(-28.0, 0.0, -28.0), 5)
		floor_at += tall + 0.42
	Build.cylinder(p, 0.03, 0.07, 1.3, wood, Vector3(0.0, floor_at + 0.6, 0.0), Vector3.ZERO, 6)
	for k in 4:
		Build.torus(p, 0.08, 0.17 - k * 0.02, edge, Vector3(0.0, floor_at + 0.35 + k * 0.2, 0.0))
	Build.sphere(p, 0.11, light, Vector3(0.0, floor_at + 1.3, 0.0), Vector3.ONE, 8)
	Build.bake(p)
	Decor.solid_box(p, Vector3(5.2, 0.9, 5.2), Vector3(0.0, 0.0, 0.0))
	Decor.solid_box(p, Vector3(1.8, 0.3, 0.6), Vector3(0.0, 0.1, -2.9))
	Decor.solid_box(p, Vector3(3.5, 5.0, 3.5), Vector3(0.0, 2.7, 0.0))
	var shine := _lamp(5.0)
	shine.position = Vector3(0.0, 1.6, -2.6)
	p.add_child(shine)
	return p


## A little tea house with an open front, a low table and cushions.
func _teahouse() -> Node3D:
	var t := Node3D.new()
	var wood := Mat.pair(BARK)
	var wall := Mat.pair(SNOW)
	Build.box(t, Vector3(4.4, 0.6, 3.6), wood, Vector3(0.0, 0.0, 0.0))
	Build.box(t, Vector3(4.2, 0.04, 3.4), Mat.pair([Color("f3dccb"), Color("cfae9f")]), Vector3(0.0, 0.31, 0.0))
	Build.box(t, Vector3(3.9, 2.1, 0.12), wall, Vector3(0.0, 1.35, 1.6))
	for x: float in [-1.95, 1.95]:
		Build.box(t, Vector3(0.12, 2.1, 1.7), wall, Vector3(x, 1.35, 0.75))
		for z: float in [-1.55, 1.6]:
			Build.box(t, Vector3(0.16, 2.2, 0.16), wood, Vector3(x, 1.38, z))
	Build.box(t, Vector3(1.3, 1.0, 0.06), Mat.glow(GLOW), Vector3(0.0, 1.45, 1.53))
	for bar: float in [-0.33, 0.0, 0.33]:
		Build.box(t, Vector3(0.04, 1.0, 0.08), wood, Vector3(bar, 1.45, 1.52))
	for side: float in [-1.0, 1.0]:
		Build.box(t, Vector3(5.2, 0.14, 2.5), wood, Vector3(0.0, 2.88, 1.05 * side), Vector3(24.0 * side, 0.0, 0.0))
		Build.box(t, Vector3(5.3, 0.1, 0.12), Mat.pair(PINK), Vector3(0.0, 2.4, 2.18 * side))
	Build.box(t, Vector3(5.3, 0.16, 0.3), Mat.pair(PINK), Vector3(0.0, 3.4, 0.0))
	# The table, a teapot, and cushions to sit on.
	Build.box(t, Vector3(1.3, 0.07, 0.75), wood, Vector3(0.0, 0.66, 0.1))
	for x: float in [-0.5, 0.5]:
		Build.box(t, Vector3(0.1, 0.32, 0.6), wood, Vector3(x, 0.48, 0.1))
		Build.cylinder(t, 0.27, 0.29, 0.12, Mat.pair(PINK), Vector3(x * 2.3, 0.39, 0.1), Vector3.ZERO, 12)
		Build.cylinder(t, 0.05, 0.035, 0.08, Mat.pair(PALE), Vector3(x * 0.7, 0.73, -0.1), Vector3.ZERO, 8)
	Build.sphere(t, 0.12, Mat.pair(PINK), Vector3(0.0, 0.79, 0.15), Vector3(1.0, 0.8, 1.0), 10)
	for x: float in [-1.2, 1.2]:
		Build.sphere(t, 0.17, Mat.glow(GLOW), Vector3(x, 2.05, -1.65), Vector3(1.0, 1.25, 1.0), 10)
		Build.cylinder(t, 0.09, 0.09, 0.05, wood, Vector3(x, 2.27, -1.65), Vector3.ZERO, 8)
	Build.bake(t)
	Decor.solid_box(t, Vector3(4.4, 0.6, 3.6), Vector3(0.0, 0.0, 0.0))
	Decor.solid_box(t, Vector3(3.9, 2.4, 0.2), Vector3(0.0, 1.4, 1.6))
	for x: float in [-1.95, 1.95]:
		Decor.solid_box(t, Vector3(0.2, 2.4, 1.7), Vector3(x, 1.4, 0.75))
	Decor.solid_box(t, Vector3(1.3, 0.4, 0.75), Vector3(0.0, 0.5, 0.1))
	Decor.solid_box(t, Vector3(5.2, 0.5, 4.4), Vector3(0.0, 2.9, 0.0))
	# A step up to the floor.
	Build.box(t, Vector3(1.6, 0.3, 0.5), Mat.pair(STONE), Vector3(0.0, 0.05, -2.0))
	Decor.solid_box(t, Vector3(1.6, 0.3, 0.5), Vector3(0.0, 0.05, -2.0))
	var shine := _lamp(5.5)
	shine.position = Vector3(0.0, 1.9, -0.9)
	t.add_child(shine)
	return t


## A round paper lantern on a bent dark pole.
func _paper_lantern() -> Node3D:
	var l := Node3D.new()
	var wood := Mat.pair(BARK)
	Critter.stick(l, Vector3(0.0, -0.1, 0.0), Vector3(0.0, 2.3, 0.0), 0.05, 0.035, wood)
	Critter.stick(l, Vector3(0.0, 2.28, 0.0), Vector3(0.0, 2.42, -0.55), 0.034, 0.026, wood)
	Build.sphere(l, 0.2, Mat.glow(GLOW), Vector3(0.0, 2.08, -0.52), Vector3(1.0, 1.2, 1.0), 12)
	for y: float in [1.84, 2.31]:
		Build.cylinder(l, 0.1, 0.1, 0.05, wood, Vector3(0.0, y, -0.52), Vector3.ZERO, 8)
	Build.box(l, Vector3(0.03, 0.2, 0.03), Mat.pair(PINK), Vector3(0.0, 1.72, -0.52))
	Build.bake(l)
	Critter.halo(l, GLOW, Vector3(0.0, 2.08, -0.52), 1.5)
	Decor.solid_cylinder(l, 0.07, 2.2)
	var shine := _lamp(5.0)
	shine.position = Vector3(0.0, 1.9, -0.6)
	l.add_child(shine)
	return l


## The light of a lantern. It is only worked out when she is near enough to see it.
func _lamp(reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.82, 0.74)
	lamp.light_energy = 1.2
	lamp.omni_range = reach
	lamp.omni_attenuation = 0.6
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 30.0
	lamp.distance_fade_length = 8.0
	return lamp


# ------------------------------------------------------------ the cherry trees

func _build_forest(rng: RandomNumberGenerator) -> void:
	# A dozen different trees, planted over and over.
	var blossoms := [PINK, PALE, SNOW, PINK, PALE, [Color("f294b4"), Color("c4638a")]]
	for k in 12:
		_molds.append(_cherry(rng, 1.0, blossoms[k % blossoms.size()], false))
	await _sprinkle(TREES, rng, func() -> Node3D: return _molds[rng.randi() % _molds.size()].duplicate(), 9.0, 3.5, true)
	await rest()
	for mold in _molds:
		mold.free()
	_molds.clear()


## A cherry tree: a dark twisted trunk with a few thick branches, and a cloud of
## blossom on the end of each.
func _cherry(rng: RandomNumberGenerator, size: float, blossom: Array, big: bool) -> Node3D:
	var t := Node3D.new()
	var bark := Mat.pair(BARK)
	var flowers := Mat.pair(blossom)
	var paler := Mat.pair([blossom[0].lerp(Color.WHITE, 0.45), blossom[0].lerp(blossom[1], 0.4)])
	var lean := rng.randf_range(-0.35, 0.35)
	var waist := Vector3(lean * 0.6, 1.1, rng.randf_range(-0.2, 0.2)) * size
	var fork := Vector3(lean * 0.2, 2.0, rng.randf_range(-0.2, 0.2)) * size
	Critter.stick(t, Vector3(0.0, -0.3, 0.0) * size, waist, 0.27 * size, 0.2 * size, bark)
	Build.sphere(t, 0.2 * size, bark, waist, Vector3.ONE, 7)
	Critter.stick(t, waist, fork, 0.2 * size, 0.16 * size, bark)
	for k in 4:
		var a := k * TAU / 4.0 + rng.randf() * 0.7
		Critter.stick(t, Vector3(cos(a) * 0.12, 0.16, sin(a) * 0.12) * size, Vector3(cos(a) * 0.48, -0.1, sin(a) * 0.48) * size, 0.12 * size, 0.04 * size, bark)
	var count := 7 if big else 5
	for k in count:
		var a := k * TAU / count + rng.randf_range(-0.3, 0.3)
		var out := rng.randf_range(1.0, 1.5)
		var tip := fork + Vector3(cos(a) * out, rng.randf_range(0.55, 1.15), sin(a) * out) * size
		Critter.stick(t, fork, tip, 0.12 * size, 0.06 * size, bark)
		var r := rng.randf_range(0.72, 0.95) * size
		Build.sphere(t, r, flowers, tip + Vector3(0.0, 0.18, 0.0) * size, Vector3(1.1, 0.72, 1.1), 12)
		Build.sphere(t, r * 0.55, paler, tip + Vector3(cos(a) * 0.5, 0.36, sin(a) * 0.5) * size, Vector3(1.1, 0.75, 1.1), 10)
	Build.sphere(t, 1.1 * size, flowers, fork + Vector3(0.0, 1.35, 0.0) * size, Vector3(1.15, 0.75, 1.15), 14)
	Build.sphere(t, 0.6 * size, paler, fork + Vector3(0.2, 1.95, 0.1) * size, Vector3(1.15, 0.65, 1.15), 10)
	Build.bake(t)
	Decor.solid_cylinder(t, 0.24 * size, 2.6 * size)
	if big:
		Critter.halo(t, Color("ffc9da"), fork + Vector3(0.0, 1.0, 0.0) * size, 13.0)
		for k in 9:
			# Lanterns hang from its branches.
			var a := k * TAU / 9.0
			var at := Vector3(cos(a) * (2.2 + 0.7 * (k % 3)), 2.6 + 0.5 * (k % 2), sin(a) * (2.2 + 0.7 * (k % 3)))
			Build.cylinder(t, 0.01, 0.01, 1.4, bark, at + Vector3(0.0, 0.8, 0.0), Vector3.ZERO, 4)
			Build.sphere(t, 0.16, Mat.glow(GLOW), at, Vector3(1.0, 1.2, 1.0), 9)
		var shine := _lamp(13.0)
		shine.light_energy = 1.5
		shine.position = Vector3(0.0, 3.2, 0.0)
		t.add_child(shine)
	return t


# ------------------------------------------------------------ small things

func _build_small(rng: RandomNumberGenerator) -> void:
	await _sprinkle(BUSHES, rng, func() -> Node3D: return _bush(rng), 8.0, 2.4, false)
	await rest()
	await _sprinkle(STONES, rng, func() -> Node3D: return _stone(rng), 7.0, 3.0, false)
	await rest()
	var tuft_spots := _spots(TUFTS, rng, 0.0, 0.6)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("fde9ee"), Color("cf97ad")))
	await rest()
	# Petals lying on the ground, thickest of all round the biggest tree.
	var petal := SphereMesh.new()
	petal.radius = 0.06
	petal.height = 0.012
	petal.radial_segments = 6
	petal.rings = 2
	for pair in [PINK, SNOW]:
		_carpet(petal, Mat.pair(pair), _spots(FALLEN, rng, 0.0, -3.0), 0.03)
		await rest()
	var close := []
	for k in 260:
		var bearing := rng.randf() * TAU
		close.append([night(Vector2(cos(bearing), sin(bearing)) * sqrt(rng.randf()) * 9.0), rng.randf_range(0.8, 1.4), rng.randf() * TAU])
	_carpet(petal, Mat.pair(PINK), close, 0.03)
	await rest()
	# Petals and lily leaves floating on the ponds.
	for pool in planet._pools:
		var middle: Vector3 = pool[0]
		for k in 5:
			var bearing := rng.randf() * TAU
			var east := middle.cross(Vector3(0.31, 0.2, 0.93)).normalized()
			var dir := planet.offset_dir(middle, east, middle.cross(east).normalized(),
					Vector2(cos(bearing), sin(bearing)) * rng.randf_range(0.5, float(pool[1]) - 2.4))
			var lily := Decor.lily(rng)
			lily.transform = Transform3D(planet.upright_basis(dir, planet.plaza_dir), dir * (Planet.WATER_LEVEL + 0.01))
			add_child(lily)


func _bush(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var leaf := Mat.pair(SNOW if rng.randf() < 0.5 else PINK)
	var flower := Mat.pair(PINK if leaf == Mat.pair(SNOW) else SNOW)
	var r := rng.randf_range(0.35, 0.6)
	Build.sphere(b, r, leaf, Vector3(0.0, r * 0.5, 0.0), Vector3(1.2, 0.85, 1.1), 10)
	Build.sphere(b, r * 0.65, leaf, Vector3(r * 0.85, r * 0.35, r * 0.2), Vector3(1.1, 0.8, 1.0), 8)
	for k in 7:
		var a := k * 2.4
		var up := rng.randf_range(0.2, 0.85)
		var out := sqrt(1.0 - up * up)
		Build.sphere(b, 0.055, flower, Vector3(cos(a) * out * r * 1.2, r * 0.5 + up * r * 0.85, sin(a) * out * r * 1.1), Vector3.ONE, 5)
	Build.bake(b)
	return b


func _stone(rng: RandomNumberGenerator) -> Node3D:
	var k := Node3D.new()
	var r := rng.randf_range(0.3, 0.7)
	Build.sphere(k, r, Mat.pair(STONE), Vector3(0.0, r * 0.3, 0.0), Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.6, 0.95), 1.0), 7)
	if rng.randf() < 0.4:
		Build.sphere(k, r * 0.6, Mat.pair(STONE), Vector3(0.0, r * 0.95, 0.0), Vector3(1.1, 0.6, 1.0), 7)
		Build.sphere(k, r * 0.34, Mat.pair(STONE), Vector3(0.02, r * 1.38, 0.0), Vector3(1.1, 0.7, 1.0), 6)
	Build.bake(k)
	return k


func _add_life() -> void:
	var life := Wildlife.new()
	# Herds of deer, white and brown.
	for at in [Vector2(-9.0, 19.0), Vector2(21.0, -20.0), Vector2(-24.0, -24.0), Vector2(17.0, 30.0)]:
		life.add_herd("deer", 2, [0, 1], village(at), 6.0)
		life.add_herd("doe", 2, [1, 0], village(at), 6.0)
		life.add_herd("fawn", 1, [1 if at.x > 0.0 else 0], village(at), 5.0)
	for at in [Vector2(-30.0, 14.0), Vector2(24.0, 22.0), Vector2(26.0, -8.0)]:
		life.add_herd("deer", 2, [0, 1], night(at), 6.0)
		life.add_herd("doe", 2, [0, 1], night(at), 6.0)
	life.add_herd("fox", 4, [1], Vector3.ZERO)
	life.add_herd("rabbit", 8, [2, 3, 2])
	life.add_herd("crane", 2, [0], village(POND_PLACE + Vector2(-6.4, 1.5)), 2.5)
	life.add_herd("crane", 2, [0], village(Vector2(34.0, 28.5)), 2.5)
	life.add_herd("bird", 9, [4, 5])  # (area elaimet2: white long-tailed ones and rosy ones)
	life.add_herd("butterfly", 12, [3, 1])
	life.add_herd("duck", 2, [2], village(POND_PLACE), 3.0)
	life.add_herd("duck", 2, [2, 1], village(Vector2(-36.0, 8.0)), 3.0)
	life.add_herd("frog", 3, [2, 0], village(POND_PLACE + Vector2(0.0, 6.6)), 2.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "sakura")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 5
	hidden.hide_thing("lucky_cat")
	hidden.hide_thing("wind_chime")
	hidden.hide_thing("paper_crane")
	hidden.hide_thing("daruma")
	hidden.hide_thing("teapot", village(TEAHOUSE_AT + Vector2(3.4, 1.2)))
	secrets = add_part(hidden, "Secrets")
	await rest()


## True if a big thing may stand at `dir`: not on the open places, the paths or
## the gates, and not by the water.
func is_free(dir: Vector3, from_day_plaza: float, _from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza or planet.bank_distance(dir) < 1.6:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE + 2.5:
		return false
	for place in _rest:
		if planet.arc(dir, place) < 6.5:
			return false
	if planet.arc(dir, glade()) < GLADE:
		return false
	return planet.path_distance(dir) > 2.1


func is_plantable(dir: Vector3, from_path: float) -> bool:
	return planet.bank_distance(dir) > 0.4 and planet.arc(dir, village(house_at)) > 5.2 and planet.path_distance(dir) > from_path \
			and planet.arc(dir, village(TEAHOUSE_AT)) > 3.4


func may_walk(dir: Vector3) -> bool:
	return planet.arc(dir, village(PAGODA_AT)) > 4.6 and planet.arc(dir, village(TEAHOUSE_AT)) > 3.6 and super(dir)
