extends "res://scripts/world.gd"
## Mars: red sand, craters and tall striped rocks, and two small moons in a
## peach-coloured sky. It pulls only weakly, so she jumps high and lands softly.
## Green and lilac martian kitties with glowing feelers live here in round
## houses with ears (mars_cats.gd). Bipsu's rover has lost its wheels, and it is
## dark in Verso's greenhouse: see mars_quest.gd.
##
## It is made with the same tools as the home planet (world.gd); only what is
## different is written here.

const Critter := preload("res://scripts/critter.gd")
const MarsQuest := preload("res://scripts/mars_quest.gd")
const MarsCats := preload("res://scripts/mars_cats.gd")
const DustDevils := preload("res://scripts/dust_devils.gd")
const Greenhouse := preload("res://scripts/greenhouse.gd")

## This planet's colours, each as [lit, shade].
const RUST := [Color("d98a63"), Color("a85f47")]
const DEEP := [Color("b0624a"), Color("7d4038")]
const STRIPE := [Color("f3c79b"), Color("cb9570")]
const MINT := [Color("8fdcb4"), Color("5fae8a")]
const LILAC := [Color("cdb2ea"), Color("9c80bd")]
const BLUSH := [Color("f7b6b0"), Color("cf8589")]
const GLOW := Color("a8f5dc")

## The fur of the martian kitties: [fur, belly, glow of the feelers].
const COATS := [
	[[Color("9fdc8c"), Color("69ab66")], [Color("e4f6c6"), Color("b9d59a")], Color("ffe98a")],
	[[Color("cdb2ea"), Color("9c80bd")], [Color("f3e6fb"), Color("cdb8dc")], Color("a8f5dc")],
	[[Color("8fd8d4"), Color("5ba5a6")], [Color("e2f8ee"), Color("b2d8cc")], Color("ffc4e2")],
	[[Color("c4e07c"), Color("93b052")], [Color("f5f8cc"), Color("cfd79a")], Color("ffb38a")],
]

const LANDING_AT := Vector2(0.0, 0.0)
const GREENHOUSE_AT := Vector2(0.0, -18.5)
const GARAGE_AT := Vector2(13.0, -8.0)
const STALL_AT := Vector2(-9.5, 4.0)
const DISH_AT := Vector2(18.5, 3.0)
## The kitties' round houses: [where, how big, colour].
const DOMES := [[Vector2(8.5, 9.0), 1.0, MINT], [Vector2(-4.0, 13.5), 1.15, LILAC], [Vector2(4.0, 17.5), 0.85, BLUSH], [Vector2(-13.5, 12.0), 0.9, STRIPE]]
const SPRING_AT := Vector2(25.0, -17.0)
const ARCH_AT := Vector2(-31.0, -17.0)
const TOWER_AT := Vector2(14.0, -43.0)
## The steps up the rock tower: [where from its middle, how wide, how high].
const TOWER_STEPS := [[Vector2(4.6, 1.2), 1.5, 1.9], [Vector2(3.4, -3.4), 1.4, 3.7], [Vector2(-1.6, -4.4), 1.4, 5.4], [Vector2(0.0, 0.0), 2.4, 7.2]]
## Craters by day and by night: [where, radius, how high the rim is].
const DAY_CRATERS := [[Vector2(30.0, 17.0), 9.0, 1.9], [Vector2(11.0, 43.0), 7.5, 1.6], [Vector2(46.0, -19.0), 6.5, 1.5], [Vector2(-18.0, -46.0), 6.5, 1.5], [Vector2(-39.0, 12.0), 6.0, 1.3]]
const NIGHT_CRATERS := [[Vector2(9.0, -11.0), 8.0, 1.8], [Vector2(-23.0, 13.0), 6.5, 1.5], [Vector2(-8.0, -36.0), 5.0, 1.1]]

const CURLS := 46
const SPIRES := 44
const CACTI := 46
const BOULDERS := 60
const TUFTS := 1500
const PEBBLES := 1700

## The two moons: [how big, how far from the middle of Mars, how fast it goes round (radians per second), has ears].
const MOONS := [[6.5, 112.0, 0.012, true], [3.4, 138.0, -0.007, false]]

## The greenhouse (greenhouse.gd), and the tops of the rocks in the tower.
var greenhouse: Greenhouse
var cats: Node3D
var tower_top := Vector3.ZERO

var _rest: Array = []  # open places: [where, how far round it is kept clear]
var _moons: Array[Node3D] = []
var _time := 100.0


func _init() -> void:
	title = "Mars"
	title_found = "Marsin"
	house_at = Vector2(-13.0, -9.5)
	# By day the sky is peach. Sunsets on Mars are blue, really!
	sky = {
		"day_horizon": Color("ffe6cb"), "day_zenith": Color("f7bd97"),
		"dusk_horizon": Color("a5cfea"), "dusk_zenith": Color("a77a92"),
		"night_horizon": Color("5a3850"), "night_zenith": Color("261a31"),
		"cloud_day": Color("fff3e2"), "cloud_day_under": Color("f5cfac"),
		"cloud_dusk": Color("d8e6f2"), "cloud_night": Color("694a62"),
		"sun_color": Color("fff8e8"), "star_color": Color("fff3df"),
		"space_edge": Color("d9805c"),
	}
	dusk_tint = Vector3(0.93, 0.86, 0.95)
	night_tint = Vector3(0.52, 0.44, 0.62)
	mote_color = Color("ffe3c0")
	no_landing_here = "Etsitään tasainen paikka kraaterien välistä…"


func _ready() -> void:
	_build_mars()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	_build_settlement(rng)
	await rest()
	_build_rocks(rng)
	await rest()
	await _build_plants(rng)
	await rest()
	_build_moons()
	await rest()
	await _add_life()
	await rest()
	cats = add_part(MarsCats.new(), "MarsCats")
	await rest()
	add_part(DustDevils.new(), "DustDevils")
	await rest()
	quest = add_part(MarsQuest.new(), "MarsQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/mars_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Miau-piip! Tervetuloa takaisin Marsiin!"


## The middles of the craters, first those by day.
func crater_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for crater in planet.craters:
		places.append(crater[0])
	return places


func _build_mars() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 31
	planet.hill_height = 3.4
	planet.pull = 0.4
	planet.flat_spots = [[planet.plaza_dir, 15.0], [village(house_at), House.SIZE + 1.0], [village(GREENHOUSE_AT), 6.5],
			[village(GARAGE_AT), 5.0], [village(TOWER_AT), 8.0], [village(ARCH_AT), 4.5]]
	for crater in DAY_CRATERS:
		planet.craters.append([village(crater[0]), crater[1], crater[2]])
	for crater in NIGHT_CRATERS:
		planet.craters.append([night(crater[0]), crater[1], crater[2]])
	for crater in planet.craters:
		planet.flat_spots.append([crater[0], float(crater[1]) * 0.8])
	planet.pond_radius = 0.0
	planet.extra_pools = [[village(SPRING_AT), 5.5, 1.5, "mars"]]
	add_child(planet)
	var hub := village(Vector2.ZERO)
	var pieces := [[hub, village(GREENHOUSE_AT + Vector2(0.0, 4.0))], [hub, village(GARAGE_AT * 0.75)], [hub, village(STALL_AT * 0.7)],
		[hub, village(house_at * 0.62)], [hub, village(DOMES[0][0] * 0.72)], [hub, village(DOMES[1][0] * 0.78)],
		# Round the workshop to the spring, round a house, and round the kiosk to the arch.
		[village(GARAGE_AT * 0.75), village(Vector2(15.5, -2.4))], [village(Vector2(15.5, -2.4)), village(Vector2(21.3, -7.6))],
		[village(Vector2(21.3, -7.6)), village(Vector2(22.3, -12.0))],
		[village(DOMES[0][0] * 0.72), village(Vector2(11.0, 4.6))], [village(Vector2(11.0, 4.6)), village(Vector2(19.0, 11.0))],
		[village(STALL_AT * 0.7), village(Vector2(-9.0, 0.3))], [village(Vector2(-9.0, 0.3)), village(Vector2(-18.0, 3.0))], [village(Vector2(-18.0, 3.0)), village(Vector2(-25.0, -9.0))],
		[village(Vector2(-25.0, -9.0)), village(ARCH_AT + Vector2(2.5, 4.0))]]
	planet.set_paths(pieces, [[hub, 4.0], [village(GARAGE_AT), 4.0], [village(GREENHOUSE_AT), 4.5]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", Color("e8a077"), Color("bd6f54")], ["clover", Color("f1b288"), Color("c98061")],
			["path", Color("fbdcb4"), Color("d9a981")], ["sand", Color("bfe8cf"), Color("86b89e")]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])
	var rims := PackedVector4Array()
	for crater in planet.craters:
		rims.append(Vector4(crater[0].x, crater[0].y, crater[0].z, crater[1]))
	ground.set_shader_parameter("crater_count", rims.size())
	rims.resize(8)
	ground.set_shader_parameter("craters", rims)
	for paint in [["floor", Color("c9805f"), Color("98594a")], ["rim", Color("fbd3a6"), Color("d5a17a")]]:
		ground.set_shader_parameter("crater_%s_lit" % paint[0], paint[1])
		ground.set_shader_parameter("crater_%s_shade" % paint[0], paint[2])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("63cfc4"))
	water.set_shader_parameter("water_shade", Color("3f9ea0"))
	water.set_shader_parameter("patch_color", Color("a5efd9"))
	water.set_shader_parameter("sparkle_color", Color("f4fff2"))


# ------------------------------------------------------------ the village

func _build_settlement(rng: RandomNumberGenerator) -> void:
	_rest = [[LANDING_AT, 7.5], [GREENHOUSE_AT, 7.5], [GARAGE_AT, 7.0], [STALL_AT, 4.5], [DISH_AT, 3.5], [ARCH_AT, 7.5], [TOWER_AT, 10.0]]
	for dome in DOMES:
		_rest.append([dome[0], 4.6])
	var hub := village(Vector2.ZERO)
	greenhouse = Greenhouse.new()
	greenhouse.name = "Greenhouse"
	stand(greenhouse, village(GREENHOUSE_AT), hub)
	stand(_garage(), village(GARAGE_AT), hub)
	stand(_dish(), village(DISH_AT), village(Vector2(30.0, -30.0)))
	var stall := Shop.new()
	stall.kind = "mars"
	stand(stall, village(STALL_AT), hub)
	stall.keeper.look_target = player
	shops["mars"] = stall
	for dome in DOMES:
		stand(_dome_house(dome[2], rng), village(dome[0]), hub)
		get_child(-1).scale = Vector3.ONE * float(dome[1])
	for at in [Vector2(-6.0, -2.2), Vector2(5.0, -4.4), Vector2(5.6, 3.6), Vector2(-4.6, 5.2), Vector2(2.6, -10.2), Vector2(-2.6, -10.2)]:
		stand(_glow_post(), village(at), hub)
	# Solar panels behind the garage.
	for k in 3:
		stand(_solar_panel(), village(GARAGE_AT + Vector2(6.0 - k * 2.6, -5.0 - k * 0.8)), village(Vector2(30.0, 30.0)))
		_rest.append([GARAGE_AT + Vector2(6.0 - k * 2.6, -5.0 - k * 0.8), 2.2])


## A round white house with a coloured roof, two ears and round windows.
func _dome_house(paint: Array, rng: RandomNumberGenerator) -> Node3D:
	var d := Node3D.new()
	var wall := Mat.pair(Pal.WHITE)
	var roof := Mat.pair(paint)
	var light := Mat.glow(Color("ffe9b0"))
	Build.cylinder(d, 2.25, 2.4, 1.5, wall, Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 22)
	Build.sphere(d, 2.3, roof, Vector3(0.0, 1.1, 0.0), Vector3(1.0, 0.82, 1.0), 22)
	Build.torus(d, 2.12, 2.42, wall, Vector3(0.0, 1.14, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.cylinder(d, 0.0, 0.62, 1.15, roof, Vector3(1.15 * side, 3.05, 0.0), Vector3(0.0, 0.0, -24.0 * side), 4)
		Build.cylinder(d, 0.0, 0.36, 0.7, Mat.pair(Pal.PINK), Vector3(1.11 * side, 3.0, -0.26), Vector3(0.0, 0.0, -24.0 * side), 4)
		# Round windows, like a pair of eyes.
		Build.sphere(d, 0.36, wall, Vector3(0.98 * side, 1.72, -1.79), Vector3(1.0, 1.0, 0.5), 14)
		Build.sphere(d, 0.28, light, Vector3(0.98 * side, 1.72, -1.9), Vector3(1.0, 1.0, 0.5), 14)
	# A round door with a little step.
	Build.cylinder(d, 0.78, 0.78, 0.5, wall, Vector3(0.0, 0.78, -2.18), Vector3(90.0, 0.0, 0.0), 18)
	Build.cylinder(d, 0.62, 0.62, 0.54, Mat.pair(Pal.WOOD), Vector3(0.0, 0.76, -2.2), Vector3(90.0, 0.0, 0.0), 18)
	Build.sphere(d, 0.06, Mat.glow(Pal.GOLD), Vector3(0.36, 0.74, -2.5), Vector3.ONE, 7)
	Build.box(d, Vector3(1.3, 0.3, 0.6), Mat.pair(STRIPE), Vector3(0.0, -0.05, -2.6))
	# An aerial, bent a little differently on each.
	var bend := rng.randf_range(-0.4, 0.4)
	Critter.stick(d, Vector3(0.0, 2.9, 0.4), Vector3(bend * 0.5, 3.9, 0.45), 0.05, 0.04, Mat.pair(Pal.GREY))
	Critter.stick(d, Vector3(bend * 0.5, 3.9, 0.45), Vector3(bend * 1.6, 4.5, 0.4), 0.04, 0.03, Mat.pair(Pal.GREY))
	Build.sphere(d, 0.13, Mat.glow(GLOW), Vector3(bend * 1.6, 4.55, 0.4), Vector3.ONE, 9)
	Build.bake(d)
	_solid_ball(d, 2.45, Vector3(0.0, 0.6, 0.0))
	_solid_ball(d, 0.8, Vector3(0.0, 0.65, -2.05))
	return d


## Half a barrel lying on its side, open in front: Bipsu's workshop.
func _garage() -> Node3D:
	var g := Node3D.new()
	var tin := Mat.pair(Pal.GREY)
	var trim := Mat.pair(MINT)
	var ribs := 9
	for k in ribs:
		var a := PI * (k + 0.5) / ribs
		var slab := Build.box(g, Vector3(1.16, 0.12, 4.2), tin if k % 2 == 0 else Mat.pair(Pal.WHITE), Vector3(cos(a) * 3.1, sin(a) * 3.0 - 0.1, 2.0))
		slab.rotation = Vector3(0.0, 0.0, a - PI * 0.5)
		Decor.solid_box(g, Vector3(1.16, 0.16, 4.2), Vector3.ZERO)
		(g.get_child(-1) as Node3D).transform = slab.transform
		var edge := Build.box(g, Vector3(1.2, 0.2, 0.2), trim, Vector3(cos(a) * 3.15, sin(a) * 3.05 - 0.1, -0.1))
		edge.rotation = slab.rotation
	# The back wall, a workbench with tools, and a round lamp.
	Build.cylinder(g, 3.1, 3.1, 0.14, Mat.pair(STRIPE), Vector3(0.0, 0.0, 4.0), Vector3(90.0, 0.0, 0.0), 26)
	Decor.solid_box(g, Vector3(6.0, 5.6, 0.3), Vector3(0.0, 0.0, 4.0))
	var wood := Mat.pair(Pal.WOOD)
	Build.box(g, Vector3(3.4, 0.1, 0.8), wood, Vector3(0.0, 0.86, 3.45))
	for x: float in [-1.5, 1.5]:
		Build.box(g, Vector3(0.12, 0.9, 0.6), wood, Vector3(x, 0.42, 3.45))
	Decor.solid_box(g, Vector3(3.4, 0.9, 0.8), Vector3(0.0, 0.45, 3.45))
	Build.box(g, Vector3(0.6, 0.26, 0.34), Mat.pair(Pal.RED), Vector3(-1.1, 1.04, 3.45))
	for k in 4:
		Build.cylinder(g, 0.02, 0.02, 0.4, Mat.pair(Pal.GREY), Vector3(-0.1 + k * 0.28, 1.75, 3.88), Vector3(0.0, 0.0, 20.0 - k * 14.0), 5)
		Build.torus(g, 0.04, 0.08, [Mat.pair(Pal.RED), trim, Mat.pair(Pal.YELLOW), Mat.pair(Pal.DENIM)][k], Vector3(-0.1 + k * 0.28, 1.97, 3.88), Vector3(90.0, 0.0, 0.0))
	Build.sphere(g, 0.2, Mat.glow(Color("ffe9b0")), Vector3(0.0, 2.55, 1.6), Vector3.ONE, 10)
	# Ears on the front edge, and a sign with a wheel on it.
	for side: float in [-1.0, 1.0]:
		Build.cylinder(g, 0.0, 0.5, 0.95, trim, Vector3(1.6 * side, 3.05, -0.1), Vector3(0.0, 0.0, -28.0 * side), 4)
	Build.torus(g, 0.22, 0.46, Mat.pair(Pal.DARK), Vector3(0.0, 3.3, -0.2), Vector3(90.0, 0.0, 0.0))
	Build.sphere(g, 0.2, Mat.pair(Pal.YELLOW), Vector3(0.0, 3.3, -0.2), Vector3(1.0, 1.0, 0.4), 9)
	Build.bake(g)
	return g


## A radio dish that listens to the stars.
func _dish() -> Node3D:
	var d := Node3D.new()
	var white := Mat.pair(Pal.WHITE)
	for k in 3:
		var a := k * TAU / 3.0
		Critter.stick(d, Vector3(cos(a) * 0.9, -0.2, sin(a) * 0.9), Vector3(0.0, 1.7, 0.0), 0.07, 0.06, Mat.pair(Pal.GREY))
	Build.sphere(d, 0.22, Mat.pair(MINT), Vector3(0.0, 1.75, 0.0), Vector3.ONE, 10)
	var bowl := Build.pivot(d, Vector3(0.0, 1.95, 0.0), Vector3(-42.0, 0.0, 0.0))
	Build.cylinder(bowl, 1.5, 0.35, 0.55, white, Vector3(0.0, 0.35, 0.0), Vector3.ZERO, 22)
	Build.cylinder(bowl, 1.36, 1.0, 0.1, Mat.pair(STRIPE), Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 22)
	Critter.stick(bowl, Vector3(0.0, 0.55, 0.0), Vector3(0.0, 1.5, 0.0), 0.04, 0.03, Mat.pair(Pal.GREY))
	Build.sphere(bowl, 0.13, Mat.glow(Color("ff9d8a")), Vector3(0.0, 1.55, 0.0), Vector3.ONE, 9)
	Build.bake(d)
	Decor.solid_cylinder(d, 0.8, 2.2)
	return d


func _solar_panel() -> Node3D:
	var p := Node3D.new()
	Build.cylinder(p, 0.06, 0.08, 1.0, Mat.pair(Pal.GREY), Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 7)
	var board := Build.pivot(p, Vector3(0.0, 0.95, 0.0), Vector3(-38.0, 0.0, 0.0))
	Build.box(board, Vector3(1.9, 0.07, 1.15), Mat.pair(Pal.WHITE))
	for x in 3:
		for y in 2:
			Build.box(board, Vector3(0.56, 0.03, 0.48), Mat.cel(Color("4a78b0"), Color("345a8a")), Vector3(-0.61 + x * 0.61, 0.045, -0.27 + y * 0.54))
	Build.bake(p)
	Decor.solid_box(p, Vector3(1.8, 1.4, 0.9), Vector3(0.0, 0.6, 0.0))
	return p


## A lamp post: a bent stalk with a glowing ball, like a feeler.
func _glow_post() -> Node3D:
	var l := Node3D.new()
	var stalk := Mat.pair(MINT)
	Critter.stick(l, Vector3(0.0, -0.1, 0.0), Vector3(0.0, 1.5, 0.0), 0.07, 0.05, stalk)
	Critter.stick(l, Vector3(0.0, 1.5, 0.0), Vector3(0.0, 2.1, -0.28), 0.05, 0.04, stalk)
	Build.sphere(l, 0.17, Mat.glow(Color("ffe9b0")), Vector3(0.0, 2.2, -0.34), Vector3.ONE, 10)
	Build.bake(l)
	Critter.halo(l, Color("ffe9b0"), Vector3(0.0, 2.2, -0.34), 1.0)
	Decor.solid_cylinder(l, 0.09, 2.0)
	return l


# ------------------------------------------------------------ rocks

func _build_rocks(rng: RandomNumberGenerator) -> void:
	# The tower: steps to hop up, one after the other.
	for k in TOWER_STEPS.size():
		var step: Array = TOWER_STEPS[k]
		var dir := village(TOWER_AT + step[0])
		var rock := _column(step[1], step[2], k)
		rock.transform = Transform3D(planet.upright_basis(dir, planet.plaza_dir), dir * Planet.RADIUS)
		Build.bake(rock, true)
		add_child(rock)
		_things.append(dir)
		if k == TOWER_STEPS.size() - 1:
			tower_top = dir * (Planet.RADIUS + float(step[2]))
	stand(_arch(), village(ARCH_AT), village(ARCH_AT + Vector2(4.0, 6.0)))
	for k in 5:
		# Animals go round its legs.
		_things.append(village(ARCH_AT + Vector2(-2.6 + k * 1.3, 0.0)))
	# The rocks that Pikku-Piip hides behind.
	for k in MarsQuest.HIDING.size():
		var dir := village(MarsQuest.HIDING[k])
		var rock := _column(1.0, 1.15, k)
		Build.bake(rock, true)
		stand(rock, dir, planet.plaza_dir)
		_things.append(dir)


## A flat-topped rock in stripes, standing 0.6 m down in the ground.
func _column(radius: float, height: float, variety: int) -> Node3D:
	var c := Node3D.new()
	var at := -0.6
	var k := variety
	while at < height - 0.01:
		var thick := minf(0.75 if k % 2 == 0 else 0.45, height - at)
		if height - at - thick < 0.2:
			thick = height - at
		var wide := radius * (1.0 + (0.1 if k % 2 == 0 else 0.0) - 0.02 * at)
		Build.cylinder(c, wide * 0.97, wide, thick, Mat.pair([RUST, STRIPE, DEEP, STRIPE][k % 4]), Vector3(0.0, at + thick * 0.5, 0.0), Vector3(0.0, k * 23.0, 0.0), 11)
		at += thick
		k += 1
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var solid := CylinderShape3D.new()
	solid.radius = radius * 1.0
	solid.height = height + 0.6
	shape.shape = solid
	shape.position = Vector3(0.0, height * 0.5 - 0.3, 0.0)
	body.add_child(shape)
	c.add_child(body)
	return c


## A natural bridge of rock, high and wide enough to drive under.
func _arch() -> Node3D:
	var a := Node3D.new()
	var from := Vector3(-3.3, -0.6, 0.0)
	var pieces := 9
	for k in pieces:
		var t := PI * (1.0 - float(k + 1) / pieces)
		var to := Vector3(cos(t) * 3.3, sin(t) * 4.6 - 0.6, sin(t * 2.0) * 0.35)
		var thick := lerpf(1.25, 0.8, sin(t))
		Critter.stick(a, from, to + (to - from) * 0.12, thick, thick * 0.94, Mat.pair([RUST, DEEP, STRIPE][k % 3]))
		Build.sphere(a, thick * 0.93, Mat.pair([RUST, DEEP, STRIPE][k % 3]), to, Vector3.ONE, 9)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var solid := CapsuleShape3D.new()
		solid.radius = thick * 0.92
		solid.height = from.distance_to(to) + thick * 1.84
		shape.shape = solid
		shape.position = (from + to) * 0.5
		shape.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized())) if (to - from).normalized().y > -0.99 else Basis.from_euler(Vector3(PI, 0.0, 0.0))
		body.add_child(shape)
		a.add_child(body)
		from = to
	Build.bake(a)
	return a


func _solid_ball(parent: Node3D, radius: float, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	shape.shape = ball
	shape.position = at
	body.add_child(shape)
	parent.add_child(body)


## A pointed striped rock, taller than she is.
func _spire(rng: RandomNumberGenerator) -> Node3D:
	var s := Node3D.new()
	var at := -0.4
	var tall := rng.randf_range(2.6, 4.6)
	var wide := rng.randf_range(0.7, 1.05)
	var k := rng.randi() % 3
	while at < tall:
		var thick := rng.randf_range(0.45, 0.8)
		var low := wide * (1.0 - 0.72 * maxf(at, 0.0) / tall)
		Build.cylinder(s, low * 0.84, low, thick, Mat.pair([RUST, STRIPE, DEEP][k % 3]),
				Vector3(sin(at * 1.3) * 0.12, at + thick * 0.5, cos(at * 1.1) * 0.1), Vector3(0.0, k * 31.0, 0.0), 9)
		at += thick
		k += 1
	Build.sphere(s, wide * 0.3, Mat.pair(DEEP), Vector3(sin(at * 1.3) * 0.12, at, cos(at * 1.1) * 0.1), Vector3.ONE, 8)
	Build.bake(s)
	Decor.solid_cylinder(s, wide * 0.8, tall + 0.2)
	return s


func _boulder(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var r := rng.randf_range(0.3, 0.85)
	var paint := Mat.pair([RUST, DEEP, RUST, STRIPE][rng.randi() % 4])
	Build.sphere(b, r, paint, Vector3(0.0, r * 0.35, 0.0), Vector3(rng.randf_range(1.0, 1.35), rng.randf_range(0.7, 1.0), 1.0), 7)
	if rng.randf() < 0.5:
		Build.sphere(b, r * 0.55, paint, Vector3(r * 0.95, r * 0.2, r * 0.3), Vector3(1.1, 0.8, 1.0), 7)
	Build.bake(b)
	if r > 0.45:
		_solid_ball(b, r * 0.95, Vector3(0.0, r * 0.3, 0.0))
	return b


# ------------------------------------------------------------ plants

func _build_plants(rng: RandomNumberGenerator) -> void:
	await _sprinkle(SPIRES, rng, func() -> Node3D: return _spire(rng), 17.0, 5.5, true)
	await rest()
	await _sprinkle(CURLS, rng, func() -> Node3D: return _curl(rng), 12.0, 4.5, true)
	await rest()
	await _sprinkle(CACTI, rng, func() -> Node3D: return _cactus(rng), 9.0, 3.5, false)
	await rest()
	await _sprinkle(BOULDERS, rng, func() -> Node3D: return _boulder(rng), 9.0, 3.0, false)
	await rest()
	var tuft_spots := _spots(TUFTS, rng, 0.0, 0.8)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("f6cf9a"), Color("cf9560")))
	await rest()
	var pebble := SphereMesh.new()
	pebble.radius = 0.09
	pebble.height = 0.1
	pebble.radial_segments = 6
	pebble.rings = 3
	for paint in [DEEP, STRIPE]:
		_carpet(pebble, Mat.pair(paint), _spots(PEBBLES / 2, rng, 0.0, 0.2), 0.01)
		await rest()
	# Little lights that grow in the sand, most of them round the spring.
	var bud := SphereMesh.new()
	bud.radius = 0.055
	bud.height = 0.13
	bud.radial_segments = 6
	bud.rings = 4
	var buds := _spots(420, rng, 0.0, 1.0)
	for k in 160:
		var bearing := rng.randf() * TAU
		var dir := village(SPRING_AT + Vector2(cos(bearing), sin(bearing)) * rng.randf_range(5.6, 9.5))
		if is_plantable(dir, 0.4):
			buds.append([dir, rng.randf_range(0.8, 1.6), bearing])
	_carpet(bud, Mat.glow(GLOW), buds, 0.06)
	await rest()


## A mint-green plant that curls up at the top like a fern, with a glowing bud.
func _curl(rng: RandomNumberGenerator) -> Node3D:
	var c := Node3D.new()
	var paint: Array = [MINT, MINT, LILAC][rng.randi() % 3]
	var stalk := Mat.pair(paint)
	var stems := 1 if rng.randf() < 0.6 else 2
	for n in stems:
		var turn := Build.pivot(c, Vector3.ZERO, Vector3(0.0, n * 160.0 + rng.randf() * 40.0, 0.0))
		var size := rng.randf_range(0.85, 1.25) * (1.0 - n * 0.35)
		var at := Vector3(0.0, -0.2, 0.0)
		var lean := 0.0
		var pieces := 15
		for k in pieces:
			# Straight at first, then tighter and tighter round.
			lean += 0.03 if k < 5 else 0.42 + 0.045 * (k - 5)
			var long := (0.46 if k < 5 else 0.34 - 0.015 * (k - 5)) * size
			var to := at + Vector3(sin(lean), cos(lean), 0.0) * long
			var thick := lerpf(0.17, 0.06, float(k) / pieces) * size
			Critter.stick(turn, at, to, thick, thick * 0.93, stalk)
			Build.sphere(turn, thick * 0.93, stalk, to, Vector3.ONE, 7)
			at = to
		Build.sphere(turn, 0.17 * size, Mat.glow(Color("fff0b0")), at, Vector3.ONE, 9)
		for side: float in [-1.0, 1.0]:
			Build.sphere(turn, 0.4 * size, stalk, Vector3(0.3 * side, 0.08, 0.1 * side) * size, Vector3(1.2, 0.3, 0.6), 9)
	Build.bake(c)
	Decor.solid_cylinder(c, 0.2, 2.2)
	return c


## A round cactus with a flower on top.
func _cactus(rng: RandomNumberGenerator) -> Node3D:
	var c := Node3D.new()
	var skin := Mat.pair(MINT if rng.randf() < 0.65 else Pal.LEAF)
	var petal := Mat.pair([BLUSH, Pal.ROSE, Pal.YELLOW][rng.randi() % 3])
	var r := rng.randf_range(0.28, 0.5)
	Build.sphere(c, r, skin, Vector3(0.0, r * 0.75, 0.0), Vector3(1.0, 0.95, 1.0), 12)
	for k in 8:
		# Ridges from top to bottom.
		var a := k * TAU / 8.0
		Build.sphere(c, r * 0.3, skin, Vector3(cos(a) * r * 0.82, r * 0.75, sin(a) * r * 0.82), Vector3(0.8, 2.3, 0.8), 6)
	if rng.randf() < 0.5:
		Build.sphere(c, r * 0.55, skin, Vector3(r * 1.1, r * 0.5, r * 0.3), Vector3.ONE, 9)
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(c, r * 0.22, petal, Vector3(cos(a) * r * 0.22, r * 1.72, sin(a) * r * 0.22), Vector3(1.2, 0.5, 1.2), 7)
	Build.sphere(c, r * 0.14, Mat.glow(Pal.GOLD), Vector3(0.0, r * 1.8, 0.0), Vector3.ONE, 6)
	Build.bake(c)
	Decor.solid_cylinder(c, r * 0.95, r * 1.9)
	return c


# ------------------------------------------------------------ the moons

func _build_moons() -> void:
	for moon in MOONS:
		var size: float = moon[0]
		var m := Node3D.new()
		var dust := Mat.cel(Color("e9d3bd"), Color("b3968c"), false)
		var dent := Mat.cel(Color("cfae9a"), Color("9a7c78"), false)
		Build.sphere(m, size, dust, Vector3.ZERO, Vector3(1.15, 0.95, 1.0), 20)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5 + int(size)
		for k in 11:
			var way := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			if moon[3] and way.y < -0.2 and absf(way.x) < 0.6:
				continue  # its face is there
			Build.sphere(m, size * rng.randf_range(0.12, 0.26), dent, way * Vector3(1.15, 0.95, 1.0) * size * 0.93, Vector3.ONE, 9)
		if moon[3]:
			# The bigger one looks like a sleeping cat, seen from below.
			var ink := Mat.glow(Color("6b4a4a"))
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, size * 0.34, size * 0.62, dust, Vector3(0.75 * side, 0.1, 0.95) * size, Vector3(72.0, 0.0, 28.0 * side), 5)
				for k in 5:
					# A closed eye: an arc of dots.
					var a := lerpf(-1.0, 1.0, k / 4.0)
					Build.sphere(m, size * 0.045, ink, Vector3(0.38 * side + a * 0.15, -0.9, 0.08 + (1.0 - a * a) * -0.09) * size, Vector3.ONE, 6)
			Build.sphere(m, size * 0.07, Mat.cel(Color("f0a5a5"), Color("cc7f86"), false), Vector3(0.0, -0.95, -0.14) * size, Vector3(1.4, 1.0, 0.9), 8)
		Build.bake(m)
		Build.no_shadows(m)
		add_child(m)
		_moons.append(m)
	_turn_moons()


func _process(delta: float) -> void:
	_time += delta
	_turn_moons()


func _turn_moons() -> void:
	for i in _moons.size():
		var a: float = _time * float(MOONS[i][2]) + 0.35 + i * 2.1
		# Round and round, high over the village now and then.
		var tip := Vector3(0.5 - i * 0.9, 0.15, 1.0).normalized()
		var out := (Vector3.UP - tip * tip.y).normalized()
		var way := out * cos(a) + tip.cross(out) * sin(a)
		_moons[i].transform = Transform3D(Basis.looking_at(tip, way), way * float(MOONS[i][1]))


## The rocket slides round the moons.
func push_out(at: Vector3) -> Vector3:
	for i in _moons.size():
		var away := at - _moons[i].position
		var near := float(MOONS[i][0]) * 1.2 + 4.0
		if away.length() < near and away.length() > 0.01:
			return away.normalized() * (near - away.length())
	return Vector3.ZERO


# ------------------------------------------------------------ life

func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("snail", 5, [1, 0])
	life.add_herd("butterfly", 9, [1, 3], village(SPRING_AT), 9.0)
	life.add_herd("butterfly", 7, [3, 1])
	life.add_herd("jelly", 9, [0, 1])
	life.add_herd("turtle", 3, [0], village(SPRING_AT + Vector2(-7.0, 2.0)), 2.5)
	life.add_herd("frog", 4, [1, 2], village(SPRING_AT + Vector2(3.0, 7.0)), 2.0)
	life.add_herd("ladybug", 6, [0, 1])
	life.add_herd("rabbit", 4, [3, 2], village(Vector2(-27.0, 24.0)), 5.0)
	life.add_herd("hedgehog", 3, [0], night(Vector2(20.0, 6.0)), 6.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "mars")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 6
	hidden.hide_thing("yarn", village(Vector2(-7.2, 17.6)))
	hidden.hide_thing("paw_flag", night(Vector2(0.0, 12.0)))
	hidden.hide_thing("old_probe", village(Vector2(44.0, 12.0)))
	hidden.hide_thing("helmet")
	hidden.hide_thing("paw_stone")
	secrets = add_part(hidden, "Secrets")
	await rest()


## The rocket comes down between the craters or on the flat floor of one, but not on the slopes.
func may_land(dir: Vector3) -> bool:
	for crater in planet.craters:
		var out: float = planet.arc(dir, crater[0]) / float(crater[1])
		if out > 0.35 and out < 1.6:
			return false
	return true


## True if a big thing may stand at `dir`: not in the village, the craters or
## the open places, not on a path, and not by the water.
func is_free(dir: Vector3, from_day_plaza: float, _from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza or planet.bank_distance(dir) < 1.6:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE + 2.5:
		return false
	for place in _rest:
		if planet.arc(dir, village(place[0])) < place[1]:
			return false
	for crater in planet.craters:
		if planet.arc(dir, crater[0]) < float(crater[1]) * 1.25:
			return false
	for at in MarsQuest.HIDING:
		if planet.arc(dir, village(at)) < 4.0:
			return false
	return planet.path_distance(dir) > 2.1


func is_plantable(dir: Vector3, from_path: float) -> bool:
	if planet.bank_distance(dir) < 0.4 or planet.path_distance(dir) < from_path:
		return false
	if planet.arc(dir, village(house_at)) < 5.2 or planet.arc(dir, village(GREENHOUSE_AT)) < 5.2 or planet.arc(dir, village(GARAGE_AT)) < 5.0:
		return false
	return true


func may_walk(dir: Vector3) -> bool:
	for place in _rest:
		# Round the houses, but right across the landing place.
		if place[0] != LANDING_AT and planet.arc(dir, village(place[0])) < float(place[1]) - 1.6:
			return false
	return super(dir)
