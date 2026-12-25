extends "res://scripts/world.gd"
## The maze planet (Sokkeloplaneetta): a garden to land in, and all the rest of
## the planet is one giant hedge maze (maze.gd has the plan, hedges.gd the
## hedges). In its heart, on the far side, a little hedgehog is hiding
## (maze_quest.gd).
##
## The sun stands high wherever she walks, so that no passage is dark.

const Critter := preload("res://scripts/critter.gd")
const Maze := preload("res://scripts/maze.gd")
const Hedges := preload("res://scripts/hedges.gd")
const MazeQuest := preload("res://scripts/maze_quest.gd")

const LEAF := [Color("4c9a62"), Color("2c7250")]
const LIGHT_LEAF := [Color("7fc474"), Color("4f9a5c")]
const STONE := [Color("e9e2d2"), Color("bdb29c")]
const ROSE := [Color("f58fa8"), Color("cf5f80")]
const RED_ROSE := [Color("e03a46"), Color("a82038")]
const YELLOW_ROSE := [Color("ffd75a"), Color("dca332")]

## Places in the garden, in metres from its middle. The gate of the maze is in the north.
const LANDING_AT := Vector2(0.0, 8.0)
const FOUNTAIN_AT := Vector2(0.0, -6.0)
const POND_PLACE := Vector2(15.5, 4.0)
const TEA_AT := Vector2(9.0, -11.5)
const SIIRI_AT := Vector2(3.6, -21.6)
## How far the garden reaches.
const GARDEN := 28.0
## How hard the big flower in the heart of the maze throws her up.
const FLOWER_BOUNCE := 2.25
## Looking down at this slope (a minus angle) she sees over the nearest hedge.
const MAZE_PITCH := deg_to_rad(-34.0)

var maze: Maze
var hedges: Hedges
var _flower: StaticBody3D  # the big one that throws her up

var _rest: Array[Vector3] = []  # open places: nothing grows here
var _was_inside := false
var _tipping := 0.0


func _init() -> void:
	title = "Sokkeloplaneetta"
	house_at = Vector2(-14.5, 3.0)
	house_faces = Vector2(0.0, 2.0)
	var horizon := Color("f2f8e2")
	var high := Color("a9dcd8")
	sky = {
		"day_horizon": horizon, "day_zenith": high, "dusk_horizon": horizon, "dusk_zenith": high,
		"night_horizon": horizon, "night_zenith": high,
		"cloud_day": Color("ffffff"), "cloud_day_under": Color("d8ece4"), "cloud_dusk": Color("ffffff"), "cloud_night": Color("ffffff"),
		"sun_color": Color("fffbe6"), "star_color": Pal.LEMON, "space_edge": Color("6fb3c4"),
	}
	always = 1.0
	sun_slope = deg_to_rad(58.0)
	mote_color = Color("fff3b0")
	no_landing_here = "Sokkeloon ei voi laskeutua. Lennetään puutarhaan!"


func _ready() -> void:
	_build_ground()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	hedges = Hedges.new()
	hedges.name = "Hedges"
	hedges.planet = planet
	hedges.maze = maze
	add_child(hedges)
	await rest()
	await _build_garden(rng)
	await rest()
	_build_heart(rng)
	await rest()
	_build_topiary(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(MazeQuest.new(), "MazeQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/maze_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


## The maze has been solved: from now on she may fly and jump over the hedges, and
## the big flower throws her high enough for it.
func open_sky() -> void:
	hedges.open_sky()
	_flower.set_meta("bounce", FLOWER_BOUNCE)


func hello() -> String:
	return "Tervetuloa takaisin Sokkeloplaneetalle!"


func may_land(dir: Vector3) -> bool:
	return planet.arc(dir, planet.plaza_dir) < GARDEN - 5.0


func nearest_land(dir: Vector3) -> Vector3:
	if may_land(dir):
		return dir
	var aside := dir - planet.plaza_dir * dir.dot(planet.plaza_dir)
	if aside.length() < 0.01:
		return rocket_home()
	return (planet.plaza_dir + aside.normalized() * tan(15.0 / planet.ground_radius)).normalized()


## With the jetpack there would be nothing to look for: not before the maze is solved.
func may_fly() -> bool:
	return quest == null or quest.solved()


func why_no_flying() -> String:
	return "Sokkelossa ei voi vielä lentää. Etsi ensin Nappi!"


func may_walk(dir: Vector3) -> bool:
	if planet.arc(dir, planet.plaza_dir) > GARDEN - 1.0 and not maze.in_passage(dir):
		return false
	return super(dir)


## True if a big thing may stand at `dir`: only in the garden, and off its open places.
func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	var away: float = planet.arc(dir, planet.plaza_dir)
	if away < from_day_plaza or away > GARDEN - 2.6 or planet.bank_distance(dir) < 1.2:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE + 1.5:
		return false
	for place in _rest:
		if planet.arc(dir, place) < 4.0:
			return false
	return planet.path_distance(dir) > from_path


func _build_ground() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 12
	planet.hill_height = 1.5
	planet.flat_spots = [[planet.plaza_dir, 24.0], [-planet.plaza_dir, 9.0]]
	planet.pond_radius = 0.0
	planet.extra_pools = [[village(POND_PLACE), 5.4, 1.5, "pond"]]
	add_child(planet)
	maze = Maze.new(planet.ground_radius, PI * 0.5)
	maze.middle = -planet.plaza_dir
	maze.east = planet.plaza_east
	maze.south = -planet.plaza_south
	var hub := village(FOUNTAIN_AT)
	var pieces := [[village(LANDING_AT), hub], [hub, maze.gate()], [hub, village(house_at * 0.72 + Vector2(1.0, -0.6))], [hub, village(TEA_AT * 0.8)],
			[village(LANDING_AT), village(POND_PLACE * 0.62)]]
	# (The floor of the maze is one big round plaza. Its size is measured straight through the planet.)
	var whole := 2.0 * planet.ground_radius * sin((maze.edge() - 0.6) / (2.0 * planet.ground_radius))
	planet.set_paths(pieces, [[village(LANDING_AT), 3.6], [hub, 4.6], [-planet.plaza_dir, whole]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", Color("a5d67c"), Color("6fb067")], ["clover", Color("8fca70"), Color("5d9f60")],
			["path", Color("f3e6c4"), Color("d3bf95")], ["sand", Color("f3e6c4"), Color("d3bf95")]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("58bfc0"))
	water.set_shader_parameter("water_shade", Color("3c98a2"))
	water.set_shader_parameter("patch_color", Color("8fdcd2"))


# ------------------------------------------------------------ the garden

func _build_garden(rng: RandomNumberGenerator) -> void:
	_rest = [village(LANDING_AT), village(FOUNTAIN_AT), village(TEA_AT), village(SIIRI_AT), village(Vector2(0.0, -24.0))]
	stand(_fountain(), village(FOUNTAIN_AT), village(LANDING_AT))
	stand(_tea_table(), village(TEA_AT), village(FOUNTAIN_AT))
	stand(_gate(), maze.gate(), village(Vector2.ZERO))
	# Low hedges with balls on their ends lead to the gate.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var at := Vector2(2.9 * side, -13.4 - k * 3.1)
			stand(_low_hedge(), village(at), village(Vector2(0.0, at.y)))
	for spot in [Vector2(-5.6, -7.5), Vector2(5.6, -4.5), Vector2(-5.0, -3.2), Vector2(4.6, 11.0), Vector2(-4.6, 11.4), Vector2(-8.6, -13.5), Vector2(-5.2, -20.0), Vector2(9.5, 13.5), Vector2(-9.0, 15.0)]:
		stand(_flower_bed(rng), village(spot), village(FOUNTAIN_AT))
		_things.append(village(spot))
	for entry in [["cat", Vector2(-6.8, 9.6)], ["rabbit", Vector2(6.6, 4.4)], ["duck", Vector2(9.5, 9.5)]]:
		var figure := topiary(entry[0])
		Decor.solid_cylinder(figure, 0.7, 2.0)
		stand(figure, village(entry[1]), village(LANDING_AT))
		_things.append(village(entry[1]))
	await _sprinkle(15, rng, func() -> Node3D: return _rose_tree(rng), 12.0, 4.5, true)
	await rest()
	await _sprinkle(16, rng, func() -> Node3D: return _bush(rng), 9.0, 3.0, false)
	await rest()
	var tuft_spots := _garden_spots(900, rng)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("8dc96b"), Color("559a58")))
	await rest()
	var flower := SphereMesh.new()
	flower.radius = 0.07
	flower.height = 0.09
	flower.radial_segments = 6
	flower.rings = 3
	for pair in [ROSE, YELLOW_ROSE, STONE]:
		_carpet(flower, Mat.pair(pair), _garden_spots(180, rng), 0.12)
		await rest()


## Spots for small plants on the lawn, as _spots() gives them.
func _garden_spots(tries: int, rng: RandomNumberGenerator) -> Array:
	var spots := []
	for k in tries:
		var bearing := rng.randf() * TAU
		var dir := village(Vector2(cos(bearing), sin(bearing)) * sqrt(rng.randf()) * (GARDEN - 0.8))
		if is_plantable(dir, 0.6) and planet.arc(dir, village(house_at)) > 4.5:
			spots.append([dir, rng.randf_range(0.8, 1.35), rng.randf() * TAU])
	return spots


func _fountain() -> Node3D:
	var f := Node3D.new()
	var stone := Mat.pair(STONE)
	var water := Mat.cel(Color("6fd0d0"), Color("46a5ae"))
	Build.lathe(f, [Vector3(1.95, 0.5, 0.0), Vector3(2.2, 0.5, 0.0), Vector3(2.25, 0.36, 0.0), Vector3(2.1, 0.2, 0.0), Vector3(2.3, -0.3, 0.0)], stone, Vector3.ZERO, Vector3.ZERO, 24)
	Build.cylinder(f, 1.98, 1.98, 0.05, water, Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 24)
	Build.cylinder(f, 0.16, 0.3, 1.5, stone, Vector3(0.0, 0.9, 0.0), Vector3.ZERO, 12)
	Build.lathe(f, [Vector3(0.82, 1.66, 0.0), Vector3(0.92, 1.66, 0.0), Vector3(0.8, 1.5, 0.0), Vector3(0.2, 1.34, 0.0)], stone, Vector3.ZERO, Vector3.ZERO, 20)
	Build.cylinder(f, 0.84, 0.84, 0.04, water, Vector3(0.0, 1.66, 0.0), Vector3.ZERO, 20)
	# A stone cat sits on top, and thin streams fall over the edge.
	Build.sphere(f, 0.2, stone, Vector3(0.0, 1.86, 0.03), Vector3(1.0, 1.2, 1.0), 12)
	Build.sphere(f, 0.16, stone, Vector3(0.0, 2.16, -0.03), Vector3(1.1, 0.95, 1.0), 12)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(f, 0.0, 0.055, 0.12, stone, Vector3(0.09 * side, 2.32, -0.03), Vector3(0.0, 0.0, -14.0 * side), 6)
	for k in 8:
		var a := k * TAU / 8.0
		Build.rope(f, [Vector3(cos(a) * 0.86, 1.68, sin(a) * 0.86), Vector3(cos(a) * 1.04, 1.52, sin(a) * 1.04), Vector3(cos(a) * 1.16, 0.9, sin(a) * 1.16), Vector3(cos(a) * 1.2, 0.5, sin(a) * 1.2)],
				[0.05, 0.05, 0.04, 0.06], water, 6)
	Decor.solid_cylinder(f, 2.25, 0.8)
	Decor.solid_cylinder(f, 0.8, 2.4)
	return f


func _tea_table() -> Node3D:
	var t := Node3D.new()
	var white := Mat.pair(Pal.WHITE)
	var rose := Mat.pair(ROSE)
	Build.cylinder(t, 0.8, 0.8, 0.06, white, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, 20)
	Build.cylinder(t, 0.82, 0.95, 0.2, rose, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, 20)
	Build.cylinder(t, 0.07, 0.07, 0.8, white, Vector3(0.0, 0.35, 0.0), Vector3.ZERO, 8)
	Build.sphere(t, 0.15, Mat.pair(Pal.DENIM), Vector3(0.0, 0.88, 0.0), Vector3(1.0, 0.85, 1.0), 12)
	Build.cylinder(t, 0.03, 0.03, 0.2, Mat.pair(Pal.DENIM), Vector3(0.18, 0.92, 0.0), Vector3(0.0, 0.0, -50.0), 6)
	Build.sphere(t, 0.03, Mat.pair(Pal.YELLOW), Vector3(0.0, 1.03, 0.0), Vector3.ONE, 6)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		Build.cylinder(t, 0.06, 0.045, 0.08, white, Vector3(cos(a) * 0.48, 0.79, sin(a) * 0.48), Vector3.ZERO, 10)
		var chair := Build.pivot(t, Vector3(cos(a) * 1.35, 0.0, sin(a) * 1.35), Vector3(0.0, 90.0 - rad_to_deg(a), 0.0))
		Build.cylinder(chair, 0.3, 0.3, 0.07, white, Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 14)
		Build.cylinder(chair, 0.26, 0.28, 0.07, rose, Vector3(0.0, 0.48, 0.0), Vector3.ZERO, 14)
		Build.torus(chair, 0.22, 0.27, white, Vector3(0.0, 0.78, 0.28), Vector3(80.0, 0.0, 0.0))
		for x: float in [-0.2, 0.2]:
			for z: float in [-0.18, 0.18]:
				Build.cylinder(chair, 0.025, 0.025, 0.5, white, Vector3(x, 0.18, z), Vector3.ZERO, 6)
	# A parasol like a big flower over it.
	Build.cylinder(t, 0.035, 0.035, 2.4, white, Vector3(0.0, 1.7, 0.0), Vector3.ZERO, 7)
	Build.lathe(t, [Vector3(0.0, 2.95, 0.0), Vector3(0.5, 2.8, 0.02), Vector3(1.2, 2.5, 0.07), Vector3(1.7, 2.15, 0.12), Vector3(1.62, 2.15, 0.11), Vector3(0.0, 2.75, 0.0)], rose, Vector3.ZERO, Vector3.ZERO, 32, 8)
	Build.sphere(t, 0.08, Mat.pair(Pal.YELLOW), Vector3(0.0, 2.98, 0.0), Vector3.ONE, 8)
	Build.melt(t)
	Decor.solid_cylinder(t, 0.85, 1.05)
	Decor.solid_cylinder(t, 0.05, 2.9)
	return t


## The way into the maze: two pillars of hedge, an arch of roses, and a sign.
func _gate() -> Node3D:
	var g := Node3D.new()
	var leaf := Mat.pair(LIGHT_LEAF)
	var dark := Mat.pair(LEAF)
	for side: float in [-1.0, 1.0]:
		Build.box(g, Vector3(1.2, 4.2, 1.5), dark, Vector3(2.75 * side, 1.7, 0.0))
		Build.box(g, Vector3(1.36, 0.24, 1.66), leaf, Vector3(2.75 * side, 3.85, 0.0))
		Build.sphere(g, 0.75, leaf, Vector3(2.75 * side, 4.65, 0.0), Vector3.ONE, 16)
		Decor.solid_box(g, Vector3(1.2, 5.0, 1.5), Vector3(2.75 * side, 2.0, 0.0))
	var arch := []
	var thick := []
	for k in 9:
		var a := PI * k / 8.0
		arch.append(Vector3(-cos(a) * 2.3, 3.2 + sin(a) * 1.5, 0.0))
		thick.append(0.34)
	Build.rope(g, arch, thick, dark, 10, 2)
	for k in 30:
		var a := PI * (k + 0.5) / 30.0
		var out := 1.0 + 0.1 * sin(k * 2.3)
		var paint: Array = [ROSE, YELLOW_ROSE, RED_ROSE][k % 3]
		Build.sphere(g, 0.15 + 0.03 * (k % 2), Mat.pair(paint), Vector3(-cos(a) * 2.3 * out, 3.2 + sin(a) * 1.5 * out, 0.3 * (1.0 if k % 2 == 0 else -1.0)), Vector3.ONE, 8)
	Build.box(g, Vector3(2.7, 0.62, 0.12), Mat.pair(Pal.WOOD), Vector3(0.0, 3.55, -0.42))
	Build.box(g, Vector3(2.5, 0.46, 0.14), Mat.pair(Pal.CREAM), Vector3(0.0, 3.55, -0.43))
	Build.box(g, Vector3(2.5, 0.46, 0.14), Mat.pair(Pal.CREAM), Vector3(0.0, 3.55, -0.41))
	for side: float in [-1.0, 1.0]:
		Build.cylinder(g, 0.02, 0.02, 0.8, Mat.pair(Pal.DARK), Vector3(1.1 * side, 4.15, -0.42), Vector3.ZERO, 5)
	for face: float in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = "SOKKELO" if face < 0.0 else "ULOS"
		words.font_size = 96
		words.pixel_size = 0.0036
		words.modulate = Pal.COFFEE
		words.outline_size = 0
		words.position = Vector3(0.0, 3.55, -0.51 if face < 0.0 else -0.33)
		words.rotation.y = PI if face < 0.0 else 0.0
		g.add_child(words)
	return g


func _low_hedge() -> Node3D:
	var h := Node3D.new()
	Build.box(h, Vector3(2.5, 0.75, 0.6), Mat.pair(LEAF), Vector3(0.0, 0.2, 0.0))
	Build.box(h, Vector3(2.56, 0.1, 0.66), Mat.pair(LIGHT_LEAF), Vector3(0.0, 0.58, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.sphere(h, 0.36, Mat.pair(LIGHT_LEAF), Vector3(1.2 * side, 0.82, 0.0), Vector3.ONE, 12)
	for k in 5:
		Build.sphere(h, 0.08, Mat.pair([ROSE, STONE][k % 2]), Vector3(-0.8 + k * 0.4, 0.4 + 0.08 * (k % 2), -0.33), Vector3.ONE, 7)
	Decor.solid_box(h, Vector3(2.6, 0.95, 0.6), Vector3(0.0, 0.2, 0.0))
	return h


func _flower_bed(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	Build.cylinder(b, 0.95, 1.02, 0.2, Mat.pair(STONE), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 16)
	Build.sphere(b, 0.88, Mat.pair(Pal.WOOD), Vector3(0.0, 0.08, 0.0), Vector3(1.0, 0.25, 1.0), 14)
	var paints := [ROSE, YELLOW_ROSE, RED_ROSE, STONE, Pal.PLUM]
	var paint: Array = paints[rng.randi() % paints.size()]
	for k in 15:
		var a := k * 2.4
		var out := 0.78 * sqrt((k + 0.4) / 15.0)
		var tall := 0.62 - out * 0.35
		Build.cylinder(b, 0.015, 0.018, tall, Mat.pair(LEAF), Vector3(cos(a) * out, tall * 0.5, sin(a) * out), Vector3.ZERO, 5)
		Build.sphere(b, 0.11, Mat.pair(paint if k % 4 != 3 else paints[rng.randi() % 4]), Vector3(cos(a) * out, tall, sin(a) * out), Vector3(1.0, 0.8, 1.0), 8)
		Build.sphere(b, 0.09, Mat.pair(LIGHT_LEAF), Vector3(cos(a) * out * 1.1, tall * 0.35, sin(a) * out * 1.1), Vector3(1.2, 0.5, 1.2), 6)
	return b


## A little round tree full of roses.
func _rose_tree(rng: RandomNumberGenerator) -> Node3D:
	var t := Node3D.new()
	Build.cylinder(t, 0.08, 0.11, 1.5, Mat.pair(Pal.WOOD), Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 8)
	Build.sphere(t, 0.85, Mat.pair(LEAF), Vector3(0.0, 1.85, 0.0), Vector3(1.0, 0.95, 1.0), 16)
	var paint := Mat.pair([ROSE, RED_ROSE, YELLOW_ROSE, STONE][rng.randi() % 4])
	for k in 20:
		var up := 1.0 - 1.75 * (k + 0.5) / 20.0
		var out := sqrt(1.0 - up * up)
		Build.sphere(t, rng.randf_range(0.09, 0.14), paint, Vector3(cos(k * 2.4) * out * 0.85, 1.85 + up * 0.8, sin(k * 2.4) * out * 0.85), Vector3.ONE, 7)
	Decor.solid_cylinder(t, 0.14, 2.0)
	return t


func _bush(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var leaf := Mat.pair(LEAF if rng.randf() < 0.5 else LIGHT_LEAF)
	var r := rng.randf_range(0.4, 0.6)
	Build.sphere(b, r, leaf, Vector3(0.0, r * 0.55, 0.0), Vector3(1.1, 0.95, 1.1), 14)
	Build.sphere(b, r * 0.7, leaf, Vector3(r * 0.9, r * 0.4, r * 0.2), Vector3.ONE, 12)
	var paint := Mat.pair([ROSE, STONE, YELLOW_ROSE][rng.randi() % 3])
	for k in 8:
		var up := rng.randf_range(0.2, 0.9)
		var out := sqrt(1.0 - up * up)
		Build.sphere(b, 0.06, paint, Vector3(cos(k * 2.4) * out * r * 1.08, r * 0.55 + up * r * 0.93, sin(k * 2.4) * out * r * 1.08), Vector3.ONE, 6)
	return b


# ------------------------------------------------------------ clipped bushes

## A figure cut out of a bush, about two metres high.
static func topiary(kind: String) -> Node3D:
	var t := Node3D.new()
	var leaf := Mat.pair(LIGHT_LEAF)
	var dark := Mat.pair(LEAF)
	match kind:
		"cat":
			Build.sphere(t, 0.62, leaf, Vector3(0.0, 0.55, 0.1), Vector3(1.0, 1.05, 1.0), 16)
			Build.sphere(t, 0.48, leaf, Vector3(0.0, 1.4, -0.08), Vector3(1.15, 0.95, 1.0), 16)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(t, 0.0, 0.19, 0.4, dark, Vector3(0.28 * side, 1.9, -0.08), Vector3(0.0, 0.0, -14.0 * side), 8)
				Build.sphere(t, 0.2, dark, Vector3(0.26 * side, 0.16, -0.46), Vector3.ONE, 10)
			Build.rope(t, [Vector3(0.1, 0.2, 0.65), Vector3(0.55, 0.3, 0.8), Vector3(0.85, 0.75, 0.7), Vector3(0.8, 1.2, 0.6)], [0.13, 0.15, 0.15, 0.1], dark, 9)
		"rabbit":
			Build.sphere(t, 0.6, leaf, Vector3(0.0, 0.5, 0.1), Vector3(1.0, 1.0, 1.1), 16)
			Build.sphere(t, 0.4, leaf, Vector3(0.0, 1.2, -0.15), Vector3.ONE, 14)
			for side: float in [-1.0, 1.0]:
				Build.sphere(t, 0.14, dark, Vector3(0.17 * side, 1.85, -0.1), Vector3(0.9, 3.0, 0.7), 10)
			Build.sphere(t, 0.2, dark, Vector3(0.0, 0.5, 0.78), Vector3.ONE, 10)
		"duck":
			Build.sphere(t, 0.6, leaf, Vector3(0.0, 0.5, 0.1), Vector3(0.9, 0.8, 1.35), 16)
			Build.cylinder(t, 0.0, 0.32, 0.6, leaf, Vector3(0.0, 0.85, 0.85), Vector3(40.0, 0.0, 0.0), 10)
			Build.sphere(t, 0.36, leaf, Vector3(0.0, 1.35, -0.45), Vector3.ONE, 14)
			Build.cylinder(t, 0.04, 0.16, 0.34, Mat.pair(YELLOW_ROSE), Vector3(0.0, 1.32, -0.88), Vector3(-90.0, 0.0, 0.0), 8)
		"heart":
			Build.cylinder(t, 0.1, 0.12, 0.6, Mat.pair(Pal.WOOD), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 8)
			for side: float in [-1.0, 1.0]:
				Build.sphere(t, 0.46, leaf, Vector3(0.36 * side, 1.5, 0.0), Vector3(1.0, 1.0, 0.7), 14)
				Build.sphere(t, 0.42, leaf, Vector3(0.2 * side, 1.12, 0.0), Vector3(1.0, 1.05, 0.7), 14)
			Build.sphere(t, 0.34, leaf, Vector3(0.0, 0.74, 0.0), Vector3(0.9, 1.1, 0.7), 12)
		"balls":
			for k in 3:
				Build.sphere(t, 0.62 - k * 0.15, leaf if k % 2 == 0 else dark, Vector3(0.0, 0.45 + k * 0.78 - k * k * 0.06, 0.0), Vector3(1.0, 0.85, 1.0), 14)
		_:  # a twisted cone
			Build.cylinder(t, 0.04, 0.4, 2.0, dark, Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 12)
			var line := []
			var thick := []
			for k in 25:
				var part := k / 24.0
				var out := lerpf(0.52, 0.06, part)
				line.append(Vector3(cos(part * 16.0) * out, 0.15 + part * 1.95, sin(part * 16.0) * out))
				thick.append(lerpf(0.2, 0.07, part))
			Build.rope(t, line, thick, leaf, 7, 2)
	return t


## Figures on top of the hedges here and there, so that she can tell that she
## has been in a place before.
func _build_topiary(rng: RandomNumberGenerator) -> void:
	var kinds := ["cat", "rabbit", "duck", "heart", "balls", "twist"]
	var placed: Array[Vector3] = []
	for attempt in 900:
		if placed.size() >= 26:
			break
		var wall: Dictionary = maze.walls[rng.randi() % maze.walls.size()]
		if wall["radial"] or wall["open"] or int(wall["ring"]) < 1:
			continue
		var dir := maze.point(Maze.HEART + int(wall["ring"]) * Maze.PITCH, (float(wall["from"]) + float(wall["to"])) * 0.5)
		var crowded := false
		for other in placed:
			crowded = crowded or planet.arc(other, dir) < 19.0
		if crowded:
			continue
		var figure := topiary(kinds[placed.size() % kinds.size()])
		placed.append(dir)
		Build.melt(figure)
		# It looks along the passage, as it is seen best from there.
		var along := dir.cross(maze.middle).normalized()
		figure.transform = Transform3D(planet.upright_basis(dir, (dir + along * 0.1).normalized()).scaled(Vector3.ONE * 1.05), planet.ground_point(dir) + dir * (Hedges.HIGH - 0.12))
		add_child(figure)


# ------------------------------------------------------------ the heart of the maze

func _build_heart(rng: RandomNumberGenerator) -> void:
	var heart := night(Vector2.ZERO)
	stand(_big_flower(), heart, night(Vector2(0.0, 5.0)))
	for k in 10:
		var a := k * TAU / 10.0 + 0.2
		var dir := night(Vector2(cos(a), sin(a)) * 7.3)
		# (Not in front of the ways in.)
		var open := false
		for wall in maze.walls:
			if not wall["radial"] and wall["ring"] == 0 and wall["open"]:
				open = open or planet.arc(dir, maze.point(Maze.HEART, (float(wall["from"]) + float(wall["to"])) * 0.5)) < 4.0
		if not open:
			stand(_flower_bed(rng), dir, heart)
			_things.append(dir)


## A flower as big as a room: its middle throws her high up in the air.
func _big_flower() -> Node3D:
	var f := Node3D.new()
	var outer := Mat.pair(ROSE)
	var inner := Mat.pair([Color("ffc6d3"), Color("ee93ab")])
	for ring in 2:
		for k in 9:
			var a := (k + ring * 0.5) * TAU / 9.0
			var out := 2.05 - ring * 0.5
			var petal := Build.pivot(f, Vector3(sin(a) * out, 0.2 + ring * 0.12, cos(a) * out), Vector3(0.0, rad_to_deg(a), 0.0))
			var leaf := Build.sphere(petal, 0.95 - ring * 0.12, outer if ring == 0 else inner, Vector3.ZERO, Vector3(0.75, 0.16, 1.2), 14)
			leaf.rotation_degrees = Vector3(-14.0 - ring * 8.0, 0.0, 0.0)
	Build.lathe(f, [Vector3(0.0, 0.5, 0.0), Vector3(0.9, 0.48, 0.0), Vector3(1.3, 0.38, 0.0), Vector3(1.4, 0.2, 0.0), Vector3(1.3, -0.1, 0.0)], Mat.pair(YELLOW_ROSE), Vector3.ZERO, Vector3.ZERO, 24)
	for k in 22:
		var out := 1.12 * sqrt((k + 0.5) / 22.0)
		Build.sphere(f, 0.07, Mat.pair([Color("e9953a"), Color("b96a28")]), Vector3(cos(k * 2.4) * out, 0.49 - out * out * 0.05, sin(k * 2.4) * out), Vector3(1.0, 0.6, 1.0), 6)
	Build.melt(f)
	var springy := StaticBody3D.new()
	springy.add_to_group("trampoline")
	springy.set_meta("bounce", 1.0)  # (until open_sky())
	_flower = springy
	var shape := CollisionShape3D.new()
	var round_one := CylinderShape3D.new()
	round_one.radius = 1.35
	round_one.height = 0.8
	shape.shape = round_one
	shape.position = Vector3(0.0, 0.08, 0.0)
	springy.add_child(shape)
	f.add_child(springy)
	return f


# ------------------------------------------------------------ animals and hidden things

func _add_life() -> void:
	var life := Wildlife.new()
	for at in [Vector2(-8.0, -9.0), Vector2(9.0, 16.0), Vector2(-17.0, -10.0)]:
		life.add_herd("rabbit", 3, [0, 1, 2], village(at), 4.0)
	life.add_herd("hedgehog", 2, [0], village(Vector2(-12.0, 17.0)), 4.0)
	life.add_herd("bird", 4, [0, 1, 2], village(Vector2(4.0, 2.0)), 6.0)
	life.add_herd("duck", 3, [0, 1], village(POND_PLACE), 3.0)
	life.add_herd("frog", 3, [0, 1], village(POND_PLACE + Vector2(0.0, 6.4)), 2.0)
	life.add_herd("snail", 4, [0, 1], village(Vector2(12.0, -18.0)), 5.0)
	life.add_herd("butterfly", 10, [0, 1, 2, 3], village(Vector2(0.0, -6.0)), 16.0)
	life.add_herd("butterfly", 14, [3, 1, 2, 0], night(Vector2.ZERO), 8.0)
	life.add_herd("butterfly", 12, [0, 1, 2, 3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for k in 9:
		life.add_herd(["rabbit", "snail", "ladybug"][k % 3], 2, [k % 2, 1], maze.place(rng.randi_range(1, maze.outside - 1)), 2.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "maze")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 8
	var ends := maze.dead_ends()
	hidden.hide_thing("sundial", village(Vector2(-20.5, -13.0)))
	for k in 4:
		hidden.hide_thing(["bee_house", "watering_can", "chess_cat", "giant_carrot"][k], maze.place(ends[k * ends.size() / 4]))
	secrets = add_part(hidden, "Secrets")
	await rest()


# ------------------------------------------------------------ looking over the hedges

## When she walks into the maze the camera tips down a little, so that the
## hedge behind her does not push it up to her neck.
func _process(delta: float) -> void:
	var inside: bool = not player.indoors and not player.riding and maze.measure(player.global_position.normalized()).x < maze.edge()
	if inside and not _was_inside:
		_tipping = 1.2
	_was_inside = inside
	if _tipping > 0.0:
		_tipping -= delta
		if rig.pitch > MAZE_PITCH:
			rig.pitch = move_toward(rig.pitch, MAZE_PITCH, 0.5 * delta)
