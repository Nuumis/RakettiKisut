extends "res://scripts/world.gd"
## The cube planet (Kuutioplaneetta): the only planet that is not round. It has
## six flat sides, each with its own colours, and everything on it is made of
## boxes. Here she builds houses out of ready-made pieces (blocks.gd has the
## pieces, build_mode.gd the building, cube_quest.gd the story).
##
## A place here is told with on_side(): the number of the side (0 is the one
## where the rocket lands) and how many metres east and south of its middle.

const Critter := preload("res://scripts/critter.gd")
const Blocks := preload("res://scripts/blocks.gd")
const BuildMode := preload("res://scripts/build_mode.gd")
const CubeQuest := preload("res://scripts/cube_quest.gd")

## From the middle of the planet to its sides, and how round the edges are.
const HALF_WAY := 25.0
const EDGE := 5.0

const LANDING_AT := Vector2(0.0, 13.75)
const PALIKKA_AT := Vector2(4.2, 5.0)
## The model house that shows what can be built: its cells on side 0.
const MODEL_CELLS := Rect2i(12, 11, 3, 3)

## The colours of the six sides: [lit, shade, patches lit, patches shade].
const GROUND := [
	["9ad873", "66b368", "86c965", "589f5d"],  # meadow
	["f6c3d6", "d793b4", "efaecb", "c983a8"],  # cherry trees
	["f7fbff", "bfd0ea", "e6f1fb", "adc2e0"],  # snow
	["efc06a", "cf8f47", "e5ab55", "bd7c3d"],  # autumn
	["f3dc9c", "d6b270", "ebcd86", "c79f60"],  # desert
	["cdb8ee", "a189cf", "bfa5e6", "9179c2"],  # crystals
]
## What grows on each side: [kind of piece, its colour].
const GROWS := [
	[["tree", 0], ["tree", 4], ["bush", 0]],
	[["tree", 1], ["tree", 1], ["bush", 1]],
	[["tree", 3], ["snowman", 0], ["tree", 3], ["bush", 3]],
	[["tree", 2], ["tree", 2], ["bush", 2]],
	[["cactus", 0], ["cactus", 0], ["cactus", 1]],
	[["crystal", 0], ["crystal", 1], ["tree", 5], ["crystal", 2]],
]
const FLOWERS := [Pal.RED, Pal.YELLOW, Pal.WHITE]

var blocks: Blocks
var build_mode: BuildMode

var _clouds: Node3D
## What grows in each cell, so that it can make room: cell -> [[batch, number, where], ...].
var _plants := {}


func _init() -> void:
	title = "Kuutioplaneetta"
	house_at = Vector2(-13.0, 11.0)
	house_faces = Vector2(0.0, 11.0)
	var horizon := Color("eef8ee")
	var high := Color("a5d8ef")
	sky = {
		"day_horizon": horizon, "day_zenith": high, "dusk_horizon": horizon, "dusk_zenith": high,
		"night_horizon": horizon, "night_zenith": high,
		"cloud_day": Color("ffffff"), "cloud_day_under": Color("d5e8f2"), "cloud_dusk": Color("ffffff"), "cloud_night": Color("ffffff"),
		"sun_color": Color("fffbe6"), "star_color": Pal.LEMON, "space_edge": Color("6aa9d8"),
	}
	always = 1.0
	sun_slope = deg_to_rad(54.0)
	mote_color = Color("fffbe2")


func _ready() -> void:
	_build_ground()
	await rest()
	_build_house()
	await rest()
	house.planet_radius = 4000.0  # the ground is flat under it
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	_plant(rng)
	await rest()
	blocks = Blocks.new()
	blocks.name = "Blocks"
	blocks.world = self
	add_child(blocks)
	await rest()
	_build_model()
	await rest()
	for entry in [[LANDING_AT, 5.0], [house_at, 7.0], [PALIKKA_AT, 0.7]]:
		blocks.close_off(0, entry[0], entry[1])
	blocks.restore(_wild(rng))
	await rest()
	_build_clouds(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(CubeQuest.new(), "CubeQuest")
	await rest()
	build_mode = BuildMode.new()
	build_mode.quest = quest
	add_part(build_mode, "BuildMode")
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/cube_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func _process(delta: float) -> void:
	_clouds.rotate(Vector3(0.3, 1.0, 0.1).normalized(), delta * 0.008)


# ------------------------------------------------------------ places

## A place on side `f`, `at` metres east and south of its middle.
func on_side(f: int, at: Vector2) -> Vector3:
	return (blocks.frame(f) * Vector3(at.x, 0.0, at.y)).normalized() if blocks != null else village(at)


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Tervetuloa takaisin Kuutioplaneetalle!"


func left() -> void:
	super()
	build_mode.stop()


## Only on the flat of a side, not on an edge.
func may_land(dir: Vector3) -> bool:
	return _from_middle(dir) < 17.5


func nearest_land(dir: Vector3) -> Vector3:
	if may_land(dir):
		return dir
	var at := planet.ground_point(dir)
	var across := at.abs().max_axis_index()
	for axis in 3:
		if axis != across:
			at[axis] = clampf(at[axis], -15.0, 15.0)
	return at.normalized()


## How far a place is from the lines through the middle of its side, whichever is more.
func _from_middle(dir: Vector3) -> float:
	var at := planet.ground_point(dir).abs()
	at[at.max_axis_index()] = 0.0
	return at[at.max_axis_index()]


func may_walk(dir: Vector3) -> bool:
	if _from_middle(dir) > 19.0 or blocks.is_taken(dir):
		return false
	return super(dir)


func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	if _from_middle(dir) > 18.0 or planet.arc(dir, planet.plaza_dir) < from_day_plaza or blocks.is_taken(dir):
		return false
	return planet.arc(dir, village(house_at)) > House.SIZE + 1.0 and planet.path_distance(dir) > from_path


# ------------------------------------------------------------ building

func _build_ground() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.ground_radius = HALF_WAY
	planet.cube_edge = EDGE
	planet.hill_height = 0.0
	planet.pond_radius = 0.0
	add_child(planet)
	var hub := Vector2(0.0, 6.0)
	planet.set_paths([
		[village(LANDING_AT), village(hub)], [village(Vector2(0.0, 11.0)), village(Vector2(house_at.x + 6.0, 11.0))],
		[village(Vector2(0.0, 11.25)), village(Vector2(8.6, 11.25))], [village(hub), village(Vector2(PALIKKA_AT.x - 1.0, 6.0))],
	], [[village(LANDING_AT), 4.0], [village(hub), 1.9]])
	var ground: ShaderMaterial = planet.ground_material
	ground.set_shader_parameter("blocks", 0.5)
	for which in 4:
		var colors := PackedVector3Array()
		for side in GROUND:
			var c := Color(side[which]).srgb_to_linear()
			colors.append(Vector3(c.r, c.g, c.b))
		ground.set_shader_parameter(["side_lit", "side_shade", "side_patch_lit", "side_patch_shade"][which], colors)
	for paint in [["path", Color("f5ebcf"), Color("d4c29d")], ["grass", Color(GROUND[0][0]), Color(GROUND[0][1])]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])


## A small finished house, with everything in it, to look at and walk about in.
func _build_model() -> void:
	var list := []
	var a := MODEL_CELLS.position
	var b := MODEL_CELLS.end
	for i in range(a.x, b.x):
		for j in range(a.y, b.y):
			list.append(["floor", 0, 0, i, j, "f", 0, 0])
			list.append(["roof", 0, 1, i, j, "r", 0, 1])
	for k in 3:
		list.append(["door" if k == 1 else "window", 0, 0, a.x, a.y + k, "x", 0, 0])
		list.append(["window" if k == 1 else "wall", 0, 0, b.x, a.y + k, "x", 0, 0])
		list.append(["window" if k == 1 else "wall", 0, 0, a.x + k, a.y, "z", 0, 0])
		list.append(["wall" if k == 1 else "window", 0, 0, a.x + k, b.y, "z", 0, 0])
	list.append_array([["chimney", 0, 1, a.x + 2, a.y + 1, "c", 0, 1], ["bed", 0, 0, a.x + 2, a.y, "t", 0, 1], ["table", 0, 0, a.x + 1, a.y + 2, "t", 0, 1],
			["lamp", 0, 0, a.x + 2, a.y + 2, "t", 0, 2], ["shelf", 0, 0, a.x, a.y, "t", 0, 0], ["flower", 0, 0, a.x - 1, a.y, "t", 0, 0],
			["flower", 0, 0, a.x - 1, b.y - 1, "t", 0, 2]])
	blocks.show_model(list)
	blocks.close_off(0, Vector2(MODEL_CELLS.get_center()) * Blocks.CELL + Vector2(0.5, 0.5) * Blocks.CELL - Vector2.ONE * Blocks.HALF, 5.0)


## The trees and other things that grow there by themselves, round the edges of
## each side so that there is room to build in the middle.
func _wild(rng: RandomNumberGenerator) -> Array:
	var list := []
	for f in 6:
		var taken := {}
		for k in 13:
			var i := rng.randi_range(0, Blocks.SIDE - 1)
			var j := rng.randi_range(0, Blocks.SIDE - 1)
			if k < 10:
				# (Most of them in a ring of three cells along the edge.)
				var deep := rng.randi_range(0, 2)
				if rng.randf() < 0.5:
					i = deep if rng.randf() < 0.5 else Blocks.SIDE - 1 - deep
				else:
					j = deep if rng.randf() < 0.5 else Blocks.SIDE - 1 - deep
			var at := Vector2i(i, j)
			var what: Array = GROWS[f][rng.randi() % GROWS[f].size()]
			var turn := rng.randi() % 4
			if taken.has(at) or (f == 0 and planet.path_distance(village(Vector2(Blocks.spot(0, i, j, "t").x, Blocks.spot(0, i, j, "t").z))) < 2.6):
				continue
			if f == 0 and i > 3 and i < 12 and j > 1 and j < 9:
				continue  # the place for the first house
			taken[at] = true
			_trees.append((blocks.frame(f) * Blocks.spot(0, i, j, "t")).normalized())
			list.append([what[0], f, i, j, turn, what[1]])
	return list


## Little square flowers and grass, all in a few batches.
func _plant(rng: RandomNumberGenerator) -> void:
	var blade := BoxMesh.new()
	blade.size = Vector3(0.06, 0.26, 0.06)
	var stem := BoxMesh.new()
	stem.size = Vector3(0.04, 0.3, 0.04)
	var head := BoxMesh.new()
	head.size = Vector3(0.16, 0.12, 0.16)
	var blades: Array = []
	var stems: Array = []
	var heads := [[], [], []]
	for f in 6:
		var up: Vector3 = Blocks.FACES[f][0]
		var east: Vector3 = Blocks.FACES[f][1]
		var side := Transform3D(Basis(east, up, east.cross(up)), up * HALF_WAY)
		var thick: int = [230, 170, 0, 170, 26, 110][f]
		for k in thick:
			var at := Vector3(rng.randf_range(-19.5, 19.5), 0.0, rng.randf_range(-19.5, 19.5))
			if f == 0 and (planet.path_distance(village(Vector2(at.x, at.z))) < 1.2 or Vector2(at.x, at.z).distance_to(house_at) < House.SIZE - 1.0):
				continue
			var cell := Vector3i(f, floori((at.x + Blocks.HALF) / Blocks.CELL), floori((at.z + Blocks.HALF) / Blocks.CELL))
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			if k % 4 == 0 and f != 4:
				stems.append([cell, side * Transform3D(turn, at + Vector3(0.0, 0.14, 0.0))])
				heads[rng.randi() % 3].append([cell, side * Transform3D(turn, at + Vector3(0.0, 0.31, 0.0))])
			else:
				for b in 3:
					var lean := Basis.from_euler(Vector3(0.35, b * TAU / 3.0, 0.0))
					blades.append([cell, side * Transform3D(turn, at) * Transform3D(lean, lean * Vector3(0.0, 0.1, 0.0))])
	var green := Mat.cel(Color("62b565"), Color("438f56"))
	_batch(blade, green, blades)
	_batch(stem, green, stems)
	for k in 3:
		_batch(head, Mat.pair(FLOWERS[k]), heads[k])


func _batch(mesh: Mesh, mat: Material, spots: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i, spots[i][1])
		if not _plants.has(spots[i][0]):
			_plants[spots[i][0]] = []
		_plants[spots[i][0]].append([batch, i, spots[i][1]])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## The plants in a cell go away when something is built there, and come back.
func trample(f: int, i: int, j: int, on: bool) -> void:
	for plant in _plants.get(Vector3i(f, i, j), []):
		var at: Transform3D = plant[2]
		plant[0].set_instance_transform(plant[1], at.scaled_local(Vector3.ONE * 0.001) if on else at)


## Square clouds that drift round the planet.
func _build_clouds(rng: RandomNumberGenerator) -> void:
	_clouds = Node3D.new()
	_clouds.name = "Clouds"
	add_child(_clouds)
	var white := Mat.cel(Color("ffffff"), Color("dcebf4"))
	for k in 11:
		var y := 1.0 - 2.0 * (k + 0.5) / 11.0
		var a := k * 2.4
		var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var cloud := Node3D.new()
		var wide := rng.randf_range(4.0, 6.5)
		Build.box(cloud, Vector3(wide, 1.1, 2.6), white)
		Build.box(cloud, Vector3(wide * 0.55, 1.2, 1.8), white, Vector3(rng.randf_range(-0.6, 0.6), 0.9, 0.1))
		Build.box(cloud, Vector3(1.6, 0.9, 1.6), white, Vector3(wide * 0.55, -0.1, 0.5))
		Build.bake(cloud)
		Build.no_shadows(cloud)
		var side := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		cloud.transform = Transform3D(Basis(side, dir, side.cross(dir)), dir * rng.randf_range(49.0, 54.0))
		_clouds.add_child(cloud)


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("cube_sheep", 4, [0, 0, 1], on_side(0, Vector2(-6.0, -12.0)), 5.0)
	life.add_herd("cube_chick", 4, [0], on_side(0, Vector2(-5.0, 3.0)), 3.0)
	life.add_herd("cube_pig", 3, [0], on_side(3, Vector2(0.0, 4.0)), 7.0)
	life.add_herd("cube_sheep", 3, [2], on_side(1, Vector2(2.0, 0.0)), 7.0)
	life.add_herd("cube_chick", 4, [0], on_side(1, Vector2(-6.0, 6.0)), 4.0)
	life.add_herd("cube_sheep", 3, [0], on_side(2, Vector2(0.0, 0.0)), 7.0)
	life.add_herd("cube_pig", 3, [0], on_side(4, Vector2(2.0, 4.0)), 6.0)
	life.add_herd("cube_chick", 3, [0], on_side(5, Vector2(0.0, 2.0)), 5.0)
	wildlife = add_part(life, "Wildlife")
	await rest()
	# The hidden things, one on every side but the first. (Nothing can be built on them.)
	var hidden := Secrets.new()
	hidden.number = 10
	var k := 0
	for id in ["toy_brick", "cube_egg", "toolbox", "puzzle_cube", "cube_snail"]:
		k += 1
		var spot: Vector2 = [Vector2(-13.2, 11.0), Vector2(8.6, -13.4), Vector2(-15.4, -8.8), Vector2(13.3, 13.2), Vector2(-6.6, 15.3)][k - 1]
		hidden.hide_thing(id, on_side(k, spot))
	secrets = add_part(hidden, "Secrets")
	await rest()
